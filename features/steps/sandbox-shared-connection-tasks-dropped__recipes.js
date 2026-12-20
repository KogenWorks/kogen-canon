'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'sandbox-shared-connection-tasks-dropped: ';
const T = { timeout: -1 };
const EXISTING_KEYWORDS = [
  'sandbox',
  'ownershiperror',
  'ecto',
  'checkout',
  'async tests',
  'parallel',
  'write race',
];
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sandbox-drop-bin-'));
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

function assertRecipeStep6(run, label, recipePrefix, token) {
  assert.ok(run, `${label} was not run`);
  assert.equal(run.status, 0, `${label} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `${label} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(recipePrefix + ': '));
  assert.ok(line, `${label} printed no line starting with "${recipePrefix}: "; stdout:\n${run.stdout}`);
  const flat = squash(line);
  const start = flat.indexOf(' 6. ');
  assert.ok(start >= 0, `${recipePrefix} line has no step 6: ${flat}`);
  const next = flat.indexOf(' 7. ', start + 1);
  const step6 = flat.slice(start + 1, next < 0 ? undefined : next);
  assert.ok(step6.includes(token), `step 6 of ${recipePrefix} does not contain ${token}: ${step6}`);
}

After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture Ecto repository with {string} depending on {string}', T, function (name, dep) {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sandbox-drop-repo-'));
  fs.writeFileSync(
    path.join(this.repo, name),
    `defmodule Fixture.MixProject do\n  defp deps, do: [{:${dep}, "~> 3.12"}]\nend\n`
  );
});

Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = this.taskDir || fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sandbox-drop-task-'));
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
  this.taskDir = this.taskDir || fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sandbox-drop-task-'));
  const file = path.join(this.taskDir, 'inline-task.txt');
  fs.writeFileSync(file, text + '\n');
  const r = spawnSync(builtBinary(), ['rules', this.repo, '--phase', phase, '--task', file], { encoding: 'utf8' });
  this.lastBuildRun = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(P + '{string} keeps steps 1 to 5 word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual.slice(0, expected.length), expected, `${file} changed steps 1 to 5`);
});

Then(P + 'step 6 of {string} states the dropped-from-queue symptom under CPU load and shared-connection cause', T, function (file) {
  const step6 = readLines(file).find((l) => l.startsWith('6. '));
  assert.ok(step6, `${file} has no step 6 starting with "6. "`);
  assert.ok(step6.includes('queue_target'), `step 6 of ${file} must mention queue_target: ${step6}`);
  assert.ok(
    step6.includes('connection not available and request was dropped from queue'),
    `step 6 of ${file} must include the exact dropped-from-queue error text: ${step6}`
  );
  assert.match(step6, /\bcpu\s+load\b/i, `step 6 of ${file} must state the symptom appears under CPU load: ${step6}`);
  assert.match(
    step6,
    /(share|sharing|one|single).{0,40}(sandbox\s+)?(connection|owner)/i,
    `step 6 of ${file} must state that tasks share one sandbox connection: ${step6}`
  );
  assert.match(
    step6,
    /\b(queu(e|ing|ed)|wait(s|ing)?)\b/i,
    `step 6 of ${file} must state that tasks queue or wait for the shared connection: ${step6}`
  );
});

Then(P + 'step 6 of {string} names sequential calls for a non-race test and Sandbox.start_owner! per task for a race', T, function (file) {
  const step6 = readLines(file).find((l) => l.startsWith('6. '));
  assert.ok(step6, `${file} has no step 6 starting with "6. "`);
  assert.ok(
    step6.includes('Sandbox.start_owner!'),
    `step 6 of ${file} must name Sandbox.start_owner! for a race test: ${step6}`
  );
  assert.match(
    step6,
    /(one at a time|sequential)/i,
    `step 6 of ${file} must name sequential calls / one at a time for a non-race test: ${step6}`
  );
  assert.match(step6, /\brace\b/i, `step 6 of ${file} must distinguish race and non-race tests: ${step6}`);
  assert.match(
    step6,
    /(own owner|per task|each task)/i,
    `step 6 of ${file} must specify one owner per task for a race test: ${step6}`
  );
});

Then(P + 'phase {string} exits 0 and prints {string} with a step 6 containing {string}', T, function (phase, recipePrefix, token) {
  assertRecipeStep6(this.runs && this.runs[phase], `phase ${phase}`, recipePrefix, token);
});

Then(P + 'the last build run for keyword {string} exits 0 and prints {string} with a step 6 containing {string}', T, function (keyword, recipePrefix, token) {
  assertRecipeStep6(this.lastBuildRun, `build run for keyword ${keyword}`, recipePrefix, token);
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
