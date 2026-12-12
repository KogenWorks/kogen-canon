'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-index-duplicate-blocks: ';
const GENERATED_LINES = 50000;
const CHECK_TIMEOUT_MS = 8000;
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-index-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function lines(stdout) {
  return stdout.split('\n').filter(l => l !== '');
}
function report(world) {
  return `exit: ${world.result.status} signal: ${world.result.signal} error: ${world.result.error}\nstdout: ${world.result.stdout}\nstderr: ${world.result.stderr}`;
}
function write(world, name, text) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-index-fixture-'));
  const file = path.join(world.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
}
After(function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', function (name, text) {
  write(this, name, text + '\n');
});
Given(P + 'a repository file {string} with many distinct lines after these lines:', function (name, text) {
  const tag = name.replace(/[^a-z0-9]/g, '_');
  let body = text + '\n';
  for (let i = 0; i < GENERATED_LINES; i++) body += `  value_${tag}_${String(i).padStart(6, '0')} = compute_something(${i})\n`;
  write(this, name, body);
});
When(P + 'I run the check command', function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8', timeout: CHECK_TIMEOUT_MS, maxBuffer: 1 << 26 });
});
Then(P + 'the check finished with exit code {int}', function (code) {
  assert.equal(this.result.status, code, report(this));
});
Then(P + 'the duplicate findings are, in this order:', function (text) {
  const found = lines(this.result.stdout).filter(l => l.startsWith('duplicate-code-block '));
  assert.deepEqual(found, lines(text), report(this));
});
Then(P + 'there are no duplicate findings', function () {
  const found = lines(this.result.stdout).filter(l => l.startsWith('duplicate-code-block '));
  assert.deepEqual(found, [], report(this));
});
Then(P + 'the duplicate check count line reports {int}', function (count) {
  const counts = lines(this.result.stdout).filter(l => /^duplicate-code-block: \d+$/.test(l));
  assert.deepEqual(counts, [`duplicate-code-block: ${count}`], report(this));
});
