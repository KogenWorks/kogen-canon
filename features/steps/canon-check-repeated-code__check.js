'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-check-repeated-code: ';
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
function lines(stdout) {
  return stdout.split('\n').filter(l => l !== '');
}
function duplicatePairs(stdout) {
  const pairs = [];
  for (const line of lines(stdout)) {
    const m = /^([a-z][a-z0-9-]*) (\S+:\d+) (.+)$/.exec(line);
    if (!m || !m[1].includes('duplicate')) continue;
    const second = /(\S+:\d+)/.exec(m[3]);
    assert.ok(second, `finding names one location only: ${line}`);
    pairs.push(`${m[2]} ${second[1]}`);
  }
  return pairs;
}
function report(world) {
  return `stdout: ${world.result.stdout}\nstderr: ${world.result.stderr}`;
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
When(P + 'I run the rules command with phase {string}', function (phase) {
  this.result = spawnSync(build(), ['rules', this.repo, '--phase', phase], { encoding: 'utf8', timeout: 20000 });
});
Then(P + 'the exit code is {int}', function (code) {
  assert.equal(this.result.status, code, report(this));
});
Then(P + 'the duplicate findings are exactly:', function (table) {
  const expected = table.raw().map(row => row[0]).sort();
  assert.deepEqual(duplicatePairs(this.result.stdout).sort(), expected, report(this));
});
Then(P + 'there are no duplicate findings', function () {
  assert.deepEqual(duplicatePairs(this.result.stdout), [], report(this));
});
Then(P + 'the duplicate check count line reports {int}', function (count) {
  const counts = lines(this.result.stdout).filter(l => /^[a-z0-9-]*duplicate[a-z0-9-]*: \d+$/.test(l));
  assert.equal(counts.length, 1, `want one duplicate check count line; ${report(this)}`);
  assert.equal(counts[0].replace(/^.*: /, ''), String(count), report(this));
});
Then(P + 'the rules output has a line saying duplicated code blocks belong in a shared reusable module before extracting a library', function () {
  const found = lines(this.result.stdout).filter(l => {
    const t = l.toLowerCase();
    return t.includes('duplicated code blocks') && t.includes('shared reusable module') && t.includes('library');
  });
  assert.ok(found.length >= 1, `no rule line about duplicated code blocks; ${report(this)}`);
});
Then(P + 'the rules output lists one duplicate check with 0 real problems', function () {
  const found = lines(this.result.stdout).filter(l => /^Check: [a-z0-9-]*duplicate[a-z0-9-]* \(0 real problems\)$/.test(l));
  assert.equal(found.length, 1, `want exactly one duplicate Check line; ${report(this)}`);
});
