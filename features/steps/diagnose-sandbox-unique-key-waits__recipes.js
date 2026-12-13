'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'diagnose-sandbox-unique-key-waits: ';
const T = { timeout: -1 };
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-waits-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function squash(text) {
  return text.split(/\s+/).filter(Boolean).join(' ');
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
function samplingQuery(world, name) {
  const line = recipeLine(world, name);
  const spans = line.split('`').filter((_, i) => i % 2 === 1).filter(s => s.includes('pg_stat_activity'));
  assert.equal(spans.length, 1, `recipe ${name} must give exactly one code span that queries pg_stat_activity, found ${spans.length}: ${line}`);
  const from = spans[0].search(/SELECT\b/);
  assert.ok(from >= 0, `the pg_stat_activity code span of recipe ${name} has no SELECT: ${spans[0]}`);
  return spans[0].slice(from);
}
function withoutLiterals(sql) {
  return sql.replace(/'[^']*'/g, "''");
}
function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map(r => r.split('\t'));
}
After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});
Given(P + 'a fixture Phoenix repository', T, function () {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-waits-repo-'));
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), 'defmodule Fixture.MixProject do\n  def deps, do: [{:phoenix, "~> 1.7"}]\nend\n');
});
Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-waits-task-'));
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
Then(P + 'the recipe {string} mentions each of:', T, function (name, text) {
  const line = recipeLine(this, name).toLowerCase();
  const missing = text.split('\n').map(squash).filter(Boolean).filter(p => !line.includes(p.toLowerCase()));
  assert.deepEqual(missing, [], `recipe ${name} does not mention: ${JSON.stringify(missing)}`);
});
Then(P + 'the recipe {string} still contains each of:', T, function (name, text) {
  const line = recipeLine(this, name);
  const missing = text.split('\n').map(squash).filter(Boolean).filter(p => !line.includes(p));
  assert.deepEqual(missing, [], `recipe ${name} lost existing guidance: ${JSON.stringify(missing)}`);
});
Then(P + 'step {int} of the recipe {string} mentions {string}', T, function (n, name, phrase) {
  const step = stepOf(recipeLine(this, name), n);
  assert.ok(step.toLowerCase().includes(phrase.toLowerCase()), `step ${n} of recipe ${name} does not mention ${JSON.stringify(phrase)}: ${step}`);
});
Then(P + 'the sampling query of the recipe {string} is a read-only SELECT over pg_stat_activity', T, function (name) {
  const sql = withoutLiterals(samplingQuery(this, name));
  assert.match(sql, /^SELECT\b[^;]*\bFROM\s+pg_stat_activity\b/, `not a SELECT over pg_stat_activity: ${sql}`);
  const writes = sql.match(/\b(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|GRANT|REVOKE|COPY|VACUUM|pg_terminate_backend|pg_cancel_backend)\b/gi);
  assert.equal(writes, null, `the sampling query is not read-only, it uses ${JSON.stringify(writes)}: ${sql}`);
});
Then(P + 'the sampling query of the recipe {string} names pg_blocking_pids, wait_event_type and wait_event', T, function (name) {
  const sql = samplingQuery(this, name);
  const missing = ['pg_blocking_pids', 'wait_event_type', 'wait_event'].filter(w => !new RegExp(`\\b${w}\\b`).test(sql));
  assert.deepEqual(missing, [], `the sampling query lacks ${JSON.stringify(missing)}: ${sql}`);
});
Then(P + 'the sampling query of the recipe {string} excludes other databases', T, function (name) {
  const sql = samplingQuery(this, name);
  assert.match(sql, /\bdatname\s*=\s*(current_database\(\)|'[^']+')/, `the sampling query does not restrict datname to one database: ${sql}`);
});
Then(P + 'the sampling query of the recipe {string} selects no raw query text', T, function (name) {
  const sql = samplingQuery(this, name).replace(/substring\(\s*\w+\.query\s+FROM\s+'[^']*'\s*\)/gi, 'substring()');
  assert.doesNotMatch(sql, /\bquery\b/i, `the sampling query selects the statement text: ${sql}`);
});
Then(P + 'the recipe {string} contains no credentials', T, function (name) {
  const line = recipeLine(this, name);
  assert.doesNotMatch(line, /PGPASSWORD|password\s*=|:\/\/[^\s/]*@|postgres(ql)?:\/\//i, `recipe ${name} contains a credential or connection URL: ${line}`);
});
Then(P + 'every sentence of the recipe {string} that mentions a timeout or serializing forbids it', T, function (name) {
  const line = recipeLine(this, name);
  const sentences = line.split(/\.\s+(?=[A-Z0-9`])/).filter(s => /timeout|serializ/i.test(s));
  assert.ok(sentences.length > 0, `recipe ${name} never mentions a timeout or serializing the suite: ${line}`);
  const lax = sentences.filter(s => !/\b(do not|don't|never|not)\b/i.test(s));
  assert.deepEqual(lax, [], `these sentences of recipe ${name} mention a timeout or serializing without forbidding it`);
});
Then(P + 'the recipe {string} printed for phase {string} equals the one printed for phase {string}', T, function (name, a, b) {
  assert.equal(recipeLine(this, name, a), recipeLine(this, name, b));
});
Then(P + 'phase {string} prints no line starting with {string}', T, function (phase, start) {
  const lines = this.runs[phase].stdout.split('\n').filter(l => l.startsWith(start));
  assert.deepEqual(lines, [], `phase ${phase} printed lines starting with ${JSON.stringify(start)}`);
});
Then(P + 'the INDEX.tsv row of {string} keeps stack {string}, globs {string} and keywords {string}', T, function (file, stack, globs, keywords) {
  const row = indexRows().find(f => f[0] === file);
  assert.ok(row, `INDEX.tsv has no row for ${file}`);
  assert.deepEqual(row.slice(1, 4), [stack, globs, keywords]);
});
Then(P + 'every recipe row of INDEX.tsv states the byte size of its file', T, function () {
  const recipes = indexRows().filter(f => f[5] === 'recipes');
  assert.ok(recipes.length > 0, 'INDEX.tsv has no recipe rows');
  const wrong = recipes
    .filter(f => Number(f[4]) !== fs.statSync(f[0]).size)
    .map(f => `${f[0]} states ${f[4]}, file has ${fs.statSync(f[0]).size}`);
  assert.deepEqual(wrong, []);
});
