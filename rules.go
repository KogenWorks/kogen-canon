package main

import (
	"embed"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"syscall"

	"golang.org/x/mod/modfile"
	"golang.org/x/mod/module"
)

//go:embed rules recipes INDEX.tsv
var canon embed.FS

const rulesUsage = "usage: kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]"

// stackOrder is the order in which stacks are ranked.
var stackOrder = []string{"go", "phoenix", "elixir", "static-site", "astro", "ecto", "postgresql", "cucumber", "ios", "any"}

func matchGlob(pattern, name string) bool {
	if !strings.Contains(pattern, "/") {
		ok, _ := path.Match(pattern, path.Base(name))
		return ok
	}
	var match func([]string, []string) bool
	match = func(p, n []string) bool {
		if len(p) == 0 {
			return len(n) == 0
		}
		if p[0] == "**" {
			return match(p[1:], n) || (len(n) > 0 && match(p, n[1:]))
		}
		if len(n) == 0 {
			return false
		}
		ok, _ := path.Match(p[0], n[0])
		return ok && match(p[1:], n[1:])
	}
	return match(strings.Split(pattern, "/"), strings.Split(name, "/"))
}

func runRules(args []string, out, errOut io.Writer) int {
	if len(args) > 0 {
		files := true
		for _, arg := range args {
			if strings.HasPrefix(arg, "--") {
				files = false
				break
			}
		}
		if files {
			index, _ := canon.ReadFile("INDEX.tsv")
			for _, row := range strings.Split(strings.TrimSpace(string(index)), "\n")[1:] {
				fields := strings.Split(row, "\t")
				if fields[5] != "rules" {
					continue
				}
				found := false
				for _, glob := range strings.Split(fields[2], ",") {
					for _, file := range args {
						if matchGlob(glob, file) {
							found = true
							break
						}
					}
					if found {
						break
					}
				}
				if found {
					text, _ := canon.ReadFile(fields[0])
					out.Write(text)
				}
			}
			return 0
		}
	}
	var root, phase, task string
	var haveRoot, haveTask bool
	for i := 0; i < len(args); i++ {
		switch args[i] {
		case "--phase", "--task":
			option := args[i]
			if i+1 == len(args) || strings.HasPrefix(args[i+1], "--") {
				fmt.Fprintln(errOut, rulesUsage)
				return 2
			}
			i++
			if option == "--phase" {
				phase = args[i]
			} else {
				task, haveTask = args[i], true
			}
		default:
			if haveRoot || strings.HasPrefix(args[i], "--") {
				fmt.Fprintln(errOut, rulesUsage)
				return 2
			}
			root, haveRoot = args[i], true
		}
	}
	if !haveRoot || (phase != "build" && phase != "review" && phase != "doctor") {
		fmt.Fprintln(errOut, rulesUsage)
		return 2
	}
	var taskText string
	if haveTask {
		data, err := os.ReadFile(task)
		if err != nil {
			fmt.Fprintln(errOut, err)
			return 2
		}
		taskText = strings.ToLower(string(data))
	}
	stacks, err := detectStacks(root)
	if err != nil {
		fmt.Fprintln(errOut, err)
		return 2
	}
	entries := canonEntries(stacks, phase)
	matches := func(e entry) bool {
		for _, word := range e.triggers {
			if word != "" && strings.Contains(taskText, strings.ToLower(word)) {
				return true
			}
		}
		return false
	}
	group := func(e entry) int {
		switch {
		case matches(e):
			return 0
		case e.curated:
			return 1
		}
		return 2
	}
	sort.SliceStable(entries, func(i, j int) bool {
		a, b := entries[i], entries[j]
		if ga, gb := group(a), group(b); ga != gb {
			return ga < gb
		}
		if a.stack != b.stack {
			return a.stack < b.stack
		}
		if a.recipe != b.recipe {
			return !a.recipe
		}
		if a.curated != b.curated {
			return a.curated
		}
		return a.seq < b.seq
	})
	checks := checkLines(stacks)
	var build, review []string
	for _, e := range entries {
		if phase == "build" && haveTask && e.recipe && !matches(e) {
			continue
		}
		build = append(build, e.build)
		if e.review != "" {
			review = append(review, e.review)
		}
	}
	if phase != "review" {
		for _, line := range build {
			fmt.Fprintln(out, line)
		}
	}
	if phase != "build" {
		for _, line := range review {
			fmt.Fprintln(out, line)
		}
	}
	for _, line := range checks {
		fmt.Fprintln(out, line)
	}
	return 0
}

// entry is one rule or recipe of the canon.
type entry struct {
	build, review string // review is empty for a recipe
	triggers      []string
	curated       bool
	stack         int
	recipe        bool
	seq           int
}

