# Recognize factored Go module declarations

Slug: canon-direct-provider-module-block
Model: not applicable — classification depends only on the current manifest text; no state persists between checks.
Acceptance:
- .kogen/intents/canon-direct-provider-module-block/acceptance.feature
- features/steps/canon-direct-provider-module-block__check.js

`isKogenComponent` at `direct_provider.go:39-46` currently interprets the opening parenthesis of a factored `module` declaration as the path. This makes `kogen-canon check <repo-dir>` miss direct provider references in the affected Go module. Recognize both the existing single-line `module <path>` and `module ( ... )` blocks of the form `module ( <path> )`, including single-line and multiline blocks, quoted and unquoted paths, and declarations with or without `//` comments. Comments outside quotes do not change the path; quoted text is not a comment. Continue to apply the existing component naming rules, including major-version suffix handling and the `kogen-executor` exemption, to the declared path.

For this regression, the CLI must report the provider reference in the component's `client.go` with the existing check ID, file and line, reason and count, and exit 1. Factored `kogen-executor` and non-Kogen modules with the same reference produce no provider finding and show a count of zero; repositories with no findings exit 0. No change to Rust classification, provider matching, file selection, CLI format, configuration or protected paths is needed.

## Decisions
- [all repositories] Reusable modules come before extracting a library: Reusable modules inside a codebase come before extracting a library. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [all repositories] No AGENTS.md or GEMINI.md files. Decided by Almir in chat on 11 Dec 2026. (source: request)
- [all components] Every model call goes through kogen-executor: Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider's API or reads a provider API key. kogen-doctor was built calling OpenAI's API with a key and cannot run on any host. Decided by Almir in chat on 9 Dec 2026, restated 11 Dec 2026. (source: request)
- [kogen-canon] Canon and kogen_credo catch repeated code, serial tests and hand-written set-up: Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [kogen-canon] Room principles are for Kogen's own repositories: The principles in the Room are for Kogen's own repositories, not for every repository that uses canon. Decided by Almir in chat on 10 Dec 2026. (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. (source: request)
- Recognize single-line and multiline factored module declarations inside Canon itself, without requiring the Go tool to validate the scanned manifest. (decision: D1, round 1) (constraint: Use the same module-name classification and exemptions for unfactored and factored declarations.) (evidence: direct_provider.go; check.go; gomod_comment_test.go) (source: request)
- Preserve the existing CLI's finding, count and exit conventions and the configured check commands. Acceptance uses the built binary, an isolated local fixture, and literal source text; it makes no provider request and uses no credentials. (evidence: main.go; check.go; direct_provider.go; .kogen/project.yaml) (source: request)
- Run the repository's existing `make check` before finishing. (evidence: README.md; Makefile; scripts/check.sh) (source: request)

## Source comparison
- Addressed: Wanted 1 maps to the classification contract above and the acceptance scenarios for multiline blocks, inline blocks, and unfactored declarations. The behavior specified here is Canon recognition, not Go-tool validation.
- Addressed: The report on main (`981766b`) and Wanted 2 map to the exact multiline reproduction (`module (\n\tgithub.com/KogenWorks/kogen-doctor\n)`) in `acceptance.feature` and the separate exemption examples. The contract changes the missed finding, not the check's output protocol or its exemption policy.
- Addressed: Wanted 3 maps to focused classification unit coverage under `go test ./...` in Tests. The CLI scenarios separately catch incorrect wiring between the manifest classifier and reporting.
- Addressed: The five supplied decisions and the request's exclusions are carried in Decisions and the scope prose. No requested outcome is omitted, superseded or expanded to another checker.

## Tests
- Factored declarations classify by their paths across line layouts, quoting and comments, including the executor and non-Kogen exclusions: add focused `isKogenComponent` cases under `go test ./...` (unit)
- The reproduced multiline component reports the provider line with the existing count and exit status rather than silently passing: `Report the reproduced multiline module block` through the built CLI (regression)
- Other requested block forms report the same finding and factored exempt modules report none: `Report multiline module blocks with quotes or comments`, `Report single-line module blocks`, and `Preserve exemptions in factored module declarations` (scenario)
- Unfactored modules preserve existing classification and reporting: `Keep recognizing unfactored module declarations`, `TestGoModInlineComment` and `TestIsKogenComponentQuotedSlashes` (existing)
- The full Go test suite passes with the new cases: `go test ./...` (existing)

## Feasibility
- Go 1.27.2 `go list -m` accepted the reproduced multiline declaration and the double-quoted multiline declaration with comments, but rejected inline blocks and backtick-quoted paths. The latter forms are Canon recognition cases, not a promise that `go list` will accept them. Scratch CLI probes reproduced exit 0 with no finding and confirmed the existing finding format with an unfactored declaration. The wrapper probes completed with exit 0; `GOFLAGS=-trimpath go test ./...` passed on the baseline.
- The installed Cucumber reports 13.3.0; baseline `make check` passed all four checks (probe exit 0). The exact reproduction scenario reached its Then assertion against the baseline and failed on the missing finding, count and exit status (probe exit 1).
- The first scratch control generator exited 1 on an incorrect patch anchor; the corrected generator exited 0 and produced the bounded overlays in `controls.json`.
