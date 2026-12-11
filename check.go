package main

import (
	"go/ast"
	"go/parser"
	"go/token"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
)

type finding struct {
	check, file string
	line        int
	reason      string
}

func checkRepository(root string) ([]finding, []string, error) {
	var findings []finding
	var checks []string
	_, goErr := os.Stat(filepath.Join(root, "go.mod"))
	_, exErr := os.Stat(filepath.Join(root, "mix.exs"))
	if goErr == nil {
		checks = append(checks, "go-test-fixed-sleep", "go-unconditional-skip", "go-getenv", "go-init")
	}
	if exErr == nil {
		checks = append(checks, "exunit-serial-without-reason", "elixir-env-in-lib", "per-test-db", "swallowed-errors", "home-config-defaults")
	}
	listed := map[string]bool{}
	if exErr == nil {
		data, err := os.ReadFile(filepath.Join(root, "test", "serial_reasons.txt"))
		if err != nil && !os.IsNotExist(err) {
			return nil, nil, err
		}
		for _, line := range strings.Split(string(data), "\n") {
			fields := strings.Fields(line)
			if len(fields) > 0 && !strings.HasPrefix(fields[0], "#") {
				listed[fields[0]] = true
			}
		}
	}
	tests := map[string]string{}
	err := filepath.WalkDir(root, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if entry.IsDir() {
			if entry.Name() == ".git" {
				return filepath.SkipDir
			}
			return nil
		}
		rel, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}
		rel = filepath.ToSlash(rel)
		if goErr == nil && strings.HasSuffix(rel, "_test.go") {
			found, err := checkGo(path, rel)
			if err != nil {
				return err
			}
			findings = append(findings, found...)
		} else if goErr == nil && strings.HasSuffix(rel, ".go") {
			findings = append(findings, checkGoProduction(path, rel)...)
		}
		if exErr == nil && ((strings.HasPrefix(rel, "test/") && (strings.HasSuffix(rel, ".ex") || strings.HasSuffix(rel, ".exs"))) || (strings.HasPrefix(rel, "lib/") && strings.HasSuffix(rel, ".ex")) || rel == "config/runtime.exs") {
			data, err := os.ReadFile(path)
			if err != nil {
				return err
			}
			source := string(data)
			if strings.HasPrefix(rel, "test/") {
				tests[rel] = source
				if strings.HasSuffix(rel, "_test.exs") {
					findings = append(findings, checkExUnit(rel, source, listed[rel])...)
				}
			} else if rel == "config/runtime.exs" {
				findings = append(findings, checkHomeConfig(rel, source)...)
			} else {
				findings = append(findings, checkElixirEnv(rel, source)...)
				findings = append(findings, checkSwallowed(rel, source)...)
			}
		}
		return nil
	})
	if err == nil {
		helpers := dbHelpers(tests)
		for path, source := range tests {
			if strings.HasSuffix(path, "_test.exs") {
				findings = append(findings, checkPerTestDB(path, source, helpers)...)
			}
		}
	}
	return findings, checks, err
}

func checkGo(path, rel string) ([]finding, error) {
	positions := token.NewFileSet()
	file, err := parser.ParseFile(positions, path, nil, 0)
	if err != nil {
		return nil, err
	}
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
					if receiver.Name == "time" && selector.Sel.Name == "Sleep" {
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
					if receiver.Name == "t" && selector.Sel.Name == "Skip" {
						conditional := false
						for _, parent := range parents {
							if _, ok := parent.(*ast.IfStmt); ok {
								conditional = true
							}
						}
						if !conditional {
							check, reason = "go-unconditional-skip", "t.Skip outside an if statement"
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
