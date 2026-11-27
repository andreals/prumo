// Package config loads runtime configuration from environment variables.
// Railway injects these as service variables; locally they come from .env (see .env.example).
package config

import (
	"fmt"
	"os"
)

type Config struct {
	Env         string // "dev" | "production"
	HTTPPort    string
	DatabaseURL string // owner role — cmd/worker, cmd/cron: legitimately cross-household.

	// APIDatabaseURL is cmd/api's connection, as the non-owner prumo_app
	// role so Postgres actually enforces the household_isolation RLS
	// policies (the owner role is exempt from its own table's RLS by
	// default — see migrations/00002_app_role.sql). Falls back to
	// DatabaseURL with a loud warning so local dev isn't blocked before
	// that migration has run, but that fallback must never reach prod.
	APIDatabaseURL string

	AuthMode           string // "firebase" | "dev" (dev skips real token verification)
	FirebaseProject    string
	PluggyClientID     string
	PluggyClientSecret string
	EncryptionKey      string // base64, 32 bytes, used for AES-GCM on credentials/raw payloads
	S3Bucket           string
	S3Region           string
	LLMAPIKey          string
}

func Load() (*Config, error) {
	cfg := &Config{
		Env:                getEnv("APP_ENV", "dev"),
		HTTPPort:           getEnv("HTTP_PORT", "8080"),
		DatabaseURL:        os.Getenv("DATABASE_URL"),
		APIDatabaseURL:     getEnv("API_DATABASE_URL", os.Getenv("DATABASE_URL")),
		AuthMode:           getEnv("AUTH_MODE", "dev"),
		FirebaseProject:    os.Getenv("FIREBASE_PROJECT_ID"),
		PluggyClientID:     os.Getenv("PLUGGY_CLIENT_ID"),
		PluggyClientSecret: os.Getenv("PLUGGY_CLIENT_SECRET"),
		EncryptionKey:      os.Getenv("ENCRYPTION_KEY"),
		S3Bucket:           os.Getenv("S3_BUCKET"),
		S3Region:           getEnv("S3_REGION", "us-east-1"),
		LLMAPIKey:          os.Getenv("LLM_API_KEY"),
	}

	if cfg.DatabaseURL == "" {
		return nil, fmt.Errorf("DATABASE_URL is required")
	}
	if cfg.AuthMode == "firebase" && cfg.FirebaseProject == "" {
		return nil, fmt.Errorf("FIREBASE_PROJECT_ID is required when AUTH_MODE=firebase")
	}

	return cfg, nil
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
