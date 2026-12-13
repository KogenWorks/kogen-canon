# Skip private Kogen runtime files in scans

Slug: skip-private-kogen-run-copies
Model: not applicable — the change decides which one directory a stateless scan skips; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/skip-private-kogen-run-copies/acceptance.feature
- features/steps/skip-private-kogen-run-copies__check.js

`kogen-canon check <repo-dir>` and `kogen-canon rules <repo-dir> --phase build|review|doctor` no longer read the private directory `.kogen/local` directly under the scanned repository root. Files below it contribute neither diagnostics (including `duplicate-code-block` pairs and per-file check findings) nor module or stack detection (`go.mod`, `mix.exs`, Phoenix) to either command, so both commands agree about the repository they scan. Reported case: a Go module with an invoice function and `.kogen/local/` in `.gitignore` passes `check`; the same file copied to `.kogen/local/runs/sample/copy.go` must not change that result. A real duplicate in ordinary project source still fails, and similarly named directories stay visible: versioned `.kogen` inputs such as `.kogen/intents/...` and `.kogen/runs/...`, a sibling such as `.kogen/localized`, and a `.kogen/local` that is not directly under the scanned root (for example `nested/.kogen/local`). The existing exclusions of `.git` and of a Mix root's own `deps` and `_build` are preserved. Every asynchronous Cucumber step or hook of this Intent's step file explicitly uses `{timeout: -1}`, including its teardown hook, and no new deadline is added. The code carries no comments, no fallbacks, no options and nothing beyond these outcomes.

## Decisions
- The directory `.kogen/local` directly under the scanned repository root is skipped by the per-file walk and the duplicate-code-block walk of `check` and by the stack lookup of `rules`, whether or not `.gitignore` lists it; the three walks use the one shared skip predicate they already use for `.git` and Mix directories, which receives the scanned root so it can recognize that single path. (constraint: no comments, fallbacks or options in the code) (evidence: scan_directories.go; check.go; duplicate_blocks.go; rules.go; .gitignore) (assumption: A `.kogen/local` directly under the root is skipped even when no `.gitignore` entry exists, because Kogen defines it as local never-committed state; `.gitignore` is not read) (source: request)
- Only the path `<root>/.kogen/local` is skipped. Directories merely named like it (`.kogen/localized`, `nested/.kogen/local`, `.kogen/intents`, `.kogen/runs`) are still scanned and still detect modules and stacks. (decision: D2, round 1) (constraint: no blanket exclusion of directories only named like .kogen or local) (evidence: scan_directories.go; .gitignore) (assumption: A nested project's own `.kogen/local` below a subfolder is not treated as private, because the request names only the project root) (source: request)
- A real duplicate in ordinary project source still makes `check` exit 1 with its `duplicate-code-block` findings, even when a private copy of the same file exists. (decision: D3, round 1) (constraint: no weakening of existing checks) (evidence: duplicate_blocks.go; check.go) (source: request)
- The existing skipping of `.git` and of a Mix root's own `deps` and `_build` is unchanged. Their existing acceptance and Go tests continue to apply, and one new scenario also proves them beside the private directory. (decision: D4, round 1) (constraint: nothing beyond the requested outcomes) (evidence: scan_directories.go; check_test.go; duplicate_blocks_test.go) (source: request)
- The acceptance runs the real `kogen-canon check` and `kogen-canon rules` commands on isolated offline fixtures written by the step file and compares exact standard output and emptiness of the rules answers; the rules stack lookup is compared through whether the answer is empty or not, never through invented literals. (decision: D5, round 1) (evidence: features/steps/canon-check-through-repository-root-link__check.js; main.go; rules.go) (assumption: In a scratch copy outside the checkout the correct overlay passed all five scenarios, the unchanged tree failed all five, and each of seven wrong overlays failed at its named step; this is not retained Kogen evidence) (source: request)
- Every step definition and hook of the new step file passes `{timeout: -1}` and the commands it runs carry no timeout option; no other deadline is added. (decision: D6, round 1) (constraint: no new deadlines or weakening checks) (evidence: features/steps/canon-check-through-repository-root-link__check.js) (source: request)
- Owner decisions held: reusable modules come before a library, no AGENTS.md or GEMINI.md, no hard limits on time, size or tries; this change adds no file, limit, option or library of those kinds. (decision: D7, round 1) (evidence: README.md) (source: request)
- Skip exactly <root>/.kogen/local in the per-file walk, the duplicate walk and the rules stack lookup through the existing shared predicate, which receives the scanned root (decision: D1, round 1) (constraint: no comments, fallbacks or options) (evidence: scan_directories.go; check.go; duplicate_blocks.go; rules.go) (assumption: Skipped whether or not .gitignore lists it; nested .kogen/local is not treated as private. Scratch probes ran outside the checkout and are not Kogen evidence.) (source: request)

## Source comparison
- Addressed: private `.kogen/local` runtime files contribute no diagnostics and no module or stack detection, in `check` and in `rules` (D1; scenarios 1 and 2).
- Addressed: a real duplicate still fails; similarly named directories and versioned `.kogen` inputs stay visible (D2, D3; scenarios 3 and 4).
- Addressed: `.git` and Mix `deps` and `_build` exclusions preserved (D4; scenario 5 and the existing intents).
- Addressed: positive and negative controls through the actual CLI (D5).
- Addressed: asynchronous steps and hooks use `{timeout: -1}` with no new deadline (D6).
- Omitted: comments, fallbacks, options and anything beyond the outcomes above, as the request states.

## Tests
- The private `.kogen/local` copy and its per-file findings are not reported by `check`: scenario 1 in acceptance.feature through `kogen-canon check` (scenario)
- Private `.kogen/local` manifests select no stack in `check` or in `rules` for build, review and doctor: scenario 2 (scenario)
- A versioned `.kogen` manifest is still detected beside a private manifest: scenario 3 (scenario)
- A real duplicate and similarly named directories (`.kogen/intents`, `.kogen/localized`, `nested/.kogen/local`) stay reported: scenario 4 (scenario)
- `.git` and Mix `deps` and `_build` copies stay excluded beside the private directory: scenario 5 (scenario)
- Other per-file, duplicate and rules behavior stays: the remaining tests of `check_test.go`, `check_symlink_test.go`, `duplicate_blocks_test.go` and `rules_test.go` (existing)
- none: the scan visits each file once and calls no data store or external service, and the change only removes one directory from the scan, so the work cannot grow with the record count beyond the existing scan

## Feasibility
- none
