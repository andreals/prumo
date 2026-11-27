package auth

import (
	"context"
	"os"
	"testing"

	"github.com/jackc/pgx/v5/pgxpool"
)

// Regression test for exactly the bug the 00005 migration fixes: Resolve is
// the *first* query of a request, run before anything sets
// app.household_id — so it must work under RLS with no household context
// yet. Needs API_DATABASE_URL (the prumo_app role, not the table owner) to
// actually prove it; skips otherwise.
func TestResolveWorksWithoutHouseholdContext(t *testing.T) {
	appURL := os.Getenv("API_DATABASE_URL")
	ownerURL := os.Getenv("DATABASE_URL")
	if appURL == "" || ownerURL == "" {
		t.Skip("API_DATABASE_URL and DATABASE_URL not set — skipping live auth resolver test")
	}
	ctx := t.Context()

	ownerPool, err := pgxpool.New(ctx, ownerURL)
	if err != nil {
		t.Fatalf("connect as owner: %v", err)
	}
	t.Cleanup(func() { ownerPool.Close() })

	appPool, err := pgxpool.New(ctx, appURL)
	if err != nil {
		t.Fatalf("connect as prumo_app: %v", err)
	}
	t.Cleanup(func() { appPool.Close() })

	var householdID string
	if err := ownerPool.QueryRow(ctx,
		`insert into households (name) values ('auth-resolver-test') returning id`,
	).Scan(&householdID); err != nil {
		t.Fatalf("seed household: %v", err)
	}
	t.Cleanup(func() {
		ownerPool.Exec(context.Background(), `delete from households where id = $1`, householdID)
	})

	var userID string
	if err := ownerPool.QueryRow(ctx,
		`insert into users (household_id, firebase_uid, email, name) values ($1, 'resolver-test-uid', 'resolver-test@example.com', 'Resolver Test') returning id`,
		householdID,
	).Scan(&userID); err != nil {
		t.Fatalf("seed user: %v", err)
	}

	resolver := NewPostgresUserResolver(appPool)
	user, err := resolver.Resolve(ctx, "resolver-test-uid", "resolver-test@example.com")
	if err != nil {
		t.Fatalf("Resolve (as prumo_app, no household context set): %v", err)
	}
	if user.ID != userID || user.HouseholdID != householdID || user.Name != "Resolver Test" {
		t.Fatalf("unexpected resolved user: %+v", user)
	}
}
