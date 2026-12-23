Feature: Find manifests in subfolders
  This feature runs kogen-canon check on fixture repositories whose manifests sit in subfolders or at the root.

  Scenario: go.mod only in cli runs the Go checks on the files under cli
    Given checks-find-manifests-in-subfolders: a repository file "cli/go.mod" containing:
      """
      module example.com/studio/cli

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/skip_test.go" containing:
      """
      package cli

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "scripts/skip_test.go" containing:
      """
      package scripts

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-unconditional-skip cli/skip_test.go:6 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-unconditional-skip: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: a manifest in a deeply nested folder is found
    Given checks-find-manifests-in-subfolders: a repository file "services/billing/api/internal/worker/go.mod" containing:
      """
      module example.com/worker

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "services/billing/api/internal/worker/pkg/skip_test.go" containing:
      """
      package pkg

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-unconditional-skip services/billing/api/internal/worker/pkg/skip_test.go:6 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-unconditional-skip: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: go.mod in one subfolder and mix.exs in another run the Go checks on the Go subfolder only
    Given checks-find-manifests-in-subfolders: a repository file "cli/go.mod" containing:
      """
      module example.com/studio/cli

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "web/mix.exs" containing:
      """
      defmodule Web.MixProject do
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/skip_test.go" containing:
      """
      package cli

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "web/skip_test.go" containing:
      """
      package web

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-unconditional-skip cli/skip_test.go:6 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-unconditional-skip: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: manifests at the root behave as before
    Given checks-find-manifests-in-subfolders: a repository file "go.mod" containing:
      """
      module example.com/root

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "mix.exs" containing:
      """
      defmodule Root.MixProject do
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "pkg/skip_test.go" containing:
      """
      package pkg

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-unconditional-skip pkg/skip_test.go:6 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-unconditional-skip: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: Existing checks
    Then checks-find-manifests-in-subfolders: the project's configured checks pass
