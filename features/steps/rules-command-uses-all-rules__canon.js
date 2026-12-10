'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'rules-command-uses-all-rules: ';

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'rules-all-bin-'));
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
  return `\nargs: ${run.args.join(' ')}\nexit ${run.status}\nstdout (${Buffer.byteLength(run.stdout)} bytes):\n${run.stdout}\nstderr:\n${run.stderr}`;
}

function last(world) {
  assert.ok(world.runs && world.runs.length > 0, 'no kogen-canon rules run happened before this step');
  return world.runs[world.runs.length - 1];
}

function ensureRepo(world) {
  if (!world.repo) world.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'rules-all-repo-'));
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture repository with the empty file {string}', function (name) {
  ensureRepo(this);
  fs.writeFileSync(path.join(this.repo, name), '');
});

Given(P + 'a fixture repository with the file {string} containing:', function (name, text) {
  ensureRepo(this);
  fs.writeFileSync(path.join(this.repo, name), text + '\n');
});

Given(P + 'a task file containing:', function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'rules-all-task-'));
  this.taskFile = path.join(this.taskDir, 'task.md');
  fs.writeFileSync(this.taskFile, text + '\n');
});

function run(world, args) {
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8', timeout: 20000 });
  world.runs = world.runs || [];
  world.runs.push({
    args: args.map((a) => (a === world.repo ? '<repo>' : a === world.taskFile ? '<task>' : a)),
    status: r.status,
    stdout: r.stdout || '',
    stderr: r.stderr || '',
  });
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

Then(P + 'stdout is not empty and at most {int} bytes', function (max) {
  const r = last(this);
  const size = Buffer.byteLength(r.stdout);
  assert.ok(size > 0 && size <= max, `stdout is ${size} bytes, want 1..${max}${describe(r)}`);
});

Then(P + 'stdout has a line containing {string}', function (text) {
  const r = last(this);
  assert.ok(lines(r).some((l) => l.includes(text)), `no stdout line contains ${JSON.stringify(text)}${describe(r)}`);
});

Then(P + 'stdout has no line containing {string}', function (text) {
  const r = last(this);
  const hits = lines(r).filter((l) => l.includes(text));
  assert.deepStrictEqual(hits, [], `stdout lines contain ${JSON.stringify(text)}${describe(r)}`);
});

Then(P + 'the check ids appear in stdout in the order {string}', function (list) {
  const r = last(this);
  const ids = list.split(',').map((s) => s.trim());
  const found = lines(r).map((l) => ids.find((id) => new RegExp(`(^|[^a-z-])${id}([^a-z-]|$)`).test(l))).filter(Boolean);
  const firsts = found.filter((id, i) => found.indexOf(id) === i);
  assert.deepStrictEqual(firsts, ids, `check ids in stdout line order are ${JSON.stringify(firsts)}, want ${JSON.stringify(ids)}${describe(r)}`);
});
