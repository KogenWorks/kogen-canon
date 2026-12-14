# Resolve aliased time imports in sleep check

Slug: canon-go-aliased-time-sleep
Model: not applicable — the check is a pure function of one Go source file and holds no state
Acceptance:
- .kogen/intents/canon-go-aliased-time-sleep/acceptance.feature
- features/steps/canon-go-aliased-time-sleep__check.js

`checkGo` (check.go:239) in check.go currently matches fixed sleeps by the literal `receiver.Name == "time"`, so `import clock "time"; clock.Sleep(...)` bypasses `go-test-fixed-sleep`. `kogen-canon check` instead decides that a `Sleep` call in a `_test.go` file belongs to the standard `"time"` package by resolving the file's imports. A call through any import alias of `"time"` (for example `import clock "time"` with `func TestSlow(t *testing.T) { clock.Sleep(clock.Millisecond) }`) outside a condition-checking loop is reported as `go-test-fixed-sleep`, and one inside a condition-checking loop stays excused exactly as unaliased `time.Sleep` is. A `Sleep` call whose receiver is another imported package (including one imported under the name `time`) or a local variable named `time` is not reported. Nothing else about the check, its output format or the other coded checks changes: no comments, fallbacks, options or settings are added, and the change is confined to the Go test-file check in check.go and its unit tests. Every check in `.kogen/project.yaml` (`format`, `compile`, `vet`, `go-test`) must pass. The condition-checking-loop excuse is unchanged and applies equally to every receiver that resolves to the time package.

## Decisions
- A Sleep receiver is the time package when it is an unresolved identifier (no local declaration) bound to import path "time" under that name (default or alias), or named time with no import binding that name; import of another path under the name, or a local variable, is not time. (decision: D1, round 1) (constraint: No comments, fallbacks, options) (evidence: check.go; check_test.go; scan_directories_test.go) (assumption: Probe in a scratch copy showed the correct overlay reports aliased sleep and excludes fake-package/local-variable cases; whether import-less time.Sleep must keep being reported is a repository-behavior assumption.) (source: request)

## Source comparison
- Addressed: aliased `"time"` `Sleep` outside a loop is reported (request item 1), exercised by scenario "Aliased time Sleep outside a loop".
- Addressed: `Sleep` on a non-`"time"` package or a local variable named `time` is not reported (item 2), exercised by scenario "Sleep on other packages and local variables".
- Addressed: aliased `"time"` `Sleep` in a condition-checking loop stays excused like unaliased `time.Sleep` (item 3), exercised by scenario "Aliased time Sleep inside condition-checking loops".
- Addressed: Go unit tests in check_test.go for aliased sleep outside and inside a loop and a non-`"time"` Sleep call (item 4); see Tests.
- Addressed: the configured checks `format`, `compile`, `vet`, `go-test` in `.kogen/project.yaml` must pass (item 5); see Tests.
- Omitted: no comments, fallbacks, options or other behavior beyond the outcomes above, as the request states.

## Tests
- Aliased `"time"` import `Sleep` outside a loop is reported, inside a condition-checking loop is excused, and `Sleep` on a non-`"time"` package or local variable named `time` is not reported: add cases to the Go unit tests in check_test.go next to TestGoChecks (unit)
- The same behavior through the real command on fixture repositories: the three scenarios in acceptance.feature (scenario)
- Existing unaliased `time.Sleep` expectations in check_test.go, check_symlink_test.go and scan_directories_test.go keep passing: existing Go tests (existing)
- Every configured check (`format`, `compile`, `vet`, `go-test`) passes: existing configured checks (existing)
- none: the operation checks one source file at a time and does not grow its data-store or service work with the record count.

## Feasibility
- none
