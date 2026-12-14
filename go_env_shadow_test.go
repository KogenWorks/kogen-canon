package main

import (
	"fmt"
	"path/filepath"
	"reflect"
	"testing"
)

func TestGoEnvShadowedOS(t *testing.T) {
	tests := []struct{ name, imp, alias string }{
		{"default", `"os"`, "os"},
		{"renamed", `sysos "os"`, "sysos"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			source := fmt.Sprintf(`package service
import %s
type env interface { Getenv(string) string; LookupEnv(string) (string, bool) }
func Handle(%s env) { _ = %s.Getenv("X"); _, _ = %s.LookupEnv("TEST_FLAG") }
func Read(fake env) { %s := fake; _ = %s.Getenv("BACKEND"); _, _ = %s.LookupEnv("BACKEND") }
func Serve() { _ = %s.Getenv("URL"); _, _ = %s.LookupEnv("URL") }
func Switches() { _ = %s.Getenv("TEST_FLAG"); _, _ = %s.LookupEnv("BACKEND") }
`, tc.imp, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias, tc.alias)
			const path = "service/env.go"
			root := fixture(t, map[string]string{path: source})
			var lines []int
			for _, f := range checkGoProduction(filepath.Join(root, path), path) {
				if f.check == "go-getenv" {
					lines = append(lines, f.line)
				}
			}
			want := []int{6, 6, 7, 7}
			if !reflect.DeepEqual(lines, want) {
				t.Errorf("got lines %v want %v", lines, want)
			}
		})
	}
}
