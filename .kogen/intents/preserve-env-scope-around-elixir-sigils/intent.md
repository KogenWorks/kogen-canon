# Preserve env scope around Elixir sigils

Slug: preserve-env-scope-around-elixir-sigils
Model: not applicable — the change makes one pure text check read literal sigil content as non-code; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/preserve-env-scope-around-elixir-sigils/acceptance.feature
- features/steps/preserve-env-scope-around-elixir-sigils__check.js

`kogen-canon check` reports false `elixir-env-in-lib` findings for literal sigil content. A slash sigil such as `~r/end/` or `~r/a\/end/i` makes the word `end` close `App.Config` early, so a later `System.get_env("PORT")` is reported. A pipe sigil such as `~s|System.get_env("PORT")|` or `~S|Mix.env()|` in `App.Helper` is reported as environment access although it is literal text.

The existing Elixir environment check (`checkElixirEnv` in `elixir.go`, rule `elixir-env-in-lib`, message `environment access outside a Config or Release module`) now treats the literal content of `r`, `R`, `s` and `S` sigils delimited by slashes or pipes as non-code, including an escaped delimiter inside the literal. Finding line numbers are unchanged, the code that follows the closing delimiter is still read as code, and module and block scoping keep working as before. A call inside an interpolation (`#{...}`) of a lowercase `r` or `s` sigil is still real code and is still reported; the uppercase `R` and `S` sigils have no interpolation. No other check changes: the comment and string masking shared with the other Elixir checks stays as it is. No comment, fallback, option or setting is added.

## Decisions
- Only slash or pipe delimited `~r`, `~R`, `~s` and `~S` literals are non-code for this check; a backslash escapes the next character, so `~r/a\/end/i` is one literal. Positions are preserved by blanking the literal, and the characters after the closing delimiter, including regex modifiers and following code on the same line, are not masked. (decision: D1, round 1) (constraint: finding rule id, message, 1-based lines and the Config or Release exemption unchanged) (constraint: other Elixir checks keep their current source masking) (evidence: elixir.go; elixir_extra.go; elixir_env_scope_test.go) (assumption: a scratch run outside the checkout of one candidate implementation passed the package tests and gave the expected findings for every fixture of the three scenarios, and each of the 5 wrong overlays changed those findings; not retained Kogen evidence) (source: request)
- Interpolation inside a lowercase `~r` or `~s` sigil is code: `~s|#{Mix.env()}|` is reported, while `~S|#{Mix.env()}|` is literal and is not. (decision: D2, round 1) (constraint: a real call in interpolated code is never masked) (evidence: elixir.go) (source: request)
- Delimiters other than slash and pipe, other sigil letters and heredoc sigils keep their current behavior; only the forms the request names are added. (decision: D3, round 1) (evidence: elixir.go; elixir_extra.go) (source: request)
- The `App.Config` and `App.Helper` fixtures use five lines: module header, attribute, `def port, do: System.get_env("PORT")`, `end`, `Mix.env()`. In `App.Config` with `~r/end/`, `~r/a\/end/i`, `~s|end|`, `~r/\bend\b/` or `"end"` only line 5 is reported; in `App.Helper` with `~s|System.get_env("PORT")|`, `~S|Mix.env()|` or `~s|hello|` lines 3 and 5 are reported. Helper functions get no exemption: the Config and Release module suffix rule is unchanged. (decision: D4, round 1) (evidence: elixir.go; elixir_env_scope_test.go) (source: request)
- `TestElixirEnvBlockWords` stays green unchanged and `go test ./...` passes. The acceptance runs that one existing test by name because it exists before the change; it does not run the whole suite. (decision: D5, round 1) (constraint: acceptance step stays within the 120 s step limit) (evidence: elixir_env_scope_test.go; .kogen/project.yaml) (source: request)
- Every asynchronous acceptance step and hook declares `{ timeout: -1 }`; the child processes the step file spawns carry no deadline and no shared default timeout changes. The single step file is the only acceptance helper. (decision: D6, round 1) (constraint: no child deadlines) (evidence: features/steps/recognize-bracketed-exunit-async-options__check.js; .kogen/project.yaml) (source: request)
- Reuse stays inside the codebase and nothing beyond the requested outcomes is added, following the owner decisions that reusable modules come before a library, that no AGENTS.md or GEMINI.md exists and that Kogen has no hard limits on time, size or tries. (decision: D7, round 1) (evidence: README.md) (source: request)

## Source comparison
- Addressed: `~r/end/`, `~r/a\/end/i`, `~s|end|`, `~r/\bend\b/` and `"end"` in `App.Config` report only line 5 (first scenario).
- Addressed: `~s|System.get_env("PORT")|`, `~S|Mix.env()|` and `~s|hello|` in `App.Helper` report only lines 3 and 5 (second scenario).
- Addressed: a real call in interpolated code and real code after a closing delimiter are still reported, `~S` is not interpolated, and `TestElixirEnvBlockWords` stays green (third scenario).
- Addressed: package tests exercise `checkElixirEnv`; the helper is declared under Acceptance; `{timeout:-1}` on asynchronous steps and hooks.
- Omitted: comments, fallbacks, options, settings and changes to unrelated checks.

## Tests
- Literal slash and pipe sigil content is ignored including escaped delimiters; positions, following code, interpolated calls and the Helper and Config rules are kept: add `TestElixirEnvSigils` to `elixir_env_scope_test.go`, calling `checkElixirEnv` with the five-line fixtures (regression)
- The same fixtures through `kogen-canon check`: the three scenarios of acceptance.feature (scenario)
- Kept block-word and nested-block behavior: `TestElixirEnvBlockWords` and `TestElixirChecks` pass unchanged (existing)
- none: the check scans the files of one repository once and reads each source file, so it has no data store or external service whose work could grow with the record count.

## Feasibility
- none
