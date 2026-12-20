Feature: Go slow-test recipe warns against polling ps -A on a timer
  This feature checks recipes/go/fix-slow-or-flaky-go-tests.md, INDEX.tsv
  and the built kogen-canon rules command on a Go fixture repository.

  Scenario: Step 7 of the Go slow-test recipe warns against polling ps -A and keeps steps 1 to 6
    Then go-code-must-not-poll-ps-on-a-timer: "recipes/go/fix-slow-or-flaky-go-tests.md" has a step 7 containing "ps -A", "ps -p <pid>" and "PATH"
    And go-code-must-not-poll-ps-on-a-timer: step 7 of "recipes/go/fix-slow-or-flaky-go-tests.md" advises tracking children by pid or asking "ps -p <pid>" and proving the share with a shim on "PATH"
    And go-code-must-not-poll-ps-on-a-timer: "recipes/go/fix-slow-or-flaky-go-tests.md" keeps steps 1 to 6 word for word:
      """
      1. `go test -race -count=1 ./... -run X`; for flakes `-count=200 -run X`.
      2. Slowest: `go test -json ./... | jq -r 'select(.Elapsed>1)|[.Package,.Test,.Elapsed]|@tsv'`.
      3. Replace `time.Sleep` with a channel, `context` or deadline poll.
      4. Add `t.Parallel()` after removing shared package variables; use `t.TempDir()` for files.
      5. `t.Setenv` forbids `t.Parallel()`; pass the value in as a parameter instead.
      6. First check that repeated runs share one fixed `TMPDIR` and `GOCACHE` before timing or speeding up a Go suite, because a per-run `TMPDIR` defeats the `go test` cache (see `GT9` and `AI4`).
      """

  Scenario: kogen-canon rules delivers the updated Go slow-test recipe for a ps -A task
    Given go-code-must-not-poll-ps-on-a-timer: a fixture Go repository with "go.mod"
    And go-code-must-not-poll-ps-on-a-timer: a task file containing:
      """
      Investigate a Go test package that is slow because code polls ps -A.
      """
    When go-code-must-not-poll-ps-on-a-timer: I run kogen-canon rules on the repository with phase "build" and the task file
    Then go-code-must-not-poll-ps-on-a-timer: the task build run exits 0 and prints "Recipe fix-slow-or-flaky-go-tests" containing "ps -p <pid>"

  Scenario: INDEX.tsv row of the Go slow-test recipe lists new keywords and exact byte count
    Then go-code-must-not-poll-ps-on-a-timer: the INDEX.tsv row of "recipes/go/fix-slow-or-flaky-go-tests.md" has stack "go", globs "*_test.go", kind "recipes", exact file byte count, and keywords containing "slow,flaky,race,Sleep,ps -A,PATH"
