package auth

import (
	"context"
	"fmt"

	"github.com/jackc/pgx/v5/pgxpool"
)

// PostgresUserResolver looks up the user row provisioned for a Firebase
// identity. Users are created out-of-band (seed/admin task) when you add
// yourself or your spouse to a household — there is no self-signup flow,
// since this is a two-person household app, not a multi-tenant product.
type PostgresUserResolver struct {
	pool *pgxpool.Pool
}

func NewPostgresUserResolver(pool *pgxpool.Pool) *PostgresUserResolver {
	return &PostgresUserResolver{pool: pool}
}

func (r *PostgresUserResolver) Resolve(ctx context.Context, externalUID, email string) (*User, error) {
	var u User
	err := r.pool.QueryRow(ctx,
		`select id, household_id, email, name from users where firebase_uid = $1 or email = $2 limit 1`,
		externalUID, email,
	).Scan(&u.ID, &u.HouseholdID, &u.Email, &u.Name)
	if err != nil {
		return nil, fmt.Errorf("auth: resolve user %q: %w", email, err)
	}
	return &u, nil
}
