Feature: Remove short inner timeouts from test waits
  This feature checks rules/elixir/exunit.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on an Elixir fixture repository.

  Scenario: EX5 in rules/elixir/exunit.md removes inner timeouts on state-read waits
    Then no-short-inner-timeout-in-test-waits: "rules/elixir/exunit.md" defines rule "EX5" forbidding short inner timeouts on state-read waits and preserving bounded race-test barriers
    And no-short-inner-timeout-in-test-waits: "rules/elixir/exunit.md" keeps its four existing lines word for word:
      """
      - EX1. Tests run in parallel by default; keep modules `async: true`.
      - EX2. Remove node-wide state before grouping around it: pass values as arguments, use test-unique names, or start shared processes once in `test_helper.exs`; put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group.
      - EX3. Start processes with `start_supervised!/1`, not `start_link` plus `on_exit`.
      - EX4. `on_exit` runs in another process; capture the test pid first and do not use `self()`.
      """

  Scenario: kogen-canon rules delivers EX5 to Elixir projects in build and review
    Given no-short-inner-timeout-in-test-waits: a fixture repository with "mix.exs"
    When no-short-inner-timeout-in-test-waits: I run kogen-canon rules on the repository with phases "build" and "review"
    Then no-short-inner-timeout-in-test-waits: phase "build" exits 0 and prints an "EX5" rule line containing ":sys.get_state(pid, :infinity)"
    And no-short-inner-timeout-in-test-waits: phase "review" exits 0 and prints a "Breach: EX5." line containing ":sys.get_state(pid, :infinity)"
    And no-short-inner-timeout-in-test-waits: phase "review" prints no line starting with "Recipe "

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then no-short-inner-timeout-in-test-waits: the INDEX.tsv row of "rules/elixir/exunit.md" has the exact file byte count and keeps stack "elixir", globs "test/**,*_test.exs", keywords "async,group,start_supervised,on_exit" and kind "rules"
    And no-short-inner-timeout-in-test-waits: "SOURCES.md" has a table row for "EX5" and keeps rows for "EX2, EX3, EX4"
