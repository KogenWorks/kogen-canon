# Add small-local-model date-parsing recipe

Slug: parse-dates-with-small-local-model
Model: not applicable — the change adds a recipe file and its INDEX.tsv row with no state machine or interacting state
Acceptance:
- .kogen/intents/parse-dates-with-small-local-model/acceptance.feature
- features/steps/parse-dates-with-small-local-model__canon.js

Add recipe `recipes/any/parse-dates-with-small-local-model.md` for stack `any` with five numbered steps:
1. Put a calendar in the prompt: today plus the next 28 days, one line per day with its weekday name, and a second list by weekday. Tell the model to look dates up in it, not to compute them.
2. Add a few worked examples (six were enough) that cover relative days, weekdays and repeats.
3. Do not force a JSON schema if it lowers accuracy; ask for JSON in the prompt and parse the reply.
4. Keep `temperature 0`.
5. Tune on one sentence set and report accuracy on a `held-out` set; count a sentence as right only when every field is right, and report both counts (for example 18 of 40 against 34 of 40).

Add a row for `recipes/any/parse-dates-with-small-local-model.md` in `INDEX.tsv` with stack `any`, globs `**/*`, kind `recipes`, keywords such as `date parsing`, `natural language date`, `small model`, `local model`, `calendar`, `weekday` and `temperature`, and its exact file byte size so `kogen-canon rules` hands it to stack `any` in phase `build` when the task matches its keywords, omits it for an unrelated task, and prints no recipes in phase `review`. Keep all other rules, recipes, routing and checks unchanged, and exclude `recipes/any/parse-dates-with-small-local-model.md` from the unrelated-document SHA-256 snapshots of earlier Intents `correct-sandbox-advisory-lock-guidance` and `lock-recipe-names-wait-log-and-marker` while keeping every other assertion unchanged.

## Decisions
- Add recipes/any/parse-dates-with-small-local-model.md for stack any with five numbered steps: put a calendar of today plus the next 28 days (one line per day with weekday name, plus a second list by weekday) in the prompt and tell the model to look dates up rather than compute them; add a few worked examples (six were enough) covering relative days, weekdays and repeats; do not force a JSON schema if it lowers accuracy and instead ask for JSON in the prompt and parse the reply; keep temperature 0; tune on one sentence set and report exact-match accuracy on a held-out set with both counts such as 18 of 40 against 34 of 40. (decision: D1, round 1) (constraint: keep all other rules, recipes, routing and checks unchanged) (evidence: recipes/any/diagnose-slow-test-suite.md; recipes/elixir/oban-on-sqlite.md) (source: request)
- Add the INDEX.tsv row for recipes/any/parse-dates-with-small-local-model.md with stack any, globs **/*, kind recipes, keywords such as date parsing, natural language date, small model, local model, calendar, weekday and temperature, and exact file byte size so existing kogen-canon rules embedding delivers it in build on matching tasks, omits it on unrelated tasks and prints no recipes in review without Go code changes. (decision: D2, round 1) (constraint: INDEX.tsv byte size equals the exact byte size of recipes/any/parse-dates-with-small-local-model.md) (constraint: make check passes) (evidence: INDEX.tsv; rules.go; rules_test.go; recipe_routing_test.go; Makefile; scripts/check.sh) (source: request)
- Exclude recipes/any/parse-dates-with-small-local-model.md from the unrelated-document SHA-256 snapshots in earlier Intents correct-sandbox-advisory-lock-guidance and lock-recipe-names-wait-log-and-marker while keeping every other assertion unchanged, and keep scenario state in the new step file under a World key beginning with parse-dates-with-small-local-model. (decision: D3, round 1) (constraint: keep every other assertion and snapshot digest of both earlier Intents unchanged) (constraint: scenario state in the new step file lives under names beginning with parse-dates-with-small-local-model) (evidence: .kogen/intents/correct-sandbox-advisory-lock-guidance/acceptance.feature; features/steps/correct-sandbox-advisory-lock-guidance__steps.js; .kogen/intents/lock-recipe-names-wait-log-and-marker/acceptance.feature; features/steps/lock-recipe-names-wait-log-and-marker__recipes.js; rules/cucumber/step-files.md) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`recipes/any/parse-dates-with-small-local-model.md` exists, contains `temperature 0`, `held-out`, `calendar` and `weekday`, and states that the model looks dates up and does not compute them, does not force a JSON schema when it lowers accuracy, and reports accuracy on a held-out set); scenario "Recipe documents date parsing with a small local model".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `go.mod` fixture with a task file about turning a sentence into a date with a local model prints a line starting `Recipe parse-dates-with-small-local-model` in phase `build`, prints no line starting `Recipe ` in phase `review`, and omits it in phase `build` with an unrelated task); scenario "kogen-canon rules delivers the date-parsing recipe for matching tasks".
- Addressed: Acceptance 4 (`INDEX.tsv` has a row for `recipes/any/parse-dates-with-small-local-model.md` with stack `any`, globs `**/*`, kind `recipes` and its exact byte size, and `make check` passes via configured checks); scenario "INDEX.tsv registers the date-parsing recipe with stack any and exact byte size".
- Addressed: Scenario state isolation (the new step file keeps its scenario state under a World key beginning with `parse-dates-with-small-local-model`) and preservation of all other rules, recipes, routing and checks (earlier Intents `correct-sandbox-advisory-lock-guidance` and `lock-recipe-names-wait-log-and-marker` exclude only the new recipe from their unrelated-document snapshots).
- Omitted by scope: motivating problem narrative details (December 2026 date, 80 sentences across both sets, area hints, 1.6 seconds call latency) are background context and not required literals in the recipe text.

## Tests
- Recipe `recipes/any/parse-dates-with-small-local-model.md` contains `temperature 0`, `held-out`, `calendar` and `weekday` and states looking dates up without computing them, not forcing a JSON schema when it lowers accuracy, and reporting accuracy on a held-out set: scenario "Recipe documents date parsing with a small local model" (scenario)
- Built `kogen-canon rules` delivery of `Recipe parse-dates-with-small-local-model` on a `go.mod` fixture for matching vs unrelated tasks in `build` and omission of recipes in `review`: scenario "kogen-canon rules delivers the date-parsing recipe for matching tasks" (scenario)
- Exact `INDEX.tsv` row stack, globs, kind and byte size for `recipes/any/parse-dates-with-small-local-model.md`: scenario "INDEX.tsv registers the date-parsing recipe with stack any and exact byte size" (regression)
- Existing Go formatting, build, vet and test suite (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
