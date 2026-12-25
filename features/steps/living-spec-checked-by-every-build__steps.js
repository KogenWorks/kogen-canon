const assert = require('assert');
const fs = require('fs');
const path = require('path');
const { execFileSync, spawnSync } = require('child_process');
const { Given, When, Then } = require('@cucumber/cucumber');

function snapshotTree(dir) {
  if (!fs.existsSync(dir)) {
    return null;
  }
  const entries = [];
  function walk(current) {
    const items = fs.readdirSync(current, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
    for (const item of items) {
      const full = path.join(current, item.name);
      const rel = path.relative(dir, full);
      if (item.isDirectory()) {
        entries.push(`D:${rel}`);
        walk(full);
      } else {
        const stat = fs.lstatSync(full);
        entries.push(`F:${rel}:${stat.size}:${stat.mtimeMs}`);
      }
    }
  }
  walk(dir);
  return entries.join('\n');
}

function gitStatusSpec(root) {
  try {
    return execFileSync('git', ['status', '--porcelain', '--', 'spec'], { cwd: root, encoding: 'utf8' });
  } catch {
    return '';
  }
}

Given('living-spec-checked-by-every-build: the repository root is available', function () {
  this.repoRoot = process.cwd();
  assert.ok(fs.existsSync(path.join(this.repoRoot, 'go.mod')), 'expected go.mod at repository root');
});

Then('living-spec-checked-by-every-build: the living specification layout and Quint explanation exist', function () {
  const root = this.repoRoot;
  const requiredFiles = [
    'spec/README.md',
    'spec/prose/01-check.md',
    'spec/prose/02-rules.md',
    'spec/features/01-check.feature',
    'spec/features/02-rules.feature',
    'spec/gherkin_test.go',
    'spec/spec_test.go',
    'spec/check.sh',
  ];
  for (const rel of requiredFiles) {
    const full = path.join(root, rel);
    assert.ok(fs.existsSync(full) && fs.statSync(full).isFile(), `expected regular file ${rel}`);
  }

  const readme = fs.readFileSync(path.join(root, 'spec/README.md'), 'utf8');
  assert.match(readme, /no Quint model/i, 'spec/README.md must state plainly that no Quint model is included');
  assert.ok(readme.includes('sh spec/check.sh'), 'spec/README.md must document sh spec/check.sh');

  const checkProse = fs.readFileSync(path.join(root, 'spec/prose/01-check.md'), 'utf8');
  const checkFeature = fs.readFileSync(path.join(root, 'spec/features/01-check.feature'), 'utf8');
  for (let i = 1; i <= 7; i++) {
    const id = `CHK-${i}`;
    assert.ok(checkProse.includes(id), `spec/prose/01-check.md must define ${id}`);
    assert.ok(checkFeature.includes(`@${id}`), `spec/features/01-check.feature must cover @${id}`);
  }

  const rulesProse = fs.readFileSync(path.join(root, 'spec/prose/02-rules.md'), 'utf8');
  const rulesFeature = fs.readFileSync(path.join(root, 'spec/features/02-rules.feature'), 'utf8');
  for (let i = 1; i <= 7; i++) {
    const id = `RUL-${i}`;
    assert.ok(rulesProse.includes(id), `spec/prose/02-rules.md must define ${id}`);
    assert.ok(rulesFeature.includes(`@${id}`), `spec/features/02-rules.feature must cover @${id}`);
  }

  for (const goFile of ['spec/gherkin_test.go', 'spec/spec_test.go']) {
    const text = fs.readFileSync(path.join(root, goFile), 'utf8');
    const firstLine = text.split('\n')[0].trim();
    assert.strictEqual(firstLine, '//go:build spec', `${goFile} must start with //go:build spec`);
    assert.ok(!text.includes('TODO'), `${goFile} must not contain TODO`);
  }

  const checkSh = fs.readFileSync(path.join(root, 'spec/check.sh'), 'utf8');
  assert.ok(checkSh.includes('go vet -tags spec ./spec'), 'spec/check.sh must run go vet -tags spec ./spec');
  assert.ok(
    checkSh.includes('GOFLAGS=-trimpath go test -count=1 -tags spec ./spec'),
    'spec/check.sh must run GOFLAGS=-trimpath go test -count=1 -tags spec ./spec'
  );
});

When('living-spec-checked-by-every-build: the living specification script is run', function () {
  const root = this.repoRoot;
  const scriptPath = path.join(root, 'spec/check.sh');
  const specDir = path.join(root, 'spec');
  this.specRun = {
    exists: fs.existsSync(scriptPath),
    executable: false,
    beforeTree: snapshotTree(specDir),
    beforeGit: gitStatusSpec(root),
    status: null,
    stdout: '',
    stderr: '',
    afterTree: null,
    afterGit: '',
  };
  if (!this.specRun.exists) {
    return;
  }
  try {
    fs.accessSync(scriptPath, fs.constants.X_OK);
    this.specRun.executable = true;
  } catch {
    this.specRun.executable = false;
  }
  const res = spawnSync('sh', ['spec/check.sh'], { cwd: root, encoding: 'utf8' });
  this.specRun.status = res.status;
  this.specRun.stdout = res.stdout || '';
  this.specRun.stderr = res.stderr || '';
  this.specRun.afterTree = snapshotTree(specDir);
  this.specRun.afterGit = gitStatusSpec(root);
});

Then('living-spec-checked-by-every-build: the living specification passes cleanly without modifying spec', function () {
  assert.ok(this.specRun && this.specRun.exists, 'expected spec/check.sh to exist');
  assert.ok(this.specRun.executable, 'expected spec/check.sh to be executable (mode 0755)');
  const combined = `${this.specRun.stdout}\n${this.specRun.stderr}`;
  assert.strictEqual(
    this.specRun.status,
    0,
    `expected sh spec/check.sh to exit 0, got ${this.specRun.status}\n${combined}`
  );
  assert.ok(!combined.includes('[no test files]'), `expected spec tests to execute, got:\n${combined}`);
  assert.match(combined, /^ok\s+\S+\/spec\b/m, `expected passing go test summary for ./spec, got:\n${combined}`);
  assert.strictEqual(
    this.specRun.afterTree,
    this.specRun.beforeTree,
    'expected sh spec/check.sh to leave spec/ files unchanged'
  );
  assert.strictEqual(
    this.specRun.afterGit,
    this.specRun.beforeGit,
    `expected sh spec/check.sh to leave git status --porcelain -- spec unchanged (before=${JSON.stringify(this.specRun.beforeGit)}, after=${JSON.stringify(this.specRun.afterGit)})`
  );
});

Then('living-spec-checked-by-every-build: the project configuration registers the spec check after go-test', function () {
  const configPath = path.join(this.repoRoot, '.kogen/project.yaml');
  const content = fs.readFileSync(configPath, 'utf8');
  const expectedBlock = [
    '    - name: go-test',
    "      run: 'GOFLAGS=-trimpath go test ./...'",
    '    - name: spec',
    "      run: 'sh spec/check.sh'",
  ].join('\n');
  assert.ok(
    content.includes(expectedBlock),
    `expected .kogen/project.yaml to register spec running sh spec/check.sh directly after go-test:\n${content}`
  );
});
