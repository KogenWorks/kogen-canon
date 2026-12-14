package main

import (
	"regexp"
	"strings"
)

var exTokens = regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*|\b(?:do|fn|end)\b:?`)
var dbCall = regexp.MustCompile(`(?i:\bstorage_up\b|\bCREATE\s+DATABASE\b)|"createdb"`)
var quotedOrComment = regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*`)

// Mask non-code while retaining offsets and SQL statements in string literals.
func dbSource(s string) string {
	b := []byte(s)
	for _, loc := range elixirTokens(quotedOrComment, s) {
		token := s[loc[0]:loc[1]]
		if token[0] != '#' && (token == `"createdb"` || regexp.MustCompile(`(?i)\bCREATE\s+DATABASE\b`).MatchString(token)) {
			continue
		}
		blankBytes(b, loc[0], loc[1])
	}
	return string(b)
}

var lifecycleWord = regexp.MustCompile(`(?i)\blifecycle\b`)
var testHead = regexp.MustCompile(`\btest\s+"([^"\n]*)"[^\n]*?\bdo\b`)
var setupHead = regexp.MustCompile(`(?m)^[ \t]*setup\b[^\n]*\bdo\b[ \t]*$`)
var describeHead = regexp.MustCompile(`\bdescribe\s+"([^"\n]*)"[^\n]*?\bdo\b`)
var defHead = regexp.MustCompile(`\bdefp?\s+([a-zA-Z_][\w!?]*)[^\n]*?\bdo\b`)
var discarded = regexp.MustCompile(`^\s*(?:(_[\w]*)|\{\s*:error\s*,\s*(_[\w]*)\s*\})\s*->\s*(.*)$`)
var numeric = regexp.MustCompile(`^[+-]?[0-9][0-9_]*(?:\.[0-9_]+)?\s*(?:#.*)?$`)
var envFallback = regexp.MustCompile(`(?s)System\.get_env\s*\(\s*"(?:\\.|[^"\\])*"\s*(?:,\s*"([^"]*)"\s*\)|\)\s*\|\|\s*"([^"]*)")`)

func blankBytes(b []byte, start, end int) {
	for i := start; i < end; i++ {
		if b[i] != '\n' {
			b[i] = ' '
		}
	}
}

// codeOnly keeps byte offsets intact while hiding comments and strings.
func codeOnly(s string) string {
	b := []byte(s)
	for _, loc := range elixirTokens(quotedOrComment, s) {
		blankBytes(b, loc[0], loc[1])
	}
	return string(b)
}

var moduleHead = regexp.MustCompile(`\bdefmodule\s+([A-Za-z_][\w.]*)\s+do\b`)

func enclosingModule(s string, at int) string {
	name := ""
	for _, m := range moduleHead.FindAllStringSubmatchIndex(codeOnly(s[:at]), -1) {
		if blockEnd(s, m[1]-2) > at {
			name = s[m[2]:m[3]]
		}
	}
	return name
}

// blockEnd finds the matching end, ignoring quoted strings and comments.
func blockEnd(s string, start int) int {
	depth := 0
	for _, loc := range elixirTokens(exTokens, s[start:]) {
		word := s[start+loc[0] : start+loc[1]]
		if start+loc[0] > 0 && (s[start+loc[0]-1] == ':' || s[start+loc[0]-1] == '.') {
			continue
		}
		switch word {
		case "do", "fn":
			depth++
		case "end":
			depth--
			if depth == 0 {
				return start + loc[1]
			}
		}
	}
	return len(s)
}

func createsDB(line, calls, module string, helpers map[string]bool) bool {
	if dbCall.MatchString(line) {
		return true
	}
	for name := range helpers {
		call := regexp.QuoteMeta(name)
		if module != "" && strings.HasPrefix(name, module+".") {
			call = `(?:` + regexp.QuoteMeta(module+".") + `)?` + regexp.QuoteMeta(strings.TrimPrefix(name, module+"."))
		}
		re := regexp.MustCompile(`\b` + call + `(?:\s*\(|\s+[a-zA-Z_"0-9])`)
		for _, loc := range re.FindAllStringIndex(calls, -1) {
			if loc[0] == 0 || (calls[loc[0]-1] != '.' && calls[loc[0]-1] != ':') {
				return true
			}
		}
	}
	return false
}

