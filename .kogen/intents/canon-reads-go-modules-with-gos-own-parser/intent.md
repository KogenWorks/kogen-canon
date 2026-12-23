# Parse go.mod with golang.org/x/mod/modfile

Slug: canon-reads-go-modules-with-gos-own-parser
Model: not applicable — stateless parsing of go.mod files in rules and check
Acceptance:
- .kogen/intents/canon-reads-go-modules-with-gos-own-parser/acceptance.feature
- features/steps/canon-reads-go-modules-with-gos-own-parser__gomod.js

Replace the hand-written `goDep` and `goModule` regular expressions in `rules.go` and `direct_provider.go` with Go's own strict `go.mod` parser (`golang.org/x/mod/modfile`, `modfile.Parse`). Both `kogen-canon rules` (`rules`) and `kogen-canon check` (`check`) read every `go.mod` fact exclusively through that parser.

Only `require` entries (direct or indirect) count as Go dependencies for PostgreSQL (`github.com/lib/pq`, `github.com/jackc/pgx` and its major-version paths) and Cucumber (`github.com/cucumber/godog`); `exclude`, `replace` and commented lines do not. A `go.mod` refused by `modfile.Parse` exits 2 with nothing on standard output and an error naming the file on standard error in both `rules` and `check`. An empty `go.mod` or one without a `module` line remains valid and exits 0.

Keep `mix.exs` dependency detection unchanged. Record `golang.org/x/mod` in `go.mod` and `go.sum` with no `vendor` directory and no edits to `.kogen/project.yaml`. Update the superseded `go.mod` manifest cases in `.kogen/intents/simplify-kogen-canon/acceptance.feature` so parser-accepted forms report the finding with exit 1 and parser-refused forms (including a leading UTF-8 BOM) exit 2; supersede the standard-library-only decisions of earlier Intents `kogen-canon-check-command`, `kogen-canon-rules-command` and `rules-command-uses-all-rules` and the invalid-`go.mod` part of `canon-rules-refuses-an-unreadable-folder` while keeping `canon-gomod-quoted-module-slashes` and invalid non-`go.mod` files unchanged.

## Decisions
- Parse every go.mod strictly with golang.org/x/mod/modfile and remove the goDep and goModule regular expressions (decision: D1, round 1) (constraint: Use modfile.Parse (strict mode) for every fact read from go.mod in rules and check) (constraint: Delete goDep and goModule and apply no regular expression in a non-test Go file to go.mod content) (evidence: rules.go; direct_provider.go; check.go) (assumption: Confirmed externally with golang.org/x/mod v0.44.0 that modfile.Parse accepts double-quoted module/require paths, trailing comments without whitespace, empty files and files without a module directive, and rejects parenthesized module blocks, backtick-quoted paths, UTF-8 BOM and syntax errors) (source: request)
- Detect Go PostgreSQL and Cucumber dependencies only from parsed require entries in go.mod (decision: D2, round 1) (constraint: Count direct and indirect require directives for github.com/lib/pq, github.com/jackc/pgx (including major-version suffixes) and github.com/cucumber/godog) (constraint: Ignore exclude, replace and commented directives in go.mod) (evidence: rules.go; recipe_routing_test.go; rules/postgresql/roles.md; rules/cucumber/step-files.md) (source: request)
- Fail both rules and check with exit 2 and no stdout when go.mod fails strict parsing while keeping empty and module-less go.mod valid (decision: D3, round 1) (constraint: Exit 2 with empty stdout and an error on stderr naming the go.mod file in both rules and check when modfile.Parse fails) (constraint: Treat an empty go.mod or a go.mod without a module directive as valid with exit 0) (evidence: main.go; check.go; rules.go; rules_test.go; check_test.go) (source: request)
- Keep mix.exs dependency matching unchanged and add golang.org/x/mod as the module's first dependency in go.mod and go.sum without vendoring or changing .kogen/project.yaml (decision: D4, round 1) (constraint: Keep mixDep and mix.exs stack detection unchanged) (constraint: Record golang.org/x/mod in go.mod and go.sum without adding a vendor directory or editing .kogen/project.yaml) (evidence: go.mod; rules.go; .kogen/project.yaml) (source: request)
- Replace the superseded Go manifest scenarios in simplify-kogen-canon acceptance and supersede the Go-stdlib-only and invalid-go.mod decisions of earlier Intents (decision: D5, round 1) (constraint: Update only the parser-affected scenarios in simplify-kogen-canon acceptance while keeping all other assertions unchanged) (constraint: Keep canon-gomod-quoted-module-slashes and non-go.mod invalid-content behavior of canon-rules-refuses-an-unreadable-folder unchanged) (evidence: .kogen/intents/simplify-kogen-canon/acceptance.feature; .kogen/intents/canon-gomod-quoted-module-slashes/acceptance.feature; .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/canon-rules-refuses-an-unreadable-folder/intent.md) (source: request)

## Source comparison
- Addressed: Need 1 (strict `golang.org/x/mod/modfile` parsing for every `go.mod` fact, deleting `goDep` and `goModule`) by D1 and the parser/source-audit scenarios.
- Addressed: Need 2 (only direct or indirect `require` entries count; `exclude`, `replace` and comments do not) by D2 and the `rules` dependency scenarios.
- Addressed: Need 3 (parser-refused `go.mod` exits 2 with empty stdout and error naming the file in both `rules` and `check`; empty or module-less `go.mod` is not an error) by D3 and the syntax-error and empty/module-less scenarios.
- Addressed: Need 4 (`mix.exs` dependency search unchanged; `go.mod` and `go.sum` record `golang.org/x/mod`; no `vendor` folder; `.kogen/project.yaml` unchanged) by D4.
- Addressed: Acceptance items 1 through 8 by the scenarios in `acceptance.feature`.
- Superseded: `simplify-kogen-canon` scenarios for Go manifest forms and UTF-8 BOM (updated via exact replacement in `protected-changes.json`); "Go standard library only" decisions in `kogen-canon-check-command` (D10), `kogen-canon-rules-command` (D9) and `rules-command-uses-all-rules`; invalid-content tolerance for `go.mod` in `canon-rules-refuses-an-unreadable-folder` (non-`go.mod` files keep their existing behavior). `canon-gomod-quoted-module-slashes` stays unchanged.

## Tests
- Excluded, replaced and commented go.mod entries do not enable PostgreSQL rules while direct, indirect and quoted require entries do: add Go tests in `recipe_routing_test.go` and scenarios in `acceptance.feature` (regression)
- Unquoted single-line and block require entries for PostgreSQL and Cucumber drivers keep existing rule routing: existing and extended tests in `recipe_routing_test.go` and scenarios in `acceptance.feature` (scenario)
- Quoted and attached-comment Go module paths are classified identically to plain module paths by direct-provider checking: add Go test cases in `check_test.go` and scenario in `acceptance.feature` (regression)
- Syntax errors and parser-refused go.mod files fail both rules and check with exit 2, empty stdout and stderr naming the file: add Go tests in `rules_test.go` and `check_test.go` and scenario in `acceptance.feature` (regression)
- Empty go.mod and go.mod without a module directive remain valid in rules and check: existing tests in `rules_test.go` and `check_test.go` and scenario in `acceptance.feature` (scenario)
- Legacy goDep and goModule regexes are removed, golang.org/x/mod/modfile is recorded in go.mod and go.sum without vendoring, and repository checks pass: scenarios in `acceptance.feature` and configured `format`, `compile`, `vet` and `go-test` checks (existing)

## Feasibility
- none
