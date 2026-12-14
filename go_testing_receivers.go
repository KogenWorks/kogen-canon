package main

import "go/ast"

func testingParameters(file *ast.File, imports map[string]string) map[*ast.Object]bool {
	parameters := map[*ast.Object]bool{}
	ast.Inspect(file, func(node ast.Node) bool {
		var fields *ast.FieldList
		switch fn := node.(type) {
		case *ast.FuncDecl:
			fields = fn.Type.Params
		case *ast.FuncLit:
			fields = fn.Type.Params
		}
		if fields == nil {
			return true
		}
		for _, field := range fields.List {
			typ := field.Type
			pointer := false
			if star, ok := typ.(*ast.StarExpr); ok {
				typ = star.X
				pointer = true
			}
			selector, ok := typ.(*ast.SelectorExpr)
			if !ok {
				continue
			}
			pkg, ok := selector.X.(*ast.Ident)
			if !ok || pkg.Obj != nil || imports[pkg.Name] != "testing" {
				continue
			}
			name := selector.Sel.Name
			if !(pointer && (name == "T" || name == "B" || name == "F") || !pointer && name == "TB") {
				continue
			}
			for _, ident := range field.Names {
				parameters[ident.Obj] = true
			}
		}
		return true
	})
	return parameters
}
