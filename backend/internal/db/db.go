// Package db owns the Postgres connection pool and the household-scoped
// session variable that activates Row Level Security per request.
package db

import (
	"context"
	"fmt"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Pool struct {
	*pgxpool.Pool
}

// Tx is the transaction handle passed to WithHousehold callbacks.
type Tx = pgx.Tx

func NewPool(ctx context.Context, databaseURL string) (*Pool, error) {
	pool, err := pgxpool.New(ctx, databaseURL)
	if err != nil {
		return nil, fmt.Errorf("db: new pool: %w", err)
	}
	if err := pool.Ping(ctx); err != nil {
		return nil, fmt.Errorf("db: ping: %w", err)
	}
	return &Pool{pool}, nil
}

// WithHousehold runs fn inside a transaction with app.household_id set for the
// session, which Postgres RLS policies key off of. Every query that touches a
// household-scoped table must go through this so a household can never read
// another household's rows, even by a bug in a handler.
func (p *Pool) WithHousehold(ctx context.Context, householdID string, fn func(ctx context.Context, tx Tx) error) error {
	tx, err := p.Begin(ctx)
	if err != nil {
		return fmt.Errorf("db: begin: %w", err)
	}
	defer tx.Rollback(ctx)

	if _, err := tx.Exec(ctx, "select set_config('app.household_id', $1, true)", householdID); err != nil {
		return fmt.Errorf("db: set household context: %w", err)
	}

	if err := fn(ctx, tx); err != nil {
		return err
	}

	return tx.Commit(ctx)
}
