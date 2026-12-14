# Exempt Go skips inside switch branches

Slug: canon-go-skip-inside-switch
Model: not applicable — classifying a skip call from its enclosing statements has no persistent state or transitions.
Acceptance:
- .kogen/intents/canon-go-skip-inside-switch/acceptance.feature
- features/steps/canon-go-skip-inside-switch__check.js

`checkGo` currently recognizes only an enclosing `if` when deciding whether a testing skip is conditional. Consequently, `go-unconditional-skip` reports skips guarded by a switch branch (evidence: check.go). The request reproduced this on main `9c8ed70` with `go test -v -run TestReproGoSwitchSkip .`; the reported finding was in `a_test.go` at line 9. The supplied Windows example is exercised through the CLI, without running the fixture tests or depending on the host OS.

Exempt the body of a branch of an expression switch or type switch from `go-unconditional-skip`, just as an enclosing `if` already exempts a skip. A skip outside those guards remains reportable. Do not change which receivers or methods are recognized, other checks, or the format of findings. No comments, fallbacks, options, or unrelated changes.

Acceptance builds this repository's CLI with the Go toolchain declared in `go.mod` (observed Go 1.27.2) and runs `kogen-canon check <repo-dir>` against a fresh temporary module with `go.mod` and `a_test.go`. The fixture is parsed, not executed (evidence: go.mod; check.go; main.go). The command prints `<check> <relative-file>:<line> <reason>` for each finding and `<check>: <count>` for each applicable check on stdout. It exits 0 with no findings and 1 with findings, with empty stderr on those completed scans; errors exit 2 and print diagnostics to stderr (evidence: main.go). The configured Cucumber runner supplies Node and Cucumber (evidence: .kogen/project.yaml).

## Decisions
- `t.Skip`, `t.Skipf`, and `t.SkipNow` inside a `case` branch of a `switch` or type `switch` statement produce no `go-unconditional-skip` finding. A top-level unconditional `t.Skip("...")` outside any `if` or `switch` is still reported as `go-unconditional-skip`. (source: request)
- The exemption is for branch bodies, including `default`; it does not extend to a switch initializer or a `select` clause. Existing `if` exemptions still apply independently. (evidence: check.go; check_test.go) (source: request)
- Preserve the existing report for findings that remain, including the reason `<receiver>.<Method> outside an if statement`. (evidence: check.go; check_test.go; main.go) (source: request)
- [all components] Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider's API or reads a provider API key. Reason: kogen-doctor was built calling OpenAI's API with a key and cannot run on any host. Decided by Almir in chat on 9 Dec 2026, restated 11 Dec 2026. (source: request)
- [all repositories] Reusable modules inside a codebase come before extracting a library. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [all repositories] No AGENTS.md or GEMINI.md files. Decided by Almir in chat on 11 Dec 2026. (source: request)
- [kogen] No hard limits on time, size or tries anywhere in Kogen; only soft targets. Reason: a limit that suits a small repository blocks a large one. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [kogen-canon] Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [kogen-canon] The principles in the Room are for Kogen's own repositories, not for every repository that uses canon. Decided by Almir in chat on 10 Dec 2026. (source: request)

## Source comparison
- Addressed: Wanted 1 and the `runtime.GOOS` / `case "windows"` / `t.Skip("unix only")` reproduction are covered by “Expression switch branches guard skip calls”; that scenario and “Type switch branches guard skip calls” cover all three skip methods and expect zero findings each. The historical test invocation is evidence of the bug, not a test name the acceptance runner depends on.
- Addressed: Wanted 2 is covered by “Unconditional skips remain findings”, which asserts the top-level finding and the exact count. Its initializer and `select` counterexamples distinguish a branch exemption from a blanket enclosure exemption; its `if` example preserves the existing exemption.
- Addressed: Wanted 3 uses the existing configured `go-test` gate and Go coverage named in Tests. The README's `make check` remains the project check. No configuration or protected implementation edits are required.
- Superseded: the if-only classification in `checkGo` changes only for skip calls in switch branch bodies. Omitted as requested: comments, fallbacks, options and unrelated work. The six supplied Decisions are carried as constraints without expanding the change.

## Tests
- Expression and type switch branch bodies exempt all three skip methods: extend `TestGoSkipReceivers` in `check_test.go` with switch branch cases that fail before the fix (evidence: check_test.go) (regression)
- The CLI distinguishes switch branch skips from reported unconditional skips and preserves the `if` exemption: the three scenarios in `acceptance.feature` (scenario)
- Existing unconditional and `if`-guarded skip behavior and the Go suite still pass: `TestGoChecks` and the configured `GOFLAGS=-trimpath go test ./...` (evidence: check_test.go; .kogen/project.yaml) (existing)

## Feasibility
- The unchanged suite and all four `make check` steps passed (probes: exit 0 for `go version && go test ./...` and `make check`).
- evidence: {"id":"skip-report-observer","kind":"observer","inputs":[".kogen/intents/canon-go-skip-inside-switch/acceptance.feature"],"observers":["features/steps/canon-go-skip-inside-switch__check.js"],"checks":[{"name":"good","command":"set -eu; tmp=$(mktemp -d); trap 'rm -rf \"$tmp\"' EXIT; feature=.kogen/intents/canon-go-skip-inside-switch/acceptance.feature; if ! NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --name '^Unconditional skips remain findings$' --format progress \"$feature\" >\"$tmp/out\" 2>&1 || ! grep -Fq '1 scenario (1 passed)' \"$tmp/out\"; then cat \"$tmp/out\"; exit 2; fi; printf 'Baseline skip report accepted\\n'","exit":0,"output":"Baseline skip report accepted\n"},{"name":"bad","command":"set -eu; tmp=$(mktemp -d); trap 'rm -rf \"$tmp\"' EXIT; sed 's/t.Skip(\"always\")/t.Skip(\"always\"); t.Skip(\"also unconditional\")/' .kogen/intents/canon-go-skip-inside-switch/acceptance.feature >\"$tmp/bad.feature\"; status=0; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --name '^Unconditional skips remain findings$' --format progress \"$tmp/bad.feature\" >\"$tmp/out\" 2>&1 || status=$?; if [ \"$status\" -ne 1 ] || ! grep -Fq '1 scenario (1 failed)' \"$tmp/out\" || ! grep -Fq 'got skip check result, want the stated result' \"$tmp/out\" || ! grep -Fq 'go-unconditional-skip: 4' \"$tmp/out\"; then cat \"$tmp/out\"; exit 2; fi; printf 'Extra skip finding rejected\\n'; exit 1","exit":1,"output":"Extra skip finding rejected\n"}]}
