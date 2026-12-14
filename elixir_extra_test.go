package main

import (
	"fmt"
	"reflect"
	"testing"
)

func TestDatabaseCreation(t *testing.T) {
	helpers := dbHelpers(map[string]string{"test/support/db.ex": "def create_db(name) do\n storage_up(name)\nend\n"})
	source := `test "direct" do
 storage_up(database: "x")
end
test "sql" do
 query("CREATE DATABASE x")
end
test "helper" do
 create_db("x")
end
test "database lifecycle" do
 create_db("x")
end
`
	got := checkPerTestDB("test/db_test.exs", source, helpers)
	var lines []int
	for _, f := range got {
		lines = append(lines, f.line)
	}
	if !reflect.DeepEqual(lines, []int{2, 5, 8}) {
		t.Fatal(got)
	}
}

func TestSetupDatabaseCreation(t *testing.T) {
	support := `defmodule Support do
 def first do
  second()
 end
 def second do
  pg_ok!("createdb", [])
 end
 def seed do
  pg_ok!("psql", [])
 end
end
`
	helpers := dbHelpers(map[string]string{"support.ex": support})
	source := `defmodule Example do
 setup %{name: name} do
  Support.first()
  System.cmd("createdb", [name])
  Support.seed()
  # Support.first()
  message = "createdb and storage_up"
 end
 setup_all do
  Support.first()
 end
 describe "database lifecycle" do
  setup do
   Support.first()
  end
 end
 test "ordinary" do
  Support.first()
 end
end
`
	got := checkPerTestDB("test/example_test.exs", source, helpers)
	want := []finding{{"per-test-db", "test/example_test.exs", 3, "test creates a database"}, {"per-test-db", "test/example_test.exs", 4, "test creates a database"}, {"per-test-db", "test/example_test.exs", 18, "test creates a database"}}
	if len(got) != len(want) {
		t.Fatalf("got %v, want %v", got, want)
	}
	for _, expected := range want {
		found := false
		for _, actual := range got {
			found = found || actual == expected
		}
		if !found {
			t.Errorf("got %v, want finding %v", got, expected)
		}
	}
}

func TestSetupAndTestDatabaseCalls(t *testing.T) {
	source := `defmodule Example do
 def first do
  Example.second "name"
 end
 def second(name) do
  System.cmd("createdb", [])
 end
 setup do
  Example.first "name"
  query("CREATE DATABASE x")
 end
 test "createdb" do
  System.cmd("createdb", [])
 end
end
`
	helpers := dbHelpers(map[string]string{"example.exs": source})
	findings := checkPerTestDB("test/example_test.exs", source, helpers)
	var lines []int
	for _, f := range findings {
		lines = append(lines, f.line)
	}
	if !reflect.DeepEqual(lines, []int{13, 9, 10}) {
		t.Fatal(findings)
	}
}

func TestSwallowedErrors(t *testing.T) {
	source := `def run do
 risky()
rescue
 _failure -> :error
end
def fetch do
 case read() do
  {:error, _reason} -> :error
 end
end
def ready? do
 risky()
rescue
 _ -> false
end
def cleanup_file do
 risky()
rescue
 _ -> :ok
end
def delay do
 risky()
rescue
 _ -> 5_000
end
def example do
 """
 naïve 日本語
 {:error, _reason} -> :error
 rescue
  _ -> :error
 end do
 """
 case read() do
  {:error, _reason} -> :error
 end
end
`
	got := checkSwallowed("lib/a.ex", source)
	var lines []int
	for _, f := range got {
		lines = append(lines, f.line)
	}
	if !reflect.DeepEqual(lines, []int{4, 8, 35}) {
		t.Fatal(got)
	}
}

func TestProductionDefaults(t *testing.T) {
	source := `if config_env() == :dev do
 System.get_env("URL") || "localhost"
end
if config_env() == :prod do
 System.get_env("URL") || "localhost"
 System.get_env("HOST", "example.com")
 System.get_env("PORT", "4000")
 System.fetch_env!("SECRET")
end
`
	got := checkHomeConfig("config/runtime.exs", source)
	var lines []int
	for _, f := range got {
		lines = append(lines, f.line)
	}
	if !reflect.DeepEqual(lines, []int{5, 6}) {
		t.Fatal(got)
	}
}

func TestElixirContextRegressions(t *testing.T) {
	db := `test "ordinary" do
  message = "storage_up is not a call"
  # storage_up(database: "x")
end
`
	if got := checkPerTestDB("test/a_test.exs", db, nil); len(got) != 0 {
		t.Fatal(got)
	}
	errors := `def run do
 try do
  risky()
 rescue
  _ -> :error
 end
 case value() do
  _ -> :other
 end
end
 def other do
  risky()
 rescue
  _ ->
   5
   log_failure()
 end
`
	got := checkSwallowed("lib/a.ex", errors)
	if len(got) != 2 || got[0].line != 5 || got[1].line != 14 {
		t.Fatal(got)
	}
	config := `if config_env() == :prod do
 System.get_env("A") || "safe"
else
 System.get_env("B") || "localhost"
end
`
	if got := checkHomeConfig("config/runtime.exs", config); len(got) != 0 {
		t.Fatal(got)
	}
}

