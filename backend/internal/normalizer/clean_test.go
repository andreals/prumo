package normalizer

import "testing"

func TestCleanDescription(t *testing.T) {
	got := cleanDescription("  MP  *LOJADOBAIRRO   \n")
	want := "MP *LOJADOBAIRRO"
	if got != want {
		t.Errorf("cleanDescription = %q, want %q", got, want)
	}
}

func TestNormalizedMerchantKey(t *testing.T) {
	cases := map[string]string{
		"UBER *TRIP":          "UBER TRIP",
		"MP *LOJADOBAIRRO":    "MP LOJADOBAIRRO",
		"  Pao de Acucar SP ": "PAO DE ACUCAR SP",
	}
	for in, want := range cases {
		if got := normalizedMerchantKey(in); got != want {
			t.Errorf("normalizedMerchantKey(%q) = %q, want %q", in, got, want)
		}
	}
}

func TestParseInstallmentFromDescription(t *testing.T) {
	n, total, ok := parseInstallmentFromDescription("AMAZON MKTPLACE 2/5")
	if !ok || n != 2 || total != 5 {
		t.Fatalf("got n=%d total=%d ok=%v, want 2/5 ok=true", n, total, ok)
	}

	if _, _, ok := parseInstallmentFromDescription("Pao de Acucar"); ok {
		t.Fatalf("expected no installment match for a plain description")
	}

	// n > total isn't a valid installment marker.
	if _, _, ok := parseInstallmentFromDescription("WEIRD 9/2"); ok {
		t.Fatalf("expected n>total to be rejected")
	}
}

func TestDedupHashIsDeterministicAndOrdinalSensitive(t *testing.T) {
	h1 := dedupHash("2026-11-27", -2864, "PAO DE ACUCAR", 0)
	h2 := dedupHash("2026-11-27", -2864, "PAO DE ACUCAR", 0)
	h3 := dedupHash("2026-11-27", -2864, "PAO DE ACUCAR", 1)

	if h1 != h2 {
		t.Fatalf("expected identical inputs to hash the same")
	}
	if h1 == h3 {
		t.Fatalf("expected different ordinal to change the hash")
	}
}
