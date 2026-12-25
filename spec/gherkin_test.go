//go:build spec

package spec_test

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"sync/atomic"
	"testing"
)

type gherkinFeature struct {
	file      string
	name      string
	tags      []string
	scenarios []gherkinScenario
}

type gherkinScenario struct {
	file  string
	name  string
	line  int
	tags  []string
	steps []gherkinStep
}

type gherkinStep struct {
	keyword string
	text    string
	line    int
	doc     string
	table   [][]string
}

type stepBinding struct {
	pattern *regexp.Regexp
	raw     string
	fn      func(*testing.T, *specWorld, []string, gherkinStep)
	used    atomic.Int64
}

type stepRegistry struct {
	bindings []*stepBinding
}

func newStepRegistry() *stepRegistry {
	return &stepRegistry{}
}

func (r *stepRegistry) add(expr string, fn func(*testing.T, *specWorld, []string, gherkinStep)) {
	r.bindings = append(r.bindings, &stepBinding{
		pattern: regexp.MustCompile(expr),
		raw:     expr,
		fn:      fn,
	})
}

func (r *stepRegistry) match(step gherkinStep) (*stepBinding, []string, error) {
	var matched *stepBinding
	var args []string
	var hits []string
	for _, b := range r.bindings {
		sub := b.pattern.FindStringSubmatch(step.text)
		if sub != nil {
			hits = append(hits, b.raw)
			if matched == nil {
				matched = b
				args = sub[1:]
			}
		}
	}
	if len(hits) == 0 {
		return nil, nil, fmt.Errorf("line %d: unbound step %q", step.line, step.text)
	}
	if len(hits) > 1 {
		return nil, nil, fmt.Errorf("line %d: ambiguous step %q matched %v", step.line, step.text, hits)
	}
	return matched, args, nil
}

func parseProseIDs(t *testing.T, dir string) map[string]string {
	t.Helper()
	entries, err := filepath.Glob(filepath.Join(dir, "*.md"))
	if err != nil {
		t.Fatalf("glob prose: got err %v, want nil", err)
	}
	sort.Strings(entries)
	if len(entries) == 0 {
		t.Fatalf("prose files: got 0 in %s, want >0", dir)
	}
	idRe := regexp.MustCompile(`(?m)^##\s+([A-Z]+-[0-9]+)\b`)
	ids := map[string]string{}
	for _, file := range entries {
		data, err := os.ReadFile(file)
		if err != nil {
			t.Fatalf("read %s: got err %v, want nil", file, err)
		}
		matches := idRe.FindAllStringSubmatch(string(data), -1)
		if len(matches) == 0 {
			t.Fatalf("prose %s: got 0 requirement IDs, want >0", file)
		}
		for _, m := range matches {
			id := m[1]
			if prev, exists := ids[id]; exists {
				t.Fatalf("duplicate prose ID %s: got in %s and %s, want unique", id, prev, file)
			}
			ids[id] = file
		}
	}
	return ids
}

func parseFeatureDir(t *testing.T, dir string) []gherkinFeature {
	t.Helper()
	entries, err := filepath.Glob(filepath.Join(dir, "*.feature"))
	if err != nil {
		t.Fatalf("glob features: got err %v, want nil", err)
	}
	sort.Strings(entries)
	if len(entries) == 0 {
		t.Fatalf("feature files: got 0 in %s, want >0", dir)
	}
	var features []gherkinFeature
	for _, file := range entries {
		data, err := os.ReadFile(file)
		if err != nil {
			t.Fatalf("read %s: got err %v, want nil", file, err)
		}
		f, err := parseFeature(file, string(data))
		if err != nil {
			t.Fatalf("parse %s: got err %v, want nil", file, err)
		}
		features = append(features, f)
	}
	return features
}

