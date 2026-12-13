package main

import (
	"fmt"
	"reflect"
	"testing"
)

func TestGoEnvironmentAndInit(t *testing.T) {
	root := fixture(t, map[string]string{
		"go.mod":                   "module sample\n",
		"server/handler.go":        "package server\nimport o \"os\"\nfunc Handle() { o.Getenv(\"URL\") }\n",
		"backend/backend.go":       "package backend\nimport \"os\"\nfunc SelectBackend() { os.LookupEnv(\"BACKEND\") }\n",
		"service/run.go":           "package service\nimport \"os\"\nfunc Run() { os.Getenv(\"TEST_ONLY_DISABLE_AUTH\") }\n",
		"config/config.go":         "package config\nimport \"os\"\nfunc Load() { os.Getenv(\"URL\") }\n",
		"cmd/release/main.go":      "package main\nimport \"os\"\nfunc main() { os.Getenv(\"RELEASE_VERSION\") }\n",
		"testdata/harness/main.go": "package main\nimport (\"os\"; \"log\")\nfunc init() { log.SetFlags(0) }\nfunc main() { os.Getenv(\"HARNESS_MODE\") }\n",
		"library/register.go":      "package library\nimport \"database/sql\"\nfunc init() { sql.Register(\"custom\", nil) }\n",
		"library/tables.go":        "package library\nvar table [2]int\nfunc init() { for i := range table { table[i] = i*i } }\n",
		"library/local.go":         "package library\nfunc init() { var f func(); f = func() {}; f() }\n",
		"library/patterns.go":      "package library\nimport \"regexp\"\nvar patterns [1]*regexp.Regexp\nfunc init() { patterns[0] = regexp.MustCompile(\"x\") }\n",
		"library/hook.go":          "package library\nvar Hook = func() {}\nfunc init() { Hook = func() {} }\n",
		"logging/hook.go":          "package logging\nimport \"log\"\nfunc init() { log.SetFlags(0) }\n",
	})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var locations []string
	for _, f := range got {
		if f.reason == "" {
			t.Fatal("empty reason")
		}
		locations = append(locations, fmt.Sprintf("%s %s:%d", f.check, f.file, f.line))
	}
	want := []string{"go-getenv backend/backend.go:3", "go-init library/hook.go:3", "go-init library/register.go:3", "go-init logging/hook.go:3", "go-getenv server/handler.go:3", "go-getenv service/run.go:3"}
	if !reflect.DeepEqual(locations, want) {
		t.Fatalf("got %v want %v", locations, want)
	}
}

func TestGoInitSiblingHook(t *testing.T) {
	tests := []struct {
		name, sibling, declaration, init string
		want                             bool
	}{
		{"sibling value", "library/hooks.go", "package library\nvar Hook = func() {}\n", "Hook = func() {}", true},
		{"sibling type", "library/hooks.go", "package library\nvar Hook func()\n", "Hook = func() {}", true},
		{"local variable", "library/hooks.go", "package library\nvar Hook func()\n", "Hook := func() {}; Hook()", false},
		{"other directory", "elsewhere/hooks.go", "package library\nvar Hook func()\n", "Hook = func() {}", false},
		{"other package", "library/hooks.go", "package foreign\nvar Hook func()\n", "Hook = func() {}", false},
		{"sibling data", "library/hooks.go", "package library\nvar Hook int\n", "Hook = 1", false},
		{"test sibling", "library/hooks_test.go", "package library\nvar Hook func()\n", "Hook = func() {}", false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{
				"go.mod":              "module sample\n",
				tc.sibling:            tc.declaration,
				"library/register.go": "package library\nfunc init() { " + tc.init + " }\n",
			})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			var locations []string
			for _, f := range got {
				if f.check == "go-init" {
					locations = append(locations, fmt.Sprintf("%s:%d", f.file, f.line))
				}
			}
			var want []string
			if tc.want {
				want = []string{"library/register.go:2"}
			}
			if !reflect.DeepEqual(locations, want) {
				t.Errorf("locations: %v; expected %v", locations, want)
			}
		})
	}
}