// detectStacks returns the stacks of the repository at root; any joins when another stack is found.
// It fails when the folder, or a file or folder below it that decides the stacks, cannot be read.
func detectStacks(root string) (map[string]bool, error) {
	// The trailing "/." makes a file, or a folder that cannot be entered, fail.
	if _, err := os.Stat(root + "/."); err != nil {
		return nil, unreadable(root, err)
	}
	// The walk may skip the given folder itself, so open it here.
	dir, err := os.Open(root)
	if err != nil {
		return nil, unreadable(root, err)
	}
	dir.Close()
	walkRoot, err := filepath.EvalSymlinks(filepath.Clean(root))
	if err != nil {
		return nil, unreadable(root, err)
	}
	stacks := map[string]bool{}
	err = filepath.WalkDir(walkRoot, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if entry.IsDir() {
			skip, err := skipScanDirectory(walkRoot, path, entry)
			if err != nil {
				return err
			}
			if skip {
				return filepath.SkipDir
			}
		}
		if !entry.Type().IsRegular() {
			return nil
		}
		switch entry.Name() {
		case "go.mod", "mix.exs", "package.json", "project.yml", "project.pbxproj":
		case "cucumber-tools.sh", "check-cucumber.js":
			if filepath.Base(filepath.Dir(path)) != "scripts" {
				return nil
			}
		default:
			return nil
		}
		data, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		if entry.Name() == "go.mod" {
			displayPath := path
			if rel, relErr := filepath.Rel(walkRoot, path); relErr == nil && rel != "." {
				displayPath = filepath.Join(root, rel)
			}
			return detectGoMod(displayPath, data, stacks)
		}
		detectTools(entry.Name(), data, stacks)
		switch entry.Name() {
		case "mix.exs":
			stacks["elixir"] = true
			for _, line := range strings.Split(string(data), "\n") {
				code, _, _ := strings.Cut(line, "#")
				for _, dep := range mixDep.FindAllStringSubmatch(code, -1) {
					switch dep[1] {
					case "ecto", "ecto_sql", "phoenix_ecto":
						stacks["ecto"] = true
					case "postgrex":
						stacks["postgresql"] = true
					}
				}
			}
			if strings.Contains(string(data), "{:phoenix,") {
				stacks["phoenix"] = true
			}
		case "project.yml":
			for _, line := range strings.Split(string(data), "\n") {
				if strings.HasPrefix(line, "targets:") {
					stacks["ios"] = true
					break
				}
			}
		case "project.pbxproj":
			stacks["ios"] = true
		}
		return nil
	})
	if err != nil {
		var pathErr *fs.PathError
		if errors.As(err, &pathErr) {
			name := root
			if rel, relErr := filepath.Rel(walkRoot, pathErr.Path); relErr == nil && rel != "." {
				name = filepath.Join(root, rel)
			}
			return nil, unreadable(name, err)
		}
		return nil, err
	}
	if err := detectRootSite(root, stacks); err != nil {
		return nil, err
	}
	if len(stacks) > 0 {
		stacks["any"] = true
	}
	return stacks, nil
}

// detectRootSite adds astro or static-site from the files at the root alone.
func detectRootSite(root string, stacks map[string]bool) error {
	// A package.json at the root counts even as a symbolic link, which the walk ignores.
	manifest := filepath.Join(root, "package.json")
	var data []byte
	info, err := os.Stat(manifest)
	if err == nil {
		switch {
		case info.Mode().IsRegular():
			data, err = os.ReadFile(manifest)
		case info.IsDir():
			var dir *os.File
			if dir, err = os.Open(manifest); err == nil {
				dir.Close()
			}
		}
	}
	hasManifest := err == nil
	if err != nil && !errors.Is(err, fs.ErrNotExist) && !errors.Is(err, syscall.ENOTDIR) && !errors.Is(err, syscall.ELOOP) {
		return unreadable(manifest, err)
	}
	astro := listsAstro(data)
	for _, name := range []string{"astro.config.mjs", "astro.config.ts", "astro.config.js", "astro.config.cjs"} {
		config := filepath.Join(root, name)
		// Lstat, so that a symbolic link does not count.
		info, err := os.Lstat(config)
		switch {
		case err == nil:
			astro = astro || info.Mode().IsRegular()
		case !errors.Is(err, fs.ErrNotExist):
			return unreadable(config, err)
		}
	}
	switch {
	case astro:
		stacks["astro"] = true
	case hasManifest:
		stacks["static-site"] = true
	}
	return nil
}

// listsAstro reports whether a package.json depends on astro, at any version.
func listsAstro(manifest []byte) bool {
	var pkg struct{ Dependencies, DevDependencies map[string]json.RawMessage }
	if json.Unmarshal(manifest, &pkg) != nil {
		return false
	}
	_, dependency := pkg.Dependencies["astro"]
	_, devDependency := pkg.DevDependencies["astro"]
	return dependency || devDependency
}

