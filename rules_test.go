package main

import (
	"bytes"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"syscall"
	"testing"
)

const phoenixMix = "defp deps, do: [{:phoenix, \"~> 1.8\"}]\n"

func rulesRun(t *testing.T, args ...string) []string {
	t.Helper()
	var out, stderr bytes.Buffer
	code := run(append([]string{"rules"}, args...), &out, &stderr)
	if code != 0 || stderr.Len() != 0 {
		t.Fatalf("args=%v got code=%d stdout=%q stderr=%q", args, code, out.String(), stderr.String())
	}
	if out.Len() == 0 {
		return nil
	}
	return strings.Split(strings.TrimSuffix(out.String(), "\n"), "\n")
}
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
							t.Fatalf("phase=%s got recipe %q", phase, line)
						}
					case strings.HasPrefix(line, "Breach: "):
						if phase == "build" {
							t.Fatalf("got %q in build", line)
						}
					default:
						if phase == "review" || !canon[line] {
							t.Fatalf("phase=%s got %q", phase, line)
						}
					}
					if !strings.HasPrefix(line, "Recipe ") && !strings.ContainsRune(stack.ids, rune(ruleID(line)[0])) {
						t.Fatalf("got %q want only %s rules", line, stack.name)
					}
					rules = append(rules, line)
				}
				if len(rules) < len(stack.first) {
					t.Fatalf("phase=%s got %v want first %v", phase, lines, stack.first)
				}
				for i, id := range stack.first {
					if ruleID(rules[i]) != id {
						t.Fatalf("phase=%s got %v want first %v", phase, lines, stack.first)
					}
				}
			}
			var buildIDs, reviewIDs []string
			for _, line := range outputs["doctor"] {
				switch {
				case strings.HasPrefix(line, "Breach: "):
					reviewIDs = append(reviewIDs, ruleID(line))
				case strings.HasPrefix(line, "Recipe "), strings.HasPrefix(line, "Check: "):
					if len(reviewIDs) > 0 && strings.HasPrefix(line, "Recipe ") {
						t.Fatalf("recipe after review: %q", line)
					}
				default:
					if len(reviewIDs) > 0 {
						t.Fatalf("build after review: %q", line)
					}
					buildIDs = append(buildIDs, ruleID(line))
				}
			}
			if len(buildIDs) == 0 || !reflect.DeepEqual(buildIDs, reviewIDs) {
				t.Fatalf("build %v review %v", buildIDs, reviewIDs)
			}
			if stack.name == "elixir" {
				build, review := strings.Join(outputs["build"], "\n"), strings.Join(outputs["review"], "\n")
				if !strings.Contains(build, "Tests run in parallel by default") || !strings.Contains(build, "Generators and framework defaults come before invented set-up.") || !strings.Contains(review, "Breach: EX1. `async: false` without a stated reason.") || !strings.Contains(review, "Breach: ES3. Struct type is") {
					t.Fatalf("got %v want curated and canon wordings", outputs)
				}
			}
			stacks, err := detectStacks(root)
			if err != nil {
				t.Fatal(err)
			}
			entries := canonEntries(stacks, "build")
			for _, e := range entries {
				if !strings.Contains("\n"+strings.Join(outputs["build"], "\n")+"\n", "\n"+e.build+"\n") {
					t.Errorf("missing entry %q", e.build)
				}
			}
		})
	}
	root := fixture(t, map[string]string{"README.md": "x"})
	for _, phase := range []string{"build", "review", "doctor"} {
		if lines := rulesRun(t, "--phase", phase, root); len(lines) != 0 {
			t.Fatalf("got %v want empty", lines)
		}
	}
	both := fixture(t, map[string]string{"go.mod": "", "mix.exs": ""})
	lines := rulesRun(t, both, "--phase", "doctor")
	if !strings.HasPrefix(lines[0], "GT1.") || !strings.HasPrefix(lines[5], "ES1.") {
		t.Fatalf("got %v want Go then Elixir", lines)
	}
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
	for _, args := range [][]string{{"rules"}, {"rules", "--phase", "build"}, {"rules", root, root, "--phase", "build"}, {"rules", root, "--phase"}, {"rules", root, "--phase", "build", "--task"}, {"rules", root, "--phase", "shape"}, {"rules", root, "--phase", "other"}} {
		var out, stderr bytes.Buffer
		if code := run(args, &out, &stderr); code != 2 || out.Len() != 0 || strings.Count(stderr.String(), "\n") != 1 {
			t.Fatalf("args=%v code=%d stdout=%q stderr=%q", args, code, out.String(), stderr.String())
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
		t.Fatalf("code=%d stdout=%q stderr=%q", code, out.String(), stderr.String())
	}
}
func TestRulesTaskOrder(t *testing.T) {
	root := fixture(t, map[string]string{"go.mod": "", "mix.exs": ""})
	task := filepath.Join(t.TempDir(), "task.txt")
	if err := os.WriteFile(task, []byte("Fix ON_EXIT and CONTEXT and interfaces"), 0644); err != nil {
		t.Fatal(err)
	}
	wantIDs := []string{"GC2", "GC6", "GC7", "GC8", "GC9", "GC10", "GC11", "EX4", "EX5", "EX6", "EX7", "EX8", "GT1", "GT3", "GT4", "ES1", "EX1", "EX2", "EX3"}
	for _, phase := range []string{"build", "review"} {
		got := rulesRun(t, root, "--task", task, "--phase", phase)
		if len(got) < len(wantIDs) {
			t.Fatalf("got %v want %v", got, wantIDs)
		}
		for i, id := range wantIDs {
			if ruleID(got[i]) != id {
				t.Fatalf("phase=%s got %v want %v", phase, got, wantIDs)
			}
		}
	}
	phoenix := fixture(t, map[string]string{"mix.exs": phoenixMix})
	migration := filepath.Join(t.TempDir(), "task.txt")
	if err := os.WriteFile(migration, []byte("Add a migration that adds a column to the orders table."), 0644); err != nil {
		t.Fatal(err)
	}
	const pm1 = "PM1. Create schemas and migrations with `mix phx.gen.schema`; never hand-write a migration timestamp."
	got := rulesRun(t, phoenix, "--phase", "build", "--task", migration)
	if got[0] != pm1 || !strings.Contains(strings.Join(got, "\n"), "Recipe add-reversible-migration: 1. `mix phx.gen.schema") {
		t.Fatalf("got %v want %q first and recipe", got, pm1)
	}
}
func TestRulesCheckOrder(t *testing.T) {
	for _, repo := range []struct {
		files map[string]string
		want  []string
	}{
		{map[string]string{"go.mod": ""}, []string{"Check: go-getenv (19 real problems)", "Check: go-unconditional-skip (18 real problems)", "Check: go-init (8 real problems)", "Check: go-direct-provider-api (0 real problems)"}},
		{map[string]string{"mix.exs": ""}, nil},
		{map[string]string{"go.mod": "", "mix.exs": phoenixMix}, []string{"Check: go-getenv (19 real problems)", "Check: go-unconditional-skip (18 real problems)", "Check: go-init (8 real problems)", "Check: go-direct-provider-api (0 real problems)"}},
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
				t.Fatalf("files=%v phase=%s got %v want %v", repo.files, phase, checks, repo.want)
			}
		}
	}
}
func TestRulesFiles(t *testing.T) {
	for _, tc := range []struct{ files, paths []string }{
		{[]string{"main.go"}, []string{"rules/any/code.md", "rules/any/reuse.md", "rules/go/code.md"}},
		{[]string{"pkg/store_test.go", "main.go"}, []string{"rules/any/code.md", "rules/any/tests.md", "rules/any/reuse.md", "rules/go/tests.md", "rules/go/code.md"}},
		{[]string{"lib/shop/orders.ex"}, []string{"rules/any/code.md", "rules/any/reuse.md", "rules/elixir/style.md", "rules/elixir/idioms.md", "rules/elixir/errors.md", "rules/elixir/config.md", "rules/elixir/otp.md", "rules/phoenix/ecto.md", "rules/phoenix/contexts.md", "rules/phoenix/suite-speed.md"}},
		{[]string{"test/orders_live_test.exs"}, []string{"rules/any/code.md", "rules/any/tests.md", "rules/any/reuse.md", "rules/elixir/style.md", "rules/elixir/idioms.md", "rules/elixir/errors.md", "rules/elixir/exunit.md", "rules/elixir/exunit-stubs.md", "rules/phoenix/sandbox.md", "rules/phoenix/sandbox-setup.md", "rules/phoenix/liveview-tests.md", "rules/phoenix/suite-speed.md", "rules/cucumber/step-files.md", "rules/postgresql/roles.md"}},
	} {
		var want bytes.Buffer
		for _, p := range tc.paths {
			data, err := os.ReadFile(p)
			if err != nil {
				t.Fatal(err)
			}
			want.Write(data)
		}
		var out, stderr bytes.Buffer
		code := run(append([]string{"rules"}, tc.files...), &out, &stderr)
		if code != 0 || stderr.Len() != 0 || !bytes.Equal(out.Bytes(), want.Bytes()) {
			t.Fatalf("files=%v code=%d stderr=%q got %q want %q", tc.files, code, stderr.String(), out.String(), want.String())
		}
	}
}

