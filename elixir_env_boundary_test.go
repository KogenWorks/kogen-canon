package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvBoundaries(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name, source string
		lines        []int
	}{
		{"lookalikes", "defmodule Worker do\n MySystem.get_env()\n CustomMix.env()\n System.get_env_map()\n _éSystem.get_env()\n Other.System.get_env()\n Other.Mix.env()\n Other.Elixir.System.fetch_env!()\n System.get_env!()\n System.get_envé()\n System.fetch_env1()\n System.fetch_env?()\n Mix.env!()\n Mix.env_extra()\nend", nil},
		{"identifier boundaries", "defmodule Worker do\n aSystem.get_env\n 1System.get_env\n _System.get_env\n éSystem.get_env\n System.get_envx\n System.get_env1\n System.get_env_\n System.get_env́\n System.fetch_env!x\n Mix.env?\nend", nil},
		{"unicode continuations", "defmodule Worker do\n System.get_env·x()\n a·System.get_env(); Mix.env()\n System.fetch_env!·x()\nend", []int{3}},
		{"valid after lookalikes", "defmodule Worker do\n MySystem.get_env(); System.get_env()\n MySystem.get_env(); System.fetch_env()\n MySystem.get_env(); System.fetch_env!()\n MySystem.get_env(); Mix.env()\n Elixir.System.get_env()\n Elixir.Mix.env()\n System.fetch_env! \"X\"\nend", []int{2, 3, 4, 5, 6, 7, 8}},
		{"scope at valid call", "defmodule Worker.Config do MySystem.get_env() end; defmodule Worker do System.get_env() end\ndefmodule Worker do MySystem.get_env() end; defmodule Worker.Config do System.fetch_env!() end\ndefmodule Worker do MySystem.get_env() end; defmodule Worker.Release do Mix.env() end", []int{1}},
		{"bare hash", "defmodule Foo.Bar do\n  def f(c), do: if c == ?#, do: System.get_env(\"SECRET\")\nend", []int{2}},
		{"escaped hash and comments", `defmodule Foo.Bar do
  def f(c), do: if c == ?\#, do: System.get_env("SECRET")
  # System.get_env("SECRET")
  foo?# System.get_env("SECRET")
  x# comment System.get_env("SECRET")
  foo?\# System.get_env("SECRET")
end
 defmodule App.Config do
  def f(c), do: if c == ?#, do: System.get_env("SECRET")
 end
 defmodule App.Release do
  def f(c), do: if c == ?\#, do: System.get_env("SECRET")
 end`, []int{2}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			var want []finding
			for _, line := range tc.lines {
				want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"})
			}
			if got := checkElixirEnv("lib/app.ex", tc.source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
}
