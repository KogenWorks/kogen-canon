Feature: Reuse one masked copy of each Elixir source in the declaration checks
  This feature runs the actual kogen-canon check command on Elixir fixture repositories mixing real declarations with quoted fake ones, and inspects how the three declaration checks mask their input.

  Scenario: Real per-test database violations are reported and hidden test and helper declarations are not
    Given canon-reuse-elixir-source-mask: a repository file "mix.exs" containing:
      """
      defmodule P.MixProject do
      end
      """
    And canon-reuse-elixir-source-mask: a repository file "test/support/db.ex" containing:
      """
      defmodule P.DB do
        # def commented_helper do
        #   storage_up([])
        # end
        @doc '''
        def heredoc_helper do
          storage_up([])
        end
        '''
        def note, do: "def quoted_helper do storage_up([]) end"
        def create_db(name) do
          label = "café 日本語"
          storage_up(database: name, label: label)
        end

        def make_sql(name) do
          Repo.query!("CREATE DATABASE #{name}")
        end
      end
      """
    And canon-reuse-elixir-source-mask: a repository file "test/support/more.ex" containing:
      """
      defmodule P.More do
        # ünï 日本語
        def build_db(name), do: storage_up(name)
      end
      """
    And canon-reuse-elixir-source-mask: a repository file "test/orders_test.exs" containing:
      """
      defmodule P.OrdersTest do
        use ExUnit.Case, async: true

        # test "commented fake" do
        #   storage_up([])
        # end
        @moduledoc '''
        test "heredoc fake" do
          storage_up([])
        end
        '''
        @fake "test \"quoted fake\" do storage_up([]) end"

        test "naïve café 日本語" do
          P.DB.create_db("x")
        end

        test "multibyte then call" do
          label = "ünïcode 日本語"
          storage_up(database: label)
        end

        test "calls hidden helpers only" do
          heredoc_helper()
          commented_helper()
          quoted_helper()
        end

        test "runs sql helper" do
          P.DB.make_sql("z")
        end

        test "builds" do
          P.More.build_db("y")
        end
      end
      """
    When canon-reuse-elixir-source-mask: I run the check command
    Then canon-reuse-elixir-source-mask: the per-test-db findings are exactly, in order:
      | test/orders_test.exs:15 |
      | test/orders_test.exs:20 |
      | test/orders_test.exs:30 |
      | test/orders_test.exs:34 |
    And canon-reuse-elixir-source-mask: the function dbHelpers computes codeOnly once before its declaration loop and reuses it for the offset check
    And canon-reuse-elixir-source-mask: the function checkPerTestDB computes codeOnly once before its declaration loop and reuses it for the offset check

  Scenario: Real swallowed-error clauses are reported and hidden declarations are not
    Given canon-reuse-elixir-source-mask: a repository file "mix.exs" containing:
      """
      defmodule P.MixProject do
      end
      """
    And canon-reuse-elixir-source-mask: a repository file "lib/swallow.ex" containing:
      """
      defmodule P.Swallow do
        @moduledoc '''
        def fake_doc do
          case read() do
            {:error, _reason} -> :error
          end
        end
        '''
        # def fake_comment do
        #   _ -> :error
        # end
        @fake "def fake_inline do case x do _ -> :error end end"

        def real(x) do
          msg = "héllo wörld 日本語"
          case read(x) do
            {:error, _reason} -> {:error, msg}
          end
        end

        def other(x) do
          risky(x)
        rescue
          _failure -> :error
        end
      end
      """
    When canon-reuse-elixir-source-mask: I run the check command
    Then canon-reuse-elixir-source-mask: the swallowed-errors findings are exactly, in order:
      | lib/swallow.ex:17 |
      | lib/swallow.ex:24 |
    And canon-reuse-elixir-source-mask: the function checkSwallowed computes codeOnly once before its declaration loop and reuses it for the offset check
