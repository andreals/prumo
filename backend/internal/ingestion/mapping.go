package ingestion

import (
	"fmt"
	"math"
	"time"
)

// mapItemStatus turns Pluggy's item.status into our connections.status enum
// (ok | expired | error). Exact status strings per Pluggy's docs, as best
// recalled — verify against a live item before trusting this in production.
func mapItemStatus(pluggyStatus string) string {
	switch pluggyStatus {
	case "UPDATED", "UPDATING", "WAITING_USER_INPUT":
		return "ok"
	case "LOGIN_ERROR":
		return "expired"
	default:
		return "error"
	}
}

// mapAccountType turns Pluggy's account.subtype into our accounts.type enum.
func mapAccountType(subtype string) (string, error) {
	switch subtype {
	case "CHECKING_ACCOUNT":
		return "checking", nil
	case "SAVINGS_ACCOUNT":
		return "savings", nil
	case "CREDIT_CARD":
		return "credit_card", nil
	default:
		return "", fmt.Errorf("ingestion: unknown account subtype %q", subtype)
	}
}

// toCents converts a Pluggy float amount (reais, Pluggy's sign convention —
// negative = debit) into the bigint cents this backend stores everywhere.
func toCents(amount float64) int64 {
	return int64(math.Round(amount * 100))
}

const pluggyDateLayout = "2006-01-02"

func parsePluggyDate(s string) (time.Time, error) {
	t, err := time.Parse(pluggyDateLayout, s)
	if err != nil {
		return time.Time{}, fmt.Errorf("ingestion: parse date %q: %w", s, err)
	}
	return t, nil
}

// refMonth is the first day of t's month — bills are keyed by (card_id, ref_month).
func refMonth(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), 1, 0, 0, 0, 0, time.UTC)
}
