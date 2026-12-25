//go:build spec

package spec_test

import (
	"bytes"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"testing"
)

type canonWorld struct {
	t        *testing.T
	repoRoot string
	binary   string
	fixture  string
	taskFile string
	exitCode int
	stdout   string
	stderr   string
}

type stepDef struct {
	re *regexp.Regexp
	fn func(w *canonWorld, m []string, step gherkinStep)
}

func (w *canonWorld) ensureFixture() string {
	if w.fixture == "" {
		w.fixture = w.t.TempDir()
	}
	return w.fixture
}

func (w *canonWorld) execBin(args ...string) (int, string, string) {
	cmd := exec.Command(w.binary, args...)
	var out, errOut bytes.Buffer
	cmd.Stdout = &out
	cmd.Stderr = &errOut
	err := cmd.Run()
	code := 0
	if err != nil {
		var exitErr *exec.ExitError
		if errors.As(err, &exitErr) {
			code = exitErr.ExitCode()
		} else {
			w.t.Fatalf("run %v: %v", args, err)
		}
	}
	return code, out.String(), errOut.String()
}

func (w *canonWorld) runBin(args ...string) {
	w.exitCode, w.stdout, w.stderr = w.execBin(args...)
}

func (w *canonWorld) stdoutLines() []string {
	if w.stdout == "" {
		return nil
	}
	return strings.Split(strings.TrimSuffix(w.stdout, "\n"), "\n")
}

func (w *canonWorld) lockPath(target string) bool {
	info, err := os.Stat(target)
	if err != nil {
		w.t.Fatal(err)
	}
	if err := os.Chmod(target, 0); err != nil {
		w.t.Fatal(err)
	}
	w.t.Cleanup(func() {
		_ = os.Chmod(target, info.Mode())
	})
	if f, err := os.Open(target); err == nil {
		f.Close()
		return false
	}
	return true
}

