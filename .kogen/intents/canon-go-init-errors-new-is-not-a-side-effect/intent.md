# Allow errors.New in library init

Slug: canon-go-init-errors-new-is-not-a-side-effect
Model: not applicable — classifying an init from its source does not involve state transitions.
Acceptance:
- .kogen/intents/canon-go-init-errors-new-is-not-a-side-effect/acceptance.feature
- features/steps/canon-go-init-errors-new-is-not-a-side-effect__check.js

Stop reporting a library init whose only action assigns a newly constructed standard-library error to a package-level error variable. Replace the classification of that constructor call as an import side effect; preserve detection of other side effects and global hooks. No comments, no fallbacks, no options, nothing beyond the requested outcomes.

## Decisions
- `kogen-canon check` on a library package whose only init assigns an `errors.New` result to a package-level error variable prints no `go-init` finding. The exception is for `New` resolved to the standard-library `errors` import path under the existing selector rules, not for other imports or selectors, and does not suppress any independently reportable operation. (evidence: go_checks.go; checks/go.md) (source: request)
- `kogen-canon check` still prints a `go-init` finding for a library init that registers a flag with `flag.Bool` or an HTTP handler with `http.HandleFunc`. Each finding names the init declaration's one-based line and prints `init performs import side effects or installs global hooks`. (evidence: go_checks.go; main.go) (source: request)
- The CLI interface stays `kogen-canon check <repo-dir>`. A successful scan writes any findings as `<check> <relative-file>:<line> <reason>` followed by `<check>: <count>` summaries to stdout, leaves stderr empty, and exits 0 without findings or 1 with findings. A usage or scan error still exits 2. (evidence: main.go; check.go) (source: request)
- Every existing go-init test of the repository still passes. (evidence: go_checks_test.go; go_init_versioned_test.go; .kogen/project.yaml) (source: request)
- [all repositories] No AGENTS.md or GEMINI.md files. Decided by Almir in chat on 11 Dec 2026. (source: request)
- [all repositories] Reusable modules inside a codebase come before extracting a library. Decided by Almir in chat on 10 Dec 2026. (source: request)
- [all repositories] Every commit is authored as Almir Sarajcic (no diacritics), signed with his GitHub-enrolled GPG key, and shows Verified on GitHub. A plain git commit does the signing (commit.gpgsign set in every checkout on every host); no special flags, no amend, re-sign or rewrite workarounds. No AI or Claude attribution, ever. (source: request)
- [kogen] No hard limits on time, size or tries anywhere in Kogen; only soft targets. Reason: a limit that suits a small repository blocks a large one. Decided by Almir in chat on 10 Dec 2026. (source: request)

## Source comparison
- Addressed: Wanted 1 and the `0302987` reproduction with `kogen-canon check /tmp/fx3` map to “Initialize a package error without a finding.” It scans an isolated module containing the supplied package, declaration and assignment in `a.go` instead of depending on the historical path or line layout. Superseded: the false-positive classification in `go_checks.go`'s `checkGoProduction` imported-call branch, not the policy in `checks/go.md`.
- Addressed: Wanted 2 maps to the two registration scenarios; each supplied call is scanned independently, with the finding text, location, count and exit status checked. Wanted 3 maps to retaining existing tests and the configured Go suite, not to replacing existing coverage with the three new fixtures.
- Addressed: all four owner decisions and all Not wanted exclusions are carried above. No requested outcome is omitted or conflicts with the protection contract: `go_checks.go` and `go_checks_test.go` are outside the protected baseline; no project configuration, documentation or unrelated check needs to change.

## Tests
- Error construction assigned to a package-level error is not an import side effect: extend `TestGoInitImportSelectors` in `go_checks_test.go` with the reproducing input and no findings (unit)
- The CLI reports no go-init finding for the reported package: run “Initialize a package error without a finding” against the built binary (regression)
- Flag registration remains reportable: run “Report flag registration in library init” (scenario)
- HTTP handler registration remains reportable: run “Report HTTP handler registration in library init” (scenario)
- Every existing go-init test still passes: retain and run existing go-init scenarios and the existing Go suite through `make check` (existing)

## Feasibility
- Go 1.27.2, Node 24.21.0 and Cucumber 13.3.0 ran locally; baseline `make check` passed format, build, vet and Go tests (exit 0, 18.7 s combined). Acceptance uses `.kogen/project.yaml`'s `KOGEN_NODE` and `KOGEN_CUCUMBER` environment and a built CLI from the checkout root. The CLI scans each source fixture without importing or executing it.
- Generated the bounded implementation controls from the current `go_checks.go` in scratch (exit 0, 0.2 s). The correct overlay passed `make check` and 45 existing go-init scenarios (exit 0, 46.2 s combined). The final observer accepted the unchanged flag fixture (exit 0, 26.7 s) and rejected the same finding at an unexpected path with the same CLI status (exit 1, 16.8 s).
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-go-init-errors-new-is-not-a-side-effect/acceptance.feature"],"observers":["features/steps/canon-go-init-errors-new-is-not-a-side-effect__check.js"],"checks":[{"name":"good","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; if NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --tags @flag_registration --format progress .kogen/intents/canon-go-init-errors-new-is-not-a-side-effect/acceptance.feature > \"$d/log\" 2>&1; then printf '%s\\n' 'observer accepted flag registration output'; else cat \"$d/log\"; exit 2; fi","exit":0,"output":"observer accepted flag registration output\n"},{"name":"bad","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed 's/\"a[.]go\"/\"b.go\"/' .kogen/intents/canon-go-init-errors-new-is-not-a-side-effect/acceptance.feature > \"$d/witness.feature\" || exit 2; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/*.js' --tags @flag_registration --format progress \"$d/witness.feature\" > \"$d/log\" 2>&1; result=$?; if [ \"$result\" -eq 1 ] && grep -q 'kogen-canon check: got .*go-init b[.]go:3.*want .*go-init a[.]go:3' \"$d/log\"; then printf '%s\\n' 'observer rejected an incorrect finding path at the same CLI status'; exit 1; fi; cat \"$d/log\"; exit 2","exit":1,"output":"observer rejected an incorrect finding path at the same CLI status\n"}]}
