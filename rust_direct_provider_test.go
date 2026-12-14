package main

import (
	"reflect"
	"testing"
)

func TestRustDirectProvider(t *testing.T) {
	provider := "https://api.openai.com/v1/responses\nOPENAI_API_KEY\n"
	manifest := func(name string) string { return "[package]\nname = \"" + name + "\"\nversion = \"0.1.0\"\n" }
	reason := "direct model provider API or key reference"
	cases := []struct {
		name  string
		files map[string]string
		want  []finding
	}{
		{"component", map[string]string{"Cargo.toml": manifest("kogen-context"), "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}},
		{"spaced package table", map[string]string{"Cargo.toml": "[ package ]\nname = \"kogen-context\"\n", "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}},
		{"root name", map[string]string{"Cargo.toml": manifest("kogen"), "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}},
		{"clean", map[string]string{"Cargo.toml": manifest("kogen-doctor"), "src/main.rs": "fn main() {}"}, nil},
		{"executor", map[string]string{"Cargo.toml": manifest("kogen-executor"), "src/main.rs": provider}, nil},
		{"other", map[string]string{"Cargo.toml": manifest("my-app") + "[[bin]]\nname = \"kogen-tool\"\n", "src/main.rs": provider}, nil},
		{"prefix boundary", map[string]string{"Cargo.toml": manifest("kogenic"), "src/main.rs": provider}, nil},
		{"integration tests", map[string]string{"Cargo.toml": manifest("kogen-context"), "tests/api.rs": provider, "src/tests/api.rs": provider}, []finding{{"go-direct-provider-api", "src/tests/api.rs", 1, reason}, {"go-direct-provider-api", "src/tests/api.rs", 2, reason}}},
		{"nested", map[string]string{"Cargo.toml": manifest("kogen-context"), "sample/Cargo.toml": manifest("my-app"), "sample/main.rs": provider, "tool/Cargo.toml": manifest("kogen-tool"), "tool/main.rs": provider}, []finding{{"go-direct-provider-api", "tool/main.rs", 1, reason}, {"go-direct-provider-api", "tool/main.rs", 2, reason}}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, checks, err := checkRepository(fixture(t, tc.files))
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tc.want) {
				t.Errorf("findings got %#v, want %#v", got, tc.want)
			}
			if len(checks) != 0 {
				t.Errorf("checks got %v, want none", checks)
			}
		})
	}
}
