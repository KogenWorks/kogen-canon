Feature: Detect backend environment references in Go expansions

  Background:
    Given canon-go-expandenv-detects-backend-vars: a repository file "go.mod" containing:
      """
      module sample
      """

  Scenario: Report backend variable references but not ordinary text
    Given canon-go-expandenv-detects-backend-vars: a repository file "service.go" containing:
      """
      package service

      import "os"
      func Load() string { return os.ExpandEnv("${API_BACKEND_URL}/v1") }
      func Short() string { return os.ExpandEnv("$MY_BACKEND") }
      func Lower() string { return os.ExpandEnv("${api_backend_url}") }
      func Label() string { return os.ExpandEnv("BACKEND/$COLOR") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "service2.go" containing:
      """
      package service

      import "os"
      func Direct() string { return os.Getenv("API_BACKEND_URL") }
      """
    When canon-go-expandenv-detects-backend-vars: I run the check command
    Then canon-go-expandenv-detects-backend-vars: the check exits 1 and prints:
      """
      go-getenv service.go:4 environment read in operation or test-only switch in production
      go-getenv service.go:5 environment read in operation or test-only switch in production
      go-getenv service.go:6 environment read in operation or test-only switch in production
      go-getenv service2.go:4 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 4
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Limit backend findings by package directory and receiver
    Given canon-go-expandenv-detects-backend-vars: a repository file "settings/env.go" containing:
      """
      package config
      import "os"
      func Load() string { return os.ExpandEnv("${API_BACKEND_URL}") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "parameters/env.go" containing:
      """
      package configuration
      import "os"
      func Load() string { return os.ExpandEnv("${API_BACKEND_URL}") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "config/env.go" containing:
      """
      package settings
      import "os"
      func Load() string { return os.ExpandEnv("${API_BACKEND_URL}") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "configuration/env.go" containing:
      """
      package parameters
      import "os"
      func Load() string { return os.ExpandEnv("${API_BACKEND_URL}") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "cmd/release/main.go" containing:
      """
      package main
      import "os"
      func main() { _ = os.ExpandEnv("$MY_BACKEND") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "cmd/sample/main.go" containing:
      """
      package main
      import "os"
      func main() { _ = os.ExpandEnv("$MY_BACKEND") }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "sample/env.go" containing:
      """
      package sample
      import "os"
      var _ = os.ExpandEnv
      func Load(os struct{ ExpandEnv func(string) string }) string {
        return os.ExpandEnv("${API_BACKEND_URL}")
      }
      """
    And canon-go-expandenv-detects-backend-vars: a repository file "sample/real.go" containing:
      """
      package sample
      import "os"
      func Current() string { return os.ExpandEnv("$MY_BACKEND") }
      """
    When canon-go-expandenv-detects-backend-vars: I run the check command
    Then canon-go-expandenv-detects-backend-vars: the check exits 1 and prints:
      """
      go-getenv cmd/release/main.go:3 environment read in operation or test-only switch in production
      go-getenv sample/real.go:3 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 2
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
