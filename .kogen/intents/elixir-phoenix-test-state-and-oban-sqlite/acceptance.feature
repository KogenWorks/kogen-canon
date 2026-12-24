Feature: Elixir test state rules and Oban testing on SQLite
  This feature runs the built kogen-canon rules command on fixture folders and
  reads the canon files.

  Scenario: A Phoenix folder gets the three rules and a Go folder gets none
    Given elixir-phoenix-test-state-and-oban-sqlite: a folder "phoenix" with the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        defp deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    And elixir-phoenix-test-state-and-oban-sqlite: a folder "go" with the file "go.mod" containing:
      """
      module example.com/demo
      """
    And elixir-phoenix-test-state-and-oban-sqlite: a task file containing "Test the workers with Oban.Testing on SQLite."
    When elixir-phoenix-test-state-and-oban-sqlite: I run kogen-canon rules on every folder in the phases build, review and doctor, with and without the task file
    Then elixir-phoenix-test-state-and-oban-sqlite: every build run of "phoenix" prints each of these lines exactly once:
      """
      EX2. Remove node-wide state before grouping around it: pass values as arguments, use test-unique names, or start shared processes once in `test_helper.exs`; put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group.
      EY6. Run a single focused ExUnit test during edits with `mix test path/to/file_test.exs:LINE`.
      EY7. Assert nullable JSON keys with `Map.has_key?/2` or pattern matching rather than `get_in(...) == nil`, and assert write counts against raw stored rows rather than deduplicating query helpers.
      """
    And elixir-phoenix-test-state-and-oban-sqlite: every review run of "phoenix" prints each of these lines exactly once:
      """
      Breach: EX2. node-wide state not removed or shared across one multi-module group while keeping tests async.
      Breach: EY6. Run a single focused ExUnit test during edits with `mix test path/to/file_test.exs:LINE`.
      Breach: EY7. Assert nullable JSON keys with `Map.has_key?/2` or pattern matching rather than `get_in(...) == nil`, and assert write counts against raw stored rows rather than deduplicating query helpers.
      """
    And elixir-phoenix-test-state-and-oban-sqlite: no run of "go" prints any of "EX2, EY6, EY7, oban-on-sqlite"

  Scenario: The Oban on SQLite recipe gains step 7 and keeps steps 1 to 6
    Given elixir-phoenix-test-state-and-oban-sqlite: a folder "phoenix" with the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        defp deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    And elixir-phoenix-test-state-and-oban-sqlite: a task file containing "Test the workers with Oban.Testing on SQLite."
    When elixir-phoenix-test-state-and-oban-sqlite: I run kogen-canon rules on every folder in the phases build, review and doctor, with and without the task file
    Then elixir-phoenix-test-state-and-oban-sqlite: every build run of "phoenix" prints one line starting with "Recipe oban-on-sqlite: " and ending with:
      """
      7. In tests using `Oban.Testing`, pass `perform_job/3` explicit options engine: Oban.Engines.Lite and notifier: Oban.Notifiers.PG; `use Oban.Testing, repo: MyApp.Repo` alone defaults to `Oban.Engines.Basic` and `Oban.Notifiers.Postgres` and raises `expected :notifier`.
      """
    And elixir-phoenix-test-state-and-oban-sqlite: the file "recipes/elixir/oban-on-sqlite.md" contains exactly these lines:
      """
      1. Use the Lite engine with `ecto_sqlite3`: `config :my_app, Oban, engine: Oban.Engines.Lite, repo: MyApp.Repo, queues: [default: 10]`.
      2. Create the tables in a migration: `def up, do: Oban.Migration.up()` and `def down, do: Oban.Migration.down()`.
      3. Add `jason` as a dependency in `mix.exs`; it is not pulled in by Oban on SQLite.
      4. Set `busy_timeout: 5000` on the repo config to avoid `database is locked` errors.
      5. Verified: scheduling, queue limits, cancel, restart survival, retry then discard, unique.
      6. Not verified: Oban Web, one file shared with application tables under load, and the default notifier (the verification run used `Oban.Notifiers.PG`).
      7. In tests using `Oban.Testing`, pass `perform_job/3` explicit options engine: Oban.Engines.Lite and notifier: Oban.Notifiers.PG; `use Oban.Testing, repo: MyApp.Repo` alone defaults to `Oban.Engines.Basic` and `Oban.Notifiers.Postgres` and raises `expected :notifier`.
      """

  Scenario: The rule files hold the requested text and every other rule is unchanged
    Then elixir-phoenix-test-state-and-oban-sqlite: the file "rules/elixir/exunit.md" contains exactly these lines:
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
    And elixir-phoenix-test-state-and-oban-sqlite: the file "rules/elixir/exunit-stubs.md" contains exactly these lines:
      """
      - EY1. `capture_log` assertions match text only this test can log.
      - EY2. Stub HTTP with `Req.Test`; stub other boundaries with Mox, and `allow` spawned processes.
      - EY3. Group context tests with `describe "fun/arity"`; no test name restates the module.
      - EY4. Reproduce flakiness with the CI seed and `--repeat-until-failure`, then fix the cause.
      - EY5. A test file over about 30 s is split by describe into several async modules.
      - EY6. Run a single focused ExUnit test during edits with `mix test path/to/file_test.exs:LINE`.
      - EY7. Assert nullable JSON keys with `Map.has_key?/2` or pattern matching rather than `get_in(...) == nil`, and assert write counts against raw stored rows rather than deduplicating query helpers.
      """
    And elixir-phoenix-test-state-and-oban-sqlite: these files have these SHA-256 values:
      | file                          | sha256                                                           |
      | rules/phases.tsv              | ec18b8c0413c73d0b05a7bf1d5ecf384c0462ee816522092dc8cd1c2ace16c3c |
      | rules/phoenix/sandbox.md      | 539e3114e9b1ae21336e07ddb2531cfbb3c5ceb8305e1180ed7279c8d753af3f |
      | rules/phoenix/suite-speed.md  | b9908d7dbcc9dddc5f26d940fbd1f7622366f8808c6e5463bcb8897e1f76d43d |

  Scenario: INDEX.tsv and SOURCES.md record the change and the unit tests pass
    Then elixir-phoenix-test-state-and-oban-sqlite: INDEX.tsv states the byte size of each of these files:
      | rules/elixir/exunit.md           |
      | rules/elixir/exunit-stubs.md     |
      | recipes/elixir/oban-on-sqlite.md |
    And elixir-phoenix-test-state-and-oban-sqlite: INDEX.tsv has these values:
      | file                             | column                   | value |
      | rules/elixir/exunit.md           | check_could_replace      | EX1:none;EX2:KogenCredo SharedResourceGroup,SingletonTestGroup;EX3:grep for start_link in test;EX4:none;EX7:none;EX8:none |
      | rules/elixir/exunit.md           | keywords                 | async,group,start_supervised,on_exit |
      | rules/elixir/exunit-stubs.md     | keywords                 | capture_log,Req.Test,Mox,flaky,describe,mix test,Map.has_key? |
      | rules/elixir/exunit-stubs.md     | check_could_replace      | EY1:none;EY2:none;EY3:none;EY4:none;EY5:none;EY6:none;EY7:none |
      | rules/elixir/exunit-stubs.md     | model_follows_unprompted | EY1:no;EY2:no;EY3:no;EY4:no;EY5:no;EY6:no;EY7:no |
      | recipes/elixir/oban-on-sqlite.md | keywords                 | Oban,SQLite,ecto_sqlite3,database is locked,Oban.Testing,perform_job |
    And elixir-phoenix-test-state-and-oban-sqlite: SOURCES.md has exactly one row for each of "EX2, EY6, EY7"
    And elixir-phoenix-test-state-and-oban-sqlite: the SOURCES.md row of "EX2" names each of these:
      | SingletonTestGroup                     |
      | audit-20261223/tests-audit/report.md   |
    And elixir-phoenix-test-state-and-oban-sqlite: the SOURCES.md row of "EY7" names each of these:
      | test/halcyon_web/controllers/card_controller_test.exs:75  |
      | test/elixir_drops_web/live/drop_live/show_test.exs:110    |
    And elixir-phoenix-test-state-and-oban-sqlite: the command "go test ./..." passes in the repository
