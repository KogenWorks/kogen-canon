# Living Specification

This directory holds the zero-dependency Go living specification for `kogen-canon`.

## Layout

- `spec/prose/01-check.md` — caller-visible contract for `kogen-canon check` (`CHK-1` through `CHK-7`).
- `spec/prose/02-rules.md` — caller-visible contract for `kogen-canon rules` (`RUL-1` through `RUL-7`).
- `spec/features/01-check.feature` — executable Gherkin scenarios covering `CHK-1` through `CHK-7`.
- `spec/features/02-rules.feature` — executable Gherkin scenarios covering `RUL-1` through `RUL-7`.
- `spec/gherkin_test.go` — zero-dependency Gherkin parser, prose requirement checker, and step registry (`//go:build spec`).
- `spec/spec_test.go` — step bindings and parallel end-to-end runner executing the built `kogen-canon` binary against isolated temporary fixtures (`//go:build spec`).
- `spec/check.sh` — entry point invoked by the `spec` check in `.kogen/project.yaml`.

## Running

```sh
sh spec/check.sh
```

`spec/check.sh` runs `go vet -tags spec ./spec` and `GOFLAGS=-trimpath go test -count=1 -tags spec ./spec`. Because the Go test files carry `//go:build spec`, normal `go test ./...` runs do not execute the living spec twice.

## Quint model

No Quint model is included because `kogen-canon` is a stateless CLI without persistent state, concurrency, or a multi-step protocol.
