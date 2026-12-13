Feature: Limit DataCase exemptions to the module that uses DataCase
  This feature runs the actual kogen-canon check command on Elixir fixture repositories in which one test file holds several modules.

  Scenario: A direct repo start is reported when an unrelated DataCase module comes before it in the file
    Given canon-limit-datacase-exemptions-to-module: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/support/data_case.ex" containing:
      ```
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/repo_start_test.exs" containing:
      ```
      defmodule Studio.OrdersTest do
        use Studio.DataCase, async: true

        test "lists orders" do
          assert Studio.Repo.all(Studio.Order) == []
        end
      end

      defmodule Studio.RepoStartTest do
        use ExUnit.Case, async: true

        test "starts a repo" do
          {:ok, _pid} = Studio.Repo.start_link([])
        end
      end
      ```
    When canon-limit-datacase-exemptions-to-module: I run the check command
    Then canon-limit-datacase-exemptions-to-module: the findings are exactly:
      | handwritten-test-db test/repo_start_test.exs:13 |
    And canon-limit-datacase-exemptions-to-module: the exit code is 1
    And canon-limit-datacase-exemptions-to-module: the output contains the line "handwritten-test-db: 1"

  Scenario: A direct repo start is reported when an unrelated DataCase module comes after it in the file
    Given canon-limit-datacase-exemptions-to-module: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/support/data_case.ex" containing:
      ```
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/repo_start_test.exs" containing:
      ```
      defmodule Studio.RepoStartTest do
        use ExUnit.Case, async: true

        test "starts a repo" do
          {:ok, _pid} = Studio.Repo.start_link([])
        end
      end

      defmodule Studio.OrdersTest do
        use Studio.DataCase, async: true

        test "lists orders" do
          assert Studio.Repo.all(Studio.Order) == []
        end
      end
      ```
    When canon-limit-datacase-exemptions-to-module: I run the check command
    Then canon-limit-datacase-exemptions-to-module: the findings are exactly:
      | handwritten-test-db test/repo_start_test.exs:5 |
    And canon-limit-datacase-exemptions-to-module: the exit code is 1
    And canon-limit-datacase-exemptions-to-module: the output contains the line "handwritten-test-db: 1"

  Scenario: Exemptions stay with their module and with their test while a documented module is still reported
    Given canon-limit-datacase-exemptions-to-module: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/support/data_case.ex" containing:
      ```
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/mixed_test.exs" containing:
      ```
      defmodule Studio.SandboxTest do
        use Studio.DataCase, async: true

        setup do
          Ecto.Adapters.SQL.Sandbox.mode(Studio.Repo, :auto)
        end
      end

      defmodule Studio.DocumentedTest do
        @moduledoc """
        Runs with use Studio.DataCase elsewhere.
        """
        use ExUnit.Case, async: true

        # use Studio.DataCase
        test "opens a custom database" do
          {:ok, _conn} = Postgrex.start_link(database: "studio_docs")
        end
      end

      defmodule Studio.CheckoutTest do
        use Studio.DataCase, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/db_test.exs" containing:
      ```
      defmodule Studio.DatabaseLifecycleTest do
        use ExUnit.Case, async: true

        test "database lifecycle" do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/lifecycle")
        end
      end

      defmodule Studio.DatabaseCreateTest do
        use ExUnit.Case, async: true

        test "creates a database" do
          Ecto.Adapters.Postgres.storage_up(url: "ecto://localhost/created")
        end
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/serial_reasons.txt" containing:
      ```
      test/legacy_test.exs needs its own connection pool
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/legacy_test.exs" containing:
      ```
      defmodule Studio.LegacyTest do
        use ExUnit.Case, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end
      end
      ```
    When canon-limit-datacase-exemptions-to-module: I run the check command
    Then canon-limit-datacase-exemptions-to-module: the findings are exactly:
      | handwritten-test-db test/mixed_test.exs:17 |
      | per-test-db test/db_test.exs:13 |
    And canon-limit-datacase-exemptions-to-module: the exit code is 1
    And canon-limit-datacase-exemptions-to-module: the output contains the line "handwritten-test-db: 1"
    And canon-limit-datacase-exemptions-to-module: the output contains the line "per-test-db: 1"

  Scenario: DataCase modules and listed modules are not reported
    Given canon-limit-datacase-exemptions-to-module: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/support/data_case.ex" containing:
      ```
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/shared_test.exs" containing:
      ```
      defmodule Studio.FirstTest do
        use Studio.DataCase, async: true

        setup do
          Ecto.Adapters.SQL.Sandbox.mode(Studio.Repo, :auto)
        end
      end

      defmodule Studio.SecondTest do
        use Studio.DataCase, async: true

        test "starts a repo" do
          {:ok, _pid} = Studio.Repo.start_link([])
        end
      end
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/serial_reasons.txt" containing:
      ```
      test/legacy_test.exs needs its own connection pool
      ```
    And canon-limit-datacase-exemptions-to-module: a repository file "test/legacy_test.exs" containing:
      ```
      defmodule Studio.LegacyTest do
        use ExUnit.Case, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end
      end
      ```
    When canon-limit-datacase-exemptions-to-module: I run the check command
    Then canon-limit-datacase-exemptions-to-module: there are no findings
    And canon-limit-datacase-exemptions-to-module: the exit code is 0
    And canon-limit-datacase-exemptions-to-module: the output contains the line "handwritten-test-db: 0"
