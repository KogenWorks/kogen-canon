# Add AT12 against loose absence assertions

Slug: absence-assert-avoids-generated-text
Model: not applicable — the change adds an any-stack test rule and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/absence-assert-avoids-generated-text/acceptance.feature
- features/steps/absence-assert-avoids-generated-text__rules.js

In `rules/any/tests.md`, add rule `AT12` (the next unused AT id after existing `AT11`) stating that a test proving unwanted text is absent must not search text containing a `generated value` (a `random id` or a signed token) with a `case-insensitive` or loose pattern, must instead assert on the part of the text that is not generated or on exact expected values, and includes a short example such as refuting a short pattern against a row that holds a `random id`. Deliver `AT12` to every detected stack in the build and review phases through stack `any` (including fixtures with `go.mod` and `mix.exs`, printing the rule line in build and a `Breach:` line in review with no recipes). Keep `AT1`, `AT2`, `AT3`, `AT7`, `AT8`, `AT9`, `AT10` and `AT11` word for word, add no coded check, and leave all other rules, recipes, routing and checks unchanged. Update the byte count of `rules/any/tests.md` in `INDEX.tsv` to equal its file size and add an `AT12` row to `SOURCES.md` following the existing tables.

## Decisions
- Add rule AT12 (the next unused AT id after existing AT11) to rules/any/tests.md stating that a test proving unwanted text is absent must not search text containing a generated value (a random id, a signed token) with a case-insensitive or loose pattern, must assert on the part of the text that is not generated or on exact expected values, and includes a short example such as refuting a short pattern against a row holding a random id. (decision: D1, round 1) (constraint: keep AT1, AT2, AT3, AT7, AT8, AT9, AT10 and AT11 word for word) (constraint: rules/any/tests.md contains generated value, case-insensitive and random id) (evidence: rules/any/tests.md; rules/phases.tsv) (source: request)
- Deliver AT12 to every detected stack in build and review phases through stack any using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no coded check is added) (constraint: other rules, recipes, routing and checks keep their text) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the byte count column of rules/any/tests.md in INDEX.tsv to match its new file size while keeping stack, globs, keywords and kind unchanged, and add an AT12 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/any/tests.md` defines `AT12`, the next unused AT id after `AT11`, containing `generated value`, `case-insensitive` and `random id`, forbidding searching text containing a generated value with a case-insensitive or loose pattern, requiring asserting on the part of the text that is not generated or on exact expected values, and including a short example); scenario "AT12 in rules/any/tests.md warns against loose absence assertions on generated text".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `go.mod` fixture and on a `mix.exs` fixture prints `AT12` in phase `build` and `Breach: AT12.` in phase `review` with no recipes in review); scenario "kogen-canon rules delivers AT12 to Go and Elixir projects in build and review".
- Addressed: Acceptance 4 (`AT1`, `AT2`, `AT3`, `AT7`, `AT8`, `AT9`, `AT10` and `AT11` preserved word for word, `INDEX.tsv` byte count equals the file size, `SOURCES.md` row for `AT12`, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: step-file state isolation (scenario state in `features/steps/absence-assert-avoids-generated-text__rules.js` lives under World keys beginning with `absence-assert-avoids-generated-text`).
- Omitted by scope: the motivating incident's specific strings (`secret-unknown`, `UUUU`) and 24-character id length are problem context and are not required as literal tokens in the rule text.

## Tests
- Rule AT12 in `rules/any/tests.md` naming `generated value`, `case-insensitive`, `random id`, asserting on the non-generated part or exact expected values, and preserving all eight existing lines (`AT1` through `AT11`) word for word: scenario "AT12 in rules/any/tests.md warns against loose absence assertions on generated text" (scenario)
- Delivery of AT12 in build and as `Breach: AT12.` in review on both a `go.mod` fixture and a `mix.exs` fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers AT12 to Go and Elixir projects in build and review" (scenario)
- Exact `INDEX.tsv` byte count with unchanged routing columns and `SOURCES.md` row for AT12 preserving existing AT rows: scenario "INDEX.tsv byte count and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check` / configured checks): `rules_test.go` (existing)

## Feasibility
- none