func parseFeature(file, src string) (gherkinFeature, error) {
	lines := strings.Split(strings.ReplaceAll(src, "\r\n", "\n"), "\n")
	feature := gherkinFeature{file: file}
	var pendingTags []string
	var background []gherkinStep
	inBackground := false
	inOutline := false
	inExamples := false
	var current *gherkinScenario
	var outline *gherkinScenario
	var exampleHeaders []string
	var exampleTags []string

	flushScenario := func() {
		if current != nil {
			feature.scenarios = append(feature.scenarios, *current)
			current = nil
		}
	}

	stepKeywords := []string{"Given ", "When ", "Then ", "And ", "But ", "* "}

	for i := 0; i < len(lines); i++ {
		raw := lines[i]
		trimmed := strings.TrimSpace(raw)
		lineNo := i + 1

		if trimmed == "" || strings.HasPrefix(trimmed, "#") {
			continue
		}

		if strings.HasPrefix(trimmed, "@") {
			for _, tok := range strings.Fields(trimmed) {
				if strings.HasPrefix(tok, "@") {
					pendingTags = append(pendingTags, strings.TrimPrefix(tok, "@"))
				}
			}
			continue
		}

		if strings.HasPrefix(trimmed, "Feature:") {
			feature.name = strings.TrimSpace(strings.TrimPrefix(trimmed, "Feature:"))
			feature.tags = append(feature.tags, pendingTags...)
			pendingTags = nil
			continue
		}

		if strings.HasPrefix(trimmed, "Background:") {
			flushScenario()
			inBackground = true
			inOutline = false
			inExamples = false
			outline = nil
			pendingTags = nil
			continue
		}

		if strings.HasPrefix(trimmed, "Scenario Outline:") {
			flushScenario()
			inBackground = false
			inOutline = true
			inExamples = false
			exampleHeaders = nil
			exampleTags = nil
			tags := append([]string{}, feature.tags...)
			tags = append(tags, pendingTags...)
			pendingTags = nil
			outline = &gherkinScenario{
				file:  file,
				name:  strings.TrimSpace(strings.TrimPrefix(trimmed, "Scenario Outline:")),
				line:  lineNo,
				tags:  tags,
				steps: append([]gherkinStep{}, background...),
			}
			continue
		}

		if strings.HasPrefix(trimmed, "Scenario:") {
			flushScenario()
			inBackground = false
			inOutline = false
			inExamples = false
			outline = nil
			tags := append([]string{}, feature.tags...)
			tags = append(tags, pendingTags...)
			pendingTags = nil
			current = &gherkinScenario{
				file:  file,
				name:  strings.TrimSpace(strings.TrimPrefix(trimmed, "Scenario:")),
				line:  lineNo,
				tags:  tags,
				steps: append([]gherkinStep{}, background...),
			}
			continue
		}

		if strings.HasPrefix(trimmed, "Examples:") {
			if !inOutline || outline == nil {
				return gherkinFeature{}, fmt.Errorf("%s:%d: Examples outside Scenario Outline", file, lineNo)
			}
			inExamples = true
			exampleHeaders = nil
			exampleTags = append([]string{}, pendingTags...)
			pendingTags = nil
			continue
		}

		if strings.HasPrefix(trimmed, `"""`) {
			indent := len(raw) - len(strings.TrimLeft(raw, " \t"))
			var docLines []string
			closed := false
			for i+1 < len(lines) {
				i++
				if strings.TrimSpace(lines[i]) == `"""` {
					closed = true
					break
				}
				line := lines[i]
				if len(line) >= indent && strings.TrimSpace(line[:indent]) == "" {
					line = line[indent:]
				} else {
					line = strings.TrimLeft(line, " \t")
				}
				docLines = append(docLines, line)
			}
			if !closed {
				return gherkinFeature{}, fmt.Errorf("%s:%d: unterminated docstring", file, lineNo)
			}
			doc := strings.Join(docLines, "\n")
			if err := attachDoc(inBackground, &background, current, outline, doc); err != nil {
				return gherkinFeature{}, fmt.Errorf("%s:%d: %w", file, lineNo, err)
			}
			continue
		}

		if strings.HasPrefix(trimmed, "|") && strings.HasSuffix(trimmed, "|") {
			cells := parseTableRow(trimmed)
			if inExamples && outline != nil {
				if exampleHeaders == nil {
					exampleHeaders = cells
				} else {
					if len(cells) != len(exampleHeaders) {
						return gherkinFeature{}, fmt.Errorf("%s:%d: example row width %d != headers %d", file, lineNo, len(cells), len(exampleHeaders))
					}
					expanded := expandOutline(*outline, exampleHeaders, cells, exampleTags, lineNo)
					feature.scenarios = append(feature.scenarios, expanded)
				}
				continue
			}
			if err := attachTableRow(inBackground, &background, current, outline, cells); err != nil {
				return gherkinFeature{}, fmt.Errorf("%s:%d: %w", file, lineNo, err)
			}
			continue
		}

		matchedKw := ""
		for _, kw := range stepKeywords {
			if strings.HasPrefix(trimmed, kw) {
				matchedKw = strings.TrimSpace(kw)
				break
			}
		}
		if matchedKw != "" {
			step := gherkinStep{
				keyword: matchedKw,
				text:    strings.TrimSpace(trimmed[len(matchedKw):]),
				line:    lineNo,
			}
			switch {
			case inBackground:
				background = append(background, step)
			case inOutline && outline != nil:
				outline.steps = append(outline.steps, step)
			case current != nil:
				current.steps = append(current.steps, step)
			default:
				return gherkinFeature{}, fmt.Errorf("%s:%d: step outside scenario: %s", file, lineNo, trimmed)
			}
			continue
		}

		return gherkinFeature{}, fmt.Errorf("%s:%d: unexpected line %q", file, lineNo, trimmed)
	}

	flushScenario()
	if feature.name == "" {
		return gherkinFeature{}, fmt.Errorf("%s: missing Feature header", file)
	}
	return feature, nil
}

