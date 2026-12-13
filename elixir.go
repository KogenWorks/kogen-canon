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
	lines := strings.Split(codeOnly(source), "\n")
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
		options = strings.SplitN(options, "#", 2)[0]
		trimmed := strings.TrimSpace(options)
		async := false
		if strings.HasPrefix(trimmed, ",") && strings.HasPrefix(strings.TrimSpace(trimmed[1:]), "[") && strings.HasSuffix(trimmed, "]") {
			list := strings.TrimSpace(trimmed[1:])[1:]
			depth, entry := 0, 0
		listEntries:
			for j, c := range list {
				switch c {
				case '[', '{', '(':
					depth++
				case ']':
					if depth == 0 {
						if strings.TrimSpace(list[j+1:]) != "" {
							option := asyncOption.FindStringSubmatch(options)
							async = option != nil && strings.TrimSpace(option[1]) == "true"
						} else {
							async = async || strings.TrimSpace(list[entry:j]) == "async: true"
						}
						break listEntries
					}
					depth--
				case '}', ')':
					depth--
				case ',':
					if depth == 0 {
						async = async || strings.TrimSpace(list[entry:j]) == "async: true"
						entry = j + 1
					}
				}
			}
		} else {
			option := asyncOption.FindStringSubmatch(options)
			async = option != nil && strings.TrimSpace(option[1]) == "true"
		}
		if !async {
			findings = append(findings, finding{"exunit-serial-without-reason", path, start + 1, "serial test module has no listed reason"})
		}
	}
	return findings
}

func checkElixirEnv(path, source string) []finding {
	source = codeOnly(source)
	tokens := regexp.MustCompile(`\bdefmodule\s+([A-Za-z_][A-Za-z0-9_.]*)|\b(do|fn|end)\b(:?)`)
	type scope struct{ module string }
	var stack []scope
	pending := ""
	var findings []finding
	offset := 0
	matches := tokens.FindAllStringSubmatchIndex(source, -1)
	next := 0
	for lineNo, line := range strings.Split(source, "\n") {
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
				if m[4] > 0 && (source[m[4]-1] == ':' || source[m[4]-1] == '.') {
					continue
				}
				if source[m[6]:m[7]] == ":" {
					if word == "do" {
						pending = ""
					}
					continue
				}
				if word == "end" {
					if len(stack) > 0 {
						stack = stack[:len(stack)-1]
					}
				} else {
					stack = append(stack, scope{pending})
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
