'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-make-check-runs-all-steps: ';
function describe(world) {
  return `\nexit ${world.result.status}\nstdout:\n${world.result.stdout}\nstderr:\n${world.result.stderr}`;
}
After(function () { if (this.copy) fs.rmSync(this.copy, { recursive: true, force: true }); });
Given(P + 'a temporary copy of the repository', function () {
  this.copy = fs.mkdtempSync(path.join(os.tmpdir(), 'make-check-copy-'));
  const skip = new Set(['.git', path.join('.kogen', 'local')]);
  fs.cpSync(process.cwd(), this.copy, {
    recursive: true,
    filter: (src) => !skip.has(path.relative(process.cwd(), src)),
  });
});
Given(P + 'the copy has a file {string} containing:', function (name, text) {
  const file = path.join(this.copy, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});
When(P + 'I run make check in the copy', function () {
  this.result = spawnSync('make', ['check'], { cwd: this.copy, encoding: 'utf8', timeout: 100000 });
  assert.equal(this.result.error, undefined, `make check did not run: ${this.result.error}`);
});
Then(P + 'the exit code is zero', function () {
  assert.equal(this.result.status, 0, `exit code${describe(this)}`);
});
Then(P + 'the exit code is not zero', function () {
  assert.notEqual(this.result.status, 0, `exit code${describe(this)}`);
});
Then(P + 'the output contains the line {string}', function (line) {
  const lines = (this.result.stdout + this.result.stderr).split('\n');
  assert.ok(lines.includes(line), `missing line ${JSON.stringify(line)}${describe(this)}`);
});
Then(P + 'the output has no line {string}', function (line) {
  const lines = (this.result.stdout + this.result.stderr).split('\n');
  assert.ok(!lines.includes(line), `unexpected line ${JSON.stringify(line)}${describe(this)}`);
});
Then(P + 'the output contains the text {string}', function (text) {
  assert.ok((this.result.stdout + this.result.stderr).includes(text), `missing text ${JSON.stringify(text)}${describe(this)}`);
});
