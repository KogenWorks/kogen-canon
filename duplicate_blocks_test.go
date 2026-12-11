package main

import (
	"reflect"
	"testing"
)

func TestDuplicateBlocks(t *testing.T) {
	block := "one\ntwo\nthree\nfour\nfive\nsix\n"
	root := fixture(t, map[string]string{
		"a.ex":        "# comment\none\ntwo # comment\nthree\nfour\nfive\nsix\nend_a\n" + block,
		"b.ex":        "one\ntwo\nthree\nfour\nfive\nsix\nend_b\n",
		"c.go":        "one\ntwo /* comment */\nthree\nfour\nfive\nsix\nend_c\n",
		"vendor/v.go": block, "generated/g.ex": block,
		"short.ex": "one\ntwo\nthree\nfour\nfive\n",
	})
	got, err := duplicateBlocks(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{
		{"duplicate-code-block", "a.ex", 2, "same block as a.ex:9"},
		{"duplicate-code-block", "a.ex", 2, "same block as b.ex:1"},
		{"duplicate-code-block", "a.ex", 2, "same block as c.go:1"},
		{"duplicate-code-block", "a.ex", 9, "same block as b.ex:1"},
		{"duplicate-code-block", "a.ex", 9, "same block as c.go:1"},
		{"duplicate-code-block", "b.ex", 1, "same block as c.go:1"},
	}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v want %#v", got, want)
	}
}

func TestDuplicateNormalization(t *testing.T) {
	source := "// comment\nx := \"// not a comment\"\n/* comment\nstill comment */\ny := `/* text */`\n  a   b // trailing\n"
	want := []blockLine{{"x := \"// not a comment\"", 2}, {"y := `/* text */`", 5}, {"a b", 6}}
	if got := normalizedLines(source, true); !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v want %#v", got, want)
	}
	elixir := "# comment\nx = \"# text\" # comment\n y   = 1\n"
	want = []blockLine{{"x = \"# text\"", 2}, {"y = 1", 3}}
	if got := normalizedLines(elixir, false); !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v want %#v", got, want)
	}
}

func TestDuplicateScanIncludesGitAndDeps(t *testing.T) {
	block := "one\ntwo\nthree\nfour\nfive\nsix\n"
	root := fixture(t, map[string]string{"go.mod": "", ".git/a.ex": block, "deps/b.ex": block, "_build/c.ex": block})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{
		{"duplicate-code-block", ".git/a.ex", 1, "same block as _build/c.ex:1"},
		{"duplicate-code-block", ".git/a.ex", 1, "same block as deps/b.ex:1"},
		{"duplicate-code-block", "_build/c.ex", 1, "same block as deps/b.ex:1"},
	}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v want %#v", got, want)
	}
}
