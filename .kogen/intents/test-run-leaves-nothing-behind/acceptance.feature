Feature: Elixir test runs leave no processes or folders behind
  This feature verifies recipes/elixir/test-run-leaves-nothing-behind.md, rule EX6 in rules/elixir/exunit.md,
  INDEX.tsv, SOURCES.md and the built kogen-canon rules command on an Elixir fixture repository.

  Scenario: Recipe and ExUnit rule document cleanup on every exit including SIGKILL
    Then test-run-leaves-nothing-behind: "recipes/elixir/test-run-leaves-nothing-behind.md" exists and covers after_suite order, owner-pid watcher, no process-group kill and SIGKILL verification
    And test-run-leaves-nothing-behind: "rules/elixir/exunit.md" defines rule "EX6" requiring cleanup on every exit including SIGKILL and naming "test-run-leaves-nothing-behind"
    And test-run-leaves-nothing-behind: "rules/elixir/exunit.md" keeps its five existing lines word for word:
      """
      - EX1. Tests run in parallel by default; keep modules `async: true`.
      - EX2. Remove node-wide state before grouping around it: pass values as arguments, use test-unique names, or start shared processes once in `test_helper.exs`; put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group.
      - EX3. Start processes with `start_supervised!/1`, not `start_link` plus `on_exit`.
      - EX4. `on_exit` runs in another process; capture the test pid first and do not use `self()`.
      - EX5. Inside a test, do not put a short or default time limit on a wait that only reads process state or looks something up (for example `:sys.get_state(pid, :infinity)` instead of `:sys.get_state(pid)`); the ExUnit test timeout is the guard against a real hang — remove inner limits, never raise them (this does not change the bounded barrier waits of race tests in step 4 of `recipes/ecto/isolate-sandbox-owners.md`).
      """

  Scenario: kogen-canon rules routes EX6 and the recipe for Elixir projects
    Given test-run-leaves-nothing-behind: a fixture repository with "mix.exs"
    And test-run-leaves-nothing-behind: a task file describing tests that start their own PostgreSQL and leave orphan processes behind
    When test-run-leaves-nothing-behind: I run kogen-canon rules on the repository for phases "build" and "review" with that task file
    Then test-run-leaves-nothing-behind: phase "build" exits 0 and prints "EX6." and "Recipe test-run-leaves-nothing-behind:"
    And test-run-leaves-nothing-behind: phase "review" exits 0, prints "Breach: EX6." and prints no line starting with "Recipe "
    And test-run-leaves-nothing-behind: phase "build" with an unrelated task prints "EX6." and omits "Recipe test-run-leaves-nothing-behind:"

  Scenario: INDEX.tsv byte counts and SOURCES.md row stay current
    Then test-run-leaves-nothing-behind: INDEX.tsv has a row for "recipes/elixir/test-run-leaves-nothing-behind.md" with stack "elixir", globs "test/**", kind "recipes" and the exact file byte count
    And test-run-leaves-nothing-behind: INDEX.tsv keeps the row of "rules/elixir/exunit.md" with stack "elixir", globs "test/**,*_test.exs", keywords "async,group,start_supervised,on_exit", kind "rules" and the exact file byte count
    And test-run-leaves-nothing-behind: "SOURCES.md" has a table row for "EX6" and keeps rows for "EX2, EX3, EX4, EX5"
