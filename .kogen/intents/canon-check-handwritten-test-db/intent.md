# Report test modules that open their own database

Slug: canon-check-handwritten-test-db
Model: not applicable — the check reads a directory tree and prints findings; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-check-handwritten-test-db/acceptance.feature
- features/steps/canon-check-handwritten-test-db__check.js

Studio had 133 serial test modules opening their own database set-up while only 9 used the generated `Studio.DataCase`. `kogen-canon check <repo-dir>` gains one coded Elixir check, `handwritten-test-db`, beside the existing coded checks; nothing is removed or weakened. It reports every `test/**/*_test.exs` module that opens or manages its own database connection or repo directly, in an Elixir project (a `mix.exs` in `<repo-dir>` or a subfolder) whose `test/support/` defines a `DataCase` module, instead of using that `DataCase`. A module listed with a reason in `test/serial_reasons.txt` is not reported. A project without a `DataCase` module under `test/support/` gets no finding. `.kogen/project.yaml` is not edited.

Behavior:
- A project defines a generated `DataCase` module when a `.ex` file under its `test/support/` contains `defmodule <Name>.DataCase do` (any module whose last name element is `DataCase`).
- A test module opens its own database when its code (comments and string literals ignored) contains any of: `Repo.start_link` or `Repo.checkout` (with or without a namespace before `Repo`), `Sandbox.checkout`, `Sandbox.checkin`, `Sandbox.mode`, `Sandbox.start_owner!`, `Sandbox.stop_owner`, `Postgrex.start_link`, `MyXQL.start_link`, `Exqlite.Sqlite3.open`, or `start_supervised` / `start_supervised!` of a module whose last name element is `Repo`.
- A test module that contains `use <Name>.DataCase` is never reported, even if it also calls one of the calls above.
- A file is reported once, at the line of its first such call, as `handwritten-test-db <file>:<line> <reason>` with a slash-separated path relative to `<repo-dir>` and a nonempty one-line reason. The existing exit conventions apply (exit 1 when any finding exists, otherwise 0) and the count line `handwritten-test-db: <n>` is printed for every repository with a `mix.exs`, `0` when nothing is reported.
- A listed test file is matched by the first whitespace-separated field of a `test/serial_reasons.txt` line, as the existing `exunit-serial-without-reason` check does.
- `test/support/*.ex` files (including `DataCase` itself) are never reported; only `*_test.exs` files are.

