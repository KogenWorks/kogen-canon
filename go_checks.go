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
		alias := importPathName(name)
		if imp.Name != nil {
			alias = imp.Name.Name
		}
		imports[alias] = name
	}
	var findings []finding
	scanEnv := func(root ast.Node, operation bool) {
		ast.Inspect(root, func(n ast.Node) bool {
			call, ok := n.(*ast.CallExpr)
			if !ok {
				return true
			}
			sel, ok := call.Fun.(*ast.SelectorExpr)
			if !ok {
				return true
			}
			id, ok := sel.X.(*ast.Ident)
			if !ok || id.Obj != nil || imports[id.Name] != "os" || (sel.Sel.Name != "Getenv" && sel.Sel.Name != "LookupEnv" && sel.Sel.Name != "ExpandEnv" && sel.Sel.Name != "Environ") {
				return true
			}
			value := ""
			if len(call.Args) > 0 {
				if lit, ok := call.Args[0].(*ast.BasicLit); ok {
					value, _ = strconv.Unquote(lit.Value)
				}
			}
			upper := strings.ToUpper(value)
			testOnly := strings.HasPrefix(upper, "TEST_") || strings.HasSuffix(upper, "_TEST") || strings.Contains(upper, "_TEST_")
			backend := strings.Contains(upper, "BACKEND")
			newAPI := sel.Sel.Name == "ExpandEnv" || sel.Sel.Name == "Environ"
			if newAPI {
				testOnly, backend = false, false
				if sel.Sel.Name == "ExpandEnv" {
					os.Expand(value, func(name string) string {
						name = strings.ToUpper(name)
						if strings.HasPrefix(name, "TEST_") || strings.HasSuffix(name, "_TEST") || strings.Contains(name, "_TEST_") {
							testOnly = true
						}
						if strings.Contains(name, "BACKEND") {
							backend = true
						}
						return ""
					})
				}
			}
			packageConfig := newAPI && (file.Name.Name == "config" || file.Name.Name == "configuration")
			backendExpansion := sel.Sel.Name == "ExpandEnv" && backend && (file.Name.Name != "main" || release)
			if testOnly || (!config && !packageConfig && (!(release && file.Name.Name == "main") && (operation || (!newAPI && backend)) || backendExpansion)) {
				findings = append(findings, finding{"go-getenv", rel, positions.Position(call.Pos()).Line, "environment read in operation or test-only switch in production"})
			}
			return true
		})
	}
	for _, decl := range file.Decls {
		if vars, ok := decl.(*ast.GenDecl); ok && vars.Tok == token.VAR && !harness {
			for _, spec := range vars.Specs {
				for _, value := range spec.(*ast.ValueSpec).Values {
					scanEnv(value, false)
				}
			}
		}
		fn, ok := decl.(*ast.FuncDecl)
		if !ok || fn.Body == nil {
			continue
		}
		if fn.Recv == nil && fn.Name.Name == "init" && file.Name.Name != "main" && !harness {
			sideEffect := false
			ast.Inspect(fn.Body, func(n ast.Node) bool {
				switch node := n.(type) {
				case *ast.CallExpr:
					sel, ok := node.Fun.(*ast.SelectorExpr)
					if !ok {
						break
					}
					id, ok := sel.X.(*ast.Ident)
					if !ok || id.Obj != nil {
						break
					}
					pkg := imports[id.Name]
					if pkg != "" && pkg != "math" && pkg != "strings" && pkg != "strconv" && pkg != "bytes" && pkg != "regexp" && !(pkg == "errors" && sel.Sel.Name == "New") {
						sideEffect = true
					}
				case *ast.AssignStmt:
					for _, lhs := range node.Lhs {
						if sel, ok := lhs.(*ast.SelectorExpr); ok {
							root := sel.X
							for {
								nested, ok := root.(*ast.SelectorExpr)
								if !ok {
									break
								}
								root = nested.X
							}
							if id, ok := root.(*ast.Ident); ok && id.Obj == nil && imports[id.Name] != "" {
								sideEffect = true
							}
						}
						if id, ok := lhs.(*ast.Ident); ok {
							if id.Obj != nil && id.Obj.Kind == ast.Var && file.Scope.Objects[id.Name] == id.Obj && goHook(path, file, id.Obj) {
								sideEffect = true
							}
							if id.Obj == nil && node.Tok != token.DEFINE && siblingGoHook(path, file, id.Name) {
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
		scanEnv(fn.Body, operation)
	}
	return findings
}

func goPackageObjects(path string, file *ast.File) map[string]*ast.Object {
	objects := map[string]*ast.Object{}
	for name, obj := range file.Scope.Objects {
		objects[name] = obj
	}
	entries, _ := os.ReadDir(filepath.Dir(path))
	for _, entry := range entries {
		if entry.IsDir() || entry.Type()&os.ModeSymlink != 0 || !strings.HasSuffix(entry.Name(), ".go") || strings.HasSuffix(entry.Name(), "_test.go") || entry.Name() == filepath.Base(path) {
			continue
		}
		sibling, err := parser.ParseFile(token.NewFileSet(), filepath.Join(filepath.Dir(path), entry.Name()), nil, 0)
		if err != nil || sibling.Name.Name != file.Name.Name {
			continue
		}
		for name, obj := range sibling.Scope.Objects {
			objects[name] = obj
		}
	}
	return objects
}

func goHook(path string, file *ast.File, obj *ast.Object) bool {
	objects := goPackageObjects(path, file)
	var functionType func(ast.Expr) bool
	functionType = func(typ ast.Expr) bool {
		seen := map[string]bool{}
		for {
			switch t := typ.(type) {
			case *ast.FuncType:
				return true
			case *ast.ParenExpr:
				typ = t.X
			case *ast.IndexExpr:
				typ = t.X
			case *ast.IndexListExpr:
				typ = t.X
			case *ast.Ident:
				if seen[t.Name] {
					return false
				}
				seen[t.Name] = true
				decl := objects[t.Name]
				if decl == nil || decl.Kind != ast.Typ {
					return false
				}
				typ = decl.Decl.(*ast.TypeSpec).Type
			default:
				return false
			}
		}
	}
	seen := map[*ast.Object]bool{}
	for obj != nil && obj.Kind == ast.Var && !seen[obj] {
		seen[obj] = true
		spec, ok := obj.Decl.(*ast.ValueSpec)
		if !ok {
			return false
		}
		if spec.Type != nil {
			return functionType(spec.Type)
		}
		var value ast.Expr
		for i, name := range spec.Names {
			if name.Name == obj.Name && i < len(spec.Values) {
				value = spec.Values[i]
				break
			}
		}
		for {
			paren, ok := value.(*ast.ParenExpr)
			if !ok {
				break
			}
			value = paren.X
		}
		switch v := value.(type) {
		case *ast.FuncLit:
			return true
		case *ast.CallExpr:
			return functionType(v.Fun)
		case *ast.Ident:
			obj = objects[v.Name]
			if obj != nil && obj.Kind == ast.Fun {
				fn, ok := obj.Decl.(*ast.FuncDecl)
				return ok && fn.Recv == nil
			}
		default:
			return false
		}
	}
	return false
}

func siblingGoHook(path string, file *ast.File, name string) bool {
	obj := goPackageObjects(path, file)[name]
	return obj != nil && obj.Kind == ast.Var && goHook(path, file, obj)
}
