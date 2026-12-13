# Respect Elixir blocks in database checks

Slug: respect-elixir-blocks-in-database-checks
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/respect-elixir-blocks-in-database-checks/acceptance.feature
- features/steps/respect-elixir-blocks-in-database-checks__check.js

The `per-test-db` and `handwritten-test-db` checks of `kogen-canon check` find the enclosing `defmodule`, `test` and `setup` blocks with the shared `blockEnd` in `elixir_extra.go`. Today its token matching counts the words `do`, `fn` and `end` even when they are an atom literal (`:end`, `:do`, `:fn`) or a field name (`%{end: 1}.end`). In a test file that uses `App.DataCase`, an `@kind :end` line closes the module early, so the real `per-test-db` finding on the later `System.cmd("createdb", ...)` line is missed and the `Sandbox.checkout` line, now outside the module, is wrongly reported as `handwritten-test-db`. An `:do` or `:fn` atom opens a block that is never closed.

After the change, atom literals and field names named `do`, `fn` or `end`, and keyword keys such as `end:`, take no part in block accounting for both checks, so each finding is reported inside its real enclosing block and at its exact file and line. True `do`, `fn` and `end` nesting, the module-scoped DataCase exemption, the `test/serial_reasons.txt` exemption and the environment rule (`elixir-env-in-lib`) behave as before; a non-DataCase sibling module in the same file is still reported. Nothing is replaced or removed.

## Decisions
- A word `do`, `fn` or `end` directly after `:` (an atom literal) or `.` (a field name), or directly followed by `:` (a keyword key), opens or closes no block in the shared block matching used by `per-test-db` and `handwritten-test-db`; one matching rule serves both checks. (decision: D1, round 1) (evidence: elixir_extra.go; handwritten_db.go) (source: request)
- Real `do`, `fn` and `end` nesting, exact line numbers, the module-scoped DataCase exemption, the `test/serial_reasons.txt` exemption and the reporting of a non-DataCase sibling module stay unchanged. (decision: D2, round 1) (evidence: handwritten_db.go; check.go; checks/elixir.md) (source: request)
- The environment rule keeps working: `checkElixirEnv` in `elixir.go` has its own token scan and is not edited, and its existing tests stay. (decision: D3, round 1) (evidence: elixir.go; elixir_env_scope_test.go) (source: request)
- No comment, fallback, option or setting is added; the policy and the messages of the checks are unchanged. (decision: D4, round 1) (evidence: elixir_extra.go) (source: request)
- Coverage runs through the real built `kogen-canon check` command on fixture repositories; fixture code is only scanned, never executed; every step sets `{ timeout: -1 }` and no child command gets a timeout. (decision: D5, round 1) (evidence: features/steps/keep-elixir-atoms-out-of-module-scope__check.js; .kogen/project.yaml) (source: request)

## Source comparison
- The request's example file (`@kind :end`, `_edge = %{end: 1}.end`, `System.cmd("createdb", ["example"])` on line 6, `Sandbox.checkout(App.Repo)` on line 7, with `App.DataCase` defined and no serial exemption) gives exactly one `per-test-db` finding at `test/example_test.exs:6` and no `handwritten-test-db` finding: addressed by the first scenario outline, first row.
- Independent variants (`:do` with `.do`, `:fn` with `.fn`, keyword keys `[do: 1, end: 2]`, and the `:ok` and `1` replacement that already gave the expected result): addressed by the other rows of that outline.
- A non-DataCase sibling module in the same file is still reported by both checks at exact lines: addressed by the second scenario.
- True do, fn and end nesting, exact lines, the serial-reasons boundary and the DataCase module boundary: addressed by the third scenario.
- Environment rule kept: the existing `elixir_env_scope_test.go` keeps covering it; nothing is edited there.
- Not wanted (comments, fallbacks, options): nothing is added beyond the outcomes above.

## Tests
- Atom literals, field names and keyword keys named end, do or fn keep the real enclosing block, so the real per-test-db is reported and no handwritten-test-db is invented: the first scenario outline of acceptance.feature, run against the built kogen-canon binary (scenario)
- A non-DataCase sibling module stays reported by both checks at exact lines: the second scenario of acceptance.feature (scenario)
- True nesting, exact lines and the serial-reasons and DataCase exemption boundaries are preserved: the third scenario of acceptance.feature (scenario)
- The same cases at the function level: a new regression test in elixir_extra_test.go calling checkPerTestDB and checkHandwrittenDB on the request's example file (regression)
- The environment rule and the other existing findings are unchanged: the existing elixir_env_scope_test.go and check_test.go (existing)

## Feasibility
- none
