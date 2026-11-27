// Package normalizer cleans descriptions, resolves merchants, dedupes by
// (account_id, source, source_tx_id) or a content hash for sourceless
// providers, links transactions to the right bill, detects installments and
// transfers, and upserts into the transactions table. Implemented in
// sprint 1.
package normalizer

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.TransactionRawReceivedArgs]
	Logger *slog.Logger
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.TransactionRawReceivedArgs]) error {
	// TODO(sprint-1): clean description, resolve/create merchant, compute the
	// dedup key, upsert the transaction (updated_at from the source wins so
	// pending -> posted applies out of order), link to the open bill, detect
	// "N/M" installments and self-transfers, then insert transaction.upserted.
	w.Logger.InfoContext(ctx, "transaction.raw_received received (not yet implemented)",
		"account_id", job.Args.AccountID, "source", job.Args.Source)
	return nil
}
