// Package normalizer cleans descriptions, resolves merchants, dedupes,
// links transactions to their bill, detects installments, and upserts into
// `transactions` — one Postgres transaction per raw transaction, same
// InsertTx pattern as internal/ingestion so the upsert and the
// transaction.upserted job it emits either both land or neither does.
package normalizer

import (
	"context"
	"fmt"
	"log/slog"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.TransactionRawReceivedArgs]
	Logger *slog.Logger
	Pool   *pgxpool.Pool
	River  *river.Client[pgx.Tx]
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.TransactionRawReceivedArgs]) error {
	args := job.Args

	var householdID string
	var accountType string
	err := w.Pool.QueryRow(ctx, `select household_id, type from accounts where id = $1`, args.AccountID).
		Scan(&householdID, &accountType)
	if err != nil {
		return fmt.Errorf("normalizer: load account %s: %w", args.AccountID, err)
	}

	descriptionClean := cleanDescription(args.Description)
	merchantKey := normalizedMerchantKey(args.Description)

	status := args.Status
	if status == "" {
		status = "posted"
	}

	installmentN, installmentTotal := args.InstallmentN, args.InstallmentTotal
	if installmentN == 0 {
		if n, total, ok := parseInstallmentFromDescription(args.Description); ok {
			installmentN, installmentTotal = n, total
		}
	}

	tx, err := w.Pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("normalizer: begin tx: %w", err)
	}
	defer tx.Rollback(ctx)

	merchantID, err := w.resolveMerchant(ctx, tx, merchantKey, descriptionClean)
	if err != nil {
		return err
	}

	var billID *string
	if accountType == "credit_card" {
		billID, err = w.resolveBillID(ctx, tx, args.AccountID, args.Date)
		if err != nil {
			return err
		}
	}

	transactionID, isNew, err := w.upsertTransaction(ctx, tx, upsertInput{
		householdID:      householdID,
		accountID:        args.AccountID,
		billID:           billID,
		source:           args.Source,
		sourceTxID:       args.SourceTxID,
		date:             args.Date,
		amountCents:      args.AmountCents,
		descriptionRaw:   args.Description,
		descriptionClean: descriptionClean,
		merchantID:       merchantID,
		status:           status,
		installmentN:     installmentN,
		installmentTotal: installmentTotal,
	})
	if err != nil {
		return err
	}

	if _, err := w.River.InsertTx(ctx, tx, jobs.TransactionUpsertedArgs{
		TransactionID: transactionID,
		IsNew:         isNew,
	}, nil); err != nil {
		return fmt.Errorf("normalizer: insert transaction.upserted: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("normalizer: commit: %w", err)
	}

	w.Logger.InfoContext(ctx, "transaction normalized",
		"transaction_id", transactionID, "is_new", isNew, "merchant_key", merchantKey)
	return nil
}

func (w *Worker) resolveMerchant(ctx context.Context, tx pgx.Tx, normalizedKey, displayName string) (*string, error) {
	if normalizedKey == "" {
		return nil, nil
	}
	var merchantID string
	err := tx.QueryRow(ctx, `
		insert into merchants (name, normalized_key)
		values ($1, $2)
		on conflict (normalized_key) do update set normalized_key = excluded.normalized_key
		returning id
	`, displayName, normalizedKey).Scan(&merchantID)
	if err != nil {
		return nil, fmt.Errorf("normalizer: resolve merchant %q: %w", normalizedKey, err)
	}
	return &merchantID, nil
}

// resolveBillID only looks at bills ingestion has already created (the
// account's *current* open bill) — it does not create future bills itself.
// Projecting installments onto bills that don't exist yet is Sprint 4 work
// (the "parcelas futuras" feature), not the normalizer's job.
func (w *Worker) resolveBillID(ctx context.Context, tx pgx.Tx, accountID, date string) (*string, error) {
	var billID string
	err := tx.QueryRow(ctx, `
		select id from bills
		where card_id = $1 and status = 'open'
		order by ref_month desc
		limit 1
	`, accountID).Scan(&billID)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, fmt.Errorf("normalizer: resolve bill for account %s: %w", accountID, err)
	}
	return &billID, nil
}

type upsertInput struct {
	householdID      string
	accountID        string
	billID           *string
	source           string
	sourceTxID       string
	date             string
	amountCents      int64
	descriptionRaw   string
	descriptionClean string
	merchantID       *string
	status           string
	installmentN     int
	installmentTotal int
}

