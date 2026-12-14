package main

import (
	"reflect"
	"strconv"
	"testing"
)

func TestElixirEnvBlockWords(t *testing.T) {
	t.Parallel()
	for _, line := range []string{
		"@bounds %{start: 0, end: 10}", "@kind :end", "def last(m), do: m.end",
		"@kind :do", "@kind :fn", "@bounds %{do: 1}", "@bounds %{fn: 1}",
		"@kind m.do", "@kind m.fn",
	} {
		t.Run(line, func(t *testing.T) {
			t.Parallel()
			source := "defmodule App.Config do\n " + line + "\n def port, do: System.get_env(\"PORT\")\nend\nMix.env()\n"
			want := []finding{{"elixir-env-in-lib", "lib/app.ex", 5, "environment access outside a Config or Release module"}}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
	t.Run("nested and real blocks", func(t *testing.T) {
		t.Parallel()
		source := `defmodule App.Config do
  @bounds %{start: 0, end: 10}
  defmodule Inner do
    @kind :do
    def a, do: System.get_env("A")
  end
  def b, do: Enum.map([1], fn x -> System.get_env("B") end)
  def c do
    System.get_env("C")
  end
end
Mix.env()
`
		want := []finding{{"elixir-env-in-lib", "lib/app.ex", 5, "environment access outside a Config or Release module"}, {"elixir-env-in-lib", "lib/app.ex", 12, "environment access outside a Config or Release module"}}
		if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
			t.Errorf("got %#v, want %#v", got, want)
		}
	})
}

func TestElixirEnvSigils(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name, module, literal string
		lines                 []int
	}{
		{"slash", "Config", `~r/end/`, []int{5}},
		{"escaped slash", "Config", `~r/a\/end/i`, []int{5}},
		{"pipe", "Config", `~s|end|`, []int{5}},
		{"regex escapes", "Config", `~r/\bend\b/`, []int{5}},
		{"string", "Config", `"end"`, []int{5}},
		{"literal call", "Helper", `~s|System.get_env("PORT")|`, []int{3, 5}},
		{"raw call", "Helper", `~S|Mix.env()|`, []int{3, 5}},
		{"hello", "Helper", `~s|hello|`, []int{3, 5}},
		{"escaped pipe", "Helper", `~s|x\|Mix.env()|`, []int{3, 5}},
		{"interpolation", "Helper", `~s|#{Mix.env()}|`, []int{2, 3, 5}},
		{"regex interpolation", "Helper", `~r/#{Mix.env()}/`, []int{2, 3, 5}},
		{"raw interpolation", "Helper", `~S|#{Mix.env()}|`, []int{3, 5}},
		{"following code", "Helper", `~s|x|, Mix.env()`, []int{2, 3, 5}},
		{"hash before sigil", "Helper", `~s|#|, ~s|Mix.env()|`, []int{3, 5}},
		{"quote before sigil", "Helper", `~s|"|, ~s|Mix.env()|`, []int{3, 5}},
		{"nested sigil interpolation", "Helper", `~s|#{ {~s/}/, Mix.env()} }|`, []int{2, 3, 5}},
		{"nested sigil literal", "Helper", `~s|#{ ~s/Mix.env()/ }|`, []int{3, 5}},
		{"raw regex interpolation", "Helper", `~R/#{Mix.env()}/`, []int{3, 5}},
		{"release", "Release", `~R/end/`, []int{5}},
		{"empty literal", "Helper", `~s||, Mix.env()`, []int{2, 3, 5}},
		{"other letter", "Helper", `~x|Mix.env()|`, []int{3, 5}},
		{"words", "Helper", `~w(System.get_env Mix.env)`, []int{3, 5}},
		{"chars", "Helper", `~c(System.get_env)`, []int{3, 5}},
		{"custom raw", "Helper", `~SQL(System.get_env)`, []int{3, 5}},
		{"word interpolation", "Helper", `~w(#{System.get_env("A")})`, []int{2, 3, 5}},
		{"raw words", "Helper", `~W|#{System.get_env("A")}|`, []int{3, 5}},
		{"raw chars", "Helper", `~C|#{Mix.env()}|`, []int{3, 5}},
		{"raw query", "Helper", `~SQL|#{System.get_env("A")}|`, []int{3, 5}},
		{"raw ordinary escape", "Helper", `~SQL(\q), System.get_env("A")`, []int{2, 3, 5}},
		{"angle", "Helper", `~s<Mix.env()>`, []int{3, 5}},
		{"heredoc", "Helper", `~s"""Mix.env()"""`, []int{3, 5}},
		{"reproduction", "Helper", `~s(System.get_env("X"))`, []int{3, 5}},
		{"nested string paren", "Helper", `~s(a (b) <> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested raw paren", "Helper", `~S(a (b) <> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested regex bracket", "Helper", `~r[a [b] |> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested raw regex bracket", "Helper", `~R[a [b] |> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested string brace", "Helper", `~s{a {b} <> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested raw brace", "Helper", `~S{a {b} <> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested regex angle", "Helper", `~r<a <b> |> System.get_env("SECRET")`, []int{2, 3, 5}},
		{"nested raw regex angle", "Helper", `~R<a <b> |> System.get_env("SECRET")`, []int{2, 3, 5}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			source := "defmodule App." + tc.module + " do\n @text " + tc.literal + "\n def port, do: System.get_env(\"PORT\")\nend\nMix.env()\n"
			var want []finding
			for _, line := range tc.lines {
				want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"})
			}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
	for _, delimiter := range []struct{ name, open, close string }{
		{"slash", "/", "/"}, {"pipe", "|", "|"}, {"paren", "(", ")"},
		{"bracket", "[", "]"}, {"brace", "{", "}"}, {"angle", "<", ">"},
		{"double", `"`, `"`}, {"single", "'", "'"},
	} {
		for _, letter := range []string{"s", "r", "S", "R", "w", "c", "x", "W", "C", "SQL", "SQL2Q"} {
			t.Run(delimiter.name+letter, func(t *testing.T) {
				t.Parallel()
				prefix := "~" + letter + delimiter.open
				lower := letter[0] >= 'a' && letter[0] <= 'z'
				paired := delimiter.open != delimiter.close
				source := "defmodule App do\n" +
					" @literal " + prefix + "System.get_env System.fetch_env Mix.env" + delimiter.close + "\n" +
					" @interpolation " + prefix + "#{System.get_env}" + delimiter.close + "\n"
				if lower {
					source += " @escaped " + prefix + "before\\" + delimiter.close + "\n Mix.env\n" + delimiter.close + ", System.fetch_env\n"
				} else {
					source += " @after " + prefix + "\\" + delimiter.close + " Mix.env" + delimiter.close + ", System.fetch_env\n"
				}
				if paired {
					source += " @double " + prefix + "before\\\\" + delimiter.close + ", System.get_env\n"
				}
				source += "end\n"
				var want []finding
				if lower {
					want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", 3, "environment access outside a Config or Release module"})
				}
				line := 4
				if lower {
					line = 6
				}
				want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"})
				if paired {
					want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line + 1, "environment access outside a Config or Release module"})
				}
				if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
					t.Errorf("got %#v, want %#v", got, want)
				}
			})
		}
	}
	for _, tc := range []struct {
		name, literal string
		lines         []int
	}{
		{"paired odd", `~S(a \\\) Mix.env())`, []int{3, 5}},
		{"paired even", `~S(a \\\\) <> Mix.env()`, []int{2, 3, 5}},
		{"unpaired odd", `~SQL|a \\\| Mix.env()|`, []int{3, 5}},
		{"unpaired even", `~SQL|a \\\\| <> Mix.env()`, []int{2, 3, 5}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			source := "defmodule App.Helper do\n @text " + tc.literal + "\n def port, do: System.get_env(\"PORT\")\nend\nMix.env()\n"
			var want []finding
			for _, line := range tc.lines {
				want = append(want, finding{"elixir-env-in-lib", "lib/app.ex", line, "environment access outside a Config or Release module"})
			}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("got %#v, want %#v", got, want)
			}
		})
	}
}

func TestElixirEnvFetch(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name, call string
	}{
		{"fetch", `System.fetch_env("SECRET_KEY")`},
		{"fetch bang", `System.fetch_env!("SECRET_KEY")`},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			source := "defmodule App.Config do\n " + tc.call + "\nend\n" +
				"defmodule App.Release do\n " + tc.call + "\nend\n" +
				"defmodule App do\n @text " + strconv.Quote(tc.call) + "\n # " + tc.call + "\n @sigil ~s|" + tc.call + "|\n " + tc.call + "\nend\n"
			want := []finding{{"elixir-env-in-lib", "lib/app.ex", 11, "environment access outside a Config or Release module"}}
			if got := checkElixirEnv("lib/app.ex", source); !reflect.DeepEqual(got, want) {
				t.Errorf("findings: %#v; expected %#v", got, want)
			}
		})
	}
}
