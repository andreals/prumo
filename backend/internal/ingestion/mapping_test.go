package ingestion

import (
	"testing"
	"time"
)

func TestMapItemStatus(t *testing.T) {
	cases := map[string]string{
		"UPDATED":            "ok",
		"UPDATING":           "ok",
		"WAITING_USER_INPUT": "ok",
		"LOGIN_ERROR":        "expired",
		"OUTDATED":           "error",
		"SOMETHING_NEW":      "error",
	}
	for in, want := range cases {
		if got := mapItemStatus(in); got != want {
			t.Errorf("mapItemStatus(%q) = %q, want %q", in, got, want)
		}
	}
}

func TestMapAccountType(t *testing.T) {
	cases := map[string]string{
		"CHECKING_ACCOUNT": "checking",
		"SAVINGS_ACCOUNT":  "savings",
		"CREDIT_CARD":      "credit_card",
	}
	for in, want := range cases {
		got, err := mapAccountType(in)
		if err != nil {
			t.Fatalf("mapAccountType(%q): %v", in, err)
		}
		if got != want {
			t.Errorf("mapAccountType(%q) = %q, want %q", in, got, want)
		}
	}

	if _, err := mapAccountType("WEIRD_SUBTYPE"); err == nil {
		t.Fatalf("expected error for unknown subtype")
	}
}

func TestToCents(t *testing.T) {
	cases := map[float64]int64{
		-286.40: -28640,
		450.00:  45000,
		0:       0,
		-0.005:  -1, // rounds to nearest cent
	}
	for in, want := range cases {
		if got := toCents(in); got != want {
			t.Errorf("toCents(%v) = %d, want %d", in, got, want)
		}
	}
}

func TestRefMonth(t *testing.T) {
	d, err := parsePluggyDate("2026-12-03")
	if err != nil {
		t.Fatalf("parsePluggyDate: %v", err)
	}
	got := refMonth(d)
	want := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	if !got.Equal(want) {
		t.Errorf("refMonth(%v) = %v, want %v", d, got, want)
	}
}
