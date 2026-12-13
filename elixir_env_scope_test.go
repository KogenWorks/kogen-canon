package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvBlockWords(t *testing.T) {
	t.Parallel()
	for _, line := range []string{
		"@bounds %{start: 0, end: 10}", "@kind :end", "def last(m), do: m.end",
		"@kind :do", "@kind :fn", "@bounds %{do: 1}", "@bounds %{fn: 1}",
		"@kind m.do", "@kind m.fn",
	} {
		t.Run(line, func(t *testing.T) {
			t.Parallel()
			source := "defmodule App.Config do\n " + line + "\n def port, do: System.get_env(\"PORT\")\nend\nMix.env()\n"
			want := []finding{{"elixir-env-in-lib", "lib/app.ex", 5, "environment access outside a Config or Release module"}}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
	t.Run("nested and real blocks", func(t *testing.T) {
		t.Parallel()
		source := `defmodule App.Config do
  @bounds %{start: 0, end: 10}
  defmodule Inner do
    @kind :do
    def a, do: System.get_env("A")
  end
  def b, do: Enum.map([1], fn x -> System.get_env("B") end)
  def c do
    System.get_env("C")
  end
end
Mix.env()
`
		want := []finding{{"elixir-env-in-lib", "lib/app.ex", 5, "environment access outside a Config or Release module"}, {"elixir-env-in-lib", "lib/app.ex", 12, "environment access outside a Config or Release module"}}
		if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
			t.Errorf("got %#v, want %#v", got, want)
		}
	})
}
