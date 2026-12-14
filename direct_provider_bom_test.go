package main

import (
	"reflect"
	"testing"
)

func TestBOMManifestClassification(t *testing.T) {
	for _, tc := range []struct {
		name     string
		manifest string
		classify func(string) bool
		want     bool
	}{
		{"go single", "module github.com/KogenWorks/kogen-doctor\n", isKogenComponent, true},
		{"go factored", "module (\n github.com/KogenWorks/kogen-doctor\n)\n", isKogenComponent, true},
		{"go executor", "module github.com/KogenWorks/kogen-executor\n", isKogenComponent, false},
		{"go other", "module github.com/KogenWorks/sample\n", isKogenComponent, false},
		{"rust component", "[package]\nname = \"kogen-context\"\n", isRustKogenComponent, true},
		{"rust executor", "[package]\nname = \"kogen-executor\"\n", isRustKogenComponent, false},
		{"rust other", "[package]\nname = \"my-app\"\n", isRustKogenComponent, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			for _, prefix := range []string{"", "\uFEFF"} {
				if got := tc.classify(prefix + tc.manifest); got != tc.want {
					t.Errorf("prefix %q: got %t, want %t", prefix, got, tc.want)
				}
			}
		})
	}
}

func TestBOMManifestProviderFindings(t *testing.T) {
	reason := "direct model provider API or key reference"
	for _, tc := range []struct {
		name         string
		manifestFile string
		manifest     string
		sourceFile   string
		source       string
		want         []finding
	}{
		{"go single", "go.mod", "module github.com/KogenWorks/kogen-doctor\n", "client.go", "package client\nconst endpoint = \"https://api.openai.com/v1\"\n", []finding{{"go-direct-provider-api", "client.go", 2, reason}}},
		{"go factored", "go.mod", "module (\n github.com/KogenWorks/kogen-doctor\n)\n", "client.go", "package client\nconst endpoint = \"https://api.openai.com/v1\"\n", []finding{{"go-direct-provider-api", "client.go", 2, reason}}},
		{"go executor", "go.mod", "module github.com/KogenWorks/kogen-executor\n", "client.go", "package client\nconst endpoint = \"https://api.openai.com/v1\"\n", nil},
		{"go other", "go.mod", "module github.com/KogenWorks/sample\n", "client.go", "package client\nconst endpoint = \"https://api.openai.com/v1\"\n", nil},
		{"rust component", "Cargo.toml", "[package]\nname = \"kogen-context\"\n", "client.rs", "const ENDPOINT: &str = \"https://api.openai.com/v1\";\n", []finding{{"go-direct-provider-api", "client.rs", 1, reason}}},
		{"rust executor", "Cargo.toml", "[package]\nname = \"kogen-executor\"\n", "client.rs", "const ENDPOINT: &str = \"https://api.openai.com/v1\";\n", nil},
		{"rust other", "Cargo.toml", "[package]\nname = \"my-app\"\n", "client.rs", "const ENDPOINT: &str = \"https://api.openai.com/v1\";\n", nil},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, _, err := checkRepository(fixture(t, map[string]string{tc.manifestFile: "\uFEFF" + tc.manifest, tc.sourceFile: tc.source}))
			if err != nil {
				t.Fatal(err)
			}
			var provider []finding
			for _, f := range got {
				if f.check == "go-direct-provider-api" {
					provider = append(provider, f)
				}
			}
			if !reflect.DeepEqual(provider, tc.want) {
				t.Errorf("got %#v, want %#v", provider, tc.want)
			}
		})
	}
}
