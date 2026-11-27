package ingestion

import (
	"context"
	"crypto/rand"
	"encoding/base64"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/riverdriver/riverpgxv5"

	"prumo/internal/crypto"
	"prumo/internal/jobs"
	"prumo/internal/pluggy"
)

// End-to-end against a real (local) Postgres and a fake Pluggy server
// serving the same fixtures internal/pluggy's own tests use — this is the
// closest thing to "a sync actually ran" available without real Pluggy
// credentials. Needs DATABASE_URL + migrations applied; skips otherwise.
func TestSyncWorkerEndToEnd(t *testing.T) {
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		t.Skip("DATABASE_URL not set — skipping live ingestion test")
	}
	ctx := t.Context()

	pool, err := pgxpool.New(ctx, dbURL)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	// Registered before the household-delete cleanup below so it runs
	// *after* it (t.Cleanup is LIFO) — a plain `defer pool.Close()` would
	// close the pool before any t.Cleanup func got to use it.
	t.Cleanup(func() { pool.Close() })

	fixture := func(name string) http.HandlerFunc {
		data, err := os.ReadFile("../pluggy/testdata/" + name)
		if err != nil {
			t.Fatalf("read fixture %s: %v", name, err)
		}
		return func(w http.ResponseWriter, r *http.Request) {
			w.Header().Set("Content-Type", "application/json")
			_, _ = w.Write(data)
		}
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/auth", fixture("auth.json"))
	mux.HandleFunc("/items/item-123", fixture("item.json"))
	mux.HandleFunc("/accounts", fixture("accounts.json"))
	mux.HandleFunc("/transactions", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Query().Get("accountId") != "account-checking-1" {
			fixture("transactions_empty.json")(w, r)
			return
		}
		if r.URL.Query().Get("page") == "2" {
			fixture("transactions_page2.json")(w, r)
			return
		}
		fixture("transactions_page1.json")(w, r)
	})
	server := httptest.NewServer(mux)
	defer server.Close()

	// Seed a household + user + connection pointing at the fake item.
	var householdID, connectionID string
	if err := pool.QueryRow(ctx, `insert into households (name) values ('ingestion-test') returning id`).Scan(&householdID); err != nil {
		t.Fatalf("seed household: %v", err)
	}
	// t.Context() is already canceled by the time Cleanup funcs run, so this
	// uses a fresh context rather than silently failing to clean up.
	t.Cleanup(func() { pool.Exec(context.Background(), `delete from households where id = $1`, householdID) })

	var userID string
	if err := pool.QueryRow(ctx,
		`insert into users (household_id, firebase_uid, email, name) values ($1, $2, $2, 'Test') returning id`,
		householdID, "ingestion-test@example.com",
	).Scan(&userID); err != nil {
		t.Fatalf("seed user: %v", err)
	}

	if err := pool.QueryRow(ctx,
		`insert into connections (household_id, user_id, provider, pluggy_item_id, status) values ($1, $2, 'pluggy', 'item-123', 'ok') returning id`,
		householdID, userID,
	).Scan(&connectionID); err != nil {
		t.Fatalf("seed connection: %v", err)
	}

	keyBytes := make([]byte, 32)
	_, _ = rand.Read(keyBytes)
	box, err := crypto.NewBox(base64.StdEncoding.EncodeToString(keyBytes))
	if err != nil {
		t.Fatalf("new box: %v", err)
	}

	riverClient, err := river.NewClient[pgx.Tx](riverpgxv5.New(pool), &river.Config{})
	if err != nil {
		t.Fatalf("new river client: %v", err)
	}

	worker := &SyncWorker{
		Logger: slog.New(slog.NewTextHandler(os.Stderr, nil)),
		Pool:   pool,
		River:  riverClient,
		Pluggy: pluggy.NewClient("id", "secret").WithBaseURL(server.URL),
		Box:    box,
	}

	job := &river.Job[jobs.SyncRequestedArgs]{
		Args: jobs.SyncRequestedArgs{ConnectionID: connectionID, WindowDays: 15},
	}
	if err := worker.Work(ctx, job); err != nil {
		t.Fatalf("Work: %v", err)
	}

	var accountCount int
	if err := pool.QueryRow(ctx, `select count(*) from accounts where connection_id = $1`, connectionID).Scan(&accountCount); err != nil {
		t.Fatalf("count accounts: %v", err)
	}
	if accountCount != 2 {
		t.Errorf("expected 2 accounts (checking + credit), got %d", accountCount)
	}

	var billCount int
	if err := pool.QueryRow(ctx, `
		select count(*) from bills b
		join accounts a on a.id = b.card_id
		where a.connection_id = $1
	`, connectionID).Scan(&billCount); err != nil {
		t.Fatalf("count bills: %v", err)
	}
	if billCount != 1 {
		t.Errorf("expected 1 bill for the credit account, got %d", billCount)
	}

	var rawJobCount int
	if err := pool.QueryRow(ctx,
		`select count(*) from river_job where kind = 'transaction.raw_received' and args->>'account_id' in (select id::text from accounts where connection_id = $1)`,
		connectionID,
	).Scan(&rawJobCount); err != nil {
		t.Fatalf("count raw jobs: %v", err)
	}
	if rawJobCount != 3 {
		t.Errorf("expected 3 transaction.raw_received jobs (2 + 1 across the two fixture pages), got %d", rawJobCount)
	}

	var status string
	if err := pool.QueryRow(ctx, `select status from connections where id = $1`, connectionID).Scan(&status); err != nil {
		t.Fatalf("read connection status: %v", err)
	}
	if status != "ok" {
		t.Errorf("expected connection status 'ok', got %q", status)
	}
}
