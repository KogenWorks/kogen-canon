'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-go-unconditional-skipf-skipnow: ';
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
Then(P + 'the output has a line starting with {string}', function (prefix) {
  assert.ok(this.result.stdout.split('\n').some(l => l.startsWith(prefix)), `no line starts with ${prefix}\n${report(this.result)}`);
});
Then(P + 'the output has no line starting with {string}', function (prefix) {
  assert.ok(!this.result.stdout.split('\n').some(l => l.startsWith(prefix)), `a line starts with ${prefix}\n${report(this.result)}`);
});
Then(P + 'the output line {string} appears {int} time(s)', function (line, count) {
  assert.equal(this.result.stdout.split('\n').filter(l => l === line).length, count, report(this.result));
});
