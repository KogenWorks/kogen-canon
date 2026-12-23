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
	goModules := map[string]bool{}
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
		if entry.Name() == "go.mod" {
			goModules[filepath.Dir(path)] = true
		}
		return nil
	})
	if err != nil {
		return nil, nil, err
	}
	components := map[string]bool{}
	for dir := range goModules {
		modPath := filepath.Join(dir, "go.mod")
		data, err := os.ReadFile(modPath)
		if err != nil {
			return nil, nil, err
		}
		kogen, err := isKogenComponent(modPath, data)
		if err != nil {
			return nil, nil, err
		}
		components[dir] = kogen
	}
	if len(goModules) > 0 {
		checks = append(checks, "go-unconditional-skip", "go-getenv", "go-init", "go-direct-provider-api")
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
							findings = append(findings, finding{"go-unconditional-skip", rel, positions.Position(call.Pos()).Line, receiver.Name + "." + selector.Sel.Name + " outside an if statement"})
						}
					}
				}
			}
		}
		parents = append(parents, node)
		return true
	})
	return findings, nil
}
