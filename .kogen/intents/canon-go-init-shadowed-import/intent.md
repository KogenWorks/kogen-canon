# Ignore shadowed imports in go-init

Slug: canon-go-init-shadowed-import
Model: not applicable — each selector is classified from source without a state transition.
Acceptance:
- .kogen/intents/canon-go-init-shadowed-import/acceptance.feature
- features/steps/canon-go-init-shadowed-import__check.js

Fix `go-init` false positives in `checkGoProduction(path, rel)` in `go_checks.go`. A selector on a local variable is not an imported-package side effect merely because the local variable and the import share a name. Change only the two import-selector cases; preserve existing scope, exemptions and global-hook checks. No comments, fallbacks, options or unrelated changes.

## Decisions
- `checkGoProduction` reports no `go-init` finding when `init()` in a non-`main` package calls a method on or assigns a field of a local variable that shadows an imported package identifier. (decision: D1, round 1) (evidence: go_checks.go) (source: request)
- `checkGoProduction` still reports `go-init` when `init()` calls a function from a non-exempt imported package or assigns to an exported variable of an imported package without shadowing, subject to the existing scope exclusions. Keep one finding per flagged `init`, using its declaration line and the existing reason. (decision: D2, round 1) (evidence: go_checks.go; checks/go.md) (source: request)
- [all repositories] Reusable modules come before extracting a library. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [all repositories] No AGENTS.md or GEMINI.md files. Decided by Almir in chat on 11 Dec 2026. (source: request)
- [all components] Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider API or reads a provider API key. Decided by Almir in chat on 9 Dec 2026, restated 11 Dec 2026. (source: request)
- [kogen-canon] Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. Decided by Almir in chat on 10 Dec 2026. (source: request)

## Source comparison
- Addressed: the Problem identifies the import-name-only classification at `go_checks.go:101-140`; its `go test -v -run TestReproCanon .` is historical evidence, not a prerequisite. The acceptance fixture `a.go` preserves the supplied package, import, init body and declaration line. D1 supersedes the spurious line-6 finding. Fixtures `b.go` and `c.go` exercise the call and field assignment independently, so either remaining false positive is observable.
- Addressed: Wanted 2 maps to D2 and the two ordered findings in acceptance for `d.go` (imported call) and `e.go` (imported variable assignment). `checkGoProduction` takes a source file path and a relative reporting path and returns `[]finding` records with check, file, line and reason. The scenario runs the existing `kogen-canon check <repo-dir>` route via `checkRepository` and compares the exit status, exact ordered stdout and empty stderr. (evidence: go_checks.go; check.go; main.go)
- Addressed: Wanted 3 maps to the focused Go regression in Tests and the requirement to pass `go test ./...`. Keep the README's `make check` and the configured checks in force. Both the checker and its unit test file are outside the protected baseline. (evidence: README.md; .kogen/project.yaml; go_checks.go; go_checks_test.go)
- Addressed: all four owner decisions are carried under Decisions. The scope paragraph preserves the Not wanted restrictions. No requested outcome is omitted or conflicts with an existing requirement.

## Tests
- A shadowed method call and a shadowed field assignment in library init each yield no `go-init` finding: Add a focused test in `go_checks_test.go` exercising `checkGoProduction(path, rel)` with each operation separately and with the supplied combined reproduction (regression)
- A real non-exempt package call and a real imported-variable assignment each still yield a `go-init` finding at the init declaration: Include a separate case for each in the same focused checker test (unit)
- The real command excludes shadowed selectors and retains both real import findings: Run the built CLI on the acceptance fixture and compare its entire result (scenario)

## Feasibility
- Go 1.27.2 is available; the unchanged checkout passed `go test ./...` and all four `make check` commands (probe: exit 0, 8.1 s).
- Node 24.21.0 and Cucumber 13.3.0 are available through the configured runner environment (probe: exit 0, 1.7 s).
- Generated local implementation and negative-control patches against the current `go_checks.go` (probe: exit 0, 0.4 s).
- For the observer witness, rename the three local receivers and their bindings so the old scanner reports only the two genuine findings (good probe: exit 0, 1.5 s). Remove the imported assignment from that witness to demonstrate the exact-result observer rejects a missing finding even when the CLI exit status is unchanged (bad probe: exit 1, 1.6 s).
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-go-init-shadowed-import/acceptance.feature"],"observers":["features/steps/canon-go-init-shadowed-import__check.js"],"checks":[{"name":"good","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed '/func init() { os :=/s/os/stub/g' .kogen/intents/canon-go-init-shadowed-import/acceptance.feature > \"$d/witness.feature\"; if NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress \"$d/witness.feature\" > \"$d/log\" 2>&1; then printf '%s\\n' 'observer accepted both findings'; else cat \"$d/log\"; exit 2; fi","exit":0,"output":"observer accepted both findings\n"},{"name":"bad","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed -e '/func init() { os :=/s/os/stub/g' -e 's/os[.]Stdout = os[.]Stderr/_ = os.Stderr/' .kogen/intents/canon-go-init-shadowed-import/acceptance.feature > \"$d/witness.feature\"; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --format progress \"$d/witness.feature\" > \"$d/log\" 2>&1; result=$?; if [ \"$result\" -eq 1 ] && grep -q 'kogen-canon check: got .*go-init: 1.*want status 1' \"$d/log\"; then printf '%s\\n' 'observer rejected a missing finding'; exit 1; fi; cat \"$d/log\"; exit 2","exit":1,"output":"observer rejected a missing finding\n"}]}
