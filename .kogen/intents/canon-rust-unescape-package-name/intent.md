# Decode TOML escapes in Rust package names

Slug: canon-rust-unescape-package-name
Model: not applicable — classification is a stateless function of one manifest string.
Acceptance:
- .kogen/intents/canon-rust-unescape-package-name/acceptance.feature
- features/steps/canon-rust-unescape-package-name__check.js

Fix `isRustKogenComponent(manifest string) bool` so Cargo basic-string names are classified after TOML escape decoding rather than by their raw spelling. The existing inline package parser already demonstrates decoded classification; inline-table behavior, package-name locations, Rust file selection and reporting stay unchanged (evidence: direct_provider.go; rust_inline_package.go; check.go; main.go).

## Decisions
- Decode TOML basic-string escapes in `[package]` `name` and root `package.name`, including triple-quoted basic values on one line or spanning lines. Keep the existing multiline boundary and continuation behavior, then apply the existing name classification to the decoded value, including the `kogen-executor` exclusion. (decision: D1, round 1) (evidence: direct_provider.go; rust_inline_package.go; rust_direct_provider_test.go) (source: request)
- Do not unescape single-quoted or triple-single-quoted literal values. Return false on a malformed basic-string escape, including an escape recognized by Go but not by TOML, without classifying the raw value as a fallback. (decision: D2, round 1) (evidence: direct_provider.go; rust_inline_package.go) (source: request)
- Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. (source: request)
- The principles in the Room are for Kogen's own repositories, not for every repository that uses canon. (source: request)
- No AGENTS.md or GEMINI.md files. (source: request)
- Reusable modules inside a codebase come before extracting a library. (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. No unrelated TOML or check behavior changes. (source: request)

## Source comparison
- Addressed: the defect reported at `23cc85b` and Wanted 1 map to D1 and the positive CLI scenarios. The basic-string package-table row uses the exact reported reproducer; the escaped executor row uses the supplied counterexample and stays silent. The dotted and two triple-quoted layouts exercise the other affected name routes. Superseded: raw basic-string classification, which misses the reproduced escaped Kogen name.
- Addressed: Wanted 2 maps to D2 and the single-quoted and triple-quoted literal rows. Wanted 3 maps to D2 and the malformed cases, whose raw `kogen-` prefix would otherwise be classified positively. The octal case distinguishes TOML decoding from accepting Go's escape grammar wholesale.
- Addressed: all four owner decisions and the Not wanted limits remain in Decisions. No requested behavior is omitted or conflicting. The Go classifier and its regression tests are outside the automatically protected Intent, step and configuration paths (evidence: direct_provider.go; rust_inline_package.go; rust_direct_provider_test.go; .kogen/project.yaml).

## Tests
- Classify decoded basic names, including executor exclusion, in the requested forms: add focused table-driven `isRustKogenComponent` cases in `rust_direct_provider_test.go`, including the supplied reproduction (evidence: rust_direct_provider_test.go) (regression)
- Keep both literal forms raw and reject malformed basic escapes: add focused negative classification cases in `rust_direct_provider_test.go` (evidence: rust_direct_provider_test.go) (unit)
- Show classification through the real check: run the built `kogen-canon check <repo-dir>` in `acceptance.feature` on an isolated crate with the scenario's `Cargo.toml` and a plain-text provider marker on line 1 of `src/main.rs`; assert exact status and output for a finding or silence (evidence: check.go; main.go) (scenario)
- Keep existing inline parsing, multiline handling and routing: existing `TestRustInlinePackageName`, `TestRustKogenComponentMultiline`, `TestRustDirectProvider` and `make check` (evidence: rust_direct_provider_test.go; README.md; Makefile; .kogen/project.yaml) (existing)

## Feasibility
- Go 1.27.2, configured Node 24.21.0 and Cucumber 13.3.0 resolved locally; baseline `make check` passed all four checks (probe: exit 0, 3.6 s). No Cargo installation or provider connection is needed.
- Built CLI baseline reproduced the silent escaped Kogen package and the false finding for unknown and octal escapes. The plain Kogen name produced the exact finding and count and the plain executor was silent (probe: exit 0, 1.8 s).
- The retrieved [TOML v1.1.0 specification](https://toml.io/en/v1.1.0), String section, defines the reserved-escape rejection, Unicode scalar escapes and the multiline continuation rule. It is grammar evidence, not authority to change unrelated manifest parsing.
- Final-byte observer checks reached both exact finding and silence (probe: exit 0, 10.6 s), and rejected a wrong count independently of the unimplemented behavior (probe: exit 1, 8.3 s).
- The scratch control generator's Python child could not resolve the `gofmt` shim (probe: exit 1, 2.4 s); resolving `gofmt` from the active Go toolchain fixed it and all generated patches applied in their expected contexts (probe: exit 0, 0.7 s).
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-rust-unescape-package-name/acceptance.feature"],"observers":["features/steps/canon-rust-unescape-package-name__check.js"],"checks":[{"name":"good","command":"set -eu; d=$(mktemp -d); trap 'rm -rf \"$d\"' EXIT; sed 's/^      package\\.name = \"kogen\\\\u002dcanon\"$/      package.name = \"kogen-canon\"/' .kogen/intents/canon-rust-unescape-package-name/acceptance.feature > \"$d/witness.feature\"; if NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress --name '^(Recognize an escaped root dotted name|Keep the crate silent for a single-quoted literal name)$' \"$d/witness.feature\" > \"$d/log\" 2>&1 && grep -q '^2 scenarios (2 passed)$' \"$d/log\"; then printf '%s\\n' 'observer accepted the exact finding and silence'; else cat \"$d/log\"; exit 2; fi","exit":0,"output":"observer accepted the exact finding and silence\n"},{"name":"bad","command":"set -eu; d=$(mktemp -d); trap 'rm -rf \"$d\"' EXIT; sed -e 's/^      package\\.name = \"kogen\\\\u002dcanon\"$/      package.name = \"kogen-canon\"/' -e 's/^      go-direct-provider-api: 1$/      go-direct-provider-api: 2/' .kogen/intents/canon-rust-unescape-package-name/acceptance.feature > \"$d/witness.feature\"; result=0; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress --name '^Recognize an escaped root dotted name$' \"$d/witness.feature\" > \"$d/log\" 2>&1 || result=$?; if [ \"$result\" -eq 1 ] && grep -q '^1 scenario (1 failed)$' \"$d/log\" && grep -q 'kogen-canon check: got .*go-direct-provider-api: 1.*want .*go-direct-provider-api: 2' \"$d/log\"; then printf '%s\\n' 'observer rejected the wrong finding count'; exit 1; fi; cat \"$d/log\"; exit 2","exit":1,"output":"observer rejected the wrong finding count\n"}]}
