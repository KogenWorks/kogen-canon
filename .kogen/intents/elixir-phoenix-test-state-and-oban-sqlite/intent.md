# Add test state and Oban SQLite testing rules

Slug: elixir-phoenix-test-state-and-oban-sqlite
Model: not applicable — the change is static canon text with no state
Acceptance:
- .kogen/intents/elixir-phoenix-test-state-and-oban-sqlite/acceptance.feature
- features/steps/elixir-phoenix-test-state-and-oban-sqlite__rules.js

Close three prose gaps in the Elixir canon that no check decides: replace `EX2`, add `EY6` and `EY7`, and add step 7 to the Oban on SQLite recipe. The exact bytes of `rules/elixir/exunit.md`, `rules/elixir/exunit-stubs.md` and `recipes/elixir/oban-on-sqlite.md`, and the exact `INDEX.tsv` values, are in the acceptance feature.

The `EX2` row of `rules/phases.tsv` becomes this line, with tabs between the four fields:

```
elixir	EX2	global state,group	node-wide state not removed or shared across one multi-module group while keeping tests async.
```

In `SOURCES.md`, the `EX2` row becomes the first line below, and the other two lines follow the `EY5` row:

```
| EX2 | elixirdrops ExUnit groups; kogen_credo SharedResourceGroup and SingletonTestGroup; `audit-20261223/tests-audit/report.md`, 23 Dec 2026: 65 grouped `studio` modules (538 tests) serialized around avoidable global state and fixed fixture keys, including 9 one-module groups |
| EY6 | general ExUnit practice (weak, no owner source): `mix test` takes a `file:LINE` argument |
| EY7 | `halcyon-server` Review, 22 Dec 2026: `get_in(body, ["card", "email"]) == nil` passed with `"email"` absent (`test/halcyon_web/controllers/card_controller_test.exs:75`); `elixirdrops` Review, 23 Dec 2026: deduplicating `Search.get_user_search_history` instead of `Search.list_search_histories` hid double writes (`test/elixir_drops_web/live/drop_live/show_test.exs:110`) |
```

## Decisions
- `EX2` is replaced verbatim; it says to "put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group." (source: request)
- `EY6` and `EY7` are appended after `EY5` verbatim; `EX1`, `EX3`–`EX8`, `EY1`–`EY5`, all `PS*`/`PT*` rules and all other `rules/phases.tsv` rows are unchanged. (source: request)
- The recipe gains step 7 verbatim, "keeping steps 1–6 unchanged". (source: request)
- "A folder with only `go.mod` prints none of `EX2`, `EY6`, `EY7`, or `oban-on-sqlite`." (source: request)
- No Go code changes: the rules command reads rule lines, recipes, `INDEX.tsv` and `rules/phases.tsv` from embedded files. (evidence: rules.go) (source: request)
- New keywords and check entries go at the end of their `INDEX.tsv` columns. (evidence: INDEX.tsv) (source: request)
- The `SOURCES.md` rows keep the table's one-row-per-rule form; `EY6` is tagged as weak general practice because the request names no incident for it. (evidence: SOURCES.md) (assumption: the source wording of the `EX2`, `EY6` and `EY7` rows is acceptable) (source: request)
- Earlier Intents are history: their files change only where this change makes a passing assertion false, namely the recorded `EX2` wordings, the `EX2` check column, the `rules/phases.tsv` SHA-256 and the recorded output of an Elixir folder. Every other assertion stays as strict as before. (evidence: .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature; .kogen/intents/canon-states-what-a-test-may-start/acceptance.feature; .kogen/intents/no-short-inner-timeout-in-test-waits/acceptance.feature; .kogen/intents/test-run-leaves-nothing-behind/acceptance.feature; .kogen/intents/astro-static-site-detection-and-rules/acceptance.feature; .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/cross-stack-workflow-and-cucumber-rules/intent.md) (source: request)
- The snapshot scenario of correct-sandbox-advisory-lock-guidance and the full-text scenarios of rules-returns-matching-rules-in-full already fail on the unchanged tree and are not edited. (source: request)

## Source comparison
- Problem, existing coverage: `kogen_credo` checks `SingletonTestGroup`, `UndeclaredTestInput`, `SelfWrittenExpectation`, `TestReadsSource` and `TableLockInAsync` already exist; no check is added or changed here.
- Problem, `EX2`: `audit-20261223/tests-audit/report.md` is addressed by the new `EX2` in `rules/elixir/exunit.md`, which keeps unavoidable shared state in a `group:` and names `test_helper.exs`.
- Problem, `EY6`/`EY7`: the `halcyon-server` case `test/halcyon_web/controllers/card_controller_test.exs:75` (`get_in(body, ["card", "email"]) == nil` passed with `"email"` absent) and the `elixirdrops` case `test/elixir_drops_web/live/drop_live/show_test.exs:110` (`Search.get_user_search_history` instead of `Search.list_search_histories`) are addressed by `EY7` (`Map.has_key?/2` rather than `get_in(...) == nil`, raw stored rows); the focused run `mix test path/to/file_test.exs:LINE` is `EY6`, both in `rules/elixir/exunit-stubs.md`.
- Problem, Oban: in `test/halcyon/workers/ensure_occurrences_test.exs:34`, `use Oban.Testing, repo: Halcyon.Repo` defaulted to `Oban.Engines.Basic` and `Oban.Notifiers.Postgres` and raised `expected :notifier` until `perform_job/3` got explicit options; addressed by step 7 of `recipes/elixir/oban-on-sqlite.md`, which names `use Oban.Testing, repo: MyApp.Repo`.
- Omitted on purpose: `PS6` (forbidding `Endpoint.start_link` and endpoint env mutation in tests) belongs in `.credo.exs` (`ForbiddenCall`, `GlobalStateInAsync`), not in canon prose.
- `INDEX.tsv`: byte counts as `wc -c`; `EX2:KogenCredo SharedResourceGroup,SingletonTestGroup`; `EY6:none;EY7:none`; `EY6:no;EY7:no`; keywords `mix test,Map.has_key?` and `Oban.Testing,perform_job`.
- Acceptance 1: `kogen-canon rules <dir> --phase build` on a `mix.exs` folder prints the `EX2.`, `EY6.` and `EY7.` lines (first scenario).
- Acceptance 2: `--phase review` prints `Breach: EX2. node-wide state not removed or shared across one multi-module group while keeping tests async.`, `Breach: EY6.` and `Breach: EY7.` with their text (first scenario).
- Acceptance 3: `--phase build --task <file>` mentioning `Oban.Testing` and `SQLite` prints step 7 in `Recipe oban-on-sqlite` (second scenario).
- Acceptance 4: a `go.mod` folder prints none of `EX2`, `EY6`, `EY7`, `oban-on-sqlite` (first scenario).
- Acceptance 5 and 6: byte counts, `SOURCES.md` rows and `go test ./...` (last scenario).

## Tests
- `EX2` is replaced and its breach wording changes: acceptance scenarios on the built rules command and the canon files (scenario)
- `EY6` and `EY7` reach Elixir builds and reviews and no Go folder: acceptance scenario on the built rules command (scenario)
- The Oban recipe gains step 7: acceptance scenario on the built rules command with a task file (scenario)
- `INDEX.tsv` and `SOURCES.md` record the change: acceptance scenario reading both files (integration)
- Existing Go behavior stays green: `go test ./...` (existing)

## Feasibility
- none
