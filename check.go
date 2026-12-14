package main

import (
	"go/ast"
	"go/parser"
	"go/token"
	"io/fs"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

type finding struct {
	check, file string
	line        int
	reason      string
}

func checkRepository(root string) ([]finding, []string, error) {
	root, err := filepath.EvalSymlinks(root)
	if err != nil {
		return nil, nil, err
	}
	var findings []finding
	var checks []string
	var files []string
	scanned := map[string]bool{}
	goModules := map[string]bool{}
	exModules := map[string]bool{}
	rustModules := map[string]bool{}
	err = filepath.WalkDir(root, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if entry.Type()&os.ModeSymlink != 0 {
			return nil
		}
		if entry.IsDir() {
			skip, err := skipScanDirectory(root, path, entry)
			if err != nil {
				return err
			}
			if skip {
				return filepath.SkipDir
			}
			return nil
		}
		files = append(files, path)
		scanned[path] = true
		if entry.Name() == "go.mod" {
			goModules[filepath.Dir(path)] = true
		}
		if entry.Name() == "mix.exs" {
			exModules[filepath.Dir(path)] = true
		}
		if entry.Name() == "Cargo.toml" {
			rustModules[filepath.Dir(path)] = true
		}
		return nil
	})
	if err != nil {
		return nil, nil, err
	}
	components := map[string]bool{}
	for dir := range goModules {
		data, err := os.ReadFile(filepath.Join(dir, "go.mod"))
		if err != nil {
			return nil, nil, err
		}
		components[dir] = isKogenComponent(string(data))
	}
	rustComponents := map[string]bool{}
	for dir := range rustModules {
		data, err := os.ReadFile(filepath.Join(dir, "Cargo.toml"))
		if err != nil {
			return nil, nil, err
		}
		rustComponents[dir] = isRustKogenComponent(string(data))
	}
	if len(goModules) > 0 {
		checks = append(checks, "go-test-fixed-sleep", "go-unconditional-skip", "go-getenv", "go-init", "go-direct-provider-api")
	} else {
		for _, component := range rustComponents {
			if component {
				checks = append(checks, "go-direct-provider-api")
				break
			}
		}
	}
	if len(exModules) > 0 {
		checks = append(checks, "exunit-serial-without-reason", "elixir-env-in-lib", "per-test-db", "swallowed-errors", "home-config-defaults", "handwritten-test-db")
	}
	listed := map[string]map[string]bool{}
	tests := map[string]map[string]string{}
	dataCases := map[string]bool{}
	for dir := range exModules {
		listed[dir] = map[string]bool{}
		tests[dir] = map[string]string{}
		var data []byte
		reasons := filepath.Join(dir, "test", "serial_reasons.txt")
		if scanned[reasons] {
			var err error
			data, err = os.ReadFile(reasons)
			if err != nil {
				return nil, nil, err
			}
		}
		for _, line := range strings.Split(string(data), "\n") {
			fields := strings.Fields(line)
			if len(fields) > 0 && !strings.HasPrefix(fields[0], "#") {
				listed[dir][fields[0]] = true
			}
		}
	}
	for _, path := range files {
		rel, err := filepath.Rel(root, path)
		if err != nil {
			return nil, nil, err
		}
		rel = filepath.ToSlash(rel)
		goDir := manifestOwner(root, path, goModules)
		if goDir != "" && strings.HasSuffix(rel, "_test.go") {
			found, err := checkGo(path, rel)
			if err != nil {
				return nil, nil, err
			}
			findings = append(findings, found...)
		} else if goDir != "" && strings.HasSuffix(rel, ".go") {
			findings = append(findings, checkGoProduction(path, rel)...)
			if components[goDir] {
				found, err := checkDirectProvider(path, rel)
				if err != nil {
					return nil, nil, err
				}
				findings = append(findings, found...)
			}
		}
		if strings.HasSuffix(rel, ".rs") {
			rustDir := manifestOwner(root, path, rustModules)
			if rustComponents[rustDir] {
				local, err := filepath.Rel(rustDir, path)
				if err != nil {
					return nil, nil, err
				}
				if !strings.HasPrefix(filepath.ToSlash(local), "tests/") {
					found, err := checkDirectProvider(path, rel)
					if err != nil {
						return nil, nil, err
					}
					findings = append(findings, found...)
				}
			}
		}
		exDir := manifestOwner(root, path, exModules)
		if exDir == "" {
			continue
		}
		local, err := filepath.Rel(exDir, path)
		if err != nil {
			return nil, nil, err
		}
		local = filepath.ToSlash(local)
		if (strings.HasPrefix(local, "test/") && (strings.HasSuffix(local, ".ex") || strings.HasSuffix(local, ".exs"))) || (strings.HasPrefix(local, "lib/") && strings.HasSuffix(local, ".ex")) || local == "config/runtime.exs" {
			data, err := os.ReadFile(path)
			if err != nil {
				return nil, nil, err
			}
			source := string(data)
			if strings.HasPrefix(local, "test/") {
				tests[exDir][rel] = source
				if strings.HasPrefix(local, "test/support/") && strings.HasSuffix(local, ".ex") && dataCaseDefinition.MatchString(handwrittenCode(source)) {
					dataCases[exDir] = true
				}
				if strings.HasSuffix(local, "_test.exs") {
					findings = append(findings, checkExUnit(rel, source, listed[exDir][local])...)
				}
			} else if local == "config/runtime.exs" {
				findings = append(findings, checkHomeConfig(rel, source)...)
			} else {
				findings = append(findings, checkElixirEnv(rel, source)...)
				findings = append(findings, checkSwallowed(rel, source)...)
			}
		}
	}
	for dir, moduleTests := range tests {
		helpers := dbHelpers(moduleTests)
		for path, source := range moduleTests {
			if strings.HasSuffix(path, "_test.exs") {
				findings = append(findings, checkPerTestDB(path, source, helpers)...)
				local, err := filepath.Rel(dir, filepath.Join(root, filepath.FromSlash(path)))
				if err != nil {
					return nil, nil, err
				}
				if dataCases[dir] && !strings.HasPrefix(filepath.ToSlash(local), "test/support/") && !listed[dir][filepath.ToSlash(local)] {
					findings = append(findings, checkHandwrittenDB(path, source)...)
				}
			}
		}
	}
	if len(goModules) > 0 || len(exModules) > 0 {
		checks = append(checks, "duplicate-code-block")
		found, err := duplicateBlocks(root)
		if err != nil {
			return nil, nil, err
		}
		findings = append(findings, found...)
	}
	return findings, checks, nil
}

