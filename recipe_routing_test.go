package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestIndependentRecipeRouting(t *testing.T) {
	for _, tc := range []struct {
		name               string
		files              map[string]string
		ecto, pg, cucumber bool
	}{
		{"studio", map[string]string{"mix.exs": "[{:phoenix, x}, {:ecto_sql, x}, {:postgrex, x}]", "scripts/cucumber-tools.sh": "@cucumber/cucumber/bin/cucumber.js"}, true, true, true},
		{"go", map[string]string{"cli/go.mod": "module app\nrequire (\n github.com/jackc/pgx/v5 v5.2.0\n github.com/cucumber/godog v0.14.0\n)\n"}, false, true, true},
		{"go single-line and indirect", map[string]string{"go.mod": "module app\nrequire github.com/lib/pq v1.10.9\nrequire github.com/cucumber/godog v0.14.0 // indirect\n"}, false, true, true},
		{"go quoted require", map[string]string{"go.mod": "module app\nrequire \"github.com/lib/pq\" v1.10.9\n"}, false, true, false},
		{"go pgx unversioned", map[string]string{"go.mod": "module app\nrequire github.com/jackc/pgx v3.6.2+incompatible // indirect\n"}, false, true, false},
		{"go exclude replace comment", map[string]string{"go.mod": "module app\n// require github.com/lib/pq v1.10.9\nexclude (\n\tgithub.com/lib/pq v1.10.9\n)\nreplace github.com/jackc/pgx/v5 v5.2.0 => example.com/other v1.0.0\n"}, false, false, false},
		{"go module-less require", map[string]string{"go.mod": "require github.com/lib/pq v1.10.9\n"}, false, true, false},
		{"ecto only", map[string]string{"mix.exs": "{:ecto, x} # {:postgrex, x}"}, true, false, false},
		{"node", map[string]string{"package.json": `{"dependencies":{"pg":"8"},"devDependencies":{"@cucumber/cucumber":"11"}}`}, false, true, true},
		{"unrelated", map[string]string{"go.mod": "module app\n// github.com/lib/pq v1.0.0", "package.json": "{}", "node_modules/a/package.json": `{"dependencies":{"pg":"8"}}`, ".kogen/local/package.json": `{"dependencies":{"@cucumber/cucumber":"11"}}`}, false, false, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := fixture(t, tc.files)
			task := filepath.Join(t.TempDir(), "task")
			build := func(s string) string {
				if err := os.WriteFile(task, []byte(s), 0600); err != nil {
					t.Fatal(err)
				}
				return strings.Join(rulesRun(t, root, "--phase", "build", "--task", task), "\n")
			}
			out := build("Parallelize slow suite and diagnose deadlocks")
			for name, want := range map[string]bool{"isolate-sandbox-owners": tc.ecto, "diagnose-deadlocks": tc.pg, "diagnose-lock-contention": tc.pg, "reuse-migrated-test-databases": tc.pg, "parallelize-acceptance-scenarios": tc.cucumber, "isolate-worker-state": tc.cucumber, "diagnose-slow-test-suite": true, "measure-test-suite-improvements": true, "share-expensive-test-preparation": true, "parallelize-independent-tests": true, "parallelize-slow-exunit-suite": tc.ecto} {
				if strings.Contains(out, "Recipe "+name+":") != want {
					t.Errorf("%s want %t", name, want)
				}
			}
			for _, prompt := range []string{"Investigate an ExclusiveLock in test setup", "Remove a fixture table lock", "Investigate a test trigger"} {
				got := build(prompt)
				if strings.Contains(got, "Recipe diagnose-lock-contention:") != tc.pg {
					t.Errorf("%q should route lock guidance only for PostgreSQL", prompt)
				}
				if tc.pg && !strings.Contains(got, "pg_locks") {
					t.Errorf("%q missing the fixture lock diagnostic", prompt)
				}
			}
			race := build("Test a write race")
			if strings.Contains(race, "Recipe isolate-sandbox-owners:") != tc.ecto {
				t.Error("write race should route the Ecto owner recipe only for Ecto")
			}
			css := build("Adjust CSS padding")
			if strings.Contains(css, "Recipe ") || !strings.Contains(css, "AT1.") {
				t.Fatal("CSS should retain rules without test recipes")
			}
			review := strings.Join(rulesRun(t, root, "--phase", "review", "--task", task), "\n")
			if strings.Contains(review, "Recipe ") || !strings.Contains(review, "Breach: AT1.") {
				t.Fatal("review must keep breaches only")
			}
		})
	}
}
