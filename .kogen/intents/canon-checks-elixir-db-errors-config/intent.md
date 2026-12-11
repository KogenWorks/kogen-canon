# Report Elixir database, error and config problems

Slug: canon-checks-elixir-db-errors-config
Model: not applicable — checks inspect a repository without meaningful persistent state
Acceptance:
- .kogen/intents/canon-checks-elixir-db-errors-config/acceptance.feature
- features/steps/canon-checks-elixir-db-errors-config__check.js

Add three Elixir coded checks to `kogen-canon check`, run with the other coded checks of a repository that has `mix.exs`. Each finding is printed as `<check> <file>:<line> <reason>` with a source-relative file and a nonempty reason; the command keeps its existing per-check `<check>: <n>` count lines and exit conventions (exit 1 when any finding exists, otherwise 0). Existing checks are not removed or weakened.

- `per-test-db`: reports a `test` block in `test/**/*_test.exs` that creates its own database, either directly (a `storage_up` call or a `CREATE DATABASE` statement in the test body) or through a helper (a call to a function defined under `test/` whose body does that). The reported line is the line of the call inside the test. A lifecycle test that needs a fresh database, recognised by the word "lifecycle" in the test name, is allowed. The helper's own definition is not reported.
- `swallowed-errors`: reports, in `lib/**/*.ex`, a `rescue` clause or a `{:error, _}` case clause whose head discards the failure cause (`_ ->`, `_name ->`, `{:error, _} ->`, `{:error, _name} ->`). The reported line is the clause line. Allowed: a clause inside a function whose name ends in `?` (a probe miss), inside a function whose name starts with `cleanup`, or whose body is a bare numeric literal (an optional tuning default).
- `home-config-defaults`: reports, in `config/runtime.exs` inside an `if config_env() == :prod do` block, a `System.get_env` call whose fallback (`|| "..."` or the second argument) is a string containing `localhost`, `127.0.0.1`, `example.com`, `/home/` or `~/`. The reported line is the line of that call. Allowed: `System.fetch_env!`, a fallback that is not a home or example value, and fallbacks outside the `:prod` block.

Register each check: add a `checks/elixir.md#<id>` row (stack `elixir`, kind `check`) to `INDEX.tsv` with a correct `bytes` value (and update the `bytes` of the `checks/elixir.md` row), put the id of each check in `checks/elixir.md`, and add `elixir\tper-test-db\t6\tper-test-db`, `elixir\tswallowed-errors\t2\tswallowed-errors` and `elixir\thome-config-defaults\t2\thome-config-defaults` rows to `rules/checks.tsv` so `kogen-canon rules` lists `Check: per-test-db (6 real problems)`, `Check: swallowed-errors (2 real problems)` and `Check: home-config-defaults (2 real problems)`. The existing Go tests that list the coded checks and their order are updated for the three new checks.

## Decisions
- Run the three checks with the other Elixir coded checks, appended to the existing Elixir check list, and keep the finding line format, per-check count lines and exit statuses. (decision: D1, round 1) (evidence: check.go; main.go; check_test.go) (source: request)
- A lifecycle test that needs a fresh database is recognised by the word "lifecycle" in its test name, the request's own term. (decision: D2, round 1) (evidence: elixir.go) (assumption: the user confirms the test name as the lifecycle marker) (source: request)
- Probe misses are clauses inside functions whose name ends in `?`, cleanup is a function whose name starts with `cleanup`, and optional tuning defaults are clauses whose body is a bare numeric literal. (decision: D3, round 1) (evidence: checks/elixir.md) (assumption: the user confirms these syntactic forms for the three exceptions) (source: request)
- `home-config-defaults` inspects only `config/runtime.exs` inside the `config_env() == :prod` block, and a home or example value is a string containing `localhost`, `127.0.0.1`, `example.com`, `/home/` or `~/`. (decision: D4, round 1) (evidence: rules/elixir/config.md; checks/elixir.md) (assumption: the user confirms the file, block and value list) (source: request)
- Record the real-problem counts 6, 2 and 2 in the embedded check metadata so the rules command lists the checks. (decision: D5, round 1) (evidence: README.md; rules/checks.tsv; INDEX.tsv) (source: request)

## Source comparison
- Addressed: the three check names, their allowed exceptions, the finding format, exit statuses, the one-flagged-one-allowed fixture, the clean fixture, `INDEX.tsv` rows, ids in `checks/elixir.md` and the counts 6, 2 and 2 are specified above and exercised in acceptance.feature.
- Addressed: existing coded checks keep their count lines; "prints none" for a clean fixture means no finding lines, as for earlier checks.
- Omitted: no settings, flags or fallback routes are requested.

## Tests
- Test-creates-database detection (direct, through a helper) and the lifecycle exception: focused checks of findings and exclusions (unit)
- Swallowed-error clause detection with probe-miss, cleanup and tuning-default exceptions: focused checks of findings and exclusions (unit)
- Home or example fallback detection in the production block of runtime config with fetch_env, ordinary default and dev-block exclusions: focused checks of findings and exclusions (unit)
- The three checks report exact finding locations and exit statuses through the CLI, including a clean fixture: executable fixture scenarios (scenario)
- Catalog rows, Elixir documentation and counts in rules output: catalog and command scenarios (integration)
- Configured project checks remain passing: existing configured checks (existing)
- none: repository scanning necessarily reads source files, so file-system work cannot remain bounded independently of the number of source files.

## Feasibility
- none
