# Recognize single-quoted Rust package names

Slug: canon-rust-single-quoted-cargo-name
Model: not applicable — the check classifies a manifest once and prints counts; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-rust-single-quoted-cargo-name/acceptance.feature
- features/steps/canon-rust-single-quoted-cargo-name__check.js

`isRustKogenComponent` in `direct_provider.go:34-48` only matches double-quoted TOML strings (`name = "..."`), so a Rust Kogen component whose `Cargo.toml` uses the valid TOML single-quoted literal syntax (`name = 'kogen-context'`) is silently skipped by the direct-provider check, and `checkRepository` (`check.go:73-75`) omits `go-direct-provider-api` from the reported checks list for Rust-only repositories. Reproduction on the unchanged tree: a fixture whose `Cargo.toml` is `[package]\nname = 'kogen-context'` (as separate lines) and whose `src/lib.rs` contains `https://api.openai.com/v1` makes `kogen-canon check` exit 0 with no output, whereas the double-quoted manifest exits 1 with `go-direct-provider-api src/lib.rs:1 direct model provider API or key reference`.

After this change `isRustKogenComponent` recognizes both double-quoted (`name = "kogen-..."`) and TOML single-quoted literal (`name = 'kogen-...'`) package names under `[package]`, classifying both identically: `kogen` or a `kogen-` name other than `kogen-executor` is a Rust Kogen component; `kogen-executor` and non-Kogen crates are excluded. When a Rust-only Kogen component is checked (`len(rustModules) > 0` and at least one Rust Kogen component), `checkRepository` includes the direct-provider check in its summary counts, so a clean run prints `go-direct-provider-api: 0` instead of omitting it. A repository with a Go module keeps its single existing `go-direct-provider-api` count line. A repository with no Rust Kogen component prints no new line. Everything else is unchanged. The earlier recorded behavior that Rust-only repositories print no count line is replaced by this one.

## Decisions
- `isRustKogenComponent` accepts a `[package]` `name` given either as a double-quoted string (`name = "kogen-..."`) or as a single-quoted TOML literal string (`name = 'kogen-...'`), still ignoring names in other tables and still excluding `kogen-executor` and non-Kogen names through the existing `isKogenName`. (constraint: no comments, fallbacks or options) (evidence: direct_provider.go; rust_direct_provider_test.go) (source: request)
- `checkRepository` adds `go-direct-provider-api` to its checks list when a Rust manifest is present, at least one Rust Kogen component exists, and no Go module already adds it, so the line appears exactly once and clean Rust-only runs print `go-direct-provider-api: 0`. (constraint: the summary never lists the check for a repository whose Rust packages are all non-Kogen) (evidence: check.go; main.go) (source: request)
- Go tests: `TestRustDirectProvider` in `rust_direct_provider_test.go` gains single-quoted and double-quoted `[package]` name cases, a single-quoted `kogen-executor` exclusion, and asserts the summary checks list (`go-direct-provider-api` for Rust Kogen components, none otherwise). (evidence: rust_direct_provider_test.go; check_test.go) (source: request)
- Every configured check (`format`, `compile`, `vet`, `go-test`) keeps passing. (evidence: .kogen/project.yaml; Makefile) (source: request)

## Source comparison
- Addressed: `direct_provider.go:34-48` single-quoted and double-quoted package names recognized (`name = "kogen-..."` and `name = 'kogen-...'`); `kogen-executor` and non-Kogen crates excluded (acceptance scenarios with both quote styles).
- Addressed: `check.go:73-75` summary: a clean Rust-only Kogen component reports `go-direct-provider-api: 0`; a Rust Kogen component with a provider reference reports the finding and the count line and exits 1.
- Addressed: Go tests listed under Tests; configured checks keep passing.
- Conflicting and superseded: the earlier Intent canon-direct-provider-rust-components recorded that Rust-only repositories print no count line; this request replaces that with the count line when a Rust Kogen component exists. The existing assertion in `TestRustDirectProvider` that checks is empty is updated accordingly.
- Omitted: no comments, fallbacks, options or extra behavior.

## Tests
- Single-quoted and double-quoted `[package]` names, `kogen-executor` exclusion and the summary checks list for Rust-only repositories: update `TestRustDirectProvider` in `rust_direct_provider_test.go` (unit)
- `kogen-canon check` output for both quote styles, clean zero count, non-component silence, `[[bin]]` name ignored and a single count line with a Go module: scenarios in acceptance.feature through the built binary (scenario)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
