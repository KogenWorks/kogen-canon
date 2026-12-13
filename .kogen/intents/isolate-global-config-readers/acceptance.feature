Feature: The shared-state recipe finds indirect readers of global configuration
  This feature builds kogen-canon, runs its rules command on a fixture Elixir repository with a task about async
  ExUnit tests that fail because another module sets an application-wide provider, and observes the recipe lines the
  binary prints and the INDEX.tsv rows.

  Background:
    Given isolate-global-config-readers: a fixture Elixir repository
    And isolate-global-config-readers: a task file containing:
      """
      An async ExUnit test expecting unconfigured sees pending because another async module sets an application-wide transcription provider with Application.put_env. Serialize the shared global state with groups.
      """
    When isolate-global-config-readers: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: The inventory includes indirect readers that expect missing configuration
    Then isolate-global-config-readers: the exit code is 0
    Then isolate-global-config-readers: step 2 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      indirect readers
      not only the writers
      expects missing configuration
      `Application.get_env`
      `System.get_env`
      helpers and background tasks
      """

  Scenario: The recipe says what a database rollback cannot isolate
    Then isolate-global-config-readers: step 3 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      rolls back rows only
      cannot isolate
      application env
      OS environment
      named ETS
      processes started by a reader
      a test with its own transaction still sees another module's setting
      """

  Scenario: The control holds a harmless fake, observes the unconfigured reader and repeats after isolation
    Then isolate-global-config-readers: step 4 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      deterministically
      In the writer's scope hold a harmless fake
      run the unconfigured reader
      its result
      whether it started the fake
      Hold and release the writer with messages
      """
    Then isolate-global-config-readers: step 6 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      Repeat the same observation after isolation
      with the fake held in the writer's scope
      expect the unconfigured result and that the fake did not start
      """

  Scenario: Isolation uses explicit dependencies, an isolated peer or one narrow group for all conflicting modules
    Then isolate-global-config-readers: step 5 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      explicit argument
      isolated peer with its own SQL Sandbox transaction
      all conflicting readers and writers
      not only the writers
      the same narrow ExUnit `group:`
      other modules stay async
      """

  Scenario: Owned tasks finish before the original state, including absence, is restored
    Then isolate-global-config-readers: step 7 of the recipe "serialize-shared-state-with-groups" mentions these in order:
      """
      Restore state with `on_exit` that captures values first
      Wait for every task the test owns
      before restoring the original value
      Restore absence with `Application.delete_env` or `System.delete_env`
      """

  Scenario: Race and provider tests stay and no sleeps, retries, test removal or suite-wide serialization are advised
    Then isolate-global-config-readers: step 8 of the recipe "serialize-shared-state-with-groups" mentions each of:
      """
      Keep intentional race and provider tests
      """
    Then isolate-global-config-readers: every sentence of the recipe "serialize-shared-state-with-groups" that mentions sleeping, retrying, removing tests or serializing forbids it

  Scenario: The parallel ExUnit recipe links the guidance and keeps its other steps
    Then isolate-global-config-readers: step 5 of the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async. Group only modules that conflict on a resource.
      Include indirect readers, including tests that expect missing configuration, not only the writers
      `recipes/elixir/serialize-shared-state-with-groups.md`
      """
    Then isolate-global-config-readers: the recipe "parallelize-slow-exunit-suite" still contains each of:
      """
      4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
      7. Before enabling async, isolate each query count assertion
      14. Separate setup, external VM or daemon startup, async time and serial time
      """

  Scenario: Routing is unchanged and the byte sizes are current
    When isolate-global-config-readers: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And isolate-global-config-readers: I run kogen-canon rules on the repository with phase "review" and the task file
    Then isolate-global-config-readers: the recipe "serialize-shared-state-with-groups" printed for phase "doctor" equals the one printed for phase "build"
    And isolate-global-config-readers: phase "review" prints no line starting with "Recipe "
    Then isolate-global-config-readers: INDEX.tsv has one row of "recipes/elixir/serialize-shared-state-with-groups.md" with stack "elixir", globs "test/**" and keywords "put_env,group,global state"
    Then isolate-global-config-readers: INDEX.tsv has one row of "recipes/elixir/parallelize-slow-exunit-suite.md" with stack "elixir", globs "test/**" and keywords "slow tests,async,parallel,serialised,query count"
    Then isolate-global-config-readers: every recipe row of INDEX.tsv states the byte size of its file
