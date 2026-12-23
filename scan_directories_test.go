package main

import (
	"os"
	"path/filepath"
	"reflect"
	"testing"
)

func TestNodeModulesRequiresRegularPackageFile(t *testing.T) {
	t.Parallel()
	root := fixture(t, map[string]string{
		"go.mod":                             "module sample\n",
		"app/package.json":                   "{}",
		"app/node_modules/dep/dep_test.go":   "package dep\nimport \"testing\"\nfunc test(t *testing.T) { t.Skip() }\n",
		"tools/node_modules/dep/dep_test.go": "package dep\nimport \"testing\"\nfunc test(t *testing.T) { t.Skip() }\n",
	})
	if err := os.Mkdir(filepath.Join(root, "tools", "package.json"), 0755); err != nil {
		t.Fatal(err)
	}
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{{"go-unconditional-skip", "tools/node_modules/dep/dep_test.go", 3, "t.Skip outside an if statement"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
}
