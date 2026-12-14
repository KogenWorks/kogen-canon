# Check Rust Kogen components for provider access

Slug: canon-direct-provider-rust-components
Model: not applicable — the check classifies a manifest and scans files once; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-direct-provider-rust-components/acceptance.feature
- features/steps/canon-direct-provider-rust-components__check.js

`checkRepository` (check.go:49-70,102-118) recognizes Kogen components only from `go.mod` (`isKogenComponent`, direct_provider.go:18-31) and runs `checkDirectProvider` only on `.go` files, so a Rust Kogen component such as `kogen-context` passes `kogen-canon check <dir>` even when its `.rs` files contain a direct model provider endpoint or provider API key name. Reproduced on commit `f977a0ff`: a `Cargo.toml` containing `[package]\nname = "kogen-context"\nversion = "0.1.0"` (as separate lines) and a `src/main.rs` containing `https://api.openai.com/v1/responses` and `OPENAI_API_KEY` printed nothing and exited 0.

After this change a directory with a `Cargo.toml` whose `[package]` `name` equals `"kogen"` or starts with `"kogen-"`, other than `"kogen-executor"`, is a Rust Kogen component, and the production `.rs` files it owns get the same direct-provider scan that Go Kogen components get: every line containing one of the existing provider hosts (such as `api.openai.com`) or API key names (such as `OPENAI_API_KEY`) is reported with its file and line, using the existing finding format and the existing `go-direct-provider-api` check id, and `kogen-canon check <dir>` exits non-zero (1). A non-Kogen Rust package (such as `name = "my-app"`) and `kogen-executor` itself are not reported. Everything else stays as it is: Go classification and scanning, the other checks, the printed per-check count lines, and the closest-manifest rule for nested packages. Nothing is added to documentation, `.kogen/project.yaml`, options or settings.

Behavior: the package name is read from the `name = "..."` line inside the `[package]` table only; a `name` in any other table (for example `[[bin]]`) is ignored. A `.rs` file belongs to the closest `Cargo.toml` above it. Production files are all `.rs` files of a Rust Kogen component except those below its top-level `tests/` directory (Rust integration tests, the counterpart of the exempt `_test.go` files).

## Decisions
- A Rust Kogen component is a directory whose `Cargo.toml` `[package]` table has `name` equal to `"kogen"` or starting with `"kogen-"`, other than `"kogen-executor"`; the name rule is the one `isKogenComponent` already applies to Go module names, shared through one helper instead of repeated, and `name` lines in other tables such as `[[bin]]` do not count. (constraint: no comments, options or fallbacks) (evidence: direct_provider.go; check.go) (source: request)
- `checkRepository` records each `Cargo.toml` directory during its existing walk, classifies it once, and runs the existing `checkDirectProvider` on each `.rs` file owned by the closest `Cargo.toml` when that package is a Kogen component, so findings keep the existing format and check id `go-direct-provider-api`, and any finding makes the command exit 1. (decision: D2, round 1) (constraint: Go classification, other checks and existing count lines unchanged) (evidence: check.go; direct_provider.go; scan_directories.go) (source: request)
- Production `.rs` files exclude those under the component's top-level `tests/` directory, mirroring the exemption of `_test.go` files for Go components; the request says "production" without defining it for Rust. (decision: D3, round 1) (evidence: check.go; check_test.go) (assumption: the user confirms that Rust integration tests under tests/ are exempt and every other .rs file of a Kogen component is scanned) (source: request)
- A Rust-only repository gets no new per-check count line, since the printed count lines come from the existing Go and Elixir manifest detection and the request asks only for findings and the exit code. (decision: D4, round 1) (evidence: main.go; check.go) (assumption: the user confirms no go-direct-provider-api count line is wanted for repositories that contain only Rust) (source: request)
- Automated Go tests are a new table-driven `TestRustDirectProvider` in `rust_direct_provider_test.go` using the existing `fixture` helper of `check_test.go`; acceptance runs the real built `kogen-canon check` on synthetic repositories whose files only contain literal text, so no provider is contacted and no credential is read. (decision: D5, round 1) (evidence: check_test.go; README.md; .kogen/project.yaml) (source: request)
- Every configured check keeps passing unchanged: format, compile, vet and go-test run by `make check`. (decision: D6, round 1) (evidence: .kogen/project.yaml; Makefile) (source: request)
- Rust Kogen component = Cargo.toml [package] name equal to kogen or starting with kogen-, not kogen-executor; scan its .rs files outside top-level tests/ with the existing checkDirectProvider and check id go-direct-provider-api (decision: D1, round 1) (constraint: no comments, options or fallbacks) (constraint: name read only from the [package] table) (evidence: check.go; direct_provider.go; scan_directories.go; check_test.go) (assumption: tests/ exemption and absence of a count line for Rust-only repositories are assumptions; in a scratch copy outside the checkout the correct overlay passed all 10 scenarios and go test, and each of the 6 wrong overlays failed its named scenario; this is not Kogen evidence.) (source: request)

## Source comparison
- Addressed: detection of Rust Kogen components from `Cargo.toml` `[package]` `name` (`"kogen"`, `"kogen-"` prefix, not `"kogen-executor"`) and the direct-provider scan of their production `.rs` files; acceptance covers `kogen-context`, `kogen` and `kogen-doctor` with `src/main.rs` containing `https://api.openai.com/v1/responses` and `OPENAI_API_KEY`, expecting both lines reported and exit 1.
- Addressed: `my-app`, `kogenic` and `kogen-executor` are not reported; a `[[bin]]` named `kogen-tool` inside `my-app` does not make it a component; the closest `Cargo.toml` decides in nested packages.
- Addressed: a clean Rust Kogen component passes with exit 0; Go tests `TestRustDirectProvider` cover failing, clean and non-Kogen cases; `make check` steps stay unchanged.
- Addressed: no comments, fallbacks, options or extra outcomes.
- Omitted by choice: `tests/` is exempt (D3) and no count line for Rust-only repositories (D4); both are recorded as assumptions.

## Tests
- A Rust Kogen component's `.rs` file with a provider host or key name is reported and a clean one is not; `kogen-executor`, non-Kogen names, names in other tables, `tests/` files and nested packages follow the closest manifest: new `TestRustDirectProvider` in `rust_direct_provider_test.go` (unit)
- `kogen-canon check` on Rust fixtures reports the provider lines and exits 1 for Kogen components, and reports nothing and exits 0 for clean, non-Kogen, `kogen-executor` and `tests/` cases: scenarios in acceptance.feature through the built binary (scenario)
- Go classification and the existing provider check keep working: existing `TestDirectProvider` in `check_test.go` (existing)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
