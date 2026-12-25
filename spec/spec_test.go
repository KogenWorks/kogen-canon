//go:build spec

package spec_test

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"testing"
)

type cmdResult struct {
	exitCode int
	stdout   string
	stderr   string
}

type specWorld struct {
	canonRoot  string
	binPath    string
	repoDir    string
	symlinkDir string
	taskFile   string
	last       cmdResult
	repoResult *cmdResult
	linkResult *cmdResult
}

func (w *specWorld) writeRepoFile(t *testing.T, rel, content string) {
	t.Helper()
	full := filepath.Join(w.repoDir, rel)
	if err := os.MkdirAll(filepath.Dir(full), 0o755); err != nil {
		t.Fatalf("mkdir %s: got err %v, want nil", full, err)
	}
	if !strings.HasSuffix(content, "\n") && content != "" {
		content += "\n"
	}
	if err := os.WriteFile(full, []byte(content), 0o644); err != nil {
		t.Fatalf("write %s: got err %v, want nil", full, err)
	}
}

func (w *specWorld) execBinary(t *testing.T, args []string) cmdResult {
	t.Helper()
	cmd := exec.Command(w.binPath, args...)
	cmd.Dir = w.repoDir
	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr
	err := cmd.Run()
	code := 0
	if err != nil {
		var exitErr *exec.ExitError
		if errors.As(err, &exitErr) {
			code = exitErr.ExitCode()
		} else {
			t.Fatalf("exec %v: got err %v, want exit status", args, err)
		}
	}
	return cmdResult{
		exitCode: code,
		stdout:   stdout.String(),
		stderr:   stderr.String(),
	}
}

