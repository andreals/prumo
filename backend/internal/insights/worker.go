// Package insights builds the month-end summary (top categories, variation
// vs previous month, biggest expenses) as a snapshot, consumed by the
// monthSummary GraphQL query. Out of MVP scope per the roadmap until the
// scheduler starts firing month.closed; this registers the job kind so the
// rest of the pipeline has somewhere to send it.
package insights

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.MonthClosedArgs]
	Logger *slog.Logger
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.MonthClosedArgs]) error {
	// TODO: compute top categories, MoM variation and biggest expenses for
	// job.Args.HouseholdID / job.Args.Month, and store as a snapshot.
	w.Logger.InfoContext(ctx, "month.closed received (not yet implemented)",
		"household_id", job.Args.HouseholdID, "month", job.Args.Month)
	return nil
}
