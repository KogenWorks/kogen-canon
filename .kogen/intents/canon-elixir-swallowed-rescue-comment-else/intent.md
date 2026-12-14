# Fix Elixir swallowed-error rescue boundaries

Slug: canon-elixir-swallowed-rescue-comment-else
Model: not applicable — section recognition is local to one source scan with no persistent state or cross-run behavior
Acceptance:
- .kogen/intents/canon-elixir-swallowed-rescue-comment-else/acceptance.feature
- features/steps/canon-elixir-swallowed-rescue-comment-else__check.js

`checkSwallowed` at `elixir_extra.go:215-229` on the reported HEAD misses rescue headers with trailing comments and can count non-error wildcard clauses in a sibling `else` or `after` as swallowed errors. Correct recognition of these section boundaries without changing how clauses themselves qualify or which files the check scans. A nested section at a different block depth does not close the active rescue, and the existing behavior on `end` remains.

Acceptance builds `kogen-canon` with the repository's Go toolchain and runs `kogen-canon check <repo-dir>` on an isolated fixture containing `mix.exs` and `lib/b.ex`. The fixture is scanned as source, not executed. The steps check empty stderr, the exact ordered `swallowed-errors` findings and count on stdout, and the binary status: 1 for a finding in these fixtures and 0 for no findings. Use the existing configured checks and run `make check` before finishing.

## Decisions
- Recognize a rescue section header with or without a trailing # comment. Leave rescue mode on a sibling else or after header, with or without a trailing # comment, only at the same block depth. (decision: D1, round 1) (evidence: elixir_extra.go) (source: request)
- Keep reporting genuine swallowed clauses inside rescue and discarded error-tuple clauses outside rescue. Preserve existing probe, cleanup, numeric-default and heredoc behavior. (decision: D2, round 1) (evidence: elixir_extra.go; elixir_extra_test.go; checks/elixir.md) (source: request)
- Reusable modules inside a codebase come before extracting a library. (decision: D3, round 1) (evidence: elixir_extra.go) (source: request)
- No AGENTS.md or GEMINI.md files. (decision: D4, round 1) (evidence: README.md; .kogen/project.yaml) (source: request)
- No comments, no fallbacks, no options, nothing beyond the requested outcomes. Keep the existing check route and report format. (decision: D5, round 1) (evidence: check.go; main.go; .kogen/project.yaml; README.md; go.mod) (source: request)

## Source comparison
- Addressed: items 1 and 4 and the first HEAD reproduction map to D1, the commented-rescue scenario, and the unit regression below. The scenario uses the supplied `rescue # ignore` spelling of the required `rescue # comment` case.
- Addressed: items 2 and 4 and the second HEAD reproduction `try ... rescue e -> raise e else _ -> :ok end` map to D1 and the plain sibling `else` scenario. The required unit case `try ... rescue ... else _ -> :ok end` is covered below. The related scenarios cover non-error `_ -> ...` clauses after commented `else` and both `after` forms. The fixture uses `lib/b.ex` so the existing CLI source routing reaches it. The nested-sections scenario exercises the same-depth condition with deeper headers that leave the rescue active.
- Addressed: item 3 maps to D2 and the nested-sections scenario, whose expected report contains both a genuine rescue finding and a `{:error, _} -> ...` finding outside rescue. The existing unit coverage for other forms is retained.
- Superseded: the missed finding and false positive reported on HEAD are replaced by the corresponding exact success and finding reports in acceptance; routing, output format and existing exclusions are not replaced.
- Addressed: the two owner decisions are D3 and D4. Omitted per Not wanted: added code comments, fallback behavior, options and unrelated changes (D5). Comments in the Elixir fixtures are required test inputs, not production additions.

## Tests
- Commented rescue entry: `TestSwallowedRescueSections` in `elixir_extra_test.go` covers the missed finding through `checkSwallowed(path, source)` and asserts the exact finding and line (regression)
- Plain and commented sibling else and after exit: `TestSwallowedRescueSections` covers each form with no finding and covers nested headers that must not clear the active rescue (regression)
- Normal rescue findings and discarded error tuples outside rescue, existing exemptions and clearing at the block end: keep `TestSwallowedErrors` and `TestElixirContextRegressions` (existing)
- Changed boundaries, depth distinction and kept findings at the real command boundary: the six scenarios in `acceptance.feature` (scenario)

## Feasibility
- Go 1.27.2 was available, the configured runner variables resolved, and `TestSwallowedErrors` and `TestElixirContextRegressions` passed on the unchanged implementation (probe: exit 0, 7.6 s).
- The nested-sections scenario passed through the configured Cucumber runner and compiled checker (focused probe: exit 0, 6.2 s). The message-format probe confirmed one executed scenario, three authored steps and the registered hooks passing (exit 0, 6.0 s).
- Generated the bounded implementation overlays against the current source for the ordinary readiness controls (generation probe: exit 0, 0.1 s). The correct patch applied, and all seven wrong patches passed applicability checks on top (patch probe: exit 0, 0.1 s).
