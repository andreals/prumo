// Package fileparser converts an uploaded OFX/CSV file into the canonical
// transaction.raw_received shape. Implemented in sprint 6 (one parser per
// bank CSV layout + a standard OFX parser).
package fileparser

import (
	"context"
	"log/slog"

	"github.com/riverqueue/river"

	"prumo/internal/jobs"
)

type Worker struct {
	river.WorkerDefaults[jobs.FileUploadedArgs]
	Logger *slog.Logger
}

func (w *Worker) Work(ctx context.Context, job *river.Job[jobs.FileUploadedArgs]) error {
	// TODO(sprint-6): download job.Args.ObjectPath from the bucket, detect the
	// bank from headers/content, parse to the canonical shape, and insert a
	// transaction.raw_received job per row.
	w.Logger.InfoContext(ctx, "file.uploaded received (not yet implemented)",
		"object_path", job.Args.ObjectPath, "format", job.Args.Format)
	return nil
}
