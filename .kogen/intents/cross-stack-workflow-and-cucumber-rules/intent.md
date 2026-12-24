# Add cross-stack workflow and Cucumber rules

Slug: cross-stack-workflow-and-cucumber-rules
Model: not applicable — the change adds six prose rules with their index and source records; there is no state or interacting behavior
Acceptance:
- .kogen/intents/cross-stack-workflow-and-cucumber-rules/acceptance.feature
- features/steps/cross-stack-workflow-and-cucumber-rules__rules.js

Six recurring cross-stack and Cucumber step-file defects have no prose rule in `rules/any/` or `rules/cucumber/`: hand-rolled regex parsers for code or HTML, skipped Intent requirements and loosened tests, port-0 bind-close-reuse races and tight inner test deadlines outside Elixir, blocking subprocesses inside Cucumber steps with live HTTP servers, heavy `BeforeAll` hooks, and hardcoded `/usr/bin/google-chrome` paths.

Append to `rules/any/code.md` after `AC8`, verbatim:

```
- AC9. Parse source code, manifests and HTML with the language's own parser or AST library, never with hand-written regexes or tokenizers.
- AC10. Before finishing, check every requirement of the Intent line by line against the final diff, and restore untouched tests and existing behavior without loosening assertions.
```

Append to `rules/any/tests.md` after `AT12`, verbatim:

```
- AT13. Never bind port 0, close the socket and reuse that port number in a test or fixture, and never put tight inner wall-clock deadlines on test setup or local state waits where the runner's test timeout guards hangs.
```

Append to `rules/cucumber/step-files.md` after `CS4`, verbatim:

```
- CS5. Never call blocking subprocess APIs (`spawnSync`, `execFileSync`, `execSync`) while an HTTP server or driver listener in the same Node process must answer requests from that child; use `spawn` or `execFile` and await exit.
- CS6. Never build applications, install dependencies or start heavy services in a `BeforeAll` hook; build lazily inside the scenario's own step.
- CS7. Locate external tools such as Chrome via `PATH` or an environment variable, never a single hardcoded `/usr/bin/...` path.
```

Update `INDEX.tsv`, each byte count being what `wc -c` gives:

- `rules/any/code.md`: append `AC9:none;AC10:none` to `check_could_replace` and `AC9:no;AC10:no` to `model_follows_unprompted`.
- `rules/any/tests.md`: append `AT13:none` to `check_could_replace` and `AT13:no` to `model_follows_unprompted`.
- `rules/cucumber/step-files.md`: append `CS5:none;CS6:none;CS7:none` to `check_could_replace` and `CS5:no;CS6:no;CS7:no` to `model_follows_unprompted`, and add `spawnSync,BeforeAll,PATH,Chrome` to keywords.

Add rows for `AC9`, `AC10`, `AT13`, `CS5`, `CS6` and `CS7` to `SOURCES.md`, drawing on these dated examples (13–24 December 2026):

- `AC9`: 13–15 December, `audit-20261223/checks-from-builds/report.md`: 82 repair commits fixed hand-written Elixir, Cargo and `go.mod` regex or tokenizer readers. 23 December, `elixir-menu` Review, `scripts/tag_outbound_links.py:42`: a flat regex failed to skip `<pre>` and `<code>` when rewriting HTML.
- `AC10`: 18–23 December, `checks-from-builds/report.md`: Review caught 23 undelivered requirements (20 December `halcyon-ios` `Sources/TodayView.swift:79`; 22 December `halcyon-ios` `Sources/InboxView.swift:1318`) and 8 out-of-scope edits or loosened test assertions (21 December `studio` `features/steps/s-changes.js:84`).
- `AT13`: 23 December, `audit-20261223/tests-audit/report.md`: port-0 bind-close-reuse races in `studio` (`endpoint_config_test.exs:20`, `oauth_fixture.ex:97`, `fixture_readiness_test.exs:172`). 24 December, `kogen-verification` Review, `verify/scenario_time_test.go:244`: a 1.5 s test deadline failed under load because setup consumed it.
- `CS5`: 19 December, `studio-release-record-v2`, Build `67f64e25`, 23 min `build_blocked`: a step opening an HTTP server and calling `spawnSync` deadlocked. 23 December, `connect-screen/report.md`, `cd235e3`: cross-step `spawnSync` killed an open iOS driver.
- `CS6`: 23 December, `connect-screen/report.md`, `c829406`: `BeforeAll` build hooks burned 43 of 120 s on unrelated Intents.
- `CS7`: 23 December, `elixir-menu` Review, `features/steps/elixir-menu-sponsors-page-20261121__site.js:1`: hardcoded `/usr/bin/google-chrome` failed `CANNOT START` on a host with `/usr/local/bin/google-chrome`.

