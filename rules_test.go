package main

import (
	"bytes"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

const phoenixMix = "defp deps, do: [{:phoenix, \"~> 1.8\"}]\n"

// rulesRun runs the rules command and fails unless it succeeds silently within the byte bound.
func rulesRun(t *testing.T, args ...string) []string {
	t.Helper()
	var out, stderr bytes.Buffer
	code := run(append([]string{"rules"}, args...), &out, &stderr)
	if code != 0 || stderr.Len() != 0 || out.Len() > 1500 {
		t.Fatalf("args=%v got code=%d stdout=%d bytes %q stderr=%q; want success within 1500 bytes", args, code, out.Len(), out.String(), stderr.String())
	}
	if out.Len() == 0 {
		return nil
	}
	return strings.Split(strings.TrimSuffix(out.String(), "\n"), "\n")
}

// canonLines reads every rule line ("ID. text", without a Check tail) and every recipe line from the canon files.
func canonLines(t *testing.T) map[string]bool {
	t.Helper()
	lines := map[string]bool{}
	paths, _ := filepath.Glob("rules/*/*.md")
	for _, path := range paths {
		data, err := os.ReadFile(path)
		if err != nil {
			t.Fatal(err)
		}
		for _, line := range strings.Split(string(data), "\n") {
			if strings.HasPrefix(line, "- ") {
				line, _, _ = strings.Cut(strings.TrimPrefix(line, "- "), " Check: ")
				lines[line] = true
			}
		}
	}
	recipes, _ := filepath.Glob("recipes/*/*.md")
	for _, path := range recipes {
		data, err := os.ReadFile(path)
		if err != nil {
			t.Fatal(err)
		}
		lines["Recipe "+strings.TrimSuffix(filepath.Base(path), ".md")+": "+strings.Join(strings.Fields(string(data)), " ")] = true
	}
	return lines
}

func ruleID(line string) string {
	id, _, _ := strings.Cut(strings.TrimPrefix(line, "Breach: "), ".")
	return id
}

func TestRulesPhases(t *testing.T) {
	canon := canonLines(t)
	for _, stack := range []struct {
		name  string
		files map[string]string
		first []string
		ids   string
	}{
		{"go", map[string]string{"go.mod": ""}, []string{"GT1", "GT3", "GT4", "GC2", "GC6"}, "GA"},
		{"elixir", map[string]string{"mix.exs": ""}, []string{"ES1", "EX1", "EX2", "EX3", "EX4"}, "EA"},
		{"phoenix", map[string]string{"mix.exs": phoenixMix}, []string{"ES1", "EX1", "EX2", "EX3", "EX4", "PS1"}, "PEA"},
		{"static-site", map[string]string{"package.json": "{}"}, []string{"WB2", "WB4"}, "WA"},
	} {
		t.Run(stack.name, func(t *testing.T) {
			root := fixture(t, stack.files)
			outputs := map[string][]string{}
			for _, phase := range []string{"build", "review", "doctor"} {
				lines := rulesRun(t, root, "--phase", phase)
				outputs[phase] = lines
				var rules []string
				for _, line := range lines {
					switch {
					case strings.HasPrefix(line, "Check: "):
						continue
					case strings.HasPrefix(line, "Recipe "):
						if phase == "review" || !canon[line] {
							t.Fatalf("phase=%s got recipe line %q; want whole recipes outside review", phase, line)
						}
					case strings.HasPrefix(line, "Breach: "):
						if phase == "build" {
							t.Fatalf("got %q in build", line)
						}
					default:
						if phase == "review" || !canon[line] {
							t.Fatalf("phase=%s got %q; want a whole canon rule without a Check tail", phase, line)
						}
					}
					if !strings.HasPrefix(line, "Recipe ") && !strings.ContainsRune(stack.ids, rune(ruleID(line)[0])) {
						t.Fatalf("got %q; want only %s rules", line, stack.name)
					}
					rules = append(rules, line)
				}
				if len(rules) < len(stack.first) {
					t.Fatalf("phase=%s got %v want rules first %v", phase, lines, stack.first)
				}
				for i, id := range stack.first {
					if ruleID(rules[i]) != id {
						t.Fatalf("phase=%s got %v want rules first %v", phase, lines, stack.first)
					}
				}
			}
			// Doctor prints the build lines then the review lines of the same rules.
			var buildIDs, reviewIDs []string
			for _, line := range outputs["doctor"] {
				switch {
				case strings.HasPrefix(line, "Breach: "):
					reviewIDs = append(reviewIDs, ruleID(line))
				case strings.HasPrefix(line, "Recipe "), strings.HasPrefix(line, "Check: "):
					if len(reviewIDs) > 0 && strings.HasPrefix(line, "Recipe ") {
						t.Fatalf("got recipe %q after review lines", line)
					}
				default:
					if len(reviewIDs) > 0 {
						t.Fatalf("got build line %q after review lines", line)
					}
					buildIDs = append(buildIDs, ruleID(line))
				}
			}
			if len(buildIDs) == 0 || !reflect.DeepEqual(buildIDs, reviewIDs) {
				t.Fatalf("doctor build ids %v review ids %v; want the same rules in both blocks", buildIDs, reviewIDs)
			}
			if stack.name == "elixir" {
				build, review := strings.Join(outputs["build"], "\n"), strings.Join(outputs["review"], "\n")
				if !strings.Contains(build, "Tests run in parallel by default") || !strings.Contains(build, "Generators and framework defaults come before invented set-up.") || !strings.Contains(review, "Breach: EX1. `async: false` without a stated reason.") || !strings.Contains(review, "Breach: ES3. Struct type is") {
					t.Fatalf("got %v want curated and canon wordings", outputs)
				}
			}
		})
	}
	root := fixture(t, map[string]string{"README.md": "x"})
	for _, phase := range []string{"build", "review", "doctor"} {
		if lines := rulesRun(t, "--phase", phase, root); len(lines) != 0 {
			t.Fatalf("got %v want empty answer", lines)
		}
	}
	both := fixture(t, map[string]string{"go.mod": "", "mix.exs": ""})
	lines := rulesRun(t, both, "--phase", "doctor")
	if !strings.HasPrefix(lines[0], "GT1.") || !strings.HasPrefix(lines[5], "ES1.") {
		t.Fatalf("got %v want Go then Elixir curated rules", lines)
	}
	// Every phase stays within the bound for a repository of every stack and a task matching most of the canon.
	all := fixture(t, map[string]string{"go.mod": "", "mix.exs": phoenixMix, "package.json": "{}"})
	task := filepath.Join(t.TempDir(), "task.txt")
	if err := os.WriteFile(task, []byte("test migration sandbox LiveView context page async slow flaky Supervisor config ci"), 0644); err != nil {
		t.Fatal(err)
	}
	for _, phase := range []string{"build", "review", "doctor"} {
		for _, line := range rulesRun(t, all, "--phase", phase, "--task", task) {
			if !strings.HasPrefix(line, "Breach: ") && !strings.HasPrefix(line, "Check: ") && !canon[line] {
				t.Fatalf("got %q want whole entries", line)
			}
		}
	}
}

func TestRulesUsage(t *testing.T) {
	root := fixture(t, map[string]string{"go.mod": ""})
	for _, args := range [][]string{{"rules"}, {"rules", "--phase", "build"}, {"rules", root, root, "--phase", "build"}, {"rules", root, "--phase"}, {"rules", root, "--phase", "build", "--task"}, {"rules", root}, {"rules", root, "--phase", "shape"}, {"rules", root, "--phase", "other"}} {
		var out, stderr bytes.Buffer
		if code := run(args, &out, &stderr); code != 2 || out.Len() != 0 || strings.Count(stderr.String(), "\n") != 1 {
			t.Fatalf("args=%v got code=%d stdout=%q stderr=%q want one-line error", args, code, out.String(), stderr.String())
		}
		for _, phase := range []string{"build", "review", "doctor"} {
			if !strings.Contains(stderr.String(), phase) {
				t.Fatalf("got %q want phase %s", stderr.String(), phase)
			}
		}
	}
	missing := filepath.Join(root, "missing.txt")
	var out, stderr bytes.Buffer
	if code := run([]string{"rules", root, "--phase", "build", "--task", missing}, &out, &stderr); code != 2 || out.Len() != 0 || !strings.Contains(stderr.String(), missing) {
		t.Fatalf("got code=%d stdout=%q stderr=%q want task read error", code, out.String(), stderr.String())
	}
}

func TestRulesTaskOrder(t *testing.T) {
	root := fixture(t, map[string]string{"go.mod": "", "mix.exs": ""})
	task := filepath.Join(t.TempDir(), "task.txt")
	if err := os.WriteFile(task, []byte("Fix ON_EXIT and CONTEXT and interfaces"), 0644); err != nil {
		t.Fatal(err)
	}
	// Matching entries (GC7 by its file's INDEX.tsv keywords), then curated rules, then the rest.
	wantIDs := []string{"GC2", "GC6", "GC7", "EX4", "GT1", "GT3", "GT4", "ES1", "EX1", "EX2", "EX3"}
	for _, phase := range []string{"build", "review"} {
		got := rulesRun(t, root, "--task", task, "--phase", phase)
		if len(got) < len(wantIDs) {
			t.Fatalf("got %v want ids first %v", got, wantIDs)
		}
		for i, id := range wantIDs {
			if ruleID(got[i]) != id {
				t.Fatalf("phase=%s got %v want ids first %v", phase, got, wantIDs)
			}
		}
	}
	phoenix := fixture(t, map[string]string{"mix.exs": phoenixMix})
	migration := filepath.Join(t.TempDir(), "task.txt")
	if err := os.WriteFile(migration, []byte("Add a migration that adds a column to the orders table."), 0644); err != nil {
		t.Fatal(err)
	}
	const pm1 = "PM1. Create schemas and migrations with `mix phx.gen.schema`; never hand-write a migration timestamp."
	if got := rulesRun(t, phoenix, "--phase", "build"); strings.Contains(strings.Join(got, "\n"), "PM1.") {
		t.Fatalf("got %v want no PM1 without a task", got)
	}
	got := rulesRun(t, phoenix, "--phase", "build", "--task", migration)
	if got[0] != pm1 || !strings.Contains(strings.Join(got, "\n"), "Recipe add-reversible-migration: 1. `mix phx.gen.schema") {
		t.Fatalf("got %v want %q first and the migration recipe", got, pm1)
	}
}

func TestRulesCheckOrder(t *testing.T) {
	for _, repo := range []struct {
		files map[string]string
		want  []string
	}{
		{map[string]string{"go.mod": ""}, []string{"Check: go-test-fixed-sleep (24 real problems)", "Check: go-getenv (19 real problems)", "Check: go-unconditional-skip (18 real problems)", "Check: go-init (8 real problems)"}},
		{map[string]string{"mix.exs": ""}, []string{"Check: exunit-serial-without-reason (68 real problems)", "Check: elixir-env-in-lib (10 real problems)", "Check: per-test-db (6 real problems)", "Check: swallowed-errors (2 real problems)", "Check: home-config-defaults (2 real problems)"}},
		{map[string]string{"go.mod": "", "mix.exs": phoenixMix}, []string{"Check: exunit-serial-without-reason (68 real problems)", "Check: go-test-fixed-sleep (24 real problems)", "Check: go-getenv (19 real problems)", "Check: go-unconditional-skip (18 real problems)", "Check: elixir-env-in-lib (10 real problems)", "Check: go-init (8 real problems)", "Check: per-test-db (6 real problems)", "Check: swallowed-errors (2 real problems)", "Check: home-config-defaults (2 real problems)"}},
		{map[string]string{"package.json": "{}"}, nil},
	} {
		root := fixture(t, repo.files)
		for _, phase := range []string{"build", "review", "doctor"} {
			lines := rulesRun(t, root, "--phase", phase)
			var checks []string
			for i, line := range lines {
				if strings.HasPrefix(line, "Check: ") {
					checks = lines[i:]
					break
				}
			}
			if !reflect.DeepEqual(checks, repo.want) {
				t.Fatalf("files=%v phase=%s got checks %v want %v at the end", repo.files, phase, checks, repo.want)
			}
		}
	}
}
