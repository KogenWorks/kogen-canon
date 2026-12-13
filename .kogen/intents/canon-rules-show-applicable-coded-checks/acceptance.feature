Feature: Show every applicable coded check in the canon rules
  This feature runs the actual kogen-canon rules and kogen-canon check commands on fixture repositories and compares the checks they advertise and execute.

  Scenario: A Go root lists go-direct-provider-api in every phase without any finding
    Given canon-rules-show-applicable-coded-checks: a repository file "go.mod" containing:
      """
      module example.com/app
      go 1.22
      """
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports no finding
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase are exactly:
      | go-test-fixed-sleep    |
      | go-getenv              |
      | go-unconditional-skip  |
      | go-init                |
      | go-direct-provider-api |
      | duplicate-code-block   |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A Mix root lists handwritten-test-db in every phase without any finding
    Given canon-rules-show-applicable-coded-checks: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports no finding
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase are exactly:
      | exunit-serial-without-reason |
      | elixir-env-in-lib            |
      | per-test-db                  |
      | swallowed-errors             |
      | home-config-defaults         |
      | handwritten-test-db          |
      | duplicate-code-block         |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A mixed Go and Mix root lists both checks once each in every phase
    Given canon-rules-show-applicable-coded-checks: a repository file "go.mod" containing:
      """
      module example.com/app
      go 1.22
      """
    And canon-rules-show-applicable-coded-checks: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports no finding
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase are exactly:
      | exunit-serial-without-reason |
      | go-test-fixed-sleep          |
      | go-getenv                    |
      | go-unconditional-skip        |
      | elixir-env-in-lib            |
      | go-init                      |
      | per-test-db                  |
      | swallowed-errors             |
      | home-config-defaults         |
      | go-direct-provider-api       |
      | handwritten-test-db          |
      | duplicate-code-block         |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A Go component with a direct provider reference is reported and advertised
    Given canon-rules-show-applicable-coded-checks: a repository file "go.mod" containing:
      """
      module github.com/KogenWorks/kogen-doctor
      go 1.22
      """
    And canon-rules-show-applicable-coded-checks: a repository file "auth/key.go" containing:
      """
      package auth
      import "os"
      func Key() string { return os.Getenv("OPENAI_API_KEY") }
      """
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports a finding of "go-direct-provider-api"
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase are exactly:
      | go-test-fixed-sleep    |
      | go-getenv              |
      | go-unconditional-skip  |
      | go-init                |
      | go-direct-provider-api |
      | duplicate-code-block   |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A Mix project with a hand-written database test is reported and advertised
    Given canon-rules-show-applicable-coded-checks: a repository file "mix.exs" containing:
      """
      defmodule Studio.MixProject do
      end
      """
    And canon-rules-show-applicable-coded-checks: a repository file "test/support/data_case.ex" containing:
      """
      defmodule Studio.DataCase do
        use ExUnit.CaseTemplate
      end
      """
    And canon-rules-show-applicable-coded-checks: a repository file "test/orders_test.exs" containing:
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
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports a finding of "handwritten-test-db"
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase are exactly:
      | exunit-serial-without-reason |
      | elixir-env-in-lib            |
      | per-test-db                  |
      | swallowed-errors             |
      | home-config-defaults         |
      | handwritten-test-db          |
      | duplicate-code-block         |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check
