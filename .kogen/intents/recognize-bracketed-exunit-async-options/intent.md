# Recognize bracketed ExUnit async options

Slug: recognize-bracketed-exunit-async-options
Model: not applicable — the change makes one pure text check read one more spelling of an option list; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/recognize-bracketed-exunit-async-options/acceptance.feature
- features/steps/recognize-bracketed-exunit-async-options__check.js

`kogen-canon check` reported `exunit-serial-without-reason` on `use Studio.DataCase, [async: true]` because the async option it read included the closing bracket. The existing ExUnit serial check (`checkExUnit` in `elixir.go`) now treats an explicit outer keyword list that has a literal top-level `async: true` entry like bare `async: true`: `use Studio.DataCase, [async: true]`, `use ExUnit.Case, [tag: :slow, async: true ]` and `use ExUnit.Case, [async: true, tag: :fast]` are accepted.

Still reported, at the same rule id and 1-based line: `async: false`, no async entry, a dynamic value, `trueish` and `true && enabled` inside the list, and a nested `[tag: [async: true]]`, which is not a top-level declaration. Bare `async: true` and the multiline form stay accepted, files listed in `test/serial_reasons.txt` stay exempt, and the finding text and exit codes are unchanged. No configuration, option, comment, fallback or dependency is added.

## Decisions
- Only an outer `[...]` keyword list directly after the comma of the `use` line is read entry by entry, splitting on commas at bracket depth zero; the module is accepted only when one entry, trimmed, is exactly `async: true`. Other forms keep the existing bare-option reading. (decision: D1, round 1) (constraint: no comments, fallbacks or options in the code) (constraint: finding rule id, text, line number and exit codes unchanged) (evidence: elixir.go; check_test.go) (assumption: a scratch run outside the checkout of the correct overlay passed all 4 scenarios, the unchanged tree failed 2 of 4 and each of the 4 wrong overlays failed its named step; not retained Kogen evidence) (source: request)
- A nested list, such as `[tag: [async: true]]` or `[tag: [async: true, level: 1]]`, is not a top-level declaration and is reported. (decision: D2, round 1) (evidence: elixir.go) (source: request)
- Values `false`, absent, dynamic, `trueish` and `true && enabled` stay reported inside the list because the entry must equal the literal `async: true`. (decision: D3, round 1) (evidence: elixir.go; check_test.go) (source: request)
- Listed files stay exempt and the existing bare and multiline behaviors are kept. (decision: D4, round 1) (evidence: elixir.go; check_test.go) (source: request)
- Every asynchronous acceptance step and hook, including the one that returns a Promise, declares `{ timeout: -1 }`; the child processes it spawns carry no deadline and no shared default timeout is changed. The single step file is the only acceptance helper. (decision: D5, round 1) (constraint: no child deadlines; no shared default changes) (evidence: features/steps/canon-limit-datacase-exemptions-to-module__check.js; .kogen/project.yaml) (source: request)
- Reuse stays inside the codebase and nothing beyond the requested outcomes is added, following the owner decisions that reusable modules come before a library, that no AGENTS.md or GEMINI.md exists and that Kogen has no hard limits on time, size or tries. (decision: D6, round 1) (evidence: README.md) (source: request)

## Source comparison
- Addressed: `[async: true]`, `[tag: :slow, async: true ]` and `[async: true, tag: :fast]` accepted (first scenario).
- Addressed: bare, multiline and listed-file behavior kept, with rule id and line of an unlisted serial module (second scenario).
- Addressed: false, absent, dynamic, trueish and `true && enabled` still reported (third scenario); nested async not accepted (fourth scenario).
- Addressed: package regression tests through `checkExUnit` and the kept `TestElixirChecks`; helper declared under Acceptance; `{timeout:-1}` on asynchronous steps and hooks.
- Omitted: comments, fallbacks, options, configuration and dependencies.

## Tests
- Bracketed literal async true accepted; false, absent, dynamic, trueish, `true && enabled` and nested async reported; bare, multiline and listed behavior and line numbers kept: add these cases to `TestExUnitAsyncMustBeTrue` in `check_test.go`, calling `checkExUnit` (regression)
- The same fixtures through `kogen-canon check`: the four scenarios of acceptance.feature (scenario)
- Kept behavior of the check, including `TestElixirChecks`: existing tests pass unchanged (existing)
- none: the check scans the files of one repository once and reads every source file, so it has no data store or external service whose work could grow with the record count.

## Feasibility
- none
