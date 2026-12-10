package main

import (
	"embed"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
)

//go:embed rules recipes INDEX.tsv
var canon embed.FS

const rulesUsage = "usage: kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]"

// answerLimit is the most bytes the rules command prints.
const answerLimit = 1500

// stackOrder is the order in which stacks are ranked.
var stackOrder = []string{"go", "phoenix", "elixir", "static-site", "any"}

func runRules(args []string, out, errOut io.Writer) int {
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

	stacks := detectStacks(root)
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

	// Check lines are counted first; entries are then taken whole in
	// priority order until the first one that does not fit.
	checks := checkLines(stacks)
	size := 0
	for _, line := range checks {
		size += len(line) + 1
	}
	var build, review []string
	for _, e := range entries {
		cost := 0
		if phase != "review" {
			cost += len(e.build) + 1
		}
		if phase != "build" && e.review != "" {
			cost += len(e.review) + 1
		}
		if size+cost > answerLimit {
			break
		}
		size += cost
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
func detectStacks(root string) map[string]bool {
	stacks := map[string]bool{}
	if _, err := os.Stat(filepath.Join(root, "go.mod")); err == nil {
		stacks["go"] = true
	}
	if mix, err := os.ReadFile(filepath.Join(root, "mix.exs")); err == nil {
		stacks["elixir"] = true
		if strings.Contains(string(mix), "{:phoenix,") {
			stacks["phoenix"] = true
		}
	}
	if _, err := os.Stat(filepath.Join(root, "package.json")); err == nil {
		stacks["static-site"] = true
	}
	if len(stacks) > 0 {
		stacks["any"] = true
	}
	return stacks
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
