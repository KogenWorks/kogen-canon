Feature: Report test modules that open their own database
  This feature runs the actual kogen-canon check command on Elixir fixture repositories.

  Scenario: Two hand-written database test modules are reported in one pass and the DataCase module is not
    Given canon-check-handwritten-test-db: a repository file "mix.exs" containing:
      """
      defmodule Studio.MixProject do
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/support/data_case.ex" containing:
      """
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate

        setup tags do
          pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Studio.Repo, shared: not tags[:async])
          on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
          :ok
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/orders_test.exs" containing:
      """
      defmodule Studio.OrdersTest do
        use ExUnit.Case, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end

        test "lists orders" do
          assert Studio.Repo.all(Studio.Order) == []
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/billing_test.exs" containing:
      """
      defmodule Studio.BillingTest do
        use ExUnit.Case, async: true

        test "opens a custom database" do
          {:ok, _conn} = Postgrex.start_link(database: "studio_billing")
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/accounts_test.exs" containing:
      """
      defmodule Studio.AccountsTest do
        use Studio.DataCase, async: true

        test "lists accounts" do
          assert Studio.Repo.all(Studio.Account) == []
        end
      end
      """
    When canon-check-handwritten-test-db: I run the check command
    Then canon-check-handwritten-test-db: the handwritten-test-db findings are exactly:
      | test/billing_test.exs:5 |
      | test/orders_test.exs:5 |
    And canon-check-handwritten-test-db: the exit code is 1
    And canon-check-handwritten-test-db: the output contains the line "handwritten-test-db: 2"

  Scenario: A repository without a DataCase module gets no false positive
    Given canon-check-handwritten-test-db: a repository file "mix.exs" containing:
      """
      defmodule Studio.MixProject do
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/support/conn_case.ex" containing:
      """
      defmodule Studio.ConnCase do
        use ExUnit.CaseTemplate
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/orders_test.exs" containing:
      """
      defmodule Studio.OrdersTest do
        use ExUnit.Case, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end

        test "lists orders" do
          assert Studio.Repo.all(Studio.Order) == []
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/billing_test.exs" containing:
      """
      defmodule Studio.BillingTest do
        use ExUnit.Case, async: true

        test "opens a custom database" do
          {:ok, _conn} = Postgrex.start_link(database: "studio_billing")
        end
      end
      """
    When canon-check-handwritten-test-db: I run the check command
    Then canon-check-handwritten-test-db: there are no handwritten-test-db findings
    And canon-check-handwritten-test-db: the exit code is 0
    And canon-check-handwritten-test-db: the output contains the line "handwritten-test-db: 0"

  Scenario: Listed, DataCase-using and merely mentioning test modules are not reported
    Given canon-check-handwritten-test-db: a repository file "mix.exs" containing:
      """
      defmodule Studio.MixProject do
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/support/data_case.ex" containing:
      """
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/serial_reasons.txt" containing:
      """
      test/legacy_test.exs needs its own connection pool
      """
    And canon-check-handwritten-test-db: a repository file "test/legacy_test.exs" containing:
      """
      defmodule Studio.LegacyTest do
        use ExUnit.Case, async: true

        setup do
          :ok = Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo)
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/notes_test.exs" containing:
      """
      defmodule Studio.NotesTest do
        use ExUnit.Case, async: true

        # Ecto.Adapters.SQL.Sandbox.checkout(Studio.Repo) is done by DataCase elsewhere
        test "mentions a connection only in text" do
          assert "Postgrex.start_link(database: x)" != ""
        end
      end
      """
    And canon-check-handwritten-test-db: a repository file "test/shared_test.exs" containing:
      """
      defmodule Studio.SharedTest do
        use Studio.DataCase, async: true

        setup do
          Ecto.Adapters.SQL.Sandbox.mode(Studio.Repo, :auto)
        end
      end
      """
    When canon-check-handwritten-test-db: I run the check command
    Then canon-check-handwritten-test-db: there are no handwritten-test-db findings
    And canon-check-handwritten-test-db: the exit code is 0
    And canon-check-handwritten-test-db: the output contains the line "handwritten-test-db: 0"
