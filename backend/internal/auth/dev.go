package auth

import "context"

// DevVerifier accepts any non-empty bearer token and treats it as the email
// itself, so you can hit the API locally with
// `Authorization: Bearer you@example.com` before a real Firebase project
// exists. Only wired up when AUTH_MODE=dev; never use in production.
type DevVerifier struct{}

func (DevVerifier) Verify(ctx context.Context, idToken string) (externalUID, email string, err error) {
	return idToken, idToken, nil
}
