package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvPairedSigilEscapes(t *testing.T) {
	t.Parallel()
	for _, pair := range []struct{ open, close string }{{"(", ")"}, {"[", "]"}, {"{", "}"}, {"<", ">"}} {
		for _, letter := range []string{"s", "S", "r", "R"} {
			t.Run(pair.open+letter, func(t *testing.T) {
				t.Parallel()
				source := "defmodule Demo.Worker do\n" +
					" @literal ~" + letter + pair.open + "before\\" + pair.close + "\n" +
					" System.get_env(\"SECRET\")\n" + pair.close + "\n" +
					" System.fetch_env(\"SECRET\")\nend\n"
				want := []finding{{"elixir-env-in-lib", "lib/app.ex", 5, "environment access outside a Config or Release module"}}
				if letter == "S" || letter == "R" {
					want = append([]finding{{"elixir-env-in-lib", "lib/app.ex", 3, "environment access outside a Config or Release module"}}, want...)
				}
				if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
					t.Errorf("got %#v, want %#v", got, want)
				}
			})
		}
	}
}

func TestElixirEnvUnpairedSigilEscapes(t *testing.T) {
	t.Parallel()
	for _, delimiter := range []string{"/", "|", `"`, "'"} {
		for _, letter := range []string{"s", "r"} {
			t.Run(delimiter+letter, func(t *testing.T) {
				t.Parallel()
				source := "defmodule Demo.Worker do\n @masked ~" + letter + delimiter + "before\\" + delimiter + " Mix.env" + delimiter + "\nend\n"
				if got := checkElixirEnv("lib/app.ex", source); len(got) != 0 {
					t.Errorf("got %#v, want no findings", got)
				}
			})
		}
	}
}

func TestElixirEnvRawSigilBackslash(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ name, literal, call string }{
		{"paren", `~S(path\)`, `System.get_env("SECRET")`},
		{"quote", `~S"path\"`, `System.fetch_env("SECRET")`},
		{"bracket", `~W[a\]`, `Mix.env()`},
		{"slash", `~R/a\/`, `Mix.env()`},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			source := "defmodule Demo.Worker do\n @literal " + tc.literal + ", " + tc.call + "\n " + tc.call + "\nend\n"
			want := []finding{
				{"elixir-env-in-lib", "lib/app.ex", 2, "environment access outside a Config or Release module"},
				{"elixir-env-in-lib", "lib/app.ex", 3, "environment access outside a Config or Release module"},
			}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
}
