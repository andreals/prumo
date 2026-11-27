package graph

// THIS CODE WILL BE UPDATED WITH SCHEMA CHANGES. PREVIOUS IMPLEMENTATION FOR SCHEMA CHANGES WILL BE KEPT IN THE COMMENT SECTION. IMPLEMENTATION FOR UNCHANGED SCHEMA WILL BE KEPT.
//
// gqlgen regenerates the `Resolver` struct itself from scratch on every
// `make gqlgen` run — it does NOT merge custom fields into it, unlike
// method bodies. If a future regen leaves `type Resolver struct{}` here
// with Pool/River stripped (and the old version pasted into a "!!! WARNING
// !!!" comment block at the end of the file), re-apply this block and
// delete that comment; nothing else in this file should need to change.

import (
	"context"
	"errors"
	"fmt"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/rivertype"

	authpkg "prumo/internal/auth"
	dbpkg "prumo/internal/db"
	"prumo/internal/graph/model"
	"prumo/internal/jobs"
)

// Resolver holds everything resolvers need to talk to the rest of the
// backend. It is intentionally thin — business logic belongs in the
// internal/<domain> packages, not here.
//
// Every query against a household-scoped table MUST go through
// Pool.WithHousehold (internal/db) so RLS's household_isolation policy
// actually applies — this isn't optional defense in depth, it's the entire
// isolation boundary now that cmd/api connects as the non-owner prumo_app
// role (see migrations/00002_app_role.sql). A plain r.Pool.Query/QueryRow
// against transactions/accounts/budgets/bills/connections/etc. will just
// silently return zero rows, because current_setting('app.household_id')
// was never set for that query.
type Resolver struct {
	Pool  *dbpkg.Pool
	River *river.Client[pgx.Tx]
}

var errNotImplemented = errors.New("not implemented yet — see README roadmap for which sprint adds this")

// Categorize is the resolver for the categorize field.
func (r *mutationResolver) Categorize(ctx context.Context, txID string, categoryID string, createRule *bool) (*Transaction, error) {
	// TODO(sprint-3): update transactions.category_id/category_method=manual,
	// insert a transaction.categorized job, optionally create a learned rule.
	return nil, errNotImplemented
}

// MarkReviewed is the resolver for the markReviewed field.
func (r *mutationResolver) MarkReviewed(ctx context.Context, txIds []string) (bool, error) {
	// TODO(sprint-3): clear needs_review for the given transaction ids.
	return false, errNotImplemented
}

// CreateTransaction is the resolver for the createTransaction field.
func (r *mutationResolver) CreateTransaction(ctx context.Context, input CreateTransactionInput) (*Transaction, error) {
	// TODO(sprint-1/6): insert a transaction.raw_received job with source=manual.
	return nil, errNotImplemented
}

// UploadURL is the resolver for the uploadUrl field.
func (r *mutationResolver) UploadURL(ctx context.Context, accountID string, format string) (*UploadTarget, error) {
	// TODO(sprint-6): issue a signed S3 PUT URL for the OFX/CSV upload.
	return nil, errNotImplemented
}

// RequestSync is the resolver for the requestSync field.
func (r *mutationResolver) RequestSync(ctx context.Context, connectionID *string) (bool, error) {
	user, err := authpkg.FromContext(ctx)
	if err != nil {
		return false, err
	}

	var connectionIDs []string
	if connectionID != nil {
		connectionIDs = []string{*connectionID}
	} else {
		err := r.Pool.WithHousehold(ctx, user.HouseholdID, func(ctx context.Context, tx dbpkg.Tx) error {
			rows, err := tx.Query(ctx,
				`select id from connections where household_id = $1 and provider = 'pluggy' and status = 'ok'`,
				user.HouseholdID,
			)
			if err != nil {
				return fmt.Errorf("list connections: %w", err)
			}
			defer rows.Close()
			for rows.Next() {
				var id string
				if err := rows.Scan(&id); err != nil {
					return err
				}
				connectionIDs = append(connectionIDs, id)
			}
			return rows.Err()
		})
		if err != nil {
			return false, err
		}
	}

	for _, id := range connectionIDs {
		if _, err := r.River.Insert(ctx, jobs.SyncRequestedArgs{ConnectionID: id, WindowDays: 15}, &river.InsertOpts{
			UniqueOpts: river.UniqueOpts{ByArgs: true, ByState: rivertype.UniqueOptsByStateDefault()},
		}); err != nil {
			return false, fmt.Errorf("insert sync.requested: %w", err)
		}
	}
	return true, nil
}

