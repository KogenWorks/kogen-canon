'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'oban-on-sqlite-recipe: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-oban-sqlite-bin-'));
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
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-oban-sqlite-repo-'));
  const content = 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture, version: "0.1.0"]\nend\n';
  fs.writeFileSync(path.join(dir, name), content);
  this.repoDir = dir;
});

Given(P + 'a task file about adding Oban to a SQLite app', T, function () {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-oban-sqlite-task-'));
  this.taskDir = dir;
  this.taskFile = path.join(dir, 'task.txt');
  fs.writeFileSync(this.taskFile, 'Add Oban background jobs to an Elixir app backed by SQLite.\n');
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

Then(P + '{string} exists and contains the required setup steps', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  for (const literal of ['Oban.Engines.Lite', 'ecto_sqlite3', 'Oban.Migration.up()', 'jason', 'busy_timeout: 5000', 'Oban.Notifiers.PG']) {
    assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
  }
  assert.match(text, /jason[^\n]*dependen|dependen[^\n]*jason/i, `${file} must explain adding jason as a dependency`);
});

Then(P + '{string} lists the verified behaviours and what was not verified', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  assert.match(text, /schedul/i, `${file} must list scheduling as a verified behaviour`);
  assert.match(text, /queue limits?/i, `${file} must list queue limits as a verified behaviour`);
  assert.match(text, /cancel/i, `${file} must list cancel as a verified behaviour`);
  assert.match(text, /restart/i, `${file} must list restart survival as a verified behaviour`);
  assert.match(text, /retry/i, `${file} must list retry as a verified behaviour`);
  assert.match(text, /discard/i, `${file} must list discard as a verified behaviour`);
  assert.match(text, /unique/i, `${file} must list unique jobs as a verified behaviour`);
  const unverifiedLines = text.split('\n').filter((l) => /not verified|unverified/i.test(l)).join('\n');
  assert.ok(unverifiedLines.length > 0, `${file} must state what was not verified`);
  assert.match(unverifiedLines, /Oban Web/i, `${file} must state Oban Web is not verified`);
  assert.match(unverifiedLines, /(shared|one\b[^.\n]*file)[^.\n]*load|load[^.\n]*(shared|one\b[^.\n]*file)|shared[- ]file/i, `${file} must state shared-file load is not verified`);
  assert.match(unverifiedLines, /default notifier/i, `${file} must state the default notifier is not verified`);
});

Then(P + '{string} keeps its existing rules unchanged:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual, expected, `${file} changed from its existing rules`);
});

Then(P + 'phase {string} exits 0 and prints a {string} line containing {string}', T, function (phase, prefix, substring) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  assert.ok(line.includes(substring), `phase ${phase} line ${JSON.stringify(line)} does not contain ${JSON.stringify(substring)}`);
});

Then(P + 'phase {string} exits 0 and prints no line starting with {string}', T, function (phase, forbiddenPrefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const forbidden = run.stdout.split('\n').filter((l) => l.startsWith(forbiddenPrefix));
  assert.deepEqual(forbidden, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(forbiddenPrefix)}`);
});

Then(P + 'phase {string} with an unrelated task exits 0 and omits {string}', T, function (phase, recipePrefix) {
  assert.equal(phase, 'build');
  const run = this.unrelatedBuild;
  assert.ok(run, 'unrelated build was not run');
  assert.equal(run.status, 0, `unrelated build exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `unrelated build unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n');
  assert.ok(!lines.some((l) => l.startsWith(recipePrefix)), `unrelated build unexpectedly printed ${JSON.stringify(recipePrefix)}`);
});

Then(P + 'INDEX.tsv has a row for {string} with stack {string}, globs {string}, kind {string}, exact file byte size and keywords including {string}, {string}, {string} and {string}', T, function (file, stack, globs, kind, kw1, kw2, kw3, kw4) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
  assert.equal(row[2], globs, `${file} globs is ${row[2]}, want ${globs}`);
  assert.equal(row[5], kind, `${file} kind is ${row[5]}, want ${kind}`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  const keywords = row[3].split(',').map((k) => k.trim().toLowerCase());
  for (const kw of [kw1, kw2, kw3, kw4]) {
    assert.ok(keywords.includes(kw.toLowerCase()), `${file} keywords ${JSON.stringify(row[3])} missing ${JSON.stringify(kw)}`);
  }
});
