# Detect per-test createdb in setup

Slug: canon-detect-per-test-createdb-in-setup
Model: not applicable — the change makes one pure text check also read setup blocks and follow helper chains; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-detect-per-test-createdb-in-setup/acceptance.feature
- features/steps/canon-detect-per-test-createdb-in-setup__check.js

`kogen-canon check` emitted `per-test-db: 0` on a Phoenix project whose test files call a support helper in `setup` (`Studio.TestSupport.migrated_database`), which reaches `pg_ok!("createdb", ...)` and then `System.cmd`. The `per-test-db` check (`checkPerTestDB` and `dbHelpers` in `elixir_extra.go`) only looked inside `test "..." do` bodies and only knew `storage_up` and `CREATE DATABASE`.

Now the check also reports a `setup` block (`setup do`, `setup context do` or `setup %{...} do`) that creates a database, at the line of the creating call inside the setup, as `per-test-db` with the existing reason text. A setup creates a database when a line of its body, ignoring comments and ordinary strings, calls `storage_up`, contains `CREATE DATABASE`, contains the exact string literal `"createdb"` (as in `System.cmd("createdb", ...)` or `pg_ok!("createdb", ...)`), or calls a helper function that does so directly or through other helper functions. The same recognition applies to the existing test-body scan, so one shared notion of database-creating helper serves tests and setups. The finding is reported even when the test file is listed in `test/serial_reasons.txt`; `per-test-db` never consulted that listing and still does not.

Not reported: `setup_all` blocks, a helper that does not reach a database creation (for example one that only runs `pg_ok!("psql", ...)`), text in comments and in strings other than the exact `"createdb"` literal or an SQL `CREATE DATABASE` statement, and a `setup` inside a `describe` block whose title contains the word lifecycle. The existing exemption of tests whose title contains the word lifecycle, and the existing `storage_up` and `CREATE DATABASE` reports inside test bodies, are kept. No database is created by any check or fixture: the check only reads source text. No comments, fallbacks, options or documentation edits.

## Decisions
- A `setup` block is scanned with the same per-line rule as a test body and each line that creates a database is reported once at its real 1-based line, check name `per-test-db`, reason `test creates a database`; `setup_all` is never scanned. (constraint: no comments, fallbacks or options in the code) (constraint: reuse the existing dbSource, codeOnly, blockEnd and enclosingModule; one shared per-line scan for tests and setups, no repeated code) (evidence: elixir_extra.go; check.go; elixir_extra_test.go) (assumption: the setup head is a line starting with `setup` and ending with `do`; one-line `setup do: ...` and `setup :name` forms are outside this change; scratch run outside the checkout: the correct overlay passed all 4 scenarios and each of the 7 wrong overlays failed its named scenario; not retained Kogen evidence) (source: request)
- Database creation is also recognised by the exact string literal `"createdb"` in code, and database-creating helpers are resolved transitively (a function calling a helper that creates a database is a helper), so `setup` -> `migrated_database` -> `pg_ok!("createdb", ...)` and a two-level chain both report at the setup call. (decision: D2, round 1) (constraint: strings other than the exact literal and comments stay masked) (evidence: elixir_extra.go; elixir_extra_test.go) (assumption: the product recognises createdb by that exact quoted literal, because the reported helper runs `pg_ok!("createdb", ...)` before `System.cmd`; a helper that only mentions createdb in other text is not a database creator) (source: request)
- The check stays independent of `test/serial_reasons.txt`: a listed module with a createdb setup still gets its `per-test-db` finding. (decision: D3, round 1) (evidence: check.go; checks/elixir.md) (source: request)
- The lifecycle exemption for setups is the enclosing `describe` title containing the word lifecycle, matched the same way as the existing test-title exemption. (decision: D4, round 1) (evidence: elixir_extra.go; checks/elixir.md) (assumption: "genuinely exempt lifecycle cases" for setup means a setup scoped to a describe titled with the word lifecycle; module names are not examined) (source: request)
- The existing `storage_up` and `CREATE DATABASE` reports in test bodies and the lifecycle test-title exemption stay, including their output format and exit codes; the docs line of `per-test-db` in `checks/elixir.md`, `INDEX.tsv` and `rules/checks.tsv` stay untouched. (decision: D5, round 1) (evidence: checks/elixir.md; INDEX.tsv; rules/checks.tsv; elixir_extra_test.go) (source: request)
- Reuse stays inside the codebase as existing functions rather than a new library, following the owner decisions that reusable modules come before extracting a library and that canon catches hand-written set-up; the owner decisions on no AGENTS.md or GEMINI.md and on no hard limits are not touched. (decision: D6, round 1) (evidence: README.md; elixir_extra.go) (source: request)
- A setup block is scanned with the same per-line rule as a test body, reporting per-test-db at the creating call line; setup_all is never scanned; the exact string literal "createdb" counts as database creation; helpers are resolved transitively; the check stays independent of test/serial_reasons.txt; setup inside a describe titled with the word lifecycle is exempt. (decision: D1, round 1) (constraint: no comments, fallbacks or options) (constraint: reuse existing dbSource, codeOnly, blockEnd, enclosingModule) (constraint: existing storage_up and CREATE DATABASE reports preserved) (evidence: elixir_extra.go; check.go; elixir_extra_test.go; checks/elixir.md; README.md) (assumption: The lifecycle exemption for setup (describe title) and the exact createdb string literal recognition are product assumptions; a scratch run outside the checkout passed all 4 scenarios with the correct overlay and each of 7 wrong overlays failed its named scenario, which is not retained Kogen evidence.) (source: request)

## Source comparison
- Addressed: a setup calling a helper chain to `createdb` reported once at the setup call site although the module is listed in `test/serial_reasons.txt` (first scenario).
- Addressed: direct `System.cmd("createdb", ...)`, direct `storage_up` with a `setup context do` head, a two-level helper chain and a helper private to the test module, each reported at its setup call (second scenario).
- Addressed: an unrelated helper, comments and strings, `setup_all` and lifecycle cases not reported beside one real positive (third scenario).
- Preserved: `storage_up`, `CREATE DATABASE` and helper calls in test bodies still reported, lifecycle test title still exempt (fourth scenario).
- Addressed: offline fixtures only; no scenario creates a database.
- Held: owner decisions on repeated code and hand-written set-up, reusable modules before a library, no AGENTS.md or GEMINI.md, no hard limits.
- Omitted: comments, fallbacks, options, documentation edits and any change to other checks.

## Tests
- Setup blocks that create a database through a helper chain are reported, listed serial reasons do not exempt them: the first scenario of acceptance.feature (scenario)
- Direct, storage_up, two-level chain and module-private helper positives in setup: the second scenario of acceptance.feature (scenario)
- Unrelated helper, comment, setup_all and lifecycle negatives: the third scenario of acceptance.feature (scenario)
- Transitive helpers and setup scanning at unit level: add cases to `elixir_extra_test.go` calling `dbHelpers` and `checkPerTestDB` on setup sources that fail on the unfixed code (unit)
- Kept reports in test bodies and the lifecycle test-title exemption: the fourth scenario of acceptance.feature and the existing cases of `TestDatabaseCreation`, `TestMoreElixirContexts`, `TestRemainingSpecifiedForms` and `TestOneLineHelperAndLifecycleWord` pass unchanged (existing)
- Configured project checks remain passing: existing configured checks (existing)
- none: the check reads the source files of one repository once and has no data store or external service whose work could grow with the record count.

## Feasibility
- none
