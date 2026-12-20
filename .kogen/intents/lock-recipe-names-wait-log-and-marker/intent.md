# Add wait log and marker steps to lock recipe

Slug: lock-recipe-names-wait-log-and-marker
Model: not applicable — the change edits a Markdown recipe and its INDEX.tsv byte size; there is no state machine or interacting state
Acceptance:
- .kogen/intents/lock-recipe-names-wait-log-and-marker/acceptance.feature
- features/steps/lock-recipe-names-wait-log-and-marker__recipes.js

`recipes/postgresql/diagnose-lock-contention.md` gains numbered imperative steps, placed where they fit the existing order, for diagnosing intermittent PostgreSQL lock waits in disposable test clusters: enabling `log_lock_waits` with a short `deadlock_timeout` in the disposable test cluster only to read the waiting statement, the holder and the key when sampling misses waits; running one per-connection marker statement carrying the test module's name with statement logging for the diagnosis run to match a logged wait to a test; reading the definition of the unique index or constraint the wait names and comparing fixtures on exactly its columns before judging them independent (because rows in different tenants can still share a key unique across the whole table); and removing the wait log, statement log and marker before the change is finished while never changing a shared or long-lived server's settings. Every sentence of the six existing steps stays in the recipe in its original relative order. No other recipe changes. `INDEX.tsv` updates only the byte size column of `recipes/postgresql/diagnose-lock-contention.md`, and the unrelated-document snapshot of earlier Intent `correct-sandbox-advisory-lock-guidance` is updated to exclude this recipe while keeping its SHA-256 check over all other rule and recipe documents.

## Decisions
- Add numbered imperative steps to recipes/postgresql/diagnose-lock-contention.md covering lock wait logging (log_lock_waits and deadlock_timeout in the disposable test cluster only), per-connection test-module marker statements with statement logging, reading the named unique index or constraint definition before judging fixtures independent, and removing the wait log, statement log and marker before finishing while never changing a shared or long-lived server's settings. (decision: D1, round 1) (constraint: keep every sentence of the six existing steps and their relative order) (constraint: change no other recipe) (evidence: recipes/postgresql/diagnose-lock-contention.md; INDEX.tsv) (source: request)
- Update only the byte count column of recipes/postgresql/diagnose-lock-contention.md in INDEX.tsv to match the updated file size, keeping stack, globs, keywords, kind and all other rows unchanged. (decision: D2, round 1) (constraint: keep existing PostgreSQL routing and phase rendering unchanged) (evidence: INDEX.tsv; rules.go; recipe_routing_test.go) (source: request)
- Update the unrelated-document snapshot in earlier Intent correct-sandbox-advisory-lock-guidance to exclude recipes/postgresql/diagnose-lock-contention.md while keeping its SHA-256 check over all other rule and recipe documents. (decision: D3, round 1) (constraint: keep every other assertion of correct-sandbox-advisory-lock-guidance unchanged) (evidence: .kogen/intents/correct-sandbox-advisory-lock-guidance/acceptance.feature; features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)
- Verify the recipe file and the built kogen-canon rules output for Build, Doctor and Review on a synthetic PostgreSQL repository using the existing Cucumber runner; no Go code, rule file or dependency changes. (decision: D4, round 1) (constraint: no new dependencies, options, fallbacks or settings) (evidence: rules.go; main.go; scripts/check.sh; features/steps/diagnose-sandbox-unique-key-waits__recipes.js; features/steps/distinguish-postgres-wait-causes__recipes.js) (source: request)

## Source comparison
- Addressed: `log_lock_waits` and `deadlock_timeout` in the disposable test cluster only, reading waiting statement, holder and key; scenario "The recipe adds wait logging, test markers, index checks and cleanup".
- Addressed: per-connection marker statement carrying the test module's name and statement logging for the diagnosis run; scenario "The recipe adds wait logging, test markers, index checks and cleanup".
- Addressed: reading the unique index or constraint definition and comparing fixtures on its columns before judging them independent; scenario "The recipe adds wait logging, test markers, index checks and cleanup".
- Addressed: removing the wait log, statement log and marker before finishing and never changing a shared or long-lived server's settings; scenario "The recipe adds wait logging, test markers, index checks and cleanup".
- Addressed: handed text in `kogen-canon rules` for Build and Doctor includes the new steps, and Review prints no recipes; scenarios "The recipe adds wait logging, test markers, index checks and cleanup" and "Routing, phases, index metadata and other recipes stay intact".
- Addressed: every sentence of the six existing steps kept in relative order; scenario "The six existing steps keep their sentences and relative order".
- Addressed: `INDEX.tsv` byte size updated with routing unchanged and no other recipe modified; scenario "Routing, phases, index metadata and other recipes stay intact".
- Omitted by scope: Go code, rule files, check files, other recipes, new dependencies or configuration options. The 20 Dec 2026 suite observations (1,816 tests, 0.6 to 13 s waits, eight loaded runs) are motivating context and not asserted by acceptance.

## Tests
- Lock wait log (`log_lock_waits`, `deadlock_timeout`, disposable cluster only), per-connection test-module marker with statement logging, unique index or constraint definition check, cleanup before finishing, shared-server prohibition and Build delivery: scenario "The recipe adds wait logging, test markers, index checks and cleanup" (scenario)
- Every sentence of the six existing steps kept in original relative order in the file and Build output: scenario "The six existing steps keep their sentences and relative order" (regression)
- Build, Doctor and Review phase behavior, `INDEX.tsv` metadata and byte sizes, and unchanged other recipes: scenario "Routing, phases, index metadata and other recipes stay intact" (regression)
- Existing Go routing, rules and check tests stay green: `make check` (existing)
- none: the recipe is static Markdown text and does not process a collection of records, so its work does not grow with a record count

## Feasibility
- none
