'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'isolate-global-config-readers: ';
const T = { timeout: -1 };
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-readers-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function squash(text) {
  return text.split(/\s+/).filter(Boolean).join(' ');
}
function phrases(text) {
  return text.split('\n').map(squash).filter(Boolean);
}
function recipeLine(world, name, phase) {
  const run = world.runs[phase || 'build'];
  assert.ok(run, `no run of phase ${JSON.stringify(phase || 'build')}`);
  const prefix = `Recipe ${name}: `;
  const line = run.stdout.split('\n').find(l => l.startsWith(prefix));
  assert.ok(line, `phase ${run.phase}: no stdout line starts with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  return squash(line);
}
function stepOf(line, n) {
  const start = line.indexOf(` ${n}. `);
  assert.ok(start >= 0, `recipe line has no step ${n}: ${line}`);
  const next = line.indexOf(` ${n + 1}. `, start + 1);
  return line.slice(start + 1, next < 0 ? undefined : next);
}
function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map(r => r.split('\t'));
}
After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});
Given(P + 'a fixture Elixir repository', T, function () {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-readers-repo-'));
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture]\nend\n');
});
Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-readers-task-'));
  this.task = path.join(this.taskDir, 'task.txt');
  fs.writeFileSync(this.task, text + '\n');
});
When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  const r = spawnSync(build(), ['rules', this.repo, '--phase', phase, '--task', this.task], { encoding: 'utf8' });
  this.runs = this.runs || {};
  this.runs[phase] = { phase, status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  this.lastPhase = phase;
});
Then(P + 'the exit code is {int}', T, function (code) {
  const run = this.runs[this.lastPhase];
  assert.equal(run.status, code, `phase ${run.phase} stdout: ${run.stdout}\nstderr: ${run.stderr}`);
});
Then(P + 'step {int} of the recipe {string} mentions each of:', T, function (n, name, text) {
  const step = stepOf(recipeLine(this, name), n);
  const missing = phrases(text).filter(p => !step.includes(p));
  assert.deepEqual(missing, [], `step ${n} of recipe ${name} does not mention: ${JSON.stringify(missing)}; step: ${step}`);
});
Then(P + 'step {int} of the recipe {string} mentions these in order:', T, function (n, name, text) {
  const step = stepOf(recipeLine(this, name), n);
  let from = 0;
  for (const p of phrases(text)) {
    const at = step.indexOf(p, from);
    assert.ok(at >= 0, `step ${n} of recipe ${name} does not mention ${JSON.stringify(p)} after position ${from}; step: ${step}`);
    from = at + p.length;
  }
});
Then(P + 'the recipe {string} still contains each of:', T, function (name, text) {
  const line = recipeLine(this, name);
  const missing = phrases(text).filter(p => !line.includes(p));
  assert.deepEqual(missing, [], `recipe ${name} lost guidance: ${JSON.stringify(missing)}`);
});
Then(P + 'every sentence of the recipe {string} that mentions sleeping, retrying, removing tests or serializing forbids it', T, function (name) {
  const line = recipeLine(this, name).slice(`Recipe ${name}: `.length);
  const sentences = line.split(/\.\s+(?=[A-Z0-9`])/).filter(s => /sleep|retr(y|ies)|remov\w* tests?|serializ/i.test(s));
  assert.ok(sentences.length > 0, `recipe ${name} never mentions sleeping, retrying, removing tests or serializing: ${line}`);
  const lax = sentences.filter(s => !/\b(do not|don't|never|not|no|without)\b/i.test(s));
  assert.deepEqual(lax, [], `these sentences of recipe ${name} mention sleeping, retrying, removing tests or serializing without forbidding it`);
});
Then(P + 'the recipe {string} printed for phase {string} equals the one printed for phase {string}', T, function (name, a, b) {
  assert.equal(recipeLine(this, name, a), recipeLine(this, name, b));
});
Then(P + 'phase {string} prints no line starting with {string}', T, function (phase, start) {
  const lines = this.runs[phase].stdout.split('\n').filter(l => l.startsWith(start));
  assert.deepEqual(lines, [], `phase ${phase} printed lines starting with ${JSON.stringify(start)}`);
});
Then(P + 'INDEX.tsv has one row of {string} with stack {string}, globs {string} and keywords {string}', T, function (file, stack, globs, keywords) {
  const rows = indexRows().filter(f => f[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  assert.deepEqual(rows[0].slice(1, 4), [stack, globs, keywords]);
});
Then(P + 'every recipe row of INDEX.tsv states the byte size of its file', T, function () {
  const recipes = indexRows().filter(f => f[5] === 'recipes');
  assert.ok(recipes.length > 0, 'INDEX.tsv has no recipe rows');
  const wrong = recipes
    .filter(f => Number(f[4]) !== fs.statSync(f[0]).size)
    .map(f => `${f[0]} states ${f[4]}, file has ${fs.statSync(f[0]).size}`);
  assert.deepEqual(wrong, []);
});
