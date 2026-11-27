// cmd/worker runs the River client in worker mode: it long-polls Postgres for
// queued jobs and dispatches them to the registered workers below. It never
// listens on a port and never gets a public Railway domain — only the api
// service does.
package main

import (
	"context"
	"log/slog"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/riverdriver/riverpgxv5"

	"prumo/internal/budgets"
	"prumo/internal/categorizer"
	"prumo/internal/config"
	"prumo/internal/fileparser"
	"prumo/internal/ingestion"
	"prumo/internal/insights"
	"prumo/internal/normalizer"
	"prumo/internal/notifications"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))

	cfg, err := config.Load()
	if err != nil {
		logger.Error("config", "err", err)
		os.Exit(1)
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		logger.Error("db connect", "err", err)
		os.Exit(1)
	}
	defer pool.Close()

	workers := river.NewWorkers()
	river.AddWorker(workers, &ingestion.SyncWorker{Logger: logger})
	river.AddWorker(workers, &fileparser.Worker{Logger: logger})
	river.AddWorker(workers, &normalizer.Worker{Logger: logger})
	river.AddWorker(workers, &categorizer.Worker{Logger: logger})
	river.AddWorker(workers, &budgets.Worker{Logger: logger})
	river.AddWorker(workers, &insights.Worker{Logger: logger})
	river.AddWorker(workers, &notifications.BudgetThresholdWorker{Logger: logger})
	river.AddWorker(workers, &notifications.ConnectionStatusWorker{Logger: logger})
	river.AddWorker(workers, &notifications.BillDueWorker{Logger: logger})

	riverClient, err := river.NewClient(riverpgxv5.New(pool), &river.Config{
		Queues: map[string]river.QueueConfig{
			river.QueueDefault: {MaxWorkers: 10},
		},
		Workers: workers,
		Logger:  logger,
	})
	if err != nil {
		logger.Error("river client", "err", err)
		os.Exit(1)
	}

	logger.Info("worker starting")
	if err := riverClient.Start(ctx); err != nil {
		logger.Error("river start", "err", err)
		os.Exit(1)
	}

	<-ctx.Done()
	logger.Info("worker shutting down")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	_ = riverClient.Stop(shutdownCtx)
}