func TestRulesSymlinkRepository(t *testing.T) {
	for _, files := range []map[string]string{{"go.mod": ""}, {"cli/go.mod": ""}} {
		root := fixture(t, files)
		link := filepath.Join(t.TempDir(), "repository")
		if err := os.Symlink(root, link); err != nil {
			t.Fatal(err)
		}
		for _, phase := range []string{"build", "review", "doctor"} {
			direct := rulesRun(t, root, "--phase", phase)
			throughLink := rulesRun(t, link, "--phase", phase)
			if len(direct) == 0 || !reflect.DeepEqual(direct, throughLink) {
				t.Fatalf("files=%v phase=%s: symlink answer differs from repository", files, phase)
			}
		}
	}
}

func TestRulesAstro(t *testing.T) {
	for _, tc := range []struct {
		name  string
		files map[string]string
		want  map[string]bool
	}{
		{"dependencies", map[string]string{"package.json": `{"dependencies":{"astro":"^7.0.0"}}`}, map[string]bool{"astro": true, "any": true}},
		{"devDependencies", map[string]string{"package.json": `{"devDependencies":{"astro":""}}`}, map[string]bool{"astro": true, "any": true}},
		{"mjs config", map[string]string{"package.json": "{}", "astro.config.mjs": ""}, map[string]bool{"astro": true, "any": true}},
		{"ts config", map[string]string{"package.json": "{}", "astro.config.ts": ""}, map[string]bool{"astro": true, "any": true}},
		{"js config", map[string]string{"package.json": "{}", "astro.config.js": ""}, map[string]bool{"astro": true, "any": true}},
		{"cjs config without package.json", map[string]string{"astro.config.cjs": ""}, map[string]bool{"astro": true, "any": true}},
		{"invalid package.json", map[string]string{"package.json": "{"}, map[string]bool{"static-site": true, "any": true}},
		{"nested astro", map[string]string{"package.json": "{}", "web/package.json": `{"dependencies":{"astro":"7"}}`, "web/astro.config.mjs": ""}, map[string]bool{"static-site": true, "any": true}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, err := detectStacks(fixture(t, tc.files))
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tc.want) {
				t.Fatalf("got %v want %v", got, tc.want)
			}
		})
	}
}

