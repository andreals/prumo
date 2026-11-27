// Package ingestion talks to the Meu Pluggy API and turns items/accounts/
// transactions into transaction.raw_received and bill.updated events. Every
// write for one sync — accounts, credit_cards, bills, the connection's own
// status/last_synced_at, and every job inserted as a result — happens in a
// single Postgres transaction (river.Client.InsertTx against that same
// *pgx.Tx), matching the architecture doc's "sem outbox" guarantee: either
// all of it lands, or none of it does.
package ingestion

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"

	"prumo/internal/crypto"
	"prumo/internal/jobs"
	"prumo/internal/pluggy"
)

type SyncWorker struct {
	river.WorkerDefaults[jobs.SyncRequestedArgs]
	Logger *slog.Logger
	Pool   *pgxpool.Pool
	River  *river.Client[pgx.Tx]
	Pluggy *pluggy.Client
	Box    *crypto.Box
}

func (w *SyncWorker) Work(ctx context.Context, job *river.Job[jobs.SyncRequestedArgs]) error {
	log := w.Logger.With("connection_id", job.Args.ConnectionID)

	var householdID, pluggyItemID, prevStatus string
	err := w.Pool.QueryRow(ctx,
		`select household_id, coalesce(pluggy_item_id, ''), status from connections where id = $1`,
		job.Args.ConnectionID,
	).Scan(&householdID, &pluggyItemID, &prevStatus)
	if err != nil {
		return fmt.Errorf("ingestion: load connection: %w", err)
	}
	if pluggyItemID == "" {
		return fmt.Errorf("ingestion: connection %s has no pluggy_item_id", job.Args.ConnectionID)
	}

	item, err := w.Pluggy.GetItem(ctx, pluggyItemID)
	if err != nil {
		return fmt.Errorf("ingestion: get item: %w", err)
	}
	newStatus := mapItemStatus(item.Status)

	var accounts []pluggy.Account
	if newStatus == "ok" {
		accounts, err = w.Pluggy.ListAccounts(ctx, pluggyItemID)
		if err != nil {
			return fmt.Errorf("ingestion: list accounts: %w", err)
		}
	} else {
		log.WarnContext(ctx, "item not ready for sync", "pluggy_status", item.Status, "mapped_status", newStatus)
	}

	to := time.Now().UTC()
	from := to.AddDate(0, 0, -job.Args.WindowDays)

	tx, err := w.Pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("ingestion: begin tx: %w", err)
	}
	defer tx.Rollback(ctx)

	txCount := 0
	for _, acc := range accounts {
		accountID, err := w.upsertAccount(ctx, tx, householdID, job.Args.ConnectionID, item, acc)
		if err != nil {
			return err
		}

		if acc.Type == "CREDIT" && acc.CreditData != nil {
			if err := w.upsertCreditCardAndBill(ctx, tx, householdID, accountID, acc); err != nil {
				return err
			}
		}

		transactions, err := w.Pluggy.ListTransactions(ctx, acc.ID, from, to)
		if err != nil {
			return fmt.Errorf("ingestion: list transactions for account %s: %w", acc.ID, err)
		}

		for _, t := range transactions {
			if err := w.insertRawTransaction(ctx, tx, accountID, t); err != nil {
				return err
			}
			txCount++
		}
	}

	if _, err := tx.Exec(ctx,
		`update connections set status = $1, last_synced_at = now() where id = $2`,
		newStatus, job.Args.ConnectionID,
	); err != nil {
		return fmt.Errorf("ingestion: update connection status: %w", err)
	}

	if newStatus != prevStatus {
		if _, err := w.River.InsertTx(ctx, tx, jobs.ConnectionStatusChangedArgs{
			ConnectionID: job.Args.ConnectionID,
			Status:       newStatus,
		}, nil); err != nil {
			return fmt.Errorf("ingestion: insert connection.status_changed: %w", err)
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("ingestion: commit: %w", err)
	}

	log.InfoContext(ctx, "sync complete", "accounts", len(accounts), "transactions", txCount, "status", newStatus)
	return nil
}

