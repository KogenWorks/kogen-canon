# Check repositories through a root symlink

Slug: canon-check-through-repository-root-link
Model: not applicable — the check command maps one directory tree to findings and summaries; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-check-through-repository-root-link/acceptance.feature
- features/steps/canon-check-through-repository-root-link__check.js

`kogen-canon check <repo-dir>` returns a false clean result when `<repo-dir>` is a symlink to a repository, because the scan does not enter the link. After this change a symlink to a repository produces the same findings, summary counts, order, repository-relative paths and exit status as the physical path, and a clean linked repository exits 0 with the same applicable zero-count summaries as the clean physical one. This covers a mixed layout (root `mix.exs` with a nested Go module `cli/go.mod`) with a fixed sleep and a duplicate code block pair together. Only the root the caller supplies is resolved: interior symlinked files and directories are not followed, so a file outside the repository reached only through an interior link never becomes a finding, and the normal exclusions (`.git`, and `deps` and `_build` beside a `mix.exs`) stay. The change stays in the standalone check command; rule selection and content, checking policy, Doctor integration and Kogen phase execution are unchanged. The new acceptance driver disables the Cucumber timeout on every step registration and hook and adds no deadline of any kind; the existing acceptance drivers are not touched.

## Decisions
- A symlink given as the repository directory of `check` gives the same findings, summary counts, order, repository-relative paths and exit status as the physical path, including a clean linked root that exits 0 with the same zero-count summaries. (constraint: no comments, no fallbacks, no options) (evidence: check.go; duplicate_blocks.go; main.go) (source: request)
- The root is resolved once at the start of the repository check with `filepath.EvalSymlinks`, the way the rules command already resolves its root, so findings, the duplicate-block scan and relative paths all use the real directory. (evidence: rules.go; rules_test.go; check.go) (source: request)
- Only the caller's root is resolved: the scan of `check` and the duplicate-block scan skip every interior symlink entry, file or directory, so an outside sentinel reachable only through an interior link is never a finding. (constraint: do not traverse interior symlinked files or directories) (evidence: check.go; duplicate_blocks.go) (assumption: the user confirms that skipping interior symlinked files, which the scan read through before, is the intended meaning of not traversing them, for the physical path as well as the linked one) (source: request)
- The normal exclusions stay as `skipScanDirectory` defines them: `.git`, and `deps` and `_build` beside a `mix.exs`. (evidence: scan_directories.go) (source: request)
- Rule selection and content, `rules`, checking policy, Doctor integration and Kogen phase execution do not change; the change stays in the standalone check command. (evidence: rules.go; main.go) (source: request)
- The new acceptance driver `features/steps/canon-check-through-repository-root-link__check.js` passes `{timeout: -1}` on every step registration and hook (Given, When, Then and After), and uses no scenario deadline, child process timeout, kill timer, command or wrapper deadline or capped retry in fixture preparation, execution or teardown; completion or an actual failure decides the result. Existing acceptance drivers stay unchanged. (constraint: no hard limits; factory-orders-current r94 §10) (evidence: features/steps/canon-rules-find-nested-go-modules__rules.js) (source: request)
- A symlink given as the repository directory of check gives the same findings, summary counts, order, repository-relative paths and exit status as the physical path, including a clean linked root. (decision: D1, round 1) (constraint: no comments, no fallbacks, no options) (evidence: check.go; duplicate_blocks.go; main.go) (source: request)
- Resolve the root once at the start of checkRepository with filepath.EvalSymlinks, as rules already does. (decision: D2, round 1) (evidence: rules.go; rules_test.go; check.go) (source: request)
- Only the caller's root is resolved: both walks skip every interior symlink entry. (decision: D3, round 1) (evidence: check.go; duplicate_blocks.go) (assumption: The user must confirm that skipping interior symlinked files, previously read through, is the intended meaning of not traversing them.) (source: request)
- Normal exclusions stay as skipScanDirectory defines them. (decision: D4, round 1) (evidence: scan_directories.go) (source: request)
- Rules, checking policy, Doctor integration and phase execution unchanged. (decision: D5, round 1) (evidence: rules.go; main.go) (source: request)
- New driver passes {timeout: -1} on every step registration and hook and uses no deadlines of any kind. (decision: D6, round 1) (constraint: no hard limits) (evidence: features/steps/canon-rules-find-nested-go-modules__rules.js) (source: request)

## Source comparison
- Addressed: symlink root equals physical root for the mixed layout with a nested Go module, fixed sleep and duplicate pair (exit 1, same findings, order, paths and summaries); clean linked root exits 0 with the same zero-count summaries; interior symlinked files and directories are not followed so an outside sentinel is never a finding; `.git`, `deps` and `_build` exclusions stay; isolated offline command checks of the built `kogen-canon check` in both modes (physical and linked); the new driver disables the Cucumber timeout on every registration and hook with no other deadline.
- Omitted: any change of rule selection or content, `rules`, checking policy, Doctor integration, Kogen phase execution, existing acceptance drivers, options, comments or fallbacks.
- Superseded: the scan that treated a symlinked root as a single non-directory entry and read interior symlinked files; no second path remains.

## Tests
- A symlink to a mixed repository reports the same findings, order, paths, summaries and exit status as its directory: scenario in acceptance.feature running the built `kogen-canon check` on the directory and on a link (scenario)
- A clean linked repository exits 0 with the same zero-count summaries as the clean directory: scenario in acceptance.feature (scenario)
- Interior symlinked files and directories to an outside sentinel are not findings and `.git`, `deps` and `_build` stay excluded, through the directory and through a link: scenario in acceptance.feature (scenario)
- A symlink to a repository gives the same findings and summaries as the directory through `run`: a regression test `TestCheckSymlinkRepository` in check_test.go, in the style of `TestRulesSymlinkRepository` in rules_test.go (regression)
- Existing check behavior for physical roots stays unchanged: existing tests of `check_test.go`, `go_checks_test.go` and `duplicate_blocks_test.go` (existing)
- none: the command scans one repository tree and prints findings and summaries; it calls no data store or external service per file, so work against such stores cannot grow with the number of files

## Feasibility
- none
