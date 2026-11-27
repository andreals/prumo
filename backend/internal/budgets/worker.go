// Package budgets keeps budget_spend in sync with categorized transactions
// and raises budget.threshold_reached at 80% and 100% of a category's
// monthly limit. Implemented in sprint 5.
//
// Registered for "transaction.categorized" — see the fan-out note in
// internal/categorizer/worker.go for why only one consumer of that kind can
// be wired up until the fan-out split lands.
package budgets

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.TransactionCategorizedArgs]
	Logger *slog.Logger
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.TransactionCategorizedArgs]) error {
	// TODO(sprint-5): recompute budget_spend for the transaction's
	// category/month, and insert budget.threshold_reached once per
	// month when crossing 80% or 100%.
	w.Logger.InfoContext(ctx, "transaction.categorized received (not yet implemented)",
		"transaction_id", job.Args.TransactionID, "category_id", job.Args.CategoryID)
	return nil
}