func manifestOwner(root, path string, modules map[string]bool) string {
	for dir := filepath.Dir(path); ; dir = filepath.Dir(dir) {
		if modules[dir] {
			return dir
		}
		if dir == root || filepath.Dir(dir) == dir {
			return ""
		}
	}
}

func checkGo(path, rel string) ([]finding, error) {
	positions := token.NewFileSet()
	file, err := parser.ParseFile(positions, path, nil, 0)
	if err != nil {
		return nil, err
	}
	imports := map[string]string{}
	for _, spec := range file.Imports {
		path, _ := strconv.Unquote(spec.Path.Value)
		name := filepath.Base(path)
		if spec.Name != nil {
			name = spec.Name.Name
		}
		imports[name] = path
	}
	parameters := testingParameters(file, imports)
	var findings []finding
	var parents []ast.Node
	ast.Inspect(file, func(node ast.Node) bool {
		if node == nil {
			parents = parents[:len(parents)-1]
			return true
		}
		if call, ok := node.(*ast.CallExpr); ok {
			if selector, ok := call.Fun.(*ast.SelectorExpr); ok {
				if receiver, ok := selector.X.(*ast.Ident); ok {
					check, reason := "", ""
					importPath, bound := imports[receiver.Name]
					if receiver.Obj == nil && (importPath == "time" || (!bound && receiver.Name == "time")) && selector.Sel.Name == "Sleep" {
						excused := false
						for _, parent := range parents {
							switch loop := parent.(type) {
							case *ast.ForStmt:
								excused = excused || (loop.Cond != nil && loop.Init == nil && loop.Post == nil) || containsIf(loop.Body)
							case *ast.RangeStmt:
								excused = excused || containsIf(loop.Body)
							}
						}
						if !excused {
							check, reason = "go-test-fixed-sleep", "fixed sleep outside a condition-checking loop"
						}
					}
					if parameters[receiver.Obj] && (selector.Sel.Name == "Skip" || selector.Sel.Name == "Skipf" || selector.Sel.Name == "SkipNow") {
						conditional := false
						for _, parent := range parents {
							if _, ok := parent.(*ast.IfStmt); ok {
								conditional = true
							}
							if clause, ok := parent.(*ast.CaseClause); ok && call.Pos() > clause.Colon {
								conditional = true
							}
							if clause, ok := parent.(*ast.CommClause); ok && call.Pos() > clause.Colon {
								conditional = true
							}
						}
						if !conditional {
							check, reason = "go-unconditional-skip", receiver.Name+"."+selector.Sel.Name+" outside an if statement"
						}
					}
					if check != "" {
						findings = append(findings, finding{check, rel, positions.Position(call.Pos()).Line, reason})
					}
				}
			}
		}
		parents = append(parents, node)
		return true
	})
	return findings, nil
}

func containsIf(body *ast.BlockStmt) bool {
	found := false
	ast.Inspect(body, func(node ast.Node) bool {
		if _, ok := node.(*ast.IfStmt); ok {
			found = true
		}
		return true
	})
	return found
}
