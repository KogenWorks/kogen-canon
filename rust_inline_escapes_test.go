package main

import "testing"

func TestRustInlinePackageEscapes(t *testing.T) {
	cases := []struct {
		name, content    string
		want             string
		found, component bool
	}{
		{"octal", `kogen\055context`, "", false, false},
		{"bell", `kogen-\a`, "", false, false},
		{"vertical tab", `kogen-\v`, "", false, false},
		{"escape", `kogen-\e`, "kogen-\x1b", true, true},
		{"unicode", `kogen\u002dcontext`, "kogen-context", true, true},
		{"hex", `kogen\x2dcontext`, "kogen-context", true, true},
		{"backslash", `kogen-\\executor`, `kogen-\executor`, true, true},
		{"quote", `kogen-\"executor`, `kogen-"executor`, true, true},
	}
	for _, tc := range cases {
		for _, quote := range []string{`"`, `"""`} {
			t.Run(tc.name+quote, func(t *testing.T) {
				body := " name = " + quote + tc.content + quote + " }"
				got, found := rustInlinePackageName(body)
				if got != tc.want || found != tc.found {
					t.Errorf("got %q, %t; want %q, %t", got, found, tc.want, tc.found)
				}
				if component := isRustKogenComponent("package = {" + body); component != tc.component {
					t.Errorf("got %t, want %t", component, tc.component)
				}
			})
		}
	}
}

func TestRustInlinePackageLiteralAndContinuation(t *testing.T) {
	cases := []struct {
		name, body, want string
		found            bool
	}{
		{"literal", ` name = 'kogen\u002dcontext' }`, `kogen\u002dcontext`, true},
		{"multiline literal", ` name = '''kogen\u002dcontext''' }`, `kogen\u002dcontext`, true},
		{"continuation", " name = \"\"\"ko\\\n\n  gen-context\"\"\" }", "kogen-context", true},
		{"escaped backslash", " name = \"\"\"ko\\\\\ngen-context\"\"\" }", "ko\\\ngen-context", true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, found := rustInlinePackageName(tc.body)
			if got != tc.want || found != tc.found {
				t.Errorf("got %q, %t; want %q, %t", got, found, tc.want, tc.found)
			}
		})
	}
}
