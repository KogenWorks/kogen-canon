# Ignore documented examples in Elixir checks

Slug: canon-elixir-ignore-documented-examples
Model: not applicable — the change makes two pure text checks read executable code only; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-elixir-ignore-documented-examples/acceptance.feature
- features/steps/canon-elixir-ignore-documented-examples__check.js

`kogen-canon check` rejected a clean Mix repository. A comment containing `System.get_env("EXAMPLE")` and a moduledoc mentioning `Mix.env()` produced `elixir-env-in-lib` findings, and a heredoc example of `use ExUnit.Case` inside an async test module produced a false `exunit-serial-without-reason` finding. The two checks, `checkExUnit` and `checkElixirEnv` in `elixir.go`, report only executable code: text inside comments, quoted strings and heredocs is never a finding. A clean Mix repository holding all three examples passes `kogen-canon check` with no findings and exit code 0.

Real `System.get_env` and `Mix.env` calls stay `elixir-env-in-lib` findings at the original file and line, including a real call that has a trailing comment on its line. A real unlisted serial `use ...Case` stays an `exunit-serial-without-reason` finding at the original file and line, including one after a heredoc example and one with a trailing comment. Multiline async declarations (`use ExUnit.Case,` continued on the next line with `async: true`), the Config and Release module exceptions of `elixir-env-in-lib`, and the serial modules listed in `test/serial_reasons.txt` behave as before. Nothing else changes: no comments in the code, no fallbacks, no options, no documentation edits.

## Decisions
- `checkExUnit` and `checkElixirEnv` decide from the existing `codeOnly` mask of the source, which blanks comments, quoted strings and heredocs while keeping every byte offset and newline, so original file lines and the scope tracking stay intact. (constraint: reuse the existing codeOnly; no new masking helper) (constraint: no comments, fallbacks or options in the code) (evidence: elixir.go; elixir_extra.go; check.go) }" is quoted text under codeOnly and so is no longer reported; the request names only comments, moduledocs and heredocs) (assumption: a call inside string interpolation such as "#{Mix.env() (source: request)
- Findings keep the original file and 1-based line of the unmasked source, and the rule names and messages stay as they are. (constraint: rule names exunit-serial-without-reason and elixir-env-in-lib keep their messages) (evidence: elixir.go; check.go; check_test.go) (source: request)
- Multiline async declarations, the Config and Release exceptions and the listed serial reasons of `test/serial_reasons.txt` are kept as they are; the existing `TestElixirChecks` and `TestExUnitAsyncMustBeTrue` keep passing. (evidence: elixir.go; check.go; check_test.go) (source: request)
- Reuse stays inside the codebase as the existing `codeOnly` function rather than a new library, following the owner decisions that reusable modules come before extracting a library and that canon catches repeated code. (evidence: README.md; elixir_extra.go) (source: request)
- checkExUnit and checkElixirEnv decide from the existing codeOnly mask of the source (comments, quoted strings and heredocs blanked, offsets and newlines kept) so original lines and scope tracking stay intact (decision: D1, round 1) (constraint: reuse existing codeOnly; no new masking helper) (constraint: no comments, fallbacks or options in the code) (evidence: elixir.go; elixir_extra.go; check.go) (assumption: a call inside string interpolation such as "#{Mix.env()}" is quoted text under codeOnly and is no longer reported; scratch run outside the checkout showed the correct overlay passing all three scenarios, the unchanged tree failing them, and each wrong overlay failing, not retained by Kogen) (source: request)
- Findings keep the original file and 1-based line, rule names and messages unchanged (decision: D2, round 1) (constraint: rule names and messages keep their text) (evidence: elixir.go; check.go; check_test.go) (source: request)
- Multiline async declarations, Config and Release exceptions and listed serial reasons are kept; existing TestElixirChecks and TestExUnitAsyncMustBeTrue keep passing (decision: D3, round 1) (evidence: elixir.go; check.go; check_test.go) (source: request)
- Reuse stays inside the codebase as the existing codeOnly function, no new library (decision: D4, round 1) (evidence: README.md; elixir_extra.go) (source: request)

## Source comparison
- Addressed: the clean Mix fixture with a comment `System.get_env("EXAMPLE")`, a moduledoc mentioning `Mix.env()` and a heredoc example of `use ExUnit.Case` in an async module passes `kogen-canon check`; first scenario of acceptance.feature.
- Addressed: real environment calls and an unlisted serial case in executable code stay findings at the original file and line, including a real call beside a trailing comment; second and third scenarios.
- Addressed: regression coverage of both controls, and preserved multiline async declarations, Config and Release exceptions and listed serial reasons; scenarios plus Go regression tests.
- Held: owner decisions on repeated code and reusable modules (D4); the other owner decisions in the request (no AGENTS.md or GEMINI.md, no hard limits) are not touched by this change.
- Omitted: comments, fallbacks, options, documentation edits, and any change to other checks.

## Tests
- Documented examples in comments, strings and heredocs are not findings, and the clean fixture exits 0: first scenario of acceptance.feature through `kogen-canon check` (scenario)
- Real environment calls stay findings at their original line, also beside a trailing comment, and Config and Release modules stay exempt: second scenario of acceptance.feature (scenario)
- Unlisted serial modules stay findings after a heredoc example and beside a trailing comment, while async, multiline async and listed modules pass: third scenario of acceptance.feature (scenario)
- Regression of both controls at unit level: add cases to `TestElixirChecks` and `TestExUnitAsyncMustBeTrue` in `check_test.go` that fail on the unfixed code (regression)
- Kept behavior of the Config and Release exceptions and of the listed reasons: the existing cases of `TestElixirChecks` in `check_test.go` pass unchanged (existing)
- none: the operation is a per-file text check and does not touch a data store or external service, so its work does not grow with the number of records

## Feasibility
- none
