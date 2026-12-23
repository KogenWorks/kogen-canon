# Drop 21 rules that decide nothing

Slug: canon-drops-rules-that-decide-nothing
Model: not applicable — the change deletes rule lines and their index and source records; there is no state or interacting behavior
Acceptance:
- .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature
- features/steps/canon-drops-rules-that-decide-nothing__rules.js

The README says that rules are prose only where no check can catch the problem. For 21 rules that is no longer true: a Credo check decides them, agents follow them without being told, or breaking them turned out to cause no fault. They bury the findings that matter, so they leave the canon.

Remove these rule lines from the files under `rules/`:

| Rule | Reason |
|---|---|
| PS4 | Credo: SerialReason |
| EO5 | Credo: UnsafeAtomConversion |
| PV6 | Credo: SleepInTest |
| PM3 | Credo: NotNullWithoutDefault |
| PM5 | Credo: ExplicitIndexName |
| ES6, EI1, EE3, EO2, EO3, EO4, PD3, PD4, PM2, PL1, PL4, PL9, PL10 | followed without being told |
| EE2, EI3, PV5 | not a fault in practice |

The Build changes twelve files and nothing else: `rules/elixir/style.md`, `rules/elixir/idioms.md`, `rules/elixir/errors.md`, `rules/elixir/otp.md`, `rules/phoenix/sandbox.md`, `rules/phoenix/ecto.md`, `rules/phoenix/migrations.md`, `rules/phoenix/liveview.md`, `rules/phoenix/liveview-tests.md` (the removed lines only), `INDEX.tsv` (in the rows of those nine files: the size, and the entries of the removed rules in the columns check_could_replace and model_follows_unprompted), `SOURCES.md` (the rows of the removed rules) and `README.md` (one sentence). `kogen-canon rules` embeds these files, so its answers follow from the build of the binary. No Go code, recipe, check, curated wording in `rules/phases.tsv` or test in `rules_test.go` changes.

## Decisions
- The 21 rules PS4, EO5, PV6, PM3, PM5, ES6, EI1, EE3, EO2, EO3, EO4, PD3, PD4, PM2, PL1, PL4, PL9, PL10, EE2, EI3 and PV5 leave the files under rules/, so `kogen-canon rules` prints none of them in the phases build, review and doctor. (constraint: the other rules keep their ids, their text and their order) (constraint: every rule file keeps at least one rule, so no file and no row is removed) (evidence: rules/elixir/style.md; rules/elixir/idioms.md; rules/elixir/errors.md; rules/elixir/otp.md; rules/phoenix/sandbox.md; rules/phoenix/ecto.md; rules/phoenix/migrations.md; rules/phoenix/liveview.md; rules/phoenix/liveview-tests.md; rules.go) (source: request)
- The ids of the removed rules are not used again. The absence of the ids is therefore a lasting property and is kept in the acceptance, not listed as a one-time proof. (source: request)
- PD2, EX1 and EX2 stay: PD2 was corrected on 23 December, and EX1 and EX2 say how to share state between tests, which a check can only refuse. (evidence: rules/phoenix/ecto.md; rules/elixir/exunit.md) (source: request)
- The entries of the removed rules leave INDEX.tsv and SOURCES.md. The byte counts of the changed rule files stay exact; their globs and keywords stay. (evidence: INDEX.tsv; SOURCES.md) (source: request)
- README.md gets this sentence directly after the sentence that ends with "rules are prose only where no check can catch the problem.": A rule is removed in the same change that adds a check deciding it, or when reading shows that breaking it causes no fault. (evidence: README.md) (source: request)
- A project without these Credo checks loses five short reminders. That is accepted; such a project gets the checks instead. (source: request)
- The earlier Intents canon-update-all-rule-states-the-truth, correct-sandbox-advisory-lock-guidance, otp-apps-used-by-code-go-in-extra-applications and sigil-text-must-not-hold-its-own-closer change as the request lists; the digest covers the same files as before. (evidence: .kogen/intents/canon-update-all-rule-states-the-truth/acceptance.feature; .kogen/intents/correct-sandbox-advisory-lock-guidance/acceptance.feature; .kogen/intents/otp-apps-used-by-code-go-in-extra-applications/acceptance.feature; .kogen/intents/sigil-text-must-not-hold-its-own-closer/acceptance.feature) (source: request)
- Two earlier Intents that the request does not list are made false as well and change with it. canon-rules-refuses-an-unreadable-folder records the size and SHA-256 of the answers for a mix.exs folder, which are recorded again after the removal; its records for go.mod, package.json and the empty folder stay. rules-command-uses-all-rules expects the text of EO2 for a Supervisor task and expects the text of EO1 from the same rule file instead. (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/rules-command-uses-all-rules/acceptance.feature; features/steps/canon-rules-refuses-an-unreadable-folder__rules.js) (assumption: these two corrections belong to this change although the request names only four earlier Intents) (source: request)

## Source comparison
- Addressed: need 1 and acceptance 1 and 2; scenario "A Phoenix folder no longer gets the removed rules".
- Addressed: acceptance 3; scenario "A Go folder gets the same answer as before", with the answers recorded before the removal.
- Addressed: need 2, need 3 and acceptance 4; scenarios "INDEX.tsv agrees with the rule files" and "SOURCES.md has no row for a removed rule".
- Addressed: need 4; scenario "The README says when a rule is removed".
- Addressed: acceptance 5; scenario "The repository's own checks pass".
- Conflicting: the request lists four earlier Intents made false; two more are, as the last Decision says.
- Omitted: the measurements that led to the choice of the rules are background and are not checked.

## Tests
- The removed rules are printed in no phase, and the kept neighbours are printed unchanged: "A Phoenix folder no longer gets the removed rules" (scenario)
- The answer for a Go folder does not change: "A Go folder gets the same answer as before" (regression)
- INDEX.tsv names no removed rule, states exact sizes and keeps rules, order, globs and keywords of the changed files: "INDEX.tsv agrees with the rule files" (scenario)
- SOURCES.md has no row for a removed rule and keeps the others: "SOURCES.md has no row for a removed rule" (scenario)
- The README says when a rule is removed: "The README says when a rule is removed" (scenario)
- All other rule text stays word for word: the digest in correct-sandbox-advisory-lock-guidance and the recorded mix.exs answers in canon-rules-refuses-an-unreadable-folder (regression)
- Phases, order and routing of the rules command: `rules_test.go` (existing)

## Feasibility
- none
