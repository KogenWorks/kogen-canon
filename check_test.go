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
	root := fixture(t, map[string]string{"go.mod": "module sample\n", "nested/sample_test.go": `package sample; import "testing"
func test(t *testing.T) {
 time.Sleep(1)
 t.Skip("always")
 if short { t.Skip("conditional") }
 t.Skipf("ignored")
 t.SkipNow()
 if short { t.Skipf("conditional") }
 if short { t.SkipNow() }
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
	want := []finding{{"go-test-fixed-sleep", "nested/sample_test.go", 3, "fixed sleep outside a condition-checking loop"}, {"go-unconditional-skip", "nested/sample_test.go", 4, "t.Skip outside an if statement"}, {"go-unconditional-skip", "nested/sample_test.go", 6, "t.Skipf outside an if statement"}, {"go-unconditional-skip", "nested/sample_test.go", 7, "t.SkipNow outside an if statement"}, {"go-test-fixed-sleep", "nested/sample_test.go", 10, "fixed sleep outside a condition-checking loop"}, {"go-test-fixed-sleep", "nested/sample_test.go", 14, "fixed sleep outside a condition-checking loop"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
	if !reflect.DeepEqual(checks, []string{"go-test-fixed-sleep", "go-unconditional-skip", "go-getenv", "go-init", "go-direct-provider-api", "duplicate-code-block"}) {
		t.Fatal(checks)
	}
}
func TestGoSkipReceivers(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		want         []finding
	}{
		{"testing parameters", `package p
import ("testing"; tst "testing")
func f(tt *testing.T, b *testing.B, f *tst.F, x testing.TB) {
 tt.Skip("later"); b.SkipNow(); f.Skipf("later"); x.Skip()
 func(sub *testing.T) { sub.SkipNow() }(tt)
}`, []finding{
			{"go-unconditional-skip", "a_test.go", 4, "tt.Skip outside an if statement"},
			{"go-unconditional-skip", "a_test.go", 4, "b.SkipNow outside an if statement"},
			{"go-unconditional-skip", "a_test.go", 4, "f.Skipf outside an if statement"},
			{"go-unconditional-skip", "a_test.go", 4, "x.Skip outside an if statement"},
			{"go-unconditional-skip", "a_test.go", 5, "sub.SkipNow outside an if statement"},
		}},
		{"conditional and other receivers", `package p
import "testing"
func f(tt *testing.T, b *testing.B, f *testing.F, x interface{ Skip(...any) }) {
 if true { tt.Skip(); b.SkipNow(); f.Skipf("") }
 x.Skip(); t := thing{}; t.Skip()
}`, nil},
		{"other package", `package p
import testing "example.com/other"
func f(t *testing.T) { t.Skip() }`, nil},
		{"shadowing", `package p
import "testing"
func f(t *testing.T) { { t := thing{}; t.Skip() }; t.Skip() }`, []finding{{"go-unconditional-skip", "a_test.go", 3, "t.Skip outside an if statement"}}},
		{"expression", `package p
import "testing"
func f(t *testing.T) {
 switch 1 { case 1: t.Skip(); case 2: t.Skipf(""); default: t.SkipNow() }
}`, nil},
		{"type", `package p
import "testing"
func f(t *testing.T, x any) {
 switch x.(type) { case int: t.Skip(); case bool: t.Skipf(""); default: t.SkipNow() }
}`, nil},
		{"select receive", `package p
import "testing"
func f(t *testing.T, ch chan int) {
 select { case <-ch: t.Skip() }
 t.Skip()
}`, []finding{{"go-unconditional-skip", "a_test.go", 5, "t.Skip outside an if statement"}}},
		{"outside branch", `package p
import "testing"
func f(t *testing.T) {
 switch t.Skip(); 1 { case 1: }
 switch 1 { case t.Skip(): }
 select { default: t.Skip() }
 if true { t.Skip() }
 t.Skip()
}`, []finding{{"go-unconditional-skip", "a_test.go", 4, "t.Skip outside an if statement"}, {"go-unconditional-skip", "a_test.go", 5, "t.Skip outside an if statement"}, {"go-unconditional-skip", "a_test.go", 8, "t.Skip outside an if statement"}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, map[string]string{"a_test.go": tc.source})
			got, err := checkGo(filepath.Join(root, "a_test.go"), "a_test.go")
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("received %#v, expected %#v", got, tc.want)
			}
		})
	}
}

func TestGoSleepImports(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		lines        []int
	}{
		{"alias and loops", `package p
import clock "time"
func f() {
 clock.Sleep(1)
 for !ready() { clock.Sleep(1) }
 for { if ready() { break }; clock.Sleep(1) }
 for range items { if ready() { break }; clock.Sleep(1) }
 for range items { clock.Sleep(1) }
}`, []int{4, 8}},
		{"other imports", `package p
import (time "example.com/fake"; "example.com/pause")
func f() { time.Sleep(1); pause.Sleep(1) }`, nil},
		{"local shadow", `package p
import clock "time"
func f() { clock := napper{}; clock.Sleep(1); time := napper{}; time.Sleep(1) }`, nil},
		{"default import", "package p\nimport \"time\"\nfunc f() { time.Sleep(1) }", []int{3}},
		{"no import", "package p\nfunc f() { time.Sleep(1) }", []int{2}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, map[string]string{"sample_test.go": tc.source})
			got, err := checkGo(filepath.Join(root, "sample_test.go"), "sample_test.go")
			if err != nil {
				t.Fatal(err)
			}
			var lines []int
			for _, f := range got {
				if f.check == "go-test-fixed-sleep" {
					lines = append(lines, f.line)
				}
			}
			if !reflect.DeepEqual(lines, tc.lines) {
				t.Fatalf("received %v, expected %v", lines, tc.lines)
			}
		})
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
	if !reflect.DeepEqual(checks, []string{"exunit-serial-without-reason", "elixir-env-in-lib", "per-test-db", "swallowed-errors", "home-config-defaults", "handwritten-test-db", "duplicate-code-block"}) {
		t.Fatal(checks)
	}
	if len(checkExUnit("test/missing_test.exs", "use ExUnit.Case", false)) != 1 {
		t.Fatal("missing reasons must list nothing")
	}
	source := `defmodule App.Worker do
 # System.get_env("EXAMPLE")
 @moduledoc "Mix.env() and #{Mix.env()}"
 @doc '''
 Mix.env()
 '''
 def a, do: System.get_env("A") # Mix.env()
 def b, do: Mix.env() # comment
end
`
	want := []finding{{"elixir-env-in-lib", "lib/example.ex", 3, "environment access outside a Config or Release module"}, {"elixir-env-in-lib", "lib/example.ex", 7, "environment access outside a Config or Release module"}, {"elixir-env-in-lib", "lib/example.ex", 8, "environment access outside a Config or Release module"}}
	if got := checkElixirEnv("lib/example.ex", source); !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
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
		{"zero counts", map[string]string{"go.mod": "", "mix.exs": ""}, "go-test-fixed-sleep: 0\ngo-unconditional-skip: 0\ngo-getenv: 0\ngo-init: 0\ngo-direct-provider-api: 0\nexunit-serial-without-reason: 0\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\nduplicate-code-block: 0\n", 0},
		{"finding", map[string]string{"mix.exs": "", "test/a_test.exs": "use ExUnit.Case\n"}, "exunit-serial-without-reason test/a_test.exs:1 serial test module has no listed reason\nexunit-serial-without-reason: 1\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\nduplicate-code-block: 0\n", 1},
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
	source := "use ExUnit.Case, async: false # async: true\nuse ExUnit.Case, async: true == false\nuse ExUnit.Case, async: true # accepted\n@moduledoc '''\nuse ExUnit.Case\n'''\nuse ExUnit.Case # serial\nuse ExUnit.Case,\n async: true\n"
	got := checkExUnit("test/example_test.exs", source, false)
	want := []finding{{"exunit-serial-without-reason", "test/example_test.exs", 1, "serial test module has no listed reason"}, {"exunit-serial-without-reason", "test/example_test.exs", 2, "serial test module has no listed reason"}, {"exunit-serial-without-reason", "test/example_test.exs", 7, "serial test module has no listed reason"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
	for _, tc := range []struct {
		name, source   string
		listed, serial bool
	}{
		{"bracketed", "use Studio.DataCase, [async: true]", false, false},
		{"bracketed spaces", "use ExUnit.Case, [async:  true]", false, false},
		{"bracketed tab", "use ExUnit.Case, [async:\ttrue]", false, false},
		{"bracketed spaced false", "use ExUnit.Case, [async:  false]", false, true},
		{"last", "use ExUnit.Case, [tag: :slow, async: true ]", false, false},
		{"first", "use ExUnit.Case, [async: true, tag: :fast]", false, false},
		{"false", "use ExUnit.Case, [async: false]", false, true},
		{"absent", "use ExUnit.Case, [tag: :slow]", false, true},
		{"empty", "use ExUnit.Case, []", false, true},
		{"dynamic", "use ExUnit.Case, [tag: :slow, async: enabled]", false, true},
		{"trueish", "use ExUnit.Case, [async: trueish]", false, true},
		{"conjunction", "use Studio.DataCase, [async: true && enabled]", false, true},
		{"nested", "use ExUnit.Case, [tag: [async: true]]", false, true},
		{"nested comma", "use ExUnit.Case, [tag: [async: true, level: 1]]", false, true},
		{"nested tuple", "use ExUnit.Case, [tag: {:slow, async: true, level: 1}]", false, true},
		{"nested call", "use ExUnit.Case, [tag: settings(:slow, async: true, level: 1)]", false, true},
		{"list expression", "use ExUnit.Case, [async: true] ++ options", false, true},
		{"two lists expression", "use ExUnit.Case, [async: true] ++ [tag: :slow]", false, true},
		{"unbracketed nested list", "use MyApp.DataCase, foo: [async: true, bar: 1]", false, true},
		{"unbracketed nested map", "use MyApp.DataCase, foo: %{async: true, bar: 1}", false, true},
		{"unbracketed top level", "use MyApp.DataCase, foo: [bar: 1], async: true", false, false},
		{"bare", "use ExUnit.Case, async: true", false, false},
		{"multiline", "use ExUnit.Case,\n async: true", false, false},
		{"listed", "use ExUnit.Case, [async: false]", true, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got := checkExUnit("test/example_test.exs", "\n"+tc.source, tc.listed)
			var want []finding
			if tc.serial {
				want = []finding{{"exunit-serial-without-reason", "test/example_test.exs", 2, "serial test module has no listed reason"}}
			}
			if !reflect.DeepEqual(got, want) {
				t.Fatalf("received %#v, expected %#v", got, want)
			}
		})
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
		t.Fatalf("got %#v, want %#v", counts, want)
	}
	if len(checks) != 12 {
		t.Fatal(checks)
	}
}
func TestDirectProvider(t *testing.T) {
	literals := []string{"api.openai.com", "api.anthropic.com", "generativelanguage.googleapis.com", "api.x.ai", "dashscope.aliyuncs.com", "OPENAI_API_KEY", "ANTHROPIC_API_KEY", "GEMINI_API_KEY", "GOOGLE_API_KEY", "XAI_API_KEY", "DASHSCOPE_API_KEY"}
	source := "package p\n" + strings.Join(literals, "\n") + "\n" + literals[0] + " " + literals[1] + "\n"
	root := fixture(t, map[string]string{
		"go.mod": "module example.com/kogen-doctor\n", "all.go": source, "ignored_test.go": "package p\n// OPENAI_API_KEY\n", "ignored.txt": source,
		"executor/go.mod": "module example.com/kogen-executor\n", "executor/a.go": source,
		"other/go.mod": "module example.com/sample\n", "other/a.go": source,
		"inner/go.mod": "module kogen\n", "inner/a.go": "// OPENAI_API_KEY\n",
	})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var provider []finding
	for _, f := range got {
		if f.check == "go-direct-provider-api" {
			provider = append(provider, f)
		}
	}
	var want []finding
	for i := 0; i < len(literals)+1; i++ {
		want = append(want, finding{"go-direct-provider-api", "all.go", i + 2, "direct model provider API or key reference"})
	}
	want = append(want, finding{"go-direct-provider-api", "inner/a.go", 1, "direct model provider API or key reference"})
	if !reflect.DeepEqual(provider, want) {
		t.Fatalf("got %#v, want %#v", provider, want)
	}
	for _, tc := range []struct {
		module string
		want   bool
	}{
		{"example.org/kogen-doctor/v2", true}, {"example.org/kogen/v10", true}, {"kogen/v2", true},
		{"example.org/kogen-executor/v2", false}, {"example.org/sample/v2", false}, {"example.org/kogen-tools/other", false}, {"example.org/kogen-doctor/other", false}, {"example.org/kogen-doctor/v2/internal", false}, {"example.org/kogen-doctor/v2/v3", false}, {"example.org/kogen-doctor/v0", false}, {"example.org/kogen-doctor/v1", false}, {"example.org/kogen-doctor/v02", false}, {"example.org/kogen-doctor/v2beta", false}, {"example.org/kogen-doctor/2", false},
	} {
		t.Run(tc.module, func(t *testing.T) {
			root := fixture(t, map[string]string{"go.mod": "module " + tc.module + "\n", "a.go": "package a\nvar key = \"OPENAI_API_KEY\"\n"})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			count := 0
			for _, f := range got {
				if f.check == "go-direct-provider-api" {
					count++
					if f.file != "a.go" || f.line != 2 {
						t.Errorf("finding %#v; expected a.go:2", f)
					}
				}
			}
			want := 0
			if tc.want {
				want = 1
			}
			if count != want {
				t.Errorf("%d findings; expected %d", count, want)
			}
		})
	}
}
func TestRustDirectProvider(t *testing.T) {
	provider := "https://api.openai.com/v1/responses\nOPENAI_API_KEY\n"
	manifest := func(name string) string { return "[package]\nname = \"" + name + "\"\nversion = \"0.1.0\"\n" }
	reason := "direct model provider API or key reference"
	componentChecks := []string{"go-direct-provider-api"}
	cases := []struct {
		name   string
		files  map[string]string
		want   []finding
		checks []string
	}{
		{"component", map[string]string{"Cargo.toml": manifest("kogen-context"), "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"root name", map[string]string{"Cargo.toml": manifest("kogen"), "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}, componentChecks},
		{"executor", map[string]string{"Cargo.toml": manifest("kogen-executor"), "src/main.rs": provider}, nil, nil},
		{"other", map[string]string{"Cargo.toml": manifest("my-app") + "[[bin]]\nname = \"kogen-tool\"\n", "src/main.rs": provider}, nil, nil},
		{"non-package table", map[string]string{"Cargo.toml": "[[bin]]\nname = \"kogen-tool\"\n[package]\nname = \"my-app\"\n", "src/main.rs": provider}, nil, nil},
		{"prefix boundary", map[string]string{"Cargo.toml": manifest("kogenic"), "src/main.rs": provider}, nil, nil},
		{"integration tests", map[string]string{"Cargo.toml": manifest("kogen-context"), "tests/api.rs": provider, "src/tests/api.rs": provider}, []finding{{"go-direct-provider-api", "src/tests/api.rs", 1, reason}, {"go-direct-provider-api", "src/tests/api.rs", 2, reason}}, componentChecks},
		{"nested", map[string]string{"Cargo.toml": manifest("kogen-context"), "sample/Cargo.toml": manifest("my-app"), "sample/main.rs": provider, "tool/Cargo.toml": manifest("kogen-tool"), "tool/main.rs": provider}, []finding{{"go-direct-provider-api", "tool/main.rs", 1, reason}, {"go-direct-provider-api", "tool/main.rs", 2, reason}}, componentChecks},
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
			if !reflect.DeepEqual(checks, tc.checks) {
				t.Errorf("checks got %v, want %v", checks, tc.checks)
			}
		})
	}
}
func TestHandwrittenTestDB(t *testing.T) {
	calls := []string{"Repo.start_link()", "App.Repo.checkout()", "Sandbox.checkout()", "Sandbox.checkin()", "Sandbox.mode()", "Sandbox.start_owner!()", "Sandbox.stop_owner()", "Postgrex.start_link()", "MyXQL.start_link()", "Exqlite.Sqlite3.open()", "start_supervised(App.Repo)", "start_supervised! App.Repo"}
	for _, call := range calls {
		t.Run(call, func(t *testing.T) {
			root := fixture(t, map[string]string{"mix.exs": "", "test/support/case.ex": "defmodule App.DataCase do\nend\n", "test/a_test.exs": "# Repo.checkout()\n\"Postgrex.start_link()\"\n" + call + "\nRepo.checkout()\n"})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			var matches []finding
			for _, f := range got {
				if f.check == "handwritten-test-db" {
					matches = append(matches, f)
				}
			}
			if len(matches) != 1 || matches[0].line != 3 || matches[0].file != "test/a_test.exs" {
				t.Fatalf("got %#v", matches)
			}
		})
	}
	root := fixture(t, map[string]string{
		"mix.exs": "", "test/support/case.ex": "defmodule App.DataCase do\nend\n", "test/serial_reasons.txt": "# test/not_listed_test.exs\ntest/listed_test.exs reason\n",
		"test/listed_test.exs": "Repo.checkout()", "test/not_listed_test.exs": "Repo.checkout()", "test/using_test.exs": "use App.DataCase\nRepo.checkout()", "test/text_test.exs": "# Repo.checkout()\n\"Sandbox.mode()\"", "test/support/ignored_test.exs": "Repo.checkout()",
		"nested/mix.exs": "", "nested/test/a_test.exs": "Repo.checkout()",
	})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var matches []finding
	for _, f := range got {
		if f.check == "handwritten-test-db" {
			matches = append(matches, f)
		}
	}
	if len(matches) != 1 || matches[0].file != "test/not_listed_test.exs" {
		t.Fatalf("got %#v", matches)
	}
}
func TestHandwrittenDBLiteralAndModuleBoundaries(t *testing.T) {
	root := fixture(t, map[string]string{
		"mix.exs": "", "test/support/case.ex": "defmodule App.DataCase do\nend\n",
		"test/literals_test.exs": "~s(Repo.checkout())\n~S[Sandbox.mode()]\n~c{Postgrex.start_link()}\n~s(# Repo.checkout())\n",
		"test/other_test.exs":    "start_supervised(App.Repo.Worker)\nRepo.checkout_later()\nuse App.DataCase.Helper\nRepo.checkout()\n",
	})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var matches []finding
	for _, f := range got {
		if f.check == "handwritten-test-db" {
			matches = append(matches, f)
		}
	}
	if len(matches) != 1 || matches[0].file != "test/other_test.exs" || matches[0].line != 4 {
		t.Fatalf("got %#v", matches)
	}
}
