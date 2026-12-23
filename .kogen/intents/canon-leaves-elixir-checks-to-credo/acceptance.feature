Feature: Canon leaves Elixir checks to Credo
  This feature runs the built kogen-canon command on fixture folders and reads the canon files that describe its coded checks.

  Scenario: An Elixir folder has no findings
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        def project, do: [app: :shop, version: "0.1.0"]
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "test/orders_test.exs" containing:
      """
      defmodule Shop.OrdersTest do
        use ExUnit.Case

        test "adds prices" do
          assert Shop.Orders.total([%{price: 2, quantity: 3}]) == 6
        end
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "lib/orders.ex" containing:
      """
      defmodule Shop.Orders do
        def total(items) do
          items
          |> Enum.map(fn item ->
            item.price * item.quantity
          end)
          |> Enum.reduce(0, fn value, sum ->
            value + sum
          end)
        end

        def load(id) do
          Shop.Store.fetch(id)
        rescue
          _ -> nil
        end
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "lib/invoices.ex" containing:
      """
      defmodule Shop.Invoices do
        def total(items) do
          items
          |> Enum.map(fn item ->
            item.price * item.quantity
          end)
          |> Enum.reduce(0, fn value, sum ->
            value + sum
          end)
        end
      end
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon check on the folder
    Then canon-leaves-elixir-checks-to-credo: the command prints nothing and exits 0

  Scenario: A Go folder with repeated code and a fixed sleep has four zero counts
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "go.mod" containing:
      """
      module example.com/shop

      go 1.22
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "orders.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "invoices.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "wait_test.go" containing:
      """
      package shop

      import (
          "testing"
          "time"
      )

      func TestWait(t *testing.T) {
          time.Sleep(10 * time.Millisecond)
      }
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon check on the folder
    Then canon-leaves-elixir-checks-to-credo: the command exits 0 and prints exactly:
      """
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  Scenario: An unconditional skip in the same Go folder is the only finding
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "go.mod" containing:
      """
      module example.com/shop

      go 1.22
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "orders.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "invoices.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "wait_test.go" containing:
      """
      package shop

      import (
          "testing"
          "time"
      )

      func TestWait(t *testing.T) {
          time.Sleep(10 * time.Millisecond)
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "later_test.go" containing:
      """
      package shop

      import "testing"

      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon check on the folder
    Then canon-leaves-elixir-checks-to-credo: the command exits 1 and prints exactly:
      """
      go-unconditional-skip later_test.go:6 t.Skip outside an if statement
      go-unconditional-skip: 1
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  Scenario: The rules answer for an Elixir folder has rules and no coded check
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        def project, do: [app: :shop, version: "0.1.0"]
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "test/orders_test.exs" containing:
      """
      defmodule Shop.OrdersTest do
        use ExUnit.Case

        test "adds prices" do
          assert Shop.Orders.total([%{price: 2, quantity: 3}]) == 6
        end
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "lib/orders.ex" containing:
      """
      defmodule Shop.Orders do
        def total(items) do
          items
          |> Enum.map(fn item ->
            item.price * item.quantity
          end)
          |> Enum.reduce(0, fn value, sum ->
            value + sum
          end)
        end

        def load(id) do
          Shop.Store.fetch(id)
        rescue
          _ -> nil
        end
      end
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "lib/invoices.ex" containing:
      """
      defmodule Shop.Invoices do
        def total(items) do
          items
          |> Enum.map(fn item ->
            item.price * item.quantity
          end)
          |> Enum.reduce(0, fn value, sum ->
            value + sum
          end)
        end
      end
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon rules on the folder with --phase build
    Then canon-leaves-elixir-checks-to-credo: the answer has a line starting with "EX1."
    And canon-leaves-elixir-checks-to-credo: the answer has no line starting with Check:

  Scenario: The rules answer for a Go folder has the four Go checks
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "go.mod" containing:
      """
      module example.com/shop

      go 1.22
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "orders.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "invoices.go" containing:
      """
      package shop

      func Total(values []int) int {
          sum := 0
          for _, value := range values {
              sum += value
          }
          return sum
      }
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "wait_test.go" containing:
      """
      package shop

      import (
          "testing"
          "time"
      )

      func TestWait(t *testing.T) {
          time.Sleep(10 * time.Millisecond)
      }
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon rules on the folder with --phase build
    Then canon-leaves-elixir-checks-to-credo: the lines of the answer starting with Check: are exactly:
      """
      Check: go-getenv (19 real problems)
      Check: go-unconditional-skip (18 real problems)
      Check: go-init (8 real problems)
      Check: go-direct-provider-api (0 real problems)
      """

  Scenario: A Rust folder is not read
    Given canon-leaves-elixir-checks-to-credo: the folder has the file "Cargo.toml" containing:
      """
      [package]
      name = "kogen-sample"
      version = "0.1.0"
      """
    And canon-leaves-elixir-checks-to-credo: the folder has the file "src/main.rs" containing:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon check on the folder
    Then canon-leaves-elixir-checks-to-credo: the command prints nothing and exits 0

  Scenario: The canon files describe exactly the remaining checks
    When canon-leaves-elixir-checks-to-credo: I run kogen-canon rules for the file name "main.go"
    Then canon-leaves-elixir-checks-to-credo: the answer has the line:
      """
      - AR1. Duplicated code blocks inside a repository belong in a shared reusable module of that repository before extracting a library.
      """
    And canon-leaves-elixir-checks-to-credo: rules/checks.tsv and the check rows of INDEX.tsv name exactly these checks:
      | go-direct-provider-api |
      | go-getenv |
      | go-init |
      | go-unconditional-skip |
    And canon-leaves-elixir-checks-to-credo: the INDEX.tsv row of "rules/any/reuse.md" gives "none" for "AR1"
    And canon-leaves-elixir-checks-to-credo: the INDEX.tsv row of "rules/elixir/exunit.md" gives "none" for "EX1"
    And canon-leaves-elixir-checks-to-credo: every byte count in INDEX.tsv is the size of the file or check line it names

  Scenario: The README sends Elixir checks to Credo
    Then canon-leaves-elixir-checks-to-credo: README.md says:
      """
      Elixir checks belong in Credo
      Canon keeps no reader for Elixir source
      """
