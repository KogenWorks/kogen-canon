package main

import (
	"reflect"
	"testing"
)

func TestSwallowedRescueSections(t *testing.T) {
	findingAt := func(line int) []finding {
		return []finding{{"swallowed-errors", "lib/a.ex", line, "clause discards the failure cause"}}
	}
	for _, tc := range []struct {
		name, source string
		want         []finding
	}{
		{"commented rescue", "def run do\n risky()\nrescue # ignore\n _ -> :ok\nend\n", findingAt(4)},
		{"plain else", "def run do\n try do\n risky()\n rescue\n e -> raise e\n else\n _ -> :ok\n end\nend\n", nil},
		{"commented else", "def run do\n try do\n risky()\n rescue\n e -> raise e\n else # success\n _ -> :ok\n end\nend\n", nil},
		{"plain after", "def run do\n try do\n risky()\n rescue\n e -> raise e\n after\n case cleanup() do\n _ -> :ok\n end\n end\nend\n", nil},
		{"commented after", "def run do\n try do\n risky()\n rescue\n e -> raise e\n after # cleanup\n case cleanup() do\n _ -> :ok\n end\n end\nend\n", nil},
		{"nested sections", "def run do\n try do\n risky()\n rescue\n ArgumentError ->\n try do\n if ready() do\n recover()\n else\n defer()\n end\n after # cleanup\n release()\n end\n _ -> :ok\n end\n end\n", findingAt(15)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := checkSwallowed("lib/a.ex", tc.source); !reflect.DeepEqual(got, tc.want) {
				t.Errorf("got %v, want %v", got, tc.want)
			}
		})
	}
}

func TestSwallowedRescueKeywordTokens(t *testing.T) {
	source := `defmodule Example do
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
`
	want := []finding{
		{"swallowed-errors", "lib/a.ex", 8, "clause discards the failure cause"},
		{"swallowed-errors", "lib/a.ex", 30, "clause discards the failure cause"},
	}
	if got := checkSwallowed("lib/a.ex", source); !reflect.DeepEqual(got, want) {
		t.Errorf("got %v, want %v", got, want)
	}
}
