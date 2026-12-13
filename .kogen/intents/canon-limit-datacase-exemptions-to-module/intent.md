# Limit DataCase exemptions to their module

Slug: canon-limit-datacase-exemptions-to-module
Model: not applicable — the change makes one pure text check judge each module of a file on its own; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-limit-datacase-exemptions-to-module/acceptance.feature
- features/steps/canon-limit-datacase-exemptions-to-module__check.js

`kogen-canon check` missed a direct `Studio.Repo.start_link([])` in one test module when an unrelated sibling module in the same file used `Studio.DataCase`; the same module alone was reported. The `handwritten-test-db` check (`checkHandwrittenDB` in `handwritten_db.go`) now decides per module: a `use <Name>.DataCase` exempts only the calls inside the module that contains it. A listed call in any other module of the file is still reported at its real 1-based line of the file, whether the DataCase-using sibling appears before or after the offending module. Text in comments, strings and heredocs (such as a `@moduledoc` or a comment that names `use Studio.DataCase`) never exempts executable code. Code outside every `defmodule` block counts as one module of its own, so a file without a `defmodule` is judged as a whole as before.

Nothing else changes: a file is still reported once, at its first non-exempt call; the listing in `test/serial_reasons.txt`, the `test/support/` exclusion, the requirement of a `DataCase` module in the project, the call list, the output format and the exit codes stay as they are, and the "lifecycle" test-name exception of `per-test-db` still exempts only that test. No comments, fallbacks, options or documentation edits.

## Decisions
- `checkHandwrittenDB` assigns every `use ...DataCase` and every listed call to the innermost `defmodule` block that contains it (judged on the existing `handwrittenCode` mask with `moduleHead` and `blockEnd`) and reports the first call whose module holds no `use ...DataCase`; code outside any block is one shared owner. (decision: D1, round 1) (constraint: no comments, fallbacks or options in the code) (constraint: reuse the existing handwrittenCode, moduleHead and blockEnd; no new masking helper) (evidence: handwritten_db.go; elixir_extra.go; check.go) (assumption: one finding per file at its first non-exempt call stays, as the existing check does; a file with several offending modules is reported once; scratch run outside the checkout: the correct overlay passed all 4 scenarios, the unchanged tree failed 3 and each of the 4 wrong overlays failed its named step; not retained Kogen evidence) (source: request)
- Findings keep the original file and the real 1-based line of the whole file, the check name `handwritten-test-db` and the reason text, whichever order the modules appear in. (decision: D2, round 1) (constraint: finding text and exit conventions unchanged) (evidence: handwritten_db.go; check.go; check_test.go) (source: request)
- Documentation and comments naming a module cannot exempt executable code because module boundaries and `use` lines are read only from the masked code, in which comments, quoted strings, sigils and heredocs are blank. (decision: D3, round 1) (evidence: handwritten_db.go; elixir_extra.go) (source: request)
- The `test/serial_reasons.txt` listing, the `test/support/` exclusion and the "lifecycle" exception of `per-test-db` are kept and stay scoped to the listed file or the named test. (decision: D4, round 1) (evidence: check.go; elixir_extra.go; checks/elixir.md) (source: request)
- Reuse stays inside the codebase as existing functions rather than a new library, following the owner decisions that reusable modules come before extracting a library and that canon catches hand-written set-up; the owner decisions on no AGENTS.md or GEMINI.md and on no hard limits are not touched. (decision: D5, round 1) (evidence: README.md; handwritten_db.go) (source: request)

## Source comparison
- Addressed: a direct repo start reported at its real line with an unrelated DataCase sibling before it (first scenario) and after it (second scenario).
- Addressed: exemptions scoped to the intended module, with a `@moduledoc` and a comment naming `use Studio.DataCase` not exempting a real `Postgrex.start_link`, DataCase modules on both sides still exempt, a listed file exempt and a lifecycle test exempt only for itself (third scenario); fully exempt DataCase and listed modules produce no finding (fourth scenario).
- Addressed: offline Mix regressions for the failing, exempt and mixed fixtures: the four acceptance scenarios on `mix.exs` fixture repositories plus focused cases in `check_test.go`; no network or database is used.
- Held: owner decisions on repeated code and hand-written set-up, and on reusable modules before a library (D5).
- Omitted: comments, fallbacks, options, documentation edits and any change to other checks.

## Tests
- Per-module DataCase exemption and the real line with the sibling before and after the offender: add cases to `TestHandwrittenDBLiteralAndModuleBoundaries` in `check_test.go` that fail on the unfixed code (regression)
- Exempt, mixed and documented-module fixtures through `kogen-canon check`: the four scenarios of acceptance.feature (scenario)
- Kept behavior of listed files, `test/support/`, the nested manifest, comment and string masking and top-level code without a module: the existing cases of `TestHandwrittenTestDB` and `TestHandwrittenDBLiteralAndModuleBoundaries` pass unchanged (existing)
- Configured project checks remain passing: existing configured checks (existing)
- none: the check scans the files of one repository once, a repository scan necessarily reads every source file, so it has no data store or external service whose work could grow with the record count.

## Feasibility
- none
