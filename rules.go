package main

import (
	"embed"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
)

//go:embed rules
var canon embed.FS

const rulesUsage = "usage: kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]"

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

	data, _ := canon.ReadFile("rules/phases.tsv")
	var build, review []string
	for _, stack := range []struct{ name, marker string }{{"go", "go.mod"}, {"elixir", "mix.exs"}} {
		if _, err := os.Stat(filepath.Join(root, stack.marker)); err != nil {
			continue
		}
		lines := make(map[string]string)
		paths, _ := fs.Glob(canon, "rules/"+stack.name+"/*.md")
		for _, path := range paths {
			text, _ := canon.ReadFile(path)
			for _, line := range strings.Split(string(text), "\n") {
				if strings.HasPrefix(line, "- ") {
					line = strings.TrimPrefix(line, "- ")
					line, _, _ = strings.Cut(line, " Check: ")
					id, _, _ := strings.Cut(line, ".")
					lines[id] = line
				}
			}
		}
		// Stable partition within each stack, shared by both wording blocks.
		for _, matched := range []bool{true, false} {
			for _, row := range strings.Split(strings.TrimSpace(string(data)), "\n") {
				fields := strings.Split(row, "\t")
				if fields[0] != stack.name {
					continue
				}
				match := false
				for _, trigger := range strings.Split(fields[2], ",") {
					if strings.Contains(taskText, strings.ToLower(trigger)) {
						match = true
					}
				}
				if match == matched {
					build = append(build, lines[fields[1]])
					review = append(review, "Breach: "+fields[1]+". "+fields[3])
				}
			}
		}
	}
	if phase == "build" || phase == "doctor" {
		for _, line := range build {
			fmt.Fprintln(out, line)
		}
	}
	if phase == "review" || phase == "doctor" {
		for _, line := range review {
			fmt.Fprintln(out, line)
		}
	}
	return 0
}