## Decisions
- Every offending test module is reported with file, line and check name in one pass, never stopping at the first. (constraint: no comments, docstrings, fallbacks or config knobs in the code) (constraint: .kogen/project.yaml is not edited) (evidence: check.go; elixir_extra.go; README.md) (source: request)
- The check id is `handwritten-test-db`, appended to the Elixir checks list of `checkRepository` (after `home-config-defaults`) so its count line is printed for every repository with a `mix.exs`; it reuses the per-manifest grouping of `test/` files that `per-test-db` uses, so a nested `mix.exs` project is judged by its own `test/support/`. (decision: D2, round 1) (evidence: check.go; check_test.go; elixir_extra.go) (assumption: the user confirms the id and that its count line is printed for every Elixir repository) (source: request)
- A project defines a generated DataCase module when a `.ex` file under `test/support/` contains a `defmodule` whose name ends in `DataCase`; when none exists the check reports nothing. (decision: D3, round 1) (evidence: check.go; elixir_extra.go) (assumption: the user confirms detection by module name in `test/support/*.ex` rather than the fixed file name `data_case.ex`) (source: request)
- Opening a database directly means the listed Repo, Sandbox, Postgrex, MyXQL, Exqlite and supervised-Repo calls in code outside comments and strings; the literal call list is a shaper choice for the request's examples "starting/checkout of Repo or opening a custom database". `storage_up` and `CREATE DATABASE` stay with the existing `per-test-db` check and are not reported here. (decision: D4, round 1) (evidence: elixir_extra.go; checks/elixir.md) (assumption: the user confirms the call list) (source: request)
- A test module that uses `DataCase` is exempt even when it calls a listed call, because it is using that DataCase; a module is judged per file and reported once, at its first listed call. (decision: D5, round 1) (assumption: the user confirms that using DataCase exempts the whole module and that one finding per file is wanted) (source: request)
- The exemption is a listing in `test/serial_reasons.txt`, read exactly as `exunit-serial-without-reason` reads it (first whitespace-separated field, `#` comment lines ignored). (decision: D6, round 1) (evidence: check.go; checks/elixir.md) (source: request)
- The check is added to `INDEX.tsv` as a `checks/elixir.md#handwritten-test-db` row (stack `elixir`, glob `test/**/*_test.exs`, kind `check`) and documented in `checks/elixir.md` with `bytes` of the new row and of the `checks/elixir.md` row kept correct, following the existing coded checks. No `rules/checks.tsv` row is added because it holds real-problem counts from a recorded Studio Lab record and the request gives none, so `kogen-canon rules` output is unchanged. (decision: D7, round 1) (evidence: INDEX.tsv; checks/elixir.md; rules/checks.tsv; README.md) (assumption: the user confirms no `checks.tsv` row until a recorded real-problem count exists) (source: request)
- Room principles apply to Kogen's own repositories and every model call goes through kogen-executor; neither changes this check, which is a canon check for any Elixir repository with a generated DataCase and has no model call. (decision: D8, round 1) (evidence: README.md) (source: request)
- Add coded Elixir check handwritten-test-db: report test/**/*_test.exs files that open their own database (listed Repo/Sandbox/Postgrex/MyXQL/Exqlite calls, code only) in a project whose test/support defines a *.DataCase module, unless the file uses DataCase or is listed in test/serial_reasons.txt; one finding per file at the first call. (decision: D1, round 1) (evidence: check.go; elixir_extra.go; checks/elixir.md; INDEX.tsv; rules/checks.tsv; check_test.go; README.md) (assumption: Call list, DataCase-use exemption and one-finding-per-file are shaper choices. In a scratch copy outside the checkout the correct overlay passed all 3 scenarios and each of the 5 wrong overlays failed its named step; that is not retained Kogen evidence.) (source: request)

## Source comparison
- Addressed: detection of hand-written test database set-up where the project's DataCase would do, reporting file, line and check name in one pass; acceptance covers the two-offenders-plus-DataCase fixture, the no-DataCase fixture without false positive, the serial_reasons listing, and DataCase users, comments and strings not reported.
- Omitted: editing `.kogen/project.yaml` (out of scope and protected); no settings, flags or fallbacks; no list of calls configurable.
- Superseded: the exact check lists and zero-count outputs in `check_test.go` gain the new id (the nested-manifest test expects eleven checks); no check is removed.

## Tests
- Own-database detection (listed calls, namespaced Repo), the DataCase exemption, the no-DataCase project, comment and string masking and the `test/serial_reasons.txt` listing: add focused cases to `check_test.go` (unit)
- `kogen-canon check` on a fixture with `test/support/data_case.ex`, two hand-written test files and one DataCase file reports exactly the two files with lines, the count line and exit 1; without a DataCase module it reports nothing and exits 0: executable fixture scenarios in acceptance.feature (scenario)
- Updated expected check lists and zero-count output (new id after `home-config-defaults`): update `TestCommandOutput`, the Elixir checks list assertion and the nested-manifest check count in `check_test.go` (existing)
- Check catalog and Elixir documentation name the new check with correct byte counts: the existing rules and index tests keep passing with the new `INDEX.tsv` row and `checks/elixir.md` line (existing)
- Configured project checks remain passing: existing configured checks (existing)
- none: the check scans the files of one repository once, a repository scan necessarily reads every source file, so it has no data store or external service whose work could grow with the record count.

## Feasibility
- none
