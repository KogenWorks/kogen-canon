'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-check-through-repository-root-link: ';
const NO_TIMEOUT = { timeout: -1 };

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-root-link-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8' });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function base(world) {
  if (!world.base) {
    world.base = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-root-link-'));
    fs.mkdirSync(path.join(world.base, 'repo'));
    fs.mkdirSync(path.join(world.base, 'outside'));
  }
  return world.base;
}

function write(root, rel, content) {
  const file = path.join(root, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
}

function check(bin, dir) {
  const r = spawnSync(bin, ['check', dir], { encoding: 'utf8' });
  return { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
}

After(NO_TIMEOUT, function () {
  if (this.base) fs.rmSync(this.base, { recursive: true, force: true });
});

Given(P + 'the repository file {string} containing:', NO_TIMEOUT, function (rel, content) {
  write(path.join(base(this), 'repo'), rel, content);
});

Given(P + 'the file {string} outside the repository containing:', NO_TIMEOUT, function (rel, content) {
  write(path.join(base(this), 'outside'), rel, content);
});

Given(P + 'the repository entry {string} is a symbolic link to {string} outside the repository', NO_TIMEOUT, function (rel, target) {
  const link = path.join(base(this), 'repo', rel);
  fs.mkdirSync(path.dirname(link), { recursive: true });
  fs.symlinkSync(path.join(this.base, 'outside', target), link);
});

When(P + 'I run kogen-canon check on the repository directory and on a symbolic link to it', NO_TIMEOUT, function () {
  const bin = builtBinary();
  const repo = path.join(base(this), 'repo');
  const link = path.join(this.base, 'link');
  fs.symlinkSync(repo, link);
  this.physical = check(bin, repo);
  this.linked = check(bin, link);
});

Then(P + 'the physical run exits {int} with standard output:', NO_TIMEOUT, function (status, expected) {
  assert.strictEqual(this.physical.status, status, `physical run exit ${this.physical.status}, want ${status}\n${this.physical.stdout}${this.physical.stderr}`);
  assert.strictEqual(this.physical.stdout, expected + '\n', `physical run standard output\n${this.physical.stdout}\nwant\n${expected}\n`);
  assert.strictEqual(this.physical.stderr, '', `physical run standard error: ${this.physical.stderr}`);
});

Then(P + 'the symbolic link run has the same exit status, standard output and standard error as the physical run', NO_TIMEOUT, function () {
  assert.strictEqual(this.linked.status, this.physical.status, `symbolic link run exit ${this.linked.status}, physical run exit ${this.physical.status}\nlinked:\n${this.linked.stdout}${this.linked.stderr}`);
  assert.strictEqual(this.linked.stdout, this.physical.stdout, `symbolic link run standard output\n${this.linked.stdout}\nphysical run standard output\n${this.physical.stdout}`);
  assert.strictEqual(this.linked.stderr, this.physical.stderr, `symbolic link run standard error: ${this.linked.stderr}`);
});
