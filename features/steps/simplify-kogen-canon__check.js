'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'simplify-kogen-canon: ';
const REASON = 'direct model provider API or key reference';
let binary;

function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-simplify-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function providerFindings(stdout) {
  return stdout
    .split('\n')
    .filter(l => l.endsWith(' ' + REASON))
    .map(l => l.replace(/^\S+ (\S+:\d+) .+$/, '$1'));
}

function report(result) {
  return `status: ${result.status}\nstdout: ${result.stdout}\nstderr: ${result.stderr}`;
}

function writeFixture(world, name, content) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-simplify-fixture-'));
  const file = path.join(world.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content);
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

Given(P + 'the repository checkout', function () {
  this.root = process.cwd();
});

When(P + 'I inspect the repository Go files', function () {
  this.goFiles = fs.readdirSync(this.root).filter(f => f.endsWith('.go')).sort();
  this.goContents = {};
  for (const file of this.goFiles) {
    this.goContents[file] = fs.readFileSync(path.join(this.root, file), 'utf8');
  }
});

Then(P + 'none of these files exist:', function (table) {
  const existing = table
    .raw()
    .map(row => row[0])
    .filter(rel => fs.existsSync(path.join(this.root, rel)));
  assert.deepEqual(existing, [], `expected removed files to be absent, still present: ${existing.join(', ')}`);
});

Then(P + 'none of these symbols appear in any Go file:', function (table) {
  const symbols = table.raw().map(row => row[0]);
  const hits = [];
  for (const sym of symbols) {
    for (const file of this.goFiles) {
      if (this.goContents[file].includes(sym)) {
        hits.push(`${sym} in ${file}`);
      }
    }
  }
  assert.deepEqual(hits, [], `expected removed symbols to be absent, found: ${hits.join(', ')}`);
});

Given(P + 'a repository file {string} containing:', function (name, text) {
  writeFixture(this, name, text.replace(/\\n/g, '\n') + '\n');
});

Given(P + 'a repository file {string} with a UTF-8 BOM followed by:', function (name, text) {
  writeFixture(this, name, '\uFEFF' + text + '\n');
});

When(P + 'I run the check command', function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8', timeout: 20000 });
});

Then(P + 'the exit code is {int}', function (code) {
  assert.equal(this.result.status, code, report(this.result));
});

Then(P + 'the provider findings are exactly:', function (table) {
  const expected = table.raw().map(row => row[0]).sort();
  assert.deepEqual(providerFindings(this.result.stdout).sort(), expected, report(this.result));
});

Then(P + 'there are no provider findings', function () {
  assert.deepEqual(providerFindings(this.result.stdout), [], report(this.result));
});
