package pluggy

import "time"

// These shapes follow Pluggy's public API (https://docs.pluggy.ai) as best
// recalled — NOT verified against a live account or current docs, since
// this backend has no Pluggy credentials yet. Before the first real sync,
// diff these structs against a live response and fix field names/types;
// the client_test.go fixtures are a reasonable starting point for what to
// expect, not a guarantee of what Pluggy actually returns today.

type authRequest struct {
	ClientID     string `json:"clientId"`
	ClientSecret string `json:"clientSecret"`
}

type authResponse struct {
	APIKey string `json:"apiKey"`
}

type Item struct {
	ID              string    `json:"id"`
	Status          string    `json:"status"` // UPDATED | UPDATING | LOGIN_ERROR | OUTDATED | ...
	ExecutionStatus string    `json:"executionStatus"`
	LastUpdatedAt   time.Time `json:"lastUpdatedAt"`
	ConnectorName   string    `json:"-"` // filled in from the embedded connector object, not top-level
}

type itemResponse struct {
	Item
	Connector struct {
		Name string `json:"name"`
	} `json:"connector"`
}

// CreditData holds the credit-card-specific fields Pluggy attaches to a
// CREDIT account. There is no separate "bills" endpoint being assumed here
// on purpose — see the package doc comment.
type CreditData struct {
	Level                string  `json:"level"`
	Brand                string  `json:"brand"`
	BalanceCloseDate     string  `json:"balanceCloseDate"` // YYYY-MM-DD
	BalanceDueDate       string  `json:"balanceDueDate"`   // YYYY-MM-DD
	AvailableCreditLimit float64 `json:"availableCreditLimit"`
	CreditLimit          float64 `json:"creditLimit"`
	MinimumPayment       float64 `json:"minimumPayment"`
}

type Account struct {
	ID           string      `json:"id"`
	ItemID       string      `json:"itemId"`
	Type         string      `json:"type"`    // BANK | CREDIT
	Subtype      string      `json:"subtype"` // CHECKING_ACCOUNT | SAVINGS_ACCOUNT | CREDIT_CARD
	Number       string      `json:"number"`
	Name         string      `json:"name"`
	Balance      float64     `json:"balance"`
	CurrencyCode string      `json:"currencyCode"`
	CreditData   *CreditData `json:"creditData,omitempty"`
}

type accountsResponse struct {
	Results []Account `json:"results"`
}

type CreditCardMetadata struct {
	InstallmentNumber int     `json:"installmentNumber"`
	TotalInstallments int     `json:"totalInstallments"`
	TotalAmount       float64 `json:"totalAmount"`
}

type Transaction struct {
	ID                 string              `json:"id"`
	AccountID          string              `json:"accountId"`
	Date               string              `json:"date"` // YYYY-MM-DD
	Description        string              `json:"description"`
	DescriptionRaw     string              `json:"descriptionRaw"`
	Amount             float64             `json:"amount"` // negative = debit, matching Pluggy's sign convention
	Type               string              `json:"type"`   // DEBIT | CREDIT
	Status             string              `json:"status"` // POSTED | PENDING
	Category           string              `json:"category"`
	CreditCardMetadata *CreditCardMetadata `json:"creditCardMetadata,omitempty"`
}

type transactionsResponse struct {
	Total      int           `json:"total"`
	TotalPages int           `json:"totalPages"`
	Page       int           `json:"page"`
	Results    []Transaction `json:"results"`
}
