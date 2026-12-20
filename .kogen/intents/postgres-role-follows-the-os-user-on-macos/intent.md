# Add PostgreSQL local role rules

Slug: postgres-role-follows-the-os-user-on-macos
Model: not applicable — the change adds PostgreSQL role rule prose, INDEX.tsv metadata, SOURCES.md rows and a TestRulesFiles update with no state machine or interacting state
Acceptance:
- .kogen/intents/postgres-role-follows-the-os-user-on-macos/acceptance.feature
- features/steps/postgres-role-follows-the-os-user-on-macos__rules.js

Reuse the existing `postgresql` stack detection in `rules.go` (`postgrex` in `mix.exs`, `pgx` or `lib/pq` in `go.mod`, or `pg` or `postgres` in `package.json`) and `stackOrder`.

Add `rules/postgresql/roles.md` for stack `postgresql` with rule lines (`- <ID>. ...`) using a new uppercase two-letter id prefix not used by any existing rule file in `rules/`. The rule lines contain `PGUSER`, `createuser -s postgres` and `role "postgres" does not exist` and state:
- A local PostgreSQL cluster may have no role named `postgres`: on macOS the cluster created by `initdb` has a superuser named after the OS user.
- Test and dev config never hardcodes the role `postgres`; it reads the role from `PGUSER`.
- The documented setup either sets `PGUSER` to the role that exists or creates the role with `createuser -s postgres`. A missing role stops with its own error; config does not fall back to another role.
- `role "postgres" does not exist` is an environment fact to fix in the setup, not a code failure to retry.

Register `rules/postgresql/roles.md` in `INDEX.tsv` with stack `postgresql`, globs `config/**,test/**,*.env*`, keywords such as `PostgreSQL`, `role`, `PGUSER`, `createuser`, `macOS`, exact file byte count and kind `rules`, so `kogen-canon rules` hands the rules to stack `postgresql` in `build` and `review` (as `Breach:` lines) while other stacks print exactly what they print today. Add a `SOURCES.md` table row for each new rule id following the existing `| id | source |` table, update `TestRulesFiles` in `rules_test.go` for `test/orders_live_test.exs` to include `rules/postgresql/roles.md` (since `test/**` matches it) so `make check` passes, keep all other rules, recipes, routing and checks unchanged, and exclude `rules/postgresql/roles.md` from the unrelated-document SHA-256 snapshot in earlier Intent `correct-sandbox-advisory-lock-guidance` while keeping every other assertion unchanged.

## Decisions
- Add rules/postgresql/roles.md with rule lines using a new uppercase two-letter id prefix not used by any existing rule file, stating that a local PostgreSQL cluster on macOS created by initdb may have no role named postgres and instead has a superuser named after the OS user, that test and dev config never hardcodes the role postgres and reads it from PGUSER, that documented setup either sets PGUSER or runs createuser -s postgres with no fallback on a missing role, and that role "postgres" does not exist is an environment fact to fix in the setup rather than a code failure to retry. (decision: D1, round 1) (constraint: keep all other rules, recipes, routing and checks unchanged) (constraint: use a new uppercase two-letter rule id prefix not used by any existing rule file) (evidence: rules/cucumber/step-files.md; rules/ios/acceptance-driver.md; INDEX.tsv; SOURCES.md) (source: request)
- Reuse the existing postgresql stack detection in rules.go and stackOrder, register rules/postgresql/roles.md in INDEX.tsv with stack postgresql, globs config/**,test/**,*.env*, keywords such as PostgreSQL, role, PGUSER, createuser, macOS, kind rules and exact file byte count so kogen-canon rules hands the rules to stack postgresql in build and review (as Breach: lines), add a SOURCES.md table row for each new rule id, and update TestRulesFiles in rules_test.go for test/orders_live_test.exs to include rules/postgresql/roles.md. (decision: D2, round 1) (constraint: INDEX.tsv byte size equals the exact byte size of rules/postgresql/roles.md) (constraint: other stacks print exactly what they print today) (constraint: make check passes) (evidence: rules.go; rules_test.go; INDEX.tsv; SOURCES.md; Makefile; scripts/check.sh) (source: request)
- Exclude rules/postgresql/roles.md from the unrelated-document SHA-256 snapshot in earlier Intent correct-sandbox-advisory-lock-guidance while keeping every other assertion unchanged. (decision: D3, round 1) (constraint: keep every other assertion and snapshot digest of correct-sandbox-advisory-lock-guidance unchanged) (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/postgresql/roles.md` exists with rule lines using a new two-letter id prefix, contains `PGUSER`, `createuser -s postgres` and `role "postgres" does not exist`, and states local macOS `initdb` OS-user superuser, config never hardcoding `postgres` and reading `PGUSER`, setup setting `PGUSER` or running `createuser -s postgres` with no fallback on missing role, and treating `role "postgres" does not exist` as an environment fact to fix in setup rather than a code failure to retry); scenario "Rule file defines PostgreSQL role rules with a new two-letter prefix".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a fixture with a `mix.exs` depending on `postgrex` prints the rule containing `PGUSER` in `build` and as a `Breach:` line in `review`, while a `go.mod`-only fixture prints neither); scenario "kogen-canon rules hands the PostgreSQL role rules to stack postgresql in build and review only".
- Addressed: Acceptance 4 (`INDEX.tsv` row for `rules/postgresql/roles.md` states stack `postgresql`, globs `config/**,test/**,*.env*`, kind `rules` and exact file byte size, `SOURCES.md` has a row for every new rule id, and `make check` passes via configured checks with `TestRulesFiles` in `rules_test.go` updated for `test/orders_live_test.exs`); scenario "INDEX.tsv and SOURCES.md are consistent".
- Addressed: Earlier Intent `correct-sandbox-advisory-lock-guidance` excludes `rules/postgresql/roles.md` from its unrelated-document SHA-256 snapshot while keeping all other rules, recipes, routing and checks unchanged.
- Addressed: Scenario state in `features/steps/postgres-role-follows-the-os-user-on-macos__rules.js` is stored under World keys prefixed with `postgres-role-follows-the-os-user-on-macos`.
- Omitted by scope: the motivating incident narrative (a 20 Dec 2026 Build refused on localhost:5432 until the fifth attempt) is problem context; the required literals `PGUSER`, `createuser -s postgres` and `role "postgres" does not exist` are preserved.

## Tests
- Rule file `rules/postgresql/roles.md` defines the local cluster, `PGUSER`, setup without fallback and environment-fact rules using a new two-letter id prefix: scenario "Rule file defines PostgreSQL role rules with a new two-letter prefix" (scenario)
- Built `kogen-canon rules` routes `rules/postgresql/roles.md` to stack `postgresql` (`mix.exs` with `postgrex`) in `build` and `review` (as `Breach:` lines) and omits it for `go.mod`: scenario "kogen-canon rules hands the PostgreSQL role rules to stack postgresql in build and review only" (scenario)
- `INDEX.tsv` row metadata and exact byte size and `SOURCES.md` rows for every new rule id: scenario "INDEX.tsv and SOURCES.md are consistent" (regression)
- File-glob rule matching in `TestRulesFiles` (`rules_test.go`) updated for `test/orders_live_test.exs` and all existing Go checks (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
