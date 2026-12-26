'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'canonical-id-slug-urls-recipe: ';
const KEY = 'canonical-id-slug-urls-recipe:state';
const T = { timeout: 110000 };

After(function () {
  const state = this[KEY];
  if (state) {
    for (const dir of state.dirs) fs.rmSync(dir, { recursive: true, force: true });
    delete this[KEY];
  }
});

function ensureState(world) {
  world[KEY] = world[KEY] || { dirs: [] };
  return world[KEY];
}

function tempDir(world, prefix) {
  const state = ensureState(world);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), prefix));
  state.dirs.push(dir);
  return dir;
}

function buildBinary(world) {
  const state = ensureState(world);
  if (!state.binary) {
    const binDir = tempDir(world, 'canon-slug-bin-');
    const binary = path.join(binDir, 'kogen-canon');
    const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(built.status, 0, `go build: got exit ${built.status}, want 0: ${built.stdout}${built.stderr}`);
    state.binary = binary;
  }
  return state.binary;
}

Then(P + 'the file {string} exists with {int} bytes and holds exactly these lines:', function (file, bytes, text) {
  assert.ok(fs.existsSync(file), `${file}: file does not exist`);
  const raw = fs.readFileSync(file);
  assert.equal(raw.length, bytes, `${file}: got ${raw.length} bytes, want ${bytes}`);
  assert.equal(raw.toString('utf8'), text + '\n', `${file}: got other text than want`);
});

Then(
  P + 'INDEX.tsv has one row for {string} directly after {string} with stack {string}, globs {string}, keywords {string}, bytes {int}, kind {string} and {string} in the last two columns',
  function (file, prevFile, stack, globs, keywords, bytes, kind, tail) {
    const rows = fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map((line) => line.split('\t'));
    const matching = rows.filter((row) => row[0] === file);
    assert.equal(matching.length, 1, `INDEX.tsv: got ${matching.length} rows for ${file}, want 1`);
    const prevIdx = rows.findIndex((row) => row[0] === prevFile);
    const idx = rows.findIndex((row) => row[0] === file);
    assert.ok(prevIdx >= 0, `INDEX.tsv: missing row for ${prevFile}`);
    assert.equal(idx, prevIdx + 1, `INDEX.tsv: ${file} is at row ${idx}, want directly after ${prevFile} at row ${prevIdx}`);
    const row = matching[0];
    assert.deepEqual(
      row,
      [file, stack, globs, keywords, String(bytes), kind, tail, tail],
      `INDEX.tsv row of ${file}`,
    );
    assert.equal(Number(row[4]), fs.statSync(file).size, `INDEX.tsv bytes for ${file} must equal file size`);
  },
);

Then(P + 'the {string} note paragraph outside the tables of {string} contains the sentence {string}', function (prefix, file, sentence) {
  const nonTable = fs.readFileSync(file, 'utf8').split('\n').filter((line) => !line.startsWith('|'));
  const paragraph = nonTable.find((line) => line.startsWith(prefix));
  assert.ok(paragraph, `${file}: got no non-table paragraph starting with ${JSON.stringify(prefix)}`);
  assert.ok(paragraph.includes(sentence), `${file}: ${prefix} paragraph missing ${JSON.stringify(sentence)}; got:\n${paragraph}`);
});

Given(P + 'a folder with {string} containing {string}', function (name, content) {
  const dir = tempDir(this, 'canon-slug-repo-');
  fs.writeFileSync(path.join(dir, name), content + '\n');
  ensureState(this).repo = dir;
});

When(P + 'I run kogen-canon rules on the folder in phase {string} with task {string}', T, function (phase, taskText) {
  const state = ensureState(this);
  const taskDir = tempDir(this, 'canon-slug-task-');
  const taskFile = path.join(taskDir, 'task.txt');
  fs.writeFileSync(taskFile, taskText + '\n');
  const run = spawnSync(buildBinary(this), ['rules', state.repo, '--phase', phase, '--task', taskFile], { encoding: 'utf8' });
  state.run = { status: run.status, stdout: run.stdout || '', stderr: run.stderr || '' };
});

When(P + 'I run kogen-canon rules on the folder in phase {string} without a task', T, function (phase) {
  const state = ensureState(this);
  const run = spawnSync(buildBinary(this), ['rules', state.repo, '--phase', phase], { encoding: 'utf8' });
  state.run = { status: run.status, stdout: run.stdout || '', stderr: run.stderr || '' };
});

Then(P + 'it exits {int} and prints a single line starting with {string} containing each of:', function (status, start, table) {
  const run = ensureState(this).run;
  assert.equal(run.status, status, `exit: got ${run.status}, want ${status}; stderr: ${run.stderr}`);
  assert.equal(run.stderr, '', `unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n').filter((line) => line.startsWith(start));
  assert.equal(lines.length, 1, `got ${lines.length} lines starting with ${JSON.stringify(start)}, want 1; stdout:\n${run.stdout}`);
  for (const [token] of table.raw()) {
    assert.ok(lines[0].includes(token), `got ${lines[0]}\nwant it to contain ${JSON.stringify(token)}`);
  }
});

Then(P + 'it exits {int} and prints a line starting with {string}', function (status, start) {
  const run = ensureState(this).run;
  assert.equal(run.status, status, `exit: got ${run.status}, want ${status}; stderr: ${run.stderr}`);
  assert.equal(run.stderr, '', `unexpected stderr: ${run.stderr}`);
  const found = run.stdout.split('\n').some((line) => line.startsWith(start));
  assert.ok(found, `got no line starting with ${JSON.stringify(start)}; stdout:\n${run.stdout}`);
});

Then(P + 'it exits {int} and prints no line starting with {string}', function (status, start) {
  const run = ensureState(this).run;
  assert.equal(run.status, status, `exit: got ${run.status}, want ${status}; stderr: ${run.stderr}`);
  assert.equal(run.stderr, '', `unexpected stderr: ${run.stderr}`);
  const lines = run.stdout.split('\n').filter((line) => line.startsWith(start));
  assert.deepEqual(lines, [], `got unexpected lines starting with ${JSON.stringify(start)}: ${JSON.stringify(lines)}`);
});
