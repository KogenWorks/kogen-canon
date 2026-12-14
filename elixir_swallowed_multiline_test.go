package main

import (
	"reflect"
	"testing"
)

func TestSwallowedMultilineStrings(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		want         []finding
	}{
		{"string tuple", "defmodule App do\n  def example do\n    \"example\n    {:error, _} -> :ok\n    \"\n  end\nend\n", nil},
		{"string rescue", "defmodule App do\n  def example do\n    risky()\n  rescue\n    RuntimeError ->\n      \"example\n      _ -> :ok\n      \"\n  end\nend\n", nil},
		{"charlist tuple", "defmodule App do\n  def example do\n    'example\n    {:error, _} -> :ok\n    '\n  end\nend\n", nil},
		{"real ok", "defmodule App do\n  def fetch do\n    case read() do\n      {:error, _} -> :ok\n    end\n  end\nend\n", []finding{{"swallowed-errors", "lib/app.ex", 4, "clause discards the failure cause"}}},
		{"real string", "defmodule App do\n  def fetch do\n    case read() do\n      {:error, _} -> \"not available\"\n    end\n  end\nend\n", []finding{{"swallowed-errors", "lib/app.ex", 4, "clause discards the failure cause"}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := checkSwallowed("lib/app.ex", tc.source); !reflect.DeepEqual(got, tc.want) {
				t.Errorf("got %v, want %v", got, tc.want)
			}
		})
	}
}
