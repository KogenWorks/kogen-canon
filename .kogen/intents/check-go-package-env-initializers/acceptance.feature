Feature: Check Go environment reads in package variable initializers
  This feature checks that go-getenv also inspects package-scope variable values, through the actual check command.

  Scenario: An aliased os import in a package variable is reported
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "library/file.go" containing:
      """
      package library
      import o "os"
      var x = o.Getenv("TEST_FLAG")
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: the go-getenv findings are exactly:
      | library/file.go:3 |
    And check-go-package-env-initializers: the output contains the line "go-getenv: 1"
    And check-go-package-env-initializers: the exit code is 1

  Scenario: A two-value LookupEnv of BACKEND in a package variable is reported
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "library/file.go" containing:
      """
      package library
      import "os"
      var x, ok = os.LookupEnv("BACKEND")
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: the go-getenv findings are exactly:
      | library/file.go:3 |
    And check-go-package-env-initializers: the output contains the line "go-getenv: 1"
    And check-go-package-env-initializers: the exit code is 1

  Scenario: Grouped declarations report each matching call once on its own line
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "library/file.go" containing:
      """
      package library
      import "os"
      var (
      	first = os.Getenv("TEST_FIRST")
      	color = os.Getenv("COLOR")
      	second, ok = os.LookupEnv("BACKEND")
      	both = os.Getenv("TEST_A") + os.Getenv("B_TEST")
      )
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: the go-getenv findings are exactly:
      | library/file.go:4 |
      | library/file.go:6 |
      | library/file.go:7 |
      | library/file.go:7 |
    And check-go-package-env-initializers: the output contains the line "go-getenv: 4"
    And check-go-package-env-initializers: the exit code is 1

  Scenario: An ordinary COLOR read at package scope stays clear
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "library/file.go" containing:
      """
      package library
      import "os"
      var color = os.Getenv("COLOR")
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: there are no go-getenv findings
    And check-go-package-env-initializers: the exit code is 0

  Scenario: Harness, config and release package variables stay exempt
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "config/config.go" containing:
      """
      package config
      import "os"
      var url = os.Getenv("URL")
      var backend = os.Getenv("BACKEND")
      """
    And check-go-package-env-initializers: a repository file "cmd/release/main.go" containing:
      """
      package main
      import "os"
      var version = os.Getenv("BACKEND_VERSION")
      func main() {}
      """
    And check-go-package-env-initializers: a repository file "testdata/harness/main.go" containing:
      """
      package main
      import "os"
      var mode = os.Getenv("TEST_MODE")
      func main() {}
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: there are no go-getenv findings
    And check-go-package-env-initializers: the exit code is 0

  Scenario: Function environment reads keep their existing classification
    Given check-go-package-env-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And check-go-package-env-initializers: a repository file "library/file.go" containing:
      """
      package library
      import "os"
      var color = os.Getenv("COLOR")
      func Load() string { return os.Getenv("COLOR") }
      func Handle() string { return os.Getenv("URL") }
      """
    When check-go-package-env-initializers: I run the check command
    Then check-go-package-env-initializers: the go-getenv findings are exactly:
      | library/file.go:5 |
    And check-go-package-env-initializers: the output contains the line "go-getenv: 1"
    And check-go-package-env-initializers: the exit code is 1
