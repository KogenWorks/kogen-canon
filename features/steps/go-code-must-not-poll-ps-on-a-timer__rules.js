'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'go-code-must-not-poll-ps-on-a-timer: ';
const T = { timeout: -1 };
const REPO_KEY = 'go-code-must-not-poll-ps-on-a-timer:repo';
const TASK_DIR_KEY = 'go-code-must-not-poll-ps-on-a-timer:taskDir';
const TASK_FILE_KEY = 'go-code-must-not-poll-ps-on-a-timer:taskFile';
const RUNS_KEY = 'go-code-must-not-poll-ps-on-a-timer:runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ps-poll-bin-'));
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
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ps-poll-repo-'));
  fs.writeFileSync(path.join(dir, name), 'module example.com/fixture\n\ngo 1.22\n');
  this[REPO_KEY] = dir;
});

Given(P + 'a task file containing:', T, function (text) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ps-poll-task-'));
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

Then(P + '{string} has a step 7 containing {string}, {string} and {string}', T, function (file, a, b, c) {
  const lines = readLines(file);
  const step7 = lines.find((l) => l.startsWith('7. '));
  assert.ok(step7, `${file} has no step 7 starting with "7. "`);
  for (const token of [a, b, c]) {
    assert.ok(step7.includes(token), `step 7 of ${file} must contain ${token}: ${step7}`);
  }
});

Then(P + 'step 7 of {string} advises tracking children by pid or asking {string} and proving the share with a shim on {string}', T, function (file, psPid, pathVar) {
  const lines = readLines(file);
  const step7 = lines.find((l) => l.startsWith('7. '));
  assert.ok(step7, `${file} has no step 7 starting with "7. "`);
  assert.match(step7, /\btrack\w*\b/i, `step 7 of ${file} must advise tracking children by pid: ${step7}`);
  assert.match(step7, /\bpid\b/i, `step 7 of ${file} must mention pid: ${step7}`);
  assert.ok(step7.includes(psPid), `step 7 of ${file} must mention ${psPid}: ${step7}`);
  assert.match(step7, /one process|single process/i, `step 7 of ${file} must state ${psPid} is for one process: ${step7}`);
  assert.match(step7, /\bshim\b/i, `step 7 of ${file} must mention proving the share with a shim: ${step7}`);
  assert.ok(step7.includes(pathVar), `step 7 of ${file} must mention ${pathVar}: ${step7}`);
});

Then(P + '{string} keeps steps 1 to 6 word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual.slice(0, expected.length), expected, `${file} changed steps 1 to 6`);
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
