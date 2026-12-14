Feature: Ignore shadowed os receivers in production environment checks

  Scenario Outline: Ignore shadowing but still report real os package reads
    Given canon-go-getenv-ignore-shadowed-os: a repository file "go.mod" containing:
      """
      module sample
      """
    And canon-go-getenv-ignore-shadowed-os: a repository file "service/env.go" containing:
      """
      package service
      import <import>
      type env interface { Getenv(string) string; LookupEnv(string) (string, bool) }

      func handle(<os> env) string { _ = <os>.Getenv("X"); return <os>.Getenv("Y") }
      func LoadLookup(<os> env) { _, _ = <os>.LookupEnv("TEST_FLAG") }
      func Read(fake env) {
        <os> := fake
        _ = <os>.Getenv("BACKEND")
        _, _ = <os>.LookupEnv("BACKEND")
      }
      func Serve() {
        _ = <os>.Getenv("URL")
        _, _ = <os>.LookupEnv("URL")
      }
      func Switches() {
        _ = <os>.Getenv("TEST_FLAG")
        _, _ = <os>.LookupEnv("TEST_FLAG")
        _ = <os>.Getenv("BACKEND")
        _, _ = <os>.LookupEnv("BACKEND")
      }
      """
    When canon-go-getenv-ignore-shadowed-os: I run the check command
    Then canon-go-getenv-ignore-shadowed-os: the check exits 1 and prints:
      """
      go-getenv service/env.go:13 environment read in operation or test-only switch in production
      go-getenv service/env.go:14 environment read in operation or test-only switch in production
      go-getenv service/env.go:17 environment read in operation or test-only switch in production
      go-getenv service/env.go:18 environment read in operation or test-only switch in production
      go-getenv service/env.go:19 environment read in operation or test-only switch in production
      go-getenv service/env.go:20 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 6
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

    Examples:
      | import     | os    |
      | "os"       | os    |
      | sysos "os" | sysos |
