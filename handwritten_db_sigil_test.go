package main

import (
	"reflect"
	"testing"
)

func TestHandwrittenCodeQuoteSigils(t *testing.T) {
	tests := []struct {
		name, source, want string
	}{
		{"raw string double", "before ~S\"x\\\"\nafter", "before       \nafter"},
		{"raw string single", "before ~S'x\\'\nafter", "before       \nafter"},
		{"raw charlist double", "before ~C\"x\\\"\nafter", "before       \nafter"},
		{"raw charlist single", "before ~C'x\\'\nafter", "before       \nafter"},
		{"string double", "before ~s\"x\\\"y\"\nafter", "before         \nafter"},
		{"string single", "before ~s'x\\'y'\nafter", "before         \nafter"},
		{"charlist double", "before ~c\"x\\\"y\"\nafter", "before         \nafter"},
		{"charlist single", "before ~c'x\\'y'\nafter", "before         \nafter"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := handwrittenCode(tc.source); got != tc.want {
				t.Fatalf("got %q; want %q", got, tc.want)
			}
		})
	}
}

func TestHandwrittenDBSigilEscapes(t *testing.T) {
	tests := []struct {
		name   string
		source string
		want   []finding
	}{
		{"raw string", "a = ~S(Repo.start_link() ends with \\)\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw charlist", "a = ~C[Repo.start_link() a\\]\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"string", "a = ~s(a\\) Repo.start_link())\n", nil},
		{"charlist", "a = ~c[a\\] Repo.start_link()]\n", nil},
		{"raw string double live", "a = ~S\"foo\\\"\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw string single live", "a = ~S'foo\\'\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw charlist double live", "a = ~C\"foo\\\"\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw charlist single live", "a = ~C'foo\\'\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw string double masked", "a = ~S\"Repo.start_link()\\\"\n", nil},
		{"raw string single masked", "a = ~S'Repo.start_link()\\'\n", nil},
		{"raw charlist double masked", "a = ~C\"Repo.start_link()\\\"\n", nil},
		{"raw charlist single masked", "a = ~C'Repo.start_link()\\'\n", nil},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := checkHandwrittenDB("test/a_test.exs", tc.source)
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %#v; want %#v", got, tc.want)
			}
		})
	}
}

func TestHandwrittenDBNonNestingSigils(t *testing.T) {
	tests := []struct {
		name, source string
		want         []finding
	}{
		{"parentheses", "_ = ~s((hello)\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"brackets", "_ = ~s[[x]\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"braces", "_ = ~s{{x}\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"angles", "_ = ~s<<x>\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"raw", "_ = ~S((x)\nRepo.start_link()\n", []finding{{"handwritten-test-db", "test/a_test.exs", 2, "test manages its own database connection"}}},
		{"mention", "_ = ~s(Repo.start_link())\n", nil},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := checkHandwrittenDB("test/a_test.exs", tc.source)
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %#v; want %#v", got, tc.want)
			}
		})
	}
}

func TestHandwrittenDBAllSigils(t *testing.T) {
	const path = "test/demo_test.exs"
	reproduction := "defmodule DemoTest do\n  def x, do: ~w(Repo.start_link)\n  def y, do: ~r/Sandbox.checkout/\nend\n"
	if got := checkHandwrittenDB(path, reproduction); len(got) != 0 {
		t.Fatalf("got %#v; want no findings", got)
	}
	tests := []struct{ name, sigil, call string }{
		{"word", "~w(Repo.start_link)", "Sandbox.checkout(App.Repo)"},
		{"raw word", "~W(Sandbox.checkout)", "Repo.start_link()"},
		{"regex", "~r/Sandbox.checkout/", "Repo.start_link()"},
		{"raw regex", "~R/Repo.start_link/", "Sandbox.checkout(App.Repo)"},
		{"multi-letter", "~SQL[MyXQL.start_link]", "Repo.start_link()"},
		{"multi-letter with digit", "~SQL2[MyXQL.start_link]", "Repo.start_link()"},
		{"custom", "~q{Exqlite.Sqlite3.open}", "Sandbox.checkout(App.Repo)"},
		{"escaped regex", `~r/prefix\/Sandbox.checkout/i`, "Repo.start_link()"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			source := "defmodule DemoTest do\n  def value, do: " + tc.sigil + "\nend\n"
			if got := checkHandwrittenDB(path, source); len(got) != 0 {
				t.Fatalf("got %#v; want no findings", got)
			}
			want := []finding{{"handwritten-test-db", path, 3, "test manages its own database connection"}}
			source = "defmodule DemoTest do\n  value = " + tc.sigil + "\n  " + tc.call + "\nend\n"
			if got := checkHandwrittenDB(path, source); !reflect.DeepEqual(got, want) {
				t.Fatalf("got %#v; want %#v", got, want)
			}
			want[0].line = 2
			source = "defmodule DemoTest do\n  def value, do: {" + tc.sigil + ", " + tc.call + "}\nend\n"
			if got := checkHandwrittenDB(path, source); !reflect.DeepEqual(got, want) {
				t.Fatalf("got %#v; want %#v", got, want)
			}
		})
	}
}
