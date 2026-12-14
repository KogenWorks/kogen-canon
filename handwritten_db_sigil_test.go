package main

import (
	"reflect"
	"testing"
)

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
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := checkHandwrittenDB("test/a_test.exs", tc.source)
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("findings: %#v; expected %#v", got, tc.want)
			}
		})
	}
}
