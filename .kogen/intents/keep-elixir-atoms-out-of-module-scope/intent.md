# Keep Elixir atoms out of module scope

Slug: keep-elixir-atoms-out-of-module-scope
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/keep-elixir-atoms-out-of-module-scope/acceptance.feature
- features/steps/keep-elixir-atoms-out-of-module-scope__check.js

The `elixir-env-in-lib` check (`checkElixirEnv` in `elixir.go`, documented in `checks/elixir.md`) lets a module whose name ends in Config or Release read the environment and reports every other `System.get_env` or `Mix.env` line of `lib/**/*.ex` at its actual file and line. Today block accounting treats the words `end`, `do` and `fn` as block tokens even when they are a keyword key (`end: 10`), an atom literal (`:end`, `:do`, `:fn`) or a field name (`m.end`). Inside an `App.Config` module an `@bounds %{start: 0, end: 10}`, `@kind :end` or `def last(m), do: m.end` line closes the module early, so its valid read is wrongly reported; an `@kind :do` or `@kind :fn` line opens a block that is never closed, so a read after the module closes is missed.

After the change, keyword keys, atom literals and field names named `do`, `fn` or `end` take no part in block accounting, and the check reports exactly what the documented rule says, at the original file and line. Nested modules, real `do`, `fn` and `end` blocks and the Config and Release exemptions behave as before. Nothing is replaced or removed.

## Decisions
- A word `do`, `fn` or `end` that directly follows `:` (an atom literal) or `.` (a field name), or that is directly followed by `:` (a keyword key), opens or closes no block; a keyword key `do:` still ends a pending one-line `defmodule ... do:` head as before. (evidence: elixir.go; check_test.go) (source: request)
- A valid read inside `App.Config` stays clean with `end: 10`, `:end` or `m.end` between the module head and the read, and a read on a later line after the module closes is reported at its actual line when `:do` or `:fn` appears inside the module. (evidence: elixir.go; checks/elixir.md) (source: request)
- Nested modules, real blocks and exemptions are unchanged: the innermost enclosing module with a name decides, and a name ending in Config or Release is exempt. (evidence: elixir.go; checks/elixir.md) (source: request)
- No change to the exemptions or the rule policy, to the message, to `checks/elixir.md` or to the other users of block tokens; no comment, fallback or option is added. (evidence: elixir.go; checks/elixir.md; elixir_extra.go) (source: request)
- Coverage runs through the real built `kogen-canon check` command on fixture repositories; every new step sets `{ timeout: -1 }` and no child command gets a timeout. (evidence: features/steps/canon-elixir-ignore-documented-examples__check.js; .kogen/project.yaml) (source: request)

## Source comparison
- `@bounds %{start: 0, end: 10}`, `@kind :end` and `def last(m), do: m.end` between `defmodule App.Config do` and `def port, do: System.get_env("PORT")` leave no finding: addressed by the first scenario outline.
- `@kind :do` and `@kind :fn` in that module followed by a separate `Mix.env()` on line 5 after the module closes give exactly one finding, `lib/app.ex:5`: addressed by the second scenario outline.
- Nested module, do, fn and end behavior and exact file and line reporting: addressed by the third scenario.
- Exemptions and policy unchanged, `checks/elixir.md` unchanged, existing TestElixirChecks kept: nothing is edited there; the existing test keeps covering them.
- Not wanted (comments, fallbacks, options): nothing is added beyond the outcomes above.

## Tests
- Keyword keys, atom literals and field names named end, do or fn take no part in block accounting, for a valid read and for a later read: the scenario outlines of acceptance.feature, run against the built kogen-canon binary (scenario)
- Nested modules, real do, fn and end blocks and exact lines are preserved: the third scenario of acceptance.feature (scenario)
- The same cases at the function level: new cases in TestElixirChecks in check_test.go through checkElixirEnv (regression)
- Exemptions, comment and string masking and the existing findings are unchanged: the existing TestElixirChecks in check_test.go (existing)

## Feasibility
- none
