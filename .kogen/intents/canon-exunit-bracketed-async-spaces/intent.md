# Recognize spaced async in bracketed ExUnit lists

Slug: canon-exunit-bracketed-async-spaces
Model: not applicable — the change makes one pure text check accept whitespace variants of one option; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-exunit-bracketed-async-spaces/acceptance.feature
- features/steps/canon-exunit-bracketed-async-spaces__check.js

`kogen-canon check` falsely reports `exunit-serial-without-reason` for `use ExUnit.Case, [async:  true]`. A test module `test/demo_test.exs` holding that line on line 2 makes the command print `exunit-serial-without-reason test/demo_test.exs:2 serial test module has no listed reason` and exit 1 today; after the change it prints no such finding and exits 0. `checkExUnit` in `elixir.go` requires the exact string "async: true" with a single space inside single-line bracketed keyword lists.

`checkExUnit` recognizes `async: true` with any horizontal whitespace (spaces or tabs) between `async:` and `true`, such as `[async:  true]` and `[async:\ttrue]`, inside single-line and multi-line bracketed option lists on `use ...Case`. Serial modules stay reported: lists with `async: false` (also with extra spacing), empty lists `[]`, lists without `async`, `async: trueish`, `async: true` only nested inside another option, and a list followed by a list expression. Unbracketed forms keep their behavior. Nothing else changes: no rule, message, option, setting, fallback or comment is added.

## Decisions
- A top-level entry of a bracketed `use ...Case` option list counts as async when it is `async:`, any horizontal whitespace, then `true` and nothing else, on a single line or across lines, using one shared pattern for both. (decision: D1, round 1) (constraint: no rule, message, option, setting, fallback or comment changes) (evidence: elixir.go; check_test.go; exunit_multiline_test.go) (assumption: A scratch copy outside the checkout passed all 3 scenarios, and each of 4 wrong overlays failed its named scenario; the baseline failed 2 of 3 scenarios. This is not retained Kogen evidence.) (source: request)
- Serial modules stay reported: `[async:  false]`, empty list `[]`, omitted async, `async:  trueish`, nested `async:  true`, and a list expression following the list. The existing TestExUnitAsyncMustBeTrue keeps passing. (decision: D2, round 1) (evidence: check_test.go; elixir.go) (source: request)
- Go regressions are added as cases in the existing table of TestExUnitAsyncMustBeTrue in check_test.go for `[async:  true]`, `[async:\ttrue]` and `[async:  false]`. Acceptance only runs that test by its existing name. (decision: D3, round 1) (constraint: acceptance runs no test the Build has to write) (evidence: check_test.go) (source: request)
- Acceptance runs the real kogen-canon binary on fixture repositories and compares the exact `exunit-serial-without-reason <file>:<line>` findings and exit code. A `<TAB>` marker step writes real tab characters. Every async step uses `{ timeout: -1 }`. (decision: D4, round 1) (constraint: no hard limits) (evidence: features/steps/canon-exunit-multiline-bracketed-async__check.js; check.go) (source: request)
- Nothing beyond the requested outcomes is added: no comments, fallbacks or options. (decision: D5, round 1) (evidence: README.md) (source: request)

## Source comparison
- Addressed: `use ExUnit.Case, [async:  true]` and tab-separated variants are accepted in single-line and multi-line lists (scenarios 1 and 2).
- Addressed: `[async:  false]`, `[]` and other serial forms are still reported (scenario 3).
- Addressed: Go tests for single-line `[async:  true]` and `[async:  false]` (cases in TestExUnitAsyncMustBeTrue); every check of `.kogen/project.yaml` passes through `gofmt`, `go build`, `go vet` and `go test ./...`.
- Omitted: comments, fallbacks, options and anything beyond the outcomes above.

## Tests
- Single-line bracketed `async:  true` (and a tab) is not reported and `async:  false` is reported: add cases to `TestExUnitAsyncMustBeTrue` in `check_test.go` (unit)
- The same behavior through `kogen-canon check`, including the reported `test/demo_test.exs` example: scenarios 1 to 3 of acceptance.feature (scenario)
- Unbracketed, nested, expression and `trueish` forms keep their behavior: scenario 3 of acceptance.feature and the existing `TestExUnitAsyncMustBeTrue` (existing)
- none: the check reads each file of one repository once and has no data store or external service whose work could grow with the record count.

## Feasibility
- none
