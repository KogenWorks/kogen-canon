package main

import (
	"reflect"
	"strings"
	"testing"
)

func TestQuoteCharacterLiterals(t *testing.T) {
	for _, literal := range []string{`?"`, `?'`, `?\"`, `?\'`, `65`, `?#`} {
		t.Run(literal, func(t *testing.T) {
			prefix := "defmodule M do\n @q " + literal + "\n"
			suffix := "\n @s \"done\"\n @a 'other'\nend\n"
			tests := []struct {
				name string
				got  []finding
				want finding
			}{
				{"handwritten", checkHandwrittenDB("test/m_test.exs", prefix+" Repo.start_link()"+suffix), finding{"handwritten-test-db", "test/m_test.exs", 3, "test manages its own database connection"}},
				{"exunit", checkExUnit("test/m_test.exs", prefix+" use App.DataCase"+suffix, false), finding{"exunit-serial-without-reason", "test/m_test.exs", 3, "serial test module has no listed reason"}},
				{"env", checkElixirEnv("lib/m.ex", prefix+" def value, do: System.get_env(\"SECRET\")"+suffix), finding{"elixir-env-in-lib", "lib/m.ex", 3, "environment access outside a Config or Release module"}},
				{"database", checkPerTestDB("test/m_test.exs", prefix+" test \"direct\" do\n  storage_up(database: \"x\")\n end"+suffix, nil), finding{"per-test-db", "test/m_test.exs", 4, "test creates a database"}},
			}
			for _, tc := range tests {
				t.Run(tc.name, func(t *testing.T) {
					if !reflect.DeepEqual(tc.got, []finding{tc.want}) {
						t.Errorf("got %v, want %v", tc.got, tc.want)
					}
				})
			}
			helpers := dbHelpers(map[string]string{"support.ex": prefix + " def create do\n  storage_up(database: \"x\")\n end" + suffix})
			if !helpers["M.create"] {
				t.Errorf("got %v, want M.create", helpers)
			}
		})
	}
}

func TestQuoteCharacterLiteralsAroundTestBlocks(t *testing.T) {
	for _, literal := range []string{`?"`, `?'`, `?\"`, `?\'`, `65`, `?#`} {
		t.Run(literal, func(t *testing.T) {
			source := "defmodule M do\n test \"quiet\" do\n  x = " + literal + "\n end\n def make, do: storage_up(database: \"y\")\n test \"direct\" do\n  y = " + literal + "\n  storage_up(database: \"z\")\n end\n @s \"done\"\n @a 'other'\nend\n"
			want := []finding{{"per-test-db", "test/m_test.exs", 8, "test creates a database"}}
			if got := checkPerTestDB("test/m_test.exs", source, nil); !reflect.DeepEqual(got, want) {
				t.Errorf("got %v, want %v", got, want)
			}
		})
	}
}

func TestPredicateNamesBeforeQuotesStayStrings(t *testing.T) {
	source := "defmodule M do\n @q empty?\"Repo.start_link()\"\n @r ?' # Repo.checkout()\n @s \"Repo.checkout()\"\nend\n"
	if got := checkHandwrittenDB("test/m_test.exs", source); len(got) != 0 {
		t.Errorf("got %v, want no findings", got)
	}
	env := "defmodule M do\n @q empty?\"System.get_env(1)\"\n @r ?\" # System.get_env(2)\n @s \"System.get_env(3)\"\nend\n"
	if got := checkElixirEnv("lib/m.ex", env); len(got) != 0 {
		t.Errorf("got %v, want no findings", got)
	}
}

func TestHashQuoteCharacter(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct {
		name, source, character string
		want                    bool
	}{
		{"bare", `?# + 1`, "#", true},
		{"escaped", `c == ?\#`, "#", true},
		{"predicate", `foo?#`, "#", false},
		{"escaped predicate", `foo?\#`, "#", false},
		{"identifier comment", `x# comment`, "#", false},
		{"comment", `# comment`, "#", false},
		{"single quote", `?'`, "'", true},
		{"escaped double quote", `?\"`, `"`, true},
		{"predicate quote", `foo?"`, `"`, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := quoteCharacter(tc.source, strings.Index(tc.source, tc.character)); got != tc.want {
				t.Errorf("got %v, want %v", got, tc.want)
			}
		})
	}
}
