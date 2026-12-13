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
		"app/node_modules/dep/dep_test.go":   "package dep\nfunc test() { time.Sleep(1) }\n",
		"tools/node_modules/dep/dep_test.go": "package dep\nfunc test() { time.Sleep(1) }\n",
	})
	if err := os.Mkdir(filepath.Join(root, "tools", "package.json"), 0755); err != nil {
		t.Fatal(err)
	}
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	want := []finding{{"go-test-fixed-sleep", "tools/node_modules/dep/dep_test.go", 2, "fixed sleep outside a condition-checking loop"}}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("got %#v, want %#v", got, want)
	}
}
