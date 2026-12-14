package main

import (
	"reflect"
	"testing"
)

func TestExUnitMultilineBracketedAsync(t *testing.T) {
	serial := finding{"exunit-serial-without-reason", "test/demo_test.exs", 2, "serial test module has no listed reason"}
	later := finding{"exunit-serial-without-reason", "test/demo_test.exs", 5, "serial test module has no listed reason"}
	for _, tc := range []struct {
		name   string
		source string
		want   []finding
	}{
		{"async", "\nuse ExUnit.Case, [\n  async: true\n]", nil},
		{"spaced async", "\nuse ExUnit.Case, [\n  async:  true\n]", nil},
		{"false", "\nuse ExUnit.Case, [\n  async: false\n]", []finding{serial}},
		{"omitted", "\nuse ExUnit.Case, [\n  tag: :slow\n]", []finding{serial}},
		{"nested", "\nuse ExUnit.Case, [\n  tag: [\n    async: true\n  ]\n]", []finding{serial}},
		{"nested on one line", "\nuse ExUnit.Case, [\n  tag: [async: true]\n]", []finding{serial}},
		{"trueish", "\nuse ExUnit.Case, [\n  async: trueish\n]", []finding{serial}},
		{"expression", "\nuse ExUnit.Case, [\n  async: true\n] ++ [\n  tag: :slow\n]", []finding{serial}},
		{"later serial", "\nuse ExUnit.Case, [\n  async: true\n]\nuse App.DataCase", []finding{later}},
		{"bracketed top level", "\nuse MyApp.DataCase, [foo: [bar: 1], async: true]", nil},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got := checkExUnit("test/demo_test.exs", tc.source, false)
			if !reflect.DeepEqual(got, tc.want) {
				t.Errorf("got %#v, want %#v", got, tc.want)
			}
		})
	}
}
