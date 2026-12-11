'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-checks-elixir-db-errors-config: ';
const FINDING = /^[a-z][a-z0-9-]* \S+:\d+ \S/;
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
When(P + 'I run the rules command for build', function () {
  this.result = spawnSync(build(), ['rules', this.repo, '--phase', 'build'], { encoding: 'utf8', timeout: 20000 });
});
Then(P + 'the exit code is {int}', function (code) {
  assert.equal(this.result.status, code, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the findings are exactly:', function (table) {
  const actual = this.result.stdout.split('\n').filter(l => FINDING.test(l)).map(l => l.replace(/^(\S+ \S+:\d+) .+$/, '$1')).sort();
  const expected = table.raw().map(row => row[0].trim()).sort();
  assert.deepEqual(actual, expected, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'there are no findings', function () {
  assert.deepEqual(this.result.stdout.split('\n').filter(l => FINDING.test(l)), [], this.result.stdout);
});
Then(P + 'the output contains the line {string}', function (line) {
  assert.ok(this.result.stdout.split('\n').includes(line), `missing line ${line}\nstdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'each check has one index row and is documented:', function (table) {
  const index = fs.readFileSync('INDEX.tsv', 'utf8').trimEnd().split('\n').map(l => l.split('\t'));
  const docs = fs.readFileSync('checks/elixir.md', 'utf8');
  for (const [id] of table.raw()) {
    assert.equal(index.filter(row => row[0] === `checks/elixir.md#${id}` && row[1] === 'elixir' && row[5] === 'check').length, 1, `missing or duplicated index row for ${id}`);
    assert.ok(docs.includes(id), `checks/elixir.md missing ${id}`);
  }
});
