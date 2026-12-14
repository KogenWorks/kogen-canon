package main

import (
	"os"
	"path"
	"regexp"
	"strconv"
	"strings"
)

func importPathName(name string) string {
	if matched, _ := regexp.MatchString(`^v([2-9]|[1-9][0-9]+)$`, path.Base(name)); matched {
		name = path.Dir(name)
	}
	return path.Base(name)
}

func isKogenName(name string) bool {
	return name != "kogen-executor" && (name == "kogen" || strings.HasPrefix(name, "kogen-"))
}

func isKogenComponent(manifest string) bool {
	for _, line := range strings.Split(manifest, "\n") {
		var quote byte
		for i := 0; i < len(line); i++ {
			if quote == '"' && line[i] == '\\' {
				i++
			} else if quote != 0 && line[i] == quote {
				quote = 0
			} else if quote == 0 {
				if line[i] == '"' || line[i] == '`' {
					quote = line[i]
				} else if line[i] == '/' && i+1 < len(line) && line[i+1] == '/' {
					line = line[:i]
					break
				}
			}
		}
		fields := strings.Fields(line)
		if len(fields) >= 2 && fields[0] == "module" {
			name := fields[1]
			if unquoted, err := strconv.Unquote(name); err == nil {
				name = unquoted
			}
			return isKogenName(importPathName(name))
		}
	}
	return false
}

func isRustKogenComponent(manifest string) bool {
	inPackage := false
	nameLine := regexp.MustCompile(`^name\s*=\s*(?:"""([^"]*)"""|'''([^']*)'''|"([^"]*)"|'([^']*)')\s*(?:#.*)?$`)
	multiline := regexp.MustCompile(`^name[ \t]*=[ \t]*("""|''')`)
	lines := strings.Split(manifest, "\n")
	for i := 0; i < len(lines); i++ {
		line := strings.TrimSpace(lines[i])
		if strings.HasPrefix(line, "[") {
			header := strings.TrimSpace(strings.SplitN(line, "#", 2)[0])
			inPackage = strings.HasSuffix(header, "]") && strings.TrimSpace(strings.TrimSuffix(strings.TrimPrefix(header, "["), "]")) == "package"
		} else {
			if match := nameLine.FindStringSubmatch(line); inPackage && match != nil {
				return isKogenName(match[1] + match[2] + match[3] + match[4])
			}
			opening := strings.TrimSuffix(strings.TrimLeft(lines[i], " \t"), "\r")
			if match := multiline.FindStringSubmatch(opening); match != nil {
				value := strings.TrimPrefix(opening, match[0])
				for !strings.Contains(value, match[1]) && i+1 < len(lines) {
					i++
					value += "\n" + strings.TrimSuffix(lines[i], "\r")
				}
				name, suffix, closed := strings.Cut(value, match[1])
				if closed && inPackage && (strings.TrimSpace(suffix) == "" || strings.HasPrefix(strings.TrimSpace(suffix), "#")) {
					name = strings.TrimPrefix(name, "\n")
					name = strings.TrimSuffix(name, "\n")
					return isKogenName(name)
				}
			}
		}
	}
	return false
}

func checkDirectProvider(filename, rel string) ([]finding, error) {
	data, err := os.ReadFile(filename)
	if err != nil {
		return nil, err
	}
	needles := []string{
		"api." + "openai.com", "api." + "anthropic.com", "generativelanguage." + "googleapis.com", "api." + "x.ai", "dashscope." + "aliyuncs.com",
		"OPENAI_" + "API_KEY", "ANTHROPIC_" + "API_KEY", "GEMINI_" + "API_KEY", "GOOGLE_" + "API_KEY", "XAI_" + "API_KEY", "DASHSCOPE_" + "API_KEY",
	}
	var findings []finding
	for i, line := range strings.Split(string(data), "\n") {
		for _, needle := range needles {
			if strings.Contains(line, needle) {
				findings = append(findings, finding{"go-direct-provider-api", rel, i + 1, "direct model provider API or key reference"})
				break
			}
		}
	}
	return findings, nil
}
