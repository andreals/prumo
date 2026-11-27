// Package jobs defines the River job args for every event in the ingestion
// pipeline's event catalog. Each type's Kind() is the event name from the
// architecture doc (e.g. "sync.requested"); River uses Kind() to route a job
// to the worker registered for it in cmd/worker.
//
// These are plain data carriers — the actual work lives in each domain
// package's Worker (internal/ingestion, internal/normalizer, ...).
package jobs

// SyncRequestedArgs is produced by the cron scheduler or the app's "atualizar"
// button, and consumed by internal/ingestion.
type SyncRequestedArgs struct {
	ConnectionID string `json:"connection_id"`
	WindowDays   int    `json:"window_days"`
}

func (SyncRequestedArgs) Kind() string { return "sync.requested" }

// ConnectionStatusChangedArgs is produced by internal/ingestion and consumed
// by internal/notifications.
type ConnectionStatusChangedArgs struct {
	ConnectionID string `json:"connection_id"`
	Status       string `json:"status"` // ok | expired | error
}

func (ConnectionStatusChangedArgs) Kind() string { return "connection.status_changed" }

// FileUploadedArgs is produced by the API once an OFX/CSV upload is
// confirmed, and consumed by internal/fileparser.
type FileUploadedArgs struct {
	ObjectPath string `json:"object_path"`
	Format     string `json:"format"` // ofx | csv
	AccountID  string `json:"account_id"`
}

func (FileUploadedArgs) Kind() string { return "file.uploaded" }

// TransactionRawReceivedArgs is produced by ingestion, fileparser, or the API
// (manual entry), and consumed by internal/normalizer.
type TransactionRawReceivedArgs struct {
	Source      string `json:"source"` // pluggy | file | manual
	SourceTxID  string `json:"source_tx_id,omitempty"`
	AccountID   string `json:"account_id"`
	AmountCents int64  `json:"amount_cents"`
	Date        string `json:"date"` // YYYY-MM-DD
	Description string `json:"description"`
	Status      string `json:"status,omitempty"` // pending | posted (default posted — file/manual sources have no pending concept)
	Raw         string `json:"raw,omitempty"`    // opaque provider payload, stored encrypted

	// Structured installment data, when the source gives it to us directly
	// (Pluggy's creditCardMetadata) instead of it only being embedded in the
	// description text (OFX/CSV, which the normalizer regex-matches as a
	// fallback — see internal/normalizer). Zero when not an installment.
	InstallmentN     int `json:"installment_n,omitempty"`
	InstallmentTotal int `json:"installment_total,omitempty"`
}

func (TransactionRawReceivedArgs) Kind() string { return "transaction.raw_received" }

// TransactionUpsertedArgs is produced by internal/normalizer, and consumed by
// internal/categorizer and the projections path (budgets/insights read
// models).
type TransactionUpsertedArgs struct {
	TransactionID string   `json:"transaction_id"`
	IsNew         bool     `json:"is_new"`
	ChangedFields []string `json:"changed_fields,omitempty"`
}

func (TransactionUpsertedArgs) Kind() string { return "transaction.upserted" }

// TransactionCategorizedArgs is produced by internal/categorizer or a manual
// correction, and consumed by internal/budgets, projections, and fed back
// into internal/categorizer to learn a rule.
type TransactionCategorizedArgs struct {
	TransactionID string  `json:"transaction_id"`
	CategoryID    string  `json:"category_id"`
	Method        string  `json:"method"` // rule | llm | manual
	Confidence    float64 `json:"confidence"`
}

func (TransactionCategorizedArgs) Kind() string { return "transaction.categorized" }

// BillUpdatedArgs is produced by internal/ingestion, and consumed by
// projections and internal/notifications.
type BillUpdatedArgs struct {
	CardID      string `json:"card_id"`
	DueDate     string `json:"due_date"`
	ClosingDate string `json:"closing_date"`
	TotalCents  int64  `json:"total_cents"`
}

func (BillUpdatedArgs) Kind() string { return "bill.updated" }

// BudgetThresholdReachedArgs is produced by internal/budgets, and consumed by
// internal/notifications.
type BudgetThresholdReachedArgs struct {
	BudgetID   string `json:"budget_id"`
	CategoryID string `json:"category_id"`
	Pct        int    `json:"pct"` // 80 | 100
	SpentCents int64  `json:"spent_cents"`
	LimitCents int64  `json:"limit_cents"`
}

func (BudgetThresholdReachedArgs) Kind() string { return "budget.threshold_reached" }

// MonthClosedArgs is produced by the scheduler on day 1, and consumed by
// internal/insights.
type MonthClosedArgs struct {
	HouseholdID string `json:"household_id"`
	Month       string `json:"month"` // YYYY-MM-01
}

func (MonthClosedArgs) Kind() string { return "month.closed" }
