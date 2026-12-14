package main

import (
	"regexp"
	"strconv"
	"strings"
)

func rustInlinePackageName(body string) (string, bool) {
	const stringToken = `(?:"""(?:\\[\s\S]|[^\\])*?""""{0,2}|\x27\x27\x27[\s\S]*?\x27\x27\x27\x27{0,2}|"(?:\\[^\n]|[^"\\\n])*"|'[^'\n]*')`
	tokens := regexp.MustCompile(stringToken + `|#[^\n]*|[{},\[\]]`)
	member := regexp.MustCompile(`^\s*(?:name|"name"|'name')[ \t]*=[ \t]*(` + stringToken + `)\s*$`)
	start, depth := 0, 0
	var part strings.Builder
	for _, loc := range tokens.FindAllStringIndex(body, -1) {
		token := body[loc[0]:loc[1]]
		switch token[0] {
		case '{', '[':
			depth++
		case '}', ']':
			if depth > 0 {
				depth--
				continue
			}
			if token != "}" {
				return "", false
			}
		case ',':
			if depth > 0 {
				continue
			}
		case '#':
			part.WriteString(body[start:loc[0]])
			start = loc[1]
			continue
		default:
			continue
		}
		part.WriteString(body[start:loc[0]])
		if match := member.FindStringSubmatch(part.String()); match != nil {
			return rustInlineString(match[1])
		}
		if token == "}" {
			break
		}
		part.Reset()
		start = loc[1]
	}
	return "", false
}

func rustInlineString(value string) (string, bool) {
	quote := value[0]
	if len(value) >= 6 && value[:3] == strings.Repeat(string(quote), 3) {
		content := strings.ReplaceAll(value[3:len(value)-3], "\r\n", "\n")
		content = strings.TrimPrefix(content, "\n")
		if quote == '\'' {
			return content, true
		}
		continuation := regexp.MustCompile(`\\(?:\\|[ \t]*\n[ \t\n]*)`)
		content = continuation.ReplaceAllStringFunc(content, func(part string) string {
			if part == `\\` {
				return part
			}
			return ""
		})
		var decoded strings.Builder
		for content != "" {
			if content[0] == '\n' || content[0] == '"' {
				decoded.WriteByte(content[0])
				content = content[1:]
				continue
			}
			ch, _, tail, err := strconv.UnquoteChar(content, '"')
			if err != nil {
				return "", false
			}
			decoded.WriteRune(ch)
			content = tail
		}
		return decoded.String(), true
	}
	if quote == '\'' {
		return value[1 : len(value)-1], true
	}
	name, err := strconv.Unquote(value)
	return name, err == nil
}
