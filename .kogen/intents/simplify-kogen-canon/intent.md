# Simplify Go and Rust manifest detection

Slug: simplify-kogen-canon
Model: not applicable — manifest classification is stateless and removes unused parsing code without changing any state machine
Acceptance:
- .kogen/intents/simplify-kogen-canon/acceptance.feature
- features/steps/simplify-kogen-canon__check.js

Simplify Kogen component manifest detection in `direct_provider.go` by removing unused, defensive Go and TOML manifest parsing and its dedicated files, tests and historical acceptance suites while preserving real-world plain `go.mod` and `Cargo.toml` detection.

Replace `isKogenComponent` in `direct_provider.go` (lines 22-73) with one match of the first plain unquoted `module <path>` line, then `isKogenName(importPathName(path))`. Do not handle compact or factored `module(...)` / `module ( ... )` declarations, double-quoted or backtick-quoted module paths, attached `//` comments without whitespace, or leading UTF-8 byte-order marks. Preserve major-version suffix stripping via `importPathName`, `kogen` / `kogen-` matching, `kogen-executor` exemption, ignoring commented lines (`// module ...`), and trailing whitespace-separated comments (`module <path> // comment`).

Replace `isRustKogenComponent` in `direct_provider.go` (lines 75-181) with one match of `name = "<value>"` inside the `[package]` table, then `isKogenName(name)`. Do not handle leading UTF-8 byte-order marks, inline-table `package = { ... }` declarations, dotted `package.name` keys, quoted `["package"]` / `"name"` / `'name'` keys, single-quoted or multiline TOML strings, or TOML escape decoding. Remove `rustDecodeBasicName` (lines 183-209) and `rustMultilineQuote` (lines 211-257) from `direct_provider.go`, and delete `rust_inline_package.go` (`rustInlinePackageName` and `rustInlineString`). Keep callers in `check.go` (lines 71 and 79) unchanged.

Delete Go test files that exist only for the removed manifest forms: `direct_provider_bom_test.go`, `rust_inline_escapes_test.go`, `rust_direct_provider_test.go` and `gomod_comment_test.go`. In `check_test.go`, remove the double-quoted module subcase (`"example.org/kogen-doctor/v99"`) from `TestDirectProvider` while keeping plain `go.mod` coverage there, and add one focused test for a plain `Cargo.toml` (`[package]` with `name = "<value>"`, covering Kogen component detection, `kogen-executor` and non-Kogen exclusions, non-package tables, `tests/` exclusion and nested manifests).

For mixed historical Intents that contain both removed forms and retained plain `go.mod` or plain `Cargo.toml` cases (`canon-direct-provider-module-block`, `canon-gomod-quoted-module-slashes`, `canon-rust-multiline-package-name`, `canon-rust-multiline-toml-package-name`, `canon-rust-single-quoted-cargo-name`, `canon-rust-toml-quoted-pkg-cont` and `recognize-versioned-kogen-modules`), apply only the exact narrowly scoped `acceptance.feature` replacements recorded in `protected-changes.json`, preserving all retained cases and keeping their step files and drivers intact. Keep `canon-check-no-direct-provider-api` and `canon-direct-provider-rust-components` unchanged.

The eleven historical Intents below test only the removed manifest forms and are retired file by file:

