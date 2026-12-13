'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'respect-elixir-blocks-in-database-checks: ';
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
function found(stdout, id) {
  return stdout.split('\n').filter(l => l.startsWith(id + ' ') && /:\d+ \S/.test(l)).map(l => l.replace(/^\S+ (\S+:\d+) .+$/, '$1'));
}
After({ timeout: -1 }, function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', { timeout: -1 }, function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-fixture-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});
When(P + 'I run the check command', { timeout: -1 }, function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8' });
});
Then(P + 'the exit code is {int}', { timeout: -1 }, function (code) {
  assert.equal(this.result.status, code, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the per-test-db findings are exactly:', { timeout: -1 }, function (table) {
  const expected = table.raw().map(row => row[0].trim()).sort();
  assert.deepEqual(found(this.result.stdout, 'per-test-db').sort(), expected, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the handwritten-test-db findings are exactly:', { timeout: -1 }, function (table) {
  const expected = table.raw().map(row => row[0].trim()).sort();
  assert.deepEqual(found(this.result.stdout, 'handwritten-test-db').sort(), expected, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'there are no handwritten-test-db findings', { timeout: -1 }, function () {
  assert.deepEqual(found(this.result.stdout, 'handwritten-test-db'), [], `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
