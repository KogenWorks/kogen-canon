package main

import (
	"fmt"
	"path/filepath"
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
			root := fixture(t, map[string]string{"go.mod": "module sample\n", tc.sibling: tc.declaration, "library/register.go": "package library\nfunc init() { " + tc.init + " }\n"})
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

func TestGoInitHookVariable(t *testing.T) {
	tests := []struct {
		name, declaration, init string
		want                    bool
	}{
		{"variable value", "func noop() {}; var first = noop; var onStart = first", "onStart = noop", true},
		{"variable chain", "func noop() {}; var first = noop; var second = first; var onStart = second; var other = second", "onStart = noop; other = noop", true},
		{"function conversion", "func noop() {}; var onStart = (func())(noop)", "onStart = noop", true},
		{"named conversion", "type Hook func(); func noop() {}; var onStart = Hook(noop)", "onStart = noop", true},
		{"grouped binding", "func noop() {}; var count, first = 1, noop; var onStart, total = first, count", "onStart = noop; total = 2", true},
		{"grouped scalar", "func noop() {}; var count, first = 1, noop; var onStart, total = first, count", "count = 2; total = 3", false},
		{"scalar chain", "var size = 3; var limit = size; var again = limit", "again = 2", false},
		{"variable cycle", "var a = b; var b = a", "a = nil", false},
		{"unknown value", "var a = missing", "a = nil", false},
		{"shadowed chain", "func noop() {}; var first = noop; var onStart = first", "onStart := func() {}; onStart()", false},
		{"named function type", "type Hook func(); var onStart Hook", "onStart = func() {}", true},
		{"parenthesized function type", "type Hook (func()); var onStart (Hook)", "onStart = func() {}", true},
		{"generic function type", "type Hook[T, U any] func(T, U); var onStart Hook[int, string]", "onStart = func(int, string) {}", true},
		{"generic single argument type", "type Hook[T any] func(T); var onStart Hook[int]", "onStart = func(int) {}", true},
		{"named function alias", "type Hook = func(); var onStart Hook", "onStart = func() {}", true},
		{"parenthesized function value", "func noop() {}; var onStart = (noop)", "onStart = noop", true},
		{"function value", "func noop() {}; var onStart = noop", "onStart = noop", true},
		{"typed group", "type Hook func(); var first, second Hook = nil, nil", "second = func() {}", true},
		{"generic data type", "type Box[T any] struct{ value T }; var item Box[int]", "item = Box[int]{}", false},
		{"first name of a group", "var count, cb = 1, func() {}", "count = 2", false},
		{"second name of a group", "var count, cb = 1, func() {}", "cb = func() {}", true},
		{"named data type", "type Count int; var count Count", "count = 1", false},
		{"data value", "var size = 3; var limit = size", "limit = 2", false},
		{"local closure", "", "local := func() {}; local()", false},
		{"shadowed hook", "type Hook func(); var onStart Hook", "onStart := func() {}; onStart()", false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{"go.mod": "module sample\n", "library/hook.go": "package library\n" + tc.declaration + "\nfunc init() { " + tc.init + " }\n"})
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
				want = []string{"library/hook.go:3"}
			}
			if !reflect.DeepEqual(locations, want) {
				t.Errorf("locations: %v; expected %v", locations, want)
			}
		})
	}
}

func TestGoInitImportSelectors(t *testing.T) {
	tests := []struct {
		name, source string
		want         []finding
	}{
		{"error construction", "package lib\nimport \"errors\"\nvar errBoom error\nfunc init() { errBoom = errors.New(\"boom\") }\n", nil},
		{"aliased error construction", "package lib\nimport e \"errors\"\nvar errBoom error\nfunc init() { errBoom = e.New(\"boom\") }\n", nil},
		{"other New", "package lib\nimport errors \"example.test/errors\"\nfunc init() { errors.New(\"boom\") }\n", []finding{{"go-init", "library/a.go", 3, "init performs import side effects or installs global hooks"}}},
		{"other errors selector", "package lib\nimport \"errors\"\nfunc init() { errors.Join(nil) }\n", []finding{{"go-init", "library/a.go", 3, "init performs import side effects or installs global hooks"}}},
		{"error construction and side effect", "package lib\nimport (\"errors\"; \"log\")\nvar errBoom error\nfunc init() { errBoom = errors.New(\"boom\"); log.SetFlags(0) }\n", []finding{{"go-init", "library/a.go", 4, "init performs import side effects or installs global hooks"}}},
		{"shadowed call", "package lib\nimport \"os\"\nvar _ = os.Args\nfunc init() { os := local{}; os.Run() }\n", nil},
		{"shadowed assignment", "package lib\nimport \"os\"\nvar _ = os.Args\nfunc init() { os := local{}; os.n = 1 }\n", nil},
		{"combined reproduction", "package lib\nimport \"os\"\nvar _ = os.Args\ntype local struct{ n int }\nfunc (local) Run() {}\nfunc init() { os := local{}; os.Run(); os.n = 1 }\n", nil},
		{"imported call", "package lib\nimport \"log\"\nfunc init() { log.SetFlags(0) }\n", []finding{{"go-init", "library/a.go", 3, "init performs import side effects or installs global hooks"}}},
		{"receiver method", "package lib\nimport \"log\"\ntype Server struct{}\nfunc (s *Server) init() { log.SetFlags(0) }\nfunc init() { log.SetFlags(0) }\n", []finding{{"go-init", "library/a.go", 5, "init performs import side effects or installs global hooks"}}},
		{"imported assignment", "package lib\nimport \"os\"\nfunc init() { os.Stdout = os.Stderr }\n", []finding{{"go-init", "library/a.go", 3, "init performs import side effects or installs global hooks"}}},
		{"nested imported assignment", "package lib; import (\"net/http\"; \"time\"); func init() { http.DefaultClient.Timeout = time.Second }\n", []finding{{"go-init", "library/a.go", 1, "init performs import side effects or installs global hooks"}}},
		{"deep aliased assignment", "package lib\nimport pkg \"example.test/globals\"\nfunc init() { pkg.A.B.C = 1 }\n", []finding{{"go-init", "library/a.go", 3, "init performs import side effects or installs global hooks"}}},
		{"local field", "package lib\nimport \"time\"\nfunc init() { var client struct{ Timeout time.Duration }; client.Timeout = time.Second }\n", nil},
		{"shadowed nested assignment", "package lib\nimport (\"net/http\"; \"time\")\nvar _ = http.DefaultClient\nfunc init() { var http struct{ DefaultClient struct{ Timeout time.Duration } }; http.DefaultClient.Timeout = time.Second }\n", nil},
		{"shadowed assignment with call", "package lib\nimport (\"net/http\"; \"log\")\nvar _ = http.DefaultClient\nfunc init() { var http struct{ DefaultClient struct{ Timeout int } }; http.DefaultClient.Timeout = 1; log.SetFlags(0) }\n", []finding{{"go-init", "library/a.go", 4, "init performs import side effects or installs global hooks"}}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{"library/a.go": tc.source})
			got := checkGoProduction(filepath.Join(root, "library/a.go"), "library/a.go")
			if !reflect.DeepEqual(got, tc.want) {
				t.Errorf("findings: %v; expected %v", got, tc.want)
			}
		})
	}
}
