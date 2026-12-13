Feature: Recognize versioned Kogen modules in the direct provider check
  This feature runs the actual kogen-canon check command on local synthetic repositories.

  Scenario Outline: A Kogen module is reported with or without a major-version suffix
    Given recognize-versioned-kogen-modules: a repository file "go.mod" containing:
      """
      module <module>
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "main.go" containing:
      """
      package main
      var host = "https://api.openai.com"
      """
    And recognize-versioned-kogen-modules: a repository file "main_test.go" containing:
      """
      package main
      var host = "https://api.openai.com"
      """
    When recognize-versioned-kogen-modules: I run the check command
    Then recognize-versioned-kogen-modules: the provider findings are exactly:
      | main.go:2 |
    And recognize-versioned-kogen-modules: the go-direct-provider-api count is 1
    And recognize-versioned-kogen-modules: the exit code is 1

    Examples:
      | module                              |
      | example.org/kogen-doctor            |
      | example.org/kogen-doctor/v2         |
      | example.org/kogen/v10               |
      | example.org/kogen-verify/v99        |
      | kogen                               |
      | kogen/v2                            |
      | "example.org/kogen-doctor/v2"       |

  Scenario Outline: A module that is not a Kogen component is not reported
    Given recognize-versioned-kogen-modules: a repository file "go.mod" containing:
      """
      module <module>
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "main.go" containing:
      """
      package main
      var key = "OPENAI_API_KEY"
      """
    When recognize-versioned-kogen-modules: I run the check command
    Then recognize-versioned-kogen-modules: there are no provider findings
    And recognize-versioned-kogen-modules: the go-direct-provider-api count is 0
    And recognize-versioned-kogen-modules: the exit code is 0

    Examples:
      | module                                 |
      | example.org/kogen-executor             |
      | example.org/kogen-executor/v2          |
      | example.org/sample                     |
      | example.org/sample/v2                  |
      | example.org/kogen-tools/other          |
      | example.org/kogen-doctor/other         |
      | example.org/kogen-doctor/v2/internal   |
      | example.org/kogen-doctor/v1            |
      | example.org/kogen-doctor/v0            |
      | example.org/kogen-doctor/v02           |
      | example.org/kogen-doctor/v2beta        |
      | example.org/kogen-doctor/2             |

  Scenario: Every provider host and API key name is reported in a versioned module
    Given recognize-versioned-kogen-modules: a repository file "go.mod" containing:
      """
      module example.org/kogen-verify/v3
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "providers/providers.go" containing:
      """
      package providers
      var (
          h1 = "https://api.openai.com"
          h2 = "https://api.anthropic.com"
          h3 = "https://generativelanguage.googleapis.com"
          h4 = "https://api.x.ai"
          h5 = "https://dashscope.aliyuncs.com"
          k1 = "OPENAI_API_KEY"
          k2 = "ANTHROPIC_API_KEY"
          k3 = "GEMINI_API_KEY"
          k4 = "GOOGLE_API_KEY"
          k5 = "XAI_API_KEY"
          k6 = "DASHSCOPE_API_KEY"
          both = "api.openai.com OPENAI_API_KEY"
      )
      """
    And recognize-versioned-kogen-modules: a repository file "providers/providers_test.go" containing:
      """
      package providers
      var _ = "api.openai.com"
      """
    When recognize-versioned-kogen-modules: I run the check command
    Then recognize-versioned-kogen-modules: the provider findings are exactly:
      | providers/providers.go:3 |
      | providers/providers.go:4 |
      | providers/providers.go:5 |
      | providers/providers.go:6 |
      | providers/providers.go:7 |
      | providers/providers.go:8 |
      | providers/providers.go:9 |
      | providers/providers.go:10 |
      | providers/providers.go:11 |
      | providers/providers.go:12 |
      | providers/providers.go:13 |
      | providers/providers.go:14 |
    And recognize-versioned-kogen-modules: the go-direct-provider-api count is 12
    And recognize-versioned-kogen-modules: the exit code is 1

  Scenario: The closest module decides inside a versioned Kogen repository
    Given recognize-versioned-kogen-modules: a repository file "go.mod" containing:
      """
      module example.org/kogen-doctor/v2
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    And recognize-versioned-kogen-modules: a repository file "sample/go.mod" containing:
      """
      module example.org/sample/v2
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "sample/a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    And recognize-versioned-kogen-modules: a repository file "exec/go.mod" containing:
      """
      module example.org/kogen-executor/v2
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "exec/a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    And recognize-versioned-kogen-modules: a repository file "deep/go.mod" containing:
      """
      module example.org/kogen/v10
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "deep/a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    And recognize-versioned-kogen-modules: a repository file "deep/inner/go.mod" containing:
      """
      module example.org/sample
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "deep/inner/a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    When recognize-versioned-kogen-modules: I run the check command
    Then recognize-versioned-kogen-modules: the provider findings are exactly:
      | a.go:2 |
      | deep/a.go:2 |
    And recognize-versioned-kogen-modules: the go-direct-provider-api count is 2
    And recognize-versioned-kogen-modules: the exit code is 1

  Scenario: A versioned Kogen module nested in an ordinary repository is checked
    Given recognize-versioned-kogen-modules: a repository file "go.mod" containing:
      """
      module example.org/sample
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    And recognize-versioned-kogen-modules: a repository file "tool/go.mod" containing:
      """
      module example.org/kogen-doctor/v2
      go 1.22
      """
    And recognize-versioned-kogen-modules: a repository file "tool/a.go" containing:
      """
      package a
      var key = "OPENAI_API_KEY"
      """
    When recognize-versioned-kogen-modules: I run the check command
    Then recognize-versioned-kogen-modules: the provider findings are exactly:
      | tool/a.go:2 |
    And recognize-versioned-kogen-modules: the go-direct-provider-api count is 1
    And recognize-versioned-kogen-modules: the exit code is 1
