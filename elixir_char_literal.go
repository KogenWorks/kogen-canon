package main

import "regexp"

// quoteCharacter reports whether the quote at i belongs to an Elixir character literal.
func quoteCharacter(s string, i int) bool {
	if s[i] != '\'' && s[i] != '"' && s[i] != '#' {
		return false
	}
	j := i - 1
	if j >= 0 && s[j] == '\\' {
		j--
	}
	if j < 0 || s[j] != '?' {
		return false
	}
	if j == 0 {
		return true
	}
	c := s[j-1]
	return !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '_' || c == '?' || c == '!')
}

// elixirTokens finds tokens without treating character literal quotes as openers.
func elixirTokens(re *regexp.Regexp, s string) [][]int {
	var result [][]int
	for pos := 0; pos < len(s); {
		loc := re.FindStringIndex(s[pos:])
		if loc == nil {
			break
		}
		start, end := pos+loc[0], pos+loc[1]
		if quoteCharacter(s, start) {
			pos = start + 1
			continue
		}
		result = append(result, []int{start, end})
		pos = end
	}
	return result
}
