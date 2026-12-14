# Recognize Kogen modules with go.mod comments

Slug: canon-gomod-inline-comment-provider
Model: not applicable — the check classifies one `go.mod` line and scans files once; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-gomod-inline-comment-provider/acceptance.feature
- features/steps/canon-gomod-inline-comment-provider__check.js

`isKogenComponent` (direct_provider.go) reads the `module` line of `go.mod` with `strings.Fields` and does not strip a `//` comment attached to the module path, so `kogen-canon check` does not recognize a Go Kogen component whose `go.mod` has `module github.com/KogenWorks/kogen-doctor//note` and skips the `go-direct-provider-api` scan of its production files. Reproduced on commit `2cee9bfe`: that `go.mod` with a `main.go` containing `const u = "https://api.openai.com/v1"` printed `go-direct-provider-api: 0` and exited 0.

After this change `isKogenComponent` strips a `//` comment from a `module` line before it resolves the component name, for an unquoted module path (`module github.com/KogenWorks/kogen-doctor//note`) and for a quoted module path (`module "github.com/KogenWorks/kogen-doctor"//note`). A Go Kogen component with such a line gets its production `.go` files scanned and its provider lines reported with the existing finding format, so `kogen-canon check <dir>` exits 1. `kogen-executor` with an attached comment stays exempt (exit 0, no findings), and a non-Kogen module with an attached comment is still not reported. Everything else stays as it is: Go classification without comments, Rust classification, the other checks and the printed count lines. Nothing is added to documentation, `.kogen/project.yaml`, options or settings.

## Decisions
- A `module` line is cut at its first `//` before it is split into fields, so the component name is resolved from the text before the comment, for both unquoted and quoted module paths; the existing versioned-name, quote and `kogen-executor` rules apply unchanged to the result. (constraint: no comments, options or fallbacks) (evidence: direct_provider.go; check.go; check_test.go) (source: request)
- Automated Go tests are a new table-driven `TestGoModInlineComment` in `gomod_comment_test.go` using the existing `fixture` helper of `check_test.go`; it covers unquoted and quoted Kogen modules, unquoted and quoted `kogen-executor`, and a non-Kogen module, each with an attached `//` comment. Acceptance runs the real built `kogen-canon check` on synthetic repositories whose files only contain literal text, so no provider is contacted and no credential is read. (evidence: check_test.go; README.md; .kogen/project.yaml) (source: request)
- Every configured check keeps passing unchanged: format, compile, vet and go-test run by `make check`. (evidence: .kogen/project.yaml; Makefile) (source: request)
- A module line is cut at its first // before field splitting in isKogenComponent, covering unquoted and quoted module paths; existing versioned-name, quote and kogen-executor rules apply to the result. (decision: D1, round 1) (constraint: no comments, options or fallbacks) (evidence: direct_provider.go; check.go; check_test.go) (assumption: Scratch verification of the overlays could not run (disk quota in the scratch copy); correctness rests on reading direct_provider.go and check.go and on Kogen's readiness runs.) (source: request)
- Automated Go tests are a table-driven TestGoModInlineComment in gomod_comment_test.go using the existing fixture helper; acceptance runs the built kogen-canon check on synthetic repositories. (decision: D2, round 1) (evidence: check_test.go; README.md; .kogen/project.yaml) (source: request)
- Every configured check (format, compile, vet, go-test) keeps passing unchanged. (decision: D3, round 1) (evidence: .kogen/project.yaml; Makefile) (source: request)

## Source comparison
- Addressed: `isKogenComponent` strips an attached `//` comment from `module` lines, unquoted and quoted; acceptance covers `module github.com/KogenWorks/kogen-doctor//note` and `module "github.com/KogenWorks/kogen-doctor"//note` with `main.go` containing `const u = "https://api.openai.com/v1"`, expecting the provider line reported and exit 1.
- Addressed: `kogen-executor` with an attached comment (unquoted and quoted) stays exempt, and a non-Kogen module with an attached comment is not reported; both expect no findings and exit 0.
- Addressed: Go tests `TestGoModInlineComment` cover a Kogen component and `kogen-executor` with attached comments; `make check` steps stay unchanged.
- Addressed: no comments, fallbacks, options or extra outcomes.

## Tests
- A `go.mod` `module` line with an attached `//` comment, unquoted or quoted, is classified by the path before the comment (Kogen component reported, `kogen-executor` and non-Kogen modules not reported): new `TestGoModInlineComment` in `gomod_comment_test.go` (unit)
- `kogen-canon check` on a Kogen component with an attached comment reports the provider line and exits 1, and reports nothing and exits 0 for `kogen-executor` and a non-Kogen module: scenarios in acceptance.feature through the built binary (scenario)
- Go classification without comments and the existing provider check keep working: existing `TestDirectProvider` in `check_test.go` (existing)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