func registerSteps(r *stepRegistry) {
	r.add(`^an empty repository$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		w.repoDir = t.TempDir()
	})

	r.add(`^a repository with file "([^"]+)":$`, func(t *testing.T, w *specWorld, args []string, step gherkinStep) {
		t.Helper()
		w.repoDir = t.TempDir()
		w.writeRepoFile(t, args[0], step.doc)
	})

	r.add(`^file "([^"]+)":$`, func(t *testing.T, w *specWorld, args []string, step gherkinStep) {
		t.Helper()
		w.writeRepoFile(t, args[0], step.doc)
	})

	r.add(`^a symlink to the repository$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		parent := t.TempDir()
		link := filepath.Join(parent, "repo-link")
		if err := os.Symlink(w.repoDir, link); err != nil {
			t.Fatalf("symlink %s -> %s: got err %v, want nil", link, w.repoDir, err)
		}
		w.symlinkDir = link
	})

	r.add(`^an unreadable directory "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		full := filepath.Join(w.repoDir, args[0])
		if err := os.MkdirAll(full, 0o755); err != nil {
			t.Fatalf("mkdir %s: got err %v, want nil", full, err)
		}
		if err := os.Chmod(full, 0o000); err != nil {
			t.Fatalf("chmod 0000 %s: got err %v, want nil", full, err)
		}
		t.Cleanup(func() {
			_ = os.Chmod(full, 0o755)
		})
	})

	r.add(`^an unreadable file "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		full := filepath.Join(w.repoDir, args[0])
		if err := os.MkdirAll(filepath.Dir(full), 0o755); err != nil {
			t.Fatalf("mkdir %s: got err %v, want nil", full, err)
		}
		if err := os.WriteFile(full, []byte("module example.com/unreadable\n"), 0o644); err != nil {
			t.Fatalf("write %s: got err %v, want nil", full, err)
		}
		if err := os.Chmod(full, 0o000); err != nil {
			t.Fatalf("chmod 0000 %s: got err %v, want nil", full, err)
		}
		t.Cleanup(func() {
			_ = os.Chmod(full, 0o644)
		})
	})

	r.add(`^a task file:$`, func(t *testing.T, w *specWorld, _ []string, step gherkinStep) {
		t.Helper()
		dir := t.TempDir()
		taskPath := filepath.Join(dir, "task.md")
		if err := os.WriteFile(taskPath, []byte(step.doc+"\n"), 0o644); err != nil {
			t.Fatalf("write task file: got err %v, want nil", err)
		}
		w.taskFile = taskPath
	})

	r.add(`^I run kogen-canon with args "([^"]*)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		missing := filepath.Join(w.repoDir, "does-not-exist")
		raw := strings.ReplaceAll(args[0], "<repo>", w.repoDir)
		raw = strings.ReplaceAll(raw, "<missing>", missing)
		var fields []string
		if strings.TrimSpace(raw) != "" {
			fields = strings.Fields(raw)
		}
		w.last = w.execBinary(t, fields)
	})

	r.add(`^I run kogen-canon check on the repository$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		res := w.execBinary(t, []string{"check", w.repoDir})
		w.last = res
		w.repoResult = &res
	})

	r.add(`^I run kogen-canon check on the symlinked repository$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		res := w.execBinary(t, []string{"check", w.symlinkDir})
		w.last = res
		w.linkResult = &res
	})

	r.add(`^I run kogen-canon rules on the repository with phase "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		res := w.execBinary(t, []string{"rules", w.repoDir, "--phase", args[0]})
		w.last = res
		w.repoResult = &res
	})

	r.add(`^I run kogen-canon rules on the symlinked repository with phase "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		res := w.execBinary(t, []string{"rules", w.symlinkDir, "--phase", args[0]})
		w.last = res
		w.linkResult = &res
	})

	r.add(`^I run kogen-canon rules on the repository with phase "([^"]+)" and the task file$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		res := w.execBinary(t, []string{"rules", w.repoDir, "--phase", args[0], "--task", w.taskFile})
		w.last = res
	})

	r.add(`^the exit code is ([0-9]+)$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		want, err := strconv.Atoi(args[0])
		if err != nil {
			t.Fatalf("parse exit code %q: got err %v, want nil", args[0], err)
		}
		if w.last.exitCode != want {
			t.Fatalf("exit code: got %d, want %d\nstdout:\n%s\nstderr:\n%s", w.last.exitCode, want, w.last.stdout, w.last.stderr)
		}
	})

	r.add(`^stdout is empty$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		if w.last.stdout != "" {
			t.Fatalf("stdout: got %q, want empty", w.last.stdout)
		}
	})

	r.add(`^stderr has one line containing "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		trimmed := strings.TrimSuffix(w.last.stderr, "\n")
		lines := strings.Split(trimmed, "\n")
		if trimmed == "" || len(lines) != 1 {
			t.Fatalf("stderr lines: got %d (%q), want 1", len(lines), w.last.stderr)
		}
		if !strings.Contains(lines[0], args[0]) {
			t.Fatalf("stderr: got %q, want substring %q", lines[0], args[0])
		}
	})

	r.add(`^stderr has one non-empty line$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		trimmed := strings.TrimSuffix(w.last.stderr, "\n")
		lines := strings.Split(trimmed, "\n")
		if strings.TrimSpace(trimmed) == "" || len(lines) != 1 {
			t.Fatalf("stderr: got %q, want one non-empty line", w.last.stderr)
		}
	})

	r.add(`^stdout equals:$`, func(t *testing.T, w *specWorld, _ []string, step gherkinStep) {
		t.Helper()
		want := step.doc + "\n"
		if w.last.stdout != want {
			t.Fatalf("stdout:\ngot:\n%s\nwant:\n%s", w.last.stdout, want)
		}
	})

	r.add(`^stdout contains "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		if !strings.Contains(w.last.stdout, args[0]) {
			t.Fatalf("stdout: got %q, want substring %q", w.last.stdout, args[0])
		}
	})

	r.add(`^stdout contains a line starting with "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		for _, line := range strings.Split(strings.TrimSuffix(w.last.stdout, "\n"), "\n") {
			if strings.HasPrefix(line, args[0]) {
				return
			}
		}
		t.Fatalf("stdout: got no line starting with %q\nfull stdout:\n%s", args[0], w.last.stdout)
	})

	r.add(`^stdout does not contain a line starting with "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		for _, line := range strings.Split(strings.TrimSuffix(w.last.stdout, "\n"), "\n") {
			if strings.HasPrefix(line, args[0]) {
				t.Fatalf("stdout: got unexpected line %q starting with %q", line, args[0])
			}
		}
	})

	r.add(`^stdout line "([^"]+)" appears before "([^"]+)"$`, func(t *testing.T, w *specWorld, args []string, _ gherkinStep) {
		t.Helper()
		lines := strings.Split(strings.TrimSuffix(w.last.stdout, "\n"), "\n")
		firstIdx, secondIdx := -1, -1
		for i, line := range lines {
			if firstIdx == -1 && strings.HasPrefix(line, args[0]) {
				firstIdx = i
			}
			if secondIdx == -1 && strings.HasPrefix(line, args[1]) {
				secondIdx = i
			}
		}
		if firstIdx == -1 {
			t.Fatalf("stdout: got no line starting with %q, want present", args[0])
		}
		if secondIdx == -1 {
			t.Fatalf("stdout: got no line starting with %q, want present", args[1])
		}
		if firstIdx >= secondIdx {
			t.Fatalf("stdout order: got %q at line %d and %q at line %d, want first before second", args[0], firstIdx, args[1], secondIdx)
		}
	})

	r.add(`^the symlinked run matches the repository run$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		if w.repoResult == nil || w.linkResult == nil {
			t.Fatalf("symlink comparison: got repo=%v link=%v, want both runs", w.repoResult, w.linkResult)
		}
		if *w.linkResult != *w.repoResult {
			t.Fatalf("symlinked run:\ngot:  %+v\nwant: %+v", *w.linkResult, *w.repoResult)
		}
	})

	r.add(`^stdout equals the concatenation of canon files:$`, func(t *testing.T, w *specWorld, _ []string, step gherkinStep) {
		t.Helper()
		var want bytes.Buffer
		for _, row := range step.table {
			if len(row) != 1 {
				t.Fatalf("table row: got %v, want 1 column", row)
			}
			data, err := os.ReadFile(filepath.Join(w.canonRoot, row[0]))
			if err != nil {
				t.Fatalf("read canon file %s: got err %v, want nil", row[0], err)
			}
			want.Write(data)
		}
		if w.last.stdout != want.String() {
			t.Fatalf("stdout length: got %d bytes, want %d bytes", len(w.last.stdout), want.Len())
		}
	})

	r.add(`^every file-backed row in INDEX\.tsv matches its file byte count$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		data, err := os.ReadFile(filepath.Join(w.canonRoot, "INDEX.tsv"))
		if err != nil {
			t.Fatalf("read INDEX.tsv: got err %v, want nil", err)
		}
		rows := strings.Split(strings.TrimSpace(string(data)), "\n")[1:]
		if len(rows) == 0 {
			t.Fatalf("INDEX.tsv rows: got 0, want >0")
		}
		for _, row := range rows {
			fields := strings.Split(row, "\t")
			if len(fields) < 6 {
				t.Fatalf("INDEX.tsv row %q: got %d fields, want >=6", row, len(fields))
			}
			rel := fields[0]
			if strings.Contains(rel, "#") {
				continue
			}
			wantBytes, err := strconv.ParseInt(fields[4], 10, 64)
			if err != nil {
				t.Fatalf("INDEX.tsv bytes for %s: got err %v, want int", rel, err)
			}
			info, err := os.Stat(filepath.Join(w.canonRoot, rel))
			if err != nil {
				t.Fatalf("stat %s: got err %v, want nil", rel, err)
			}
			if info.Size() != wantBytes {
				t.Errorf("%s byte count: got %d on disk, want %d from INDEX.tsv", rel, info.Size(), wantBytes)
			}
		}
	})

	r.add(`^rules/checks\.tsv matches INDEX\.tsv check rows and rules output order$`, func(t *testing.T, w *specWorld, _ []string, _ gherkinStep) {
		t.Helper()
		checksData, err := os.ReadFile(filepath.Join(w.canonRoot, "rules", "checks.tsv"))
		if err != nil {
			t.Fatalf("read rules/checks.tsv: got err %v, want nil", err)
		}
		indexData, err := os.ReadFile(filepath.Join(w.canonRoot, "INDEX.tsv"))
		if err != nil {
			t.Fatalf("read INDEX.tsv: got err %v, want nil", err)
		}
		indexChecks := map[string]bool{}
		for _, row := range strings.Split(strings.TrimSpace(string(indexData)), "\n")[1:] {
			fields := strings.Split(row, "\t")
			if len(fields) >= 6 && fields[5] == "check" {
				_, id, ok := strings.Cut(fields[0], "#")
				if ok {
					indexChecks[id] = true
				}
			}
		}
		type checkRow struct {
			stack string
			id    string
			real  int
		}
		var rows []checkRow
		for _, row := range strings.Split(strings.TrimSpace(string(checksData)), "\n")[1:] {
			fields := strings.Split(row, "\t")
			if len(fields) < 3 {
				t.Fatalf("rules/checks.tsv row %q: got %d fields, want >=3", row, len(fields))
			}
			realCount, err := strconv.Atoi(fields[2])
			if err != nil {
				t.Fatalf("rules/checks.tsv count %q: got err %v, want int", fields[2], err)
			}
			rows = append(rows, checkRow{stack: fields[0], id: fields[1], real: realCount})
			if !indexChecks[fields[1]] {
				t.Errorf("check %s in rules/checks.tsv: got missing from INDEX.tsv, want present", fields[1])
			}
		}
		if len(rows) != len(indexChecks) {
			t.Errorf("check count: got %d in rules/checks.tsv, want %d matching INDEX.tsv", len(rows), len(indexChecks))
		}
		sort.SliceStable(rows, func(i, j int) bool { return rows[i].real > rows[j].real })
		var wantLines []string
		for _, r := range rows {
			if r.stack == "go" {
				wantLines = append(wantLines, fmt.Sprintf("Check: %s (%d real problems)", r.id, r.real))
			}
		}
		var gotLines []string
		for _, line := range strings.Split(strings.TrimSuffix(w.last.stdout, "\n"), "\n") {
			if strings.HasPrefix(line, "Check: ") {
				gotLines = append(gotLines, line)
			}
		}
		if strings.Join(gotLines, "\n") != strings.Join(wantLines, "\n") {
			t.Fatalf("Check lines:\ngot:\n%s\nwant:\n%s", strings.Join(gotLines, "\n"), strings.Join(wantLines, "\n"))
		}
	})
}

