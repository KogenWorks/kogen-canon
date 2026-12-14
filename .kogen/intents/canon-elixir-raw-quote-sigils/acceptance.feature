Feature: Handwritten database calls and quote-delimited Elixir sigils
  This feature replaces ordinary quotedOrComment handling for the raw
  forms ~S"...", ~S'...', ~C"...", and ~C'...'. The escaping forms
  ~s"...", ~s'...', ~c"...", and ~c'...' keep escaped quotes inside
  the sigil. A backslash before the closer in raw ~S"...\" and
  ~C'...\' does not keep the sigil open. The example tables spell
  a source backslash as two backslashes: ~S"foo\" must leave the
  following Repo.start_link() visible, while ~S"Repo.start_link()\"
  must not produce a finding.

  Background:
    Given canon-elixir-raw-quote-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-elixir-raw-quote-sigils: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario Outline: Report a real call after a raw quote and ignore text after an escaped quote
    Given canon-elixir-raw-quote-sigils: a repository file "test/a_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        test "sigil boundaries" do
          _escaped = <escaping>
          _raw = <raw>
          Repo.start_link()
          _tail = <tail>
        end
      end
      """
    When canon-elixir-raw-quote-sigils: I run the check command
    Then canon-elixir-raw-quote-sigils: the check exits 1 with exactly these handwritten database output lines:
      """
      handwritten-test-db test/a_test.exs:6 test manages its own database connection
      handwritten-test-db: 1
      """

    Examples:
      | escaping                         | raw       | tail   |
      | ~s"foo\\" Repo.start_link()"     | ~S"foo\\" | "tail" |
      | ~s'foo\\' Repo.start_link()'     | ~S'foo\\' | 'tail' |
      | ~c"foo\\" Repo.start_link()"     | ~C"foo\\" | "tail" |
      | ~c'foo\\' Repo.start_link()'     | ~C'foo\\' | 'tail' |

  Scenario Outline: Ignore call text inside a raw quote-delimited sigil
    Given canon-elixir-raw-quote-sigils: a repository file "test/b_test.exs" containing:
      """
      defmodule App.RawCTest do
        use ExUnit.Case, async: true
        _raw = <raw>
      end
      """
    When canon-elixir-raw-quote-sigils: I run the check command
    Then canon-elixir-raw-quote-sigils: the check exits 0 with exactly these handwritten database output lines:
      """
      handwritten-test-db: 0
      """

    Examples:
      | raw                      |
      | ~S"Repo.start_link()\\"  |
      | ~S'Repo.start_link()\\'  |
      | ~C"Repo.start_link()\\"  |
      | ~C'Repo.start_link()\\'  |
