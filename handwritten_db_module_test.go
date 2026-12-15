package main

import (
	"reflect"
	"testing"
)

func TestHandwrittenDBModuleOwnership(t *testing.T) {
	tests := []struct {
		name   string
		source string
		line   int
	}{
		{"sibling before", "defmodule A do\n use App.DataCase\n Repo.checkout()\nend\ndefmodule B do\n Repo.start_link()\nend\n", 6},
		{"sibling after", "defmodule B do\n Repo.start_link()\nend\ndefmodule A do\n use App.DataCase\nend\n", 2},
		{"nested module", "defmodule A do\n use App.DataCase\n defmodule B do\n Repo.checkout()\n end\nend\n", 4},
		{"nested use", "defmodule A do\n defmodule B do\n use App.DataCase\n end\n Repo.checkout()\nend\n", 5},
		{"masked use", "defmodule A do\n @moduledoc \"\"\"\n use App.DataCase\n \"\"\"\n # use App.DataCase\n Postgrex.start_link()\nend\n", 6},
		{"outside module", "use App.DataCase\ndefmodule A do\n Repo.checkout()\nend\n", 3},
		{"exempt siblings", "defmodule A do\n use App.DataCase\n Repo.checkout()\nend\ndefmodule B do\n use App.DataCase\n Repo.start_link()\nend\n", 0},
		{"interpolation siblings", "defmodule A do\n use App.DataCase\n _ = \"#{Repo.checkout()}\"\nend\ndefmodule B do\n _ = \"#{Postgrex.start_link()}\"\nend\n", 6},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			var want []finding
			if tc.line != 0 {
				want = []finding{{"handwritten-test-db", "test/a_test.exs", tc.line, "test manages its own database connection"}}
			}
			got := checkHandwrittenDB("test/a_test.exs", tc.source)
			if !reflect.DeepEqual(got, want) {
				t.Fatalf("findings: %#v; expected %#v", got, want)
			}
		})
	}
}
