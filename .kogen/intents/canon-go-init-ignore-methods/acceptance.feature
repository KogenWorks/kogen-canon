Feature: Ignore receiver methods in go-init

  Scenario: Only package initializers produce findings in a library
    Given canon-go-init-ignore-methods: a repository file "go.mod" containing:
      """
      module sample
      """
    And canon-go-init-ignore-methods: a repository file "srv.go" containing:
      """
      package srv

      import "fmt"

      type Server struct{}

      func (s *Server) init() { fmt.Println("hi") }

      var Hook func()

      func init() {
          fmt.Println("hi")
      }

      func init() {
          Hook = func() {}
      }
      """
    When canon-go-init-ignore-methods: I run the check command
    Then canon-go-init-ignore-methods: the check exits 1 and prints:
      """
      go-init srv.go:11 init performs import side effects or installs global hooks
      go-init srv.go:15 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 2
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
