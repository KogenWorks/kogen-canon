# List every coded check in canon rules

Slug: canon-rules-show-applicable-coded-checks
Model: not applicable — the rules command prints a fixed catalogue for the detected stacks; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-rules-show-applicable-coded-checks/acceptance.feature
- features/steps/canon-rules-show-applicable-coded-checks__check.js

`kogen-canon check` runs `go-direct-provider-api` on Go roots and `handwritten-test-db` on Mix roots, but `kogen-canon rules <repo-dir> --phase build|review|doctor` does not end with their `Check:` lines, contrary to the README, which promises one `Check:` line per coded check of the detected stacks. After this change every phase lists both checks for the stacks where `check` runs them, including repositories without any finding, and the checks listed by `rules` agree with the checks counted by `check` for Go, Mix and mixed Go and Mix roots. Detection policy of both commands is unchanged, and no other output of either command changes.

## Decisions
- The two missing checks are added as rows of the embedded `rules/checks.tsv`, the only source of the `Check:` lines, so `rules.go` needs no change and the lines appear for build, review and doctor alike. (decision: D1, round 1) (constraint: no comments, no fallbacks, no options, no new setting) (evidence: rules.go; README.md; rules/checks.tsv) (source: request)
- Row `go\tgo-direct-provider-api\t0\tnone` and row `elixir\thandwritten-test-db\t0\tnone` are placed immediately before the `any` row `duplicate-code-block`, in that order. The count 0 and record row `none` follow the existing `duplicate-code-block` row because no Studio Lab count exists for either check; with equal counts the stable sort keeps the order in which `kogen-canon check` runs them (Go direct provider after `go-init`, `handwritten-test-db` after `home-config-defaults`, `duplicate-code-block` last). (decision: D2, round 1) (constraint: existing rows and their order are unchanged) (evidence: rules/checks.tsv; rules.go; check.go) (assumption: the user confirms the count 0 and record row none for both checks) (source: request)
- Every check listed by `rules` appears exactly once per answer and equals the set of check ids counted by `check` for Go, Mix and mixed roots; the stack of each row is the stack where `check` runs it (`go-direct-provider-api` go, `handwritten-test-db` elixir), so a Go root never lists the Mix check and a Mix root never lists the Go check. (decision: D3, round 1) (evidence: check.go; rules.go) (source: request)
- Stack detection of `rules` (root `go.mod`, `mix.exs`, `package.json`) and of `check` (manifests in subfolders) is unchanged, and a repository with only a root `package.json` keeps listing `duplicate-code-block` only. (decision: D4, round 1) (evidence: rules.go; check.go; rules_test.go) (source: request)

## Source comparison
- Addressed: `handwritten-test-db` and `go-direct-provider-api` missing from `rules --phase build|review|doctor` on a Mix and a Go fixture even with no finding; agreement of advertised and executable checks for Go, Mix and mixed roots across the three phases with order, applicability and no duplicates; regression fixtures that run the real `rules` and `check` commands.
- Omitted: any change of detection policy, check logic, rule wording, `INDEX.tsv` or stack detection; the root-only detection of `rules` versus the nested-manifest detection of `check` is left as it is.
- Superseded: the expected check lists in `TestRulesCheckOrder` of `rules_test.go` gain the two ids, so the Go, Mix and mixed expectations are updated; no check is removed.

## Tests
- The two checks are listed with their stack in build, review and doctor, in order and once: update the expected lists of `TestRulesCheckOrder` in `rules_test.go` for the Go, Mix and mixed fixtures (unit)
- Advertised and executable checks agree for Go, Mix and mixed roots across the three phases, with and without findings: executable fixture scenarios in acceptance.feature that run the built `kogen-canon rules` and `kogen-canon check` (scenario)
- The output and exit code of `kogen-canon check` stay unchanged: the existing `TestCommandOutput` in `check_test.go` (existing)
- none: listing the coded checks prints a fixed catalogue whose size does not depend on the number of repository files or records

## Feasibility
- none
