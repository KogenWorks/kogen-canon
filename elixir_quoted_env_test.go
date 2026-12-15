package main

import (
	"reflect"
	"testing"
)

func TestElixirEnvQuotedInterpolation(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ name, open, close string }{
		{"string", `"`, `"`}, {"charlist", `'`, `'`},
		{"string heredoc", "\"\"\"\n", "\n\"\"\""}, {"charlist heredoc", "'''\n", "\n'''"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			for _, module := range []string{"Worker", "Config", "Release"} {
				source := "defmodule App." + module + " do\n" + tc.open + `https://#{System.get_env("API_HOST")}` + tc.close + "\nend\n"
				line := 2
				if tc.name == "string heredoc" || tc.name == "charlist heredoc" {
					line = 3
				}
				var want []finding
				if module == "Worker" {
					want = []finding{{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"}}
				}
				if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
					t.Errorf("got %#v, want %#v", got, want)
				}
			}
			source := "defmodule App.Worker do\n" + tc.open + `System.get_env and Mix.env \#{Mix.env()}` + tc.close + "\nend\n"
			if got := checkElixirEnv("lib/app.ex", source); len(got) != 0 {
				t.Errorf("got %#v, want no findings", got)
			}
		})
	}
}
