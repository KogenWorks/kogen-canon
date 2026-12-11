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
		if strings.ContainsRune("\"'#", rune(b[i])) {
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
		case '/', '|':
		default:
			continue
		}
		depth := 1
		j := i + 3
		for ; j < len(b) && depth > 0; j++ {
			if b[j] == '\\' {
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
	if dataCaseUse.MatchString(code) {
		return nil
	}
	loc := handwrittenCall.FindStringIndex(code)
	if loc == nil {
		return nil
	}
	return []finding{{"handwritten-test-db", path, strings.Count(code[:loc[0]], "\n") + 1, "test manages its own database connection"}}
}
