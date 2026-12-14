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
		if (b[i] == '"' || b[i] == '\'') && i+2 < len(b) && b[i+1] == b[i] && b[i+2] == b[i] && !quoteCharacter(source, i) {
			delim := source[i : i+3]
			j := i + 3
			for j < len(b) {
				lineEnd := strings.IndexByte(source[j:], '\n')
				if lineEnd < 0 {
					j = len(b)
					break
				}
				j += lineEnd + 1
				k := j
				for k < len(b) && (source[k] == ' ' || source[k] == '\t') {
					k++
				}
				if strings.HasPrefix(source[k:], delim) {
					j = k + 3
					break
				}
			}
			for k := i; k < j; k++ {
				if b[k] != '\n' {
					b[k] = ' '
				}
			}
			i = j - 1
			continue
		}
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
		if b[i] != '~' {
			continue
		}
		nameEnd := i + 1
		if b[nameEnd] >= 'a' && b[nameEnd] <= 'z' {
			nameEnd++
		} else {
			for nameEnd < len(b) && (b[nameEnd] >= 'A' && b[nameEnd] <= 'Z' || nameEnd > i+1 && b[nameEnd] >= '0' && b[nameEnd] <= '9') {
				nameEnd++
			}
		}
		if nameEnd == i+1 || nameEnd >= len(b) {
			continue
		}
		open := b[nameEnd]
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
			if nameEnd+2 < len(b) && b[nameEnd+1] == open && b[nameEnd+2] == open {
				blankBytes(b, i, nameEnd)
				continue
			}
		case '/', '|':
		default:
			continue
		}
		j := nameEnd + 1
		for ; j < len(b); j++ {
			if b[j] == '\\' && b[i+1] >= 'a' && b[i+1] <= 'z' {
				j++
				continue
			}
			if b[j] == close {
				j++
				break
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
