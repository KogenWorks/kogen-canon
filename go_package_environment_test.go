package main

import (
	"fmt"
	"reflect"
	"testing"
)

func TestGoPackageEnvironment(t *testing.T) {
	tests := []struct {
		name, source string
		want         []string
	}{
		{"aliased test switch", "import o \"os\"\nvar x = o.Getenv(\"TEST_FLAG\")\n", []string{"library/file.go:3"}},
		{"two-value backend lookup", "import \"os\"\nvar x, ok = os.LookupEnv(\"BACKEND\")\n", []string{"library/file.go:3"}},
		{"grouped declarations", "import \"os\"\nvar (\n first = os.Getenv(\"TEST_FIRST\")\n color = os.Getenv(\"COLOR\")\n second, ok = os.LookupEnv(\"BACKEND\")\n both = os.Getenv(\"TEST_A\") + os.Getenv(\"B_TEST\")\n middle = os.Getenv(\"A_TEST_B\")\n)\n", []string{"library/file.go:4", "library/file.go:6", "library/file.go:7", "library/file.go:7", "library/file.go:8"}},
		{"ordinary read", "import \"os\"\nvar color = os.Getenv(\"COLOR\")\n", nil},
		{"function read in operation", "import \"os\"\nvar color = os.Getenv(\"COLOR\")\nfunc Load() string { return os.Getenv(\"COLOR\") }\nfunc Handle() string { return os.Getenv(\"URL\") }\n", []string{"library/file.go:5"}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			root := fixture(t, map[string]string{"go.mod": "module sample\n", "library/file.go": "package library\n" + tc.source})
			got, _, err := checkRepository(root)
			if err != nil {
				t.Fatal(err)
			}
			var locations []string
			for _, f := range got {
				if f.check == "go-getenv" {
					locations = append(locations, fmt.Sprintf("%s:%d", f.file, f.line))
				}
			}
			if !reflect.DeepEqual(locations, tc.want) {
				t.Errorf("locations: %v; expected %v", locations, tc.want)
			}
		})
	}
}

func TestGoPackageEnvironmentExemptions(t *testing.T) {
	t.Parallel()
	root := fixture(t, map[string]string{
		"go.mod":                   "module sample\n",
		"config/config.go":         "package config\nimport \"os\"\nvar backend = os.Getenv(\"BACKEND\")\nvar test = os.Getenv(\"TEST_CONFIG\")\n",
		"cmd/release/main.go":      "package main\nimport \"os\"\nvar backend = os.Getenv(\"BACKEND\")\nvar test = os.Getenv(\"TEST_RELEASE\")\nfunc main() {}\n",
		"testdata/harness/main.go": "package main\nimport \"os\"\nvar test = os.Getenv(\"TEST_HARNESS\")\nfunc main() {}\n",
	})
	got, _, err := checkRepository(root)
	if err != nil {
		t.Fatal(err)
	}
	var locations []string
	for _, f := range got {
		if f.check == "go-getenv" {
			locations = append(locations, fmt.Sprintf("%s:%d", f.file, f.line))
		}
	}
	want := []string{"cmd/release/main.go:4", "config/config.go:4"}
	if !reflect.DeepEqual(locations, want) {
		t.Errorf("locations: %v; expected %v", locations, want)
	}
}
