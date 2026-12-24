Feature: Canon records the lessons of a fast Elixir check
  This feature reads the canon files and runs the built kogen-canon rules
  command on a folder that holds only an empty mix.exs.

  Scenario: The recipe file holds exactly the requested text
    Then record-fast-elixir-check-lessons: the file "recipes/elixir/fast-elixir-check.md" holds exactly these lines:
      """
      1. Run the independent steps of the check side by side and report every step. Give packaging or a release build a step of its own beside the tests.
      2. Give the check its own Mix `build_path`, so a plain `mix test` does not force a recompile (19 s saved).
      3. Compile the test files with the application and run them from the compiled modules in one VM (68.7 to 49.3 s). Such a runner can also run the tests of an asynchronous module concurrently and start the tests that only wait first (test step 18.4 to 13.9 s). It relies on ExUnit internals: check after every Elixir upgrade that it runs the same number of tests as `mix test`.
      4. If async tests wait on each other in one shared database and distinct keys (recipe diagnose-lock-contention) do not remove the wait, give each pool connection its own copy of the migrated database, made once per run (125 of 173 s of statement time was waiting). On a suite limited by CPU this alone changed nothing.
      5. Start a migration test from a database migrated once to the version before the one under test, not from empty.
      6. A lint run can skip unchanged clean files for checks that read only that file. A check that compares files, reads the disk, compiled modules, the environment or the date still sees every file (lint step 17.4 to about 3 s).
      7. On macOS, hard-link an installed executable that already ran instead of copying it for each case; a new copy is scanned again (package cases 8.5 to 2.5 s).
      8. Set `ELIXIR_ERL_OPTIONS="+sbwt none +sbwtdcpu none +sbwtdio none"` for the check (CPU time 79 to 52 core-seconds, wall time unchanged). Choose scheduler limits and `max_cases` by measuring on the machine that runs the check; do not copy them from another project.
      9. Keep only cuts that show in repeated runs (recipe measure-test-suite-improvements), and write down what each gives up.
      """

  Scenario: The build rules of a Mix folder hold the new recipe
    Given record-fast-elixir-check-lessons: a folder with only an empty "mix.exs"
    When record-fast-elixir-check-lessons: I run kogen-canon rules on the folder in the phase "build"
    Then record-fast-elixir-check-lessons: it exits 0 and a line starting with "Recipe fast-elixir-check:" contains "give each pool connection its own copy of the migrated database"

  Scenario: The index lists the new recipe
    Then record-fast-elixir-check-lessons: INDEX.tsv has one row for "recipes/elixir/fast-elixir-check.md" with stack "elixir", kind "recipes", globs "Makefile,mix.exs,test/**", keywords "slow check,make check,check time" and the byte count of the file

  Scenario: The recipe notes name the source of the new recipe
    Then record-fast-elixir-check-lessons: one sentence outside the table rows of "SOURCES.md" contains "fast-elixir-check" and "two measured speed-up steps of 24 December 2026"
