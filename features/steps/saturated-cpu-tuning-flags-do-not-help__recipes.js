'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'saturated-cpu-tuning-flags-do-not-help: ';
const T = { timeout: -1 };
const REPO_KEY = 'saturated-cpu-tuning-flags-do-not-help:repo';
const TASK_DIR_KEY = 'saturated-cpu-tuning-flags-do-not-help:taskDir';
const TASK_FILE_KEY = 'saturated-cpu-tuning-flags-do-not-help:taskFile';
const RUNS_KEY = 'saturated-cpu-tuning-flags-do-not-help:runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sat-cpu-bin-'));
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
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sat-cpu-repo-'));
  fs.writeFileSync(path.join(dir, name), 'module example.com/fixture\n\ngo 1.22\n');
  this[REPO_KEY] = dir;
});

Given(P + 'a task file containing:', T, function (text) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sat-cpu-task-'));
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

Then(P + '{string} has a step 4 containing {string}, {string} and {string}', T, function (file, a, b, c) {
  const lines = readLines(file);
  const step4 = lines.find((l) => l.startsWith('4. '));
  assert.ok(step4, `${file} has no step 4 starting with "4. "`);
  for (const token of [a, b, c]) {
    assert.ok(step4.includes(token), `step 4 of ${file} must contain ${token}: ${step4}`);
  }
});

Then(P + 'step 4 of {string} says not to tune concurrency limits, durability flags, a RAM disk or scheduler flags when there is no idle CPU and to count processes and CPU seconds per test file instead', T, function (file) {
  const lines = readLines(file);
  const step4 = lines.find((l) => l.startsWith('4. '));
  assert.ok(step4, `${file} has no step 4 starting with "4. "`);
  assert.match(step4, /no idle CPU/i, `step 4 of ${file} must mention no idle CPU: ${step4}`);
  assert.match(step4, /\b(do not|don't|not)\b.*\btune\b/i, `step 4 of ${file} must advise not to tune flags: ${step4}`);
  assert.match(step4, /concurrency limits?/i, `step 4 of ${file} must mention concurrency limits: ${step4}`);
  assert.match(step4, /durability flags?/i, `step 4 of ${file} must mention durability flags: ${step4}`);
  assert.match(step4, /RAM disk/i, `step 4 of ${file} must mention a RAM disk: ${step4}`);
  assert.match(step4, /scheduler flags?/i, `step 4 of ${file} must mention scheduler flags: ${step4}`);
  assert.match(step4, /\bcount\b.*\bprocesses\b/i, `step 4 of ${file} must advise counting processes: ${step4}`);
  assert.match(step4, /CPU seconds per test file/i, `step 4 of ${file} must mention CPU seconds per test file: ${step4}`);
});

Then(P + '{string} keeps steps 1 to 3 word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual.slice(0, expected.length), expected, `${file} changed steps 1 to 3`);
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
