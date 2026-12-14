package main

import (
	"reflect"
	"testing"
)

func TestGoModInlineComment(t *testing.T) {
	for _, tc := range []struct {
		name   string
		module string
		want   []finding
	}{
		{"component", "github.com/KogenWorks/kogen-doctor//note", []finding{{"go-direct-provider-api", "main.go", 3, "direct model provider API or key reference"}}},
		{"quoted component", `"github.com/KogenWorks/kogen-doctor"//note`, []finding{{"go-direct-provider-api", "main.go", 3, "direct model provider API or key reference"}}},
		{"executor", "github.com/KogenWorks/kogen-executor//note", nil},
		{"quoted executor", `"github.com/KogenWorks/kogen-executor"//note`, nil},
		{"other", "github.com/KogenWorks/sample//note", nil},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, map[string]string{
				"go.mod":  "module " + tc.module + "\n",
				"main.go": "package main\n\nconst u = \"https://api.openai.com/v1\"\n",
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
			if !reflect.DeepEqual(provider, tc.want) {
				t.Errorf("findings %#v; expected %#v", provider, tc.want)
			}
		})
	}
}

func TestIsKogenComponentQuotedSlashes(t *testing.T) {
	for _, tc := range []struct {
		name     string
		manifest string
		want     bool
	}{
		{"double quoted", `module "example.com/a//kogen-doctor"`, true},
		{"backtick quoted", "module `example.com/a//kogen-setup`", true},
		{"escaped quote and comment", `module "example.com/a\"//kogen-doctor"//comment`, true},
		{"surrounding comments", "// module github.com/KogenAI/kogen-executor\nmodule `example.com/a//kogen-setup`//comment", true},
		{"executor", `module "example.com/a//kogen-executor"`, false},
		{"commented directive", "// module github.com/KogenAI/kogen-doctor", false},
		{"trailing comment", "module github.com/KogenAI/kogen-doctor // comment", true},
		{"version suffix", `module "example.com/a//kogen-doctor/v2"//comment`, true},
		{"multiline block", "module (\n github.com/KogenWorks/kogen-doctor\n)", true},
		{"block comments", "module ( // opening\n github.com/KogenWorks/kogen-doctor // path\n) // closing", true},
		{"block double quote", "module (\n\"example.com/a//kogen-doctor/v2\" // path\n)", true},
		{"block backtick", "module ( `example.com/a//kogen-doctor` ) // comment", true},
		{"inline block", "module ( github.com/KogenWorks/kogen-doctor )", true},
		{"inline double quote", `module ( "github.com/KogenWorks/kogen-doctor" )`, true},
		{"executor block", "module (\n github.com/KogenWorks/kogen-executor/v2\n)", false},
		{"other block", "module ( github.com/KogenWorks/sample )", false},
		{"compact single line", "module(github.com/KogenWorks/kogen-doctor)\n", true},
		{"compact multiline", "module(\n\tgithub.com/KogenWorks/kogen-doctor\n)", true},
		{"compact quoted", `module("github.com/KogenWorks/kogen-doctor")`, true},
		{"compact backtick block", "module(`github.com/KogenWorks/kogen-doctor`)", true},
		{"compact double component", "module\"github.com/KogenWorks/kogen-doctor\"\n", true},
		{"compact backtick component", "module`github.com/KogenWorks/kogen-doctor`\n", true},
		{"compact double executor", `module"github.com/KogenWorks/kogen-executor"`, false},
		{"compact backtick executor", "module`github.com/KogenWorks/kogen-executor`", false},
		{"compact double other", `module"github.com/KogenWorks/sample"`, false},
		{"compact backtick other", "module`github.com/KogenWorks/sample`", false},
		{"compact other", "module(github.com/KogenWorks/sample)", false},
		{"compact executor", "module(github.com/KogenWorks/kogen-executor)", false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := isKogenComponent(tc.manifest); got != tc.want {
				t.Errorf("classification got %t; want %t", got, tc.want)
			}
		})
	}
}