Unchanged: `AC2`–`AC8`, `AT1`–`AT12`, `CS1`–`CS4`, `rules/phases.tsv` and globs. No Go code or Go test changes. `go test ./...` passes.

Not part of this change: leaving full suites, gates and earlier Intents' feature files to Kogen verification. It contradicts `testing-rules.md:50` and needs the `halcyon-speed` Experiments A and B first.

Earlier Intents are history. The only edits to their files are the ones this change makes necessary: the recorded rules answers of canon-rules-refuses-an-unreadable-folder and canon-drops-rules-that-decide-nothing, and the snapshot step of correct-sandbox-advisory-lock-guidance. A recorded value is the byte count and `sha256sum` of the standard output of `kogen-canon rules <dir> --phase <phase>` on that scenario's folder.

## Decisions
- Append the request's rules verbatim, `AC9` and `AC10` to `rules/any/code.md` after `AC8`, `AT13` to `rules/any/tests.md` after `AT12`, and `CS5`, `CS6` and `CS7` to `rules/cucumber/step-files.md` after `CS4`; a folder without Cucumber prints none of `CS5`, `CS6`, or `CS7`. (decision: D1, round 1) (constraint: Existing rules in all three files are unchanged) (constraint: rules/phases.tsv, globs and Go code are unchanged) (evidence: rules.go; rules/any/code.md; rules/any/tests.md; rules/cucumber/step-files.md; INDEX.tsv) (source: request)
- In `INDEX.tsv` set each of the three rows to the exact byte count, append the new ids to `check_could_replace` as none and to `model_follows_unprompted` as no, and append `spawnSync,BeforeAll,PATH,Chrome` to the keywords of `rules/cucumber/step-files.md`. (decision: D2, round 1) (constraint: Byte counts match wc -c) (constraint: Stack, globs, kind and the other keywords stay as they are) (evidence: INDEX.tsv) (source: request)
- `SOURCES.md` has one row for each of `AC9`, `AC10`, `AT13`, `CS5`, `CS6` and `CS7`, citing the request's dated examples. (decision: D6, round 1) (constraint: Existing rows stay) (evidence: SOURCES.md) (revises: D3 because the request asks only for the rows, and the table does not always group ids by family, since ID5 and ID6 follow IT2) (source: request)
- Update the recorded sizes and SHA-256 values in the earlier Intents canon-rules-refuses-an-unreadable-folder and canon-drops-rules-that-decide-nothing, because the new any-stack rules change the Go, Elixir and static-site answers; change nothing else in those files. (decision: D4, round 1) (constraint: Only the recorded byte counts and SHA-256 values change) (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature; rules.go) (assumption: The new values come from a scratch copy with exactly the requested lines appended) (source: request)
- Make the rule-document snapshot step of the earlier Intent correct-sandbox-advisory-lock-guidance leave out only the `AC9` and `AC10` lines of `rules/any/code.md`, keeping its digest and every other assertion. (decision: D5, round 1) (constraint: The digest stays as it is) (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: Need 1 to 3, the verbatim appends; the Go folder, Cucumber folder and existing-rules scenarios.
- Addressed: Need 4 and 5, `INDEX.tsv` and `SOURCES.md`; the records scenario.
- Addressed: Acceptance 1, `kogen-canon rules <dir> --phase build` and `--phase doctor` on a `go.mod` folder print `AC9.`, `AC10.` and `AT13.` without `- `, and `--phase review` prints `Breach: ` followed by each.
- Addressed: Acceptance 2 and 3, on a `package.json` folder listing `@cucumber/cucumber`, `--phase build` prints `CS5.`, `CS6.` and `CS7.` and `--phase review` prints `Breach: ` followed by each; folders without Cucumber print none.
- Addressed: Acceptance 4 and 5, byte counts, columns, source rows, unchanged existing rules and `go test ./...`.
- Omitted as the request says: the rule about leaving suites, gates and earlier feature files to Kogen verification.

## Tests
- `AC9`, `AC10` and `AT13` reach a Go folder in build, doctor and as breaches in review: scenario "A Go folder gets AC9, AC10 and AT13" (scenario)
- `CS5`, `CS6` and `CS7` reach a Cucumber folder in build and review and no other folder: scenario "Only a Cucumber folder gets CS5, CS6 and CS7" (scenario)
- `INDEX.tsv` rows and `SOURCES.md` rows record the new rules: scenario "INDEX.tsv and SOURCES.md record the new rules" (integration)
- Existing rules stay word for word: scenario "The existing rules stay as they are and the tests pass" (regression)
- The Go tests of the rules command keep passing: configured check `go-test` (existing)

## Feasibility
- none
