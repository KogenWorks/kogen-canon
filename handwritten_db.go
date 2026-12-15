package main

import (
	"regexp"
	"strings"
)

var dataCaseDefinition = regexp.MustCompile(`\bdefmodule\s+(?:[A-Z][\w]*\.)*DataCase\s+do\b`)
var dataCaseUse = regexp.MustCompile(`\buse\s+(?:[A-Z][\w]*\.)*DataCase(?:[^\w.]|$)`)
var handwrittenCall = regexp.MustCompile(`\b(?:(?:[A-Z][\w]*\.)*Repo\.(?:start_link|checkout)(?:[^\w!?]|$)|(?:[A-Z][\w]*\.)*Sandbox\.(?:checkout|checkin|mode|start_owner!|stop_owner)(?:[^\w!?]|$)|Postgrex\.start_link(?:[^\w!?]|$)|MyXQL\.start_link(?:[^\w!?]|$)|Exqlite\.Sqlite3\.open(?:[^\w!?]|$)|start_supervised!?\s*(?:\(\s*)?(?:[A-Z][\w]*\.)*Repo(?:[^\w.]|$))`)

func handwrittenCode(source string) string {
	return envCodeOnly(source)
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
