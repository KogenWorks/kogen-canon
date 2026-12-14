'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'check-go-package-env-initializers: ';
const T = { timeout: -1 };
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function findings(stdout, check) {
  return stdout.split('\n').filter(l => l.startsWith(check + ' ') && /:\d+ \S/.test(l)).map(l => l.replace(/^\S+ (\S+:\d+) .+$/, '$1'));
}
After(T, function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', T, function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-fixture-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});
When(P + 'I run the check command', T, function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8' });
});
Then(P + 'the {word} findings are exactly:', T, function (check, table) {
  const expected = table.raw().map(row => row[0]);
  assert.deepEqual(findings(this.result.stdout, check).sort(), expected.slice().sort(), `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'there are no {word} findings', T, function (check) {
  assert.deepEqual(findings(this.result.stdout, check), [], `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the exit code is {int}', T, function (code) {
  assert.equal(this.result.status, code, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the output contains the line {string}', T, function (line) {
  assert.ok(this.result.stdout.split('\n').includes(line), this.result.stdout);
});
