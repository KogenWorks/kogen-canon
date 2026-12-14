Feature: Handwritten database calls after uppercase sigils

  Background:
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-handwritten-db-uppercase-sigil-escape: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario: Report the call after an uppercase string sigil
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "test/sample_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        _ = ~S(path\)
        MyApp.Repo.start_link()
      end
      """
    When canon-handwritten-db-uppercase-sigil-escape: I run kogen-canon check on the repository
    Then canon-handwritten-db-uppercase-sigil-escape: check exits 1 with these handwritten database lines:
      """
      handwritten-test-db test/sample_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Report the call after an uppercase word sigil
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "test/sample_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        _ = ~W[a\]
        MyApp.Repo.start_link()
      end
      """
    When canon-handwritten-db-uppercase-sigil-escape: I run kogen-canon check on the repository
    Then canon-handwritten-db-uppercase-sigil-escape: check exits 1 with these handwritten database lines:
      """
      handwritten-test-db test/sample_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Mask the body of a multi-letter uppercase sigil but not the following call
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "test/sample_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        _ = ~SQL[MyApp.Repo.start_link a\]
        MyApp.Repo.start_link()
      end
      """
    When canon-handwritten-db-uppercase-sigil-escape: I run kogen-canon check on the repository
    Then canon-handwritten-db-uppercase-sigil-escape: check exits 1 with these handwritten database lines:
      """
      handwritten-test-db test/sample_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Ignore a call after an escaped closer inside a lowercase sigil
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "test/sample_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        _ = ~s(a\) MyApp.Repo.start_link())
      end
      """
    When canon-handwritten-db-uppercase-sigil-escape: I run kogen-canon check on the repository
    Then canon-handwritten-db-uppercase-sigil-escape: check exits 0 with these handwritten database lines:
      """
      handwritten-test-db: 0
      """

  Scenario: Report the same call without a sigil
    Given canon-handwritten-db-uppercase-sigil-escape: a repository file "test/sample_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true

        MyApp.Repo.start_link()
      end
      """
    When canon-handwritten-db-uppercase-sigil-escape: I run kogen-canon check on the repository
    Then canon-handwritten-db-uppercase-sigil-escape: check exits 1 with these handwritten database lines:
      """
      handwritten-test-db test/sample_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """
