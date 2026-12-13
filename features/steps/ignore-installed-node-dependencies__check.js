'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'ignore-installed-node-dependencies: ';
const PHASES = ['build', 'review', 'doctor'];
const NO_TIMEOUT = { timeout: -1 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'ignore-node-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], { cwd: process.cwd(), encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function repository(world) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'ignore-node-repo-'));
  return world.repo;
}

function write(world, rel, content) {
  const file = path.join(repository(world), rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
}

function execute(args) {
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8' });
  return { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
}

function report(label, r) {
  return `${label}: exit ${r.status}\nstdout:\n${r.stdout}\nstderr:\n${r.stderr}`;
}

function run(world, n) {
  assert.ok(world.runs && world.runs[n - 1], `run ${n} has not happened`);
  return world.runs[n - 1];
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

When(P + 'I remove the repository directory {string}', NO_TIMEOUT, function (rel) {
  fs.rmSync(path.join(repository(this), rel), { recursive: true });
});

When(P + 'I run kogen-canon check and rules for the build, review and doctor phases on the repository', NO_TIMEOUT, function () {
  const repo = repository(this);
  const result = { check: execute(['check', repo]), rules: {} };
  for (const phase of PHASES) result.rules[phase] = execute(['rules', repo, '--phase', phase]);
  this.runs = (this.runs || []).concat([result]);
});

Then(P + 'the check of every run exits {int}', NO_TIMEOUT, function (status) {
  this.runs.forEach((r, i) => {
    assert.strictEqual(r.check.status, status, report(`kogen-canon check of run ${i + 1}`, r.check));
    assert.strictEqual(r.check.stderr, '', report(`kogen-canon check of run ${i + 1}`, r.check));
  });
});

Then(P + 'the check standard output of every run is empty', NO_TIMEOUT, function () {
  this.runs.forEach((r, i) => assert.strictEqual(r.check.stdout, '', report(`kogen-canon check of run ${i + 1}`, r.check)));
});

Then(P + 'the check of run {int} exits {int} with standard output exactly:', NO_TIMEOUT, function (n, status, expected) {
  const r = run(this, n).check;
  assert.strictEqual(r.status, status, report(`kogen-canon check of run ${n}`, r));
  assert.strictEqual(r.stderr, '', report(`kogen-canon check of run ${n}`, r));
  assert.strictEqual(r.stdout, expected + '\n', report(`kogen-canon check of run ${n}`, r));
});

Then(P + 'the rules answer of every phase of every run is not empty', NO_TIMEOUT, function () {
  this.runs.forEach((run, i) => {
    for (const phase of PHASES) {
      const r = run.rules[phase];
      assert.strictEqual(r.status, 0, report(`rules ${phase} of run ${i + 1}`, r));
      assert.notStrictEqual(r.stdout, '', report(`rules ${phase} of run ${i + 1}`, r));
    }
  });
});

Then(P + 'the check and rules output of run {int} equals that of run {int}', NO_TIMEOUT, function (a, b) {
  const first = run(this, a);
  const second = run(this, b);
  assert.deepStrictEqual(second.check, first.check, `check of run ${b} differs from run ${a}\n${report(`run ${a}`, first.check)}\n${report(`run ${b}`, second.check)}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual(second.rules[phase], first.rules[phase], `rules ${phase} of run ${b} differs from run ${a} (${first.rules[phase].stdout.length} bytes against ${second.rules[phase].stdout.length} bytes)`);
  }
});

Then(P + 'the rules answer of run {int} differs from that of run {int} in every phase', NO_TIMEOUT, function (a, b) {
  const first = run(this, a);
  const second = run(this, b);
  for (const phase of PHASES) {
    assert.notStrictEqual(second.rules[phase].stdout, first.rules[phase].stdout, `rules ${phase} of run ${b} equals run ${a} (${first.rules[phase].stdout.length} bytes)`);
  }
});