func TestLivingSpec(t *testing.T) {
	canonRoot, err := filepath.Abs("..")
	if err != nil {
		t.Fatalf("resolve repo root: got err %v, want nil", err)
	}
	proseIDs := parseProseIDs(t, filepath.Join(canonRoot, "spec", "prose"))
	features := parseFeatureDir(t, filepath.Join(canonRoot, "spec", "features"))
	verifyRequirementCoverage(t, proseIDs, features)

	registry := newStepRegistry()
	registerSteps(registry)

	type boundStep struct {
		step    gherkinStep
		binding *stepBinding
		args    []string
	}
	type boundScenario struct {
		scenario gherkinScenario
		steps    []boundStep
	}
	var plan []boundScenario
	for _, f := range features {
		for _, sc := range f.scenarios {
			bs := boundScenario{scenario: sc}
			for _, st := range sc.steps {
				b, args, err := registry.match(st)
				if err != nil {
					t.Errorf("%s (%s): %v", sc.file, sc.name, err)
					continue
				}
				bs.steps = append(bs.steps, boundStep{step: st, binding: b, args: args})
			}
			plan = append(plan, bs)
		}
	}
	if t.Failed() {
		t.FailNow()
	}

	binDir := t.TempDir()
	binPath := filepath.Join(binDir, "kogen-canon")
	buildCmd := exec.Command("go", "build", "-o", binPath, ".")
	buildCmd.Dir = canonRoot
	if out, err := buildCmd.CombinedOutput(); err != nil {
		t.Fatalf("build kogen-canon: got err %v, want nil\n%s", err, string(out))
	}

	t.Run("scenarios", func(t *testing.T) {
		for _, item := range plan {
			item := item
			name := fmt.Sprintf("%s/%s", filepath.Base(item.scenario.file), item.scenario.name)
			t.Run(name, func(t *testing.T) {
				t.Parallel()
				w := &specWorld{
					canonRoot: canonRoot,
					binPath:   binPath,
				}
				for _, bs := range item.steps {
					bs.binding.used.Add(1)
					bs.binding.fn(t, w, bs.args, bs.step)
				}
			})
		}
	})

	for _, b := range registry.bindings {
		if b.used.Load() == 0 {
			t.Errorf("unused step binding %q: got 0 uses, want >=1", b.raw)
		}
	}
}
