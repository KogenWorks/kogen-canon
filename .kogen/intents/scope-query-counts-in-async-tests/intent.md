# Scope query counts in async tests

Slug: scope-query-counts-in-async-tests
Model: not applicable — the change edits one recipe text and its INDEX.tsv row; there is no state or interacting rules
Acceptance:
- .kogen/intents/scope-query-counts-in-async-tests/acceptance.feature
- features/steps/scope-query-counts-in-async-tests__recipe.js

`recipes/elixir/parallelize-slow-exunit-suite.md` misses a source of false query-count failures: the PostgreSQL sandbox isolates database rows, but a VM-wide telemetry handler can still count another case's queries (Studio 90e019d, `test/document_product_index_test.exs:107` and `counted/1`, EU seed 929001: 49 queries on five documents against 12 on sixty). The recipe now teaches how to isolate a query-count assertion before enabling async: a unique handler identity, a count scoped to the operation and its awaited child work, and a handler that is detached even when the operation fails. It includes a reproducible negative control in which an unrelated concurrent query must not enter the count and a query in the measured operation must enter it, and the unscoped counter must fail that control. Tests that deliberately open an independent connection to provoke a race stay, and every existing count threshold stays.

All other guidance of the recipe stays. The recipe stays discoverable through `kogen-canon rules <repo-dir> --phase build --task <file>` for an Elixir repository and a task about a query count, and the `INDEX.tsv` row of the recipe states the byte size of the file. Nothing in the Go runtime or the detectors changes; no comments, no fallbacks, no options.

## Decisions
- The recipe stays one numbered list in the same file; the new guidance sits as steps 7 to 10, before the seed run and the wall-time report, and the eight existing steps keep their wording. The recipe line printed by `kogen-canon rules` contains, case-insensitively, the words `handler id`, `$callers`, `awaited`, `detach`, `on failure`, `negative control`, `unrelated`, `unscoped counter`, `independent connection` and `threshold`. (decision: D1, round 1) (evidence: recipes/elixir/parallelize-slow-exunit-suite.md; rules.go; README.md) (assumption: the user confirms the recipe wording and these words as the observable vocabulary) (source: request)
- The count is scoped to the operation: only events from the test process or from a process that has the test pid in `$callers` count, so child work awaited by the operation (`Task.async`, `Task.async_stream`) counts, and the handler is detached even when the operation fails. (decision: D2, round 1) (constraint: an unrelated concurrent query must not enter the count) (constraint: a query in the measured operation must enter the count) (assumption: process ancestry through `$callers` is the scoping rule; Elixir is not installed here, so the recipe's Elixir wording was not executed) (source: request)
- The negative control: an unrelated concurrent query must not enter the count and a query in the measured operation must enter it; the unscoped counter must fail this control. The recipe states the control with exact counts, two queries in the measured operation, one unrelated query, expected count 2, and 3 for the unscoped counter. (decision: D3, round 1) (assumption: the user confirms the counts 2 and 3 of the control) (source: request)
- True independent-connection race coverage and existing thresholds stay: the recipe says to keep tests that deliberately open an independent connection and every existing count threshold, and not to raise a threshold to absorb another case's queries. (decision: D4, round 1) (source: request)
- Discoverability: the keywords column of the recipe's `INDEX.tsv` row gains `query count`, so a task about a query count orders the recipe with the matching entries, before the non-matching curated rules; the bytes column states the new file size. `rules.go` already reads `INDEX.tsv` keywords and embeds `recipes/`, so no runtime change is needed. (decision: D5, round 1) (evidence: INDEX.tsv; rules.go; rules/phases.tsv) (assumption: the user confirms `query count` as the added keyword) (source: request)
- No runtime or detector changes: only the recipe file and its `INDEX.tsv` row change; `go test` of the rules command keeps passing unchanged. (decision: D6, round 1) (evidence: rules_test.go; INDEX.tsv) (source: request)
- Owner decisions listed in the request (repeated code, reusable modules, no AGENTS.md or GEMINI.md, no hard limits) are held: no file of those kinds is added, no limit is introduced and no code is repeated. (decision: D7, round 1) (source: request)

## Source comparison
- Addressed: scoping, handler identity and detach on failure in the recipe; scenario 1 steps mentioning `handler id`, `$callers`, `awaited`, `detach`, `on failure`.
- Addressed: the negative control with an unrelated concurrent query, a measured query and the failing unscoped counter; steps mentioning `negative control`, `unrelated`, `unscoped counter`.
- Addressed: independent-connection race coverage and existing thresholds are kept; steps mentioning `independent connection` and `threshold`.
- Addressed: discoverability from the published rules command for a matching Elixir task, ordered before a non-matching curated rule, and the `INDEX.tsv` byte size of every recipe row.
- Addressed: all other recipe guidance is preserved, verbatim in the eight existing steps.
- Held: the four owner decisions quoted in the request (D7). Omitted: comments, fallbacks, options and any runtime or detector change.

## Tests
- Recipe teaches handler identity, scoping to the operation and its awaited child work, detach on failure, the negative control, kept independent-connection coverage and thresholds, and keeps the existing steps: the scenario of acceptance.feature through the built `kogen-canon rules` command (scenario)
- Recipe is discoverable for a query-count task in an Elixir repository and `INDEX.tsv` states the recipe's byte size: the same scenario (scenario)
- No runtime or detector change: the existing `TestRules*` tests of `rules_test.go` pass unchanged (existing)
- none: the rules command and the recipe do not process a collection of records, so their work does not grow with a record count

## Feasibility
- none
