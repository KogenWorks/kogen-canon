# Report unconditional skips on any testing receiver

Slug: canon-go-skip-any-testing-receiver
Model: not applicable — the check classifies each call once from one Go source file; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-go-skip-any-testing-receiver/acceptance.feature
- features/steps/canon-go-skip-any-testing-receiver__check.js

`checkGo` in `check.go:265` reports `go-unconditional-skip` only when the receiver identifier is literally named `t`. An unconditional skip on a benchmark (`*testing.B`), a fuzz test (`*testing.F`) or a test or helper whose `*testing.T` parameter has another name is missed. Evidence: running `go run . check <tmp-canon>` on `kogen-canon` main (`6f6b237b`) against an `a_test.go` containing `func TestA(tt *testing.T) { tt.Skip("later") }` and `func BenchmarkB(b *testing.B) { b.SkipNow() }` printed `go-unconditional-skip: 0` and exited 0.

After this change `kogen-canon check` reports `go-unconditional-skip` for every `Skip`, `Skipf` and `SkipNow` call, not inside an `if` statement, whose receiver is a parameter declared as `*testing.T`, `*testing.B`, `*testing.F` or `testing.TB`, whatever the parameter is named, and whether `testing` is imported under its own name or an alias. The finding is counted in the `go-unconditional-skip: <n>` line. Calls inside an `if` statement are not reported. Calls with those method names on any other receiver (a value of a non-testing type, an interface parameter, a local variable, or a package named `testing` that is imported from another path) are not reported. Nothing else about the check or the other coded checks changes. Go tests in the repository cover renamed `*testing.T`, `*testing.B`, `*testing.F`, conditional skips and non-testing receivers.

## Decisions
- A call is a testing skip when its receiver identifier resolves, in the same file, to a function or function-literal parameter whose type is `*testing.T`, `*testing.B`, `*testing.F` or `testing.TB`, where `testing` is the identifier bound to the import path `"testing"` (default or alias); the receiver's own name is irrelevant. (decision: D1, round 1) (constraint: no comments, fallbacks, options or settings) (evidence: check.go; check_test.go) (assumption: A scratch copy with this change reported renamed T, B, F, aliased and TB parameters and closure parameters, and skipped conditional calls, a local variable, an interface parameter and a fake testing import; not retained by Kogen.) (source: request)
- The finding reason uses the receiver's own name: `<receiver>.<Method> outside an if statement`, so the existing `t.Skip` wording is unchanged for receivers named `t`. (decision: D2, round 1) (evidence: check.go; check_test.go) (assumption: The request names no reason text; naming the actual receiver avoids mislabelling `b.SkipNow` as `t.SkipNow`.) (source: request)
- The existing `TestGoChecks` fixture declares no `t`; it is updated to declare `t *testing.T` with an import of `testing` on the package line, so its line numbers and expected findings stay as they are. (decision: D3, round 1) (evidence: check_test.go) (source: request)
- The request's listed decisions about model calls, reusable modules, AGENTS.md files and repeated code, serial tests and hand-written set-up are not touched by this change. (source: request)

## Source comparison
- Addressed: unconditional `Skip`, `Skipf`, `SkipNow` on `*testing.T`, `*testing.B`, `*testing.F`, `testing.TB` parameters of any name, including aliased `testing` imports (request item 1), scenario "Skip calls on testing receivers with any name".
- Addressed: calls inside an `if` statement on those receivers are not reported (item 2), scenario "Conditional skip calls on testing receivers".
- Addressed: `Skip`, `Skipf`, `SkipNow` on non-testing receiver types are not reported (item 3), scenario "Skip calls on non-testing receivers".
- Addressed: Go tests for renamed `*testing.T`, `*testing.B`, `*testing.F`, conditional skips and non-testing receivers (item 4); see Tests.
- Superseded: the earlier Intent checks-find-manifests-in-subfolders expects a finding for `func skip(t interface{ Skip(...any) })`; an interface parameter is a non-testing receiver under item 3 and is no longer reported. That Intent's historical feature is not edited.
- Omitted: no comments, fallbacks, options or other behavior, as the request states.

## Tests
- Renamed `*testing.T`, `*testing.B`, `*testing.F`, `testing.TB`, aliased import, closure parameter, conditional skips and non-testing receivers: add table-driven cases to the Go unit tests in check_test.go next to TestGoChecks, and update the TestGoChecks fixture to declare `t *testing.T` (unit)
- The same behavior through the real command on fixture repositories: the three scenarios in acceptance.feature (scenario)
- Existing unconditional and conditional `t.Skip`, `t.Skipf`, `t.SkipNow` expectations keep passing: TestGoChecks and the existing Go tests (existing)
- Every configured check (`format`, `compile`, `vet`, `go-test`) passes: existing configured checks (existing)
- none: the check inspects one source file at a time and does not grow its data-store or service work with the record count.

## Feasibility
- none
