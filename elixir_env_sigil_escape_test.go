package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvPairedSigilEscapes(t *testing.T) {
	t.Parallel()
	for _, letter := range []string{"s", "S", "r", "R"} {
		t.Run(letter, func(t *testing.T) {
			t.Parallel()
			source := "defmodule Demo.Worker do\n" +
				" @masked ~" + letter + `[a [b\] System.get_env("SECRET")]` + "\n" +
				" @visible ~" + letter + `[a [b\\] <> System.get_env("SECRET")` + "\nend\n"
			want := []finding{{"elixir-env-in-lib", "lib/app.ex", 3, "environment access outside a Config or Release module"}}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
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
