'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'scope-query-counts-in-async-tests: ';
const T = { timeout: -1 };
const RECIPE = 'recipes/elixir/parallelize-slow-exunit-suite.md';
const PREFIX = 'Recipe parallelize-slow-exunit-suite: ';
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-scope-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function squash(text) {
  return text.split(/\s+/).filter(Boolean).join(' ');
}
function recipeLine(world) {
  const line = world.stdout.split('\n').find(l => l.startsWith(PREFIX));
  assert.ok(line, `no stdout line starts with ${JSON.stringify(PREFIX)}; stdout:\n${world.stdout}`);
  return line;
}
After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});
Given(P + 'a fixture repository with the empty file {string}', T, function (name) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-scope-repo-'));
  fs.writeFileSync(path.join(this.repo, name), '');
});
Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-scope-task-'));
  this.task = path.join(this.taskDir, 'task.txt');
  fs.writeFileSync(this.task, text + '\n');
});
When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  const r = spawnSync(build(), ['rules', this.repo, '--phase', phase, '--task', this.task], { encoding: 'utf8' });
  this.status = r.status;
  this.stdout = r.stdout || '';
  this.stderr = r.stderr || '';
});
Then(P + 'the exit code is {int}', T, function (code) {
  assert.equal(this.status, code, `stdout: ${this.stdout}\nstderr: ${this.stderr}`);
});
Then(P + 'the recipe line appears before the line starting with {string}', T, function (start) {
  const lines = this.stdout.split('\n');
  const recipe = lines.findIndex(l => l.startsWith(PREFIX));
  const other = lines.findIndex(l => l.startsWith(start));
  assert.ok(recipe >= 0, `no stdout line starts with ${JSON.stringify(PREFIX)}; stdout:\n${this.stdout}`);
  assert.ok(other >= 0, `no stdout line starts with ${JSON.stringify(start)}; stdout:\n${this.stdout}`);
  assert.ok(recipe < other, `recipe line is ${recipe + 1}, line starting with ${JSON.stringify(start)} is ${other + 1}; stdout:\n${this.stdout}`);
});
Then(P + 'the recipe line mentions {string}', T, function (phrase) {
  const line = recipeLine(this);
  assert.ok(line.toLowerCase().includes(phrase.toLowerCase()), `recipe line does not mention ${JSON.stringify(phrase)}: ${line}`);
});
Then(P + 'the recipe line still contains each of:', T, function (text) {
  const line = recipeLine(this);
  const missing = text.split('\n').map(squash).filter(Boolean).filter(part => !line.includes(part));
  assert.deepEqual(missing, [], `recipe line lost existing guidance: ${JSON.stringify(missing)}`);
});
Then(P + 'every recipe row of INDEX.tsv states the byte size of its file', T, function () {
  const rows = fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map(r => r.split('\t'));
  const recipes = rows.filter(f => f[5] === 'recipes');
  assert.ok(recipes.some(f => f[0] === RECIPE), `INDEX.tsv has no row for ${RECIPE}`);
  const wrong = recipes
    .filter(f => Number(f[4]) !== fs.statSync(f[0]).size)
    .map(f => `${f[0]} states ${f[4]}, file has ${fs.statSync(f[0]).size}`);
  assert.deepEqual(wrong, []);
});
