# Detect nested Mix apps in rules

Slug: canon-rules-find-nested-mix-apps
Model: not applicable — the stack lookup maps a directory tree to a fixed set of stacks; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-rules-find-nested-mix-apps/acceptance.feature
- features/steps/canon-rules-find-nested-mix-apps__rules.js

`kogen-canon check` finds nested Mix apps, but `kogen-canon rules <repo-dir> --phase build|review|doctor` reads only a root `mix.exs`, so a Mix or Phoenix app under a subfolder such as `apps/demo` or `web` yields empty output, and a repository with `cli/go.mod` and `web/mix.exs` yields the Go answer alone. After this change the stack lookup of `rules` selects Elixir when a `mix.exs` exists at the root or in any subdirectory at any depth, and Phoenix when any such `mix.exs` contains `{:phoenix,`, so the rules, recipes and `Check:` lines of a nested Mix app equal those of the same manifest at the root for the same phase. A plain Mix app gets Elixir; a Phoenix dependency adds Phoenix and retains Elixir. Go and Mix manifests are all discovered regardless of traversal order, including a Phoenix app declared after a plain Mix app, and every applicable entry is listed once even with several manifests, in the documented order. The lookup keeps the directories `kogen-canon check` skips (`.git`, and `deps` and `_build` beside a `mix.exs`), respects a linked repository root and follows no link inside the repository into another tree. Root-only, no-stack, Go and root `package.json` behavior, file-name matching, `check`, rule content, Doctor and Kogen phase execution are unchanged. Only the repository stack lookup in `rules.go` changes.

## Decisions
- One walk of the repository tree finds every `go.mod` and every `mix.exs` and no longer ends at the first manifest, so Go, Elixir and Phoenix are all found whatever the traversal order. The walk keeps resolving a linked repository root, reuses `skipScanDirectory` of `check` for exclusions and does not follow links inside the tree; the separate root-only `mix.exs` read is removed. (decision: D1, round 1) (constraint: no comments, no fallbacks, no options) (evidence: rules.go; check.go; scan_directories.go; check_symlink_test.go) (source: request)
- Phoenix is selected when any discovered `mix.exs` contains `{:phoenix,`, and Elixir is retained with it; the stack is a set, so each applicable entry is listed once even with several manifests, in the documented order go, phoenix, elixir, static-site, any. (decision: D2, round 1) (constraint: each applicable entry is listed once even with multiple manifests) (evidence: rules.go; README.md) (source: request)
- No depth or size limit on the search. (decision: D3, round 1) (constraint: no hard limits) (evidence: check.go) (source: request)
- Static-site detection stays a root `package.json` only, and a nested `package.json` alone selects nothing. (decision: D4, round 1) (evidence: README.md; rules.go) (source: request)
- A walk error is not reported: `rules` keeps printing nothing for stacks it cannot detect and exiting 0. (decision: D5, round 1) (evidence: rules.go) (assumption: the user confirms that an unreadable directory ends the search without an error message) (source: request)
- The acceptance driver sets `{timeout: -1}` individually on every new step and hook registration, including its after hooks, and sets no command, child-process or wrapper deadline, kill timer or capped retry. (decision: D6, round 1) (constraint: no hard limits) (evidence: features/steps/canon-rules-find-nested-go-modules__rules.js) (source: request)

## Source comparison
- Addressed: nested plain Mix and nested Phoenix apps select the same rules, recipes and `Check:` lines as the same manifest at the root in build, review and doctor; `cli/go.mod` with `web/mix.exs` keeps both stacks in either traversal order, including a Phoenix app declared after a plain Mix app; entries are listed once with several manifests; `.git` and Mix `deps` and `_build` copies select nothing; a linked repository root works and a link inside the repository is not followed; verification with isolated offline fixtures through the actual `rules` and `check` commands; the new driver sets `{timeout: -1}` on every step and hook registration and has no deadlines.
- Omitted: any change of file-name matching, `check` behavior, rule content, `INDEX.tsv`, static-site detection, Doctor and Kogen phase execution, and edits to existing tracked files other than the repository stack lookup in `rules.go`.
- Superseded: the root-only `mix.exs` read and the early end of the search at the first `go.mod` in `detectStacks` of `rules.go`; no alias or second lookup remains.

## Tests
- A nested plain Mix app and a nested Phoenix app select the same answer as the same manifest at the root in every phase, with the same `Check:` lines `check` counts: scenarios in acceptance.feature running the built `kogen-canon rules` and `kogen-canon check` against a control repository (scenario)
- `cli/go.mod` with `web/mix.exs` keeps both stacks in either traversal order, a later Phoenix app is found, and each entry is listed once with several manifests: scenarios in acceptance.feature (scenario)
- Manifests only in `.git` or in Mix `deps` and `_build` copies select nothing, and a nested `package.json` alone leaves no stack: scenarios in acceptance.feature (scenario)
- A link to the repository root is respected and a link inside the repository to another tree is not followed: scenarios in acceptance.feature (scenario)
- A root `package.json` with a nested Phoenix app keeps static-site, Phoenix and Elixir: scenario in acceptance.feature (scenario)
- Root-only Go, Mix, mixed and no-stack answers stay unchanged: existing `TestRulesPhases` and `TestRulesCheckOrder` of `rules_test.go` (existing)
- none: the lookup returns a fixed set of stacks and prints a fixed catalogue; no data store or external service is called per file, so work against such stores cannot grow with the number of repository files

## Feasibility
- none
