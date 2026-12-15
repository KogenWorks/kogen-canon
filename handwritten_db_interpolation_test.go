package main

import (
	"reflect"
	"testing"
)

func TestHandwrittenDBInterpolation(t *testing.T) {
	const path = "test/demo_test.exs"
	tests := []struct {
		name, source string
		line         int
	}{
		{"string", "defmodule A do\n def value(conn), do: \"#{MyApp.Repo.checkout(conn)}\"\nend\n", 2},
		{"charlist", "defmodule A do\n def value, do: '#{Ecto.Adapters.SQL.Sandbox.checkout(MyApp.Repo)}'\nend\n", 2},
		{"string heredoc", "defmodule A do\n \"\"\"\n #{MyApp.Repo.start_link()}\n \"\"\"\nend\n", 3},
		{"charlist heredoc", "defmodule A do\n '''\n #{MyApp.Repo.start_link()}\n '''\nend\n", 3},
		{"sigil", "defmodule A do\n ~s\"#{MyApp.Repo.checkout(conn)}\"\nend\n", 2},
		{"sigil heredoc", "defmodule A do\n ~s\"\"\"\n #{MyApp.Repo.checkout(conn)}\n \"\"\"\nend\n", 3},
		{"nested expression", "defmodule A do\n ~s(#{[{:ok, :ok}, Postgrex.start_link()]})\nend\n", 2},
		{"literal mentions", "@a \"#{:ok} Repo.checkout()\"\n@b 'Sandbox.checkout()'\n@c ~s(Postgrex.start_link())\n", 0},
		{"nested string", "@a \"#{inspect(\"MyApp.Repo.start_link()\")}\"\n", 0},
		{"escaped", "@a \"\\#{Repo.checkout()}\"\n@b '\\#{Sandbox.checkout()}'\n@c ~s\"\\#{Postgrex.start_link()}\"\n", 0},
		{"raw", "@a ~S\"#{Repo.checkout()}\"\n@b ~R/#{Postgrex.start_link()}/\n", 0},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			var want []finding
			if tc.line != 0 {
				want = []finding{{"handwritten-test-db", path, tc.line, "test manages its own database connection"}}
			}
			if got := checkHandwrittenDB(path, tc.source); !reflect.DeepEqual(got, want) {
				t.Fatalf("got %#v; want %#v", got, want)
			}
		})
	}
}
