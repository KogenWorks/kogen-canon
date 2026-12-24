Feature: Go test cache rule and slow-test recipe require fixed TMPDIR and GOCACHE
  This feature checks rules/go/tests.md, recipes/go/fix-slow-or-flaky-go-tests.md, rules/any/ci.md,
  INDEX.tsv, SOURCES.md and the built kogen-canon rules command on a Go fixture repository.

  Scenario: GT9 in rules/go/tests.md and step 6 in the Go slow-test recipe document fixed TMPDIR and GOCACHE
    Then go-test-cache-needs-fixed-tmpdir: "rules/go/tests.md" defines rule "GT9" covering fixed TMPDIR and GOCACHE for go test caching
    And go-test-cache-needs-fixed-tmpdir: "rules/go/tests.md" keeps its five existing lines word for word:
      """
      - GT1. Table-driven: a `[]struct{name string; ...}` and `t.Run(tc.name, ...)` per case. Check: `grep -c 't.Run(' *_test.go`
      - GT3. Files via `t.TempDir()`, cleanup via `t.Cleanup`, helpers start with `t.Helper()`.
      - GT4. Compare errors with `errors.Is`/`errors.As`, never message text.
      - GT6. Failure messages say `got` and `want`.
      - GT8. Stub at an interface the consumer declares; no mocking library.
      """
    And go-test-cache-needs-fixed-tmpdir: "recipes/go/fix-slow-or-flaky-go-tests.md" has a step 6 of one or two sentences about checking TMPDIR first
    And go-test-cache-needs-fixed-tmpdir: "recipes/go/fix-slow-or-flaky-go-tests.md" keeps steps 1 to 5 word for word:
      """
      1. `go test -race -count=1 ./... -run X`; for flakes `-count=200 -run X`.
      2. Slowest: `go test -json ./... | jq -r 'select(.Elapsed>1)|[.Package,.Test,.Elapsed]|@tsv'`.
      3. Replace `time.Sleep` with a channel, `context` or deadline poll.
      4. Add `t.Parallel()` after removing shared package variables; use `t.TempDir()` for files.
      5. `t.Setenv` forbids `t.Parallel()`; pass the value in as a parameter instead.
      """
    And go-test-cache-needs-fixed-tmpdir: "rules/any/ci.md" stays unchanged:
      """
      - AI2. Make tests faster, split, then parallel, before adding runners, shards or timeouts.
      - AI3. Never exclude tests or drop a lint check to get green; report it as coverage loss.
      - AI4. State a speedup only from the same gate, runner and cache state before and after.
      """

  Scenario: kogen-canon rules delivers GT9 and the updated recipe to Go projects
    Given go-test-cache-needs-fixed-tmpdir: a fixture Go repository with "go.mod"
    And go-test-cache-needs-fixed-tmpdir: a task file containing:
      """
      Speed up a slow Go test suite.
      """
    When go-test-cache-needs-fixed-tmpdir: I run kogen-canon rules on the repository with phase "build"
    And go-test-cache-needs-fixed-tmpdir: I run kogen-canon rules on the repository with phase "review"
    And go-test-cache-needs-fixed-tmpdir: I run kogen-canon rules on the repository with phase "build" and the task file
    Then go-test-cache-needs-fixed-tmpdir: phase "build" exits 0 and prints a "GT9" rule line containing "TMPDIR", "GOCACHE" and "go test"
    And go-test-cache-needs-fixed-tmpdir: phase "review" exits 0 and prints a "Breach: GT9." line containing "TMPDIR", "GOCACHE" and "go test"
    And go-test-cache-needs-fixed-tmpdir: phase "review" prints no line starting with "Recipe "
    And go-test-cache-needs-fixed-tmpdir: the task build run exits 0 and prints "Recipe fix-slow-or-flaky-go-tests" with a step 6 containing "TMPDIR"

  Scenario: INDEX.tsv byte counts and SOURCES.md rows match the updated files
    Then go-test-cache-needs-fixed-tmpdir: the INDEX.tsv row of "rules/go/tests.md" has the exact file byte count and keeps stack "go", globs "*_test.go", keywords "go test,t.Run,table,t.Parallel,TempDir,-run,-count=1,cache" and kind "rules"
    And go-test-cache-needs-fixed-tmpdir: the INDEX.tsv row of "recipes/go/fix-slow-or-flaky-go-tests.md" has the exact file byte count and keeps stack "go", globs "*_test.go", keywords "slow,flaky,race,Sleep,ps -A,PATH" and kind "recipes"
    And go-test-cache-needs-fixed-tmpdir: "SOURCES.md" has a table row for "GT9" and keeps rows for "GT1, GT3, GT4, GT6, GT8"
