// Package model holds the hand-written GraphQL custom scalars. Everything
// else in the schema is generated into ../models_gen.go by gqlgen.
package model

import (
	"database/sql/driver"
	"fmt"
	"io"
	"strconv"
	"time"
)

// Cents is a monetary amount in integer cents, never a float, matching the
// "valores em centavos (bigint)" rule from the data model.
type Cents int64

func (c Cents) MarshalGQL(w io.Writer) {
	_, _ = io.WriteString(w, strconv.FormatInt(int64(c), 10))
}

func (c *Cents) UnmarshalGQL(v any) error {
	switch n := v.(type) {
	case int64:
		*c = Cents(n)
	case int:
		*c = Cents(n)
	case float64:
		*c = Cents(int64(n))
	case string:
		parsed, err := strconv.ParseInt(n, 10, 64)
		if err != nil {
			return fmt.Errorf("model: Cents must be an integer: %w", err)
		}
		*c = Cents(parsed)
	default:
		return fmt.Errorf("model: Cents must be a number, got %T", v)
	}
	return nil
}

// Date is a calendar date serialized as YYYY-MM-DD.
type Date struct {
	time.Time
}

const dateLayout = "2006-01-02"

func (d Date) MarshalGQL(w io.Writer) {
	_, _ = io.WriteString(w, `"`+d.Time.Format(dateLayout)+`"`)
}

func (d *Date) UnmarshalGQL(v any) error {
	s, ok := v.(string)
	if !ok {
		return fmt.Errorf("model: Date must be a string, got %T", v)
	}
	t, err := time.Parse(dateLayout, s)
	if err != nil {
		return fmt.Errorf("model: Date must be YYYY-MM-DD: %w", err)
	}
	d.Time = t
	return nil
}

// Scan/Value make Date usable directly as a pgx scan destination/query arg —
// `date`/`timestamptz` columns come back from Postgres as time.Time, which
// pgx hands to Scan since time.Time itself doesn't implement sql.Scanner.
func (d *Date) Scan(src any) error {
	switch v := src.(type) {
	case time.Time:
		d.Time = v
		return nil
	case nil:
		return nil
	default:
		return fmt.Errorf("model: cannot scan %T into Date", src)
	}
}

func (d Date) Value() (driver.Value, error) {
	return d.Time, nil
}

// Month is a calendar month serialized as YYYY-MM, always treated as the
// first day of that month in storage.
type Month struct {
	time.Time
}

const monthLayout = "2006-01"

func (m Month) MarshalGQL(w io.Writer) {
	_, _ = io.WriteString(w, `"`+m.Time.Format(monthLayout)+`"`)
}

func (m *Month) UnmarshalGQL(v any) error {
	s, ok := v.(string)
	if !ok {
		return fmt.Errorf("model: Month must be a string, got %T", v)
	}
	t, err := time.Parse(monthLayout, s)
	if err != nil {
		return fmt.Errorf("model: Month must be YYYY-MM: %w", err)
	}
	m.Time = t
	return nil
}

// Scan/Value — see the note on Date.Scan; months are stored as the first
// day of the month (a `date` column), same underlying Postgres type.
func (m *Month) Scan(src any) error {
	switch v := src.(type) {
	case time.Time:
		m.Time = v
		return nil
	case nil:
		return nil
	default:
		return fmt.Errorf("model: cannot scan %T into Month", src)
	}
}

func (m Month) Value() (driver.Value, error) {
	return m.Time, nil
}
