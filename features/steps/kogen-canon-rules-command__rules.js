'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'kogen-canon-rules-command: ';

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-rules-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function lines(run) {
  return run.stdout.split('\n').filter((l) => l !== '');
}

function describe(run) {
  return `\nargs: ${run.args.join(' ')}\nexit ${run.status}\nstdout:\n${run.stdout}\nstderr:\n${run.stderr}`;
}

function last(world) {
  assert.ok(world.runs && world.runs.length > 0, 'no kogen-canon rules run happened before this step');
  return world.runs[world.runs.length - 1];
}

function nth(world, n) {
  assert.ok(world.runs && world.runs.length >= n, `run ${n} did not happen; runs so far: ${(world.runs || []).length}`);
  return world.runs[n - 1];
}

function ensureRepo(world) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-rules-repo-'));
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture repository containing only the file {string}', function (name) {
  ensureRepo(this);
  fs.writeFileSync(path.join(this.repo, name), '');
});

Given(P + 'a fixture repository containing neither go.mod nor mix.exs', function () {
  ensureRepo(this);
  fs.writeFileSync(path.join(this.repo, 'README.md'), 'fixture\n');
});

Given(P + 'a task file containing:', function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-rules-task-'));
  this.taskFile = path.join(this.taskDir, 'task.md');
  fs.writeFileSync(this.taskFile, text + '\n');
});

function run(world, args) {
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8', timeout: 20000 });
  world.runs = world.runs || [];
  world.runs.push({ args: ['rules', ...args.slice(1)].map((a) => (a === world.repo ? '<repo>' : a)), status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' });
}

When(P + 'I run kogen-canon rules on the repository with phase {string}', function (phase) {
  run(this, ['rules', this.repo, '--phase', phase]);
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', function (phase) {
  assert.ok(this.taskFile, 'no task file was given before this step');
  run(this, ['rules', this.repo, '--phase', phase, '--task', this.taskFile]);
});

Then(P + 'the exit code is {int}', function (code) {
  const r = last(this);
  assert.strictEqual(r.status, code, `exit code${describe(r)}`);
});

Then(P + 'stdout is empty', function () {
  const r = last(this);
  assert.strictEqual(r.stdout, '', `expected empty stdout${describe(r)}`);
});

Then(P + 'stdout is not empty and at most {int} bytes', function (max) {
  const r = last(this);
  const size = Buffer.byteLength(r.stdout);
  assert.ok(size > 0 && size <= max, `stdout is ${size} bytes, want 1..${max}${describe(r)}`);
});

Then(P + 'stdout has a Go rule line', function () {
  const r = last(this);
  const goRule = /^G[A-Z]\d+\. \S/;
  assert.ok(lines(r).some((l) => goRule.test(l)), `no line starting with a Go rule id (GT or GC, as in rules/go/*.md) in stdout${describe(r)}`);
});

Then(P + 'stdout has no line mentioning {string}', function (word) {
  const r = last(this);
  const hits = lines(r).filter((l) => l.toLowerCase().includes(word.toLowerCase()));
  assert.deepStrictEqual(hits, [], `lines mention ${word}${describe(r)}`);
});

Then(P + 'stdout has a line containing {string}', function (text) {
  const r = last(this);
  assert.ok(lines(r).some((l) => l.toLowerCase().includes(text.toLowerCase())), `no line contains ${text}${describe(r)}`);
});

Then(P + 'stdout has a line containing {string} and {string}', function (a, b) {
  const r = last(this);
  const hit = lines(r).some((l) => l.toLowerCase().includes(a.toLowerCase()) && l.toLowerCase().includes(b.toLowerCase()));
  assert.ok(hit, `no single line contains both ${a} and ${b}${describe(r)}`);
});

Then(P + 'stderr names {string}', function (word) {
  const r = last(this);
  assert.ok(r.stderr.includes(word), `stderr does not name ${word}${describe(r)}`);
});

Then(P + 'the first line printed by run {int} contains {string}', function (n, text) {
  const r = nth(this, n);
  const first = lines(r)[0];
  assert.ok(first !== undefined && first.includes(text), `first line of run ${n} does not contain ${text}${describe(r)}`);
});

Then(P + 'the first line printed by run {int} does not contain {string}', function (n, text) {
  const r = nth(this, n);
  const first = lines(r)[0];
  assert.ok(first !== undefined, `run ${n} printed no line${describe(r)}`);
  assert.ok(!first.includes(text), `first line of run ${n} contains ${text}${describe(r)}`);
});

Then(P + 'run {int} prints the same lines as run {int} in a different order', function (a, b) {
  const x = nth(this, a);
  const y = nth(this, b);
  assert.ok(lines(x).length > 1, `run ${a} printed fewer than two lines${describe(x)}`);
  assert.deepStrictEqual([...lines(x)].sort(), [...lines(y)].sort(), `run ${a} and run ${b} print different lines`);
  assert.notDeepStrictEqual(lines(x), lines(y), `run ${a} and run ${b} print the lines in the same order`);
});
