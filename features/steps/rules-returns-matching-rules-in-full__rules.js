'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'rules-returns-matching-rules-in-full: ';

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'rules-full-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function ruleText(file) {
  return fs.readFileSync(path.join(process.cwd(), file), 'utf8');
}

function describe(run) {
  return `\nargs: ${run.args.join(' ')}\nexit ${run.status}\nstdout (${Buffer.byteLength(run.stdout)} bytes):\n${run.stdout}\nstderr:\n${run.stderr}`;
}

function last(world) {
  assert.ok(world.run, 'no kogen-canon rules run happened before this step');
  return world.run;
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

Given(P + 'a repository directory containing the empty files {string}', function (list) {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'rules-full-repo-'));
  for (const name of list.split(',').map((s) => s.trim())) fs.writeFileSync(path.join(this.repo, name), '');
});

When(P + 'I run kogen-canon rules for the files {string}', function (list) {
  const args = ['rules', ...list.split(',').map((s) => s.trim())];
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8', timeout: 20000 });
  this.run = { args, status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

When(P + 'I run kogen-canon rules on the repository directory with phase {string}', function (phase) {
  assert.ok(this.repo, 'no repository directory was given before this step');
  const args = ['rules', this.repo, '--phase', phase];
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8', timeout: 20000 });
  this.run = { args: ['rules', '<repo>', '--phase', phase], status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(P + 'the exit code is {int}', function (code) {
  const r = last(this);
  assert.strictEqual(r.status, code, `exit code${describe(r)}`);
});

Then(P + 'stdout is more than {int} bytes', function (min) {
  const r = last(this);
  const size = Buffer.byteLength(r.stdout);
  assert.ok(size > min, `stdout is ${size} bytes, want more than ${min}${describe(r)}`);
});

Then(P + 'stdout contains the complete text of the rule file {string}', function (file) {
  const r = last(this);
  assert.ok(r.stdout.includes(ruleText(file)), `stdout does not contain the complete text of ${file}${describe(r)}`);
});

Then(P + 'stdout contains no line of the rule file {string}', function (file) {
  const r = last(this);
  const out = r.stdout.split('\n');
  const hits = ruleText(file).split('\n').filter((l) => l !== '' && out.includes(l));
  assert.deepStrictEqual(hits, [], `stdout contains lines of ${file}${describe(r)}`);
});

Then(P + 'stdout equals the complete text of the rule files {string} in that order', function (list) {
  const r = last(this);
  const want = list.split(',').map((s) => s.trim()).map(ruleText).join('');
  assert.strictEqual(r.stdout, want, `stdout is not exactly the text of ${list}${describe(r)}`);
});
