Feature: Absence assertions avoid loose matches on generated text
  This feature checks rules/any/tests.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Go and Elixir fixture repositories.

  Scenario: AT12 in rules/any/tests.md warns against loose absence assertions on generated text
    Then absence-assert-avoids-generated-text: "rules/any/tests.md" defines rule "AT12" after "AT11" warning against loose absence assertions on generated text
    And absence-assert-avoids-generated-text: "rules/any/tests.md" keeps its eight existing lines word for word:
      """
      - AT1. A bug fix adds a test that fails without the fix.
      - AT2. Assert behavior a user or caller sees, not implementation or that a page loaded.
      - AT3. Never assert a value computed from the same source as the code under test (`len(x) == (len(x)-y)+y`); assert a literal.
      - AT7. A trimmed or rewritten test must still fail against a deliberately broken implementation.
      - AT8. Tests do not touch the network, the real clock or the working directory of other tests; stub at the boundary.
      - AT9. Tests and tooling write temporary files under the environment temp directory (`TMPDIR`, `System.tmp_dir!/0`, `t.TempDir()`), never a hard-coded `/tmp`.
      - AT10. A test run that executed zero tests is not a pass, and exit code 0 alone is not enough; parse the test command summary and fail when the executed count is 0 (it must be above zero) or add one real test before saying tests pass (watch for `NO TESTS RAN`, `no test files`, `Executed 0 tests`, and a Rails run of 0 tests).
      - AT11. A Unix domain socket path is limited to 104 bytes on macOS and 108 on Linux; a deep `TMPDIR` makes tests that create sockets (daemons, PostgreSQL socket directories, runtime tests) fail with `{:error, :einval}`, so keep `TMPDIR` short (for example, a symlink to a short path).
      """

  Scenario: kogen-canon rules delivers AT12 to Go and Elixir projects in build and review
    Given absence-assert-avoids-generated-text: a fixture repository with "go.mod"
    And absence-assert-avoids-generated-text: a second fixture repository with "mix.exs"
    When absence-assert-avoids-generated-text: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then absence-assert-avoids-generated-text: both repositories in phase "build" exit 0 and print an "AT12" rule line containing "generated value", "case-insensitive" and "random id"
    And absence-assert-avoids-generated-text: both repositories in phase "review" exit 0 and print a "Breach: AT12." line containing "generated value", "case-insensitive" and "random id"
    And absence-assert-avoids-generated-text: both repositories in phase "review" print no line starting with "Recipe "

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then absence-assert-avoids-generated-text: the INDEX.tsv row of "rules/any/tests.md" has the exact file byte count and keeps stack "any", globs "test/**,*_test.*,*.test.*", keywords "test,assert,regression,skip" and kind "rules"
    And absence-assert-avoids-generated-text: "SOURCES.md" has a table row for "AT12" and keeps rows for "AT1, AT2, AT3, AT7, AT8, AT10, AT11"