func parseTableRow(line string) []string {
	inner := strings.TrimPrefix(line, "|")
	inner = strings.TrimSuffix(inner, "|")
	parts := strings.Split(inner, "|")
	cells := make([]string, len(parts))
	for i, p := range parts {
		cells[i] = strings.TrimSpace(p)
	}
	return cells
}

func attachDoc(inBackground bool, bg *[]gherkinStep, cur, outline *gherkinScenario, doc string) error {
	switch {
	case inBackground && len(*bg) > 0:
		(*bg)[len(*bg)-1].doc = doc
		return nil
	case outline != nil && len(outline.steps) > 0:
		outline.steps[len(outline.steps)-1].doc = doc
		return nil
	case cur != nil && len(cur.steps) > 0:
		cur.steps[len(cur.steps)-1].doc = doc
		return nil
	default:
		return fmt.Errorf("docstring without preceding step")
	}
}

func attachTableRow(inBackground bool, bg *[]gherkinStep, cur, outline *gherkinScenario, row []string) error {
	switch {
	case inBackground && len(*bg) > 0:
		(*bg)[len(*bg)-1].table = append((*bg)[len(*bg)-1].table, row)
		return nil
	case outline != nil && len(outline.steps) > 0:
		outline.steps[len(outline.steps)-1].table = append(outline.steps[len(outline.steps)-1].table, row)
		return nil
	case cur != nil && len(cur.steps) > 0:
		cur.steps[len(cur.steps)-1].table = append(cur.steps[len(cur.steps)-1].table, row)
		return nil
	default:
		return fmt.Errorf("table row without preceding step")
	}
}

func expandOutline(outline gherkinScenario, headers, values, extraTags []string, lineNo int) gherkinScenario {
	replace := func(s string) string {
		for i, h := range headers {
			s = strings.ReplaceAll(s, "<"+h+">", values[i])
		}
		return s
	}
	tags := append([]string{}, outline.tags...)
	tags = append(tags, extraTags...)
	steps := make([]gherkinStep, len(outline.steps))
	for i, st := range outline.steps {
		st.text = replace(st.text)
		st.doc = replace(st.doc)
		if len(st.table) > 0 {
			tbl := make([][]string, len(st.table))
			for r, row := range st.table {
				tbl[r] = make([]string, len(row))
				for c, cell := range row {
					tbl[r][c] = replace(cell)
				}
			}
			st.table = tbl
		}
		steps[i] = st
	}
	return gherkinScenario{
		file:  outline.file,
		name:  fmt.Sprintf("%s [%s]", outline.name, strings.Join(values, ", ")),
		line:  lineNo,
		tags:  tags,
		steps: steps,
	}
}

func verifyRequirementCoverage(t *testing.T, proseIDs map[string]string, features []gherkinFeature) {
	t.Helper()
	reqTagRe := regexp.MustCompile(`^[A-Z]+-[0-9]+$`)
	covered := map[string]bool{}
	for _, f := range features {
		for _, sc := range f.scenarios {
			for _, tag := range sc.tags {
				if !reqTagRe.MatchString(tag) {
					continue
				}
				if _, ok := proseIDs[tag]; !ok {
					t.Errorf("%s:%d: unknown requirement tag @%s, want defined in spec/prose", sc.file, sc.line, tag)
				}
				covered[tag] = true
			}
		}
	}
	var missing []string
	for id := range proseIDs {
		if !covered[id] {
			missing = append(missing, id)
		}
	}
	sort.Strings(missing)
	if len(missing) > 0 {
		t.Errorf("uncovered prose IDs: got %v, want every prose ID tagged in spec/features", missing)
	}
}
