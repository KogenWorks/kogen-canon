package main

import (
	"bytes"
	"os"
	"path/filepath"
	"reflect"
	"sort"
	"strings"
	"testing"
)

func TestRulesPhases(t *testing.T) {
	for _, stack := range []struct {
		marker string
		ids    []string
	}{
		{"go.mod", []string{"GT1", "GT3", "GT4", "GC2", "GC6"}},
		{"mix.exs", []string{"ES1", "EX1", "EX2", "EX3", "EX4"}},
	} {
		t.Run(stack.marker, func(t *testing.T) {
			root := fixture(t, map[string]string{stack.marker: ""})
			outputs := map[string]string{}
			for _, phase := range []string{"build", "review", "doctor"} {
				var out, stderr bytes.Buffer
				code := run([]string{"rules", root, "--phase", phase}, &out, &stderr)
				if code != 0 || stderr.Len() != 0 || out.Len() == 0 || out.Len() > 1500 {
					t.Fatalf("phase=%s got code=%d stdout=%q stderr=%q; want rules within byte bound", phase, code, out.String(), stderr.String())
				}
				outputs[phase] = out.String()
				if phase == "doctor" {
					if got, want := out.String(), outputs["build"]+outputs["review"]; got != want {
						t.Fatalf("got %q want %q", got, want)
					}
					continue
				}
				lines := strings.Split(strings.TrimSuffix(out.String(), "\n"), "\n")
				if len(lines) != len(stack.ids) {
					t.Fatalf("got %v want ids %v", lines, stack.ids)
				}
				for i, id := range stack.ids {
					prefix := id + ". "
					if phase == "review" {
						prefix = "Breach: " + prefix
					}
					if !strings.HasPrefix(lines[i], prefix) || len(lines[i]) == len(prefix) || strings.Contains(lines[i], " Check: ") {
						t.Fatalf("got %q want rule with prefix %q and no check tail", lines[i], prefix)
					}
				}
			}
			if stack.marker == "mix.exs" {
				if !strings.Contains(outputs["build"], "Tests run in parallel by default") || !strings.Contains(outputs["build"], "Generators and framework defaults come before invented set-up.") || !strings.Contains(outputs["review"], "`async: false` without a stated reason.") {
					t.Fatalf("got wordings %v want generator, parallel and serial breach rules", outputs)
				}
			}
		})
	}
	root := fixture(t, nil)
	for _, phase := range []string{"build", "review", "doctor"} {
		var out, stderr bytes.Buffer
		if code := run([]string{"rules", "--phase", phase, root}, &out, &stderr); code != 0 || out.Len() != 0 || stderr.Len() != 0 {
			t.Fatalf("got code=%d stdout=%q stderr=%q want empty success", code, out.String(), stderr.String())
		}
	}
	both := fixture(t, map[string]string{"go.mod": "", "mix.exs": ""})
	var out, stderr bytes.Buffer
	if code := run([]string{"rules", both, "--phase", "doctor"}, &out, &stderr); code != 0 || stderr.Len() != 0 {
		t.Fatalf("got code=%d stderr=%q want success", code, stderr.String())
	}
	lines := strings.Split(strings.TrimSpace(out.String()), "\n")
	if len(lines) != 20 || !strings.HasPrefix(lines[0], "GT1.") || !strings.HasPrefix(lines[5], "ES1.") || !strings.HasPrefix(lines[10], "Breach: GT1.") || !strings.HasPrefix(lines[15], "Breach: ES1.") {
		t.Fatalf("got %v want Go then Elixir within each wording block", lines)
	}
}

func TestRulesUsage(t *testing.T) {
	root := fixture(t, map[string]string{"go.mod": ""})
	for _, args := range [][]string{
		{"rules"}, {"rules", "--phase", "build"}, {"rules", root, root, "--phase", "build"},
		{"rules", root, "--phase"}, {"rules", root, "--phase", "build", "--task"},
		{"rules", root}, {"rules", root, "--phase", "shape"}, {"rules", root, "--phase", "other"},
	} {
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
	for _, phase := range []string{"build", "review", "doctor"} {
		var plain, prioritized, stderr bytes.Buffer
		if code := run([]string{"rules", root, "--phase", phase}, &plain, &stderr); code != 0 {
			t.Fatalf("got code=%d want 0", code)
		}
		if code := run([]string{"rules", "--task", task, "--phase", phase, root}, &prioritized, &stderr); code != 0 || stderr.Len() != 0 {
			t.Fatalf("got code=%d stderr=%q want success", code, stderr.String())
		}
		got := strings.Split(strings.TrimSpace(prioritized.String()), "\n")
		wantIDs := []string{"GC2", "GC6", "GT1", "GT3", "GT4", "EX4", "ES1", "EX1", "EX2", "EX3"}
		if phase == "doctor" {
			wantIDs = append(wantIDs, wantIDs...)
		}
		if len(got) != len(wantIDs) {
			t.Fatalf("got %v want ids %v", got, wantIDs)
		}
		for i, id := range wantIDs {
			if !strings.HasPrefix(strings.TrimPrefix(got[i], "Breach: "), id+". ") {
				t.Fatalf("got %v want ids %v", got, wantIDs)
			}
		}
		before := strings.Split(strings.TrimSpace(plain.String()), "\n")
		sort.Strings(before)
		sort.Strings(got)
		if !reflect.DeepEqual(got, before) {
			t.Fatalf("got %v want same rule set %v", got, before)
		}
	}
}
