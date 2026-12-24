# Add Go cleanup, file and test cache rules

Slug: go-coding-and-testing-rules
Model: not applicable — the change adds rule text and its index and source records; there is no state or interacting behavior
Acceptance:
- .kogen/intents/go-coding-and-testing-rules/acceptance.feature
- features/steps/go-coding-and-testing-rules__rules.js

Repository kogen-canon. `rules/go/code.md` has only GC2, GC6 and GC7, and `rules/go/tests.md` says neither how to run one focused Go test nor how reading external files defeats Go's test cache. Add GC8 to GC11 and GT10 with their INDEX.tsv and SOURCES.md records, so that `kogen-canon rules` hands them out for Go. The Build changes `rules/go/code.md`, `rules/go/tests.md`, `INDEX.tsv`, `SOURCES.md` and `rules_test.go`. Earlier Intents are history, but update the checks of theirs that this change makes false, and nothing else in their files; they are listed under Earlier Intents. No Go production code, coded check, recipe or README changes.

On a folder with `go.mod`, the build and doctor phases print GC8. to GC11. and GT10. verbatim without `- `, and `--phase review` and `--phase doctor` print `Breach: ` followed by each of them. `kogen-canon rules build/foo.go` prints the text of GC8. to GC11., and `kogen-canon rules build/foo_test.go` prints the text of GT10. A folder with only `mix.exs` or `project.yml` gets none of them.

## Rule text
Append to `rules/go/code.md` after GC7, verbatim:

```
- GC8. Propagate cleanup errors with `errors.Join` instead of discarding state-restore or teardown errors.
- GC9. Verify regular-file mode with `os.Lstat` (`Mode().IsRegular()`) before reading paths where symlinks are forbidden.
- GC10. Bind a local listener (`net.Listen`) before printing or returning its address, and flush HTTP responses before exiting the process.
- GC11. Never identify files or directories across delete-and-create operations by inode alone, because filesystems such as ext4 reuse freed inodes immediately.
```

Append to `rules/go/tests.md` after GT9, verbatim:

```
- GT10. Run one Go test by name during edits (the run flag with that test's name, together with `-count=1`), and pass `-count=1` (or keep fixtures inside the Go module) whenever a test reads files outside the module directory because `go test` caching ignores external paths.
```

## Index and sources
In `INDEX.tsv`, state the exact byte counts (`wc -c`) of both files and:
- row `rules/go/code.md`: append `GC8:none;GC9:none;GC10:none;GC11:none` to check_could_replace, `GC8:no;GC9:no;GC10:no;GC11:no` to model_follows_unprompted, and `errors.Join,Lstat,Listen,inode` to keywords;
- row `rules/go/tests.md`: append `GT9:none;GT10:none` and `GT9:no;GT10:no` (GT9 was missing), and `-run,-count=1,cache` to keywords.

`SOURCES.md` gets one table row for each of GC8, GC9, GC10, GC11 and GT10, naming these sources. The defects appeared in Reviews and test audits on 22–24 December 2026 and no existing Go check decides them.
- GC8: 23 Dec, `kogen-build` Review `build/review_retry.go:82`: a cleanup error from `restoreRoundIndex` was discarded instead of joined with `errors.Join`. Ignored `os.RemoveAll` errors are also catchable by `errcheck`/`golangci-lint` once enabled in repo checks.
- GC9: 23 Dec, `kogen-shaping` Review `shape/history.go:440`: `os.ReadFile` followed symlinks where only regular files were allowed, requiring `os.Lstat` and `Mode().IsRegular()`.
- GC10: 23 Dec, `kogen` Review `cli/native.go:274,301`: a local login command printed its sign-in URL before `127.0.0.1:1455` was open and exited before flushing the HTTP redirect response to the browser.
- GC11: 24 Dec, `kogen-shaping` Review `shape/external.go:499`: `isNew` identified directories by inode alone; on ext4 a newly created `scratch-copy` reused the inode of deleted `cache/`, causing `shape_untracked_remove_failed`.
- GT10: 23 Dec, `audit-20261223/test-selection/report.md`: `studio/cli` Go tests read `../../priv` outside the Go module; `go test` caches package results without tracking external paths, producing false cached passes. Also, the command that runs one named test without the cache appears only in the keyword-gated flaky recipe.

## Earlier Intents
Three recorded values become false and only those change: the Go folder sizes and SHA-256 values in `.kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature` and `.kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature`, and the `rules/go/tests.md` keywords value in `.kogen/intents/go-test-cache-needs-fixed-tmpdir/acceptance.feature`. The snapshot step of correct-sandbox-advisory-lock-guidance already fails today and stays as it is.

## Decisions
- GC8 to GC11 are appended after GC7 in rules/go/code.md and GT10 after GT9 in rules/go/tests.md, word for word as under Rule text; rules/phases.tsv gets no wording for them, so the review and doctor phases print `Breach: ` followed by the rule itself. (decision: D1, round 1) (evidence: rules.go; rules/go/code.md; rules/go/tests.md; rules/phases.tsv) (source: request)
- Unchanged: GC2, GC6, GC7, GT1, GT3, GT4, GT6, GT8, GT9, rules/phases.tsv, rules/checks.tsv, and all coded checks. The UTF-8 truncation defect is already drafted as coded check go-text-cut in k7 and is not part of this change. (decision: D2, round 1) (evidence: rules/go/code.md; rules/go/tests.md; rules/checks.tsv) (source: request)
- GC8 is a prose rule and no check is added, although ignored os.RemoveAll errors are also catchable by errcheck/golangci-lint once enabled in repo checks. (decision: D3, round 1) (evidence: rules/go/code.md) (source: request)
- The new code rules share the keywords of rules/go/code.md, so for a task that names context or interfaces they follow GC7. In TestRulesTaskOrder of rules_test.go, add GC8, GC9, GC10 and GC11 after GC7 in wantIDs and change nothing else, so that the unit tests stay green. (decision: D4, round 1) (evidence: rules_test.go; rules.go; INDEX.tsv) (source: request)
- Earlier Intents change only in the values this change makes false: the go.mod answers become 9519 bytes for build, 5355 for review and 14709 for doctor with their new SHA-256 values, and the tests.md keywords value gains -run,-count=1,cache. (decision: D5, round 1) (evidence: .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature; .kogen/intents/canon-drops-rules-that-decide-nothing/acceptance.feature; .kogen/intents/go-test-cache-needs-fixed-tmpdir/acceptance.feature) (source: request)

## Source comparison
- Addressed: Need 1 and 2 under Rule text and D1; Need 3 and 4 under Index and sources.
- Addressed: acceptance 1, 2 and 4 by the scenario on Go and other folders; 3 by the scenario on file names; 5 and 6 by the scenario on INDEX.tsv and SOURCES.md.
- Addressed: the unchanged list by D2 and the scenario on the exact rule files; the earlier Intents by D5.
- Conflicting: none.

## Tests
- A Go folder gets GC8 to GC11 and GT10 in build, review and doctor, and a mix.exs or project.yml folder gets none of them: scenario "A Go folder gets the new rules and other stacks do not" (scenario)
- Go source and test file names get the new rules of their kind: scenario "A Go file name gets the rules of its kind" (scenario)
- The two rule files gain exactly the new lines: scenario "The rule files keep their rules and gain exactly the new lines" (regression)
- INDEX.tsv and SOURCES.md record the new rules: scenario "INDEX.tsv and SOURCES.md record the new rules and the unit tests pass" (scenario)
- A task file that matches the code keywords orders the new rules after GC7: TestRulesTaskOrder in rules_test.go (unit)

## Feasibility
- none
