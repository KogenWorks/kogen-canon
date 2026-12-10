package main

import (
	"fmt"
	"io"
	"os"
)

func main() { os.Exit(run(os.Args[1:], os.Stdout, os.Stderr)) }

func run(args []string, out, errOut io.Writer) int {
	if len(args) > 0 && args[0] == "rules" {
		return runRules(args[1:], out, errOut)
	}
	if len(args) != 2 || args[0] != "check" {
		fmt.Fprintln(errOut, "usage: kogen-canon check <repo-dir>")
		return 2
	}
	findings, checks, err := checkRepository(args[1])
	if err != nil {
		fmt.Fprintln(errOut, err)
		return 2
	}
	counts := make(map[string]int)
	for _, f := range findings {
		fmt.Fprintf(out, "%s %s:%d %s\n", f.check, f.file, f.line, f.reason)
		counts[f.check]++
	}
	for _, check := range checks {
		fmt.Fprintf(out, "%s: %d\n", check, counts[check])
	}
	if len(findings) > 0 {
		return 1
	}
	return 0
}
