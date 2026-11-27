// Package auth verifies the Firebase ID token sent by the Flutter app,
// resolves it to a household member, and puts both on the request context.
// Everything downstream (resolvers, repositories) reads the household id from
// here instead of trusting anything the client sends directly.
package auth

import (
	"context"
	"errors"
	"net/http"
	"strings"
)

type ctxKey string

const userCtxKey ctxKey = "auth.user"

// User is the identity resolved for the current request.
type User struct {
	ID          string
	HouseholdID string
	Email       string
	Name        string
}

var ErrNoUser = errors.New("auth: no authenticated user in context")

// Verifier exchanges a bearer token for an email + external uid. The real
// implementation calls Firebase Admin; devVerifier below is used locally.
type Verifier interface {
	Verify(ctx context.Context, idToken string) (externalUID, email string, err error)
}

// UserResolver maps a verified Firebase uid/email to our internal user +
// household, so the DB is the source of truth for household membership, not
// Firebase.
type UserResolver interface {
	Resolve(ctx context.Context, externalUID, email string) (*User, error)
}

// Middleware verifies the Authorization: Bearer <token> header on every
// request and stores the resolved User in context. It does not reject
// missing/invalid tokens itself — GraphQL resolvers that require auth call
// FromContext and return an error, so public operations (future: health
// checks) keep working unauthenticated.
func Middleware(v Verifier, resolver UserResolver) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			token := bearerToken(r)
			if token == "" {
				next.ServeHTTP(w, r)
				return
			}

			uid, email, err := v.Verify(r.Context(), token)
			if err != nil {
				http.Error(w, "invalid token", http.StatusUnauthorized)
				return
			}

			user, err := resolver.Resolve(r.Context(), uid, email)
			if err != nil {
				http.Error(w, "unknown user", http.StatusUnauthorized)
				return
			}

			ctx := context.WithValue(r.Context(), userCtxKey, user)
			next.ServeHTTP(w, r.WithContext(ctx))
		})
	}
}

func FromContext(ctx context.Context) (*User, error) {
	u, ok := ctx.Value(userCtxKey).(*User)
	if !ok || u == nil {
		return nil, ErrNoUser
	}
	return u, nil
}

func bearerToken(r *http.Request) string {
	h := r.Header.Get("Authorization")
	const prefix = "Bearer "
	if !strings.HasPrefix(h, prefix) {
		return ""
	}
	return strings.TrimPrefix(h, prefix)
}