func canonSteps() []stepDef {
	findingRe := regexp.MustCompile(`^([a-z][a-z0-9-]*) (\S+):(\d+) (\S.*)$`)
	return []stepDef{
		{
			re: regexp.MustCompile(`^a fixture file "([^"]+)" containing:$`),
			fn: func(w *canonWorld, m []string, st gherkinStep) {
				full := filepath.Join(w.ensureFixture(), filepath.FromSlash(m[1]))
				if err := os.MkdirAll(filepath.Dir(full), 0755); err != nil {
					w.t.Fatal(err)
				}
				if err := os.WriteFile(full, []byte(st.doc+"\n"), 0644); err != nil {
					w.t.Fatal(err)
				}
			},
		},
		{
			re: regexp.MustCompile(`^a task file containing:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				w.taskFile = filepath.Join(w.t.TempDir(), "task.txt")
				if err := os.WriteFile(w.taskFile, []byte(st.doc+"\n"), 0644); err != nil {
					w.t.Fatal(err)
				}
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon with args "([^"]*)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				args := strings.Fields(m[1])
				w.runBin(args...)
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon check on the fixture$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				w.runBin("check", w.ensureFixture())
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon check through a symlink to the fixture$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				link := filepath.Join(w.t.TempDir(), "repo-link")
				if err := os.Symlink(w.ensureFixture(), link); err != nil {
					w.t.Fatal(err)
				}
				w.runBin("check", link)
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on a missing path for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				missing := filepath.Join(w.t.TempDir(), "missing", "repo")
				w.runBin("rules", missing, "--phase", m[1])
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on fixture file "([^"]+)" for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				w.runBin("rules", filepath.Join(w.ensureFixture(), filepath.FromSlash(m[1])), "--phase", m[2])
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on the fixture with an unreadable subfolder "([^"]+)" for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				sub := filepath.Join(w.ensureFixture(), filepath.FromSlash(m[1]))
				if err := os.MkdirAll(sub, 0755); err != nil {
					w.t.Fatal(err)
				}
				if !w.lockPath(sub) {
					w.t.Skip("current user bypasses chmod 0")
				}
				w.runBin("rules", w.ensureFixture(), "--phase", m[2])
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on the fixture with unreadable skipped folders for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				root := w.ensureFixture()
				for _, rel := range []string{".git", ".kogen/local", "deps", "_build", "web/node_modules"} {
					full := filepath.Join(root, filepath.FromSlash(rel))
					if err := os.MkdirAll(full, 0755); err != nil {
						w.t.Fatal(err)
					}
					w.lockPath(full)
				}
				w.runBin("rules", root, "--phase", m[1])
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on the fixture for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				w.runBin("rules", w.ensureFixture(), "--phase", m[1])
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules on the fixture for phase "([^"]+)" with the task file$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				w.runBin("rules", "--task", w.taskFile, "--phase", m[1], w.ensureFixture())
			},
		},
		{
			re: regexp.MustCompile(`^I run kogen-canon rules through a symlink to the fixture for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				link := filepath.Join(w.t.TempDir(), "repo-link")
				if err := os.Symlink(w.ensureFixture(), link); err != nil {
					w.t.Fatal(err)
				}
				w.runBin("rules", "--phase", m[1], link)
			},
		},
		{
			re: regexp.MustCompile(`^the exit code is (\d+)$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				want, _ := strconv.Atoi(m[1])
				if w.exitCode != want {
					w.t.Fatalf("exit=%d want=%d\nstdout:\n%s\nstderr:\n%s", w.exitCode, want, w.stdout, w.stderr)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout is empty$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				if w.stdout != "" {
					w.t.Fatalf("stdout=%q want empty", w.stdout)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout is not empty$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				if w.stdout == "" {
					w.t.Fatalf("stdout is empty; stderr=%q", w.stderr)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stderr is empty$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				if w.stderr != "" {
					w.t.Fatalf("stderr=%q want empty", w.stderr)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stderr equals "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				if strings.TrimSpace(w.stderr) != m[1] {
					w.t.Fatalf("stderr=%q want %q", w.stderr, m[1])
				}
			},
		},
		{
			re: regexp.MustCompile(`^stderr contains "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				if !strings.Contains(w.stderr, m[1]) {
					w.t.Fatalf("stderr=%q does not contain %q", w.stderr, m[1])
				}
			},
		},
		{
			re: regexp.MustCompile(`^stderr has 1 line containing "([^"]+)", "([^"]+)", and "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				if strings.Count(w.stderr, "\n") != 1 {
					w.t.Fatalf("stderr=%q want 1 line", w.stderr)
				}
				for _, needle := range m[1:] {
					if !strings.Contains(w.stderr, needle) {
						w.t.Fatalf("stderr=%q missing %q", w.stderr, needle)
					}
				}
			},
		},
		{
			re: regexp.MustCompile(`^stderr has 1 line containing "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				if strings.Count(w.stderr, "\n") != 1 || !strings.Contains(w.stderr, m[1]) {
					w.t.Fatalf("stderr=%q want 1 line containing %q", w.stderr, m[1])
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout lines are exactly:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				var want []string
				for _, row := range st.table {
					want = append(want, row[0])
				}
				if got := w.stdoutLines(); !reflect.DeepEqual(got, want) {
					w.t.Fatalf("stdout lines:\ngot:  %v\nwant: %v", got, want)
				}
			},
		},
		{
			re: regexp.MustCompile(`^check findings are exactly:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				var want []string
				for _, row := range st.table[1:] {
					want = append(want, row[0]+" "+row[1])
				}
				sort.Strings(want)
				var got []string
				for _, line := range w.stdoutLines() {
					if m := findingRe.FindStringSubmatch(line); m != nil {
						got = append(got, m[1]+" "+m[2]+":"+m[3])
					}
				}
				sort.Strings(got)
				if !reflect.DeepEqual(got, want) {
					w.t.Fatalf("findings:\ngot:  %v\nwant: %v\nstdout:\n%s", got, want, w.stdout)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout ends with count lines:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				var want []string
				for _, row := range st.table {
					want = append(want, row[0])
				}
				got := w.stdoutLines()
				if len(got) < len(want) || !reflect.DeepEqual(got[len(got)-len(want):], want) {
					w.t.Fatalf("tail lines:\ngot:  %v\nwant: %v", got, want)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout matches running check on the physical fixture$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				code, out, errOut := w.execBin("check", w.ensureFixture())
				if code != w.exitCode || out != w.stdout || errOut != w.stderr {
					w.t.Fatalf("symlink mismatch:\nlink: code=%d out=%q err=%q\nphys: code=%d out=%q err=%q", w.exitCode, w.stdout, w.stderr, code, out, errOut)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout matches running rules on the physical fixture for phase "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				code, out, errOut := w.execBin("rules", w.ensureFixture(), "--phase", m[1])
				if code != w.exitCode || out != w.stdout || errOut != w.stderr {
					w.t.Fatalf("symlink mismatch:\nlink: code=%d\nphys: code=%d", w.exitCode, code)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout contains lines with prefixes:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				lines := w.stdoutLines()
				for _, row := range st.table {
					found := false
					for _, l := range lines {
						if strings.HasPrefix(l, row[0]) {
							found = true
							break
						}
					}
					if !found {
						w.t.Fatalf("no stdout line with prefix %q", row[0])
					}
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout has a line starting with "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				for _, l := range w.stdoutLines() {
					if strings.HasPrefix(l, m[1]) {
						return
					}
				}
				w.t.Fatalf("no stdout line starts with %q", m[1])
			},
		},
		{
			re: regexp.MustCompile(`^stdout has no line starting with "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				for _, l := range w.stdoutLines() {
					if strings.HasPrefix(l, m[1]) {
						w.t.Fatalf("unexpected stdout line %q", l)
					}
				}
			},
		},
		{
			re: regexp.MustCompile(`^the first stdout line starts with "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				lines := w.stdoutLines()
				if len(lines) == 0 || !strings.HasPrefix(lines[0], m[1]) {
					w.t.Fatalf("first line=%v want prefix %q", lines[:min(len(lines), 1)], m[1])
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout ends with check summary lines in descending real-problem order for stack "([^"]+)"$`),
			fn: func(w *canonWorld, m []string, _ gherkinStep) {
				raw, err := os.ReadFile(filepath.Join(w.repoRoot, "rules", "checks.tsv"))
				if err != nil {
					w.t.Fatal(err)
				}
				type ck struct {
					id   string
					real int
				}
				var want []ck
				for _, row := range strings.Split(strings.TrimSpace(string(raw)), "\n")[1:] {
					fields := strings.Split(row, "\t")
					if fields[0] == m[1] {
						n, _ := strconv.Atoi(fields[2])
						want = append(want, ck{fields[1], n})
					}
				}
				sort.SliceStable(want, func(i, j int) bool { return want[i].real > want[j].real })
				var wantLines []string
				for _, c := range want {
					wantLines = append(wantLines, "Check: "+c.id+" ("+strconv.Itoa(c.real)+" real problems)")
				}
				got := w.stdoutLines()
				if len(got) < len(wantLines) || !reflect.DeepEqual(got[len(got)-len(wantLines):], wantLines) {
					w.t.Fatalf("check summary tail mismatch:\ngot:  %v\nwant: %v", got[max(0, len(got)-len(wantLines)):], wantLines)
				}
			},
		},
		{
			re: regexp.MustCompile(`^doctor output prints build lines before review lines for the same rule ids$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				var buildIDs, reviewIDs []string
				for _, l := range w.stdoutLines() {
					switch {
					case strings.HasPrefix(l, "Check: "):
					case strings.HasPrefix(l, "Recipe "):
						if len(reviewIDs) > 0 {
							w.t.Fatalf("recipe after review line: %q", l)
						}
					case strings.HasPrefix(l, "Breach: "):
						id, _, _ := strings.Cut(strings.TrimPrefix(l, "Breach: "), ".")
						reviewIDs = append(reviewIDs, id)
					default:
						if len(reviewIDs) > 0 {
							w.t.Fatalf("build rule after review line: %q", l)
						}
						id, _, _ := strings.Cut(l, ".")
						buildIDs = append(buildIDs, id)
					}
				}
				if len(buildIDs) == 0 || !reflect.DeepEqual(buildIDs, reviewIDs) {
					w.t.Fatalf("doctor build=%v review=%v", buildIDs, reviewIDs)
				}
			},
		},
		{
			re: regexp.MustCompile(`^stdout equals the concatenation of repo files:$`),
			fn: func(w *canonWorld, _ []string, st gherkinStep) {
				var want bytes.Buffer
				for _, row := range st.table {
					data, err := os.ReadFile(filepath.Join(w.repoRoot, filepath.FromSlash(row[0])))
					if err != nil {
						w.t.Fatal(err)
					}
					want.Write(data)
				}
				if w.stdout != want.String() {
					w.t.Fatalf("stdout does not match concatenated repo files")
				}
			},
		},
		{
			re: regexp.MustCompile(`^every INDEX\.tsv file path exists with its exact recorded byte count$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				raw, err := os.ReadFile(filepath.Join(w.repoRoot, "INDEX.tsv"))
				if err != nil {
					w.t.Fatal(err)
				}
				rows := strings.Split(strings.TrimSpace(string(raw)), "\n")[1:]
				if len(rows) == 0 {
					w.t.Fatal("INDEX.tsv has no rows")
				}
				for _, row := range rows {
					fields := strings.Split(row, "\t")
					if strings.Contains(fields[0], "#") {
						continue
					}
					info, err := os.Stat(filepath.Join(w.repoRoot, filepath.FromSlash(fields[0])))
					if err != nil {
						w.t.Fatalf("INDEX.tsv path %s: %v", fields[0], err)
					}
					recorded, err := strconv.ParseInt(fields[4], 10, 64)
					if err != nil || info.Size() != recorded {
						w.t.Fatalf("INDEX.tsv %s bytes=%s actual=%d", fields[0], fields[4], info.Size())
					}
				}
			},
		},
		{
			re: regexp.MustCompile(`^every check in rules/checks\.tsv has a matching check row in INDEX\.tsv$`),
			fn: func(w *canonWorld, _ []string, _ gherkinStep) {
				idxRaw, err := os.ReadFile(filepath.Join(w.repoRoot, "INDEX.tsv"))
				if err != nil {
					w.t.Fatal(err)
				}
				indexed := map[string]string{}
				for _, row := range strings.Split(strings.TrimSpace(string(idxRaw)), "\n")[1:] {
					fields := strings.Split(row, "\t")
					if fields[5] == "check" {
						_, id, ok := strings.Cut(fields[0], "#")
						if ok {
							indexed[id] = fields[1]
						}
					}
				}
				ckRaw, err := os.ReadFile(filepath.Join(w.repoRoot, "rules", "checks.tsv"))
				if err != nil {
					w.t.Fatal(err)
				}
				for _, row := range strings.Split(strings.TrimSpace(string(ckRaw)), "\n")[1:] {
					fields := strings.Split(row, "\t")
					if indexed[fields[1]] != fields[0] {
						w.t.Fatalf("rules/checks.tsv %s (%s) missing or stack mismatch in INDEX.tsv (%q)", fields[1], fields[0], indexed[fields[1]])
					}
				}
			},
		},
	}
}

