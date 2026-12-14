Feature: Find environment access in Elixir heredoc sigil interpolations

  Scenario: Double-quoted lowercase heredoc exposes only interpolation calls
    Given canon-elixir-heredoc-sigil-env: the library source is:
      ```
      defmodule App.Worker do
        @text ~s"""
        System.get_env("LITERAL")
        #{System.get_env("PORT")}
        #{System.fetch_env("HOST")}
        #{Mix.env()}
        """
      end
      ```
    When canon-elixir-heredoc-sigil-env: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-env: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:6 environment access outside a Config or Release module
      elixir-env-in-lib: 3
      ```

  Scenario: Single-quoted lowercase heredocs preserve module exemptions
    Given canon-elixir-heredoc-sigil-env: the library source is:
      ```
      defmodule App.Config do
        @config ~s'''
        #{System.get_env("PORT")}
        '''
      end
      defmodule App.Release do
        @release ~c'''
        #{Mix.env()}
        '''
      end
      defmodule App.Worker do
        @text ~s'''
        #{System.get_env("WORKER")}
        '''
        @chars ~c'''
        #{System.fetch_env("HOST")}
        '''
      end
      ```
    When canon-elixir-heredoc-sigil-env: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-env: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:13 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:16 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      ```

  Scenario: Raw double-quoted heredoc keeps inline triple quotes and interpolation text literal
    Given canon-elixir-heredoc-sigil-env: the library source is:
      ```
      defmodule App.Worker do
        @text ~S"""
        #{System.get_env("RAW")}
        text before """ that does not close the heredoc
        System.get_env("LITERAL")
        """
        Mix.env()
      """
      end
      ```
    When canon-elixir-heredoc-sigil-env: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-env: the check exits 0 with exactly this environment output:
      ```
      elixir-env-in-lib: 0
      ```

  Scenario: Raw single-quoted heredocs resume scanning after the indented closer
    Given canon-elixir-heredoc-sigil-env: the library source is:
      ```
      defmodule App.Worker do
        @text ~S'''
        #{System.get_env("RAW")}
        single ''' quotes in the body
        System.get_env("LITERAL")
       	'''
        def tab_marker, do: System.fetch_env("VISIBLE")
        @query ~SQL'''
        query ''' text
        #{System.get_env("QUERY")}
        System.get_env("SQL")
      '''
        def marker, do: Mix.env()
      end
      ```
    When canon-elixir-heredoc-sigil-env: I run kogen-canon check
    Then canon-elixir-heredoc-sigil-env: the check exits 1 with exactly this environment output:
      ```
      elixir-env-in-lib lib/worker.ex:7 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:13 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      ```
