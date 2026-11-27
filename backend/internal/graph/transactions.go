package graph

import (
	"context"
	"database/sql"
	"encoding/base64"
	"fmt"
	"strings"
	"time"

	authpkg "prumo/internal/auth"
	dbpkg "prumo/internal/db"
	"prumo/internal/graph/model"
)

const defaultTransactionsPageSize = 20

// loadTransactions is Query.transactions: keyset pagination (ordered by
// date desc, id desc, which is stable even as new transactions land
// out of order from a sync) over whatever TransactionFilter narrows it to.
func loadTransactions(
	ctx context.Context, pool *dbpkg.Pool, user *authpkg.User,
	filter *TransactionFilter, after *string, first *int,
) (*TransactionConnection, error) {
	limit := defaultTransactionsPageSize
	if first != nil && *first > 0 {
		limit = *first
	}

	var afterDate *time.Time
	var afterID string
	if after != nil {
		d, id, err := decodeTransactionCursor(*after)
		if err != nil {
			return nil, fmt.Errorf("transactions: invalid cursor: %w", err)
		}
		afterDate, afterID = &d, id
	}

	// Fetch one extra row to know whether there's a next page without a
	// separate count query.
	var txs []*Transaction
	err := pool.WithHousehold(ctx, user.HouseholdID, func(ctx context.Context, tx dbpkg.Tx) error {
		var err error
		txs, err = queryTransactions(ctx, tx, transactionQueryParams{
			householdID: user.HouseholdID,
			userID:      user.ID,
			filter:      filter,
			afterDate:   afterDate,
			afterID:     afterID,
			limit:       limit + 1,
		})
		return err
	})
	if err != nil {
		return nil, fmt.Errorf("transactions: %w", err)
	}

	hasNextPage := len(txs) > limit
	if hasNextPage {
		txs = txs[:limit]
	}

	edges := make([]*TransactionEdge, 0, len(txs))
	for _, tx := range txs {
		edges = append(edges, &TransactionEdge{
			Cursor: encodeTransactionCursor(tx.Date, tx.ID),
			Node:   tx,
		})
	}

	pageInfo := &PageInfo{HasNextPage: hasNextPage}
	if len(edges) > 0 {
		cursor := edges[len(edges)-1].Cursor
		pageInfo.EndCursor = &cursor
	}

	return &TransactionConnection{Edges: edges, PageInfo: pageInfo}, nil
}

func encodeTransactionCursor(date model.Date, id string) string {
	raw := date.Time.Format("2006-01-02") + "|" + id
	return base64.StdEncoding.EncodeToString([]byte(raw))
}

func decodeTransactionCursor(cursor string) (time.Time, string, error) {
	raw, err := base64.StdEncoding.DecodeString(cursor)
	if err != nil {
		return time.Time{}, "", err
	}
	parts := strings.SplitN(string(raw), "|", 2)
	if len(parts) != 2 {
		return time.Time{}, "", fmt.Errorf("malformed cursor")
	}
	d, err := time.Parse("2006-01-02", parts[0])
	if err != nil {
		return time.Time{}, "", err
	}
	return d, parts[1], nil
}

type transactionQueryParams struct {
	householdID string
	userID      string
	filter      *TransactionFilter
	afterDate   *time.Time
	afterID     string
	limit       int
}

