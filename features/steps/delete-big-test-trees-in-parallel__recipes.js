'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'delete-big-test-trees-in-parallel: ';
const T = { timeout: -1 };
const REPO_KEY = 'delete-big-test-trees-in-parallel:repo';
const TASK_DIR_KEY = 'delete-big-test-trees-in-parallel:taskDir';
const TASK_FILE_KEY = 'delete-big-test-trees-in-parallel:taskFile';
const RUNS_KEY = 'delete-big-test-trees-in-parallel:runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-par-del-bin-'));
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
  if (typeof this[REPO_KEY] === 'string') {
    fs.rmSync(this[REPO_KEY], { recursive: true, force: true });
  }
  if (typeof this[TASK_DIR_KEY] === 'string') {
    fs.rmSync(this[TASK_DIR_KEY], { recursive: true, force: true });
  }
  delete this[REPO_KEY];
  delete this[TASK_DIR_KEY];
  delete this[TASK_FILE_KEY];
  delete this[RUNS_KEY];
});

Given(P + 'a fixture Go repository with {string}', T, function (name) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-par-del-repo-'));
  fs.writeFileSync(path.join(dir, name), 'module example.com/fixture\n\ngo 1.22\n');
  this[REPO_KEY] = dir;
});

Given(P + 'a task file containing:', T, function (text) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-par-del-task-'));
  const file = path.join(dir, 'task.txt');
  fs.writeFileSync(file, text + '\n');
  this[TASK_DIR_KEY] = dir;
  this[TASK_FILE_KEY] = file;
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  const repo = this[REPO_KEY];
  const taskFile = this[TASK_FILE_KEY];
  assert.ok(typeof repo === 'string', 'no fixture repository was created before this step');
  assert.ok(typeof taskFile === 'string', 'no task file was created before this step');
  const r = spawnSync(builtBinary(), ['rules', repo, '--phase', phase, '--task', taskFile], { encoding: 'utf8' });
  const runs = this[RUNS_KEY] || {};
  runs[phase + '-task'] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  this[RUNS_KEY] = runs;
});

Then(P + '{string} has a step 5 containing {string} and {string}', T, function (file, a, b) {
  const lines = readLines(file);
  const step5 = lines.find((l) => l.startsWith('5. '));
  assert.ok(step5, `${file} has no step 5 starting with "5. "`);
  for (const token of [a, b]) {
    assert.ok(step5.includes(token), `step 5 of ${file} must contain ${token}: ${step5}`);
  }
});

Then(P + 'step 5 of {string} says to delete a big temporary tree in parallel instead of in one process, not to give the deleting task an infinite timeout, and to state the gain from repeated before and after times of the same gate', T, function (file) {
  const lines = readLines(file);
  const step5 = lines.find((l) => l.startsWith('5. '));
  assert.ok(step5, `${file} has no step 5 starting with "5. "`);
  assert.match(step5, /teardown/i, `step 5 of ${file} must mention teardown: ${step5}`);
  assert.match(step5, /temporary tree/i, `step 5 of ${file} must mention a temporary tree: ${step5}`);
  assert.match(step5, /in parallel/i, `step 5 of ${file} must advise deleting in parallel: ${step5}`);
  assert.match(step5, /\b(instead of|not|rather than)\b.*one process/i, `step 5 of ${file} must advise against deleting in one process: ${step5}`);
  assert.match(step5, /\b(do not|don't|never|not)\b.*infinite timeout/i, `step 5 of ${file} must advise against an infinite timeout: ${step5}`);
  assert.match(step5, /before and after/i, `step 5 of ${file} must mention before and after times: ${step5}`);
  assert.match(step5, /same gate/i, `step 5 of ${file} must mention the same gate: ${step5}`);
  assert.match(step5, /repeated/i, `step 5 of ${file} must mention repeated runs: ${step5}`);
});

Then(P + '{string} keeps steps 1 to 4 word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual.slice(0, expected.length), expected, `${file} changed steps 1 to 4`);
});

Then(P + 'the task build run exits 0 and prints {string} containing {string}', T, function (recipePrefix, token) {
  const runs = this[RUNS_KEY];
  const run = runs && runs['build-task'];
  assert.ok(run, 'build with task file was not run');
  assert.equal(run.status, 0, `build-task exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `build-task unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(recipePrefix + ': '));
  assert.ok(line, `build-task printed no line starting with "${recipePrefix}: "; stdout:\n${run.stdout}`);
  assert.ok(line.includes(token), `${recipePrefix} line does not contain ${token}: ${line}`);
});

Then(P + 'the INDEX.tsv row of {string} has stack {string}, globs {string}, kind {string}, exact file byte count, and keywords containing {string}', T, function (file, stack, globs, kind, expectedKeywords) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack changed`);
  assert.equal(row[2], globs, `${file} globs changed`);
  assert.equal(row[5], kind, `${file} kind changed`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  const actualKeywords = row[3].split(',');
  for (const kw of expectedKeywords.split(',')) {
    assert.ok(actualKeywords.includes(kw), `INDEX.tsv keywords for ${file} missing ${JSON.stringify(kw)}: ${row[3]}`);
  }
});
