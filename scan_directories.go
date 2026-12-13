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
	if entry.Name() != "deps" && entry.Name() != "_build" {
		return false, nil
	}
	info, err := os.Stat(filepath.Join(filepath.Dir(path), "mix.exs"))
	if os.IsNotExist(err) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	return !info.IsDir(), nil
}