func dbCallSource(s string) string {
	masked := []byte(codeOnly(s))
	for _, loc := range elixirTokens(quotedOrComment, s) {
		if s[loc[0]] != '#' {
			masked[loc[0]] = '0'
		}
	}
	return string(masked)
}

func dbHelpers(files map[string]string) map[string]bool {
	type function struct{ name, module, body, calls string }
	var functions []function
	for _, s := range files {
		masked := codeOnly(s)
		for _, m := range defHead.FindAllStringSubmatchIndex(s, -1) {
			if masked[m[0]:m[0]+3] != "def" {
				continue
			}
			start := m[1] - 2
			end := blockEnd(s, start)
			if m[1] < len(s) && s[m[1]] == ':' {
				end = strings.IndexByte(s[m[1]:], '\n')
				if end < 0 {
					end = len(s)
				} else {
					end += m[1]
				}
			}
			name := s[m[2]:m[3]]
			module := enclosingModule(s, m[0])
			if module != "" {
				name = module + "." + name
			}
			functions = append(functions, function{name, module, dbSource(s[start:end]), dbCallSource(s[start:end])})
		}
	}
	helpers := map[string]bool{}
	for changed := true; changed; {
		changed = false
		for _, f := range functions {
			if !helpers[f.name] && createsDB(f.body, f.calls, f.module, helpers) {
				helpers[f.name] = true
				changed = true
			}
		}
	}
	return helpers
}

func checkPerTestDB(path, s string, helpers map[string]bool) []finding {
	var out []finding
	masked := codeOnly(s)
	var blocks [][2]int
	for _, m := range testHead.FindAllStringSubmatchIndex(s, -1) {
		if masked[m[0]:m[0]+4] == "test" && !lifecycleWord.MatchString(s[m[2]:m[3]]) {
			blocks = append(blocks, [2]int{m[0], m[1]})
		}
	}
	for _, m := range setupHead.FindAllStringIndex(masked, -1) {
		exempt := false
		for _, d := range describeHead.FindAllStringSubmatchIndex(s[:m[0]], -1) {
			if masked[d[0]:d[0]+8] == "describe" && lifecycleWord.MatchString(s[d[2]:d[3]]) && blockEnd(s, d[1]-2) > m[0] {
				exempt = true
			}
		}
		if !exempt {
			blocks = append(blocks, [2]int{m[0], m[1]})
		}
	}
	for _, m := range blocks {
		start := strings.LastIndex(masked[m[0]:m[1]], "do") + m[0]
		end := blockEnd(s, start)
		module := enclosingModule(s, m[0])
		body := s[m[1]:end]
		calls := strings.Split(dbCallSource(body), "\n")
		for i, line := range strings.Split(dbSource(body), "\n") {
			if createsDB(line, calls[i], module, helpers) {
				out = append(out, finding{"per-test-db", path, strings.Count(s[:m[1]], "\n") + i + 1, "test creates a database"})
			}
		}
	}
	return out
}

