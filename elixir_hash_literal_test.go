package main

import (
	"reflect"
	"testing"
)

func TestElixirHashRepository(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct {
		name, source string
		want         []finding
	}{
		{"bare", "defmodule Foo.Bar do\n  def f(c), do: if c == ?#, do: System.get_env(\"SECRET\")\nend\n", []finding{{"elixir-env-in-lib", "lib/reader.ex", 2, "environment access outside a Config or Release module"}}},
		{"escaped and comments", `defmodule Foo.Bar do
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
 end
`, []finding{{"elixir-env-in-lib", "lib/reader.ex", 2, "environment access outside a Config or Release module"}}},
		{"comments and exemptions", `defmodule App.Config do
  def f(c), do: if c == ?#, do: System.get_env("SECRET")
end
 defmodule App.Release do
  def f(c), do: if c == ?\#, do: System.get_env("SECRET")
 end
 # System.get_env("SECRET")
 foo?# System.get_env("SECRET")
 x# comment System.get_env("SECRET")
 foo?\# System.get_env("SECRET")
`, nil},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{"mix.exs": "", "lib/reader.ex": tc.source})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tc.want) {
				t.Errorf("got %#v, want %#v", got, tc.want)
			}
		})
	}
}
