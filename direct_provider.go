package main

import (
	"os"
	"path"
	"regexp"
	"strings"

	"golang.org/x/mod/modfile"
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

func isKogenComponent(filename string, data []byte) (bool, error) {
	file, err := modfile.Parse(filename, data, nil)
	if err != nil {
		return false, err
	}
	if file.Module == nil {
		return false, nil
	}
	return isKogenName(importPathName(file.Module.Mod.Path)), nil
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