func TestMoreElixirContexts(t *testing.T) {
	helpers := dbHelpers(map[string]string{"test/helper.ex": "defmodule DBHelper do\n def create do\n storage_up([])\n end\nend\n"})
	source := `test "call" do
 DBHelper.create()
 Other.create()
end
`
	got := checkPerTestDB("test/a_test.exs", source, helpers)
	if len(got) != 1 || got[0].line != 2 {
		t.Fatal(got)
	}
	config := `if config_env() == :prod do
 # System.get_env("URL") || "localhost"
 text = "System.get_env(\"URL\") || \"localhost\""
 System.get_env("URL") || "127.0.0.1"
end
`
	cfg := checkHomeConfig("config/runtime.exs", config)
	if len(cfg) != 1 || cfg[0].line != 4 {
		t.Fatal(cfg)
	}
}

func TestRemainingSpecifiedForms(t *testing.T) {
	helpers := dbHelpers(map[string]string{"test/helper.ex": "def create_db(name) do\n storage_up(name)\nend\n"})
	db := "test \"helper\" do\n create_db name\nend\n"
	if got := checkPerTestDB("test/a_test.exs", db, helpers); len(got) != 1 || got[0].line != 2 {
		t.Fatal(got)
	}
	config := `if config_env() == :prod do
 System.get_env("A") || "127.0.0.1"
 System.get_env("B", "/home/user")
 System.get_env("C") || "~/file"
end
`
	got := checkHomeConfig("config/runtime.exs", config)
	if len(got) != 3 || got[0].line != 2 || got[1].line != 3 || got[2].line != 4 {
		t.Fatal(got)
	}
}

func TestOneLineHelperAndLifecycleWord(t *testing.T) {
	helpers := dbHelpers(map[string]string{"test/helper.ex": "def create_db(name), do: storage_up(name)\n"})
	source := `test "nonlifecycle work" do
 create_db("x")
end
test "database lifecycle" do
 create_db("x")
end
`
	got := checkPerTestDB("test/a_test.exs", source, helpers)
	if len(got) != 1 || got[0].line != 2 {
		t.Fatal(got)
	}
}

func TestDatabaseBlocksWithAtomsAndFields(t *testing.T) {
	source := `defmodule App.ExampleTest do
  use App.DataCase, async: true
  @kind :end
  test "persists" do
    _edge = %{end: 1}.end
    System.cmd("createdb", ["example"])
    Sandbox.checkout(App.Repo)
  end
end
`
	path := "test/example_test.exs"
	want := []finding{{"per-test-db", path, 6, "test creates a database"}}
	if got := checkPerTestDB(path, source, nil); !reflect.DeepEqual(got, want) {
		t.Errorf("checkPerTestDB: %v; expected %v", got, want)
	}
	if got := checkHandwrittenDB(path, source); len(got) != 0 {
		t.Errorf("checkHandwrittenDB: %v; expected no findings", got)
	}
}

func TestDatabaseBlockWordForms(t *testing.T) {
	for _, tc := range []struct{ name, expression string }{
		{"atom end", ":end"}, {"atom do", ":do"}, {"atom fn", ":fn"},
		{"field end", "m.end"}, {"field do", "m.do"}, {"field fn", "m.fn"},
		{"key end", "[end: 1]"}, {"key do", "[do: 1]"}, {"key fn", "[fn: 1]"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			source := fmt.Sprintf(`defmodule App.ExampleTest do
  use App.DataCase
  test "persists" do
    _edge = %s
    System.cmd("createdb", ["example"])
    Sandbox.checkout(App.Repo)
  end
end
`, tc.expression)
			path := "test/example_test.exs"
			expected := []finding{{"per-test-db", path, 5, "test creates a database"}}
			if result := checkPerTestDB(path, source, nil); !reflect.DeepEqual(result, expected) {
				t.Errorf("per-test-db: %v; expected %v", result, expected)
			}
			if result := checkHandwrittenDB(path, source); len(result) != 0 {
				t.Errorf("handwritten-test-db: %v; expected no findings", result)
			}
		})
	}
}

func TestProductionDefaultsKeywordTokens(t *testing.T) {
	for _, tc := range []struct{ name, expression string }{
		{"atom do", ":do"}, {"atom fn", ":fn"}, {"atom end", ":end"}, {"atom else", ":else"},
		{"call do", "Example.do()"}, {"call fn", "Example.fn()"}, {"call end", "Example.end()"}, {"call else", "Example.else()"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			source := fmt.Sprintf(`if config_env() == :prod do
  mode = %s
  url = System.get_env("API_URL") || "http://localhost:4000"
else
  url = System.get_env("API_URL") || "http://localhost:4000"
end
`, tc.expression)
			path := "config/runtime.exs"
			want := []finding{{"home-config-defaults", path, 3, "production environment fallback contains a home or example value"}}
			if got := checkHomeConfig(path, source); !reflect.DeepEqual(got, want) {
				t.Fatalf("findings: %v; expected: %v", got, want)
			}
		})
	}
}
