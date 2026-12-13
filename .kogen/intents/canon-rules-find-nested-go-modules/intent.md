# Detect nested Go modules in rules

Slug: canon-rules-find-nested-go-modules
Model: not applicable — the stack lookup maps a directory tree to a fixed set of stacks; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-rules-find-nested-go-modules/acceptance.feature
- features/steps/canon-rules-find-nested-go-modules__rules.js

`kogen-canon check` finds Go modules in subfolders, but `kogen-canon rules <repo-dir> --phase build|review|doctor` detects Go only from a root `go.mod`, so a Go module under `cli/` yields empty output and a Mix root with `cli/go.mod` yields the Mix answer alone. After this change the stack lookup of `rules` selects Go when a `go.mod` exists at the root or in any subdirectory at any depth, so the rules, recipes and `Check:` lines of a nested Go module equal those of the same module at the root for the same phase. With a root `mix.exs` and a nested Go module both stacks are retained in the documented order and phase-specific output, and several Go modules never duplicate an entry. The lookup skips the directories `kogen-canon check` skips (`.git`, and `deps` and `_build` beside a `mix.exs`), so a manifest only there selects nothing. Root-only and no-stack repositories, file-name matching, `check`, rule content and phase execution are unchanged.

## Decisions
- Stack detection for Go walks the repository tree and reuses the existing `skipScanDirectory` of `check` for exclusions, so `rules` and `check` skip the same directories and no second exclusion list exists. (constraint: no comments, no fallbacks, no options) (evidence: rules.go; check.go; scan_directories.go) (source: request)
- The search has no depth or size limit: a `go.mod` at any depth outside the skipped directories selects Go. (constraint: no hard limits) (evidence: check.go) (source: request)
- Several Go modules never duplicate entries: a stack is selected once, so the answer equals the answer for a single Go module at the root. (evidence: rules.go) (source: request)
- Only Go detection changes. Elixir detection by a root `mix.exs`, Phoenix detection by `{:phoenix,` in it and static-site detection by a root `package.json` stay as documented in the README. (evidence: README.md; rules.go) (assumption: the user confirms that a nested `mix.exs` or `package.json` stays outside the requested change) (source: request)
- A walk error is not reported: `rules` keeps its present behavior of printing nothing for stacks it cannot detect and exiting 0. (evidence: rules.go) (assumption: the user confirms that an unreadable directory ends the Go search without an error message) (source: request)
- Go stack detection in rules walks the repository tree and reuses check's skipScanDirectory for exclusions. (decision: D1, round 1) (constraint: no comments, no fallbacks, no options) (evidence: rules.go; check.go; scan_directories.go) (source: request)
- No depth or size limit on the Go search. (decision: D2, round 1) (constraint: no hard limits) (evidence: check.go) (source: request)
- Several Go modules never duplicate entries; the stack is selected once. (decision: D3, round 1) (evidence: rules.go) (source: request)
- Only Go detection changes; Elixir, Phoenix and static-site detection stay root-only. (decision: D4, round 1) (evidence: README.md; rules.go) (assumption: User confirms nested mix.exs or package.json are outside the requested change.) (source: request)
- Walk errors are not reported; rules keeps printing nothing and exiting 0 for undetected stacks. (decision: D5, round 1) (evidence: rules.go) (assumption: User confirms an unreadable directory ends the Go search silently.) (source: request)

## Source comparison
- Addressed: Go module under `cli/` or deeper selects the same rules, recipes and `Check:` lines as at the root in build, review and doctor; root `mix.exs` plus nested Go keeps both stacks in the documented order; several Go modules do not duplicate entries; `.git`, Mix `deps` and `_build` copies do not activate Go; a repository whose only manifest is excluded has no stack; verification with isolated fixtures through the actual `rules` and `check` commands.
- Omitted: any change of file-name matching, `check` behavior, rule content, `INDEX.tsv`, Elixir or static-site detection, and Kogen's phase execution.
- Superseded: the root-only Go lookup of `detectStacks` in `rules.go`; no alias or second lookup remains.

## Tests
- A nested Go module selects the same answer as at the root in every phase, including deeper than `cli/`, with the same `Check:` lines `check` counts: scenarios in acceptance.feature running the built `kogen-canon rules` and `kogen-canon check` against a control repository (scenario)
- Root `mix.exs` plus a nested Go module keeps both stacks, Go before Elixir, and several Go modules select each entry once: scenarios in acceptance.feature (scenario)
- Manifests only in `.git` or in Mix `deps` and `_build` copies select no Go rules, and a repository with only such a manifest prints nothing: scenarios in acceptance.feature (scenario)
- Root-only Go, Mix, mixed and no-stack answers stay unchanged: existing `TestRulesPhases` and `TestRulesCheckOrder` of `rules_test.go` (existing)
- none: the lookup returns a fixed set of stacks and prints a fixed catalogue; no data store or external service is called per file, so work against such stores cannot grow with the number of repository files

## Feasibility
- none
