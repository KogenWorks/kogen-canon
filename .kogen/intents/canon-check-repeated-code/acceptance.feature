Feature: kogen-canon check reports repeated code blocks
  This feature runs the built kogen-canon command on fixture repositories and observes its output lines and exit code.

  Scenario: An identical function in two Go files is reported with both locations
    Outcome: kogen-canon check prints one duplicate finding naming both file paths and both line numbers; a finding with only block text or one location fails.
    Given canon-check-repeated-code: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And canon-check-repeated-code: a repository file "billing/normalize.go" containing:
      """
      package billing

      import "strings"

      func Normalize(items []string) []string {
          out := make([]string, 0, len(items))
          for _, item := range items {
              item = strings.TrimSpace(item)
              if item == "" {
                  continue
              }
              out = append(out, strings.ToLower(item))
          }
          return out
      }
      """
    And canon-check-repeated-code: a repository file "shipping/normalize.go" containing:
      """
      package shipping

      import "strings"

      var Version = 2

      func Normalize(items []string) []string {
          out := make([]string, 0, len(items))
          for _, item := range items {
              item = strings.TrimSpace(item)
              if item == "" {
                  continue
              }
              out = append(out, strings.ToLower(item))
          }
          return out
      }
      """
    When canon-check-repeated-code: I run the check command
    Then canon-check-repeated-code: the duplicate findings are exactly:
      | billing/normalize.go:5 shipping/normalize.go:7 |
    And canon-check-repeated-code: the duplicate check count line reports 1
    And canon-check-repeated-code: the exit code is 1

  Scenario: Similar code and ignored directories produce no duplicate finding
    Outcome: kogen-canon check prints no duplicate finding and a zero count line; unrelated similar code or copies under vendor or generated reported as duplicates fail.
    Given canon-check-repeated-code: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And canon-check-repeated-code: a repository file "mix.exs" containing:
      """
      defmodule Sample.MixProject do
      end
      """
    And canon-check-repeated-code: a repository file "report/total.go" containing:
      """
      package report

      import "fmt"

      func RenderTotal(total int) string {
          return fmt.Sprintf("total %d", total)
      }
      """
    And canon-check-repeated-code: a repository file "report/summary.go" containing:
      """
      package report

      import "fmt"

      func RenderSummary(names []string) string {
          return fmt.Sprint(len(names), " names")
      }
      """
    And canon-check-repeated-code: a repository file "calc/sum.go" containing:
      """
      package calc

      func Sum(values []int) int {
          total := 0
          for _, value := range values {
              if value > 0 {
                  total += value
              }
          }
          return total
      }
      """
    And canon-check-repeated-code: a repository file "vendor/example.com/dep/sum.go" containing:
      """
      package dep

      func Sum(values []int) int {
          total := 0
          for _, value := range values {
              if value > 0 {
                  total += value
              }
          }
          return total
      }
      """
    And canon-check-repeated-code: a repository file "generated/sum.go" containing:
      """
      package generated

      func Sum(values []int) int {
          total := 0
          for _, value := range values {
              if value > 0 {
                  total += value
              }
          }
          return total
      }
      """
    And canon-check-repeated-code: a repository file "lib/shop/pricing.ex" containing:
      """
      defmodule Shop.Pricing do
        def total(items) do
          items
          |> Enum.filter(fn item -> item.qty > 0 end)
          |> Enum.map(fn item -> item.price * item.qty end)
          |> Enum.sum()
        end
      end
      """
    When canon-check-repeated-code: I run the check command
    Then canon-check-repeated-code: there are no duplicate findings
    And canon-check-repeated-code: the duplicate check count line reports 0
    And canon-check-repeated-code: the exit code is 0

  Scenario: Two distinct duplicated blocks in Go and Elixir files are both reported in one run
    Outcome: one kogen-canon check run prints two duplicate findings, one for the Go pair and one for the Elixir pair, each with both file paths and line numbers; stopping after the first pair fails.
    Given canon-check-repeated-code: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And canon-check-repeated-code: a repository file "mix.exs" containing:
      """
      defmodule Sample.MixProject do
      end
      """
    And canon-check-repeated-code: a repository file "users/lookup.go" containing:
      """
      package users

      func Find(ids []int, want int) int {
          for i, id := range ids {
              if id == want {
                  return i
              }
          }
          return -1
      }
      """
    And canon-check-repeated-code: a repository file "orders/lookup.go" containing:
      """
      package orders

      /* scans the ids */
      func Find(ids []int, want int) int {
        for i, id := range ids { // walk the ids
          if id == want {
            return i
          }
        }

        return   -1
      }
      """
    And canon-check-repeated-code: a repository file "lib/shop/pricing.ex" containing:
      """
      defmodule Shop.Pricing do
        def total(items) do
          items
          |> Enum.filter(fn item -> item.qty > 0 end)
          |> Enum.map(fn item -> item.price * item.qty end)
          |> Enum.sum()
        end
      end
      """
    And canon-check-repeated-code: a repository file "lib/shop/invoice.ex" containing:
      """
      defmodule Shop.Invoice do
        # sums the line items
        def total(items) do
            items   # keep only bought
            |> Enum.filter(fn item -> item.qty > 0 end)
            |> Enum.map(fn item -> item.price * item.qty end)
            |>   Enum.sum()
        end
      end
      """
    When canon-check-repeated-code: I run the check command
    Then canon-check-repeated-code: the duplicate findings are exactly:
      | lib/shop/invoice.ex:3 lib/shop/pricing.ex:2 |
      | orders/lookup.go:4 users/lookup.go:3 |
    And canon-check-repeated-code: the duplicate check count line reports 2
    And canon-check-repeated-code: the exit code is 1

  Scenario: The repeated-code rule and its check are listed by the rules command
    Outcome: kogen-canon rules prints the new rule line and one Check line for the duplicate check in both the build and review phases; leaving either registry entry out fails.
    Given canon-check-repeated-code: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And canon-check-repeated-code: a repository file "mix.exs" containing:
      """
      defmodule Sample.MixProject do
      end
      """
    When canon-check-repeated-code: I run the rules command with phase "build"
    Then canon-check-repeated-code: the rules output has a line saying duplicated code blocks belong in a shared reusable module before extracting a library
    And canon-check-repeated-code: the rules output lists one duplicate check with 0 real problems
    When canon-check-repeated-code: I run the rules command with phase "review"
    Then canon-check-repeated-code: the rules output has a line saying duplicated code blocks belong in a shared reusable module before extracting a library
    And canon-check-repeated-code: the rules output lists one duplicate check with 0 real problems
