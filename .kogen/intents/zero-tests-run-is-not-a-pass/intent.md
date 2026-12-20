# Treat zero executed tests as not a pass

Slug: zero-tests-run-is-not-a-pass
Model: not applicable — the change adds an any-stack test rule and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/zero-tests-run-is-not-a-pass/acceptance.feature
- features/steps/zero-tests-run-is-not-a-pass__rules.js

Generated projects often ship no tests and a test command that finds none still exits 0. Add rule `AT10` (the next unused AT id after `AT9`) to `rules/any/tests.md` stating that a test run that executed zero tests is not a pass, that the exit code alone is not enough, and that the builder must parse the summary of the test command and fail when the executed count is 0 (it must be above zero), or add one real test, before saying that tests pass. Name these zero-test outputs so the builder recognises them: `NO TESTS RAN`, `no test files`, `Executed 0 tests`, and a Rails run of 0 tests. Deliver `AT10` to every detected stack in the build and review phases through stack `any` (including fixtures with `go.mod` and `mix.exs`, printing the rule line in build and a `Breach:` line in review). Keep `AT1`, `AT2`, `AT3`, `AT7`, `AT8` and `AT9` word for word, add no coded check, and leave all other rules, recipes, routing and checks unchanged. Update the byte count of `rules/any/tests.md` in `INDEX.tsv` to equal its file size, add an `AT10` row to `SOURCES.md` following the existing table, and update the unrelated-document snapshot of earlier Intent `correct-sandbox-advisory-lock-guidance` to exclude `rules/any/tests.md` while keeping all other assertions intact.

## Decisions
- Add rule AT10 (the next unused AT id after AT9) to rules/any/tests.md stating that a test run executing zero tests is not a pass, the exit code alone is not enough, and the builder must parse the test command summary and fail when the executed count is 0 (must be above zero) or add one real test before saying tests pass, naming the zero-test outputs NO TESTS RAN, no test files, Executed 0 tests and a Rails run of 0 tests. (decision: D1, round 1) (constraint: keep AT1, AT2, AT3, AT7, AT8 and AT9 word for word) (constraint: add no coded check) (evidence: rules/any/tests.md; rules/phases.tsv) (source: request)
- Deliver AT10 to every detected stack in build and review phases through stack any using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no Go code, routing, check or other rule/recipe changes) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the byte count column of rules/any/tests.md in INDEX.tsv to match its new file size while keeping stack, globs, keywords and kind unchanged, and add an AT10 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md) (source: request)
- Update the unrelated-document SHA-256 snapshot in earlier Intent correct-sandbox-advisory-lock-guidance to exclude rules/any/tests.md while keeping every other assertion unchanged. (decision: D4, round 1) (constraint: keep every other assertion of correct-sandbox-advisory-lock-guidance unchanged) (evidence: .kogen/intents/correct-sandbox-advisory-lock-guidance/acceptance.feature; features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/any/tests.md` defines `AT10` naming `NO TESTS RAN`, `no test files`, `Executed 0 tests` and a Rails run of 0 tests, stating that zero executed tests is not a pass, exit code alone is not enough, and the summary is parsed so executed count is above zero or one real test is added); scenario "AT10 in rules/any/tests.md requires executed tests above zero".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `go.mod` fixture and on a `mix.exs` fixture prints `AT10` in build and `Breach: AT10.` in review with no recipes in review); scenario "kogen-canon rules delivers AT10 to Go and Elixir projects in build and review".
- Addressed: Acceptance 4 (`AT1`, `AT2`, `AT3`, `AT7`, `AT8` and `AT9` preserved word for word, `INDEX.tsv` byte count equals the file size, `SOURCES.md` row for `AT10`, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: earlier Intent `correct-sandbox-advisory-lock-guidance` hashes unrelated rule/recipe Markdown files and is updated to exclude `rules/any/tests.md`.
- Omitted by scope: December 2026 review dates and counts of generated starter projects are motivating context and not asserted in rule wording.

## Tests
- Rule AT10 in `rules/any/tests.md` naming zero-test outputs, requiring parsed executed count above zero, exit code alone insufficient, and preserving existing AT1/AT2/AT3/AT7/AT8/AT9 lines word for word: scenario "AT10 in rules/any/tests.md requires executed tests above zero" (scenario)
- Delivery of AT10 in build and as `Breach: AT10.` in review on both a `go.mod` fixture and a `mix.exs` fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers AT10 to Go and Elixir projects in build and review" (scenario)
- Exact `INDEX.tsv` byte count with unchanged routing columns and `SOURCES.md` row for AT10 preserving existing AT rows: scenario "INDEX.tsv byte count and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check` / configured checks): `rules_test.go` (existing)

## Feasibility
- none
