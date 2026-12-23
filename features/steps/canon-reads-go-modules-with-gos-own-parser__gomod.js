'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-reads-go-modules-with-gos-own-parser: ';
const KEY = 'canonReadsGoModulesWithGosOwnParser';
const LONG = { timeout: 110000 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gomod-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], {
      cwd: process.cwd(),
      encoding: 'utf8',
      timeout: 100000,
    });
    assert.ifError(r.error);
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function state(world) {
  if (!world[KEY] || typeof world[KEY] !== 'object' || !world[KEY].repo) {
    const repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gomod-repo-'));
    world[KEY] = { repo, rules: null, check: null };
  }
  return world[KEY];
}

function fmt(label, r) {
  return `${label}: exit ${r.status}\nstdout:\n${r.stdout}\nstderr:\n${r.stderr}`;
}

After(function () {
  const s = this[KEY];
  if (s && typeof s === 'object' && typeof s.repo === 'string') {
    fs.rmSync(s.repo, { recursive: true, force: true });
  }
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a fixture file {string} containing:', function (rel, content) {
  const file = path.join(state(this).repo, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content.replace(/\\n/g, '\n').replace(/\\t/g, '\t') + '\n');
});

Given(P + 'an empty fixture file {string}', function (rel) {
  const file = path.join(state(this).repo, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, '');
});

When(P + 'I run kogen-canon rules on the fixture for phase {string}', LONG, function (phase) {
  const s = state(this);
  const r = spawnSync(builtBinary(), ['rules', s.repo, '--phase', phase], {
    encoding: 'utf8',
    timeout: 20000,
  });
  assert.ifError(r.error);
  s.rules = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

When(P + 'I run kogen-canon check on the fixture', LONG, function () {
  const s = state(this);
  const r = spawnSync(builtBinary(), ['check', s.repo], {
    encoding: 'utf8',
    timeout: 20000,
  });
  assert.ifError(r.error);
  s.check = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(P + 'it exits 0 with no stdout line starting with {string}', function (prefix) {
  const r = state(this).rules;
  assert.ok(r, 'rules has not been run');
  assert.equal(r.status, 0, fmt('rules', r));
  assert.equal(r.stderr, '', fmt('rules', r));
  const hits = r.stdout.split('\n').filter((line) => line.startsWith(prefix));
  assert.deepEqual(hits, [], `unexpected lines starting with ${prefix}\n${fmt('rules', r)}`);
});

Then(P + 'it exits 0 with a stdout line starting with {string}', function (prefix) {
  const r = state(this).rules;
  assert.ok(r, 'rules has not been run');
  assert.equal(r.status, 0, fmt('rules', r));
  assert.equal(r.stderr, '', fmt('rules', r));
  const hit = r.stdout.split('\n').some((line) => line.startsWith(prefix));
  assert.ok(hit, `expected a stdout line starting with ${prefix}\n${fmt('rules', r)}`);
});

Then(P + 'check exits 1 and reports provider finding {string}', function (location) {
  const r = state(this).check;
  assert.ok(r, 'check has not been run');
  assert.equal(r.status, 1, fmt('check', r));
  assert.equal(r.stderr, '', fmt('check', r));
  const want = `go-direct-provider-api ${location} direct model provider API or key reference`;
  assert.ok(r.stdout.split('\n').includes(want), `missing finding ${want}\n${fmt('check', r)}`);
});

Then(P + 'rules exits 2 with empty stdout and stderr naming {string}', function (name) {
  const r = state(this).rules;
  assert.ok(r, 'rules has not been run');
  assert.equal(r.status, 2, fmt('rules', r));
  assert.equal(r.stdout, '', fmt('rules', r));
  assert.ok(r.stderr.includes(name), `stderr does not name ${name}\n${fmt('rules', r)}`);
});

Then(P + 'check exits 2 with empty stdout and stderr naming {string}', function (name) {
  const r = state(this).check;
  assert.ok(r, 'check has not been run');
  assert.equal(r.status, 2, fmt('check', r));
  assert.equal(r.stdout, '', fmt('check', r));
  assert.ok(r.stderr.includes(name), `stderr does not name ${name}\n${fmt('check', r)}`);
});

function walkGoFiles(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === '.git' || entry.name === '.kogen' || entry.name === 'node_modules') continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walkGoFiles(full, out);
    else if (entry.isFile() && entry.name.endsWith('.go')) out.push(full);
  }
  return out;
}

Then(P + 'goDep and goModule are absent and no non-test Go file applies a regexp to go.mod content', function () {
  const root = process.cwd();
  const goFiles = walkGoFiles(root);
  const symbolHits = [];
  const regexHits = [];
  let usesModfile = false;

  for (const full of goFiles) {
    const rel = path.relative(root, full);
    const src = fs.readFileSync(full, 'utf8');
    if (/\b(goDep|goModule)\b/.test(src)) {
      symbolHits.push(rel);
    }
    if (rel.endsWith('_test.go')) continue;
    if (src.includes('"golang.org/x/mod/modfile"') && src.includes('modfile.Parse(')) {
      usesModfile = true;
    }
    // Check that no non-test Go file compiles or applies a regexp for go.mod content.
    const lines = src.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (!/regexp\.(MustCompile|Compile|Match)/.test(line)) continue;
      const isMixDep = line.includes('ecto') && line.includes('postgrex');
      const isMajorVersion = line.includes('^v([2-9]|[1-9][0-9]+)$');
      if (!isMixDep && !isMajorVersion) {
        regexHits.push(`${rel}:${i + 1}: ${line.trim()}`);
      }
    }
  }

  assert.deepEqual(symbolHits, [], `goDep or goModule still present in: ${symbolHits.join(', ')}`);
  assert.deepEqual(regexHits, [], `unexpected regexp in non-test Go file:\n${regexHits.join('\n')}`);
  assert.ok(usesModfile, 'expected non-test Go code to import "golang.org/x/mod/modfile" and call modfile.Parse(');
});

Then(P + 'go.mod requires {string}, go.sum exists, and no vendor directory exists', function (modPath) {
  const root = process.cwd();
  const gomod = fs.readFileSync(path.join(root, 'go.mod'), 'utf8');
  assert.ok(gomod.includes(modPath), `go.mod does not require ${modPath}:\n${gomod}`);
  assert.ok(fs.existsSync(path.join(root, 'go.sum')), 'go.sum is missing');
  assert.ok(!fs.existsSync(path.join(root, 'vendor')), 'vendor directory must not exist');
});

Then(P + 'make check passes in the repository', LONG, function () {
  const r = spawnSync('make', ['check'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.ifError(r.error);
  assert.equal(r.status, 0, `make check exit ${r.status}:\n${r.stdout}${r.stderr}`);
});
