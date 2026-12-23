# State what a test may start

Slug: canon-states-what-a-test-may-start
Model: not applicable — the change adds two prose rules and their index and source records; there is no state or interacting behavior
Acceptance:
- .kogen/intents/canon-states-what-a-test-may-start/acceptance.feature
- features/steps/canon-states-what-a-test-may-start__rules.js

`rules/elixir/exunit.md` says how tests share state and clean up, and nothing about what a test may start or what belongs in the product suite. It gains these two lines after its last one (EX6), in exactly these words:

```
- EX7. A test of the product suite has the product as its subject. Test helpers, lint settings and build scripts get their own check, run when they change, not ExUnit tests in the product suite; a tool that is the product is tested as the product.
- EX8. A test runs in the test VM. Start another VM or a program only for what cannot be had there (a restart, a separate OS environment, independent writers, the packaged install, a program the product itself runs, node-wide state no argument can replace), once for the tests that can share it. The test body states the assertions: code that must run in the other VM returns what it saw, and the test checks it.
```

`kogen-canon rules` embeds the file and `INDEX.tsv`, so its answers follow from the build of the binary.

The Build changes four files: `rules/elixir/exunit.md` (the two lines), `INDEX.tsv` (the row of that file: the byte count and the two check columns), `SOURCES.md` (two rows) and `rules_test.go` (the expected order in `TestRulesTaskOrder`). No other Go code, rule file, recipe, check or `rules/phases.tsv` changes.

## Decisions
- rules/elixir/exunit.md gains EX7 and EX8 after its last rule, in the words this Intent quotes. No check can decide whether a test's subject is the product or whether a VM is needed, so these are rules in prose. (decision: D1, round 1) (constraint: Unchanged: EX1 to EX6 word for word, the INDEX.tsv globs and keywords of the file, every other rule and recipe file, and rules/phases.tsv.) (constraint: The rules about connection and endpoint setup under rules/phoenix are not part of this request.) (evidence: rules/elixir/exunit.md) (source: request)
- rules/phases.tsv gets no row, so review prints each rule whole, as it does for EX5 and EX6. (decision: D2, round 1) (evidence: rules/phases.tsv; rules.go) (source: request)
- Their entries are added where every rule has one: in the INDEX.tsv row of rules/elixir/exunit.md the check_could_replace column gets EX7:none and EX8:none, the model_follows_unprompted column gets EX7:unknown and EX8:unknown and the byte count is the new size of the file, and SOURCES.md gets one row for each rule with the source test audit of 23 December 2026. (decision: D3, round 1) (constraint: EX5 and EX6, which have no entry in the two check columns, get none in this change.) (evidence: INDEX.tsv; SOURCES.md) (source: request)
- TestRulesTaskOrder in rules_test.go expects EX7 and EX8 directly after EX6, because its task text matches a keyword of this file. (decision: D4, round 1) (evidence: rules_test.go; rules.go) (source: request)
- The recorded sizes and SHA-256 values of the answers for a mix.exs folder in the acceptance of canon-rules-refuses-an-unreadable-folder are recorded again with the two rules in them. Its records for go.mod, package.json and the empty folder stay, and no other assertion of it changes. (decision: D5, round 1) (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature) (source: request)

## Source comparison
- Addressed: the need for the two rules and acceptance 1, 2 and 3; scenario "An Elixir folder gets the two rules and a Go folder gets neither".
- Addressed: acceptance 4; scenario "INDEX.tsv and SOURCES.md record the two rules".
- Addressed: acceptance 5; scenario "The rule file keeps EX1 to EX6 and gains EX7 and EX8 after them".
- Addressed: acceptance 6; scenario "The repository's own checks pass".
- Addressed: the earlier test made false, TestRulesTaskOrder; Decision D4.
- Added: the recorded mix.exs answers of canon-rules-refuses-an-unreadable-folder are made false too, although the request does not list them; Decision D5.
- Omitted: the measurements of the one project (share of processor time, count of one-line tests) are background and are not checked.

## Tests
- An Elixir folder gets EX7 and EX8 in build and doctor and their breach lines in review and doctor, and a Go folder gets neither: "An Elixir folder gets the two rules and a Go folder gets neither" (scenario)
- EX1 to EX6 stay word for word, EX7 and EX8 follow them, and the globs and keywords stay: "The rule file keeps EX1 to EX6 and gains EX7 and EX8 after them" (scenario)
- INDEX.tsv states the size and the check columns, and SOURCES.md has one row for each new rule: "INDEX.tsv and SOURCES.md record the two rules" (scenario)
- A task that matches a keyword of the file lists EX7 and EX8 after EX6: TestRulesTaskOrder in rules_test.go (integration)
- The recorded answers for a mix.exs folder include the two rules: the acceptance of canon-rules-refuses-an-unreadable-folder (regression)
- The repository's own checks pass: "The repository's own checks pass" (existing)

## Feasibility
- none
