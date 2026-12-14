# Exclude receiver methods from go-init

Slug: canon-go-init-ignore-methods
Model: not applicable — classification of a Go declaration has no state transition.
Acceptance:
- .kogen/intents/canon-go-init-ignore-methods/acceptance.feature
- features/steps/canon-go-init-ignore-methods__check.js

Fix the `go-init` false positive in `checkGoProduction` in `go_checks.go`. A method named `init` is not a package initializer. Preserve package-level initializer detection, its existing exemptions and reporting, and all other checks. (evidence: go_checks.go; checks/go.md; main.go)

## Decisions
- `go-init` in `go_checks.go` ignores methods with a receiver (`fn.Recv != nil`) even when named `init`. (evidence: go_checks.go) (source: request)
- Package-level `func init()` functions in non-main Go packages with import side effects or global hook assignments still produce `go-init` findings, subject to the existing exemptions. Keep one finding per flagged declaration at its declaration line with the existing reason. (evidence: go_checks.go; checks/go.md) (source: request)
- No comments, no fallbacks, no options, nothing beyond the requested outcomes. (source: request)
- [all repositories] Reusable modules come before extracting a library: Reusable modules inside a codebase come before extracting a library. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [all components] Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider's API or reads a provider API key. Reason: kogen-doctor was built calling OpenAI's API with a key and cannot run on any host. Decided by Almir in chat on 9 Dec 2026, restated 11 Dec 2026. (source: request)
- [kogen-canon] Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [kogen-canon] Room principles are for Kogen's own repositories, not for every repository that uses canon. Decided by Almir in chat on 10 Dec 2026. (source: request)

## Source comparison
- Addressed and superseded: Problem and Wanted 1 map to the first Decision and the `srv.go` fixture in `acceptance.feature`. The probe reproduced the historical `go run . check <dir>` failure from `981766b`: the spurious `go-init srv.go:7 init performs import side effects or installs global hooks`. The fixture preserves that method and declaration line; the expected output excludes it. Acceptance invokes the compiled binary on the same `check <repo-dir>` route so the exit status belongs to the CLI. (evidence: go_checks.go; check.go; main.go)
- Addressed: Wanted 2 maps to the second Decision and the two genuine findings in `acceptance.feature`, one for each cause in a package-level initializer. The scenario asserts complete ordered stdout, exit 1 and empty stderr. (evidence: go_checks.go; check.go; main.go)
- Addressed: Wanted 3 maps to the focused Go regression below and a passing `go test ./...`. Preserve the configured checks and README's `make check`. The checker and its unit test file are outside the protected baseline. (evidence: go_checks.go; go_checks_test.go; .kogen/project.yaml; README.md)
- Addressed: the owner's all-repositories rule, "No AGENTS.md or GEMINI.md files" (Almir, 11 Dec 2026), is a scope boundary; this Intent neither adds nor relies on either file. The other four owner decisions and Not wanted are carried under Decisions. No scope change, omission or protected implementation edit is required.

## Tests
- A non-main struct method named `init` that calls an imported package produces no `go-init` finding alongside a package-level `init` that does: Add a focused Go regression for `checkGoProduction(path, rel)` with both declarations in a single non-main source file; the returned `[]finding` (check, file, line, reason) contains the genuine initializer finding but none for the receiver method. (evidence: go_checks.go; go_checks_test.go; check.go) (regression)
- Package-level import side effects and global hook assignments still produce findings: Keep the existing imported-call and hook coverage in `go_checks_test.go` and the full `go test ./...` passing. (evidence: go_checks_test.go; .kogen/project.yaml) (existing)
- The CLI distinguishes methods from package initializers: Run the built `kogen-canon check <repo-dir>` on the isolated Go module in `acceptance.feature` and compare the complete result. (evidence: main.go; check.go; .kogen/project.yaml) (scenario)

## Feasibility
- Go 1.27.2, Node 24.21.0 and Cucumber 13.3.0 are available. The unchanged checkout passed `go test ./...` and `make check` (probe: exit 0, 21.9 s).
- The reported method-only fixture reproduced the line-7 false positive (probe: exit 1, 20.2 s). The first control-generation probe rejected an indentation assumption (exit 1, 1.0 s); the corrected generator emitted bounded control patches (exit 0, 0.1 s).
- Renaming only the method in the witness lets the unchanged checker report exactly the two genuine findings (good probe: exit 0, 20.9 s). Removing the hook assignment from that witness tests rejection of a missing finding while CLI exit 1 still holds (bad probe: exit 1, 19.9 s).
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-go-init-ignore-methods/acceptance.feature"],"observers":["features/steps/canon-go-init-ignore-methods__check.js"],"checks":[{"name":"good","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed 's/func (s \\*Server) init()/func (s *Server) start()/' .kogen/intents/canon-go-init-ignore-methods/acceptance.feature > \"$d/witness.feature\"; if NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress \"$d/witness.feature\" > \"$d/log\" 2>&1; then printf '%s\\n' 'observer accepted both package findings'; else cat \"$d/log\"; exit 2; fi","exit":0,"output":"observer accepted both package findings\n"},{"name":"bad","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed -e 's/func (s \\*Server) init()/func (s *Server) start()/' -e 's/Hook = func() {}/_ = Hook/' .kogen/intents/canon-go-init-ignore-methods/acceptance.feature > \"$d/witness.feature\"; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress \"$d/witness.feature\" > \"$d/log\" 2>&1; result=$?; if [ \"$result\" -eq 1 ] && grep -q 'kogen-canon check: got .*go-init: 1.*; want .*go-init: 2' \"$d/log\"; then printf '%s\\n' 'observer rejected a missing hook finding'; exit 1; fi; cat \"$d/log\"; exit 2","exit":1,"output":"observer rejected a missing hook finding\n"}]}
