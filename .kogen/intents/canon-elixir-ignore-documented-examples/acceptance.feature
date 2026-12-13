Feature: Elixir checks ignore documented examples and keep real findings
  This feature runs the actual kogen-canon check command on Elixir fixture repositories that mix documented examples in comments and heredocs with real environment calls and real serial test modules.

  Scenario: A clean Mix repository with documented examples has no findings
    Given canon-elixir-ignore-documented-examples: a repository file "mix.exs" containing:
      """
      defmodule Clean.MixProject do
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "lib/clean.ex" containing:
      """
      defmodule Clean do
        # Reads System.get_env("EXAMPLE") only in this comment
        @moduledoc "Mix.env() is mentioned here, not called"

        def run, do: :ok
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/clean_test.exs" containing:
      """
      defmodule CleanTest do
        use ExUnit.Case, async: true

        @moduledoc '''
        Example of a module declaration:

            use ExUnit.Case
        '''

        test "runs" do
          assert Clean.run() == :ok
        end
      end
      """
    When canon-elixir-ignore-documented-examples: I run the check command
    Then canon-elixir-ignore-documented-examples: the exit code is 0
    And canon-elixir-ignore-documented-examples: there are no findings

  Scenario: Real environment calls stay findings and Config and Release modules stay exempt
    Given canon-elixir-ignore-documented-examples: a repository file "mix.exs" containing:
      """
      defmodule Env.MixProject do
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "lib/real.ex" containing:
      """
      defmodule Real do
        # System.get_env("EXAMPLE") in a comment
        @moduledoc "Mix.env() in docs"
        def a, do: System.get_env("A") # real call, System.get_env("EXAMPLE")
        def b do
          Mix.env() # trailing comment
        end
        @doc '''
        Mix.env()
        '''
        def c, do: :ok
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "lib/real/config.ex" containing:
      """
      defmodule Real.Config do
        def a, do: System.get_env("C")
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "lib/real/release.ex" containing:
      """
      defmodule Real.Release do
        # System.get_env("EXAMPLE")
        def a, do: Mix.env()
      end
      """
    When canon-elixir-ignore-documented-examples: I run the check command
    Then canon-elixir-ignore-documented-examples: the findings are exactly:
      | elixir-env-in-lib lib/real.ex:4 |
      | elixir-env-in-lib lib/real.ex:6 |

  Scenario: Unlisted serial modules stay findings while async, multiline async and listed modules pass
    Given canon-elixir-ignore-documented-examples: a repository file "mix.exs" containing:
      """
      defmodule Serial.MixProject do
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/serial_reasons.txt" containing:
      """
      test/listed_test.exs needs global state
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/listed_test.exs" containing:
      """
      defmodule ListedTest do
        use ExUnit.Case, async: false
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/multiline_test.exs" containing:
      """
      defmodule MultilineTest do
        use ExUnit.Case,
          async: true
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/after_doc_test.exs" containing:
      """
      defmodule AfterDocTest do
        @moduledoc '''
            use ExUnit.Case
            use ExUnit.Case, async: true
        '''
        use ExUnit.Case
      end
      """
    And canon-elixir-ignore-documented-examples: a repository file "test/beside_comment_test.exs" containing:
      """
      defmodule BesideCommentTest do
        use ExUnit.Case, async: false # async: true
      end
      """
    When canon-elixir-ignore-documented-examples: I run the check command
    Then canon-elixir-ignore-documented-examples: the findings are exactly:
      | exunit-serial-without-reason test/after_doc_test.exs:6 |
      | exunit-serial-without-reason test/beside_comment_test.exs:2 |
