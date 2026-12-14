'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFile } = require('node:child_process');
const P = 'canon-exunit-bracketed-async-spaces: ';
let binary;
function run(file, args) {
  return new Promise(resolve => {
    execFile(file, args, { encoding: 'utf8' }, (error, stdout, stderr) => {
      resolve({ status: error ? (typeof error.code === 'number' ? error.code : -1) : 0, stdout, stderr });
    });
  });
}
async function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-bin-'));
    const target = path.join(dir, 'kogen-canon');
    const r = await run('go', ['build', '-o', target, '.']);
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
    binary = target;
  }
  return binary;
}
function findings(stdout) {
  return stdout.split('\n').filter(l => /^\S+ \S+:\d+ \S/.test(l)).map(l => l.replace(/^(\S+) (\S+:\d+) .+$/, '$1 $2'));
}
function writeFixture(world, name, text) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-fixture-'));
  const file = path.join(world.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
}
After({ timeout: -1 }, async function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});
Given(P + 'a repository file {string} containing:', { timeout: -1 }, async function (name, text) {
  writeFixture(this, name, text);
});
Given(P + 'a repository file {string} containing, with <TAB> as a tab character:', { timeout: -1 }, async function (name, text) {
  writeFixture(this, name, text.replaceAll('<TAB>', '\t'));
});
When(P + 'I run the check command', { timeout: -1 }, async function () {
  this.result = await run(await build(), ['check', this.repo]);
});
Then(P + 'the exit code is {int}', { timeout: -1 }, async function (code) {
  assert.equal(this.result.status, code, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the findings are exactly:', { timeout: -1 }, async function (table) {
  const expected = table.raw().map(row => row[0].trim()).sort();
  assert.deepEqual(findings(this.result.stdout).sort(), expected, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'there are no findings', { timeout: -1 }, async function () {
  assert.deepEqual(findings(this.result.stdout), [], `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the existing Go test {word} passes', { timeout: -1 }, async function (name) {
  const r = await run('go', ['test', '-run', `^${name}$`, '-v', '.']);
  assert.equal(r.status, 0, `go test -run ^${name}$ exited ${r.status}: ${r.stdout}${r.stderr}`);
  assert.match(r.stdout, new RegExp(`^--- PASS: ${name} \\(`, 'm'), `${name} did not report PASS (absent, skipped or ran zero times): ${r.stdout}${r.stderr}`);
});
