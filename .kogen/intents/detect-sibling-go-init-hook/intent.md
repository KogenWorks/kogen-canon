# Detect sibling Go init hooks

Slug: detect-sibling-go-init-hook
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/detect-sibling-go-init-hook/acceptance.feature
- features/steps/detect-sibling-go-init-hook__check.js

The `go-init` check reports a library init function that assigns a package-level function variable (a global hook). Today it only recognises a hook declared in the same file. This Intent makes it also recognise a hook declared in another non-test file of the same directory and the same Go package, so `Hook = func() {}` in an init is reported when a sibling file declares `var Hook = func() {}` or `var Hook func()`. A local variable that shadows the name, a declaration in another package or another directory, existing exclusions, single-file findings and harmless table initialization keep their current results. Nothing is replaced or removed.

## Decisions
- A library init that assigns a package-level function variable declared in a sibling file yields exactly one go-init finding, at the line of that init function (for the example, library/register.go:2). (evidence: go_checks.go; go_checks_test.go; checks/go.md) (source: request)
- A sibling declaration counts as a hook under the rule already used for same-file declarations: `var X func()` (function type) or a `var X = func() {...}` value. (evidence: go_checks.go) (source: request)
- A hook is supplied only by non-test .go files of the same directory whose package clause equals the init file's package; declarations from other directories or other packages never supply a match, and a local variable (for example `Hook := func() {}; Hook()`) is never a match. (evidence: go_checks.go) (assumption: a declaration only in a _test.go sibling is not visible to production code, so it supplies no match) (source: request)
- No new setting, flag, option, comment or fallback; the existing exclusions (main packages, harness/testdata directories) and the same-file logic stay as they are. (evidence: go_checks.go; checks/go.md) (source: request)
- Permanent regression coverage is a repository-level Go test through checkRepository for both outcomes, and CLI scenarios through the built command; every new Cucumber step and hook sets `{ timeout: -1 }` and no child command (go build, check) gets a timeout, so no inherited deadline applies to setup, commands or cleanup. Other step files and drivers are untouched. (evidence: go_checks_test.go; features/steps/ignore-heredoc-examples-in-swallowed-errors__check.js; .kogen/project.yaml) (source: request)
- A library init that assigns a package-level function variable declared in a sibling file yields exactly one go-init finding, at the init function's line. (decision: D1, round 1) (evidence: go_checks.go; go_checks_test.go; checks/go.md) (assumption: Probes in a scratch copy only: the fix passed TestGoInitSiblingHook, TestGoEnvironmentAndInit and the five scenarios, and each of 7 wrong variants failed its named scenario; Kogen readiness is the authoritative run.) (source: request)
- Sibling declarations count as hooks under the same rule as same-file declarations (function type or func literal value). (decision: D2, round 1) (evidence: go_checks.go) (source: request)
- Only non-test .go files of the same directory and same package supply matches; local variables, other directories and other packages never do. (decision: D3, round 1) (evidence: go_checks.go) (assumption: A declaration only in a _test.go sibling is treated as supplying no match; not covered by acceptance.) (source: request)
- No new setting, flag, option, comment or fallback; existing exclusions and same-file logic stay unchanged. (decision: D4, round 1) (evidence: go_checks.go; checks/go.md) (source: request)
- Permanent regression coverage via a Go test through checkRepository and CLI scenarios; new Cucumber steps and hooks use timeout -1 and no child command gets a timeout. (decision: D5, round 1) (evidence: go_checks_test.go; features/steps/ignore-heredoc-examples-in-swallowed-errors__check.js; .kogen/project.yaml) (source: request)

## Source comparison
- Request item 1 (sibling `var Hook = func() {}` and `var Hook func()` give exactly one go-init finding at library/register.go:2): addressed by scenarios 1 and 2 and the Go test cases "sibling value" and "sibling type".
- Request item 2 (local `Hook := func() {}; Hook()` clean; other package or directory supplies no match; existing exclusions, single-file findings and table initialization kept): addressed by scenarios 3, 4 and 5 and the Go test cases "local variable", "other directory", "other package", "sibling data"; the existing TestGoEnvironmentAndInit keeps covering exclusions and single-file findings.
- Request item 3 (permanent repository-level regression tests, no inherited deadlines in new steps and hooks, other drivers preserved): addressed by the Go test TestGoInitSiblingHook and the timeout-free step file detect-sibling-go-init-hook__check.js.
- Not wanted (comments, fallbacks, options, extras): nothing is added beyond the outcomes above; checks/go.md already documents go-init as global hooks.

## Tests
- A hook declared in a sibling file (value or function type) is reported once at the init line: TestGoInitSiblingHook cases "sibling value" and "sibling type" in go_checks_test.go (regression)
- A local variable, a declaration in another directory or in another package, and a sibling non-function variable supply no match: TestGoInitSiblingHook cases "local variable", "other directory", "other package" and "sibling data" (regression)
- Existing exclusions, single-file findings and harmless table initialization are unchanged: TestGoEnvironmentAndInit in go_checks_test.go (existing)
- The requested behavior holds through the real command: the five scenarios of acceptance.feature, run against the built kogen-canon binary (scenario)

## Feasibility
- none
