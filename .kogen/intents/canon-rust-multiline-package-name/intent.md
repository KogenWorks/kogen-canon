# Recognize multi-line Rust package names

Slug: canon-rust-multiline-package-name
Model: not applicable — the check classifies a manifest once and prints findings; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-rust-multiline-package-name/acceptance.feature
- features/steps/canon-rust-multiline-package-name__check.js

`isRustKogenComponent` in `direct_provider.go:38-51` only matches single-line `"..."` and `'...'` TOML package names. Valid TOML multi-line basic (`"""..."""`) and multi-line literal (`'''...'''`) strings written on one line are not recognized, so a Rust Kogen component whose `Cargo.toml` has `name = """kogen-context"""` bypasses the direct provider API check. Reproduction: `isRustKogenComponent("[package]\nname = \"\"\"kogen-context\"\"\"\n")` returns `false`.

After this change `isRustKogenComponent` also recognizes `name = """kogen-..."""` and `name = '''kogen-...'''` inside `[package]`, with an optional trailing `#` comment, as Kogen components: the `[package] name` is classified exactly like the single-line forms through the existing `isKogenName`. Consequently `kogen-canon check` reports `go-direct-provider-api` findings on Rust files in a crate whose `Cargo.toml` uses `"""kogen-..."""` or `'''kogen-...'''` as `[package] name`. Non-Kogen crate names and `kogen-executor` in multi-line TOML strings continue to return `false`. Nothing else changes.

## Decisions
- `isRustKogenComponent` accepts a `[package] name` given as `"""..."""` or `'''...'''` on one line, with an optional trailing `#` comment, in addition to the existing single-line forms; names outside `[package]` stay ignored and `kogen-executor` and non-Kogen names stay excluded through the existing `isKogenName`. (constraint: no comments, fallbacks or options) (evidence: direct_provider.go; rust_direct_provider_test.go) (source: request)
- `kogen-canon check` needs no change beyond the classification, since it already reports `go-direct-provider-api` findings for files of a Rust Kogen component. (evidence: check.go; direct_provider.go) (source: request)
- Go tests: `TestRustDirectProvider` in `rust_direct_provider_test.go` gains cases for both `"""..."""` and `'''...'''` package names in `[package]` for Kogen crates (with and without a trailing comment) and for `kogen-executor` and non-Kogen crates. (evidence: rust_direct_provider_test.go) (source: request)
- Every configured check (`format`, `compile`, `vet`, `go-test`) keeps passing. (evidence: .kogen/project.yaml; Makefile) (source: request)

## Source comparison
- Addressed: `direct_provider.go:38-51` `"""kogen-..."""` and `'''kogen-...'''` `[package] name` values, with and without a trailing `#` comment, recognized (acceptance scenario outline with provider reference).
- Addressed: `kogen-canon check` reports `go-direct-provider-api` findings for Rust files of such a crate (same scenario outline, through the built binary).
- Addressed: non-Kogen names and `kogen-executor` in both multi-line forms stay unreported (second scenario outline); a multi-line-delimited `name` outside `[package]` is ignored (third scenario).
- Addressed: Go tests for both delimiters, Kogen and non-Kogen crates (see Tests).
- Omitted: no comments, fallbacks, options or extra behavior.

## Tests
- Multi-line basic and multi-line literal `[package]` names for Kogen crates (plain and with trailing comment), `kogen-executor` and non-Kogen crates: add cases to `TestRustDirectProvider` in `rust_direct_provider_test.go` (unit)
- `kogen-canon check` reports findings for Kogen crates using either delimiter and stays silent for `kogen-executor`, non-Kogen names and a `[[bin]]` name: scenarios in acceptance.feature through the built binary (scenario)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
