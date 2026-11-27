package pluggy

import (
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"
)

// serveFixture reads testdata/<name> and writes it as the response body —
// "testes sobre respostas gravadas" per the Sprint 1 checklist: these are
// hand-written to match Pluggy's documented shape, not pulled from a live
// account (no credentials exist yet), but they pin down exactly what this
// client expects to parse.
func serveFixture(t *testing.T, name string) []byte {
	t.Helper()
	data, err := os.ReadFile("testdata/" + name)
	if err != nil {
		t.Fatalf("read fixture %s: %v", name, err)
	}
	return data
}

func newTestServer(t *testing.T, handlers map[string]http.HandlerFunc) *httptest.Server {
	t.Helper()
	mux := http.NewServeMux()
	for path, h := range handlers {
		mux.HandleFunc(path, h)
	}
	server := httptest.NewServer(mux)
	t.Cleanup(server.Close)
	return server
}

func jsonHandler(t *testing.T, fixture string) http.HandlerFunc {
	body := serveFixture(t, fixture)
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write(body)
	}
}

func TestAuthenticateCachesAPIKey(t *testing.T) {
	calls := 0
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth": func(w http.ResponseWriter, r *http.Request) {
			calls++
			jsonHandler(t, "auth.json")(w, r)
		},
	})

	client := NewClient("client-id", "client-secret").WithBaseURL(server.URL)

	key1, err := client.authenticate(t.Context())
	if err != nil {
		t.Fatalf("authenticate: %v", err)
	}
	key2, err := client.authenticate(t.Context())
	if err != nil {
		t.Fatalf("authenticate (cached): %v", err)
	}

	if key1 != "test-api-key-abc123" || key2 != key1 {
		t.Fatalf("unexpected api keys: %q, %q", key1, key2)
	}
	if calls != 1 {
		t.Fatalf("expected auth to be called once (cached on second call), got %d calls", calls)
	}
}

func TestAuthenticateRefreshesExpiredKey(t *testing.T) {
	calls := 0
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth": func(w http.ResponseWriter, r *http.Request) {
			calls++
			jsonHandler(t, "auth.json")(w, r)
		},
	})

	client := NewClient("client-id", "client-secret").WithBaseURL(server.URL)
	if _, err := client.authenticate(t.Context()); err != nil {
		t.Fatalf("authenticate: %v", err)
	}

	// Force the cached key to look stale instead of waiting out apiKeyTTL.
	client.apiKeyIssue = time.Now().Add(-apiKeyTTL - time.Minute)

	if _, err := client.authenticate(t.Context()); err != nil {
		t.Fatalf("authenticate (refresh): %v", err)
	}
	if calls != 2 {
		t.Fatalf("expected auth to be called twice after expiry, got %d calls", calls)
	}
}

func TestGetItem(t *testing.T) {
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth":           jsonHandler(t, "auth.json"),
		"/items/item-123": jsonHandler(t, "item.json"),
	})
	client := NewClient("id", "secret").WithBaseURL(server.URL)

	item, err := client.GetItem(t.Context(), "item-123")
	if err != nil {
		t.Fatalf("GetItem: %v", err)
	}
	if item.ID != "item-123" || item.Status != "UPDATED" || item.ConnectorName != "Nubank" {
		t.Fatalf("unexpected item: %+v", item)
	}
}

func TestListAccounts(t *testing.T) {
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth":     jsonHandler(t, "auth.json"),
		"/accounts": jsonHandler(t, "accounts.json"),
	})
	client := NewClient("id", "secret").WithBaseURL(server.URL)

	accounts, err := client.ListAccounts(t.Context(), "item-123")
	if err != nil {
		t.Fatalf("ListAccounts: %v", err)
	}
	if len(accounts) != 2 {
		t.Fatalf("expected 2 accounts, got %d", len(accounts))
	}
	checking, credit := accounts[0], accounts[1]
	if checking.Type != "BANK" || checking.Subtype != "CHECKING_ACCOUNT" {
		t.Fatalf("unexpected checking account: %+v", checking)
	}
	if credit.CreditData == nil || credit.CreditData.BalanceDueDate != "2026-12-10" {
		t.Fatalf("unexpected credit account: %+v", credit)
	}
}

func TestListTransactionsPaginates(t *testing.T) {
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth": jsonHandler(t, "auth.json"),
		"/transactions": func(w http.ResponseWriter, r *http.Request) {
			page := r.URL.Query().Get("page")
			if page == "2" {
				jsonHandler(t, "transactions_page2.json")(w, r)
				return
			}
			jsonHandler(t, "transactions_page1.json")(w, r)
		},
	})
	client := NewClient("id", "secret").WithBaseURL(server.URL)

	from := time.Date(2026, 11, 1, 0, 0, 0, 0, time.UTC)
	to := time.Date(2026, 11, 30, 0, 0, 0, 0, time.UTC)
	txs, err := client.ListTransactions(t.Context(), "account-checking-1", from, to)
	if err != nil {
		t.Fatalf("ListTransactions: %v", err)
	}
	if len(txs) != 3 {
		t.Fatalf("expected 3 transactions across both pages, got %d", len(txs))
	}
	if txs[2].ID != "tx-3" || txs[2].CreditCardMetadata == nil || txs[2].CreditCardMetadata.InstallmentNumber != 2 {
		t.Fatalf("unexpected installment transaction: %+v", txs[2])
	}
}

func TestDoReturnsErrorOnNon200(t *testing.T) {
	server := newTestServer(t, map[string]http.HandlerFunc{
		"/auth": jsonHandler(t, "auth.json"),
		"/items/missing": func(w http.ResponseWriter, r *http.Request) {
			w.WriteHeader(http.StatusNotFound)
			_, _ = w.Write([]byte(`{"message":"not found"}`))
		},
	})
	client := NewClient("id", "secret").WithBaseURL(server.URL)

	if _, err := client.GetItem(t.Context(), "missing"); err == nil {
		t.Fatalf("expected error for 404 response")
	}
}
