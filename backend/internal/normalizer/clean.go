package normalizer

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"regexp"
	"strconv"
	"strings"
)

var whitespaceRe = regexp.MustCompile(`\s+`)

// cleanDescription is the human-facing description_clean — just tidied
// whitespace, not merchant resolution (that's normalizedMerchantKey below).
func cleanDescription(raw string) string {
	return strings.TrimSpace(whitespaceRe.ReplaceAllString(raw, " "))
}

var nonMerchantCharRe = regexp.MustCompile(`[^A-Z0-9 ]+`)

// normalizedMerchantKey is the lookup key into the merchants table. It only
// irons out mechanical noise (punctuation, case, whitespace) — it
// deliberately does NOT try to merge genuinely different raw strings that
// happen to belong to the same brand (SPEC.md's "UBER *TRIP" / "UBER BV"
// example: stripping "*TRIP" as a generic "code suffix" would also mangle a
// legitimate store name like "MP *LOJADOBAIRRO"). That kind of aliasing
// needs a curated merchants table or the categorizer's rules on top of this
// key, not a smarter regex here.
func normalizedMerchantKey(description string) string {
	key := strings.ToUpper(cleanDescription(description))
	key = nonMerchantCharRe.ReplaceAllString(key, " ")
	key = whitespaceRe.ReplaceAllString(key, " ")
	return strings.TrimSpace(key)
}

// installmentSuffixRe matches a trailing "N/M" installment marker in a raw
// description — the OFX/CSV fallback for when the source (unlike Pluggy)
// doesn't give installment data as structured fields.
var installmentSuffixRe = regexp.MustCompile(`(?:^|\s)(\d{1,2})/(\d{1,2})$`)

func parseInstallmentFromDescription(desc string) (n, total int, ok bool) {
	m := installmentSuffixRe.FindStringSubmatch(strings.TrimSpace(desc))
	if m == nil {
		return 0, 0, false
	}
	n, errN := strconv.Atoi(m[1])
	total, errT := strconv.Atoi(m[2])
	if errN != nil || errT != nil || n == 0 || total == 0 || n > total {
		return 0, 0, false
	}
	return n, total, true
}

// dedupHash backs the fallback dedup path for sources without a
// source_tx_id (OFX/CSV, manual) — "hash de date + amount + descrição
// normalizada + ordem no dia" per the architecture doc. `ordinal` is how
// many matching transactions already exist earlier that same day (0 for the
// first), which the caller computes from the database.
func dedupHash(date string, amountCents int64, normalizedDescription string, ordinal int) string {
	sum := sha256.Sum256([]byte(fmt.Sprintf("%s|%d|%s|%d", date, amountCents, normalizedDescription, ordinal)))
	return hex.EncodeToString(sum[:])
}
