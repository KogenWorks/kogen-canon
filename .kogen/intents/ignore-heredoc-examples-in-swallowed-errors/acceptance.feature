Feature: Ignore Elixir heredoc examples when checking for swallowed errors
  This feature runs the actual kogen-canon check command on Elixir fixture repositories that mix real functions with heredoc examples of discarded errors.

  Scenario: A function whose only content is a heredoc example passes
    Given ignore-heredoc-examples-in-swallowed-errors: a repository file "mix.exs" containing:
      ```
      defmodule P.MixProject do
      end
      ```
    And ignore-heredoc-examples-in-swallowed-errors: a repository file "lib/demo.ex" containing:
      ```
      defmodule Demo do
        def instructions do
          """
          {:error, _reason} -> :error
          rescue
            _ -> :error
          """
        end
      end
      ```
    When ignore-heredoc-examples-in-swallowed-errors: I run the check command
    Then ignore-heredoc-examples-in-swallowed-errors: there are no swallowed-errors findings
    And ignore-heredoc-examples-in-swallowed-errors: the exit code is 0

  Scenario: Real discarded error tuple and rescue clauses are reported and other checks are unaffected
    Given ignore-heredoc-examples-in-swallowed-errors: a repository file "mix.exs" containing:
      ```
      defmodule P.MixProject do
      end
      ```
    And ignore-heredoc-examples-in-swallowed-errors: a repository file "lib/demo.ex" containing:
      ```
      defmodule Demo do
        def run(x) do
          case read(x) do
            {:error, _reason} -> :error
          end
        end

        def other(x) do
          risky(x)
        rescue
          _ -> :error
        end
      end
      ```
    And ignore-heredoc-examples-in-swallowed-errors: a repository file "lib/env.ex" containing:
      ```
      defmodule Env do
        def home, do: System.get_env("HOME")
      end
      ```
    When ignore-heredoc-examples-in-swallowed-errors: I run the check command
    Then ignore-heredoc-examples-in-swallowed-errors: the swallowed-errors findings are exactly, in order:
      | lib/demo.ex:4  |
      | lib/demo.ex:11 |
    And ignore-heredoc-examples-in-swallowed-errors: the elixir-env-in-lib findings are exactly, in order:
      | lib/env.ex:2 |
    And ignore-heredoc-examples-in-swallowed-errors: the exit code is 1

  Scenario: Real clauses before and after multibyte heredoc examples in the same function are reported at their lines
    Given ignore-heredoc-examples-in-swallowed-errors: a repository file "mix.exs" containing:
      ```
      defmodule P.MixProject do
      end
      ```
    And ignore-heredoc-examples-in-swallowed-errors: a repository file "lib/demo.ex" containing:
      ```
      defmodule Demo do
        def guide(x) do
          text = """
          naïve café 日本語
          {:error, _reason} -> :error
          rescue
            _ -> :error
          """
          case read(x) do
            {:error, _reason} -> {:error, text}
          end
        end

        def guide_rescue(x) do
          """
          例 ünï
          rescue
            _ -> :error
          """
          risky(x)
        rescue
          _ -> :error
        end

        def probe?(x) do
          """
          {:error, _reason} -> :error
          """
          risky(x)
        rescue
          _ -> false
        end

        def cleanup_all do
          risky()
        rescue
          _ -> :ok
        end

        def delay do
          risky()
        rescue
          _ -> 5_000
        end
      end
      ```
    When ignore-heredoc-examples-in-swallowed-errors: I run the check command
    Then ignore-heredoc-examples-in-swallowed-errors: the swallowed-errors findings are exactly, in order:
      | lib/demo.ex:10 |
      | lib/demo.ex:22 |
    And ignore-heredoc-examples-in-swallowed-errors: the exit code is 1

  Scenario: Multibyte heredoc examples alone pass
    Given ignore-heredoc-examples-in-swallowed-errors: a repository file "mix.exs" containing:
      ```
      defmodule P.MixProject do
      end
      ```
    And ignore-heredoc-examples-in-swallowed-errors: a repository file "lib/note.ex" containing:
      ```
      defmodule Note do
        def tips do
          """
          naïve café 日本語
          {:error, _reason} -> :error
          rescue
            _ -> :error
          """
        end

        def more do
          '''
          ünï 例
          _ -> :error
          '''
        end
      end
      ```
    When ignore-heredoc-examples-in-swallowed-errors: I run the check command
    Then ignore-heredoc-examples-in-swallowed-errors: there are no swallowed-errors findings
    And ignore-heredoc-examples-in-swallowed-errors: the exit code is 0
