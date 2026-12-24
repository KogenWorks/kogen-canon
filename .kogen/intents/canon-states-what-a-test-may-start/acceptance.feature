Feature: The canon states what a test may start
  This feature runs the built kogen-canon rules command on fixture folders and
  reads the rule file, its index row and its source rows.

  Scenario: An Elixir folder gets the two rules and a Go folder gets neither
    Given canon-states-what-a-test-may-start: a folder with only the file "mix.exs" containing "defmodule Demo.MixProject do end"
    And canon-states-what-a-test-may-start: a folder with only the file "go.mod" containing "module example.com/demo"
    When canon-states-what-a-test-may-start: I run kogen-canon rules on each folder in the phases build, review and doctor
    Then canon-states-what-a-test-may-start: for the folder with "mix.exs" the phases build and doctor each print exactly one line equal to each of these rules:
      """
      EX7. A test of the product suite has the product as its subject. Test helpers, lint settings and build scripts get their own check, run when they change, not ExUnit tests in the product suite; a tool that is the product is tested as the product.
      EX8. A test runs in the test VM. Start another VM or a program only for what cannot be had there (a restart, a separate OS environment, independent writers, the packaged install, a program the product itself runs, node-wide state no argument can replace), once for the tests that can share it. The test body states the assertions: code that must run in the other VM returns what it saw, and the test checks it.
      """
    And canon-states-what-a-test-may-start: for the folder with "mix.exs" the phases review and doctor each print exactly one line equal to "Breach: " followed by each of these rules:
      """
      EX7. A test of the product suite has the product as its subject. Test helpers, lint settings and build scripts get their own check, run when they change, not ExUnit tests in the product suite; a tool that is the product is tested as the product.
      EX8. A test runs in the test VM. Start another VM or a program only for what cannot be had there (a restart, a separate OS environment, independent writers, the packaged install, a program the product itself runs, node-wide state no argument can replace), once for the tests that can share it. The test body states the assertions: code that must run in the other VM returns what it saw, and the test checks it.
      """
    And canon-states-what-a-test-may-start: for the folder with "go.mod" no phase prints a line that starts with "EX7." or "EX8.", with or without "Breach: " before it

  Scenario: The rule file keeps EX1 to EX6 and gains EX7 and EX8 after them
    Then canon-states-what-a-test-may-start: the file "rules/elixir/exunit.md" begins with these lines:
      """
      - EX1. Tests run in parallel by default; keep modules `async: true`.
      - EX2. Remove node-wide state before grouping around it: pass values as arguments, use test-unique names, or start shared processes once in `test_helper.exs`; put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group.
      - EX3. Start processes with `start_supervised!/1`, not `start_link` plus `on_exit`.
      - EX4. `on_exit` runs in another process; capture the test pid first and do not use `self()`.
      - EX5. Inside a test, do not put a short or default time limit on a wait that only reads process state or looks something up (for example `:sys.get_state(pid, :infinity)` instead of `:sys.get_state(pid)`); the ExUnit test timeout is the guard against a real hang — remove inner limits, never raise them (this does not change the bounded barrier waits of race tests in step 4 of `recipes/ecto/isolate-sandbox-owners.md`).
      - EX6. A test run that starts its own PostgreSQL or other processes stops them and removes its folder on every exit, including SIGKILL; see recipe `test-run-leaves-nothing-behind`.
      - EX7. A test of the product suite has the product as its subject. Test helpers, lint settings and build scripts get their own check, run when they change, not ExUnit tests in the product suite; a tool that is the product is tested as the product.
      - EX8. A test runs in the test VM. Start another VM or a program only for what cannot be had there (a restart, a separate OS environment, independent writers, the packaged install, a program the product itself runs, node-wide state no argument can replace), once for the tests that can share it. The test body states the assertions: code that must run in the other VM returns what it saw, and the test checks it.
      """
    And canon-states-what-a-test-may-start: the INDEX.tsv row of "rules/elixir/exunit.md" keeps the globs "test/**,*_test.exs" and the keywords "async,group,start_supervised,on_exit"

  Scenario: INDEX.tsv and SOURCES.md record the two rules
    Then canon-states-what-a-test-may-start: the INDEX.tsv row of "rules/elixir/exunit.md" states the size of the file
    And canon-states-what-a-test-may-start: the INDEX.tsv row of "rules/elixir/exunit.md" has these check columns:
      | column                   | value |
      | check_could_replace      | EX1:none;EX2:KogenCredo SharedResourceGroup,SingletonTestGroup;EX3:grep for start_link in test;EX4:none;EX7:none;EX8:none |
      | model_follows_unprompted | EX1:no;EX2:no;EX3:no;EX4:unknown;EX7:unknown;EX8:unknown |
    And canon-states-what-a-test-may-start: SOURCES.md has exactly one row for each of "EX7" and "EX8", with the source "test audit of 23 December 2026"

  Scenario: The repository's own checks pass
    Then canon-states-what-a-test-may-start: make check passes in the repository
