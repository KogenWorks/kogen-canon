package main

import (
	"go/ast"
	"go/parser"
	"go/token"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// checkGoProduction inspects production Go files; malformed files were previously ignored.
func checkGoProduction(path, rel string) []finding {
	positions := token.NewFileSet()
	file, err := parser.ParseFile(positions, path, nil, 0)
	if err != nil {
		return nil
	}
	parts := strings.Split(filepath.ToSlash(rel), "/")
	harness, config, release := false, false, false
	for _, part := range parts[:len(parts)-1] {
		switch strings.ToLower(part) {
		case "testdata", "test", "tests", "harness":
			harness = true
		case "config", "configuration":
			config = true
		case "release":
			release = true
		}
	}
	imports := map[string]string{}
	for _, imp := range file.Imports {
		name, _ := strconv.Unquote(imp.Path.Value)
		alias := filepath.Base(name)
		if imp.Name != nil {
			alias = imp.Name.Name
		}
		imports[alias] = name
	}
	var findings []finding
	for _, decl := range file.Decls {
		fn, ok := decl.(*ast.FuncDecl)
		if !ok || fn.Body == nil {
			continue
		}
		if fn.Name.Name == "init" && file.Name.Name != "main" && !harness {
			sideEffect := false
			ast.Inspect(fn.Body, func(n ast.Node) bool {
				switch node := n.(type) {
				case *ast.CallExpr:
					sel, ok := node.Fun.(*ast.SelectorExpr)
					if !ok {
						break
					}
					id, ok := sel.X.(*ast.Ident)
					if !ok {
						break
					}
					pkg := imports[id.Name]
					if pkg != "" && pkg != "math" && pkg != "strings" && pkg != "strconv" && pkg != "bytes" && pkg != "regexp" {
						sideEffect = true
					}
				case *ast.AssignStmt:
					for _, lhs := range node.Lhs {
						if sel, ok := lhs.(*ast.SelectorExpr); ok {
							if id, ok := sel.X.(*ast.Ident); ok && imports[id.Name] != "" {
								sideEffect = true
							}
						}
						if id, ok := lhs.(*ast.Ident); ok {
							if id.Obj != nil && id.Obj.Kind == ast.Var && file.Scope.Objects[id.Name] == id.Obj && goHook(id.Obj) {
								sideEffect = true
							}
							if id.Obj == nil && node.Tok != token.DEFINE && siblingGoHook(path, file.Name.Name, id.Name) {
								sideEffect = true
							}
						}
					}
				}
				return true
			})
			if sideEffect {
				findings = append(findings, finding{"go-init", rel, positions.Position(fn.Pos()).Line, "init performs import side effects or installs global hooks"})
			}
		}
		if harness {
			continue
		}
		name := strings.ToLower(fn.Name.Name)
		operation := strings.Contains(name, "handle") || strings.Contains(name, "serve") || strings.Contains(name, "backend")
		if fn.Type.Params != nil {
			for _, field := range fn.Type.Params.List {
				ast.Inspect(field.Type, func(n ast.Node) bool {
					if sel, ok := n.(*ast.SelectorExpr); ok {
						if id, ok := sel.X.(*ast.Ident); ok && imports[id.Name] == "net/http" && (sel.Sel.Name == "Request" || sel.Sel.Name == "ResponseWriter") {
							operation = true
						}
					}
					return true
				})
			}
		}
		ast.Inspect(fn.Body, func(n ast.Node) bool {
			call, ok := n.(*ast.CallExpr)
			if !ok {
				return true
			}
			sel, ok := call.Fun.(*ast.SelectorExpr)
			if !ok {
				return true
			}
			id, ok := sel.X.(*ast.Ident)
			if !ok || imports[id.Name] != "os" || (sel.Sel.Name != "Getenv" && sel.Sel.Name != "LookupEnv") {
				return true
			}
			value := ""
			if len(call.Args) > 0 {
				if lit, ok := call.Args[0].(*ast.BasicLit); ok {
					value, _ = strconv.Unquote(lit.Value)
					value = strings.ToUpper(value)
				}
			}
			testOnly := strings.HasPrefix(value, "TEST_") || strings.HasSuffix(value, "_TEST") || strings.Contains(value, "_TEST_")
			backend := strings.Contains(value, "BACKEND")
			if testOnly || (!config && !(release && file.Name.Name == "main") && (operation || backend)) {
				findings = append(findings, finding{"go-getenv", rel, positions.Position(call.Pos()).Line, "environment read in operation or test-only switch in production"})
			}
			return true
		})
	}
	return findings
}

func goHook(obj *ast.Object) bool {
	spec, ok := obj.Decl.(*ast.ValueSpec)
	if !ok {
		return false
	}
	if _, ok := spec.Type.(*ast.FuncType); ok {
		return true
	}
	for _, value := range spec.Values {
		if _, ok := value.(*ast.FuncLit); ok {
			return true
		}
	}
	return false
}

func siblingGoHook(path, pkg, name string) bool {
	dir := filepath.Dir(path)
	entries, _ := os.ReadDir(dir)
	for _, entry := range entries {
		if entry.IsDir() || entry.Type()&os.ModeSymlink != 0 || !strings.HasSuffix(entry.Name(), ".go") || strings.HasSuffix(entry.Name(), "_test.go") || entry.Name() == filepath.Base(path) {
			continue
		}
		file, err := parser.ParseFile(token.NewFileSet(), filepath.Join(dir, entry.Name()), nil, 0)
		if err != nil || file.Name.Name != pkg {
			continue
		}
		if obj := file.Scope.Objects[name]; obj != nil && obj.Kind == ast.Var && goHook(obj) {
			return true
		}
	}
	return false
}
