# Add AC8 for changed API meanings

Slug: api-meaning-change-updates-old-scenarios
Model: not applicable — the change adds an any-stack code rule and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/api-meaning-change-updates-old-scenarios/acceptance.feature
- features/steps/api-meaning-change-updates-old-scenarios__rules.js

In `rules/any/code.md`, add rule `AC8` (the next unused AC id after existing `AC7`) stating that when a change gives a header, field or status code a `new meaning`, search the existing acceptance scenarios and tests for uses that the new meaning breaks and change them in the same change. Name the search: `grep` the header, field name or status in the scenarios, tests, examples and docs, and include one short example such as a `change id` reused by two requests. Deliver `AC8` to every detected stack in the `build` and `review` phases through stack `any` (including fixtures with `go.mod` and `mix.exs`, printing the rule line in `build` and a `Breach:` line in `review` with no recipes). Keep `AC2`, `AC4`, `AC5` and `AC7` word for word, add no coded check, and leave all other rules, recipes, routing and checks unchanged. Update the byte count of `rules/any/code.md` in `INDEX.tsv` to equal its file size and add an `AC8` row to `SOURCES.md` following the existing tables.

## Decisions
- Add rule AC8 (the next unused AC id after existing AC7) to rules/any/code.md stating that when a change gives a header, field or status code a new meaning, search the existing acceptance scenarios and tests for uses that the new meaning breaks and change them in the same change, naming the grep search in scenarios, tests, examples and docs, and including a short example such as a change id reused by two requests. (decision: D1, round 1) (constraint: keep AC2, AC4, AC5 and AC7 word for word) (constraint: rules/any/code.md contains new meaning and change id) (evidence: rules/any/code.md; rules/phases.tsv) (source: request)
- Deliver AC8 to every detected stack in build and review phases through stack any using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no coded check is added) (constraint: other rules, recipes, routing and checks keep their text) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the byte count column of rules/any/code.md in INDEX.tsv to match its new file size while keeping stack, globs, keywords and kind unchanged, and add an AC8 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/any/code.md` defines `AC8` after `AC7`, containing `new meaning` and `change id`, stating to search the existing acceptance scenarios and tests for uses that the new meaning breaks and change them in the same change, naming `grep` of the header, field name or status in scenarios, tests, examples and docs, and including a short example); scenario "AC8 in rules/any/code.md requires updating scenarios on new meanings".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `go.mod` fixture and on a `mix.exs` fixture prints `AC8` in phase `build` and `Breach: AC8.` in phase `review` with no recipes in review); scenario "kogen-canon rules delivers AC8 to Go and Elixir projects in build and review".
- Addressed: Acceptance 4 (`AC2`, `AC4`, `AC5` and `AC7` preserved word for word, `INDEX.tsv` byte count equals the file size, `SOURCES.md` row for `AC8`, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: step-file state isolation (scenario state in `features/steps/api-meaning-change-updates-old-scenarios__rules.js` lives under World keys beginning with `api-meaning-change-updates-old-scenarios`).
- Omitted by scope: the motivating incident's task-creation and patch sequence is problem context rather than a required literal phrase in the rule text.

## Tests
- Rule AC8 in `rules/any/code.md` containing `new meaning` and `change id`, requiring searching existing acceptance scenarios and tests with `grep` and updating broken uses in the same change, and preserving all four existing lines (`AC2`, `AC4`, `AC5`, `AC7`) word for word: scenario "AC8 in rules/any/code.md requires updating scenarios on new meanings" (scenario)
- Delivery of AC8 in build and as `Breach: AC8.` in review on both a `go.mod` fixture and a `mix.exs` fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers AC8 to Go and Elixir projects in build and review" (scenario)
- Exact `INDEX.tsv` byte count with unchanged routing columns and `SOURCES.md` row for AC8 preserving existing AC rows: scenario "INDEX.tsv byte count and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check` / configured checks): `rules_test.go` (existing)

## Feasibility
- none