// queryTransactions is the one place that builds the transactions+account+
// category+merchant join — used by both Query.transactions (with filters
// and pagination) and the Início screen's "últimas transações" (plain,
// limit 4, see home.go).
func queryTransactions(ctx context.Context, tx dbpkg.Tx, p transactionQueryParams) ([]*Transaction, error) {
	query := strings.Builder{}
	query.WriteString(`
		select t.id, t.date, t.amount_cents, t.description_raw, t.description_clean,
			t.needs_review, t.is_transfer, t.installment_n, t.installment_total, t.category_method,
			a.id, a.type, a.institution, a.name, a.balance_cents, a.is_private,
			cat.id, cat.parent_id, cat.name, cat.icon, cat.kind,
			mer.name
		from transactions t
		join accounts a on a.id = t.account_id
		join connections c on c.id = a.connection_id
		left join categories cat on cat.id = t.category_id
		left join merchants mer on mer.id = t.merchant_id
		where t.household_id = $1
			and (a.is_private = false or c.user_id = $2)
	`)
	args := []any{p.householdID, p.userID}
	arg := func(v any) string {
		args = append(args, v)
		return fmt.Sprintf("$%d", len(args))
	}

	if p.filter != nil {
		if p.filter.AccountID != nil {
			query.WriteString(" and a.id = " + arg(*p.filter.AccountID))
		}
		if p.filter.CategoryID != nil {
			query.WriteString(" and cat.id = " + arg(*p.filter.CategoryID))
		}
		if p.filter.From != nil {
			query.WriteString(" and t.date >= " + arg(p.filter.From.Time))
		}
		if p.filter.To != nil {
			query.WriteString(" and t.date <= " + arg(p.filter.To.Time))
		}
		if p.filter.NeedsReview != nil {
			query.WriteString(" and t.needs_review = " + arg(*p.filter.NeedsReview))
		}
	}

	if p.afterDate != nil {
		query.WriteString(fmt.Sprintf(" and (t.date, t.id) < (%s, %s)", arg(*p.afterDate), arg(p.afterID)))
	}

	query.WriteString(" order by t.date desc, t.id desc limit " + arg(p.limit))

	rows, err := tx.Query(ctx, query.String(), args...)
	if err != nil {
		return nil, fmt.Errorf("query transactions: %w", err)
	}
	defer rows.Close()

	var out []*Transaction
	for rows.Next() {
		// Named `row` rather than `tx` so it can't be mistaken for (or
		// accidentally shadow) this function's dbpkg.Tx parameter above.
		row, err := scanTransaction(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, row)
	}
	return out, rows.Err()
}

// rowScanner is the subset of pgx.Rows this file needs — narrow so
// scanTransaction doesn't have to import pgx just for the type.
type rowScanner interface {
	Scan(dest ...any) error
}

func scanTransaction(row rowScanner) (*Transaction, error) {
	tx := &Transaction{Account: &Account{}}
	var (
		descriptionClean, categoryMethod, merchantName sql.NullString
		categoryID, categoryParentID, categoryName     sql.NullString
		categoryIcon, categoryKind                     sql.NullString
		installmentN, installmentTotal                 sql.NullInt32
		accountType                                    string
	)

	err := row.Scan(
		&tx.ID, &tx.Date, &tx.AmountCents, &tx.DescriptionRaw, &descriptionClean,
		&tx.NeedsReview, &tx.IsTransfer, &installmentN, &installmentTotal, &categoryMethod,
		&tx.Account.ID, &accountType, &tx.Account.Institution, &tx.Account.Name,
		&tx.Account.BalanceCents, &tx.Account.IsPrivate,
		&categoryID, &categoryParentID, &categoryName, &categoryIcon, &categoryKind,
		&merchantName,
	)
	if err != nil {
		return nil, fmt.Errorf("scan transaction: %w", err)
	}
	tx.Account.Type = AccountType(toUpperEnum(accountType))

	if descriptionClean.Valid {
		tx.DescriptionClean = &descriptionClean.String
	}
	if merchantName.Valid {
		tx.MerchantName = &merchantName.String
	}
	if categoryMethod.Valid {
		m := CategoryMethod(toUpperEnum(categoryMethod.String))
		tx.CategoryMethod = &m
	}
	if installmentN.Valid {
		n := int(installmentN.Int32)
		tx.InstallmentN = &n
	}
	if installmentTotal.Valid {
		n := int(installmentTotal.Int32)
		tx.InstallmentTotal = &n
	}
	if categoryID.Valid {
		tx.Category = &Category{
			ID:   categoryID.String,
			Name: categoryName.String,
			Kind: categoryKind.String,
		}
		if categoryParentID.Valid {
			tx.Category.ParentID = &categoryParentID.String
		}
		if categoryIcon.Valid {
			tx.Category.Icon = &categoryIcon.String
		}
	}
	return tx, nil
}