This change retires .kogen/intents/canon-cargo-inline-package-table/intent.md.
This change retires .kogen/intents/canon-cargo-inline-package-table/acceptance.feature.
This change retires .kogen/intents/canon-cargo-inline-package-table/controls.json.
This change retires features/steps/canon-cargo-inline-package-table__check.js.
This change retires .kogen/intents/canon-direct-provider-utf8-bom/intent.md.
This change retires .kogen/intents/canon-direct-provider-utf8-bom/acceptance.feature.
This change retires .kogen/intents/canon-direct-provider-utf8-bom/controls.json.
This change retires features/steps/canon-direct-provider-utf8-bom__check.js.
This change retires features/steps/canon-direct-provider-utf8-bom__driver/result.cjs.
This change retires .kogen/intents/canon-gomod-compact-module-block/intent.md.
This change retires .kogen/intents/canon-gomod-compact-module-block/acceptance.feature.
This change retires .kogen/intents/canon-gomod-compact-module-block/controls.json.
This change retires features/steps/canon-gomod-compact-module-block__check.js.
This change retires features/steps/canon-gomod-compact-module-block__driver/result.cjs.
This change retires .kogen/intents/canon-gomod-compact-quoted-module/intent.md.
This change retires .kogen/intents/canon-gomod-compact-quoted-module/acceptance.feature.
This change retires .kogen/intents/canon-gomod-compact-quoted-module/controls.json.
This change retires features/steps/canon-gomod-compact-quoted-module__check.js.
This change retires features/steps/canon-gomod-compact-quoted-module__driver/result.cjs.
This change retires .kogen/intents/canon-gomod-inline-comment-provider/intent.md.
This change retires .kogen/intents/canon-gomod-inline-comment-provider/acceptance.feature.
This change retires .kogen/intents/canon-gomod-inline-comment-provider/controls.json.
This change retires features/steps/canon-gomod-inline-comment-provider__check.js.
This change retires .kogen/intents/canon-rust-dotted-package-name/intent.md.
This change retires .kogen/intents/canon-rust-dotted-package-name/acceptance.feature.
This change retires .kogen/intents/canon-rust-dotted-package-name/controls.json.
This change retires features/steps/canon-rust-dotted-package-name__check.js.
This change retires .kogen/intents/canon-rust-inline-package-toml-escapes/intent.md.
This change retires .kogen/intents/canon-rust-inline-package-toml-escapes/acceptance.feature.
This change retires .kogen/intents/canon-rust-inline-package-toml-escapes/controls.json.
This change retires features/steps/canon-rust-inline-package-toml-escapes__check.js.
This change retires .kogen/intents/canon-rust-inline-package-trailing-comment/intent.md.
This change retires .kogen/intents/canon-rust-inline-package-trailing-comment/acceptance.feature.
This change retires .kogen/intents/canon-rust-inline-package-trailing-comment/controls.json.
This change retires features/steps/canon-rust-inline-package-trailing-comment__check.js.
This change retires .kogen/intents/canon-rust-quoted-name-key/intent.md.
This change retires .kogen/intents/canon-rust-quoted-name-key/acceptance.feature.
This change retires .kogen/intents/canon-rust-quoted-name-key/controls.json.
This change retires features/steps/canon-rust-quoted-name-key__check.js.
This change retires .kogen/intents/canon-rust-toml-multiline-section/intent.md.
This change retires .kogen/intents/canon-rust-toml-multiline-section/acceptance.feature.
This change retires .kogen/intents/canon-rust-toml-multiline-section/controls.json.
This change retires features/steps/canon-rust-toml-multiline-section__check.js.
This change retires .kogen/intents/canon-rust-unescape-package-name/intent.md.
This change retires .kogen/intents/canon-rust-unescape-package-name/acceptance.feature.
This change retires .kogen/intents/canon-rust-unescape-package-name/controls.json.
This change retires features/steps/canon-rust-unescape-package-name__check.js.

