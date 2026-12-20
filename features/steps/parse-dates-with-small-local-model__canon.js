'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'parse-dates-with-small-local-model';
const P = SLUG + ': ';
const STATE_KEY = SLUG + '-state';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-parse-dates-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function getState(world) {
  if (!world[STATE_KEY] || typeof world[STATE_KEY] !== 'object') {
    world[STATE_KEY] = {};
  }
  return world[STATE_KEY];
}

function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map((r) => r.split('\t'));
}

After(T, function () {
  const state = this && typeof this === 'object' ? this[STATE_KEY] : null;
  if (!state || typeof state !== 'object') return;
  if (typeof state.repoDir === 'string') {
    fs.rmSync(state.repoDir, { recursive: true, force: true });
  }
  if (typeof state.taskDir === 'string') {
    fs.rmSync(state.taskDir, { recursive: true, force: true });
  }
  delete this[STATE_KEY];
});

Given(P + 'a fixture repository with {string}', T, function (name) {
  const state = getState(this);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-parse-dates-repo-'));
  fs.writeFileSync(path.join(dir, name), 'module example.com/fixture\n\ngo 1.22\n');
  state.repoDir = dir;
});

Given(P + 'a task file about turning a sentence into a date with a local model', T, function () {
  const state = getState(this);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-parse-dates-task-'));
  state.taskDir = dir;
  state.taskFile = path.join(dir, 'task.txt');
  fs.writeFileSync(state.taskFile, 'Turn a natural language sentence into a date, time and repeat rule using a local model.\n');
  state.unrelatedTaskFile = path.join(dir, 'unrelated.txt');
  fs.writeFileSync(state.unrelatedTaskFile, 'Adjust CSS padding on the landing page.\n');
});

When(P + 'I run kogen-canon rules on the repository for phases {string} and {string} with that task file', T, function (p1, p2) {
  const state = getState(this);
  assert.ok(state.repoDir, 'expected a fixture repository');
  assert.ok(state.taskFile, 'expected a task file');
  state.runs = {};
  for (const phase of [p1, p2]) {
    const r = spawnSync(builtBinary(), ['rules', state.repoDir, '--phase', phase, '--task', state.taskFile], { encoding: 'utf8' });
    state.runs[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  }
  const unrelated = spawnSync(builtBinary(), ['rules', state.repoDir, '--phase', 'build', '--task', state.unrelatedTaskFile], { encoding: 'utf8' });
  state.unrelatedBuild = { status: unrelated.status, stdout: unrelated.stdout || '', stderr: unrelated.stderr || '' };
});

Then(P + '{string} exists and contains {string}, {string}, {string} and {string}', T, function (file, s1, s2, s3, s4) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  for (const literal of [s1, s2, s3, s4]) {
    assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
  }
});

Then(P + '{string} covers looking dates up without computing them, not forcing a JSON schema when it lowers accuracy, and reporting accuracy on a held-out set', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  assert.match(
    text,
    /(look\w*\s+[^.\n]*\bdates?\b\s+up|look\w*\s+up\s+[^.\n]*\bdates?\b)/i,
    `${file} must tell the model to look dates up`
  );
  assert.match(
    text,
    /(not\b|never\b|rather than|instead of|don't|do not)[^.\n]*\bcomput/i,
    `${file} must tell the model not to compute dates`
  );
  assert.match(
    text,
    /(not|never|do not|don't)[^.\n]*\bforc\w*[^.\n]*\bJSON schema\b|\bJSON schema\b[^.\n]*(not|never)[^.\n]*\bforc/i,
    `${file} must say not to force a JSON schema`
  );
  assert.match(
    text,
    /lower\w*\s+accuracy/i,
    `${file} must tie skipping a forced JSON schema to when it lowers accuracy`
  );
  assert.match(
    text,
    /\breport\w*[^.\n]*\baccuracy\b[^.\n]*\bheld-out\b|\baccuracy\b[^.\n]*\bheld-out\b[^.\n]*\breport|\bheld-out\b[^.\n]*\baccuracy\b/i,
    `${file} must state that accuracy is reported on a held-out set`
  );
});

Then(P + 'phase {string} exits 0 and prints a line starting with {string}', T, function (phase, prefix) {
  const state = getState(this);
  const run = state.runs && state.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
});

Then(P + 'phase {string} exits 0 and prints no line starting with {string}', T, function (phase, forbiddenPrefix) {
  const state = getState(this);
  const run = state.runs && state.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const forbidden = run.stdout.split('\n').filter((l) => l.startsWith(forbiddenPrefix));
  assert.deepEqual(forbidden, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(forbiddenPrefix)}`);
});

Then(P + 'phase {string} with an unrelated task exits 0 and omits {string}', T, function (phase, recipePrefix) {
  assert.equal(phase, 'build');
  const state = getState(this);
  const run = state.unrelatedBuild;
  assert.ok(run, 'unrelated build was not run');
  assert.equal(run.status, 0, `unrelated build exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `unrelated build unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n');
  assert.ok(!lines.some((l) => l.startsWith(recipePrefix)), `unrelated build unexpectedly printed ${JSON.stringify(recipePrefix)}`);
});

Then(P + 'INDEX.tsv has a row for {string} with stack {string}, globs {string}, kind {string} and exact file byte size', T, function (file, stack, globs, kind) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
  assert.equal(row[2], globs, `${file} globs is ${row[2]}, want ${globs}`);
  assert.equal(row[5], kind, `${file} kind is ${row[5]}, want ${kind}`);
  assert.ok(row[3] && row[3].trim().length > 0, `${file} keywords column must be non-empty`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
});
