Feature: Report direct model provider use in Kogen components
  This feature checks Go repositories through the actual kogen-canon check command.

  Scenario: A kogen-doctor repository bypassing kogen-executor is reported in one pass
    Given canon-check-no-direct-provider-api: a repository file "go.mod" containing:
      """
      module github.com/KogenWorks/kogen-doctor
      go 1.22
      """
    And canon-check-no-direct-provider-api: a repository file "auth/key.go" containing:
      """
      package auth
      import "os"
      func Key() string { return os.Getenv("OPENAI_API_KEY") }
      """
    And canon-check-no-direct-provider-api: a repository file "model/client.go" containing:
      """
      package model
      import "net/http"
      func Ask() { http.Post("https://api.openai.com/v1/chat/completions", "application/json", nil) }
      """
    And canon-check-no-direct-provider-api: a repository file "model/client_test.go" containing:
      """
      package model
      import "os"
      var _ = os.Getenv("OPENAI_API_KEY")
      var _ = "https://api.openai.com/v1/chat/completions"
      """
    And canon-check-no-direct-provider-api: a repository file "run/run.go" containing:
      """
      package run
      func Run() string { return "through kogen-executor" }
      """
    When canon-check-no-direct-provider-api: I run the check command
    Then canon-check-no-direct-provider-api: the provider findings are exactly:
      | auth/key.go:3 |
      | model/client.go:3 |
    And canon-check-no-direct-provider-api: the exit code is 1

  Scenario: Every listed provider host and API key variable is reported
    Given canon-check-no-direct-provider-api: a repository file "go.mod" containing:
      """
      module github.com/KogenWorks/kogen-verify
      go 1.22
      """
    And canon-check-no-direct-provider-api: a repository file "providers/providers.go" containing:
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
      )
      """
    When canon-check-no-direct-provider-api: I run the check command
    Then canon-check-no-direct-provider-api: the provider findings are exactly:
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
    And canon-check-no-direct-provider-api: the exit code is 1

  Scenario: A repository whose module is named kogen is checked
    Given canon-check-no-direct-provider-api: a repository file "go.mod" containing:
      """
      module kogen
      go 1.22
      """
    And canon-check-no-direct-provider-api: a repository file "main.go" containing:
      """
      package main
      import "os"
      func main() { _ = os.Getenv("ANTHROPIC_API_KEY") }
      """
    When canon-check-no-direct-provider-api: I run the check command
    Then canon-check-no-direct-provider-api: the provider findings are exactly:
      | main.go:3 |
    And canon-check-no-direct-provider-api: the exit code is 1

  Scenario: The kogen-executor repository is skipped
    Given canon-check-no-direct-provider-api: a repository file "go.mod" containing:
      """
      module github.com/KogenWorks/kogen-executor
      go 1.22
      """
    And canon-check-no-direct-provider-api: a repository file "auth/key.go" containing:
      """
      package auth
      import "os"
      func Key() string { return os.Getenv("OPENAI_API_KEY") }
      """
    And canon-check-no-direct-provider-api: a repository file "model/client.go" containing:
      """
      package model
      import "net/http"
      func Ask() { http.Post("https://api.openai.com/v1/chat/completions", "application/json", nil) }
      """
    When canon-check-no-direct-provider-api: I run the check command
    Then canon-check-no-direct-provider-api: there are no provider findings
    And canon-check-no-direct-provider-api: the exit code is 0

  Scenario: A non-Kogen repository does not fail this check
    Given canon-check-no-direct-provider-api: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-check-no-direct-provider-api: a repository file "auth/key.go" containing:
      """
      package auth
      import "os"
      func Key() string { return os.Getenv("OPENAI_API_KEY") }
      """
    And canon-check-no-direct-provider-api: a repository file "model/client.go" containing:
      """
      package model
      import "net/http"
      func Ask() { http.Post("https://api.openai.com/v1/chat/completions", "application/json", nil) }
      """
    When canon-check-no-direct-provider-api: I run the check command
    Then canon-check-no-direct-provider-api: there are no provider findings
    And canon-check-no-direct-provider-api: the exit code is 0
