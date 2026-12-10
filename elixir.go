package main

import (
	"regexp"
	"strings"
)

func checkExUnit(path, source string, listed bool) []finding {
	if listed {
		return nil
	}
	useCase := regexp.MustCompile(`^\s*use\s+([A-Za-z_][A-Za-z0-9_.]*)\b(.*)$`)
	asyncOption := regexp.MustCompile(`\basync:\s*([^,#\n]+)`)
	lines := strings.Split(source, "\n")
	var findings []finding
	for i := 0; i < len(lines); i++ {
		match := useCase.FindStringSubmatch(lines[i])
		if match == nil || !strings.HasSuffix(match[1], "Case") {
			continue
		}
		start := i
		options := match[2]
		for strings.HasSuffix(strings.TrimSpace(lines[i]), ",") && i+1 < len(lines) {
			i++
			options += " " + lines[i]
		}
		option := asyncOption.FindStringSubmatch(strings.SplitN(options, "#", 2)[0])
		if option == nil || strings.TrimSpace(option[1]) != "true" {
			findings = append(findings, finding{"exunit-serial-without-reason", path, start + 1, "serial test module has no listed reason"})
		}
	}
	return findings
}

func checkElixirEnv(path, source string) []finding {
	// Strings and comments are tokens too, so their do/end text cannot alter scope.
	tokens := regexp.MustCompile(`"""[\s\S]*?"""|'''[\s\S]*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*|\bdefmodule\s+([A-Za-z_][A-Za-z0-9_.]*)|\b(do|fn|end)\b(:?)`)
	type scope struct{ module string }
	var stack []scope
	pending := ""
	var findings []finding
	offset := 0
	matches := tokens.FindAllStringSubmatchIndex(source, -1)
	next := 0
	for lineNo, line := range strings.Split(source, "\n") {
		// Process scope tokens before each call (and the rest of the line after it).
		call := strings.Index(line, "System.get_env")
		mix := strings.Index(line, "Mix.env")
		if call < 0 || (mix >= 0 && mix < call) {
			call = mix
		}
		process := func(limit int) {
			for next < len(matches) && matches[next][0] < limit {
				m := matches[next]
				next++
				if m[2] >= 0 {
					pending = source[m[2]:m[3]]
					continue
				}
				if m[4] < 0 {
					continue
				}
				word := source[m[4]:m[5]]
				if word == "end" {
					if len(stack) > 0 {
						stack = stack[:len(stack)-1]
					}
				} else if source[m[6]:m[7]] != ":" {
					stack = append(stack, scope{pending})
					pending = ""
				} else {
					pending = ""
				}
			}
		}
		if call >= 0 {
			process(offset + call)
			module := ""
			for i := len(stack) - 1; i >= 0; i-- {
				if stack[i].module != "" {
					module = stack[i].module
					break
				}
			}
			if !strings.HasSuffix(module, "Config") && !strings.HasSuffix(module, "Release") {
				findings = append(findings, finding{"elixir-env-in-lib", path, lineNo + 1, "environment access outside a Config or Release module"})
			}
		}
		process(offset + len(line) + 1)
		offset += len(line) + 1
	}
	return findings
}
