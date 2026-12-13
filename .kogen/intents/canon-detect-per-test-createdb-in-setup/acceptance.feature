Feature: Detect per-test database creation in setup blocks
  This feature runs the actual kogen-canon check command on offline Elixir fixture repositories; no fixture creates a database.

  Scenario: A setup reaching createdb through a helper chain is reported even when the module lists a serial reason
    Given canon-detect-per-test-createdb-in-setup: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/support/test_support.ex" containing:
      ```
      defmodule Studio.TestSupport do
        def migrated_database do
          name = "studio_" <> Integer.to_string(System.unique_integer([:positive]))
          pg_ok!("createdb", [name])
          name
        end

        def ready_database do
          migrated_database()
        end

        def seed_users do
          pg_ok!("psql", ["-c", "select 1"])
        end

        defp pg_ok!(command, args) do
          {output, 0} = System.cmd(command, args)
          output
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/serial_reasons.txt" containing:
      ```
      test/issue_test.exs needs serial database provisioning
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/issue_test.exs" containing:
      ```
      defmodule Studio.IssueTest do
        use ExUnit.Case

        setup do
          {:ok, database: Studio.TestSupport.migrated_database()}
        end

        test "opens an issue", %{database: database} do
          assert database != ""
        end
      end
      ```
    When canon-detect-per-test-createdb-in-setup: I run the check command
    Then canon-detect-per-test-createdb-in-setup: the findings are exactly:
      | per-test-db test/issue_test.exs:5 |
    And canon-detect-per-test-createdb-in-setup: the exit code is 1
    And canon-detect-per-test-createdb-in-setup: the output contains the line "per-test-db: 1"

  Scenario: Direct and indirect database creation in a setup block is reported at the call
    Given canon-detect-per-test-createdb-in-setup: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/support/test_support.ex" containing:
      ```
      defmodule Studio.TestSupport do
        def migrated_database do
          name = "studio_" <> Integer.to_string(System.unique_integer([:positive]))
          pg_ok!("createdb", [name])
          name
        end

        def ready_database do
          migrated_database()
        end

        def seed_users do
          pg_ok!("psql", ["-c", "select 1"])
        end

        defp pg_ok!(command, args) do
          {output, 0} = System.cmd(command, args)
          output
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/direct_test.exs" containing:
      ```
      defmodule Studio.DirectTest do
        use ExUnit.Case, async: true

        setup do
          {_output, 0} = System.cmd("createdb", ["studio_direct"])
          :ok
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/storage_test.exs" containing:
      ```
      defmodule Studio.StorageTest do
        use ExUnit.Case, async: true

        setup context do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/studio_storage")
          {:ok, context}
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/chain_test.exs" containing:
      ```
      defmodule Studio.ChainTest do
        use ExUnit.Case, async: true

        setup do
          {:ok, database: Studio.TestSupport.ready_database()}
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/local_test.exs" containing:
      ```
      defmodule Studio.LocalTest do
        use ExUnit.Case, async: true

        setup do
          provision()
        end

        defp provision, do: System.cmd("createdb", ["studio_local"])
      end
      ```
    When canon-detect-per-test-createdb-in-setup: I run the check command
    Then canon-detect-per-test-createdb-in-setup: the findings are exactly:
      | per-test-db test/direct_test.exs:5 |
      | per-test-db test/storage_test.exs:5 |
      | per-test-db test/chain_test.exs:5 |
      | per-test-db test/local_test.exs:5 |
    And canon-detect-per-test-createdb-in-setup: the exit code is 1
    And canon-detect-per-test-createdb-in-setup: the output contains the line "per-test-db: 4"

  Scenario: An unrelated helper, comments, setup_all and lifecycle cases are not reported
    Given canon-detect-per-test-createdb-in-setup: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/support/test_support.ex" containing:
      ```
      defmodule Studio.TestSupport do
        def migrated_database do
          name = "studio_" <> Integer.to_string(System.unique_integer([:positive]))
          pg_ok!("createdb", [name])
          name
        end

        def ready_database do
          migrated_database()
        end

        def seed_users do
          pg_ok!("psql", ["-c", "select 1"])
        end

        defp pg_ok!(command, args) do
          {output, 0} = System.cmd(command, args)
          output
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/positive_test.exs" containing:
      ```
      defmodule Studio.PositiveTest do
        use ExUnit.Case, async: true

        setup do
          {:ok, database: Studio.TestSupport.migrated_database()}
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/negative_test.exs" containing:
      ```
      defmodule Studio.NegativeTest do
        use ExUnit.Case, async: true

        setup do
          # Studio.TestSupport.migrated_database()
          # System.cmd("createdb", ["studio_comment"])
          message = "run createdb and storage_up first"
          {:ok, users: Studio.TestSupport.seed_users(), message: message}
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/shared_test.exs" containing:
      ```
      defmodule Studio.SharedTest do
        use ExUnit.Case, async: true

        setup_all do
          {:ok, database: Studio.TestSupport.migrated_database()}
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/lifecycle_test.exs" containing:
      ```
      defmodule Studio.DatabaseLifecycleTest do
        use ExUnit.Case, async: true

        describe "database lifecycle" do
          setup do
            {:ok, database: Studio.TestSupport.migrated_database()}
          end

          test "creates and drops", %{database: database} do
            assert database != ""
          end
        end

        test "database lifecycle" do
          Studio.TestSupport.migrated_database()
        end
      end
      ```
    When canon-detect-per-test-createdb-in-setup: I run the check command
    Then canon-detect-per-test-createdb-in-setup: the findings are exactly:
      | per-test-db test/positive_test.exs:5 |
    And canon-detect-per-test-createdb-in-setup: the exit code is 1
    And canon-detect-per-test-createdb-in-setup: the output contains the line "per-test-db: 1"

  Scenario: Database creation inside test bodies is still reported except in lifecycle tests
    Given canon-detect-per-test-createdb-in-setup: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/support/test_support.ex" containing:
      ```
      defmodule Studio.TestSupport do
        def migrated_database do
          name = "studio_" <> Integer.to_string(System.unique_integer([:positive]))
          pg_ok!("createdb", [name])
          name
        end

        def ready_database do
          migrated_database()
        end

        def storage_database do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/studio_helper")
        end

        def seed_users do
          pg_ok!("psql", ["-c", "select 1"])
        end

        defp pg_ok!(command, args) do
          {output, 0} = System.cmd(command, args)
          output
        end
      end
      ```
    And canon-detect-per-test-createdb-in-setup: a repository file "test/database_test.exs" containing:
      ```
      defmodule Studio.DatabaseTest do
        use ExUnit.Case, async: true

        test "storage" do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/studio_a")
        end

        test "sql" do
          Studio.Repo.query!("CREATE DATABASE studio_sql")
        end

        test "storage helper" do
          Studio.TestSupport.storage_database()
        end

        test "createdb helper" do
          Studio.TestSupport.migrated_database()
        end

        test "database lifecycle" do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/studio_c")
        end
      end
      ```
    When canon-detect-per-test-createdb-in-setup: I run the check command
    Then canon-detect-per-test-createdb-in-setup: the findings are exactly:
      | per-test-db test/database_test.exs:5 |
      | per-test-db test/database_test.exs:9 |
      | per-test-db test/database_test.exs:13 |
      | per-test-db test/database_test.exs:17 |
    And canon-detect-per-test-createdb-in-setup: the exit code is 1
    And canon-detect-per-test-createdb-in-setup: the output contains the line "per-test-db: 4"
