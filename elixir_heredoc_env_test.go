package main

import (
	"reflect"
	"testing"
)

func TestElixirHeredocSigilEnv(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name, source string
		want         []finding
	}{
		{"lower double", "defmodule App.Worker do\n @text ~s\"\"\"\n System.get_env(\"literal\")\n #{System.get_env(\"actual\")}\n \"\"\"\nend\n", []finding{{"elixir-env-in-lib", "lib/app.ex", 4, "environment access outside a Config or Release module"}}},
		{"lower single", "defmodule App.Worker do\n @text ~c'''\n System.get_env(\"literal\")\n #{System.get_env(\"actual\")}\n '''\nend\n", []finding{{"elixir-env-in-lib", "lib/app.ex", 4, "environment access outside a Config or Release module"}}},
		{"raw double", "defmodule App.Worker do\n @text ~S\"\"\"\n inline \"\"\" text\n #{System.get_env(\"raw\")}\n System.get_env(\"literal\")\n \"\"\"\nend\n", nil},
		{"raw single multi", "defmodule App.Worker do\n @text ~SQL'''\n inline ''' text\n #{System.get_env(\"raw\")}\n System.get_env(\"literal\")\n '''\nend\n", nil},
	}
	for _, triple := range []string{"\"\"\"", "'''"} {
		for _, prefix := range []string{" ", "\t", ""} {
			source := "defmodule App.Worker do\n @text ~s" + triple + "\n example " + triple + "\n #{System.get_env(\"live\")}\n System.get_env(\"literal\")\n" + prefix + triple + "\n def run, do: System.get_env(\"live\")\nend\n"
			tests = append(tests, struct {
				name, source string
				want         []finding
			}{triple + " closer " + prefix, source, []finding{{"elixir-env-in-lib", "lib/app.ex", 4, "environment access outside a Config or Release module"}, {"elixir-env-in-lib", "lib/app.ex", 7, "environment access outside a Config or Release module"}}})
		}
		tests = append(tests, struct {
			name, source string
			want         []finding
		}{triple + " literal", "defmodule App.Worker do\n @text ~s" + triple + "\n example " + triple + "\n System.get_env(\"literal\")\n " + triple + "\nend\n", nil})
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := checkElixirEnv("lib/app.ex", tc.source); !reflect.DeepEqual(got, tc.want) {
				t.Errorf("got %#v, want %#v", got, tc.want)
			}
		})
	}
}
