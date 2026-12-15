package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvInlineModules(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name, source string
		lines        []int
	}{
		{"config", `defmodule Demo.Config, do: def(port, do: System.get_env("PORT"))`, nil},
		{"release", `defmodule Demo.Release, do: def(mode, do: Mix.env())`, nil},
		{"worker", `defmodule Demo.Worker, do: def(port, do: System.get_env("PORT"))`, []int{1}},
		{"following in worker", "defmodule Demo.Worker do\n  defmodule Demo.Config, do: :ok\n  def port, do: System.get_env(\"PORT\")\nend", []int{3}},
		{"nested inline returns to config", `defmodule Demo.Config, do: (defmodule Demo.Worker, do: :ok; Mix.env())`, nil},
		{"later call on same line", `defmodule Demo.Config, do: Mix.env(); Mix.env()`, []int{1}},
		{"same line in worker", `defmodule Demo.Worker do; defmodule Demo.Config, do: :ok; Mix.env(); end`, []int{1}},
		{"same line after block", `defmodule Demo.Worker do; defmodule Demo.Config, do: :ok; end; Mix.env()`, []int{1}},
		{"same line after paren", `if true, do: (defmodule Demo.Config, do: :ok); Mix.env()`, []int{1}},
		{"following at top level", "defmodule Demo.Config, do: :ok\nMix.env()", []int{2}},
		{"worker inside config", `defmodule Demo.Config do
  defmodule Demo.Worker, do: def(port, do: System.get_env("PORT"))
end`, []int{2}},
		{"config inside worker", `defmodule Demo.Worker do
  defmodule Demo.Config, do: def(port, do: System.get_env("PORT"))
end`, nil},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			var want []finding
			for _, line := range tc.lines {
				want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"})
			}
			if got := checkElixirEnv("lib/app.ex", tc.source); !reflect.DeepEqual(got, want) {
				t.Errorf("findings: %#v; expected %#v", got, want)
			}
		})
	}
}
