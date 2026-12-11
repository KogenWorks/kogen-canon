package main

import (
	"bytes"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func fixture(t *testing.T, files map[string]string) string {
	t.Helper()
	root := t.TempDir()
	for name, text := range files {
		path := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(path), 0755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte(text), 0644); err != nil {
			t.Fatal(err)
		}
	}
	return root
}
func TestGoChecks(t *testing.T) {
	root := fixture(t, map[string]string{"go.mod": "module sample\n", "nested/sample_test.go": `package sample
func test() {
 time.Sleep(1)
 t.Skip("always")
 if short { t.Skip("conditional") }
 t.Skipf("ignored")
 t.SkipNow()
 for i := 0; i < 3; i++ { time.Sleep(1) }
 for !ready { time.Sleep(1) }
 for { if ready { break }; time.Sleep(1) }
 for range items { if ready { break }; time.Sleep(1) }
 for range items { time.Sleep(1) }
}
`, ".git/ignored_test.go": "invalid Go", "ordinary.go": "invalid Go"})
	got, checks, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{{"go-test-fixed-sleep", "nested/sample_test.go", 3, "fixed sleep outside a condition-checking loop"}, {"go-unconditional-skip", "nested/sample_test.go", 4, "t.Skip outside an if statement"}, {"go-test-fixed-sleep", "nested/sample_test.go", 8, "fixed sleep outside a condition-checking loop"}, {"go-test-fixed-sleep", "nested/sample_test.go", 12, "fixed sleep outside a condition-checking loop"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
	if !reflect.DeepEqual(checks, []string{"go-test-fixed-sleep", "go-unconditional-skip", "go-getenv", "go-init"}) {
		t.Fatal(checks)
	}
}
func TestElixirChecks(t *testing.T) {
	root := fixture(t, map[string]string{"mix.exs": "", "test/serial_reasons.txt": "# test/unlisted_test.exs\ntest/listed_test.exs needs global state\n", "test/listed_test.exs": "use ExUnit.Case, async: false\n", "test/unlisted_test.exs": "use ExUnit.Case\nuse App.DataCase, async: false\nuse ExUnit.Case,\n  async: true\nuse App.DataCase, async: true\nuse Other.Module\n", "lib/app.ex": `defmodule App.Config do
 def env do
  System.get_env("CONFIG")
 end
 defmodule Worker do
  def env, do: Mix.env()
 end
 System.get_env("CONFIG")
end
defmodule App.Release do
 Mix.env()
end
defmodule App.Worker do
 System.get_env("WORKER")
end
Mix.env()
`, "legacy_test.go": "invalid Go"})
	got, checks, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var locations []string
	for _, f := range got {
		locations = append(locations, f.check+" "+f.file)
	}
	if !reflect.DeepEqual(locations, []string{"elixir-env-in-lib lib/app.ex", "elixir-env-in-lib lib/app.ex", "elixir-env-in-lib lib/app.ex", "exunit-serial-without-reason test/unlisted_test.exs", "exunit-serial-without-reason test/unlisted_test.exs"}) {
		t.Fatal(got)
	}
	var lines []int
	for _, f := range got {
		lines = append(lines, f.line)
	}
	if !reflect.DeepEqual(lines, []int{6, 14, 16, 1, 2}) {
		t.Fatal(lines)
	}
	if !reflect.DeepEqual(checks, []string{"exunit-serial-without-reason", "elixir-env-in-lib", "per-test-db", "swallowed-errors", "home-config-defaults"}) {
		t.Fatal(checks)
	}
	if len(checkExUnit("test/missing_test.exs", "use ExUnit.Case", false)) != 1 {
		t.Fatal("missing reasons must list nothing")
	}
}
func TestCommandOutput(t *testing.T) {
	for _, tc := range []struct {
		name  string
		files map[string]string
		want  string
		code  int
	}{
		{"no stacks", map[string]string{"sample_test.go": "invalid", "lib/app.ex": "Mix.env()"}, "", 0},
		{"zero counts", map[string]string{"go.mod": "", "mix.exs": ""}, "go-test-fixed-sleep: 0\ngo-unconditional-skip: 0\ngo-getenv: 0\ngo-init: 0\nexunit-serial-without-reason: 0\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\n", 0},
		{"finding", map[string]string{"mix.exs": "", "test/a_test.exs": "use ExUnit.Case\n"}, "exunit-serial-without-reason test/a_test.exs:1 serial test module has no listed reason\nexunit-serial-without-reason: 1\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\n", 1},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, tc.files)
			var out, stderr bytes.Buffer
			code := run([]string{"check", root}, &out, &stderr)
			if code != tc.code || out.String() != tc.want || stderr.Len() != 0 {
				t.Fatalf("code=%d stdout=%q stderr=%q", code, out.String(), stderr.String())
			}
		})
	}
}
func TestUsage(t *testing.T) {
	for _, args := range [][]string{nil, {"check"}, {"other", "."}, {"check", ".", "extra"}} {
		var out, stderr bytes.Buffer
		if code := run(args, &out, &stderr); code != 2 || out.Len() != 0 || strings.TrimSpace(stderr.String()) != "usage: kogen-canon check <repo-dir>" {
			t.Fatalf("args=%v code=%d stdout=%q stderr=%q", args, code, out.String(), stderr.String())
		}
	}
}
func TestExUnitAsyncMustBeTrue(t *testing.T) {
	source := "use ExUnit.Case, async: false # async: true\nuse ExUnit.Case, async: true == false\nuse ExUnit.Case, async: true # accepted\n"
	got := checkExUnit("test/example_test.exs", source, false)
	if len(got) != 2 || got[0].line != 1 || got[1].line != 2 {
		t.Fatalf("got %#v", got)
	}
}
func TestNestedManifestOwnership(t *testing.T) {
	root := fixture(t, map[string]string{
		"go.mod": "", "nested/go.mod": "", "outer_test.go": "package p\nfunc f() { time.Sleep(1) }\n", "nested/inner_test.go": "package p\nfunc f() { time.Sleep(1) }\n",
		"mix.exs": "", "test/nested/mix.exs": "", "test/serial_reasons.txt": "test/nested/test/a_test.exs parent reason\n",
		"test/helper.ex":              "defmodule Helper do\n def create do\n  storage_up([])\n end\nend\n",
		"test/outer_test.exs":         "use ExUnit.Case, async: true\ntest \"outer\" do\n Helper.create()\nend\n",
		"test/nested/test/a_test.exs": "use ExUnit.Case\ntest \"inner\" do\n Helper.create()\nend\n",
	})
	got, checks, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	counts := map[string]int{}
	for _, f := range got {
		counts[f.check+" "+f.file]++
	}
	want := map[string]int{"go-test-fixed-sleep outer_test.go": 1, "go-test-fixed-sleep nested/inner_test.go": 1, "exunit-serial-without-reason test/nested/test/a_test.exs": 1, "per-test-db test/outer_test.exs": 1}
	if !reflect.DeepEqual(counts, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
	if len(checks) != 9 {
		t.Fatal(checks)
	}
}