func (w *SyncWorker) upsertAccount(
	ctx context.Context, tx pgx.Tx, householdID, connectionID string, item pluggy.Item, acc pluggy.Account,
) (string, error) {
	accountType, err := mapAccountType(acc.Subtype)
	if err != nil {
		return "", fmt.Errorf("ingestion: account %s: %w", acc.ID, err)
	}

	var accountID string
	err = tx.QueryRow(ctx, `
		insert into accounts (household_id, connection_id, source_account_id, type, institution, name, balance_cents)
		values ($1, $2, $3, $4, $5, $6, $7)
		on conflict (connection_id, source_account_id) where source_account_id is not null do update set
			balance_cents = excluded.balance_cents,
			name = excluded.name
		returning id
	`, householdID, connectionID, acc.ID, accountType, item.ConnectorName, acc.Name, toCents(acc.Balance)).
		Scan(&accountID)
	if err != nil {
		return "", fmt.Errorf("ingestion: upsert account %s: %w", acc.ID, err)
	}
	return accountID, nil
}

func (w *SyncWorker) upsertCreditCardAndBill(
	ctx context.Context, tx pgx.Tx, householdID, accountID string, acc pluggy.Account,
) error {
	cd := acc.CreditData

	closingDate, err := parsePluggyDate(cd.BalanceCloseDate)
	if err != nil {
		return fmt.Errorf("ingestion: credit card %s: %w", acc.ID, err)
	}
	dueDate, err := parsePluggyDate(cd.BalanceDueDate)
	if err != nil {
		return fmt.Errorf("ingestion: credit card %s: %w", acc.ID, err)
	}

	// closing_day/due_day are fixed calendar-day fields on credit_cards (the
	// day of month, independent of which bill); Pluggy only gives us dates
	// for the current bill, so we derive the recurring day from this one.
	if _, err := tx.Exec(ctx, `
		insert into credit_cards (account_id, household_id, limit_cents, closing_day, due_day, brand)
		values ($1, $2, $3, $4, $5, $6)
		on conflict (account_id) do update set
			limit_cents = excluded.limit_cents,
			closing_day = excluded.closing_day,
			due_day = excluded.due_day,
			brand = excluded.brand
	`, accountID, householdID, toCents(cd.CreditLimit), closingDate.Day(), dueDate.Day(), cd.Brand); err != nil {
		return fmt.Errorf("ingestion: upsert credit_cards for account %s: %w", acc.ID, err)
	}

	totalCents := toCents(-acc.Balance) // Pluggy balance is negative for amount owed
	var billID string
	err = tx.QueryRow(ctx, `
		insert into bills (household_id, card_id, ref_month, closing_date, due_date, total_cents, status)
		values ($1, $2, $3, $4, $5, $6, 'open')
		on conflict (card_id, ref_month) do update set
			closing_date = excluded.closing_date,
			due_date = excluded.due_date,
			total_cents = excluded.total_cents
		returning id
	`, householdID, accountID, refMonth(closingDate), closingDate, dueDate, totalCents).Scan(&billID)
	if err != nil {
		return fmt.Errorf("ingestion: upsert bill for account %s: %w", acc.ID, err)
	}

	if _, err := w.River.InsertTx(ctx, tx, jobs.BillUpdatedArgs{
		CardID:      accountID,
		DueDate:     dueDate.Format(pluggyDateLayout),
		ClosingDate: closingDate.Format(pluggyDateLayout),
		TotalCents:  totalCents,
	}, nil); err != nil {
		return fmt.Errorf("ingestion: insert bill.updated for account %s: %w", acc.ID, err)
	}
	return nil
}

func (w *SyncWorker) insertRawTransaction(ctx context.Context, tx pgx.Tx, accountID string, t pluggy.Transaction) error {
	rawJSON, err := json.Marshal(t)
	if err != nil {
		return fmt.Errorf("ingestion: marshal raw transaction %s: %w", t.ID, err)
	}
	sealed, err := w.Box.Seal(rawJSON)
	if err != nil {
		return fmt.Errorf("ingestion: encrypt raw transaction %s: %w", t.ID, err)
	}

	status := "posted"
	if t.Status == "PENDING" {
		status = "pending"
	}

	args := jobs.TransactionRawReceivedArgs{
		Source:      "pluggy",
		SourceTxID:  t.ID,
		AccountID:   accountID,
		AmountCents: toCents(t.Amount),
		Date:        t.Date,
		Description: t.Description,
		Status:      status,
		Raw:         base64.StdEncoding.EncodeToString(sealed),
	}
	if t.CreditCardMetadata != nil {
		args.InstallmentN = t.CreditCardMetadata.InstallmentNumber
		args.InstallmentTotal = t.CreditCardMetadata.TotalInstallments
	}

	_, err = w.River.InsertTx(ctx, tx, args, nil)
	if err != nil {
		return fmt.Errorf("ingestion: insert transaction.raw_received for %s: %w", t.ID, err)
	}
	return nil
}