func TestRulesIOSDetection(t *testing.T) {
	const recipePrefix = "Recipe build-and-install-on-device-over-ssh:"
	dir := t.TempDir()
	sshTask := filepath.Join(dir, "ssh.txt")
	if err := os.WriteFile(sshTask, []byte("Build and install the iOS app on a phone over SSH.\n"), 0600); err != nil {
		t.Fatal(err)
	}
	unrelatedTask := filepath.Join(dir, "unrelated.txt")
	if err := os.WriteFile(unrelatedTask, []byte("Adjust CSS padding on the landing page.\n"), 0600); err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		name      string
		files     map[string]string
		phase     string
		task      string
		wantRec   bool
		wantEmpty bool
	}{
		{"project.yml with targets build", map[string]string{"project.yml": "name: Demo\ntargets:\n  Demo:\n    type: application\n"}, "build", sshTask, true, false},
		{"project.yml with targets review", map[string]string{"project.yml": "name: Demo\ntargets:\n  Demo:\n    type: application\n"}, "review", sshTask, false, false},
		{"project.yml with targets unrelated", map[string]string{"project.yml": "name: Demo\ntargets:\n  Demo:\n    type: application\n"}, "build", unrelatedTask, false, false},
		{"project.pbxproj build", map[string]string{"Demo.xcodeproj/project.pbxproj": "// !$*UTF8*$!\n"}, "build", sshTask, true, false},
		{"project.yml without targets", map[string]string{"project.yml": "name: Demo\noptions:\n  bundleIdPrefix: com.example\n"}, "build", sshTask, false, true},
		{"go.mod only", map[string]string{"go.mod": "module example.com/demo\n"}, "build", sshTask, false, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, tc.files)
			lines := rulesRun(t, root, "--phase", tc.phase, "--task", tc.task)
			if tc.wantEmpty {
				if len(lines) != 0 {
					t.Fatalf("got %v, want empty output", lines)
				}
				return
			}
			gotRec := false
			for _, line := range lines {
				if strings.HasPrefix(line, recipePrefix) {
					gotRec = true
					break
				}
			}
			if gotRec != tc.wantRec {
				t.Fatalf("got recipe=%t, want %t; lines=%v", gotRec, tc.wantRec, lines)
			}
		})
	}
}

