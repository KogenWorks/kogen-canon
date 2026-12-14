package main

import (
	"regexp"
	"strings"
)

var dataCaseDefinition = regexp.MustCompile(`\bdefmodule\s+(?:[A-Z][\w]*\.)*DataCase\s+do\b`)
var dataCaseUse = regexp.MustCompile(`\buse\s+(?:[A-Z][\w]*\.)*DataCase(?:[^\w.]|$)`)
var handwrittenCall = regexp.MustCompile(`\b(?:(?:[A-Z][\w]*\.)*Repo\.(?:start_link|checkout)(?:[^\w!?]|$)|(?:[A-Z][\w]*\.)*Sandbox\.(?:checkout|checkin|mode|start_owner!|stop_owner)(?:[^\w!?]|$)|Postgrex\.start_link(?:[^\w!?]|$)|MyXQL\.start_link(?:[^\w!?]|$)|Exqlite\.Sqlite3\.open(?:[^\w!?]|$)|start_supervised!?\s*(?:\(\s*)?(?:[A-Z][\w]*\.)*Repo(?:[^\w.]|$))`)

func handwrittenCode(source string) string {
	b := []byte(source)
	for i := 0; i < len(b); i++ {
		if strings.ContainsRune("\"'#", rune(b[i])) && !quoteCharacter(source, i) {
			loc := quotedOrComment.FindStringIndex(source[i:])
			if loc == nil || loc[0] != 0 {
				continue
			}
			for k := i; k < i+loc[1]; k++ {
				if b[k] != '\n' {
					b[k] = ' '
				}
			}
			i += loc[1] - 1
			continue
		}
		if i+2 >= len(b) {
			break
		}
		if b[i] != '~' || !strings.ContainsRune("sScC", rune(b[i+1])) {
			continue
		}
		open := b[i+2]
		close := open
		switch open {
		case '(':
			close = ')'
		case '[':
			close = ']'
		case '{':
			close = '}'
		case '<':
			close = '>'
		case '\'', '"':
			if i+4 < len(b) && b[i+3] == open && b[i+4] == open {
				continue
			}
		case '/', '|':
		default:
			continue
		}
		depth := 1
		j := i + 3
		for ; j < len(b) && depth > 0; j++ {
			if b[j] == '\\' && (b[i+1] == 's' || b[i+1] == 'c') {
				j++
				continue
			}
			if open != close && b[j] == open {
				depth++
			}
			if b[j] == close {
				depth--
			}
		}
		if j > len(b) {
			j = len(b)
		}
		for k := i; k < j; k++ {
			if b[k] != '\n' {
				b[k] = ' '
			}
		}
		i = j - 1
	}
	return string(b)
}

func checkHandwrittenDB(path, source string) []finding {
	code := handwrittenCode(source)
	type module struct{ start, end int }
	var modules []module
	for _, loc := range moduleHead.FindAllStringIndex(code, -1) {
		modules = append(modules, module{loc[0], blockEnd(code, loc[1]-2)})
	}
	owner := func(at int) int {
		id := -1
		for i, m := range modules {
			if m.start <= at && at < m.end {
				id = i
			}
		}
		return id
	}
	exempt := map[int]bool{}
	for _, loc := range dataCaseUse.FindAllStringIndex(code, -1) {
		exempt[owner(loc[0])] = true
	}
	for _, loc := range handwrittenCall.FindAllStringIndex(code, -1) {
		if !exempt[owner(loc[0])] {
			return []finding{{"handwritten-test-db", path, strings.Count(code[:loc[0]], "\n") + 1, "test manages its own database connection"}}
		}
	}
	return nil
}
