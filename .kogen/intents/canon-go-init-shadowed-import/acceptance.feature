Feature: Ignore shadowed imports in go-init

  Scenario: Distinguish shadowed selectors from imported package side effects
    Given canon-go-init-shadowed-import: a repository file "go.mod" containing:
      """
      module sample
      """
    And canon-go-init-shadowed-import: a repository file "a.go" containing:
      """
      package lib
      import "os"
      var _ = os.Args
      type local struct{ n int }
      func (local) Run() {}
      func init() { os := local{}; os.Run(); os.n = 1 }
      """
    And canon-go-init-shadowed-import: a repository file "b.go" containing:
      """
      package lib
      import "os"
      var _ = os.Args
      func init() { os := local{}; os.Run() }
      """
    And canon-go-init-shadowed-import: a repository file "c.go" containing:
      """
      package lib
      import "os"
      var _ = os.Args
      func init() { os := local{}; os.n = 1 }
      """
    And canon-go-init-shadowed-import: a repository file "d.go" containing:
      """
      package lib
      import "log"
      func init() { log.SetFlags(0) }
      """
    And canon-go-init-shadowed-import: a repository file "e.go" containing:
      """
      package lib
      import "os"
      func init() { os.Stdout = os.Stderr }
      """
    When canon-go-init-shadowed-import: I run the check command
    Then canon-go-init-shadowed-import: the check exits 1 and prints:
      """
      go-init d.go:3 init performs import side effects or installs global hooks
      go-init e.go:3 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 2
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
