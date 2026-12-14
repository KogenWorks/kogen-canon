package main

import (
	"regexp"
	"strings"
)

func bracketBalance(text string) int {
	balance := 0
	for _, c := range text {
		switch c {
		case '[', '(', '{':
			balance++
		case ']', ')', '}':
			balance--
		}
	}
	return balance
}

func checkExUnit(path, source string, listed bool) []finding {
	if listed {
		return nil
	}
	useCase := regexp.MustCompile(`^\s*use\s+([A-Za-z_][A-Za-z0-9_.]*)\b(.*)$`)
	asyncOption := regexp.MustCompile(`\basync:\s*([^,#\n]+)`)
	bracketedAsync := regexp.MustCompile(`^async:[ \t]*true$`)
	lines := strings.Split(codeOnly(source), "\n")
	var findings []finding
	for i := 0; i < len(lines); i++ {
		match := useCase.FindStringSubmatch(lines[i])
		if match == nil || !strings.HasSuffix(match[1], "Case") {
			continue
		}
		start := i
		options := match[2]
		for (bracketBalance(options) > 0 || strings.HasSuffix(strings.TrimSpace(lines[i]), ",")) && i+1 < len(lines) {
			i++
			options += " " + lines[i]
		}
		options = strings.SplitN(options, "#", 2)[0]
		trimmed := strings.TrimSpace(options)
		async := false
		if strings.HasPrefix(trimmed, ",") && strings.HasPrefix(strings.TrimSpace(trimmed[1:]), "[") && strings.HasSuffix(trimmed, "]") {
			list := strings.TrimSpace(trimmed[1:])[1:]
			depth, entry := 0, 0
			isAsync := func(value string) bool {
				value = strings.TrimSpace(value)
				return bracketedAsync.MatchString(value)
			}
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
							async = async || isAsync(list[entry:j])
						}
						break listEntries
					}
					depth--
				case '}', ')':
					depth--
				case ',':
					if depth == 0 {
						async = async || isAsync(list[entry:j])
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

func envCodeOnly(source string) string {
	masked := []byte(source)
	var code func(int, bool) int
	code = func(i int, interpolation bool) int {
		depth := 0
		for i < len(source) {
			if (source[i] == '"' || source[i] == '\'' || source[i] == '#') && !quoteCharacter(source, i) {
				if loc := quotedOrComment.FindStringIndex(source[i:]); loc != nil && loc[0] == 0 {
					blankBytes(masked, i, i+loc[1])
					i += loc[1]
					continue
				}
			}
			if interpolation {
				if source[i] == '{' {
					depth++
				} else if source[i] == '}' {
					if depth == 0 {
						blankBytes(masked, i, i+1)
						return i + 1
					}
					depth--
				}
			}
			if source[i] != '~' || i+2 >= len(source) || !strings.ContainsRune("rRsS", rune(source[i+1])) || !strings.ContainsRune("/|([{<\"'", rune(source[i+2])) || ((source[i+2] == '"' || source[i+2] == '\'') && i+4 < len(source) && source[i+3] == source[i+2] && source[i+4] == source[i+2]) {
				i++
				continue
			}
			open := source[i+2]
			delim := open
			switch open {
			case '(':
				delim = ')'
			case '[':
				delim = ']'
			case '{':
				delim = '}'
			case '<':
				delim = '>'
			}
			interpolate := source[i+1] == 'r' || source[i+1] == 's'
			blankBytes(masked, i, i+3)
			i += 3
			nesting := 0
			for i < len(source) {
				if interpolate && source[i] == '\\' && i+1 < len(source) {
					blankBytes(masked, i, i+2)
					i += 2
					continue
				}
				if source[i] == delim {
					blankBytes(masked, i, i+1)
					i++
					if nesting == 0 {
						break
					}
					nesting--
					continue
				}
				if interpolate && source[i] == '#' && i+1 < len(source) && source[i+1] == '{' {
					blankBytes(masked, i, i+2)
					i = code(i+2, true)
					continue
				}
				if open != delim && source[i] == open {
					nesting++
				}
				blankBytes(masked, i, i+1)
				i++
			}
		}
		return i
	}
	code(0, false)
	return string(masked)
}

func checkElixirEnv(path, source string) []finding {
	source = envCodeOnly(source)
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
		fetch := strings.Index(line, "System.fetch_env")
		if call < 0 || (fetch >= 0 && fetch < call) {
			call = fetch
		}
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
