# Report unconditional t.Skipf and t.SkipNow

Slug: canon-go-unconditional-skipf-skipnow
Model: not applicable — the check classifies each call once from its syntax; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-go-unconditional-skipf-skipnow/acceptance.feature
- features/steps/canon-go-unconditional-skipf-skipnow__check.js

`checkGo` in `check.go` reports `go-unconditional-skip` only for `t.Skip(...)` outside an `if` statement. An unconditional `t.Skipf(...)` or `t.SkipNow()` in a Go `_test.go` file is missed: on the unchanged tree a module with `func TestA(t *testing.T) { t.Skipf("later %d", 1) }` and `func TestB(t *testing.T) { t.SkipNow() }` makes `kogen-canon check` print `go-unconditional-skip: 0` and exit 0.

After this change `kogen-canon check` reports a `go-unconditional-skip` finding for each `t.Skip(...)`, `t.Skipf(...)` and `t.SkipNow()` call that is not inside an `if` statement, and counts it in the `go-unconditional-skip: <n>` line (so the exit code is 1). A `t.Skipf(...)` or `t.SkipNow()` inside an `if` statement is not reported, as already holds for `t.Skip(...)`. The finding's reason names the called method: `t.<Method> outside an if statement` (so `t.Skip` keeps its current wording). Everything else is unchanged.

## Decisions
- `checkGo` treats `t.Skip`, `t.Skipf` and `t.SkipNow` identically: reported when no ancestor of the call is an `if` statement, not reported otherwise. (constraint: no comments, fallbacks or options) (evidence: check.go; check_test.go) (source: request)
- The finding reason is `t.<Method> outside an if statement`, so the existing `t.Skip` reason is unchanged and `Skipf`/`SkipNow` findings are not mislabelled.  (evidence: check.go) (assumption: the request names no reason text; the user confirms the per-method wording) (source: request)
- Go tests: `TestGoChecks` in `check_test.go` gains conditional `t.Skipf` and `t.SkipNow` lines and expects findings for its existing unconditional `t.Skipf("ignored")` and `t.SkipNow()` lines, which today are expected to be unreported. (evidence: check_test.go) (source: request)
- Every configured check (`format`, `compile`, `vet`, `go-test`) keeps passing. (evidence: .kogen/project.yaml; Makefile) (source: request)
- checkGo treats t.Skip, t.Skipf and t.SkipNow identically: reported as go-unconditional-skip when no ancestor of the call is an if statement. (decision: D1, round 1) (constraint: no comments, fallbacks or options) (evidence: check.go; check_test.go) (assumption: Command run in a scratch copy showed the change gives findings for all three methods and TestGoChecks passes; not retained by Kogen.) (source: request)
- Finding reason is t.<Method> outside an if statement, keeping the existing t.Skip wording. (decision: D2, round 1) (evidence: check.go) (assumption: The request names no reason text; per-method wording is an assumption.) (source: request)

## Source comparison
- Addressed: unconditional `t.Skipf(...)` and `t.SkipNow()` reported in addition to `t.Skip(...)` (scenarios 1 and 3; `check.go` `checkGo`).
- Addressed: `t.Skipf(...)` and `t.SkipNow()` inside an `if` statement are not reported (scenarios 2 and 3).
- Addressed: Go unit tests cover unconditional and conditional `t.Skipf` and `t.SkipNow` (`TestGoChecks`).
- Addressed: every configured check passes.
- Superseded: the existing `TestGoChecks` expectation that the unconditional `t.Skipf("ignored")` and `t.SkipNow()` lines produce no finding is replaced by findings for them.
- Omitted: no comments, fallbacks, options or extra behavior.

## Tests
- Unconditional and conditional `t.Skipf` and `t.SkipNow` classification: update `TestGoChecks` in `check_test.go` (unit)
- `kogen-canon check` output and exit code for unconditional and conditional `t.Skip`, `t.Skipf` and `t.SkipNow`: scenarios in acceptance.feature through the built binary (scenario)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
