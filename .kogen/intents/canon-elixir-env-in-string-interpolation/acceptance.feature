Feature: Detect environment calls in Elixir quoted interpolations
  Scenario: Find all four calls in executable quoted interpolations
    Given canon-elixir-env-in-string-interpolation: a Mix repository with this source in lib/worker.ex:
      ```
      defmodule MyApp.Worker do
        def url, do: "https://#{System.get_env("API_HOST")}"
        def fetch, do: "#{System.fetch_env("X")}"
        def fetch_required, do: "#{System.fetch_env!("X")}"
        def mode, do: "#{Mix.env()}"
        def charlist, do: '#{System.get_env("X")}'
        def charlist_fetch, do: '#{System.fetch_env("X")}'
        def charlist_required, do: '#{System.fetch_env!("X")}'
        def charlist_mode, do: '#{Mix.env()}'
        def string_heredoc do
          """
          #{System.get_env("X")}
          #{System.fetch_env("X")}
          #{System.fetch_env!("X")}
          #{Mix.env()}
          """
        end
        def charlist_heredoc do
          '''
          #{System.get_env("X")}
          #{System.fetch_env("X")}
          #{System.fetch_env!("X")}
          #{Mix.env()}
          '''
        end
      end
      ```
    When canon-elixir-env-in-string-interpolation: I run the check command
    Then canon-elixir-env-in-string-interpolation: the command exits with 1 and reports exactly these environment check lines:
      ```
      elixir-env-in-lib lib/worker.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:6 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:7 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:8 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:9 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:12 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:13 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:14 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:15 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:20 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:21 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:22 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:23 environment access outside a Config or Release module
      elixir-env-in-lib: 16
      ```

  Scenario: Ignore literal and escaped interpolation text in quoted forms
    Given canon-elixir-env-in-string-interpolation: a Mix repository with this source in lib/worker.ex:
      ```
      defmodule MyApp.Worker do
        def string_text, do: "System.get_env(\"X\") and Mix.env()"
        def string_escaped, do: "\#{System.get_env(\"X\")}"
        def charlist_text, do: 'System.get_env("X") and Mix.env()'
        def charlist_escaped, do: '\#{System.get_env("X")}'
        def string_heredoc do
          """
          System.get_env("X") and Mix.env()
          \#{System.get_env("X")}
          """
        end
        def charlist_heredoc do
          '''
          System.get_env("X") and Mix.env()
          \#{System.get_env("X")}
          '''
        end
      end
      ```
    When canon-elixir-env-in-string-interpolation: I run the check command
    Then canon-elixir-env-in-string-interpolation: the command exits with 0 and reports exactly these environment check lines:
      ```
      elixir-env-in-lib: 0
      ```

  Scenario: Keep Config and Release interpolations exempt
    Given canon-elixir-env-in-string-interpolation: a Mix repository with this source in lib/worker.ex:
      ```
      defmodule App.Config do
        def string, do: "#{System.get_env("X")}"
        def charlist, do: '#{System.fetch_env("X")}'
        def string_heredoc do
          """
          #{System.fetch_env!("X")}
          """
        end
        def charlist_heredoc do
          '''
          #{Mix.env()}
          '''
        end
      end
      defmodule App.Release do
        def notice do
          '''
          Host: #{System.get_env("API_HOST")}
          '''
        end
        def description do
          """
          This release was built in #{Mix.env()}.
          """
        end
        def required_host, do: '#{System.fetch_env!("API_HOST")}'
        def optional_port, do: "#{inspect(System.fetch_env("PORT"))}"
      end
      ```
    When canon-elixir-env-in-string-interpolation: I run the check command
    Then canon-elixir-env-in-string-interpolation: the command exits with 0 and reports exactly these environment check lines:
      ```
      elixir-env-in-lib: 0
      ```
