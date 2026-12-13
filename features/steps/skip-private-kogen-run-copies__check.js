'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'skip-private-kogen-run-copies: ';
const PHASES = ['build', 'review', 'doctor'];
const NO_TIMEOUT = { timeout: -1 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'skip-private-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], { cwd: process.cwd(), encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function repository(world) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'skip-private-repo-'));
  return world.repo;
}

function write(world, rel, content) {
  const file = path.join(repository(world), rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
}

function report(label, r) {
  return `${label}: exit ${r.status}\nstdout:\n${r.stdout}\nstderr:\n${r.stderr}`;
}

After(NO_TIMEOUT, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

Given(P + 'the repository file {string} containing:', NO_TIMEOUT, function (rel, content) {
  write(this, rel, content);
});

Given(P + 'the repository files {string} containing:', NO_TIMEOUT, function (rels, content) {
  for (const rel of rels.split(',').map((r) => r.trim())) write(this, rel, content);
});

When(P + 'I run kogen-canon check on the repository', NO_TIMEOUT, function () {
  const r = spawnSync(builtBinary(), ['check', repository(this)], { encoding: 'utf8' });
  this.check = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

When(P + 'I run kogen-canon rules for the build, review and doctor phases on the repository', NO_TIMEOUT, function () {
  this.rules = {};
  for (const phase of PHASES) {
    const r = spawnSync(builtBinary(), ['rules', repository(this), '--phase', phase], { encoding: 'utf8' });
    this.rules[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  }
});

Then(P + 'the check exits {int}', NO_TIMEOUT, function (status) {
  assert.strictEqual(this.check.status, status, report('kogen-canon check', this.check));
  assert.strictEqual(this.check.stderr, '', report('kogen-canon check', this.check));
});

Then(P + 'the check standard output is empty', NO_TIMEOUT, function () {
  assert.strictEqual(this.check.stdout, '', report('kogen-canon check', this.check));
});

Then(P + 'the check standard output is exactly:', NO_TIMEOUT, function (expected) {
  assert.strictEqual(this.check.stdout, expected + '\n', report('kogen-canon check', this.check));
});

Then(P + 'the rules answer of every phase is empty', NO_TIMEOUT, function () {
  for (const phase of PHASES) {
    const r = this.rules[phase];
    assert.strictEqual(r.status, 0, report(`rules ${phase}`, r));
    assert.strictEqual(r.stdout, '', report(`rules ${phase}`, r));
  }
});

Then(P + 'the rules answer of every phase is not empty', NO_TIMEOUT, function () {
  for (const phase of PHASES) {
    const r = this.rules[phase];
    assert.strictEqual(r.status, 0, report(`rules ${phase}`, r));
    assert.notStrictEqual(r.stdout, '', report(`rules ${phase}`, r));
  }
});
