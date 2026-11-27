package graph

import (
	"context"
	"fmt"

	authpkg "prumo/internal/auth"
	dbpkg "prumo/internal/db"
	"prumo/internal/graph/model"
)

// loadHomeView is the real implementation behind Query.home — split out of
// resolver.go because it's long enough to want its own file. Everything
// runs inside one WithHousehold transaction (sets app.household_id for RLS —
// see the note on Resolver in resolver.go), and anywhere an is_private
// account could leak to the other household member, it's additionally
// scoped to user.ID on top of that.
func loadHomeView(ctx context.Context, pool *dbpkg.Pool, user *authpkg.User, month model.Month) (*HomeView, error) {
	view := &HomeView{Month: month, GreetingName: user.Name}

	err := pool.WithHousehold(ctx, user.HouseholdID, func(ctx context.Context, tx dbpkg.Tx) error {
		if err := loadBalanceAndFlows(ctx, tx, user, month, view); err != nil {
			return err
		}
		if err := loadSyncBadge(ctx, tx, user, view); err != nil {
			return err
		}
		if err := loadNeedsReviewCount(ctx, tx, user, view); err != nil {
			return err
		}
		if err := loadOpenBills(ctx, tx, user, view); err != nil {
			return err
		}
		if err := loadTopBudgets(ctx, tx, user, month, view); err != nil {
			return err
		}
		if err := loadRecentTransactions(ctx, tx, user, view); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return view, nil
}

func loadBalanceAndFlows(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, month model.Month, view *HomeView) error {
	var balance, income, expense int64
	err := tx.QueryRow(ctx, `
		select coalesce(sum(a.balance_cents), 0)
		from accounts a
		join connections c on c.id = a.connection_id
		where a.household_id = $1 and (a.is_private = false or c.user_id = $2)
	`, user.HouseholdID, user.ID).Scan(&balance)
	if err != nil {
		return fmt.Errorf("home: consolidated balance: %w", err)
	}

	err = tx.QueryRow(ctx, `
		select
			coalesce(sum(t.amount_cents) filter (where t.amount_cents > 0), 0),
			coalesce(sum(-t.amount_cents) filter (where t.amount_cents < 0), 0)
		from transactions t
		join accounts a on a.id = t.account_id
		join connections c on c.id = a.connection_id
		where t.household_id = $1
			and date_trunc('month', t.date) = $2::date
			and t.is_transfer = false
			and (a.is_private = false or c.user_id = $3)
	`, user.HouseholdID, month.Time, user.ID).Scan(&income, &expense)
	if err != nil {
		return fmt.Errorf("home: income/expense: %w", err)
	}

	view.ConsolidatedBalanceCents = model.Cents(balance)
	view.IncomeCents = model.Cents(income)
	view.ExpenseCents = model.Cents(expense)
	return nil
}

func loadSyncBadge(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, view *HomeView) error {
	var institutionsCount int
	var lastSyncedAt *string
	err := tx.QueryRow(ctx, `
		select count(distinct a.institution), to_char(max(c.last_synced_at), 'HH24:MI')
		from accounts a
		join connections c on c.id = a.connection_id
		where a.household_id = $1
	`, user.HouseholdID).Scan(&institutionsCount, &lastSyncedAt)
	if err != nil {
		return fmt.Errorf("home: sync badge: %w", err)
	}
	view.InstitutionsCount = institutionsCount
	view.LastSyncedAt = lastSyncedAt
	return nil
}

func loadNeedsReviewCount(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, view *HomeView) error {
	err := tx.QueryRow(ctx,
		`select count(*) from transactions where household_id = $1 and needs_review = true`,
		user.HouseholdID,
	).Scan(&view.NeedsReviewCount)
	if err != nil {
		return fmt.Errorf("home: needs review count: %w", err)
	}
	return nil
}

func loadOpenBills(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, view *HomeView) error {
	rows, err := tx.Query(ctx, `
		select b.id, b.ref_month, b.closing_date, b.due_date, b.total_cents, b.status,
			a.id, a.type, a.institution, a.name, a.balance_cents, a.is_private,
			cc.limit_cents, cc.closing_day, cc.due_day, cc.brand
		from bills b
		join credit_cards cc on cc.account_id = b.card_id
		join accounts a on a.id = cc.account_id
		join connections c on c.id = a.connection_id
		where b.household_id = $1 and b.status = 'open'
			and (a.is_private = false or c.user_id = $2)
		order by b.due_date asc
	`, user.HouseholdID, user.ID)
	if err != nil {
		return fmt.Errorf("home: open bills: %w", err)
	}
	defer rows.Close()

	for rows.Next() {
		bill, account := &Bill{}, &Account{}
		card := &CreditCard{Account: account}
		bill.Card = card
		var status, accountType string
		if err := rows.Scan(
			&bill.ID, &bill.RefMonth, &bill.ClosingDate, &bill.DueDate, &bill.TotalCents, &status,
			&account.ID, &accountType, &account.Institution, &account.Name, &account.BalanceCents, &account.IsPrivate,
			&card.LimitCents, &card.ClosingDay, &card.DueDay, &card.Brand,
		); err != nil {
			return fmt.Errorf("home: scan open bill: %w", err)
		}
		bill.Status = BillStatus(toUpperEnum(status))
		account.Type = AccountType(toUpperEnum(accountType))
		view.OpenBills = append(view.OpenBills, bill)
	}
	return rows.Err()
}

func loadTopBudgets(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, month model.Month, view *HomeView) error {
	rows, err := tx.Query(ctx, `
		select bg.id, c.id, c.name, c.kind, bg.month, bg.limit_cents, coalesce(bs.spent_cents, 0)
		from budgets bg
		join categories c on c.id = bg.category_id
		left join budget_spend bs on bs.budget_id = bg.id
		where bg.household_id = $1 and bg.month = $2::date
		order by (coalesce(bs.spent_cents, 0)::float8 / nullif(bg.limit_cents, 0)::float8) desc nulls last
		limit 3
	`, user.HouseholdID, month.Time)
	if err != nil {
		return fmt.Errorf("home: top budgets: %w", err)
	}
	defer rows.Close()

	for rows.Next() {
		budget, category := &Budget{}, &Category{}
		budget.Category = category
		if err := rows.Scan(
			&budget.ID, &category.ID, &category.Name, &category.Kind,
			&budget.Month, &budget.LimitCents, &budget.SpentCents,
		); err != nil {
			return fmt.Errorf("home: scan top budget: %w", err)
		}
		view.TopBudgets = append(view.TopBudgets, budget)
	}
	return rows.Err()
}

func loadRecentTransactions(ctx context.Context, tx dbpkg.Tx, user *authpkg.User, view *HomeView) error {
	txs, err := queryTransactions(ctx, tx, transactionQueryParams{
		householdID: user.HouseholdID,
		userID:      user.ID,
		limit:       4,
	})
	if err != nil {
		return fmt.Errorf("home: recent transactions: %w", err)
	}
	view.RecentTransactions = txs
	return nil
}

// toUpperEnum turns a lowercase DB enum value (e.g. "open") into the
// SCREAMING_CASE GraphQL enum representation gqlgen's generated UnmarshalGQL
// expects — same trick as internal/graph/resolver.go's Connections resolver.
func toUpperEnum(s string) string {
	out := make([]byte, len(s))
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c >= 'a' && c <= 'z' {
			c -= 'a' - 'A'
		}
		out[i] = c
	}
	return string(out)
}
