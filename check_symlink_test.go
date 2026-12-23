package main

import (
	"bytes"
	"os"
	"path/filepath"
	"testing"
)

func TestCheckSymlinkRepository(t *testing.T) {
	t.Parallel()
	root := fixture(t, map[string]string{"go.mod": "module sample\n", "sample_test.go": "package sample\nimport \"testing\"\nfunc test(t *testing.T) { t.Skip() }\n"})
	link := filepath.Join(t.TempDir(), "repo")
	if err := os.Symlink(root, link); err != nil {
		t.Fatal(err)
	}
	var physical, physicalErr, linked, linkedErr bytes.Buffer
	physicalCode := run([]string{"check", root}, &physical, &physicalErr)
	linkedCode := run([]string{"check", link}, &linked, &linkedErr)
	want := "go-unconditional-skip sample_test.go:3 t.Skip outside an if statement\ngo-unconditional-skip: 1\ngo-getenv: 0\ngo-init: 0\ngo-direct-provider-api: 0\n"
	if physicalCode != 1 || physical.String() != want || physicalErr.String() != "" {
		t.Fatalf("physical got code=%d stdout=%q stderr=%q, want code=1 stdout=%q stderr empty", physicalCode, physical.String(), physicalErr.String(), want)
	}
	if linkedCode != physicalCode || linked.String() != physical.String() || linkedErr.String() != physicalErr.String() {
		t.Fatalf("linked got code=%d stdout=%q stderr=%q, want code=%d stdout=%q stderr=%q", linkedCode, linked.String(), linkedErr.String(), physicalCode, physical.String(), physicalErr.String())
	}
}
