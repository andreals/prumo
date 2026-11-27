// Package notifications sends push notifications via FCM for budget
// thresholds, bills coming due, and expired connections. Implemented in
// sprint 5/6. Each consumed kind needs its own Worker type because River
// dispatches by concrete job args type.
package notifications

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

// BudgetThresholdWorker pushes "você passou de 80%/100% do orçamento de X".
type BudgetThresholdWorker struct {
	river.WorkerDefaults[jobs.BudgetThresholdReachedArgs]
	Logger *slog.Logger
}

func (w *BudgetThresholdWorker) Work(ctx context.Context, job *river.Job[jobs.BudgetThresholdReachedArgs]) error {
	// TODO(sprint-5): send FCM push to every household member.
	w.Logger.InfoContext(ctx, "budget.threshold_reached received (not yet implemented)",
		"budget_id", job.Args.BudgetID, "pct", job.Args.Pct)
	return nil
}

// ConnectionStatusWorker pushes "conexão expirada, reconecte no Meu Pluggy".
type ConnectionStatusWorker struct {
	river.WorkerDefaults[jobs.ConnectionStatusChangedArgs]
	Logger *slog.Logger
}

func (w *ConnectionStatusWorker) Work(ctx context.Context, job *river.Job[jobs.ConnectionStatusChangedArgs]) error {
	// TODO(sprint-6): send FCM push only when status transitions to expired/error.
	w.Logger.InfoContext(ctx, "connection.status_changed received (not yet implemented)",
		"connection_id", job.Args.ConnectionID, "status", job.Args.Status)
	return nil
}

// BillDueWorker pushes "fatura vence em 3 dias".
type BillDueWorker struct {
	river.WorkerDefaults[jobs.BillUpdatedArgs]
	Logger *slog.Logger
}

func (w *BillDueWorker) Work(ctx context.Context, job *river.Job[jobs.BillUpdatedArgs]) error {
	// TODO(sprint-4/5): schedule/send the "vence em 3 dias" push for job.Args.DueDate.
	w.Logger.InfoContext(ctx, "bill.updated received (not yet implemented)",
		"card_id", job.Args.CardID, "due_date", job.Args.DueDate)
	return nil
}
