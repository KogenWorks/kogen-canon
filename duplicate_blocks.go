package main

import (
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"unicode"
	"unicode/utf8"
)

type blockLine struct {
	text string
	line int
}
type blockFile struct {
	path  string
	lines []blockLine
}
type blockPair struct {
	first, second   string
	line, otherLine int
}

func heredocOpenerTail(tail string) bool {
	stripped := strings.TrimLeftFunc(tail, unicode.IsSpace)
	return stripped == "" || (len(stripped) < len(tail) && strings.HasPrefix(stripped, "#"))
}

func normalizedLines(source string, goFile bool) []blockLine {
	var result []blockLine
	block := false
	var quote byte
	var heredoc string
	heredocSigil := false
	escaped := false
	for n, line := range strings.Split(source, "\n") {
		var b strings.Builder
		start := 0
		if heredoc != "" {
			trimmed := strings.TrimLeftFunc(line, unicode.IsSpace)
			suffix := strings.TrimPrefix(trimmed, heredoc)
			modifiers := 0
			if heredocSigil {
				for modifiers < len(suffix) && ((suffix[modifiers] >= 'a' && suffix[modifiers] <= 'z') || (suffix[modifiers] >= 'A' && suffix[modifiers] <= 'Z') || (suffix[modifiers] >= '0' && suffix[modifiers] <= '9')) {
					modifiers++
				}
			}
			tail := suffix[modifiers:]
			stripped := strings.TrimLeftFunc(tail, unicode.IsSpace)
			if strings.HasPrefix(trimmed, heredoc) && (stripped == "" || (strings.HasPrefix(stripped, "#") && (modifiers > 0 || len(stripped) < len(tail)))) {
				start = len(line) - len(trimmed) + len(heredoc) + modifiers
				b.WriteString(line[:start])
				heredoc = ""
				heredocSigil = false
			} else {
				b.WriteString(line)
				start = len(line)
			}
		}
		for i := start; i < len(line); i++ {
			c := line[i]
			if block {
				if c == '*' && i+1 < len(line) && line[i+1] == '/' {
					block = false
					i++
				}
				continue
			}
			if quote != 0 {
				b.WriteByte(c)
				if escaped {
					escaped = false
				} else if c == '\\' && quote != '`' {
					escaped = true
				} else if c == quote {
					quote = 0
				}
				continue
			}
			if !goFile && c == '?' {
				prev, _ := utf8.DecodeLastRuneInString(line[:i])
				if i == 0 || !(unicode.IsLetter(prev) || unicode.IsDigit(prev) || prev == '_' || prev == '?' || prev == '!') {
					if i+2 < len(line) && line[i+1] == '\\' && (line[i+2] == '\'' || line[i+2] == '"' || line[i+2] == '#') {
						b.WriteString(line[i : i+3])
						i += 2
						continue
					}
					if i+1 < len(line) && (line[i+1] == '\'' || line[i+1] == '"' || line[i+1] == '#') {
						b.WriteString(line[i : i+2])
						i++
						continue
					}
				}
			}
			if !goFile && c == '~' {
				j := i + 1
				if j < len(line) && line[j] >= 'a' && line[j] <= 'z' {
					j++
				} else if j < len(line) && line[j] >= 'A' && line[j] <= 'Z' {
					j++
					for j < len(line) && ((line[j] >= 'A' && line[j] <= 'Z') || (line[j] >= '0' && line[j] <= '9')) {
						j++
					}
				}
				if j > i+1 && j < len(line) {
					if (strings.HasPrefix(line[j:], "\"\"\"") || strings.HasPrefix(line[j:], "'''")) && heredocOpenerTail(line[j+3:]) {
						heredocSigil = true
					}
					if k := strings.IndexByte("/|\"'([{<", line[j]); k >= 0 && !(line[j] == '"' && strings.HasPrefix(line[j:], "\"\"\"")) && !(line[j] == '\'' && strings.HasPrefix(line[j:], "'''")) {
						b.WriteString(line[i : j+1])
						i = j
						quote = "/|\"')]} >"[k]
						if line[j] == '<' {
							quote = '>'
						}
						continue
					}
				}
			}
			if !goFile && (c == '"' || c == '\'') && i+3 <= len(line) && line[i:i+3] == strings.Repeat(string(c), 3) && heredocOpenerTail(line[i+3:]) {
				heredoc = line[i : i+3]
				b.WriteString(heredoc)
				i += 2
				continue
			}
			if c == '"' || c == '\'' || (goFile && c == '`') {
				quote = c
				b.WriteByte(c)
				continue
			}
			if goFile && c == '/' && i+1 < len(line) && line[i+1] == '*' {
				block = true
				i++
				continue
			}
			if (goFile && c == '/' && i+1 < len(line) && line[i+1] == '/') || (!goFile && c == '#') {
				break
			}
			b.WriteByte(c)
		}
		text := strings.Join(strings.FieldsFunc(b.String(), unicode.IsSpace), " ")
		if text != "" {
			result = append(result, blockLine{text, n + 1})
		}
	}
	return result
}

func duplicateBlocks(root string) ([]finding, error) {
	var files []blockFile
	err := filepath.WalkDir(root, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if entry.Type()&os.ModeSymlink != 0 {
			return nil
		}
		if entry.IsDir() {
			skip, err := skipScanDirectory(root, path, entry)
			if err != nil {
				return err
			}
			if skip || entry.Name() == "vendor" || entry.Name() == "generated" {
				return filepath.SkipDir
			}
			return nil
		}
		rel, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}
		ext := filepath.Ext(path)
		if ext != ".go" && ext != ".ex" && ext != ".exs" {
			return nil
		}
		data, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		files = append(files, blockFile{filepath.ToSlash(rel), normalizedLines(string(data), ext == ".go")})
		return nil
	})
	if err != nil {
		return nil, err
	}
	sort.Slice(files, func(i, j int) bool { return files[i].path < files[j].path })
	type position struct{ file, line int }
	index := make(map[[6]string][]position)
	var pairs []blockPair
	for b, y := range files {
		for j := 0; j+6 <= len(y.lines); j++ {
			var key [6]string
			for k := range key {
				key[k] = y.lines[j+k].text
			}
			for _, pos := range index[key] {
				a, i := pos.file, pos.line
				x := files[a]
				length := 0
				for i+length < len(x.lines) && j+length < len(y.lines) && (a != b || i+length < j) && x.lines[i+length].text == y.lines[j+length].text {
					length++
				}
				if length < 6 {
					continue
				}
				if i > 0 && j > 0 && x.lines[i-1].text == y.lines[j-1].text && (a != b || length < j-i) {
					continue
				}
				pairs = append(pairs, blockPair{x.path, y.path, x.lines[i].line, y.lines[j].line})
			}
			index[key] = append(index[key], position{b, j})
		}
	}
	sort.Slice(pairs, func(i, j int) bool {
		a, b := pairs[i], pairs[j]
		if a.first != b.first {
			return a.first < b.first
		}
		if a.line != b.line {
			return a.line < b.line
		}
		if a.second != b.second {
			return a.second < b.second
		}
		return a.otherLine < b.otherLine
	})
	var found []finding
	for _, pair := range pairs {
		found = append(found, finding{"duplicate-code-block", pair.first, pair.line, fmt.Sprintf("same block as %s:%d", pair.second, pair.otherLine)})
	}
	return found, nil
}
