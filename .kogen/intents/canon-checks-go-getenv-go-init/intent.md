# Report Go environment and init problems

Slug: canon-checks-go-getenv-go-init
Model: not applicable — checks inspect a repository without meaningful persistent state
Acceptance:
- .kogen/intents/canon-checks-go-getenv-go-init/acceptance.feature
- features/steps/canon-checks-go-getenv-go-init__check.js

Add two Go coded checks to `kogen-canon check`, alongside the existing coded checks. `go-getenv` reports `os.Getenv` or `os.LookupEnv` in operation handlers and repeated backend selection, and production code honouring a test-only variable; config adapters, release entry points and isolated harnesses are allowed. `go-init` reports init functions in library packages with import side effects or global hooks, not subprocess-only fixtures or read-only table setup. Report each finding as `<check> <file>:<line> <reason>` with a source-relative file and a nonempty reason, retain the command's existing per-check counts and exit conventions, and add each check to `INDEX.tsv` and `checks/go.md`. Register the real-problem counts 19 and 8 for the existing rules-command check listings. Do not remove or weaken existing checks.

## Decisions
- Run the new checks with the other coded checks and preserve the existing findings and count output conventions. (decision: D1, round 1) (evidence: check.go; main.go; check_test.go) (source: request)
- Record the two check counts in the existing embedded check metadata so the rules command includes them with other Go checks. (decision: D2, round 1) (evidence: README.md; rules/checks.tsv) (source: request)

## Source comparison
- Addressed: the request's `go-getenv` and `go-init` categories, exceptions, output, exit statuses, index and Go check documentation are specified above and exercised in acceptance.feature. The record's counts 19 and 8 are reflected in the contract and check metadata.
- Addressed: existing coded checks remain active, and their count lines remain part of the command output, as in main.go and check_test.go; the requested clean output means no findings, not removal of existing zero-count summaries.
- Omitted: no additional settings, fallback check routes, or unrelated canon changes are requested.

## Tests
- Environment reads in operation handlers and backend selection and production test-only switches versus allowed configuration, release and harness reads: focused checks of findings and exclusions (unit)
- Library init import side effects and global hooks versus subprocess fixtures and read-only table setup: focused checks of findings and exclusions (unit)
- Both checks run with existing coded checks and report exact finding locations and exit statuses through the CLI, including a clean fixture: executable fixture scenarios (scenario)
- Check catalog and Go documentation name each new check and real counts appear in rules output: catalog and command scenarios (integration)
- Configured project checks remain passing: existing configured checks (existing)
- none: repository scanning necessarily reads source files, so file-system work cannot remain bounded independently of the number of source files.

## Feasibility
- none