// upsertTransaction returns the row's id and whether this call inserted it
// (vs. updated an existing row) — `xmax = 0` is the standard Postgres idiom
// for telling INSERT ... ON CONFLICT DO UPDATE apart from a fresh INSERT.
func (w *Worker) upsertTransaction(ctx context.Context, tx pgx.Tx, in upsertInput) (string, bool, error) {
	var installmentN, installmentTotal *int
	if in.installmentN > 0 {
		installmentN, installmentTotal = &in.installmentN, &in.installmentTotal
	}

	if in.sourceTxID != "" {
		return w.upsertBySourceID(ctx, tx, in, installmentN, installmentTotal)
	}
	return w.upsertByDedupHash(ctx, tx, in, installmentN, installmentTotal)
}

func (w *Worker) upsertBySourceID(
	ctx context.Context, tx pgx.Tx, in upsertInput, installmentN, installmentTotal *int,
) (string, bool, error) {
	ordinal, err := w.dayOrdinal(ctx, tx, in.accountID, in.date, in.amountCents, in.descriptionClean, in.sourceTxID)
	if err != nil {
		return "", false, err
	}
	hash := dedupHash(in.date, in.amountCents, normalizedMerchantKey(in.descriptionClean), ordinal)

	var id string
	var inserted bool
	err = tx.QueryRow(ctx, `
		insert into transactions (
			household_id, account_id, bill_id, source, source_tx_id, dedup_hash,
			date, amount_cents, description_raw, description_clean, merchant_id,
			status, installment_n, installment_total
		) values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14)
		on conflict (account_id, source, source_tx_id) do update set
			bill_id = excluded.bill_id,
			amount_cents = excluded.amount_cents,
			description_raw = excluded.description_raw,
			description_clean = excluded.description_clean,
			merchant_id = excluded.merchant_id,
			status = excluded.status,
			installment_n = excluded.installment_n,
			installment_total = excluded.installment_total,
			updated_at = now()
		returning id, (xmax = 0)
	`,
		in.householdID, in.accountID, in.billID, in.source, in.sourceTxID, hash,
		in.date, in.amountCents, in.descriptionRaw, in.descriptionClean, in.merchantID,
		in.status, installmentN, installmentTotal,
	).Scan(&id, &inserted)
	if err != nil {
		return "", false, fmt.Errorf("normalizer: upsert transaction (source_tx_id=%s): %w", in.sourceTxID, err)
	}
	return id, inserted, nil
}

// upsertByDedupHash is the OFX/CSV/manual path: no source_tx_id to key on,
// so we look up by the content hash instead, matching an existing row if
// the hash is already there or inserting a new one otherwise. Not
// exercised by internal/ingestion (Pluggy always has a source_tx_id) — it's
// here for internal/fileparser (Sprint 6) and manual entry.
func (w *Worker) upsertByDedupHash(
	ctx context.Context, tx pgx.Tx, in upsertInput, installmentN, installmentTotal *int,
) (string, bool, error) {
	ordinal, err := w.dayOrdinal(ctx, tx, in.accountID, in.date, in.amountCents, in.descriptionClean, "")
	if err != nil {
		return "", false, err
	}
	hash := dedupHash(in.date, in.amountCents, normalizedMerchantKey(in.descriptionClean), ordinal)

	var existingID string
	err = tx.QueryRow(ctx, `select id from transactions where account_id = $1 and dedup_hash = $2`, in.accountID, hash).
		Scan(&existingID)
	if err == nil {
		return existingID, false, nil
	}
	if err != pgx.ErrNoRows {
		return "", false, fmt.Errorf("normalizer: look up dedup hash: %w", err)
	}

	var id string
	err = tx.QueryRow(ctx, `
		insert into transactions (
			household_id, account_id, bill_id, source, dedup_hash,
			date, amount_cents, description_raw, description_clean, merchant_id,
			status, installment_n, installment_total
		) values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13)
		returning id
	`,
		in.householdID, in.accountID, in.billID, in.source, hash,
		in.date, in.amountCents, in.descriptionRaw, in.descriptionClean, in.merchantID,
		in.status, installmentN, installmentTotal,
	).Scan(&id)
	if err != nil {
		return "", false, fmt.Errorf("normalizer: insert dedup-hash transaction: %w", err)
	}
	return id, true, nil
}

// dayOrdinal counts how many transactions already match this account/date/
// amount/description, excluding the one we might be about to update
// (identified by sourceTxID, when there is one) — the "ordem no dia"
// disambiguator two genuinely identical same-day purchases need.
func (w *Worker) dayOrdinal(
	ctx context.Context, tx pgx.Tx, accountID, date string, amountCents int64, descriptionClean, excludeSourceTxID string,
) (int, error) {
	var count int
	err := tx.QueryRow(ctx, `
		select count(*) from transactions
		where account_id = $1 and date = $2 and amount_cents = $3 and description_clean = $4
		and ($5 = '' or source_tx_id is distinct from $5)
	`, accountID, date, amountCents, descriptionClean, excludeSourceTxID).Scan(&count)
	if err != nil {
		return 0, fmt.Errorf("normalizer: compute day ordinal: %w", err)
	}
	return count, nil
}