// UpsertBudget is the resolver for the upsertBudget field.
func (r *mutationResolver) UpsertBudget(ctx context.Context, input UpsertBudgetInput) (*Budget, error) {
	// TODO(sprint-5): upsert into budgets, keyed by (household_id, category_id, month).
	return nil, errNotImplemented
}

// UpsertRule is the resolver for the upsertRule field.
func (r *mutationResolver) UpsertRule(ctx context.Context, input UpsertRuleInput) (*Rule, error) {
	// TODO(sprint-3): upsert into rules.
	return nil, errNotImplemented
}

// UpsertCategory is the resolver for the upsertCategory field.
func (r *mutationResolver) UpsertCategory(ctx context.Context, input UpsertCategoryInput) (*Category, error) {
	// TODO(sprint-3): upsert into categories.
	return nil, errNotImplemented
}

// Health is the resolver for the health field. Real and unauthenticated —
// used for Railway healthchecks.
func (r *queryResolver) Health(ctx context.Context) (string, error) {
	if err := r.Pool.Ping(ctx); err != nil {
		return "", fmt.Errorf("db unreachable: %w", err)
	}
	return "ok", nil
}

// Me is the resolver for the me field. Real: this is the Sprint 0
// "você loga no app e a api responde um me autenticado" milestone.
func (r *queryResolver) Me(ctx context.Context) (*User, error) {
	user, err := authpkg.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	return &User{
		ID:          user.ID,
		Email:       user.Email,
		Name:        user.Name,
		HouseholdID: user.HouseholdID,
	}, nil
}

// Home is the resolver for the home field.
func (r *queryResolver) Home(ctx context.Context, month model.Month) (*HomeView, error) {
	user, err := authpkg.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	return loadHomeView(ctx, r.Pool, user, month)
}

// Transactions is the resolver for the transactions field.
func (r *queryResolver) Transactions(ctx context.Context, filter *TransactionFilter, after *string, first *int) (*TransactionConnection, error) {
	user, err := authpkg.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	return loadTransactions(ctx, r.Pool, user, filter, after, first)
}

// Cards is the resolver for the cards field.
func (r *queryResolver) Cards(ctx context.Context) ([]*CreditCard, error) {
	// TODO(sprint-4): list credit_cards for the household.
	return nil, errNotImplemented
}

// Bill is the resolver for the bill field.
func (r *queryResolver) Bill(ctx context.Context, cardID string, month model.Month) (*Bill, error) {
	// TODO(sprint-4): fetch bill + projected installments for cardID/month.
	return nil, errNotImplemented
}

// Budgets is the resolver for the budgets field.
func (r *queryResolver) Budgets(ctx context.Context, month model.Month) ([]*Budget, error) {
	// TODO(sprint-5): list budgets + budget_spend for the household/month.
	return nil, errNotImplemented
}

// MonthSummary is the resolver for the monthSummary field.
func (r *queryResolver) MonthSummary(ctx context.Context, month model.Month) (*MonthSummary, error) {
	// TODO: read the snapshot internal/insights writes on month.closed.
	return nil, errNotImplemented
}

// Connections is the resolver for the connections field. Real: lists the
// household's connections so the Conexões screen has something to show.
func (r *queryResolver) Connections(ctx context.Context) ([]*Connection, error) {
	user, err := authpkg.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	var out []*Connection
	err = r.Pool.WithHousehold(ctx, user.HouseholdID, func(ctx context.Context, tx dbpkg.Tx) error {
		rows, err := tx.Query(ctx,
			`select id, provider, status, last_synced_at from connections where household_id = $1 order by created_at`,
			user.HouseholdID,
		)
		if err != nil {
			return fmt.Errorf("list connections: %w", err)
		}
		defer rows.Close()

		for rows.Next() {
			var (
				id, provider, status string
				lastSyncedAt         *string
			)
			if err := rows.Scan(&id, &provider, &status, &lastSyncedAt); err != nil {
				return err
			}
			out = append(out, &Connection{
				ID:           id,
				Provider:     ConnectionProvider(strings.ToUpper(provider)),
				Status:       ConnectionStatus(strings.ToUpper(status)),
				LastSyncedAt: lastSyncedAt,
			})
		}
		return rows.Err()
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// Mutation returns MutationResolver implementation.
func (r *Resolver) Mutation() MutationResolver { return &mutationResolver{r} }

// Query returns QueryResolver implementation.
func (r *Resolver) Query() QueryResolver { return &queryResolver{r} }

type (
	mutationResolver struct{ *Resolver }
	queryResolver    struct{ *Resolver }
)
