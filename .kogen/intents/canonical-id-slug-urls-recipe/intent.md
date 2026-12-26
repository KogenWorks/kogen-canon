# Add canonical ID and slug URLs recipe

Slug: canonical-id-slug-urls-recipe
Model: not applicable — the change adds a recipe file, its index row and a source note, with no state
Acceptance:
- .kogen/intents/canonical-id-slug-urls-recipe/acceptance.feature
- features/steps/canonical-id-slug-urls-recipe__canon.js

Add `recipes/any/canonical-id-slug-urls.md` (`945` bytes with a trailing newline) containing the exact 6 numbered lines in the first scenario of `acceptance.feature` for canonical ID + slug URLs with HTTP `301` redirects (`/:prefix/:id/:slug`). Add one tab-separated row to `INDEX.tsv` directly after `recipes/any/parse-dates-with-small-local-model.md`:

`recipes/any/canonical-id-slug-urls.md	any	**/*	canonical url,canonicalization,slug,301,permalink,canonical link	945	recipes	-	-`

Append one sentence to the `Recipes:` note paragraph outside the tables in `SOURCES.md`: `canonical-id-slug-urls: recurring URL canonicalization pattern across DB-backed web apps (26 December 2026).`

Keep Go code unchanged (`rules.go` already embeds `recipes` and `INDEX.tsv`), add no new coded checks, and make no changes to `spec/`, `rules/`, or existing recipes. Unrelated task prompts such as `"Adjust CSS padding"` continue to emit no recipes in `build` phase with `--task`, and `review` phase continues to omit recipes.

Update the earlier Intent files made stale by adding a `stack = any` recipe and updating `SOURCES.md` (following the precedent of commit `5225c38`):
- `.kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature` (`build` and `doctor` byte counts and SHA-256s for `mix.exs` and `go.mod`, and `build` for `package.json`; `review` and empty-folder values stay unchanged).
- `.kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature` (`build` and `doctor` byte counts and SHA-256s for `go.mod`; `review` stays unchanged).
- `.kogen/intents/check-speedup-and-shared-support-rules/acceptance.feature` (`SOURCES.md` SHA-256 for the unchanged content outside the `AC12` and `AC13` rows).
- `features/steps/lock-recipe-names-wait-log-and-marker__recipes.js` (exclude `recipes/any/canonical-id-slug-urls.md` from the recipe snapshot).
- `features/steps/correct-sandbox-advisory-lock-guidance__steps.js` (exclude `recipes/any/canonical-id-slug-urls.md` from the recipe snapshot).

