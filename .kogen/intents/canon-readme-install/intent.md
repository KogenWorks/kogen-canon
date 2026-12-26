# Document how to install and run kogen-canon

Slug: canon-readme-install
Model: not applicable — the change is documentation with no state
Acceptance:
- .kogen/intents/canon-readme-install/acceptance.feature
- features/steps/canon-readme-install__readme.js

A project cannot learn from `README.md` how to get `kogen-canon` or run it. Add a `## Install` section of at most 600 bytes to `README.md` with the install command and how to make `kogen-canon check` one of a Kogen project's checks.

Only `README.md` changes. All code, rules, recipes, checks, usage lines and existing `README.md` text stay as they are. No new skill or plugin. Earlier Intents are history and unit tests stay green. Nothing is replaced or removed.

## Decisions
- The section gives `go install github.com/KogenWorks/kogen-canon@latest`, tells a Kogen project to add `kogen-canon check .` as a named check in its `.kogen/project.yaml`, and says the coded checks are for Go and Elixir checks stay in Credo; this repository's own `.kogen/project.yaml` is not edited. (decision: D3, round 1) (evidence: go.mod; main.go; rules/checks.tsv) (source: request)
- Build chooses where the `## Install` section goes in `README.md`; it is the only addition, and every existing line stays byte for byte. (decision: D4, round 1) (constraint: existing README.md text stays byte for byte) (evidence: README.md) (revises: D1 because the request does not fix the section's place, so no check may require the end of the file) (source: request)
- The 600-byte limit counts the added `## Install` section from its heading line to its last line, including the final newline and excluding surrounding blank lines. (decision: D5, round 1) (constraint: the Install section is at most 600 bytes) (evidence: README.md) (revises: D2 because the section may now sit anywhere in the file, so it cannot be measured up to the end of README.md) (source: request)

## Source comparison
- `## Install` section of at most 600 bytes: addressed (D4, D5; scenario "The Install section is short and leaves the existing README text unchanged").
- `go install github.com/KogenWorks/kogen-canon@latest`: addressed (D3; acceptance item 1 as scenario "README gives the install command", and the section scenario).
- `kogen-canon check .` as a named check in `.kogen/project.yaml`: addressed (D3; acceptance item 2 as scenario "README names the check and the Kogen project file", and the section scenario).
- Coded checks are for Go; Elixir checks stay in Credo: addressed (D3; section scenario; Review judges the wording).
- Unchanged existing `README.md` text: addressed (D4; SHA-256 of the earlier bytes in the section scenario). Unchanged code, rules, recipes, checks and usage lines, and no new skill or plugin: kept by editing only `README.md`; the configured checks keep running the unit tests.

## Tests
- none: documentation only; no executable behavior changes, and the acceptance scenarios verify the changed README output.

## Feasibility
- none
