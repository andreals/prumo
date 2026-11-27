// Package pluggy is a minimal client for the Meu Pluggy / Pluggy Open
// Finance API, covering exactly what internal/ingestion needs: authenticate,
// list accounts for an item, and list (paginated) transactions for an
// account within a date window. No webhook handling, no item creation (the
// architecture doc is explicit that connecting a new institution happens on
// meu.pluggy.ai, not through this backend).
package pluggy

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"sync"
	"time"
)

const defaultBaseURL = "https://api.pluggy.ai"

// apiKeyTTL is conservative — Pluggy's own expiry is usually ~2h, but
// refreshing a bit early costs nothing and avoids edge-of-expiry 401s.
const apiKeyTTL = 90 * time.Minute

type Client struct {
	baseURL      string
	clientID     string
	clientSecret string
	httpClient   *http.Client

	mu          sync.Mutex
	apiKey      string
	apiKeyIssue time.Time
}

func NewClient(clientID, clientSecret string) *Client {
	return &Client{
		baseURL:      defaultBaseURL,
		clientID:     clientID,
		clientSecret: clientSecret,
		httpClient:   &http.Client{Timeout: 30 * time.Second},
	}
}

// WithBaseURL overrides the API host — used by tests to point at an
// httptest.Server instead of the real Pluggy API.
func (c *Client) WithBaseURL(baseURL string) *Client {
	c.baseURL = baseURL
	return c
}

func (c *Client) authenticate(ctx context.Context) (string, error) {
	c.mu.Lock()
	defer c.mu.Unlock()

	if c.apiKey != "" && time.Since(c.apiKeyIssue) < apiKeyTTL {
		return c.apiKey, nil
	}

	body, err := json.Marshal(authRequest{ClientID: c.clientID, ClientSecret: c.clientSecret})
	if err != nil {
		return "", fmt.Errorf("pluggy: marshal auth request: %w", err)
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.baseURL+"/auth", bytes.NewReader(body))
	if err != nil {
		return "", fmt.Errorf("pluggy: build auth request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return "", fmt.Errorf("pluggy: auth request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("pluggy: auth returned %s", resp.Status)
	}

	var parsed authResponse
	if err := json.NewDecoder(resp.Body).Decode(&parsed); err != nil {
		return "", fmt.Errorf("pluggy: decode auth response: %w", err)
	}

	c.apiKey = parsed.APIKey
	c.apiKeyIssue = time.Now()
	return c.apiKey, nil
}

func (c *Client) do(ctx context.Context, method, path string, query url.Values, out any) error {
	apiKey, err := c.authenticate(ctx)
	if err != nil {
		return err
	}

	u := c.baseURL + path
	if query != nil {
		u += "?" + query.Encode()
	}

	req, err := http.NewRequestWithContext(ctx, method, u, nil)
	if err != nil {
		return fmt.Errorf("pluggy: build request: %w", err)
	}
	req.Header.Set("X-API-KEY", apiKey)
	req.Header.Set("Accept", "application/json")

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return fmt.Errorf("pluggy: request %s: %w", path, err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		respBody, _ := io.ReadAll(resp.Body)
		return fmt.Errorf("pluggy: %s returned %s: %s", path, resp.Status, string(respBody))
	}

	if out == nil {
		return nil
	}
	if err := json.NewDecoder(resp.Body).Decode(out); err != nil {
		return fmt.Errorf("pluggy: decode response from %s: %w", path, err)
	}
	return nil
}

func (c *Client) GetItem(ctx context.Context, itemID string) (Item, error) {
	var parsed itemResponse
	if err := c.do(ctx, http.MethodGet, "/items/"+itemID, nil, &parsed); err != nil {
		return Item{}, err
	}
	item := parsed.Item
	item.ConnectorName = parsed.Connector.Name
	return item, nil
}

func (c *Client) ListAccounts(ctx context.Context, itemID string) ([]Account, error) {
	var parsed accountsResponse
	query := url.Values{"itemId": {itemID}}
	if err := c.do(ctx, http.MethodGet, "/accounts", query, &parsed); err != nil {
		return nil, err
	}
	return parsed.Results, nil
}

// ListTransactions returns every transaction for accountID with date in
// [from, to], paginating through Pluggy's results automatically.
func (c *Client) ListTransactions(ctx context.Context, accountID string, from, to time.Time) ([]Transaction, error) {
	const pageSize = 100
	var all []Transaction

	for page := 1; ; page++ {
		query := url.Values{
			"accountId": {accountID},
			"from":      {from.Format("2006-01-02")},
			"to":        {to.Format("2006-01-02")},
			"page":      {strconv.Itoa(page)},
			"pageSize":  {strconv.Itoa(pageSize)},
		}
		var parsed transactionsResponse
		if err := c.do(ctx, http.MethodGet, "/transactions", query, &parsed); err != nil {
			return nil, err
		}
		all = append(all, parsed.Results...)
		if page >= parsed.TotalPages || len(parsed.Results) == 0 {
			break
		}
	}
	return all, nil
}