## Decisions
- Add recipes/any/canonical-id-slug-urls.md with the exact 6 numbered lines and a trailing newline (945 bytes), add its INDEX.tsv row directly after recipes/any/parse-dates-with-small-local-model.md with stack any, globs **/*, keywords canonical url,canonicalization,slug,301,permalink,canonical link, bytes 945, kind recipes and - in the last two columns, and append the source sentence to the Recipes: note paragraph outside the tables in SOURCES.md. (decision: D1, round 1) (constraint: recipes/any/canonical-id-slug-urls.md is 945 bytes with a trailing newline) (constraint: no Go code changes, no new coded checks, and no changes to spec/, rules/, or existing recipes) (evidence: INDEX.tsv; SOURCES.md; rules.go) (source: request)
- Update the recorded build and doctor byte counts and SHA-256s in .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature and .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature, update the SOURCES.md SHA-256 in .kogen/intents/check-speedup-and-shared-support-rules/acceptance.feature, and exclude recipes/any/canonical-id-slug-urls.md from the recipe snapshots in features/steps/lock-recipe-names-wait-log-and-marker__recipes.js and features/steps/correct-sandbox-advisory-lock-guidance__steps.js, keeping every other assertion unchanged. (decision: D2, round 1) (constraint: review and empty-folder recorded values in canon-rules-refuses-an-unreadable-folder and review in canon-drops-rules-that-decide-nothing stay unchanged) (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature; .kogen/intents/check-speedup-and-shared-support-rules/acceptance.feature; features/steps/lock-recipe-names-wait-log-and-marker__recipes.js; features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)
- Rely on the existing configured checks (make check and sh spec/check.sh including RUL-7) for Go formatting, compilation, vet, tests and spec verification rather than duplicating full suite runs inside acceptance steps. (decision: D3, round 1) (constraint: acceptance scenarios exercise the built kogen-canon binary directly for exit codes and output) (evidence: Makefile; spec/check.sh) (source: request)

## Source comparison
- Addressed: baseline context `KogenWorks/kogen-canon` on `main` at `971a7212c11abb7a065cab0926a728f7112e5d99` and baseline probes `test -f recipes/any/canonical-id-slug-urls.md`, `grep -F "recipes/any/canonical-id-slug-urls.md" INDEX.tsv`, `grep -F "canonical-id-slug-urls:" SOURCES.md`, `d=$(mktemp -d) && echo "module example.com/app" > "$d/go.mod" && echo "Add canonical ID + slug URLs with 301 redirect" > "$d/task.txt" && go run . rules "$d" --phase build --task "$d/task.txt" | grep -F "Recipe canonical-id-slug-urls:"`, and `d=$(mktemp -d) && echo "module example.com/app" > "$d/go.mod" && go run . rules "$d" --phase doctor | grep -F "Recipe canonical-id-slug-urls:"`.
- Addressed: Acceptance 1 (`test -f recipes/any/canonical-id-slug-urls.md`, exact 6 lines between `---BEGIN RECIPE---` and `---END RECIPE---` with a trailing newline, `wc -c < recipes/any/canonical-id-slug-urls.md` equal to `945`); scenario "The recipe file holds the exact 6 lines and 945 bytes".
- Addressed: Acceptance 2 (`grep -F "recipes/any/canonical-id-slug-urls.md" INDEX.tsv`, directly after `recipes/any/parse-dates-with-small-local-model.md`, stack `any`, globs `**/*`, keywords `canonical url,canonicalization,slug,301,permalink,canonical link`, bytes `945`, kind `recipes`, `-` in last two columns); scenario "INDEX.tsv registers the recipe directly after parse-dates-with-small-local-model".
- Addressed: Acceptance 3 (`grep -F "canonical-id-slug-urls:" SOURCES.md`, sentence in the `Recipes:` note paragraph outside the tables); scenario "SOURCES.md records the recipe provenance outside the tables".
- Addressed: Acceptance 4 and 6 (`go.mod` containing `module example.com/app`, `go run . rules "$d" --phase build --task "$d/task.txt"` for `Add canonical ID + slug URLs with 301 redirect` printing a single line starting with `Recipe canonical-id-slug-urls:` containing `immutable`, `301`, `404`, `sub-routes`, `rel="canonical"`, and `/pricing`, and `go run . rules "$d" --phase build --task "$d/css.txt"` for `Adjust CSS padding` printing no line starting with `Recipe `); scenario "Build delivers the recipe for a matching task and omits recipes for an unrelated task" (exercised via the built binary).
- Addressed: Acceptance 5 (`go run . rules "$d" --phase doctor` printing `Recipe canonical-id-slug-urls:`, and `go run . rules "$d" --phase review` printing no line starting with `Recipe `); scenario "Doctor includes the recipe and review omits all recipes" (exercised via the built binary).
- Addressed: Acceptance 7 (`make check` and `sh spec/check.sh` including `RUL-7`); covered by configured checks `format`, `compile`, `vet`, `go-test`, and `spec`.
- Addressed: stale recorded values in earlier Intents following `5225c38`, plus `check-speedup-and-shared-support-rules` whose `SOURCES.md` SHA-256 is changed by appending the recipe note; declared as protected-change patches.

## Tests
- Recipe file exists with exact 6 lines and 945 bytes: scenario "The recipe file holds the exact 6 lines and 945 bytes" (scenario)
- INDEX.tsv registers the recipe directly after parse-dates-with-small-local-model with exact metadata and byte count: scenario "INDEX.tsv registers the recipe directly after parse-dates-with-small-local-model" (scenario)
- SOURCES.md records the recipe provenance sentence in the Recipes: note paragraph outside the tables: scenario "SOURCES.md records the recipe provenance outside the tables" (scenario)
- Built kogen-canon rules delivers Recipe canonical-id-slug-urls: in build phase for matching task and omits recipes for unrelated task: scenario "Build delivers the recipe for a matching task and omits recipes for an unrelated task" (scenario)
- Built kogen-canon rules prints Recipe canonical-id-slug-urls: in doctor phase and prints no recipes in review phase: scenario "Doctor includes the recipe and review omits all recipes" (scenario)
- Existing Go checks and spec suite including RUL-7 byte-count verification: configured checks format, compile, vet, go-test and spec (existing)

## Feasibility
- none
