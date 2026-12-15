Feature: Recognize line-start closers in lowercase Elixir heredoc sigils
  This feature checks synthetic Elixir files through the real canon CLI without evaluating the source.

  Scenario Outline: Ignore literal environment calls after midline triples
    Given canon-elixir-heredoc-sigil-line-start: the library source is:
      ```
      defmodule App.Worker do
        @text ~s<triple>
        example <triple>

        System.get_env("NOT_LIVE")
        <triple>
      end
      ```
    When canon-elixir-heredoc-sigil-line-start: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-line-start: the check exits 0 with exactly this environment output:
      ```
      elixir-env-in-lib: 0
      ```

    Examples:
      | triple |
      | """    |
      | '''    |

  Scenario Outline: Report live code after a space-indented closer
    Given canon-elixir-heredoc-sigil-line-start: the library source is:
      ```
      defmodule App.Worker do
        @text ~s<triple>
        example <triple>
        <triple>
        def run, do: System.get_env("LIVE_CALL")
      end
      ```
    When canon-elixir-heredoc-sigil-line-start: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-line-start: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      ```

    Examples:
      | triple |
      | """    |
      | '''    |

  Scenario Outline: Report live code after a tab-indented closer
    Given canon-elixir-heredoc-sigil-line-start: the library source is:
      ```
      defmodule App.Worker do
        @text ~s<triple>
        example <triple>
      	<triple>
        def run, do: System.get_env("LIVE_CALL")
      end
      ```
    When canon-elixir-heredoc-sigil-line-start: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-line-start: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      ```

    Examples:
      | triple |
      | """    |
      | '''    |

  Scenario Outline: Report interpolation after a midline triple and code after an unindented closer
    Given canon-elixir-heredoc-sigil-line-start: the library source is:
      ```
      defmodule App.Worker do
        @text ~s<triple>
        example <triple>
        #{System.get_env("LIVE_CALL")}
        System.get_env("NOT_LIVE")
      <triple>
        def run, do: System.get_env("LIVE_CALL")
      end
      ```
    When canon-elixir-heredoc-sigil-line-start: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-line-start: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:7 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      ```

    Examples:
      | triple |
      | """    |
      | '''    |
