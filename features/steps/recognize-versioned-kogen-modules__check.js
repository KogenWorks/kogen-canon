'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'recognize-versioned-kogen-modules: ';
const CHECK = 'go-direct-provider-api';
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function providerFindings(stdout) {
  return stdout.split('\n').filter(l => l.startsWith(CHECK + ' ') && /^\S+ \S+:\d+ \S/.test(l)).map(l => l.replace(/^\S+ (\S+:\d+) .+$/, '$1'));
}
function report(result) {
  return `stdout: ${result.stdout}\nstderr: ${result.stderr}`;
}
After(function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-fixture-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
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
Then(P + 'the go-direct-provider-api count is {int}', function (count) {
  const lines = this.result.stdout.split('\n').filter(l => l.startsWith(CHECK + ': '));
  assert.deepEqual(lines, [`${CHECK}: ${count}`], report(this.result));
});
