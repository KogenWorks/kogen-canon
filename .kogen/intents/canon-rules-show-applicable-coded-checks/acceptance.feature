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
      | go-getenv              |
      | go-unconditional-skip  |
      | go-init                |
      | go-direct-provider-api |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A Mix root lists no coded check in any phase
    Given canon-rules-show-applicable-coded-checks: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    When canon-rules-show-applicable-coded-checks: I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository
    Then canon-rules-show-applicable-coded-checks: kogen-canon check reports no finding
    And canon-rules-show-applicable-coded-checks: no phase advertises a check and kogen-canon check prints nothing
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check

  Scenario: A mixed Go and Mix root lists the Go checks once each in every phase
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
      | go-getenv              |
      | go-unconditional-skip  |
      | go-init                |
      | go-direct-provider-api |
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
      | go-getenv              |
      | go-unconditional-skip  |
      | go-init                |
      | go-direct-provider-api |
    And canon-rules-show-applicable-coded-checks: the advertised checks of every phase equal the checks counted by kogen-canon check
