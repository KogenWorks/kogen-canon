package main

import (
	"io/fs"
	"os"
	"path/filepath"
)

func skipScanDirectory(root, path string, entry fs.DirEntry) (bool, error) {
	if entry.Name() == ".git" || path == filepath.Join(root, ".kogen", "local") {
		return true, nil
	}
	marker := "mix.exs"
	if entry.Name() == "node_modules" {
		marker = "package.json"
	} else if entry.Name() != "deps" && entry.Name() != "_build" {
		return false, nil
	}
	info, err := os.Stat(filepath.Join(filepath.Dir(path), marker))
	if os.IsNotExist(err) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	if entry.Name() == "node_modules" {
		return info.Mode().IsRegular(), nil
	}
	return !info.IsDir(), nil
}
