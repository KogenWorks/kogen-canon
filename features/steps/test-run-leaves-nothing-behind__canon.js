'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'test-run-leaves-nothing-behind: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cleanup-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function readLines(file) {
  return fs.readFileSync(file, 'utf8').replace(/\n$/, '').split('\n');
}

function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map((r) => r.split('\t'));
}

After(T, function () {
  if (this.repoDir) {
    fs.rmSync(this.repoDir, { recursive: true, force: true });
  }
  if (this.taskDir) {
    fs.rmSync(this.taskDir, { recursive: true, force: true });
  }
});

Given(P + 'a fixture repository with {string}', T, function (name) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cleanup-repo-'));
  const content = 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture, version: "0.1.0"]\nend\n';
  fs.writeFileSync(path.join(dir, name), content);
  this.repoDir = dir;
});

Given(P + 'a task file describing tests that start their own PostgreSQL and leave orphan processes behind', T, function () {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cleanup-task-'));
  this.taskDir = dir;
  this.taskFile = path.join(dir, 'task.txt');
  fs.writeFileSync(this.taskFile, 'Fix tests that start their own PostgreSQL and leave orphan processes behind.\n');
  this.unrelatedTaskFile = path.join(dir, 'unrelated.txt');
  fs.writeFileSync(this.unrelatedTaskFile, 'Adjust CSS padding on the landing page.\n');
});

When(P + 'I run kogen-canon rules on the repository for phases {string} and {string} with that task file', T, function (p1, p2) {
  assert.ok(this.repoDir, 'expected a fixture repository');
  assert.ok(this.taskFile, 'expected a task file');
  this.runs = {};
  for (const phase of [p1, p2]) {
    const r = spawnSync(builtBinary(), ['rules', this.repoDir, '--phase', phase, '--task', this.taskFile], { encoding: 'utf8' });
    this.runs[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  }
  const unrelated = spawnSync(builtBinary(), ['rules', this.repoDir, '--phase', 'build', '--task', this.unrelatedTaskFile], { encoding: 'utf8' });
  this.unrelatedBuild = { status: unrelated.status, stdout: unrelated.stdout || '', stderr: unrelated.stderr || '' };
});

Then(P + '{string} exists and covers after_suite order, owner-pid watcher, no process-group kill and SIGKILL verification', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  for (const literal of ['ExUnit.after_suite/1', 'pg_ctl', '-m immediate', 'kill -9', 'TMPDIR', 'postgres -D']) {
    assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
  }
  assert.match(text, /last[- ]registered first/i, `${file} must state callbacks run last-registered first`);
  assert.match(text, /SIGKILL/i, `${file} must mention SIGKILL`);
  assert.match(text, /watcher/i, `${file} must describe an owner-pid watcher`);
  assert.match(text, /owner/i, `${file} must name the owner pid`);
  assert.match(text, /process group/i, `${file} must forbid ending a whole process group`);
  assert.match(text, /(not acceptable|never|do not|don't|must not)[^.\n]*process group|process group[^.\n]*(not acceptable|never|must not)/i, `${file} must explicitly prohibit ending a process group`);
  assert.match(text, /10\s*s/i, `${file} must specify the 10 s verification window`);
  assert.match(text, /unrelated/i, `${file} must verify an unrelated folder in TMPDIR remains present`);
});

Then(P + '{string} defines rule {string} requiring cleanup on every exit including SIGKILL and naming {string}', T, function (file, id, recipeName) {
  const lines = readLines(file);
  const line = lines.find((l) => l.startsWith(`- ${id}. `));
  assert.ok(line, `${file} has no rule line starting with "- ${id}. "`);
  assert.ok(line.includes(recipeName), `${id} in ${file} must name ${recipeName}: ${line}`);
  assert.match(line, /PostgreSQL/i, `${id} in ${file} must mention PostgreSQL: ${line}`);
  assert.match(line, /SIGKILL/i, `${id} in ${file} must mention SIGKILL: ${line}`);
  assert.match(line, /(folder|dir)/i, `${id} in ${file} must require removing its folder: ${line}`);
  assert.match(line, /process/i, `${id} in ${file} must mention processes: ${line}`);
});

Then(P + '{string} keeps its five existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + 'phase {string} exits 0 and prints {string} and {string}', T, function (phase, rulePrefix, recipePrefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n');
  assert.ok(lines.some((l) => l.startsWith(rulePrefix)), `phase ${phase} printed no line starting with ${JSON.stringify(rulePrefix)}; stdout:\n${run.stdout}`);
  assert.ok(lines.some((l) => l.startsWith(recipePrefix)), `phase ${phase} printed no line starting with ${JSON.stringify(recipePrefix)}; stdout:\n${run.stdout}`);
});

Then(P + 'phase {string} exits 0, prints {string} and prints no line starting with {string}', T, function (phase, breachPrefix, forbiddenPrefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n');
  assert.ok(lines.some((l) => l.startsWith(breachPrefix)), `phase ${phase} printed no line starting with ${JSON.stringify(breachPrefix)}; stdout:\n${run.stdout}`);
  const forbidden = lines.filter((l) => l.startsWith(forbiddenPrefix));
  assert.deepEqual(forbidden, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(forbiddenPrefix)}`);
});

Then(P + 'phase {string} with an unrelated task prints {string} and omits {string}', T, function (phase, rulePrefix, recipePrefix) {
  assert.equal(phase, 'build');
  const run = this.unrelatedBuild;
  assert.ok(run, 'unrelated build was not run');
  assert.equal(run.status, 0, `unrelated build exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `unrelated build unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n');
  assert.ok(lines.some((l) => l.startsWith(rulePrefix)), `unrelated build printed no line starting with ${JSON.stringify(rulePrefix)}`);
  assert.ok(!lines.some((l) => l.startsWith(recipePrefix)), `unrelated build unexpectedly printed ${JSON.stringify(recipePrefix)}`);
});

Then(P + 'INDEX.tsv has a row for {string} with stack {string}, globs {string}, kind {string} and the exact file byte count', T, function (file, stack, globs, kind) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
  assert.equal(row[2], globs, `${file} globs is ${row[2]}, want ${globs}`);
  assert.ok(row[3] && row[3].trim().length > 0, `${file} keywords must be non-empty`);
  assert.equal(row[5], kind, `${file} kind is ${row[5]}, want ${kind}`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
});

Then(P + 'INDEX.tsv keeps the row of {string} with stack {string}, globs {string}, keywords {string}, kind {string} and the exact file byte count', T, function (file, stack, globs, keywords, kind) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack changed`);
  assert.equal(row[2], globs, `${file} globs changed`);
  assert.equal(row[3], keywords, `${file} keywords changed`);
  assert.equal(row[5], kind, `${file} kind changed`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
});

Then(P + '{string} has a table row for {string} and keeps rows for {string}', T, function (file, newId, keptList) {
  const lines = readLines(file);
  const newRow = lines.find((l) => new RegExp(`^\\|\\s*${newId}\\s*\\|\\s*\\S.*\\|$`).test(l));
  assert.ok(newRow, `${file} has no table row for ${newId}`);
  for (const id of keptList.split(',').map((s) => s.trim())) {
    const keptRow = lines.find((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(keptRow, `${file} lost table row for ${id}`);
  }
});
