'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'explicit-table-lock-in-sandbox-test: ';
const T = { timeout: -1 };
const EXISTING_KEYWORDS = [
  'lock wait',
  'lock contention',
  'transactionid',
  'unique key',
  'unique-key',
  'blocked query',
  'slow suite',
  'slow tests',
  'deadlock',
  'exclusivelock',
  'table lock',
  'test trigger',
];
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-table-lock-bin-'));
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

function squash(text) {
  return text.split(/\s+/).filter(Boolean).join(' ');
}

function assertRecipeStep10(run, label, recipePrefix, token) {
  assert.ok(run, `${label} was not run`);
  assert.equal(run.status, 0, `${label} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `${label} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(recipePrefix + ': '));
  assert.ok(line, `${label} printed no line starting with "${recipePrefix}: "; stdout:\n${run.stdout}`);
  const flat = squash(line);
  const start = flat.indexOf(' 10. ');
  assert.ok(start >= 0, `${recipePrefix} line has no step 10: ${flat}`);
  const next = flat.indexOf(' 11. ', start + 1);
  const step10 = flat.slice(start + 1, next < 0 ? undefined : next);
  assert.ok(step10.includes(token), `step 10 of ${recipePrefix} does not contain ${token}: ${step10}`);
}

After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture PostgreSQL repository with {string} depending on {string}', T, function (name, dep) {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-table-lock-repo-'));
  fs.writeFileSync(
    path.join(this.repo, name),
    `defmodule Fixture.MixProject do\n  defp deps, do: [{:${dep}, "~> 0.19"}]\nend\n`
  );
});

Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = this.taskDir || fs.mkdtempSync(path.join(os.tmpdir(), 'canon-table-lock-task-'));
  this.taskFile = path.join(this.taskDir, 'task.txt');
  fs.writeFileSync(this.taskFile, text + '\n');
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  assert.ok(this.taskFile, 'no task file was created before this step');
  const r = spawnSync(builtBinary(), ['rules', this.repo, '--phase', phase, '--task', this.taskFile], { encoding: 'utf8' });
  this.runs = this.runs || {};
  this.runs[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and a task containing {string}', T, function (phase, text) {
  this.taskDir = this.taskDir || fs.mkdtempSync(path.join(os.tmpdir(), 'canon-table-lock-task-'));
  const file = path.join(this.taskDir, 'inline-task.txt');
  fs.writeFileSync(file, text + '\n');
  const r = spawnSync(builtBinary(), ['rules', this.repo, '--phase', phase, '--task', file], { encoding: 'utf8' });
  this.lastBuildRun = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(
  P + '{string} keeps existing steps 1 to 9 at positions 1 to 9 and existing step 10 at position 11 word for word:',
  T,
  function (file, expectedText) {
    const actual = readLines(file);
    assert.equal(actual.length, 11, `${file} must have 11 numbered steps, got ${actual.length}`);
    actual.forEach((line, i) => {
      assert.ok(line.startsWith(`${i + 1}. `), `${file} line ${i + 1} must start with "${i + 1}. ": ${line}`);
    });
    const expected = expectedText.split('\n');
    assert.equal(expected.length, 10, `expected 10 existing steps in doc string, got ${expected.length}`);
    assert.deepEqual(actual.slice(0, 9), expected.slice(0, 9), `${file} changed steps 1 to 9`);
    assert.equal(actual[10], expected[9], `${file} changed existing step 10 (now step 11)`);
  }
);

Then(P + 'step 10 of {string} states the sandbox table-lock cause and symptom chain', T, function (file) {
  const step10 = readLines(file)[9];
  assert.ok(step10 && step10.startsWith('10. '), `${file} has no step 10 starting with "10. "`);
  assert.ok(step10.includes('LOCK TABLE'), `step 10 of ${file} must mention LOCK TABLE: ${step10}`);
  assert.ok(step10.includes('DBConnection.OwnershipError'), `step 10 of ${file} must mention DBConnection.OwnershipError: ${step10}`);
  assert.ok(step10.includes('query_canceled'), `step 10 of ${file} must mention query_canceled: ${step10}`);
  assert.match(step10, /\bsandbox\b/i, `step 10 of ${file} must state the sandbox transaction cause: ${step10}`);
  assert.match(step10, /\b15\s*s\b/i, `step 10 of ${file} must mention the 15 s timeout: ${step10}`);
  assert.match(step10, /\bowner\b/i, `step 10 of ${file} must mention the sandbox owner dying: ${step10}`);
});

Then(P + 'step 10 of {string} states the private schema fix and deliberate ROW EXCLUSIVE reproduction', T, function (file) {
  const step10 = readLines(file)[9];
  assert.ok(step10 && step10.startsWith('10. '), `${file} has no step 10 starting with "10. "`);
  assert.ok(step10.includes('ROW EXCLUSIVE'), `step 10 of ${file} must name ROW EXCLUSIVE mode: ${step10}`);
  assert.match(step10, /\b40\s*s\b/i, `step 10 of ${file} must state holding the lock for about 40 s: ${step10}`);
  assert.match(step10, /\bprivate schema\b/i, `step 10 of ${file} must state the migrated private schema fix: ${step10}`);
  assert.match(step10, /\bmigrat/i, `step 10 of ${file} must mention migration cost per schema: ${step10}`);
});

Then(P + 'phase {string} exits 0 and prints {string} with a step 10 containing {string}', T, function (phase, recipePrefix, token) {
  assertRecipeStep10(this.runs && this.runs[phase], `phase ${phase}`, recipePrefix, token);
});

Then(P + 'the last build run for keyword {string} exits 0 and prints {string} with a step 10 containing {string}', T, function (keyword, recipePrefix, token) {
  assertRecipeStep10(this.lastBuildRun, `build run for keyword ${keyword}`, recipePrefix, token);
});

Then(P + 'phase {string} exits 0 and prints no line starting with {string}', T, function (phase, prefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const hits = run.stdout.split('\n').filter((l) => l.startsWith(prefix));
  assert.deepEqual(hits, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(prefix)}`);
});

Then(
  P + 'the INDEX.tsv row of {string} keeps stack {string}, globs {string}, kind {string} and all existing keywords plus {string} and {string}',
  T,
  function (file, stack, globs, kind, kw1, kw2) {
    const rows = indexRows().filter((r) => r[0] === file);
    assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
    const row = rows[0];
    assert.equal(row[1], stack, `${file} stack changed`);
    assert.equal(row[2], globs, `${file} globs changed`);
    assert.equal(row[5], kind, `${file} kind changed`);
    const keywords = row[3].split(',').map((k) => k.trim());
    for (const kw of [...EXISTING_KEYWORDS, kw1, kw2]) {
      assert.ok(keywords.includes(kw), `INDEX.tsv keywords for ${file} missing ${JSON.stringify(kw)}: ${row[3]}`);
    }
  }
);

Then(P + 'every recipe row of INDEX.tsv states the byte size of its file', T, function () {
  const recipes = indexRows().filter((r) => r[5] === 'recipes');
  assert.ok(recipes.length > 0, 'INDEX.tsv has no recipe rows');
  const wrong = recipes
    .filter((r) => Number(r[4]) !== fs.statSync(r[0]).size)
    .map((r) => `${r[0]} states ${r[4]}, file has ${fs.statSync(r[0]).size}`);
  assert.deepEqual(wrong, []);
});
