package main

import (
	"fmt"
	"path/filepath"
	"reflect"
	"sort"
	"strings"
	"testing"
)

func TestDuplicateBlocks(t *testing.T) {
	block := "one\ntwo\nthree\nfour\nfive\nsix\n"
	root := fixture(t, map[string]string{"a.ex": "# comment\none\ntwo # comment\nthree\nfour\nfive\nsix\nend_a\n" + block, "b.ex": "one\ntwo\nthree\nfour\nfive\nsix\nend_b\n", "c.go": "one\ntwo /* comment */\nthree\nfour\nfive\nsix\nend_c\n", "vendor/v.go": block, "generated/g.ex": block, "short.ex": "one\ntwo\nthree\nfour\nfive\n"})
	got, err := duplicateBlocks(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{{"duplicate-code-block", "a.ex", 2, "same block as a.ex:9"}, {"duplicate-code-block", "a.ex", 2, "same block as b.ex:1"}, {"duplicate-code-block", "a.ex", 2, "same block as c.go:1"}, {"duplicate-code-block", "a.ex", 9, "same block as b.ex:1"}, {"duplicate-code-block", "a.ex", 9, "same block as c.go:1"}, {"duplicate-code-block", "b.ex", 1, "same block as c.go:1"}}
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
func TestDuplicateNormalizationElixirCharacters(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		want         []blockLine
	}{
		{"escaped hash", "a = ?\\# + 1\nb = ?\\# + 2\n", []blockLine{{`a = ?\# + 1`, 1}, {`b = ?\# + 2`, 2}}},
		{"predicate comments", "valid?#comment one\nvalid?#comment two\n", []blockLine{{"valid?", 1}, {"valid?", 2}}},
		{"predicate quotes", "empty?\"# string\" # outside\nempty?'# charlist' # outside\n", []blockLine{{`empty?"# string"`, 1}, {"empty?'# charlist'", 2}}},
		{"standalone literals", "a = ?\" + 1 # trailing\nb = ?' + 2 # trailing\nc = ?# + 3 # trailing\nd = ?\\\" + 4 # trailing\ne = ?\\' + 5 # trailing\n", []blockLine{{`a = ?" + 1`, 1}, {"b = ?' + 2", 2}, {"c = ?# + 3", 3}, {`d = ?\" + 4`, 4}, {`e = ?\' + 5`, 5}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := normalizedLines(tc.source, false); !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %#v want %#v", got, tc.want)
			}
		})
	}
}
func TestDuplicateScanIncludesGitAndDeps(t *testing.T) {
	block := "one\ntwo\nthree\nfour\nfive\nsix\n"
	root := fixture(t, map[string]string{"go.mod": "", "app/mix.exs": "", ".git/a.ex": block, "app/.git/a.ex": block, "app/deps/a.ex": block, "app/_build/a.ex": block, "deps/b.ex": block, "_build/c.ex": block, "app/lib/deps/d.ex": block})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{{"duplicate-code-block", "_build/c.ex", 1, "same block as app/lib/deps/d.ex:1"}, {"duplicate-code-block", "_build/c.ex", 1, "same block as deps/b.ex:1"}, {"duplicate-code-block", "app/lib/deps/d.ex", 1, "same block as deps/b.ex:1"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v want %#v", got, want)
	}
}
func TestDuplicateBlocksExhaustive(t *testing.T) {
	block := "a\nb\nc\nd\ne\nf\n"
	tests := []struct {
		name  string
		files map[string]string
	}{
		{"repeated runs", map[string]string{"a.ex": block + "g\nh\n" + block + "g\nh\ni\n"}},
		{"overlapping", map[string]string{"a.ex": strings.Repeat(block, 3), "b.ex": strings.Repeat("q\nr\ns\nt\n", 3)}},
		{"cross file comments and fragments", map[string]string{"a.ex": "# top\na\nb # comment\nc\n d\ne\nf\ntail\n", "b.go": "a\nb // comment\nc\nd\ne\nf\nother\n", "c.ex": "a\nb\nc\nd\ne\n"}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, tc.files)
			got, err := duplicateBlocks(root)
			if err != nil {
				t.Fatal(err)
			}
			want := exhaustiveBlocks(tc.files)
			if !reflect.DeepEqual(got, want) {
				t.Fatalf("indexed findings: %#v; exhaustive findings: %#v", got, want)
			}
		})
	}
}
func exhaustiveBlocks(sources map[string]string) []finding {
	var files []blockFile
	for path, source := range sources {
		files = append(files, blockFile{path, normalizedLines(source, filepath.Ext(path) == ".go")})
	}
	sort.Slice(files, func(i, j int) bool { return files[i].path < files[j].path })
	var pairs []blockPair
	for a := range files {
		for b := a; b < len(files); b++ {
			x, y := files[a], files[b]
			for i := range x.lines {
				for j := range y.lines {
					if a == b && j <= i {
						continue
					}
					if x.lines[i].text != y.lines[j].text {
						continue
					}
					length := 0
					for i+length < len(x.lines) && j+length < len(y.lines) && (a != b || i+length < j) && x.lines[i+length].text == y.lines[j+length].text {
						length++
					}
					if length < 6 {
						continue
					}
					if i > 0 && j > 0 && x.lines[i-1].text == y.lines[j-1].text && (a != b || length < j-i) {
						continue
					}
					pairs = append(pairs, blockPair{x.path, y.path, x.lines[i].line, y.lines[j].line})
				}
			}
		}
	}
	sort.Slice(pairs, func(i, j int) bool {
		a, b := pairs[i], pairs[j]
		if a.first != b.first {
			return a.first < b.first
		}
		if a.line != b.line {
			return a.line < b.line
		}
		if a.second != b.second {
			return a.second < b.second
		}
		return a.otherLine < b.otherLine
	})
	var found []finding
	for _, pair := range pairs {
		found = append(found, finding{"duplicate-code-block", pair.first, pair.line, fmt.Sprintf("same block as %s:%d", pair.second, pair.otherLine)})
	}
	return found
}
func TestDuplicateBlocksAfterElixirLiterals(t *testing.T) {
	for _, literal := range []string{"~s(can't)", "~r/can't/", "?'", "?\"", `?\"`, `?\'`, "\"\"\"\n  one \" unmatched\n  \"\"\"", "'''\n  it's\n  '''"} {
		for _, comments := range []bool{false, true} {
			t.Run(fmt.Sprintf("%s/comments=%t", literal, comments), func(t *testing.T) {
				t.Parallel()
				files := map[string]string{"mix.exs": "defmodule Sample.MixProject do\n use Mix.Project\n def project, do: [app: :sample, version: \"0.1.0\"]\nend\n"}
				for _, name := range []string{"a", "b"} {
					source := fmt.Sprintf("defmodule %s do\n  @label %s\n", strings.ToUpper(name), literal)
					for i := 1; i <= 6; i++ {
						if comments {
							source += fmt.Sprintf("  # same note %d\n", i)
						} else {
							source += fmt.Sprintf("  def f%d, do: %d # %s\n", i, i, name)
						}
					}
					files[name+".ex"] = source + "end\n"
				}
				got, _, err := checkRepository(fixture(t, files))
				if err != nil {
					t.Fatal(err)
				}
				var want []finding
				if !comments {
					want = []finding{{"duplicate-code-block", "a.ex", 2, "same block as b.ex:2"}}
				}
				if !reflect.DeepEqual(got, want) {
					t.Fatalf("findings: %#v; expected: %#v", got, want)
				}
			})
		}
	}
}
func TestDuplicateNormalizationHeredocs(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		want         []blockLine
	}{
		{"comment double", "x = \"\"\" # doc\n  a \" # literal\n  # still inside\n  body\n  \"\"\"\na = 1 # trailing\n", []blockLine{{`x = """`, 1}, {`a " # literal`, 2}, {"# still inside", 3}, {"body", 4}, {`"""`, 5}, {"a = 1", 6}}},
		{"comment single", "x = ''' # doc\n  a ' # literal\n  # still inside\n  body\n  '''\na = 1 # trailing\n", []blockLine{{"x = '''", 1}, {"a ' # literal", 2}, {"# still inside", 3}, {"body", 4}, {"'''", 5}, {"a = 1", 6}}},
		{"comment double s", "x = ~s\"\"\" # doc\n  a \" # literal\n  # still inside\n  body\n  \"\"\"\na = 1 # trailing\n", []blockLine{{`x = ~s"""`, 1}, {`a " # literal`, 2}, {"# still inside", 3}, {"body", 4}, {`"""`, 5}, {"a = 1", 6}}},
		{"comment double S", "x = ~S\"\"\" # doc\n  a \" # literal\n  # still inside\n  body\n  \"\"\"\na = 1 # trailing\n", []blockLine{{`x = ~S"""`, 1}, {`a " # literal`, 2}, {"# still inside", 3}, {"body", 4}, {`"""`, 5}, {"a = 1", 6}}},
		{"comment single s", "x = ~s''' # doc\n  a ' # literal\n  # still inside\n  body\n  '''\na = 1 # trailing\n", []blockLine{{"x = ~s'''", 1}, {"a ' # literal", 2}, {"# still inside", 3}, {"body", 4}, {"'''", 5}, {"a = 1", 6}}},
		{"comment single S", "x = ~S''' # doc\n  a ' # literal\n  # still inside\n  body\n  '''\na = 1 # trailing\n", []blockLine{{"x = ~S'''", 1}, {"a ' # literal", 2}, {"# still inside", 3}, {"body", 4}, {"'''", 5}, {"a = 1", 6}}},
		{"comment modifier", "x = ~w\"\"\" # doc\n  alpha # literal\n  \"\"\"a # closing\na = 1 # trailing\n", []blockLine{{`x = ~w"""`, 1}, {"alpha # literal", 2}, {`"""a`, 3}, {"a = 1", 4}}},
		{"word", "~w\"\"\"\nfoo\n\"\"\"a\n# comment only\nresult = :ok # trailing\n", []blockLine{{`~w"""`, 1}, {"foo", 2}, {`"""a`, 3}, {"result = :ok", 5}}},
		{"regex", "~r\"\"\"\nfoo\n\"\"\"cs# closing\n# comment only\nresult = :ok # trailing\n", []blockLine{{`~r"""`, 1}, {"foo", 2}, {`"""cs`, 3}, {"result = :ok", 5}}},
		{"apostrophe", "~w'''\nfoo\n'''a # closing\n# comment only\nresult = :ok # trailing\n", []blockLine{{"~w'''", 1}, {"foo", 2}, {"'''a", 3}, {"result = :ok", 5}}},
		{"body and digits", "~r\"\"\"\ntext \"\"\"a # literal\n\"\"\"a_ # literal\n\"\"\"é # literal\n\"\"\" a # literal\n# inside\n\"\"\"A7\t\n# outside\nresult = :ok # trailing\n", []blockLine{{`~r"""`, 1}, {`text """a # literal`, 2}, {`"""a_ # literal`, 3}, {`"""é # literal`, 4}, {`""" a # literal`, 5}, {"# inside", 6}, {`"""A7`, 7}, {"result = :ok", 9}}},
		{"double sigil", "x = ~s\"\"\"  \n  # literal \" text\n  \"\"\" <> \"# string\" # comment\n  \"\"\"\n# standalone\ny = 1 # trailing\n", []blockLine{{"x = ~s\"\"\"", 1}, {"# literal \" text", 2}, {`""" <> "# string" # comment`, 3}, {`"""`, 4}, {"y = 1", 6}}},
		{"single sigil", "x = ~s'''\n  it's # literal\n  ''' # comment\n# standalone\ny = 1 # trailing\n", []blockLine{{"x = ~s'''", 1}, {"it's # literal", 2}, {"'''", 3}, {"y = 1", 5}}},
		{"reported", "def a do\n  \"\"\"\n  \"\"\"not a closer # keep me\n  # still inside heredoc\n  \"\"\"\nend\n", []blockLine{{"def a do", 1}, {`"""`, 2}, {`"""not a closer # keep me`, 3}, {"# still inside heredoc", 4}, {`"""`, 5}, {"end", 6}}},
		{"double suffixes", "def a do\n  \"\"\"\n  \"\"\"# no separating space\n  \"\"\" more text # keep that too\n  # still inside heredoc\n  \"\"\" # closing comment\n  # outside\nend # trailing\n", []blockLine{{"def a do", 1}, {`"""`, 2}, {`"""# no separating space`, 3}, {`""" more text # keep that too`, 4}, {"# still inside heredoc", 5}, {`"""`, 6}, {"end", 8}}},
		{"single suffixes", "def a do\n  '''\n  '''not a closer # keep me\n  '''# no separating space\n  ''' more text # keep that too\n  # still inside heredoc\n  '''\t\n  # outside\nend # trailing\n", []blockLine{{"def a do", 1}, {"'''", 2}, {"'''not a closer # keep me", 3}, {"'''# no separating space", 4}, {"''' more text # keep that too", 5}, {"# still inside heredoc", 6}, {"'''", 7}, {"end", 9}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if result := normalizedLines(tc.source, false); !reflect.DeepEqual(result, tc.want) {
				t.Fatalf("lines: %#v; expected: %#v", result, tc.want)
			}
		})
	}
}
func TestDuplicateNormalizationRawSigils(t *testing.T) {
	for _, tc := range []struct {
		name, source string
		want         []blockLine
	}{
		{"double quote", "x = ~S\"path\"\n# comment here\ny = 1\n", []blockLine{{`x = ~S"path"`, 1}, {"y = 1", 3}}},
		{"slash", "x = ~R/dir/\n# comment here\ny = 1\n", []blockLine{{"x = ~R/dir/", 1}, {"y = 1", 3}}},
		{"apostrophe", "x = ~C'a'\n# comment here\ny = 1\n", []blockLine{{"x = ~C'a'", 1}, {"y = 1", 3}}},
		{"mixed", "x = ~s\"a\\\"b\"\ny = ~s\"a\\\"#b\" # outside\nz = ~S\"path\" # outside\nw = ~s\"a\\\"#c\" # outside\n", []blockLine{{`x = ~s"a\"b"`, 1}, {`y = ~s"a\"#b"`, 2}, {`z = ~S"path"`, 3}, {`w = ~s"a\"#c"`, 4}}},
		{"digit names", "# comment\nx = ~S2/value # inside/ # outside\ny = ~S2T0/value # content/ # outside\nz = ~S2/can't/ # outside\n", []blockLine{{"x = ~S2/value # inside/", 2}, {"y = ~S2T0/value # content/", 3}, {"z = ~S2/can't/", 4}}},
		{"invalid names", "# comment\na = ~ss/value # outside/\nb = ~s2/value # outside/\nc = ~Ss/value # outside/\nd = ~2S/value # outside/\ne = ~_S/value # outside/\n", []blockLine{{"a = ~ss/value", 2}, {"b = ~s2/value", 3}, {"c = ~Ss/value", 4}, {"d = ~2S/value", 5}, {"e = ~_S/value", 6}}},
		{"escaped closers", "x = ~S\"hello \\\" # not a comment\"\n# comment\ny = ~S(hello \\) # still inside) # outside\nz = ~R/hello \\/ # still inside/ # outside\nw = ~S\"path\\\\\" # outside\n", []blockLine{{`x = ~S"hello \" # not a comment"`, 1}, {`y = ~S(hello \) # still inside)`, 3}, {`z = ~R/hello \/ # still inside/`, 4}, {`w = ~S"path\\"`, 5}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := normalizedLines(tc.source, false); !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %#v want %#v", got, tc.want)
			}
		})
	}
}

func TestDuplicateBlocksRawSigilEscapes(t *testing.T) {
	for _, tc := range []struct {
		name, first, second string
		want                []finding
	}{
		{"quoted distinct", `x = ~S"hello \" # first"`, `x = ~S"hello \" # second"`, nil},
		{"paired distinct", `x = ~S(hello \) # first)`, `x = ~S(hello \) # second)`, nil},
		{"outside comments", `x = ~S"hello \" # same" # first`, `x = ~S"hello \" # same" # second`, []finding{{"duplicate-code-block", "a.ex", 1, "same block as b.ex:1"}}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			tail := "\none\ntwo\nthree\nfour\nfive\n"
			got, err := duplicateBlocks(fixture(t, map[string]string{"a.ex": tc.first + tail, "b.ex": tc.second + tail}))
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %#v want %#v", got, tc.want)
			}
		})
	}
}