// unreadable names what could not be read and the operating system's cause.
func unreadable(name string, err error) error {
	var pathErr *fs.PathError
	if errors.As(err, &pathErr) {
		err = pathErr.Err
	}
	return fmt.Errorf("%s: %w", name, err)
}

// canonEntries lists the rules and recipes of the given stacks in INDEX.tsv order.
// Review answers carry rules only.
func canonEntries(stacks map[string]bool, phase string) []entry {
	type curatedRule struct {
		triggers []string
		breach   string
		order    int
	}
	curated := map[string]curatedRule{}
	phases, _ := canon.ReadFile("rules/phases.tsv")
	for i, row := range strings.Split(strings.TrimSpace(string(phases)), "\n") {
		fields := strings.Split(row, "\t")
		curated[fields[1]] = curatedRule{strings.Split(fields[2], ","), fields[3], i}
	}
	position := map[string]int{}
	for i, name := range stackOrder {
		position[name] = i
	}
	index, _ := canon.ReadFile("INDEX.tsv")
	var entries []entry
	seq := 0
	for _, row := range strings.Split(strings.TrimSpace(string(index)), "\n")[1:] {
		fields := strings.Split(row, "\t")
		path, stack, keywords, kind := fields[0], fields[1], strings.Split(fields[3], ","), fields[5]
		if !stacks[stack] || (kind != "rules" && kind != "recipes") || (kind == "recipes" && phase == "review") {
			continue
		}
		text, err := canon.ReadFile(path)
		if err != nil {
			continue
		}
		if kind == "recipes" {
			name := strings.TrimSuffix(filepath.Base(path), ".md")
			body := strings.Join(strings.Fields(string(text)), " ")
			entries = append(entries, entry{build: "Recipe " + name + ": " + body, triggers: keywords, stack: position[stack], recipe: true, seq: seq})
			seq++
			continue
		}
		for _, line := range strings.Split(string(text), "\n") {
			if !strings.HasPrefix(line, "- ") {
				continue
			}
			line = strings.TrimPrefix(line, "- ")
			line, _, _ = strings.Cut(line, " Check: ")
			id, _, _ := strings.Cut(line, ".")
			e := entry{build: line, review: "Breach: " + line, triggers: keywords, stack: position[stack], seq: seq}
			seq++
			if c, ok := curated[id]; ok {
				e.review = "Breach: " + id + ". " + c.breach
				e.triggers = c.triggers
				e.curated = true
				e.seq = c.order
			}
			entries = append(entries, e)
		}
	}
	return entries
}

// checkLines lists the coded checks of the detected stacks, most real problems first.
func checkLines(stacks map[string]bool) []string {
	data, _ := canon.ReadFile("rules/checks.tsv")
	type check struct {
		id   string
		real int
	}
	var checks []check
	for _, row := range strings.Split(strings.TrimSpace(string(data)), "\n")[1:] {
		fields := strings.Split(row, "\t")
		if !stacks[fields[0]] {
			continue
		}
		real, _ := strconv.Atoi(fields[2])
		checks = append(checks, check{fields[1], real})
	}
	sort.SliceStable(checks, func(i, j int) bool { return checks[i].real > checks[j].real })
	var lines []string
	for _, c := range checks {
		lines = append(lines, fmt.Sprintf("Check: %s (%d real problems)", c.id, c.real))
	}
	return lines
}

var mixDep = regexp.MustCompile(`\{\s*:(ecto|ecto_sql|phoenix_ecto|postgrex)\s*,`)

func detectGoMod(filename string, data []byte, stacks map[string]bool) error {
	file, err := modfile.Parse(filename, data, nil)
	if err != nil {
		return err
	}
	stacks["go"] = true
	for _, req := range file.Require {
		if req.Mod.Path == "github.com/cucumber/godog" {
			stacks["cucumber"] = true
		} else if isGoPostgresDep(req.Mod.Path) {
			stacks["postgresql"] = true
		}
	}
	return nil
}

func isGoPostgresDep(modPath string) bool {
	if modPath == "github.com/lib/pq" {
		return true
	}
	prefix, _, ok := module.SplitPathVersion(modPath)
	return ok && prefix == "github.com/jackc/pgx"
}

// Tool dependencies are independent of the application's language.
func detectTools(name string, data []byte, stacks map[string]bool) {
	switch name {
	case "package.json":
		var pkg struct{ Dependencies, DevDependencies map[string]string }
		if json.Unmarshal(data, &pkg) != nil {
			return
		}
		for _, deps := range []map[string]string{pkg.Dependencies, pkg.DevDependencies} {
			if deps["@cucumber/cucumber"] != "" {
				stacks["cucumber"] = true
			}
			if deps["pg"] != "" || deps["postgres"] != "" {
				stacks["postgresql"] = true
			}
		}
	case "cucumber-tools.sh", "check-cucumber.js":
		if strings.Contains(string(data), "@cucumber/cucumber") {
			stacks["cucumber"] = true
		}
	}
}