func TestLivingSpec(t *testing.T) {
	specDir, err := os.Getwd()
	if err != nil {
		t.Fatal(err)
	}
	repoRoot := filepath.Dir(specDir)
	reqs := loadRequirements(t, filepath.Join(specDir, "prose"))
	featurePaths, err := filepath.Glob(filepath.Join(specDir, "features", "*.feature"))
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(featurePaths)
	if len(featurePaths) == 0 {
		t.Fatal("no feature files found")
	}
	var scenarios []gherkinScenario
	for _, fp := range featurePaths {
		parsed, err := parseFeatureFile(fp)
		if err != nil {
			t.Fatal(err)
		}
		scenarios = append(scenarios, parsed...)
	}
	verifyRequirementCoverage(t, reqs, scenarios)

	steps := canonSteps()
	used := make([]bool, len(steps))
	for _, sc := range scenarios {
		for _, st := range sc.steps {
			hits := 0
			for i, def := range steps {
				if def.re.MatchString(st.text) {
					hits++
					used[i] = true
				}
			}
			if hits != 1 {
				t.Fatalf("%s:%d: step %q matched %d bindings", sc.file, st.line, st.text, hits)
			}
		}
	}
	for i, ok := range used {
		if !ok {
			t.Fatalf("unused step binding %q", steps[i].re.String())
		}
	}

	binary := filepath.Join(t.TempDir(), "kogen-canon")
	buildCmd := exec.Command("go", "build", "-o", binary, ".")
	buildCmd.Dir = repoRoot
	if out, err := buildCmd.CombinedOutput(); err != nil {
		t.Fatalf("go build failed: %v\n%s", err, out)
	}

	ran := 0
	for _, sc := range scenarios {
		sc := sc
		ran++
		t.Run(sc.file+"/"+sc.name, func(t *testing.T) {
			t.Parallel()
			w := &canonWorld{t: t, repoRoot: repoRoot, binary: binary}
			for _, st := range sc.steps {
				for _, def := range steps {
					if m := def.re.FindStringSubmatch(st.text); m != nil {
						def.fn(w, m, st)
						break
					}
				}
			}
		})
	}
	if ran == 0 {
		t.Fatal("executed 0 spec scenarios")
	}
}
