# Ignore heredoc examples in swallowed errors

Slug: ignore-heredoc-examples-in-swallowed-errors
Model: not applicable — the change makes one pure text check skip heredoc content; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/ignore-heredoc-examples-in-swallowed-errors/acceptance.feature
- features/steps/ignore-heredoc-examples-in-swallowed-errors__check.js

`kogen-canon check` rejected a Mix repository whose `lib/demo.ex` held only a function returning a heredoc that shows an example of discarding an error (`{:error, _reason} -> :error` and a `rescue` block with `_ -> :error`): it exited 1 with two `swallowed-errors` findings. The check, `checkSwallowed` in `elixir_extra.go`, now ignores example clauses and block keywords inside Elixir heredocs that sit inside real functions, so that fixture reports no `swallowed-errors` finding and exits 0.

Real discarded error tuple and `rescue` clauses are still reported at their original path and line, including after a heredoc in the same function and in files with multibyte text. Probe, cleanup and numeric exceptions and unaffected checks are preserved. Nothing else changes: no comments in the code, no fallbacks, no options.

## Decisions
- `checkSwallowed` reads the body of each real function from a copy of the source in which every heredoc (`"""` and `'''`) is blanked while keeping every byte offset and newline, so original lines stay intact and heredoc example clauses, `rescue` lines and `do`/`end` words are never read as code. (decision: D1, round 1) (constraint: blanking keeps the byte length of every token so multibyte text does not shift offsets) (constraint: no comments, fallbacks or options in the code) (evidence: elixir_extra.go; check.go; checks/elixir.md) (source: request)
- Keep reporting both real discarded error tuple and rescue causes at their original path and line, including after a heredoc in the same function and in files with multibyte text. Preserve probe, cleanup and numeric exceptions and unaffected checks. Keep existing tests and rules. (decision: D2, round 1) (evidence: elixir_extra.go; elixir_extra_test.go; check.go) (source: request)
- Nothing beyond the outcomes above: only `checkSwallowed` changes behavior, and the code reuses the existing `quotedOrComment` token pattern and one shared byte-blanking helper extracted from `codeOnly` without changing `codeOnly`'s result, so that no repeated block is added. (decision: D3, round 1) (constraint: `dbSource` and every other check keep their behavior) (evidence: elixir_extra.go; README.md) (source: request)
- The acceptance steps run the built `kogen-canon` binary on temporary Mix repositories, set no child process deadlines, and every new step and hook declares `{timeout: -1}`. (decision: D4, round 1) (evidence: features/steps/canon-reuse-elixir-source-mask__check.js) (source: request)

## Source comparison
- Addressed: the prose-only fixture (a function returning only the heredoc example) reports no `swallowed-errors` and exits 0; first scenario of acceptance.feature.
- Addressed: real-only input keeps its discarded error tuple and `rescue` findings at their original lines, and `elixir-env-in-lib` stays unaffected; second scenario.
- Addressed: mixed input with multibyte heredoc text, real clauses before and after heredocs in the same function, and the probe, cleanup and numeric exceptions; third scenario. Multibyte prose-only input with both heredoc delimiters; fourth scenario.
- Addressed: a hidden real violation fails a control (controls.json wrong implementations).
- Held: owner decisions on repeated code and reusable modules (D3); the owner decisions on AGENTS.md or GEMINI.md and hard limits are not touched by this change.
- Omitted: comments, fallbacks, options, documentation edits and any change to other checks.

## Tests
- Heredoc example clauses and `rescue` inside a real function are not findings and the prose-only fixture exits 0, also with multibyte text: first and fourth scenarios of acceptance.feature through `kogen-canon check` (scenario)
- Real discarded error tuple and `rescue` clauses stay findings at their original line, before and after a heredoc in one function, with the probe, cleanup and numeric exceptions and other checks unaffected: second and third scenarios (scenario)
- Regression at unit level: add a heredoc-example case, with a real violation after it, to `TestSwallowedErrors` in `elixir_extra_test.go` that fails on the unfixed code (regression)
- Kept behavior of the exceptions and other checks: the existing cases of `TestSwallowedErrors` and `TestElixirContextRegressions` pass unchanged (existing)
- none: the operation is a per-file text check and does not touch a data store or external service, so its work does not grow with the number of records

## Feasibility
- none
