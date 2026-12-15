package main

import (
	"regexp"
	"strings"
	"unicode"
	"unicode/utf8"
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
	asyncOption := regexp.MustCompile(`^async:[ \t]*true$`)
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
		options = strings.TrimSpace(options)
		async := false
		if strings.HasPrefix(options, ",") {
			options = strings.TrimSpace(options[1:])
			if strings.HasPrefix(options, "[") {
				depth := 0
				end := -1
				for j, c := range options {
					switch c {
					case '[', '{', '(':
						depth++
					case ']', '}', ')':
						depth--
					}
					if depth == 0 {
						end = j
						break
					}
				}
				if end == len(options)-1 {
					options = options[1:end]
				}
			}
			depth, entry := 0, 0
			for j, c := range options {
				switch c {
				case '[', '{', '(':
					depth++
				case ']', '}', ')':
					depth--
				case ',':
					if depth == 0 {
						async = async || asyncOption.MatchString(strings.TrimSpace(options[entry:j]))
						entry = j + 1
					}
				}
			}
			async = async || asyncOption.MatchString(strings.TrimSpace(options[entry:]))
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
			if source[i] == '#' && !quoteCharacter(source, i) {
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
			interpolate := true
			end := i
			if (source[i] != '"' && source[i] != '\'') || quoteCharacter(source, i) {
				if source[i] != '~' || i+2 >= len(source) || !((source[i+1] >= 'a' && source[i+1] <= 'z') || (source[i+1] >= 'A' && source[i+1] <= 'Z')) {
					i++
					continue
				}
				interpolate = source[i+1] >= 'a' && source[i+1] <= 'z'
				end = i + 2
				if !interpolate {
					for end < len(source) && ((source[end] >= 'A' && source[end] <= 'Z') || (source[end] >= '0' && source[end] <= '9')) {
						end++
					}
				}
				if end >= len(source) || !strings.ContainsRune("/|([{<\"'", rune(source[end])) {
					i++
					continue
				}
			}
			open := source[end]
			heredoc := (open == '"' || open == '\'') && end+2 < len(source) && source[end+1] == open && source[end+2] == open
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
			width := 1
			if heredoc {
				width = 3
			}
			blankBytes(masked, i, end+width)
			i = end + width
			for i < len(source) {
				if (interpolate || heredoc) && source[i] == '\\' && i+1 < len(source) {
					blankBytes(masked, i, i+2)
					i += 2
					continue
				}
				if source[i] == delim && (!heredoc || (i+2 < len(source) && source[i+1] == delim && source[i+2] == delim && strings.Trim(source[strings.LastIndex(source[:i], "\n")+1:i], " \t") == "")) {
					blankBytes(masked, i, i+width)
					i += width
					break
				}
				if interpolate && source[i] == '#' && i+1 < len(source) && source[i+1] == '{' {
					blankBytes(masked, i, i+2)
					i = code(i+2, true)
					continue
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
	tokens := regexp.MustCompile(`\bdefmodule\s+([A-Za-z_][A-Za-z0-9_.]*)|\b(do|fn|end)\b(:?)|([()\[\]{};,])`)
	calls := regexp.MustCompile(`(Elixir\.)?(System\.(get_env|fetch_env!?)|Mix\.env)`)
	identifier := func(r rune) bool {
		return r == '!' || r == '?' ||
			(!unicode.IsOneOf([]*unicode.RangeTable{unicode.Pattern_Syntax, unicode.Pattern_White_Space}, r) &&
				unicode.IsOneOf([]*unicode.RangeTable{unicode.L, unicode.Nl, unicode.Other_ID_Start, unicode.Mn, unicode.Mc, unicode.Nd, unicode.Pc, unicode.Other_ID_Continue}, r))
	}
	type scope struct{ module string }
	var stack []scope
	pending := ""
	var findings []finding
	offset := 0
	matches := tokens.FindAllStringSubmatchIndex(source, -1)
	next := 0
	for lineNo, line := range strings.Split(source, "\n") {
		type inlineScope struct {
			module          string
			depth, brackets int
		}
		var inline []inlineScope
		brackets := 0
		process := func(limit int) {
			for next < len(matches) && matches[next][0] < limit {
				m := matches[next]
				next++
				if m[2] >= 0 {
					pending = source[m[2]:m[3]]
					continue
				}
				if m[8] >= 0 {
					switch source[m[8]:m[9]] {
					case "(", "[", "{":
						brackets++
					case ")", "]", "}":
						for len(inline) > 0 && brackets <= inline[len(inline)-1].brackets {
							inline = inline[:len(inline)-1]
						}
						brackets--
					case ";", ",":
						for len(inline) > 0 && brackets == inline[len(inline)-1].brackets && len(stack) == inline[len(inline)-1].depth {
							inline = inline[:len(inline)-1]
						}
					}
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
						if pending != "" {
							inline = append(inline, inlineScope{pending, len(stack), brackets})
						}
						pending = ""
					}
					continue
				}
				if word == "end" {
					if len(stack) > 0 {
						stack = stack[:len(stack)-1]
						for len(inline) > 0 && len(stack) < inline[len(inline)-1].depth {
							inline = inline[:len(inline)-1]
						}
					}
				} else {
					stack = append(stack, scope{pending})
					pending = ""
				}
			}
		}
		for _, loc := range calls.FindAllStringIndex(line, -1) {
			before, _ := utf8.DecodeLastRuneInString(line[:loc[0]])
			after, _ := utf8.DecodeRuneInString(line[loc[1]:])
			if (loc[0] != 0 && (identifier(before) || before == '.')) || (loc[1] != len(line) && identifier(after)) {
				continue
			}
			process(offset + loc[0])
			module := ""
			inlineDepth := 0
			if len(inline) > 0 {
				module = inline[len(inline)-1].module
				inlineDepth = inline[len(inline)-1].depth
			}
			for i := len(stack) - 1; i >= 0; i-- {
				if len(inline) > 0 && i < inlineDepth {
					break
				}
				if stack[i].module != "" {
					module = stack[i].module
					break
				}
			}
			if !strings.HasSuffix(module, "Config") && !strings.HasSuffix(module, "Release") {
				findings = append(findings, finding{"elixir-env-in-lib", path, lineNo + 1, "environment access outside a Config or Release module"})
				break
			}
		}
		process(offset + len(line) + 1)
		offset += len(line) + 1
	}
	return findings
}
