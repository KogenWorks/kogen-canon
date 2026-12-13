package main

import (
	"bytes"
	"os"
	"path/filepath"
	"testing"
)

func TestCheckSymlinkRepository(t *testing.T) {
	t.Parallel()
	root := fixture(t, map[string]string{"go.mod": "module sample\n", "sample_test.go": "package sample\nfunc test() { time.Sleep(1) }\n"})
	link := filepath.Join(t.TempDir(), "repo")
	if err := os.Symlink(root, link); err != nil {
		t.Fatal(err)
	}
	var physical, physicalErr, linked, linkedErr bytes.Buffer
	physicalCode := run([]string{"check", root}, &physical, &physicalErr)
	linkedCode := run([]string{"check", link}, &linked, &linkedErr)
	want := "go-test-fixed-sleep sample_test.go:2 fixed sleep outside a condition-checking loop\ngo-test-fixed-sleep: 1\ngo-unconditional-skip: 0\ngo-getenv: 0\ngo-init: 0\ngo-direct-provider-api: 0\nduplicate-code-block: 0\n"
	if physicalCode != 1 || physical.String() != want || physicalErr.String() != "" {
		t.Fatalf("physical got code=%d stdout=%q stderr=%q, want code=1 stdout=%q stderr empty", physicalCode, physical.String(), physicalErr.String(), want)
	}
	if linkedCode != physicalCode || linked.String() != physical.String() || linkedErr.String() != physicalErr.String() {
		t.Fatalf("linked got code=%d stdout=%q stderr=%q, want code=%d stdout=%q stderr=%q", linkedCode, linked.String(), linkedErr.String(), physicalCode, physical.String(), physicalErr.String())
	}
}

func TestCheckSkipsSymlinkedSerialReasons(t *testing.T) {
	t.Parallel()
	root := fixture(t, map[string]string{"mix.exs": "", "test/a_test.exs": "use ExUnit.Case\n"})
	outside := filepath.Join(t.TempDir(), "serial_reasons.txt")
	if err := os.WriteFile(outside, []byte("test/a_test.exs external reason\n"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(outside, filepath.Join(root, "test", "serial_reasons.txt")); err != nil {
		t.Fatal(err)
	}
	var out, errOut bytes.Buffer
	code := run([]string{"check", root}, &out, &errOut)
	want := "exunit-serial-without-reason test/a_test.exs:1 serial test module has no listed reason\nexunit-serial-without-reason: 1\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\nduplicate-code-block: 0\n"
	if code != 1 || out.String() != want || errOut.String() != "" {
		t.Fatalf("code=%d stdout=%q stderr=%q; expected code=1 stdout=%q stderr empty", code, out.String(), errOut.String(), want)
	}
}