func rulesRefused(t *testing.T, root, named string, cause error) {
	t.Helper()
	for _, phase := range []string{"build", "review", "doctor"} {
		var out, stderr bytes.Buffer
		code := run([]string{"rules", root, "--phase", phase}, &out, &stderr)
		want := named + ": " + cause.Error() + "\n"
		if code != 2 || out.Len() != 0 || stderr.String() != want {
			t.Fatalf("phase=%s got code=%d stdout=%q stderr=%q want code=2 stderr=%q", phase, code, out.String(), stderr.String(), want)
		}
	}
}

// lock removes all permissions from path, and skips the test when it can still be opened.
func lock(t *testing.T, path string) {
	t.Helper()
	info, err := os.Stat(path)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.Chmod(path, 0); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := os.Chmod(path, info.Mode()); err != nil {
			t.Error(err)
		}
	})
	if file, err := os.Open(path); err == nil {
		file.Close()
		t.Skip("this user can open files and folders without read permission")
	}
}

func symlink(t *testing.T, target string) string {
	t.Helper()
	link := filepath.Join(t.TempDir(), "link")
	if err := os.Symlink(target, link); err != nil {
		t.Fatal(err)
	}
	return link
}

func TestRulesRefusesMissingAndFile(t *testing.T) {
	root := fixture(t, map[string]string{"mix.exs": ""})
	for _, tc := range []struct {
		name, path string
		cause      error
	}{
		{"missing", filepath.Join(root, "missing", "x"), syscall.ENOENT},
		{"missing before dot dot", root + "/missing/..", syscall.ENOENT},
		{"empty path", "", syscall.ENOENT},
		{"regular file", filepath.Join(root, "mix.exs"), syscall.ENOTDIR},
		{"regular file with slash", filepath.Join(root, "mix.exs") + "/", syscall.ENOTDIR},
	} {
		t.Run(tc.name, func(t *testing.T) {
			rulesRefused(t, tc.path, tc.path, tc.cause)
		})
	}
}

