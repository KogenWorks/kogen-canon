package main

import (
	"path/filepath"
	"reflect"
	"testing"
)

func TestGoExpansionAndEnumeration(t *testing.T) {
	tests := []struct {
		name, path, source string
		lines              []int
	}{
		{"operations", "service/file.go", "package service\nimport (\"os\"; env \"os\"; \"net/http\")\nfunc handleReq() { _ = os.ExpandEnv(\"$FOO\"); _ = os.Environ() }\nfunc Run(_ *http.Request) { _ = env.ExpandEnv(\"$FOO\"); _ = env.Environ() }\nfunc serve() { _ = env.Environ() }\nfunc backend() { _ = env.ExpandEnv(\"$FOO\") }\n", []int{3, 3, 4, 4, 5, 6}},
		{"references", "library/file.go", "package library\nimport o \"os\"\nvar first = o.ExpandEnv(\"$test_flag\")\nfunc Load(value string) {\n_ = o.ExpandEnv(\"${TEST_FLAG}\")\n_ = o.ExpandEnv(\"$B_TEST\")\n_ = o.ExpandEnv(\"${A_TEST_B}/$TEST_FLAG\")\n_ = o.ExpandEnv(\"TEST_FLAG A_TEST_B B_TEST $COLOR\")\n_ = o.ExpandEnv(value)\n_ = o.Environ()\n_ = o.ExpandEnv(\"$BACKEND\")\n_ = o.ExpandEnv(\"$$TEST_FLAG ${TEST_FLAG\")\n}\n", []int{3, 5, 6, 7}},
		{"shadowed import", "library/file.go", "package library\nimport o \"os\"\nvar _ = o.Environ\nfunc Handle(o struct { ExpandEnv func(string) string; Environ func() []string }) { _ = o.ExpandEnv(\"$TEST_FLAG\"); _ = o.Environ() }\n", nil},
		{"empty expansion", "library/file.go", "package library\nimport \"os\"\nvar _ = os.ExpandEnv(\"\")\nfunc Handle() { _ = os.ExpandEnv(\"\") }\n", []int{4}},
		{"config package", "settings/file.go", "package config\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_CONFIG\")\nfunc Handle() { _ = os.ExpandEnv(\"$FOO\"); _ = os.Environ() }\n", []int{3}},
		{"configuration directory", "configuration/file.go", "package settings\nimport \"os\"\nfunc Handle() { _ = os.ExpandEnv(\"$FOO\"); _ = os.Environ() }\n", nil},
		{"release", "cmd/release/main.go", "package main\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_RELEASE\")\nfunc backend() { _ = os.ExpandEnv(\"$FOO\"); _ = os.Environ() }\n", []int{3}},
		{"testdata", "testdata/file.go", "package sample\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_FLAG\")\nfunc Handle() { _ = os.Environ() }\n", nil},
		{"test", "test/file.go", "package sample\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_FLAG\")\nfunc Handle() { _ = os.Environ() }\n", nil},
		{"tests", "tests/file.go", "package sample\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_FLAG\")\nfunc Handle() { _ = os.Environ() }\n", nil},
		{"harness", "harness/file.go", "package sample\nimport \"os\"\nvar x = os.ExpandEnv(\"$TEST_FLAG\")\nfunc Handle() { _ = os.Environ() }\n", nil},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{tc.path: tc.source})
			got := checkGoProduction(filepath.Join(root, tc.path), tc.path)
			var lines []int
			for _, f := range got {
				if f.check == "go-getenv" {
					if f.file != tc.path {
						t.Errorf("path: %s; expected %s", f.file, tc.path)
					}
					lines = append(lines, f.line)
				}
			}
			if !reflect.DeepEqual(lines, tc.lines) {
				t.Errorf("lines: %v; expected %v", lines, tc.lines)
			}
		})
	}
}
