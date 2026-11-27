package crypto

import (
	"crypto/rand"
	"encoding/base64"
	"testing"
)

func testKey(t *testing.T) string {
	t.Helper()
	key := make([]byte, 32)
	if _, err := rand.Read(key); err != nil {
		t.Fatalf("generate key: %v", err)
	}
	return base64.StdEncoding.EncodeToString(key)
}

func TestSealOpenRoundTrip(t *testing.T) {
	box, err := NewBox(testKey(t))
	if err != nil {
		t.Fatalf("NewBox: %v", err)
	}

	plaintext := []byte(`{"clientId":"abc","clientSecret":"xyz"}`)
	ciphertext, err := box.Seal(plaintext)
	if err != nil {
		t.Fatalf("Seal: %v", err)
	}
	if string(ciphertext) == string(plaintext) {
		t.Fatalf("ciphertext equals plaintext, nothing was encrypted")
	}

	got, err := box.Open(ciphertext)
	if err != nil {
		t.Fatalf("Open: %v", err)
	}
	if string(got) != string(plaintext) {
		t.Fatalf("got %q, want %q", got, plaintext)
	}
}

func TestOpenRejectsTamperedCiphertext(t *testing.T) {
	box, err := NewBox(testKey(t))
	if err != nil {
		t.Fatalf("NewBox: %v", err)
	}
	ciphertext, err := box.Seal([]byte("secret"))
	if err != nil {
		t.Fatalf("Seal: %v", err)
	}
	ciphertext[len(ciphertext)-1] ^= 0xFF

	if _, err := box.Open(ciphertext); err == nil {
		t.Fatalf("expected Open to reject tampered ciphertext")
	}
}

func TestNewBoxRejectsWrongKeyLength(t *testing.T) {
	shortKey := base64.StdEncoding.EncodeToString([]byte("too-short"))
	if _, err := NewBox(shortKey); err == nil {
		t.Fatalf("expected error for short key")
	}
}
