'use strict';
const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'elixir-duplicates-after-sigils: ';
const NO_TIMEOUT = { timeout: -1 };
let binaryDir;

function binary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'elixir-sigils-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], { cwd: process.cwd(), encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function lines(text) {
  return text.split('\n').filter((l) => l !== '');
}

function findingLines(stdout) {
  return lines(stdout).filter((l) => /^[a-z-]+ \S+:\d+ /.test(l));
}

function report(world) {
  const r = world.result;
  return `exit: ${r.status} signal: ${r.signal} error: ${r.error}\nstdout:\n${r.stdout}\nstderr:\n${r.stderr}`;
}

After(NO_TIMEOUT, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
  binaryDir = undefined;
});

Given(P + 'the repository file {string} contains:', NO_TIMEOUT, function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'elixir-sigils-repo-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(P + 'I run the check command', NO_TIMEOUT, function () {
  const r = spawnSync(binary(), ['check', this.repo], { encoding: 'utf8' });
  this.result = { status: r.status, signal: r.signal, error: r.error, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(P + 'the check finished with exit code {int}', NO_TIMEOUT, function (code) {
  assert.equal(this.result.status, code, report(this));
});

Then(P + 'the findings are exactly:', NO_TIMEOUT, function (text) {
  assert.deepEqual(findingLines(this.result.stdout), lines(text), report(this));
});

Then(P + 'there are no findings', NO_TIMEOUT, function () {
  assert.deepEqual(findingLines(this.result.stdout), [], report(this));
});

Then(P + 'the count line of duplicate-code-block reports {int}', NO_TIMEOUT, function (count) {
  const counts = lines(this.result.stdout).filter((l) => l.startsWith('duplicate-code-block: '));
  assert.deepEqual(counts, [`duplicate-code-block: ${count}`], report(this));
});