func TestRulesRefusesUnreadable(t *testing.T) {
	for _, tc := range []struct{ name, file, locked string }{
		{"given folder", "go.mod", "."},
		{"go.mod", "cli/go.mod", "cli/go.mod"},
		{"mix.exs", "mix.exs", "mix.exs"},
		{"package.json", "package.json", "package.json"},
		{"nested package.json", "web/package.json", "web/package.json"},
		{"project.yml", "project.yml", "project.yml"},
		{"project.pbxproj", "Demo.xcodeproj/project.pbxproj", "Demo.xcodeproj/project.pbxproj"},
		{"cucumber-tools.sh", "scripts/cucumber-tools.sh", "scripts/cucumber-tools.sh"},
		{"check-cucumber.js", "scripts/check-cucumber.js", "scripts/check-cucumber.js"},
		{"subfolder", "lib/private/a.txt", "lib/private"},
		{"skipped name without its marker", "deps/a.txt", "deps"},
		{"given folder with a skipped name", "deps/a.txt", "."},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, map[string]string{tc.file: ""})
			if tc.name == "given folder with a skipped name" {
				root = filepath.Join(root, "deps")
			}
			link := symlink(t, root)
			lock(t, filepath.Join(root, tc.locked))
			for _, given := range []string{root, link} {
				rulesRefused(t, given, filepath.Join(given, tc.locked), syscall.EACCES)
			}
		})
	}
}

func TestRulesRefusesUnreadableRootPackageLink(t *testing.T) {
	for _, tc := range []struct{ name, target, locked string }{
		{"file", "package.json", "package.json"},
		{"file in a locked folder", "private/package.json", "private"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			outside := fixture(t, map[string]string{tc.target: "{}"})
			root := t.TempDir()
			manifest := filepath.Join(root, "package.json")
			if err := os.Symlink(filepath.Join(outside, tc.target), manifest); err != nil {
				t.Fatal(err)
			}
			if len(rulesRun(t, root, "--phase", "build")) == 0 {
				t.Fatal("got empty answer want static site rules")
			}
			lock(t, filepath.Join(outside, tc.locked))
			rulesRefused(t, root, manifest, syscall.EACCES)
		})
	}
}

func TestRulesIgnoresUnreadableSkippedFolders(t *testing.T) {
	root := fixture(t, map[string]string{"mix.exs": "", "web/package.json": "{}"})
	want := rulesRun(t, root, "--phase", "build")
	for _, name := range []string{"_build", "deps", ".git", ".kogen/local", "web/node_modules"} {
		path := filepath.Join(root, name)
		if err := os.MkdirAll(path, 0755); err != nil {
			t.Fatal(err)
		}
		lock(t, path)
	}
	if got := rulesRun(t, root, "--phase", "build"); !reflect.DeepEqual(got, want) {
		t.Fatalf("got %v want %v", got, want)
	}
}

func TestRulesInvalidGoMod(t *testing.T) {
	for _, tc := range []struct {
		name, content string
	}{
		{"syntax error", "module example.com/app\nrequire (\n\tgithub.com/lib/pq\n"},
		{"parenthesized module", "module ( github.com/KogenWorks/kogen-doctor )\n"},
		{"backtick module", "module `github.com/KogenWorks/kogen-doctor`\n"},
		{"utf8 bom", "\xef\xbb\xbfmodule example.com/app\n"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, map[string]string{"go.mod": tc.content})
			for _, phase := range []string{"build", "review", "doctor"} {
				var out, stderr bytes.Buffer
				code := run([]string{"rules", root, "--phase", phase}, &out, &stderr)
				if code != 2 || out.Len() != 0 || !strings.Contains(stderr.String(), "go.mod") {
					t.Fatalf("phase=%s got code=%d stdout=%q stderr=%q want code=2 empty stdout stderr naming go.mod", phase, code, out.String(), stderr.String())
				}
			}
		})
	}
}
