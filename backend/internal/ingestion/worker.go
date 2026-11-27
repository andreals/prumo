// Package ingestion talks to the Meu Pluggy API and turns items/accounts/
// transactions/bills into transaction.raw_received and bill.updated events.
// Sprint 1 of the roadmap implements the Pluggy client and the sync job body;
// for now this registers the job kind so the pipeline wires together end to
// end and cmd/worker has something real to boot.
package ingestion

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type SyncWorker struct {
	river.WorkerDefaults[jobs.SyncRequestedArgs]
	Logger *slog.Logger
}

func (w *SyncWorker) Work(ctx context.Context, job *river.Job[jobs.SyncRequestedArgs]) error {
	// TODO(sprint-1): call the Pluggy client for job.Args.ConnectionID,
	// re-fetch the last job.Args.WindowDays days, and insert one
	// transaction.raw_received job per transaction plus a bill.updated job
	// per card bill, in the same DB transaction as updating
	// connections.last_synced_at.
	w.Logger.InfoContext(ctx, "sync.requested received (not yet implemented)",
		"connection_id", job.Args.ConnectionID, "window_days", job.Args.WindowDays)
	return nil
}
