package main

import (
	"regexp"
	"strings"
)

var exTokens = regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*|\b(?:do|fn|end)\b:?`)
var dbCall = regexp.MustCompile(`(?i)\bstorage_up\b|\bCREATE\s+DATABASE\b`)
var quotedOrComment = regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*`)

// Mask non-code while retaining offsets and SQL statements in string literals.
func dbSource(s string) string {
	return quotedOrComment.ReplaceAllStringFunc(s, func(token string) string {
		if token[0] != '#' && regexp.MustCompile(`(?i)\bCREATE\s+DATABASE\b`).MatchString(token) {
			return token
		}
		return strings.Map(func(r rune) rune {
			if r == '\n' {
				return r
			}
			return ' '
		}, token)
	})
}

var lifecycleWord = regexp.MustCompile(`(?i)\blifecycle\b`)
var testHead = regexp.MustCompile(`\btest\s+"([^"\n]*)"[^\n]*?\bdo\b`)
var defHead = regexp.MustCompile(`\bdefp?\s+([a-zA-Z_][\w!?]*)[^\n]*?\bdo\b`)
var discarded = regexp.MustCompile(`^\s*(?:(_[\w]*)|\{\s*:error\s*,\s*(_[\w]*)\s*\})\s*->\s*(.*)$`)
var numeric = regexp.MustCompile(`^[+-]?[0-9][0-9_]*(?:\.[0-9_]+)?\s*(?:#.*)?$`)
var envFallback = regexp.MustCompile(`(?s)System\.get_env\s*\(\s*"(?:\\.|[^"\\])*"\s*(?:,\s*"([^"]*)"\s*\)|\)\s*\|\|\s*"([^"]*)")`)

// codeOnly keeps byte offsets intact while hiding comments and strings.
func codeOnly(s string) string {
	b := []byte(s)
	for _, loc := range quotedOrComment.FindAllStringIndex(s, -1) {
		for i := loc[0]; i < loc[1]; i++ {
			if b[i] != '\n' {
				b[i] = ' '
			}
		}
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
	for _, loc := range exTokens.FindAllStringIndex(s[start:], -1) {
		word := s[start+loc[0] : start+loc[1]]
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

func dbHelpers(files map[string]string) map[string]bool {
	helpers := map[string]bool{}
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
			if dbCall.MatchString(dbSource(s[start:end])) {
				name := s[m[2]:m[3]]
				module := enclosingModule(s, m[0])
				if module != "" {
					name = module + "." + name
				}
				helpers[name] = true
			}
		}
	}
	return helpers
}

func checkPerTestDB(path, s string, helpers map[string]bool) []finding {
	var out []finding
	masked := codeOnly(s)
	for _, m := range testHead.FindAllStringSubmatchIndex(s, -1) {
		if masked[m[0]:m[0]+4] != "test" {
			continue
		}
		if lifecycleWord.MatchString(s[m[2]:m[3]]) {
			continue
		}
		start := m[1] - 2
		end := blockEnd(s, start)
		body := dbSource(s[m[1]:end])
		for i, line := range strings.Split(body, "\n") {
			found := dbCall.MatchString(strings.SplitN(line, "#", 2)[0])
			for name := range helpers {
				call := name
				module := enclosingModule(s, m[0])
				if module != "" && strings.HasPrefix(name, module+".") {
					call = strings.TrimPrefix(name, module+".")
				}
				re := regexp.MustCompile(`\b` + regexp.QuoteMeta(call) + `(?:\s*\(|\s+[a-zA-Z_"0-9])`)
				for _, loc := range re.FindAllStringIndex(line, -1) {
					if loc[0] == 0 || (line[loc[0]-1] != '.' && line[loc[0]-1] != ':') {
						found = true
					}
				}
			}
			if found {
				out = append(out, finding{"per-test-db", path, strings.Count(s[:m[1]], "\n") + i + 1, "test creates a database"})
			}
		}
	}
	return out
}

func checkSwallowed(path, s string) []finding {
	var out []finding
	masked := codeOnly(s)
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
		body := s[m[1]:end]
		rescueDepth := -1
		depth := 1
		lines := strings.Split(body, "\n")
		for i, line := range lines {
			if strings.TrimSpace(line) == "rescue" {
				rescueDepth = depth
				continue
			}
			for _, token := range exTokens.FindAllString(line, -1) {
				switch token {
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
			if clause == nil || (clause[1] != "" && rescueDepth < 0) {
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
		for _, loc := range regexp.MustCompile(`(?s)""".*?"""|'''.*?'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#[^\n]*|\b(?:do|fn|end|else)\b:?`).FindAllStringIndex(s[m[1]:end], -1) {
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