## Decisions
- Replace isKogenComponent in direct_provider.go with one match of the first plain unquoted module <path> line, removing compact, factored, quoted, backtick, attached-comment and UTF-8 BOM parsing (decision: D1, round 1) (constraint: Preserve isKogenName(importPathName(path)) and keep check.go callers unchanged) (evidence: direct_provider.go; check.go; check_test.go; direct_provider_bom_test.go; gomod_comment_test.go) (source: request)
- Replace isRustKogenComponent in direct_provider.go with one match of name = "<value>" inside the [package] table, and delete rustDecodeBasicName, rustMultilineQuote and rust_inline_package.go (decision: D2, round 1) (constraint: Keep check.go callers unchanged and preserve plain [package] name = "<value>" classification including kogen-executor exemption and non-package table exclusion) (evidence: direct_provider.go; rust_inline_package.go; check.go; rust_direct_provider_test.go; rust_inline_escapes_test.go) (source: request)
- Delete Go test files that exist only for removed manifest forms (direct_provider_bom_test.go, rust_inline_escapes_test.go, rust_direct_provider_test.go and gomod_comment_test.go) and remove the quoted-module subcase from TestDirectProvider in check_test.go (decision: D3, round 1) (constraint: Keep one focused Go test for plain go.mod in check_test.go and one focused Go test for plain Cargo.toml in check_test.go) (evidence: check_test.go; direct_provider_bom_test.go; rust_inline_escapes_test.go; rust_direct_provider_test.go; gomod_comment_test.go) (source: request)
- Narrowly replace the seven mixed historical acceptance.feature files via protected-changes.json and retire file by file the eleven historical intents that cover only removed manifest forms (decision: D4, round 1) (constraint: Preserve every retained valid case and assertion in mixed historical intents without deleting mixed features or their drivers) (evidence: .kogen/intents/canon-direct-provider-module-block/acceptance.feature; .kogen/intents/canon-gomod-quoted-module-slashes/acceptance.feature; .kogen/intents/canon-rust-multiline-package-name/acceptance.feature; .kogen/intents/canon-rust-multiline-toml-package-name/acceptance.feature; .kogen/intents/canon-rust-single-quoted-cargo-name/acceptance.feature; .kogen/intents/canon-rust-toml-quoted-pkg-cont/acceptance.feature; .kogen/intents/recognize-versioned-kogen-modules/acceptance.feature) (source: request)

## Source comparison
- Addressed: Request item 1 (`direct_provider.go` `isKogenComponent` lines 22-73 replaced with one match of the first plain `module <path>` line then `isKogenName(importPathName(path))`) maps to D1 and the Go acceptance scenarios.
- Addressed: Request items 2, 3 and 4 (`isRustKogenComponent` lines 75-181 replaced with one match of `name = "<value>"` inside `[package]`; removal of `rustDecodeBasicName`, `rustMultilineQuote` and `rust_inline_package.go`) map to D2 and the Rust and file/symbol removal acceptance scenarios.
- Addressed: Request item 5 (removal of `direct_provider_bom_test.go`, `rust_inline_escapes_test.go`, `rust_direct_provider_test.go`, plus `gomod_comment_test.go` and the quoted subcase in `check_test.go`, keeping one test each for plain `go.mod` and plain `Cargo.toml`) maps to D3.
- Addressed: Owner exact-replacement and retirement instructions (preserve mixed historical features and drivers via exact `protected-changes.json` replacements for the seven mixed Intents; retire file by file only the eleven Intents whose scenarios cover exclusively removed forms; keep `check.go` lines 71 and 79 unchanged) map to D4 and the explicit retirement sentences.
- Addressed: Repository checks (`format`, `compile`, `vet`, `go-test`) and unchanged real-use behavior for plain `go.mod` and plain `Cargo.toml` remain verified.

## Tests
- Plain go.mod component classification and direct-provider reporting remain intact without quoted-path cases: update `TestDirectProvider` in `check_test.go` (existing)
- Plain Cargo.toml component classification and direct-provider reporting remain intact after removing `rust_direct_provider_test.go`: add focused `TestRustDirectProvider` in `check_test.go` (unit)
- Removed source/test files and helper symbols are gone, removed Go and Rust manifest forms are no longer classified as Kogen components, and plain go.mod and Cargo.toml manifests still report or exempt accurately through `kogen-canon check`: scenarios in `acceptance.feature` (scenario)
- Repository formatting, compilation, vetting and Go tests pass after simplification: configured `format`, `compile`, `vet` and `go-test` checks (existing)

## Feasibility
- none
