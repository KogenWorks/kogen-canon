Feature: Ignore non-structural keywords in Elixir rescue nesting
  Scenario: Find discarded rescue causes without leaking rescue scope
    Given canon-swallowed-ignore-atom-end: a Mix repository with this Elixir source:
      """
      defmodule Example do
        def report(item, mod) do
          try do
            risky()
          rescue
            e in ArgumentError ->
              log(:end, item.end, e)
            _ -> :ok
          end

          try do
            risky()
          rescue
            e in ArgumentError ->
              log(:do, mod.do, :fn, item.fn, e)
          end

          case value() do
            _ -> :ok
          end
        end

        def nested do
          risky()
        rescue
          e in ArgumentError ->
            if ready?() do
              log(e)
            end

            run(fn ->
              log(e)
            end)
          _ -> :ok
        end
      end
      """
    When canon-swallowed-ignore-atom-end: I run kogen-canon check on the repository
    Then canon-swallowed-ignore-atom-end: the check exits 1 with exactly these swallowed-errors lines:
      """
      swallowed-errors lib/rescue.ex:8 clause discards the failure cause
      swallowed-errors lib/rescue.ex:34 clause discards the failure cause
      swallowed-errors: 2
      """
