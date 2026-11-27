// cmd/api is the only service with a public Railway domain. It serves the
// GraphQL endpoint the Flutter app talks to, verifies the Firebase ID token
// on each request, and is the sole writer of jobs that originate from user
// action (requestSync, manual corrections, ...).
package main

import (
	"context"
	"log/slog"
	"net/http"
	"os"
	"time"

	"github.com/99designs/gqlgen/graphql/handler"
	"github.com/99designs/gqlgen/graphql/playground"
	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/riverdriver/riverpgxv5"

	authpkg "prumo/internal/auth"
	"prumo/internal/config"
	dbpkg "prumo/internal/db"
	"prumo/internal/graph"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))

	cfg, err := config.Load()
	if err != nil {
		logger.Error("config", "err", err)
		os.Exit(1)
	}

	ctx := context.Background()

	if cfg.APIDatabaseURL == cfg.DatabaseURL {
		logger.Warn("API_DATABASE_URL not set — falling back to DATABASE_URL (the table-owner role), " +
			"which means Postgres RLS household isolation is NOT enforced. Run migrations/00002_app_role.sql " +
			"and set API_DATABASE_URL to the prumo_app role before this reaches anything but a scratch local db.")
	}

	rawPool, err := pgxpool.New(ctx, cfg.APIDatabaseURL)
	if err != nil {
		logger.Error("db connect", "err", err)
		os.Exit(1)
	}
	defer rawPool.Close()
	pool := &dbpkg.Pool{Pool: rawPool}

	// The api inserts jobs (requestSync, manual corrections) but never
	// registers workers or starts polling — that is cmd/worker's job.
	riverClient, err := river.NewClient[pgx.Tx](riverpgxv5.New(rawPool), &river.Config{})
	if err != nil {
		logger.Error("river client", "err", err)
		os.Exit(1)
	}

	verifier, err := buildVerifier(ctx, cfg, logger)
	if err != nil {
		logger.Error("auth verifier", "err", err)
		os.Exit(1)
	}
	resolver := authpkg.NewPostgresUserResolver(rawPool)

	gqlSrv := handler.NewDefaultServer(graph.NewExecutableSchema(graph.Config{
		Resolvers: &graph.Resolver{Pool: pool, River: riverClient},
	}))

	r := chi.NewRouter()
	r.Use(middleware.RequestID)
	r.Use(middleware.Logger)
	r.Use(middleware.Recoverer)
	r.Use(middleware.Timeout(30 * time.Second))
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   []string{"*"},
		AllowedMethods:   []string{"GET", "POST", "OPTIONS"},
		AllowedHeaders:   []string{"Authorization", "Content-Type"},
		AllowCredentials: false,
	}))
	r.Use(authpkg.Middleware(verifier, resolver))

	r.Get("/healthz", func(w http.ResponseWriter, r *http.Request) {
		if err := pool.Ping(r.Context()); err != nil {
			w.WriteHeader(http.StatusServiceUnavailable)
			return
		}
		w.WriteHeader(http.StatusOK)
	})

	if cfg.Env == "dev" {
		r.Handle("/", playground.Handler("Prumo GraphQL", "/graphql"))
	}
	r.Handle("/graphql", gqlSrv)

	logger.Info("api starting", "port", cfg.HTTPPort, "env", cfg.Env, "auth_mode", cfg.AuthMode)
	if err := http.ListenAndServe(":"+cfg.HTTPPort, r); err != nil {
		logger.Error("http server", "err", err)
		os.Exit(1)
	}
}

func buildVerifier(ctx context.Context, cfg *config.Config, logger *slog.Logger) (authpkg.Verifier, error) {
	if cfg.AuthMode == "firebase" {
		return authpkg.NewFirebaseVerifier(ctx, cfg.FirebaseProject)
	}
	logger.Warn("AUTH_MODE=dev: accepting any bearer token as an email — never use this in production")
	return authpkg.DevVerifier{}, nil
}
