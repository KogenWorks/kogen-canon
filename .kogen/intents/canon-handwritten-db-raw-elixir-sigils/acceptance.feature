Feature: Handwritten database calls after Elixir sigils

  Background:
    Given canon-handwritten-db-raw-elixir-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-handwritten-db-raw-elixir-sigils: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario: Report live database calls after raw sigils
    Given canon-handwritten-db-raw-elixir-sigils: a repository file "test/raw_s_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        test "raw string" do
          a = ~S(ends with \)
          Repo.start_link()
        end
      end
      """
    And canon-handwritten-db-raw-elixir-sigils: a repository file "test/raw_c_test.exs" containing:
      """
      defmodule App.RawCTest do
        use ExUnit.Case, async: true
        test "raw charlist" do
          a = ~C[a\]
          Repo.start_link()
        end
      end
      """
    When canon-handwritten-db-raw-elixir-sigils: I run the check command
    Then canon-handwritten-db-raw-elixir-sigils: the check exits 1 with exactly these handwritten database output lines:
      """
      handwritten-test-db test/raw_c_test.exs:5 test manages its own database connection
      handwritten-test-db test/raw_s_test.exs:5 test manages its own database connection
      handwritten-test-db: 2
      """

  Scenario: Ignore database call text after escaped delimiters in lowercase sigils
    Given canon-handwritten-db-raw-elixir-sigils: a repository file "test/lower_s_test.exs" containing:
      """
      defmodule App.LowerSTest do
        use ExUnit.Case, async: true
        test "interpolating string" do
          a = ~s(a\) Repo.start_link())
        end
      end
      """
    And canon-handwritten-db-raw-elixir-sigils: a repository file "test/lower_c_test.exs" containing:
      """
      defmodule App.LowerCTest do
        use ExUnit.Case, async: true
        test "interpolating charlist" do
          a = ~c[a\] Repo.start_link()]
        end
      end
      """
    When canon-handwritten-db-raw-elixir-sigils: I run the check command
    Then canon-handwritten-db-raw-elixir-sigils: the check exits 0 with exactly these handwritten database output lines:
      """
      handwritten-test-db: 0
      """
