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

func isKogenComponent(manifest string) bool {
	for _, line := range strings.Split(manifest, "\n") {
		fields := strings.Fields(line)
		if len(fields) >= 2 && fields[0] == "module" {
			name := fields[1]
			if unquoted, err := strconv.Unquote(name); err == nil {
				name = unquoted
			}
			name = importPathName(name)
			return name != "kogen-executor" && (name == "kogen" || strings.HasPrefix(name, "kogen-"))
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
