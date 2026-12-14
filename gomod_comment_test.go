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
