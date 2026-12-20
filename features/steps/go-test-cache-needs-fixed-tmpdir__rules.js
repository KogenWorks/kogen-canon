'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'go-test-cache-needs-fixed-tmpdir: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gt9-bin-'));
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

function countSentences(stepBody) {
  const withoutCode = stepBody.replace(/`[^`]*`/g, 'CODE').trim();
  const stripped = withoutCode.replace(/[.!?]+$/, '').trim();
  if (!stripped) return 0;
  return stripped.split(/[.!?]+\s+/).filter(Boolean).length;
}

After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture Go repository with {string}', T, function (name) {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gt9-repo-'));
  fs.writeFileSync(path.join(this.repo, name), 'module example.com/fixture\n\ngo 1.22\n');
});

Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gt9-task-'));
  this.taskFile = path.join(this.taskDir, 'task.txt');
  fs.writeFileSync(this.taskFile, text + '\n');
});

When(P + 'I run kogen-canon rules on the repository with phase {string}', T, function (phase) {
  const r = spawnSync(builtBinary(), ['rules', this.repo, '--phase', phase], { encoding: 'utf8' });
  this.runs = this.runs || {};
  this.runs[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  assert.ok(this.taskFile, 'no task file was created before this step');
  const r = spawnSync(builtBinary(), ['rules', this.repo, '--phase', phase, '--task', this.taskFile], { encoding: 'utf8' });
  this.runs = this.runs || {};
  this.runs[phase + '-task'] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
});

Then(P + '{string} defines rule {string} covering fixed TMPDIR and GOCACHE for go test caching', T, function (file, id) {
  const lines = readLines(file);
  const line = lines.find((l) => l.startsWith(`- ${id}. `));
  assert.ok(line, `${file} has no rule line starting with "- ${id}. "`);
  for (const token of ['TMPDIR', 'GOCACHE', 'go test', 'os.TempDir()']) {
    assert.ok(line.includes(token), `${id} in ${file} must mention ${token}: ${line}`);
  }
  assert.match(line, /cache miss/i, `${id} in ${file} must state that a changing TMPDIR causes a cache miss: ${line}`);
  assert.match(line, /(per-run|chang\w*|new|different)/i, `${id} in ${file} must describe a per-run or changing TMPDIR: ${line}`);
  assert.match(line, /(fixed|constant)/i, `${id} in ${file} must require fixed TMPDIR and GOCACHE: ${line}`);
  assert.match(line, /compare/i, `${id} in ${file} must state how to compare timings: ${line}`);
  assert.match(line, /timing/i, `${id} in ${file} must mention timings: ${line}`);
  assert.match(line, /same/i, `${id} in ${file} must require comparing timings only under the same values: ${line}`);
});

Then(P + '{string} keeps its five existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + '{string} has a step 6 of one or two sentences about checking TMPDIR first', T, function (file) {
  const lines = readLines(file);
  const step6 = lines.find((l) => l.startsWith('6. '));
  assert.ok(step6, `${file} has no step 6 starting with "6. "`);
  assert.ok(step6.includes('TMPDIR'), `step 6 of ${file} must contain TMPDIR: ${step6}`);
  assert.match(step6, /(first|before)/i, `step 6 of ${file} must tell the builder to check this first/before timing: ${step6}`);
  assert.match(step6, /(timing|time|speed)/i, `step 6 of ${file} must mention timing or speeding up the suite: ${step6}`);
  const sentences = countSentences(step6.slice(3));
  assert.ok(sentences >= 1 && sentences <= 2, `step 6 of ${file} should be one or two sentences, got ${sentences}: ${step6}`);
});

Then(P + '{string} keeps steps 1 to 5 word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual.slice(0, expected.length), expected, `${file} changed steps 1 to 5`);
});

Then(P + '{string} stays unchanged:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  assert.deepEqual(actual, expected, `${file} must stay unchanged`);
});

Then(P + 'phase {string} exits 0 and prints a {string} rule line containing {string}, {string} and {string}', T, function (phase, id, a, b, c) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
  assert.ok(line, `phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
  for (const token of [a, b, c]) {
    assert.ok(line.includes(token), `phase ${phase} ${id} line missing ${token}: ${line}`);
  }
});

Then(P + 'phase {string} exits 0 and prints a {string} line containing {string}, {string} and {string}', T, function (phase, prefix, a, b, c) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  for (const token of [a, b, c]) {
    assert.ok(line.includes(token), `phase ${phase} line starting with ${JSON.stringify(prefix)} missing ${token}: ${line}`);
  }
});

Then(P + 'phase {string} prints no line starting with {string}', T, function (phase, prefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  const hits = run.stdout.split('\n').filter((l) => l.startsWith(prefix));
  assert.deepEqual(hits, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(prefix)}`);
});

Then(P + 'the task build run exits 0 and prints {string} with a step 6 containing {string}', T, function (recipePrefix, token) {
  const run = this.runs && this.runs['build-task'];
  assert.ok(run, 'build with task file was not run');
  assert.equal(run.status, 0, `build-task exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `build-task unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(recipePrefix + ': '));
  assert.ok(line, `build-task printed no line starting with "${recipePrefix}: "; stdout:\n${run.stdout}`);
  const flat = squash(line);
  const start = flat.indexOf(' 6. ');
  assert.ok(start >= 0, `${recipePrefix} line has no step 6: ${flat}`);
  const next = flat.indexOf(' 7. ', start + 1);
  const step6 = flat.slice(start + 1, next < 0 ? undefined : next);
  assert.ok(step6.includes(token), `step 6 of ${recipePrefix} does not contain ${token}: ${step6}`);
});

Then(P + 'the INDEX.tsv row of {string} has the exact file byte count and keeps stack {string}, globs {string}, keywords {string} and kind {string}', T, function (file, stack, globs, keywords, kind) {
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
