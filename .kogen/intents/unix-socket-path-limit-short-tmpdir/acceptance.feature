Feature: Short TMPDIR for Unix domain socket path limits
  This feature checks rules/any/tests.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Go and Elixir fixture repositories.

  Scenario: AT11 in rules/any/tests.md warns about socket path limits and short TMPDIR
    Then unix-socket-path-limit-short-tmpdir: "rules/any/tests.md" defines rule "AT11" after "AT9" warning about socket path limits and keeping TMPDIR short
    And unix-socket-path-limit-short-tmpdir: "rules/any/tests.md" keeps its seven existing lines word for word:
      """
      - AT1. A bug fix adds a test that fails without the fix.
      - AT2. Assert behavior a user or caller sees, not implementation or that a page loaded.
      - AT3. Never assert a value computed from the same source as the code under test (`len(x) == (len(x)-y)+y`); assert a literal.
      - AT7. A trimmed or rewritten test must still fail against a deliberately broken implementation.
      - AT8. Tests do not touch the network, the real clock or the working directory of other tests; stub at the boundary.
      - AT9. Tests and tooling write temporary files under the environment temp directory (`TMPDIR`, `System.tmp_dir!/0`, `t.TempDir()`), never a hard-coded `/tmp`.
      - AT10. A test run that executed zero tests is not a pass, and exit code 0 alone is not enough; parse the test command summary and fail when the executed count is 0 (it must be above zero) or add one real test before saying tests pass (watch for `NO TESTS RAN`, `no test files`, `Executed 0 tests`, and a Rails run of 0 tests).
      """

  Scenario: kogen-canon rules delivers AT11 to Go and Elixir projects in build and review
    Given unix-socket-path-limit-short-tmpdir: a fixture repository with "go.mod"
    And unix-socket-path-limit-short-tmpdir: a second fixture repository with "mix.exs"
    When unix-socket-path-limit-short-tmpdir: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then unix-socket-path-limit-short-tmpdir: both repositories in phase "build" exit 0 and print an "AT11" rule line containing "{:error, :einval}", "104" and "108"
    And unix-socket-path-limit-short-tmpdir: both repositories in phase "review" exit 0 and print a "Breach: AT11." line containing "{:error, :einval}", "104" and "108"
    And unix-socket-path-limit-short-tmpdir: both repositories in phase "review" print no line starting with "Recipe "

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then unix-socket-path-limit-short-tmpdir: the INDEX.tsv row of "rules/any/tests.md" has the exact file byte count and keeps stack "any", globs "test/**,*_test.*,*.test.*", keywords "test,assert,regression,skip" and kind "rules"
    And unix-socket-path-limit-short-tmpdir: "SOURCES.md" has a table row for "AT11" and keeps rows for "AT1, AT2, AT3, AT7, AT8, AT10"
