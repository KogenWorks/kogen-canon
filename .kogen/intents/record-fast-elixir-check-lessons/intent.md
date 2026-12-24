# Add the fast Elixir check recipe

Slug: record-fast-elixir-check-lessons
Model: not applicable — the change adds a recipe, its index row and a source note, with no state
Acceptance:
- .kogen/intents/record-fast-elixir-check-lessons/acceptance.feature
- features/steps/record-fast-elixir-check-lessons__canon.js

An existing Elixir project with a slow check gets no guidance on causes that no source check can decide, such as a `Makefile` that runs its steps one after another, or a plain `mix test` that makes the next check recompile. Add the recipe `recipes/elixir/fast-elixir-check.md` to close that gap. Its exact text is the doc string of the first scenario in `acceptance.feature`, each line ending in a newline. Add its `INDEX.tsv` row and one sentence in the recipe notes of `SOURCES.md`. The existing embedding and routing deliver the recipe, so no Go code changes. Other rules and recipes do not change. No new coded check.

## Decisions
- Add recipes/elixir/fast-elixir-check.md with exactly the requested text and a final newline, and put its INDEX.tsv row directly after the row of recipes/elixir/test-run-leaves-nothing-behind.md with stack elixir, globs Makefile,mix.exs,test/**, keywords slow check,make check,check time, its byte count, kind recipes and - in both last columns. (decision: D1, round 1) (constraint: the recipe file is 1838 bytes) (evidence: INDEX.tsv; rules.go) (source: request)
- Replace the recorded Mix folder build and doctor sizes and SHA-256 values of the earlier Intent canon-rules-refuses-an-unreadable-folder, and exclude the new file from the recipe snapshot of the earlier Intent lock-recipe-names-wait-log-and-marker, keeping every other assertion. (decision: D2, round 1) (constraint: the recorded Mix folder review answer and the Go folder answers stay as they are) (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; features/steps/lock-recipe-names-wait-log-and-marker__recipes.js) (assumption: the recipe snapshot of the earlier Intent correct-sandbox-advisory-lock-guidance already fails on the unchanged tree and is left as it is) (source: request)
- Write the source sentence outside the tables of SOURCES.md, in its recipe notes, as fast-elixir-check: two measured speed-up steps of 24 December 2026. (decision: D3, round 1) (evidence: SOURCES.md) (source: request)
- Other rules and recipes do not change. No new coded check. (source: request)

## Source comparison
- Addressed: the recipe `recipes/elixir/fast-elixir-check.md` with exactly the text between the request's markers, including `build_path`, `ELIXIR_ERL_OPTIONS="+sbwt none +sbwtdcpu none +sbwtdio none"` and `max_cases`; first scenario.
- Addressed: the `INDEX.tsv` row with stack elixir, kind recipes, globs `Makefile,mix.exs,test/**`, keywords `slow check,make check,check time` and the byte count; third scenario.
- Addressed: the sentence in the recipe notes of `SOURCES.md` naming two measured speed-up steps of 24 December 2026; fourth scenario.
- Addressed: `d=$(mktemp -d) && touch "$d/mix.exs" && go run . rules "$d" --phase build | grep -F "Recipe fast-elixir-check:"` succeeds; second scenario, which runs the built command.
- Addressed: `grep -F "give each pool connection its own copy of the migrated database" recipes/elixir/fast-elixir-check.md` succeeds; first and second scenarios.
- Addressed: `grep -F "recipes/elixir/fast-elixir-check.md" INDEX.tsv` succeeds; third scenario.

## Tests
- The new recipe file holds exactly the requested text: scenario "The recipe file holds exactly the requested text" (scenario)
- The build rules of a Mix folder include the new recipe: scenario "The build rules of a Mix folder hold the new recipe" (scenario)
- The index row has the requested stack, kind, globs, keywords and byte count: scenario "The index lists the new recipe" (scenario)
- The recipe notes name the source: scenario "The recipe notes name the source of the new recipe" (scenario)
- The Mix folder build and doctor answers include the recipe: updated recorded values in the acceptance of canon-rules-refuses-an-unreadable-folder (regression)
- Other recipes and the other recorded answers stay unchanged: the recipe snapshot of lock-recipe-names-wait-log-and-marker and the recorded answers of canon-drops-rules-that-decide-nothing (existing)

## Feasibility
- none
