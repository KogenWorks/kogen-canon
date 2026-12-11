Feature: Report Elixir database, error and config problems
  This feature runs the actual command on Elixir fixture repositories with one flagged and one allowed case per check.

  Scenario: One flagged and one allowed case per check
    Given canon-checks-elixir-db-errors-config: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "test/db_test.exs" containing:
      """
      defmodule App.DbTest do
        use ExUnit.Case, async: true

        test "creates its own database" do
          Ecto.Adapters.Postgres.storage_up(database: "app_test_own")
        end

        test "database lifecycle" do
          Ecto.Adapters.Postgres.storage_up(database: "app_test_fresh")
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "lib/app/worker.ex" containing:
      """
      defmodule App.Worker do
        def run(path) do
          File.read!(path)
        rescue
          _ -> :failed
        end

        def ready?(path) do
          File.read!(path)
          true
        rescue
          _ -> false
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "config/runtime.exs" containing:
      """
      import Config

      if config_env() == :prod do
        config :app, database_url: System.get_env("DATABASE_URL") || "ecto://postgres:postgres@localhost/app_dev"
        config :app, secret_key_base: System.fetch_env!("SECRET_KEY_BASE")
      end
      """
    When canon-checks-elixir-db-errors-config: I run the check command
    Then canon-checks-elixir-db-errors-config: the findings are exactly:
      | per-test-db test/db_test.exs:5 |
      | swallowed-errors lib/app/worker.ex:5 |
      | home-config-defaults config/runtime.exs:4 |
    And canon-checks-elixir-db-errors-config: the exit code is 1
    And canon-checks-elixir-db-errors-config: the output contains the line "per-test-db: 1"
    And canon-checks-elixir-db-errors-config: the output contains the line "swallowed-errors: 1"
    And canon-checks-elixir-db-errors-config: the output contains the line "home-config-defaults: 1"

  Scenario: Helper-created databases, discarded error tuples and other allowed forms
    Given canon-checks-elixir-db-errors-config: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "test/support/db_helper.ex" containing:
      """
      defmodule App.DbHelper do
        def create_database(name) do
          Ecto.Adapters.Postgres.storage_up(database: name)
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "test/helper_db_test.exs" containing:
      """
      defmodule App.HelperDbTest do
        use ExUnit.Case, async: true

        test "creates through helper" do
          App.DbHelper.create_database("app_test_helper")
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "lib/app/store.ex" containing:
      """
      defmodule App.Store do
        def fetch(path) do
          case File.read(path) do
            {:ok, body} -> body
            {:error, _} -> :error
          end
        end

        def cleanup(path) do
          File.rm!(path)
        rescue
          _ -> :ok
        end

        def retry_delay(value) do
          String.to_integer(value)
        rescue
          _ -> 5_000
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "config/runtime.exs" containing:
      """
      import Config

      if config_env() == :dev do
        config :app, database_url: System.get_env("DATABASE_URL") || "ecto://postgres:postgres@localhost/app_dev"
      end

      if config_env() == :prod do
        config :app, port: String.to_integer(System.get_env("PORT") || "4000")
        config :app, host: System.get_env("PHX_HOST", "example.com")
      end
      """
    When canon-checks-elixir-db-errors-config: I run the check command
    Then canon-checks-elixir-db-errors-config: the findings are exactly:
      | per-test-db test/helper_db_test.exs:5 |
      | swallowed-errors lib/app/store.ex:5 |
      | home-config-defaults config/runtime.exs:9 |
    And canon-checks-elixir-db-errors-config: the exit code is 1

  Scenario: Clean Elixir repository
    Given canon-checks-elixir-db-errors-config: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "test/plain_test.exs" containing:
      """
      defmodule App.PlainTest do
        use ExUnit.Case, async: true

        test "adds" do
          assert 1 + 1 == 2
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "lib/app/probe.ex" containing:
      """
      defmodule App.Probe do
        def available?(path) do
          File.read!(path)
          true
        rescue
          _ -> false
        end
      end
      """
    And canon-checks-elixir-db-errors-config: a repository file "config/runtime.exs" containing:
      """
      import Config

      if config_env() == :prod do
        config :app, database_url: System.fetch_env!("DATABASE_URL")
      end
      """
    When canon-checks-elixir-db-errors-config: I run the check command
    Then canon-checks-elixir-db-errors-config: there are no findings
    And canon-checks-elixir-db-errors-config: the exit code is 0
    And canon-checks-elixir-db-errors-config: the output contains the line "per-test-db: 0"
    And canon-checks-elixir-db-errors-config: the output contains the line "swallowed-errors: 0"
    And canon-checks-elixir-db-errors-config: the output contains the line "home-config-defaults: 0"

  Scenario: Catalog rows, documentation and counts
    Given canon-checks-elixir-db-errors-config: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    When canon-checks-elixir-db-errors-config: I run the rules command for build
    Then canon-checks-elixir-db-errors-config: the output contains the line "Check: per-test-db (6 real problems)"
    And canon-checks-elixir-db-errors-config: the output contains the line "Check: swallowed-errors (2 real problems)"
    And canon-checks-elixir-db-errors-config: the output contains the line "Check: home-config-defaults (2 real problems)"
    And canon-checks-elixir-db-errors-config: each check has one index row and is documented:
      | per-test-db |
      | swallowed-errors |
      | home-config-defaults |
    And canon-checks-elixir-db-errors-config: the exit code is 0
