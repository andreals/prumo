//go:build tools

// Package main (build-tag gated) pins the gqlgen code generator as a module
// dependency so `go run github.com/99designs/gqlgen generate` resolves a
// consistent version without a separate install step.
//
// goose and the river CLI are deliberately NOT pinned here: their cmd/
// packages import every driver they support (Clickhouse, Azure, YDB, ...),
// which would drag that whole dependency tree into this module's go.sum.
// The Makefile instead runs them as `go run <module>@<pinned version>`,
// which resolves in a throwaway build list and never touches go.mod here.
package main

import (
	_ "github.com/99designs/gqlgen"
)
