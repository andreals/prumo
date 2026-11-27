GOOSE_VERSION := v3.30.2
RIVER_VERSION := v0.51.2
DATABASE_URL ?= postgres://prumo:prumo@localhost:5433/prumo?sslmode=disable
API_DATABASE_URL ?= postgres://prumo_app:prumo_app_dev_only@localhost:5433/prumo?sslmode=disable

.PHONY: dev-up dev-down migrate-up migrate-down river-migrate-up gqlgen run-api run-worker run-cron test lint

dev-up: ## Start local Postgres
	docker compose up -d
	@echo "waiting for postgres..."
	@until docker compose exec -T postgres pg_isready -U prumo >/dev/null 2>&1; do sleep 1; done

dev-down:
	docker compose down

migrate-up: ## Apply app schema migrations (goose)
	go run github.com/pressly/goose/v3/cmd/goose@$(GOOSE_VERSION) postgres "$(DATABASE_URL)" -dir migrations up

migrate-down:
	go run github.com/pressly/goose/v3/cmd/goose@$(GOOSE_VERSION) postgres "$(DATABASE_URL)" -dir migrations down

river-migrate-up: ## Create River's own job queue tables in the same Postgres
	go run github.com/riverqueue/river/cmd/river@$(RIVER_VERSION) migrate-up --database-url "$(DATABASE_URL)"

gqlgen: ## Regenerate GraphQL server code from internal/graph/schema.graphqls
	go run github.com/99designs/gqlgen generate

run-api:
	DATABASE_URL="$(DATABASE_URL)" API_DATABASE_URL="$(API_DATABASE_URL)" go run ./cmd/api

run-worker:
	DATABASE_URL="$(DATABASE_URL)" go run ./cmd/worker

run-cron:
	DATABASE_URL="$(DATABASE_URL)" go run ./cmd/cron

test:
	go test ./...

lint:
	go vet ./...
	gofmt -l .
