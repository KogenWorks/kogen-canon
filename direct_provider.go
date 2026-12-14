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
	manifest = strings.TrimPrefix(manifest, "\uFEFF")
	inModule := false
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
		if !inModule {
			if len(fields) > 0 && (strings.HasPrefix(fields[0], "module(") || strings.HasPrefix(fields[0], `module"`) || strings.HasPrefix(fields[0], "module`")) {
				fields[0] = strings.TrimPrefix(fields[0], "module")
			} else {
				if len(fields) < 2 || fields[0] != "module" {
					continue
				}
				fields = fields[1:]
			}
			if strings.HasPrefix(fields[0], "(") {
				inModule = true
				fields[0] = strings.TrimPrefix(fields[0], "(")
			}
		}
		if len(fields) == 0 || fields[0] == "" {
			if len(fields) > 1 {
				fields = fields[1:]
			} else {
				continue
			}
		}
		name := fields[0]
		if inModule {
			name = strings.TrimSuffix(name, ")")
		}
		if unquoted, err := strconv.Unquote(name); err == nil {
			name = unquoted
		}
		return isKogenName(importPathName(name))
	}
	return false
}

func isRustKogenComponent(manifest string) bool {
	manifest = strings.TrimPrefix(manifest, "\uFEFF")
	inPackage := false
	inRoot := true
	depth := 0
	var quote byte
	nameLine := regexp.MustCompile(`^((?:package|"package"|'package')[ \t]*\.[ \t]*)?(?:name|"name"|'name')\s*=\s*(?:"""((?:\\.|[^"\\])*)"""|'''([^']*)'''|"((?:\\.|[^"\\])*)"|'([^']*)')\s*(?:#.*)?$`)
	multiline := regexp.MustCompile(`^((?:package|"package"|'package')[ \t]*\.[ \t]*)?(?:name|"name"|'name')[ \t]*=[ \t]*("""|''')`)
	inlinePackage := regexp.MustCompile(`^(?:package|"package"|'package')[ \t]*=[ \t]*\{`)
	lines := strings.Split(manifest, "\n")
	for i := 0; i < len(lines); i++ {
		line := strings.TrimSpace(lines[i])
		if quote != 0 {
			quote = rustMultilineQuote(line, quote, &depth)
			continue
		}
		if depth == 0 && strings.HasPrefix(line, "[") {
			inRoot = false
			header := strings.TrimSpace(strings.SplitN(line, "#", 2)[0])
			key := strings.TrimSpace(strings.TrimSuffix(strings.TrimPrefix(header, "["), "]"))
			inPackage = strings.HasSuffix(header, "]") && (key == "package" || key == `"package"` || key == "'package'")
		} else if depth == 0 {
			if loc := inlinePackage.FindStringIndex(line); inRoot && loc != nil {
				if name, found := rustInlinePackageName(line[loc[1]:] + "\n" + strings.Join(lines[i+1:], "\n")); found {
					return isKogenName(name)
				}
			}
			if match := nameLine.FindStringSubmatch(line); match != nil && ((inRoot && match[1] != "") || (inPackage && match[1] == "")) {
				name := match[2] + match[3] + match[4] + match[5]
				if match[3] == "" && match[5] == "" {
					var ok bool
					name, ok = rustDecodeBasicName(name)
					if !ok {
						return false
					}
				}
				return isKogenName(name)
			}
			opening := strings.TrimSuffix(strings.TrimLeft(lines[i], " \t"), "\r")
			if match := multiline.FindStringSubmatch(opening); match != nil {
				value := strings.TrimPrefix(opening, match[0])
				end := -1
				for {
					for j := 0; j+3 <= len(value); j++ {
						if match[2] == `"""` && value[j] == '\\' {
							j++
							continue
						}
						if value[j:j+3] == match[2] {
							end = j
							break
						}
					}
					if end >= 0 || i+1 >= len(lines) {
						break
					}
					i++
					value += "\n" + strings.TrimSuffix(lines[i], "\r")
				}
				if end >= 0 && ((inRoot && match[1] != "") || (inPackage && match[1] == "")) && (strings.TrimSpace(value[end+3:]) == "" || strings.HasPrefix(strings.TrimSpace(value[end+3:]), "#")) {
					name := strings.TrimPrefix(value[:end], "\n")
					if match[2] == `"""` {
						var normalized strings.Builder
						for j := 0; j < len(name); j++ {
							if name[j] == '\\' {
								k := j + 1
								for k < len(name) && (name[k] == ' ' || name[k] == '\t') {
									k++
								}
								if k < len(name) && name[k] == '\n' {
									k++
									for k < len(name) && (name[k] == ' ' || name[k] == '\t' || name[k] == '\n') {
										k++
									}
									j = k - 1
									continue
								}
								normalized.WriteByte(name[j])
								if j+1 < len(name) {
									j++
									normalized.WriteByte(name[j])
								}
								continue
							}
							normalized.WriteByte(name[j])
						}
						name = normalized.String()
					}
					name = strings.TrimSuffix(name, "\n")
					if match[2] == `"""` {
						var ok bool
						name, ok = rustDecodeBasicName(name)
						if !ok {
							return false
						}
					}
					return isKogenName(name)
				}
				continue
			}
		}
		if !strings.HasPrefix(line, "[") || depth != 0 {
			quote = rustMultilineQuote(line, 0, &depth)
		}
	}
	return false
}

func rustDecodeBasicName(content string) (string, bool) {
	var decoded strings.Builder
	for content != "" {
		if content[0] == '\\' {
			if len(content) < 2 || !strings.ContainsRune(`btnfre"\uUx`, rune(content[1])) {
				return "", false
			}
			if content[1] == 'e' {
				decoded.WriteByte(27)
				content = content[2:]
				continue
			}
		}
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

func rustMultilineQuote(line string, quote byte, depth *int) byte {
	for i := 0; i < len(line); {
		if quote == 0 {
			if line[i] == '#' {
				break
			}
			switch line[i] {
			case '[', '{':
				(*depth)++
			case ']', '}':
				(*depth)--
			}
			if line[i] != '\'' && line[i] != '"' {
				i++
				continue
			}
			q := line[i]
			if i+2 < len(line) && line[i+1] == q && line[i+2] == q {
				quote = q
				i += 3
				continue
			}
			i++
			for i < len(line) {
				if q == '"' && line[i] == '\\' {
					i += 2
				} else if line[i] == q {
					i++
					break
				} else {
					i++
				}
			}
		} else if quote == '"' && line[i] == '\\' {
			i += 2
		} else if i+2 < len(line) && line[i] == quote && line[i+1] == quote && line[i+2] == quote {
			i += 3
			for i < len(line) && line[i] == quote {
				i++
			}
			quote = 0
		} else {
			i++
		}
	}
	return quote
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
