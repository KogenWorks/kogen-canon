'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-skip-vendored-mix-build-copies: ';
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-skip-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function lines(text) {
  return text.split('\n').filter(l => l !== '');
}
function findingLines(stdout) {
  return lines(stdout).filter(l => /^[a-z-]+ \S+:\d+ /.test(l));
}
function report(world) {
  return `exit: ${world.result.status} signal: ${world.result.signal} error: ${world.result.error}\nstdout: ${world.result.stdout}\nstderr: ${world.result.stderr}`;
}
After(function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'the repository file(s) {string} contain(s):', function (names, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-skip-fixture-'));
  for (const name of names.split(',').map(n => n.trim())) {
    const file = path.join(this.repo, name);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, text + '\n');
  }
});
When(P + 'I run the check command', function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8', timeout: 60000 });
});
Then(P + 'the check finished with exit code {int}', function (code) {
  assert.equal(this.result.status, code, report(this));
});
Then(P + 'there are no findings', function () {
  assert.deepEqual(findingLines(this.result.stdout), [], report(this));
});
Then(P + 'the findings are exactly, in this order:', function (text) {
  assert.deepEqual(findingLines(this.result.stdout), lines(text), report(this));
});
Then(P + 'the count line of {word} reports {int}', function (check, count) {
  const counts = lines(this.result.stdout).filter(l => l.startsWith(check + ': '));
  assert.deepEqual(counts, [`${check}: ${count}`], report(this));
});
