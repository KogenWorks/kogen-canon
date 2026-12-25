# Add AC11 rule requiring spec updates

Slug: behaviour-change-updates-the-spec
Model: not applicable — adds a static canon rule and metadata with no state machine
Acceptance:
- .kogen/intents/behaviour-change-updates-the-spec/acceptance.feature
- features/steps/behaviour-change-updates-the-spec__ac11.js

Add rule `AC11` to `rules/any/code.md` immediately after `AC10`, preserving `AC2`, `AC4`, `AC5`, `AC7`, `AC8`, `AC9`, and `AC10` word for word. `AC11` states both parts plainly: when a change alters behaviour stated in a repository's `spec/` folder, update the affected prose, scenarios, and models under `spec/` in the same change; never weaken a `spec/` scenario or invariant to make a Build pass.

Update the `rules/any/code.md` row in `INDEX.tsv` so its byte-count column equals the exact new byte size of `rules/any/code.md`, add `spec` to its keywords column, and append `AC11:none` and `AC11:no` to its final two columns while keeping stack `any`, globs `**/*`, and kind `rules`. Add an `AC11` row to `SOURCES.md` keeping all existing rows.

Because `rules/any/code.md` belongs to stack `any`, `kogen-canon rules` delivers `AC11` in `build` and `Breach: AC11.` in `review` (and both in `doctor`) for every detected stack without changing any Go code, routing, or coded checks. All other canon rules, recipes, checks, Go code, build scripts, and step files stay unchanged, and existing unit tests stay green.

## Decisions
- Add AC11 immediately after AC10 in rules/any/code.md stating both parts plainly—updating affected prose, scenarios, and models under spec/ in the same change when behaviour changes, and never weakening a spec/ scenario or invariant to make a Build pass—while preserving AC2, AC4, AC5, AC7, AC8, AC9, and AC10 word for word (decision: D1, round 1) (evidence: rules/any/code.md) (source: request)
- Update the rules/any/code.md row in INDEX.tsv with the exact new byte size of rules/any/code.md, add spec to keywords, append AC11:none and AC11:no to the final two columns, and keep stack any, globs **/*, and kind rules; add an AC11 row to SOURCES.md keeping all existing rows (decision: D2, round 1) (evidence: INDEX.tsv; SOURCES.md) (source: request)
- Deliver AC11 in build and Breach: AC11. in review (and both in doctor) via kogen-canon rules for every detected stack without changing any Go code, routing, or coded checks, relying on existing stack any embedding and formatting (decision: D3, round 1) (evidence: rules.go; rules/phases.tsv; rules_test.go) (source: request)

## Source comparison
- Request Need 1-2 (`AC11` in `rules/any/code.md` after `AC10`, preserving `AC2`, `AC4`, `AC5`, `AC7`, `AC8`, `AC9`, `AC10`, naming `spec/` updates and forbidding weakening) and Request Acceptance 1 (`grep -q '^- AC11\. ' rules/any/code.md && grep '^- AC11\. ' rules/any/code.md | grep -q 'spec/' && grep '^- AC11\. ' rules/any/code.md | grep -qi 'weaken'`): addressed by D1 and Scenario 1 in `acceptance.feature`.
- Request Need 3-4 (`INDEX.tsv` exact byte size, keyword `spec`, `AC11:none`, `AC11:no`, stack `any`, globs `**/*`, kind `rules`; `SOURCES.md` `AC11` row keeping existing rows) and Request Acceptance 3 (`B=$(wc -c < rules/any/code.md | tr -d ' ') && awk -F '\t' -v b="$B" '$1=="rules/any/code.md" && $2=="any" && $5==b && $4 ~ /(^|,)spec(,|$)/ {ok=1} END{exit !ok}' INDEX.tsv && grep -q '^| AC11 |' SOURCES.md`): addressed by D2 and Scenario 2 in `acceptance.feature`.
- Request Need 5 (`kogen-canon rules` delivers `AC11` in `build`, `Breach: AC11.` in `review`, and both in `doctor` without Go code, routing, or coded check changes) and Request Acceptance 2 (`T=$(mktemp -d "${TMPDIR:-/tmp}/canon-ac11-XXXXXX") && trap 'rm -rf "$T"' EXIT && printf 'module example.com/demo\n\ngo 1.24\n' > "$T/go.mod" && go build -o "$T/kogen-canon" . && "$T/kogen-canon" rules "$T" --phase build | grep -q '^AC11\. ' && "$T/kogen-canon" rules "$T" --phase review | grep -q '^Breach: AC11\. '`): addressed by D3 and Scenario 3 in `acceptance.feature`.
- Unchanged behaviour (all other canon rules, recipes, checks, Go code, build scripts, step files, and passing unit tests): preserved in prose and verified by existing `rules_test.go` checks.

## Tests
- AC11 definition in rules/any/code.md after AC10 preserving AC2 through AC10 word for word: verify verbatim existing rules and AC11 placement and content in acceptance.feature (scenario)
- INDEX.tsv byte size, keywords, trailing columns, and SOURCES.md AC11 row with existing rows preserved: verify metadata consistency in acceptance.feature (scenario)
- Built kogen-canon rules delivery for build, review, and doctor phases on a fixture repository: build binary and verify AC11 and Breach: AC11. output in acceptance.feature (scenario)
- Unchanged Go routing, phase ordering, and existing canon behavior: existing Go test suite in rules_test.go (existing)

## Feasibility
- none
