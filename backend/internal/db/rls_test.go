package db

import (
	"context"
	"os"
	"testing"

	"github.com/jackc/pgx/v5/pgxpool"
)

// Exercises the exact guarantee the architecture doc calls for under
// "Segurança": RLS by household_id, with a test that tries to read another
// household's data. Needs a live Postgres with both migrations applied
// (`make migrate-up`) — skips instead of failing when that isn't set up, so
// `go test ./...` still works offline; CI sets both env vars.
func TestHouseholdIsolation(t *testing.T) {
	ownerURL := os.Getenv("DATABASE_URL")
	appURL := os.Getenv("API_DATABASE_URL")
	if ownerURL == "" || appURL == "" {
		t.Skip("DATABASE_URL and API_DATABASE_URL not set — skipping live RLS test")
	}

	ctx := t.Context()

	ownerPool, err := pgxpool.New(ctx, ownerURL)
	if err != nil {
		t.Fatalf("connect as owner: %v", err)
	}
	// Registered before the household-delete cleanup below so it runs
	// *after* it (t.Cleanup is LIFO) — a plain `defer ownerPool.Close()`
	// would close the pool before any t.Cleanup func got to use it, since
	// defers in the test body run before the test's Cleanup funcs do.
	t.Cleanup(func() { ownerPool.Close() })

	appPool, err := pgxpool.New(ctx, appURL)
	if err != nil {
		t.Fatalf("connect as prumo_app: %v", err)
	}
	t.Cleanup(func() { appPool.Close() })

	var householdA, householdB string
	if err := ownerPool.QueryRow(ctx,
		`insert into households (name) values ('rls-test-a') returning id`,
	).Scan(&householdA); err != nil {
		t.Fatalf("seed household A: %v", err)
	}
	if err := ownerPool.QueryRow(ctx,
		`insert into households (name) values ('rls-test-b') returning id`,
	).Scan(&householdB); err != nil {
		t.Fatalf("seed household B: %v", err)
	}
	// t.Context() is already canceled by the time Cleanup funcs run, so this
	// uses a fresh context rather than silently failing to clean up.
	t.Cleanup(func() {
		ownerPool.Exec(context.Background(), `delete from households where id in ($1, $2)`, householdA, householdB)
	})

	var categoryA string
	if err := ownerPool.QueryRow(ctx,
		`insert into categories (household_id, name, kind) values ($1, 'Categoria A', 'expense') returning id`,
		householdA,
	).Scan(&categoryA); err != nil {
		t.Fatalf("seed category for household A: %v", err)
	}

	appPoolWrapper := &Pool{appPool}

	// Scoped to household A: sees its own category.
	err = appPoolWrapper.WithHousehold(ctx, householdA, func(ctx context.Context, tx Tx) error {
		var count int
		if err := tx.QueryRow(ctx, `select count(*) from categories where id = $1`, categoryA).Scan(&count); err != nil {
			return err
		}
		if count != 1 {
			t.Errorf("household A should see its own category, got count=%d", count)
		}
		return nil
	})
	if err != nil {
		t.Fatalf("WithHousehold(A): %v", err)
	}

	// Scoped to household B: must NOT see household A's category.
	err = appPoolWrapper.WithHousehold(ctx, householdB, func(ctx context.Context, tx Tx) error {
		var count int
		if err := tx.QueryRow(ctx, `select count(*) from categories where id = $1`, categoryA).Scan(&count); err != nil {
			return err
		}
		if count != 0 {
			t.Errorf("household B leaked household A's category: count=%d, want 0", count)
		}
		return nil
	})
	if err != nil {
		t.Fatalf("WithHousehold(B): %v", err)
	}
}
