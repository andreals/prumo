// cmd/cron runs once, enqueues a sync.requested job for every active
// connection, and exits. It is triggered by a Railway Cron Job at 09:00 and
// 21:00 UTC (06:00/18:00 America/Sao_Paulo) — Railway's own scheduler drives
// the "twice a day" cadence, this binary has no loop of its own.
package main

import (
	"context"
	"log/slog"
	"os"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/riverdriver/riverpgxv5"
	"github.com/riverqueue/river/rivertype"

	"prumo/internal/config"
	"prumo/internal/jobs"
)

const syncWindowDays = 15

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))
	ctx := context.Background()

	cfg, err := config.Load()
	if err != nil {
		logger.Error("config", "err", err)
		os.Exit(1)
	}

	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		logger.Error("db connect", "err", err)
		os.Exit(1)
	}
	defer pool.Close()

	riverClient, err := river.NewClient(riverpgxv5.New(pool), &river.Config{})
	if err != nil {
		logger.Error("river client", "err", err)
		os.Exit(1)
	}

	rows, err := pool.Query(ctx, `select id from connections where provider = 'pluggy' and status = 'ok'`)
	if err != nil {
		logger.Error("query connections", "err", err)
		os.Exit(1)
	}
	defer rows.Close()

	var connectionIDs []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			logger.Error("scan connection", "err", err)
			os.Exit(1)
		}
		connectionIDs = append(connectionIDs, id)
	}

	for _, id := range connectionIDs {
		// UniqueOpts on the job kind/args guarantees two cron windows never
		// double up a sync for the same connection.
		_, err := riverClient.Insert(ctx, jobs.SyncRequestedArgs{ConnectionID: id, WindowDays: syncWindowDays}, &river.InsertOpts{
			UniqueOpts: river.UniqueOpts{ByArgs: true, ByState: rivertype.UniqueOptsByStateDefault()},
		})
		if err != nil {
			logger.Error("insert sync.requested", "connection_id", id, "err", err)
			continue
		}
	}

	logger.Info("cron sync dispatched", "connections", len(connectionIDs))
}
