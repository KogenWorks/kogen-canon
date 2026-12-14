package main

import (
	"reflect"
	"testing"
)

func TestRustKogenComponentMultiline(t *testing.T) {
	cases := []struct {
		name     string
		manifest string
		want     bool
	}{
		{"basic component", "[package]\nname = \"\"\"\nkogen-context\n\"\"\"\n", true},
		{"literal component", "[package]\nname = '''\nkogen-context\n'''\n", true},
		{"basic root", "[package]\nname = \"\"\"\nkogen\n\"\"\"\n", true},
		{"literal root", "[package]\nname = '''\nkogen\n'''\n", true},
		{"basic executor", "[package]\nname = \"\"\"\nkogen-executor\n\"\"\"\n", false},
		{"literal executor", "[package]\nname = '''\nkogen-executor\n'''\n", false},
		{"basic other", "[package]\nname = \"\"\"\nmy-app\n\"\"\"\n", false},
		{"literal other", "[package]\nname = '''\nmy-app\n'''\n", false},
		{"outside package", "[[bin]]\nname = '''\nkogen-tool\n'''\n[package]\nname = 'my-app'\n", false},
		{"extra opening newline", "[package]\nname = '''\n\nkogen\n'''\n", false},
		{"extra closing newline", "[package]\nname = '''\nkogen\n\n'''\n", false},
		{"leading space", "[package]\nname = ''' \nkogen\n'''\n", false},
		{"crlf", "[package]\r\nname = \"\"\"\r\nkogen\r\n\"\"\"\r\n", true},
		{"basic description header", "[package]\ndescription = \"\"\"\n[dependencies]\n\"\"\"\nname = \"kogen-context\"\n", true},
		{"literal description header", "[package]\ndescription = '''\n[dependencies]\n'''\nname = \"kogen-context\"\n", true},
		{"escaped basic quote", "[package]\nversion = \"\"\"\n\\\"\"\"\n[section]\n\"\"\"\nname = \"kogen-context\"\n", true},
		{"array basic", "[package]\nauthors = [\n\"\"\"\n[dependencies]\n\"\"\",\n]\nname = \"kogen-context\"\n", true},
		{"array literal", "[[bin]]\nvalues = ['''\n[package]\n''']\nname = \"kogen-context\"\n", false},
		{"comment and quoted delimiters", "[package]\nnote = \"\\\"\\\"\\\"\" # '''\nname = \"kogen-context\"\n", true},
		{"real dependencies", "[package]\ndescription = \"\"\"\n[section]\n\"\"\"\n[dependencies] # actual header\nname = \"kogen-context\"\n", false},
		{"package inside string", "[[bin]]\ndescription = '''\n[package]\n'''\nname = \"kogen-context\"\n", false},
		{"double quoted table", "[\"package\"]\nname = 'kogen-context'\n", true},
		{"single quoted table", "['package']\nname = 'kogen-context'\n", true},
		{"decorated double table", " [ \"package\" ] # crate\nname = 'kogen-context'\n", true},
		{"decorated single table", " [ 'package' ] # crate\nname = 'kogen-context'\n", true},
		{"quoted other table", "[\"dependencies\"]\nname = 'kogen-context'\n", false},
		{"quoted executor", "['package']\nname = 'kogen-executor'\n", false},
		{"quoted other", "[\"package\"]\nname = 'my-app'\n", false},
		{"continued basic", "[package]\nname = \"\"\"\\\nkogen-context\"\"\"\n", true},
		{"padded continued basic", "[package]\r\nname = \"\"\"ko\\ \t\r\n \t\r\n\tgen-context\\ \t\r\n   \"\"\"\r\n", true},
		{"continuation to delimiter", "[package]\nname = \"\"\"kogen\\\n\"\"\"\n", true},
		{"continued executor", "[\"package\"]\nname = \"\"\"kogen-\\\nexecutor\"\"\"\n", false},
		{"continued other", "[\"package\"]\nname = \"\"\"my-\\\napp\"\"\"\n", false},
		{"literal backslash", "[package]\nname = '''ko\\\ngen-context'''\n", false},
		{"escaped backslash", "[package]\nname = \"\"\"ko\\\\\ngen-context\"\"\"\n", false},
		{"double key basic", "[package]\n\"name\" = \"kogen-demo\"\n", true},
		{"single key basic", "[package]\n'name' = \"kogen-demo\"\n", true},
		{"double key literal", "[package]\n\"name\" = 'kogen-demo'\n", true},
		{"single key literal", "[package]\n'name' = 'kogen-demo'\n", true},
		{"double key multiline basic", "[package]\n\"name\" = \"\"\"\nkogen-demo\n\"\"\"\n", true},
		{"single key multiline basic", "[package]\n'name' = \"\"\"\nkogen-demo\n\"\"\"\n", true},
		{"double key multiline literal", "[package]\n\"name\" = '''\nkogen-demo\n'''\n", true},
		{"single key multiline literal", "[package]\n'name' = '''\nkogen-demo\n'''\n", true},
		{"double key root", "[package]\n\"name\" = 'kogen'\n", true},
		{"single key executor", "[package]\n'name' = 'kogen-executor'\n", false},
		{"double key other", "[package]\n\"name\" = 'my-app'\n", false},
		{"double key outside", "[[bin]]\n\"name\" = 'kogen-demo'\n[package]\nname = 'my-app'\n", false},
		{"single key outside multiline", "[[bin]]\n'name' = '''\nkogen-demo\n'''\n[package]\nname = 'my-app'\n", false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := isRustKogenComponent(tc.manifest); got != tc.want {
				t.Errorf("got %t, want %t", got, tc.want)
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
		{"single quoted component", map[string]string{"Cargo.toml": "[package]\nname = 'kogen-context'\n", "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"multiline basic component", map[string]string{"Cargo.toml": "[package]\nname = \"\"\"kogen-context\"\"\"\n", "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"multiline basic component comment", map[string]string{"Cargo.toml": "[package]\nname = \"\"\"kogen-context\"\"\" # crate\n", "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"multiline literal component", map[string]string{"Cargo.toml": "[package]\nname = '''kogen-context'''\n", "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"multiline literal component comment", map[string]string{"Cargo.toml": "[package]\nname = '''kogen-context''' # crate\n", "src/main.rs": provider}, []finding{{"go-direct-provider-api", "src/main.rs", 1, reason}, {"go-direct-provider-api", "src/main.rs", 2, reason}}, componentChecks},
		{"multiline basic executor", map[string]string{"Cargo.toml": "[package]\nname = \"\"\"kogen-executor\"\"\"\n", "src/main.rs": provider}, nil, nil},
		{"multiline literal executor", map[string]string{"Cargo.toml": "[package]\nname = '''kogen-executor'''\n", "src/main.rs": provider}, nil, nil},
		{"multiline basic other", map[string]string{"Cargo.toml": "[package]\nname = \"\"\"my-app\"\"\"\n", "src/main.rs": provider}, nil, nil},
		{"multiline literal other", map[string]string{"Cargo.toml": "[package]\nname = '''my-app'''\n", "src/main.rs": provider}, nil, nil},
		{"single quoted root", map[string]string{"Cargo.toml": "[package]\nname = 'kogen'\n", "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}, componentChecks},
		{"spaced package table", map[string]string{"Cargo.toml": "[ package ]\nname = \"kogen-context\"\n", "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}, componentChecks},
		{"root name", map[string]string{"Cargo.toml": manifest("kogen"), "main.rs": provider}, []finding{{"go-direct-provider-api", "main.rs", 1, reason}, {"go-direct-provider-api", "main.rs", 2, reason}}, componentChecks},
		{"clean", map[string]string{"Cargo.toml": manifest("kogen-doctor"), "src/main.rs": "fn main() {}"}, nil, componentChecks},
		{"executor", map[string]string{"Cargo.toml": manifest("kogen-executor"), "src/main.rs": provider}, nil, nil},
		{"single quoted executor", map[string]string{"Cargo.toml": "[package]\nname = 'kogen-executor'\n", "src/main.rs": provider}, nil, nil},
		{"other", map[string]string{"Cargo.toml": manifest("my-app") + "[[bin]]\nname = \"kogen-tool\"\n", "src/main.rs": provider}, nil, nil},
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

func TestRustDottedPackageName(t *testing.T) {
	cases := []struct {
		name, manifest string
		want           bool
	}{
		{"empty manifest", "", false},
		{"empty name", `package.name = ""`, false},
		{"bare", `package.name = "kogen-context"`, true},
		{"double package", `"package".name = "kogen-context"`, true},
		{"single package", `'package'.name = 'kogen-context'`, true},
		{"double name", `package."name" = "kogen-context"`, true},
		{"single name", `package.'name' = 'kogen-context'`, true},
		{"double segments", `"package" . "name"= 'kogen'`, true},
		{"single segments", `'package'. 'name' ="kogen"`, true},
		{"mixed basic", `"package" .'name' = "kogen-context"`, true},
		{"mixed literal", `'package' ."name"="kogen-context"`, true},
		{"multiline basic", "package.name = \"\"\"\nkogen-context\"\"\"", true},
		{"multiline literal", "'package'.\"name\" = '''\nkogen'''", true},
		{"bare executor", `package.name = "kogen-executor"`, false},
		{"quoted executor", `'package'."name" = '''kogen-executor'''`, false},
		{"bare other", `package.name = 'my-app'`, false},
		{"quoted other", `"package".'name' = """kogenic"""`, false},
		{"dependencies", "[dependencies]\npackage.name = \"kogen-context\"", false},
		{"bin", "[[bin]]\n'package'.\"name\" = '''kogen-context'''", false},
		{"package table", "[package]\n\"package\".'name' = 'kogen-context'", false},
		{"table after array", "values = [\n  [1, 2],\n]\n[dependencies]\npackage.name = 'kogen-context'", false},
		{"nested arrays before root", "values = [\n  [1, 2],\n]\npackage.name = 'kogen-context'", true},
		{"dotted key inside array", "values = [\n  {\n    package.name = 'kogen-context'\n  },\n]", false},
		{"header in string", "description = '''\n[dependencies]\n'''\npackage.name = 'kogen-context'", true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := isRustKogenComponent(tc.manifest); got != tc.want {
				t.Errorf("got %t, want %t", got, tc.want)
			}
		})
	}
}

func TestRustInlinePackageName(t *testing.T) {
	cases := []struct {
		name, manifest string
		want           bool
	}{
		{"bare", `package = { name = "kogen-context", version = "0.1.0" }`, true},
		{"edition", `package = { name = "kogen-context", version = "0.1.0", edition = "2021" }`, true},
		{"double", `"package" = { "name" = "kogen-context", version = "0.1.0" }`, true},
		{"single", `'package' = { 'name' = 'kogen-context', version = "0.1.0" }`, true},
		{"later mixed", `package = { version = "0.1.0", "name" = 'kogen-context' }`, true},
		{"executor bare", `package = { name = "kogen-executor" }`, false},
		{"executor double", `"package" = { "name" = "kogen-executor" }`, false},
		{"executor single", `'package' = { 'name' = 'kogen-executor' }`, false},
		{"other bare", `package = { name = "my-app" }`, false},
		{"other double", `"package" = { description = 'Example: name = "kogen-context"', "name" = "my-app" }`, false},
		{"other single", `'package' = { 'name' = 'my-app' }`, false},
		{"nested member", `package = { metadata = { name = "kogen-context" }, name = "my-app" }`, false},
		{"empty name", `package = { name = "" }`, false},
		{"escaped component", `package = { name = "ko\u0067en-context" }`, true},
		{"escaped executor", `package = { name = "kogen-\u0065xecutor" }`, false},
		{"multiline name", "package = { name = \"\"\"kogen-context\"\"\" }", true},
		{"multiline other entry", "package = { description = \"\"\"hello\nworld\"\"\", name = 'kogen-context' }", true},
		{"other table", "[dependencies]\npackage = { name = \"kogen-context\" }", false},
		{"before brace", "package = {\n name = \"kogen-context\" # crate name\n}", true},
		{"before comma", "package = {\n name = \"kogen-context\" # crate name\n , version = \"0.1.0\"\n}", true},
		{"leading", "package = {\n # } , these delimiters are only text\n name = \"kogen-context\"\n}", true},
		{"other", "package = {\n name = \"my-app\" # crate name\n}", false},
		{"commented name", "package = {\n # name = \"kogen-context\",\n version = \"0.1.0\"\n}", false},
		{"nested comment", "package = { metadata = { # }, name = \"my-app\"\n key = \"value\" }, name = \"kogen-context\" }", true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := isRustKogenComponent(tc.manifest); got != tc.want {
				t.Errorf("got %t, want %t", got, tc.want)
			}
		})
	}
}

func TestRustInlinePackageHashStrings(t *testing.T) {
	cases := []struct{ name, body string }{
		{"single", ` name = 'kogen-executor#' }`},
		{"double", ` name = "kogen-executor#" }`},
		{"multiline basic", " name = \"\"\"\nkogen-executor#\"\"\" }"},
		{"multiline literal", " name = '''\nkogen-executor#''' }"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, found := rustInlinePackageName(tc.body)
			if got != "kogen-executor#" || !found {
				t.Errorf("got %q, %t; want %q, true", got, found, "kogen-executor#")
			}
		})
	}
}

func TestRustPackageNameEscapes(t *testing.T) {
	cases := []struct {
		name, manifest string
		want           bool
	}{
		{"reported", "[package]\nname = \"kogen\\u002dcanon\"\n", true},
		{"hex escape", `[package]
name = "kogen\x2dcanon"`, true},
		{"hex executor", `[package]
name = "kogen\x2dexecutor"`, false},
		{"invalid unicode scalar", `[package]
name = "kogen-\uD800"`, false},
		{"malformed hex", `[package]
name = "kogen-\x2"`, false},
		{"long unicode", `[package]
name = "kogen\U0000002dcanon"`, true},
		{"executor", `[package]
name = "kogen\u002dexecutor"`, false},
		{"dotted", `package.name = "kogen\u002dcanon"`, true},
		{"same line triple", "[package]\nname = \"\"\"kogen\\u002dcanon\"\"\"", true},
		{"spanning triple", "[package]\nname = \"\"\"\nkogen\\u002dcanon\n\"\"\"", true},
		{"literal", `[package]
name = 'kogen\u002dcanon'`, false},
		{"triple literal", "[package]\nname = '''kogen\\u002dcanon'''", false},
		{"unknown", `[package]
name = "kogen-\q"`, false},
		{"octal", `[package]
name = "kogen-\141"`, false},
		{"incomplete unicode", `[package]
name = "kogen-\u002"`, false},
		{"malformed triple", "[package]\nname = \"\"\"kogen-\\q\"\"\"", false},
		{"malformed dotted", `package.name = "kogen-\q"`, false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := isRustKogenComponent(tc.manifest); got != tc.want {
				t.Errorf("got %t, want %t", got, tc.want)
			}
		})
	}
}
