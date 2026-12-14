package main

import (
	"testing"
)

func TestGoInitVersionedImports(t *testing.T) {
	tests := []struct {
		name, imp, body string
		want            bool
	}{
		{"v2", `"example.com/metrics/v2"`, "metrics.Register(); metrics.Flush()", true},
		{"v9", `"example.com/metrics/v9"`, "metrics.Register()", true},
		{"v10", `"example.com/metrics/v10"`, "metrics.Register()", true},
		{"versioned standard package", `"math/rand/v2"`, "rand.Int()", true},
		{"alias", `m "example.com/metrics/v2"`, "m.Register()", true},
		{"alias local", `m "example.com/metrics/v2"`, "var metrics struct{ Register func() }; metrics.Register()", false},
		{"blank", `_ "example.com/metrics/v2"`, "var metrics struct{ Register func() }; metrics.Register()", false},
		{"dot", `. "example.com/metrics/v2"`, "var metrics struct{ Register func() }; metrics.Register()", false},
		{"v1 not inferred", `"example.com/metrics/v1"`, "metrics.Register()", false},
		{"v1 name", `"example.com/metrics/v1"`, "v1.Register()", true},
		{"v02 not inferred", `"example.com/metrics/v02"`, "metrics.Register()", false},
		{"v02 name", `"example.com/metrics/v02"`, "v02.Register()", true},
		{"trailing number not inferred", `"example.com/queue3"`, "queue.Register()", false},
		{"trailing number name", `"example.com/queue3"`, "queue3.Register()", true},
		{"local call", `"example.com/metrics/v2"`, "register()", false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{
				"go.mod":              "module sample\n",
				"library/register.go": "package library\nimport " + tc.imp + "\nfunc init() { " + tc.body + " }\n",
			})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			var initFindings []finding
			for _, f := range got {
				if f.check == "go-init" {
					initFindings = append(initFindings, f)
				}
			}
			if tc.want {
				want := finding{"go-init", "library/register.go", 3, "init performs import side effects or installs global hooks"}
				if len(initFindings) != 1 || initFindings[0] != want {
					t.Errorf("findings: %v; expected [%v]", initFindings, want)
				}
			} else if len(initFindings) != 0 {
				t.Errorf("findings: %v; expected no go-init findings", initFindings)
			}
		})
	}
}
