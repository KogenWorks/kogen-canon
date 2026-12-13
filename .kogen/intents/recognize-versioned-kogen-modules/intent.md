# Recognize versioned Kogen modules

Slug: recognize-versioned-kogen-modules
Model: not applicable — the check classifies a module path and scans files once; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/recognize-versioned-kogen-modules/acceptance.feature
- features/steps/recognize-versioned-kogen-modules__check.js

The `go-direct-provider-api` check of `kogen-canon check` classifies a Go module by the last element of its module path, so a terminal major-version suffix such as `/v2` or `/v10` becomes the component name and the module escapes the check. After this change a module whose path ends in a valid Go major-version suffix is classified exactly as the same path without that suffix: the same provider hosts and API key names are reported in the same non-test files, with the same file and line attribution and the same finding count. Everything else stays as it is: `kogen-executor` (versioned or not), ordinary non-Kogen modules, test files and the existing closest-module rule for nested modules. A path whose last element is not a valid terminal major-version suffix is classified by that last element, as before. Nothing is added to other checks, no option or setting is introduced, and no documentation or `.kogen/project.yaml` edit is needed.

Behavior: a valid terminal major-version suffix is a last path element `v` followed by a decimal number of 2 or more without a leading zero (`v2`, `v10`, `v99`). It is removed once before the existing classification (last element equal to `kogen` or starting with `kogen-`, other than `kogen-executor`). `v0`, `v1`, `v02`, `v2beta`, `2` and a version followed by further elements (`kogen-doctor/v2/internal`) are ordinary path elements, so those modules are not Kogen components. `kogen-tools/other` and `kogen-doctor/other` are likewise not Kogen components.

## Decisions
- Strip one valid terminal Go major-version suffix (`v` plus a number of 2 or more without a leading zero) from the module path before the existing component classification in `isKogenComponent`; the existing exemption of `kogen-executor`, the existing handling of quoted module paths and the existing closest-module ownership of files are unchanged, so `kogen-executor/v2` stays exempt and a nested module is classified by its own `go.mod`. (constraint: arbitrary trailing subdirectories, v0, v1, zero-padded numbers and suffixes followed by more elements are not versions) (constraint: no comments, options, fallbacks or settings) (evidence: direct_provider.go; check.go; check_test.go) (source: request)
- A path ending in `/v1` or `/v0` is not treated as a version, because Go module paths allow major-version suffixes only from `v2`; such a module is classified by the last element as before. (decision: D2, round 1) (evidence: direct_provider.go) (assumption: the user confirms that v0 and v1 are not valid suffixes for this check) (source: request)
- The existing unit test `TestDirectProvider` in `check_test.go` is extended with the versioned and exempt module cases; checks/go.md, INDEX.tsv and rules/checks.tsv stay unchanged because the documented behavior (provider hosts and key names in non-test Go files of Kogen component modules, except kogen-executor) already describes the intended outcome. (decision: D3, round 1) (evidence: check_test.go; checks/go.md; README.md) (source: request)
- The acceptance runs the real `kogen-canon check` binary on local synthetic repositories whose files only contain literal text; no provider is contacted and no credential is read or needed. (decision: D4, round 1) (evidence: README.md; .kogen/project.yaml) (source: request)
- Preserve the other checks and run make check: the configured format, compile, vet and go-test checks continue to apply unchanged. (decision: D5, round 1) (evidence: scripts/check.sh; .kogen/project.yaml) (source: request)
- Strip one valid terminal Go major-version suffix (v plus number >= 2, no leading zero) from the module path before the existing component classification in isKogenComponent. (decision: D1, round 1) (constraint: v0, v1, zero-padded, v2beta, numeric-only and suffix followed by further elements are not versions) (constraint: kogen-executor stays exempt including versioned) (constraint: no comments, options or fallbacks) (evidence: direct_provider.go; check.go; check_test.go) (assumption: In a scratch copy outside the checkout the correct overlay passed all 22 scenarios and each of the 7 wrong overlays failed its named scenario; this is not retained Kogen evidence.) (source: request)

## Source comparison
- Addressed: versioned Kogen modules (`kogen`, `kogen-*`) are checked like unversioned ones, for every listed provider host and key name, with the same file:line findings and counts; acceptance scenarios cover `example.org/kogen-doctor/v2` and `example.org/kogen/v10`, quoted module paths, every host and key, and the count line.
- Addressed: `kogen-executor` including `/v2`, ordinary non-Kogen modules (versioned or not), `kogen-tools/other`, and test files stay exempt; arbitrary trailing subdirectories, `v0`, `v1`, `v02`, `v2beta`, `2` and `v2/internal` are not versions.
- Addressed: nested modules are classified by the closest `go.mod` in both directions (an ordinary or `kogen-executor/v2` module inside a versioned Kogen repository is exempt; a versioned Kogen module inside an ordinary repository is checked).
- Addressed: no comments, fallbacks, options or extra outcomes; `make check` runs as the final project check.
- Omitted: the request mentions preserving other checks and Shape-time helper placement under Acceptance; the only helper is the declared step file, and no deadline-bearing asynchronous work is introduced.

## Tests
- A module path with a valid terminal major-version suffix is classified like its unversioned counterpart; kogen-executor, non-Kogen modules, kogen-tools/other and arbitrary subdirectories stay exempt: extend `TestDirectProvider` in `check_test.go` with versioned and exempt module cases (unit)
- `kogen-canon check` on versioned and unversioned fixtures reports the same findings, count line and exit code, honors the closest module and exempts test files: scenarios in acceptance.feature through the built binary (scenario)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation over a collection of records whose store or service work could grow with the record count.

## Feasibility
- none
