package main

import (
	"fmt"
	"os"
)

func main() {
	fmt.Fprintln(os.Stderr, "usage: kogen-canon check <repo-dir>")
	os.Exit(2)
}
