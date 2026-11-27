// Package categorizer applies the layered categorization: household rules,
// then known merchant, then the provider's own category hint, then an LLM
// call with structured output (cached by description_clean) as the long
// tail. A manual correction creates a learned rule. Implemented in sprint 3.
package categorizer

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.TransactionUpsertedArgs]
	Logger *slog.Logger
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.TransactionUpsertedArgs]) error {
	// TODO(sprint-3): run rules -> merchant -> provider hint -> LLM, write
	// category_id/category_method/confidence, flag needs_review when
	// confidence < 0.7, then insert transaction.categorized.
	w.Logger.InfoContext(ctx, "transaction.upserted received (not yet implemented)",
		"transaction_id", job.Args.TransactionID, "is_new", job.Args.IsNew)
	return nil
}

// CorrectionWorker handles the manual-correction path: the API inserts a
// transaction.categorized job directly (method=manual) when the person picks
// a category in the review queue, and this worker turns that into a learned
// rule when the user asked for one.
//
// NOT registered in cmd/worker yet: transaction.categorized also has
// internal/budgets as a consumer, and River only allows one Worker per job
// kind. Wiring this up for real means following the "fan-out" rule from the
// architecture doc — the producer inserts one job per consumer, using a
// consumer-qualified kind (e.g. "budgets:transaction.categorized" and
// "categorizer:transaction.categorized") instead of a single shared kind.
type CorrectionWorker struct {
	river.WorkerDefaults[jobs.TransactionCategorizedArgs]
	Logger *slog.Logger
}

func (w *CorrectionWorker) Work(ctx context.Context, job *river.Job[jobs.TransactionCategorizedArgs]) error {
	// TODO(sprint-3): if method == "manual" and the mutation asked for a
	// rule, create a `rules` row with created_from = "learned".
	w.Logger.InfoContext(ctx, "transaction.categorized received (not yet implemented)",
		"transaction_id", job.Args.TransactionID, "method", job.Args.Method)
	return nil
}