func checkSwallowed(path, s string) []finding {
	var out []finding
	masked := codeOnly(s)
	heredocs := []byte(s)
	for _, loc := range elixirTokens(quotedOrComment, s) {
		if strings.HasPrefix(s[loc[0]:loc[1]], `"""`) || strings.HasPrefix(s[loc[0]:loc[1]], `'''`) {
			blankBytes(heredocs, loc[0], loc[1])
		}
	}
	for _, m := range defHead.FindAllStringSubmatchIndex(s, -1) {
		if masked[m[0]:m[0]+3] != "def" {
			continue
		}
		if m[1] < len(s) && s[m[1]] == ':' {
			continue
		}
		name := s[m[2]:m[3]]
		if strings.HasSuffix(name, "?") || strings.HasPrefix(name, "cleanup") {
			continue
		}
		start := m[1] - 2
		end := blockEnd(s, start)
		body := string(heredocs[m[1]:end])
		rescueDepth := -1
		depth := 1
		lines := strings.Split(body, "\n")
		codeLines := strings.Split(masked[m[1]:end], "\n")
		for i, line := range lines {
			header := strings.TrimSpace(codeLines[i])
			if header == "rescue" {
				rescueDepth = depth
				continue
			}
			if (header == "else" || header == "after") && rescueDepth == depth {
				rescueDepth = -1
			}
			for _, loc := range elixirTokens(exTokens, codeLines[i]) {
				if loc[0] > 0 && (codeLines[i][loc[0]-1] == ':' || codeLines[i][loc[0]-1] == '.') {
					continue
				}
				switch codeLines[i][loc[0]:loc[1]] {
				case "do", "fn":
					depth++
				case "end":
					if rescueDepth == depth {
						rescueDepth = -1
					}
					depth--
				}
			}
			clause := discarded.FindStringSubmatch(line)
			if clause == nil || !discarded.MatchString(codeLines[i]) || (clause[1] != "" && rescueDepth < 0) {
				continue
			}
			value := strings.TrimSpace(clause[3])
			if value == "" && i+1 < len(lines) {
				value = strings.TrimSpace(lines[i+1])
			}
			if numeric.MatchString(value) {
				next := i + 1
				if strings.TrimSpace(clause[3]) == "" {
					next++
				}
				for next < len(lines) && strings.TrimSpace(lines[next]) == "" {
					next++
				}
				if next >= len(lines) || strings.TrimSpace(lines[next]) == "end" || strings.Contains(lines[next], "->") {
					continue
				}
			}
			out = append(out, finding{"swallowed-errors", path, strings.Count(s[:m[1]], "\n") + i + 1, "clause discards the failure cause"})
		}
	}
	return out
}

func checkHomeConfig(path, s string) []finding {
	var out []finding
	prod := regexp.MustCompile(`\bif\s+config_env\(\)\s*==\s*:prod\s+do\b`)
	for _, m := range prod.FindAllStringIndex(s, -1) {
		if codeOnly(s)[m[0]:m[0]+2] != "if" {
			continue
		}
		start := m[1] - 2
		end := blockEnd(s, start)
		depth := 1
		for _, loc := range elixirTokens(regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*|\b(?:do|fn|end|else)\b:?`), s[m[1]:end]) {
			if s[m[1]+loc[0]-1] == ':' || s[m[1]+loc[0]-1] == '.' {
				continue
			}
			token := s[m[1]+loc[0] : m[1]+loc[1]]
			switch token {
			case "do", "fn":
				depth++
			case "end":
				depth--
			case "else":
				if depth == 1 {
					end = m[1] + loc[0]
				}
			}
			if end == m[1]+loc[0] {
				break
			}
		}
		for _, f := range envFallback.FindAllStringSubmatchIndex(s[m[1]:end], -1) {
			if codeOnly(s)[m[1]+f[0]:m[1]+f[0]+len("System.get_env")] != "System.get_env" {
				continue
			}
			value := ""
			if f[2] >= 0 {
				value = s[m[1]+f[2] : m[1]+f[3]]
			}
			if f[4] >= 0 {
				value = s[m[1]+f[4] : m[1]+f[5]]
			}
			for _, bad := range []string{"localhost", "127.0.0.1", "example.com", "/home/", "~/"} {
				if strings.Contains(value, bad) {
					out = append(out, finding{"home-config-defaults", path, strings.Count(s[:m[1]+f[0]], "\n") + 1, "production environment fallback contains a home or example value"})
					break
				}
			}
		}
	}
	return out
}
