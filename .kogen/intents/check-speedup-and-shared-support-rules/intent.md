# Add AC12 and AC13 testing rules

Slug: check-speedup-and-shared-support-rules
Model: not applicable — adds static canon rules and metadata with no state machine
Acceptance:
- .kogen/intents/check-speedup-and-shared-support-rules/acceptance.feature
- features/steps/check-speedup-and-shared-support-rules__steps.js

Two cross-stack testing lessons reach builders and reviewers through the canon. Append these two lines to `rules/any/code.md` immediately after `AC11`, verbatim:

```
- AC12. Before queueing a change that speeds up a check, run the real check to green and complete an independent defect hunt on the candidate.
- AC13. When a change modifies shared test support, fixtures, or helpers, re-run the earlier acceptance scenarios and tests that depend on the changed support before finishing.
```

`AC2`, `AC4`, `AC5`, `AC7`, `AC8`, `AC9`, `AC10` and `AC11` stay word for word. A rewritten test proving failure against broken behaviour is already covered by rule `AT7` and is not duplicated.

In `INDEX.tsv`, update the `rules/any/code.md` row: set the byte-count column to the exact new byte size of the file, append `;AC12:none;AC13:none` to `check_could_replace` and `;AC12:no;AC13:no` to `model_follows_unprompted`, and keep stack `any`, globs `**/*`, keywords `change,comment,fallback,remove,scope,spec` and kind `rules`. Add `AC12` and `AC13` rows to the table in `SOURCES.md`, citing the 25 December 2026 testing lessons, and keep all existing content.

Because the file belongs to stack `any`, `kogen-canon rules` delivers `AC12.` and `AC13.` in `build`, `Breach: AC12.` and `Breach: AC13.` in `review`, and both in `doctor` for every detected stack. No Go code, routing or coded check changes. All other canon rules, recipes, checks, build scripts and existing files under `features/steps` stay unchanged, and the unit tests stay green.

The two new rules make one recorded value of the earlier Intent behaviour-change-updates-the-spec false. In line 15 of `.kogen/intents/behaviour-change-updates-the-spec/acceptance.feature`, only the recorded suffixes change, to `AC11:none;AC12:none;AC13:none` and `AC11:no;AC12:no;AC13:no`, through `protected-changes.json`. Earlier Intents other than that one update are history.

## Decisions
- Append AC12 and AC13 verbatim from the request to rules/any/code.md immediately after AC11, keeping AC2, AC4, AC5, AC7, AC8, AC9, AC10, and AC11 word for word, and add no rule duplicating AT7 (decision: D1, round 1) (evidence: rules/any/code.md; README.md) (source: request)
- kogen-canon rules delivers AC12. and AC13. in build, Breach: AC12. and Breach: AC13. in review, and both in doctor for every detected stack without changing any Go code, routing, or coded checks (decision: D3, round 1) (evidence: README.md; rules.go) (source: request)
- In the earlier Intent behaviour-change-updates-the-spec change only line 15 of its acceptance.feature, to the suffixes AC11:none;AC12:none;AC13:none and AC11:no;AC12:no;AC13:no; every other earlier Intent and every existing step file stays unchanged (decision: D4, round 1) (evidence: .kogen/intents/behaviour-change-updates-the-spec/acceptance.feature) (source: request)
- In the rules/any/code.md row of INDEX.tsv set the byte count to the exact new file size, append ;AC12:none;AC13:none to check_could_replace and ;AC12:no;AC13:no to model_follows_unprompted, and keep stack any, globs **/*, keywords change,comment,fallback,remove,scope,spec and kind rules; add AC12 and AC13 rows to the table in SOURCES.md, citing the 25 December 2026 testing lessons and keeping all existing rows (decision: D5, round 2) (evidence: SOURCES.md; INDEX.tsv) (revises: D2 because the request does not fix where in the table the new SOURCES.md rows go, so their position is not part of the contract) (source: request)
- In the rules/any/code.md row of INDEX.tsv set the byte count to the exact new file size, append ;AC12:none;AC13:none to check_could_replace and ;AC12:no;AC13:no to model_follows_unprompted, and keep stack any, globs **/*, keywords change,comment,fallback,remove,scope,spec and kind rules; add AC12 and AC13 table rows to SOURCES.md after the AC11 row, citing the 25 December 2026 testing lessons and keeping all existing rows (decision: D2, round 1) (evidence: INDEX.tsv; SOURCES.md) (source: request)

## Source comparison
- Addressed: the two appended rules and the kept rules (D1); scenario "AC12 and AC13 follow AC11 and the earlier rules stay word for word". The request's check is `grep -A2 '^- AC11\. ' rules/any/code.md | sed -n '2p' | grep -q '^- AC12\. Before queueing a change that speeds up a check, run the real check to green and complete an independent defect hunt on the candidate\.$' && grep -A2 '^- AC11\. ' rules/any/code.md | sed -n '3p' | grep -q '^- AC13\. When a change modifies shared test support, fixtures, or helpers, re-run the earlier acceptance scenarios and tests that depend on the changed support before finishing\.$'`.
- Addressed: delivery in every phase (D3); scenario "Built kogen-canon delivers AC12 and AC13 in every phase". The request's check is `T=$(mktemp -d "${TMPDIR:-/tmp}/canon-ac12-XXXXXX") && trap 'rm -rf "$T"' EXIT && printf 'module example.com/demo\n' > "$T/go.mod" && go build -o "$T/kogen-canon" . && "$T/kogen-canon" rules "$T" --phase build | grep -q '^AC12\. ' && "$T/kogen-canon" rules "$T" --phase build | grep -q '^AC13\. ' && "$T/kogen-canon" rules "$T" --phase review | grep -q '^Breach: AC12\. ' && "$T/kogen-canon" rules "$T" --phase review | grep -q '^Breach: AC13\. ' && "$T/kogen-canon" rules "$T" --phase doctor | grep -q '^Breach: AC13\. '`.
- Addressed: `INDEX.tsv` and `SOURCES.md` metadata (D5); scenario "INDEX.tsv and SOURCES.md record AC12 and AC13". The request's check is `B=$(wc -c < rules/any/code.md | tr -d ' ') && awk -F '\t' -v b="$B" '$1=="rules/any/code.md" && $2=="any" && $3=="**/*" && $5==b && $6=="rules" && $7 ~ /;AC11:none;AC12:none;AC13:none$/ && $8 ~ /;AC11:no;AC12:no;AC13:no$/ {ok=1} END{exit !ok}' INDEX.tsv && grep -q '^| AC12 |' SOURCES.md && grep -q '^| AC13 |' SOURCES.md`.
- Addressed: the one recorded-value update of the earlier Intent (D4).

## Tests
- AC12 and AC13 follow AC11 and the earlier rules stay word for word: scenario on the exact content of rules/any/code.md (scenario)
- INDEX.tsv and SOURCES.md record the two rules and keep existing content: scenario on the exact row values and rows (scenario)
- kogen-canon rules delivers the two rules in build, review and doctor: scenario running the built binary on a Go repository (scenario)
- Go code and routing behave as before: the existing Go tests (existing)

## Feasibility
- none
