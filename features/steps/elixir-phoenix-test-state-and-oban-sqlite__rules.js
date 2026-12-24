'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'elixir-phoenix-test-state-and-oban-sqlite';
const P = SLUG + ': ';
const SCRATCH = SLUG + ':scratch';
const FOLDERS = SLUG + ':folders';
const TASK = SLUG + ':task';
const RUNS = SLUG + ':runs';
const T = { timeout: 110000 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-test-state-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(dir, 'kogen-canon'), '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.error || ''}${r.stdout}${r.stderr}`);
    binaryDir = dir;
  }
  return path.join(binaryDir, 'kogen-canon');
}

function scratch(world) {
  world[SCRATCH] ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-test-state-'));
  return world[SCRATCH];
}

const lines = (text) => text.split('\n').filter(Boolean);

function indexRow(file) {
  const [header, ...rows] = lines(fs.readFileSync('INDEX.tsv', 'utf8')).map((line) => line.split('\t'));
  const matching = rows.filter((row) => row[0] === file);
  assert.equal(matching.length, 1, `INDEX.tsv: got ${matching.length} rows for ${file}, want 1`);
  return Object.fromEntries(header.map((column, i) => [column, matching[0][i]]));
}

const sourceRows = (id) => lines(fs.readFileSync('SOURCES.md', 'utf8')).filter((line) => line.startsWith(`| ${id} |`));

function runsOf(world, name, phase) {
  const runs = world[RUNS].filter((run) => run.name === name && (!phase || run.phase === phase));
  assert.notEqual(runs.length, 0, `no run of ${name} in phase ${phase || 'any'}`);
  return runs;
}

After(function () {
  if (this[SCRATCH]) fs.rmSync(this[SCRATCH], { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder {string} with the file {string} containing:', function (name, file, text) {
  const folder = path.join(scratch(this), name);
  fs.mkdirSync(folder);
  fs.writeFileSync(path.join(folder, file), text + '\n');
  this[FOLDERS] ??= {};
  this[FOLDERS][name] = folder;
});

Given(P + 'a task file containing {string}', function (text) {
  this[TASK] = path.join(scratch(this), 'task.txt');
  fs.writeFileSync(this[TASK], text + '\n');
});

When(P + 'I run kogen-canon rules on every folder in the phases build, review and doctor, with and without the task file', T, function () {
  this[RUNS] = [];
  for (const [name, folder] of Object.entries(this[FOLDERS])) {
    for (const phase of ['build', 'review', 'doctor']) {
      for (const extra of [[], ['--task', this[TASK]]]) {
        const r = spawnSync(builtBinary(), ['rules', folder, '--phase', phase, ...extra], { encoding: 'utf8' });
        assert.equal(r.status, 0, `${name}, phase ${phase} exited ${r.status}: ${r.error || ''}${r.stderr}`);
        assert.equal(r.stderr, '', `${name}, phase ${phase} wrote to standard error`);
        this[RUNS].push({ name, phase, task: extra.length > 0, stdout: r.stdout });
      }
    }
  }
});

Then(P + 'every {word} run of {string} prints each of these lines exactly once:', function (phase, name, text) {
  const wrong = [];
  for (const run of runsOf(this, name, phase)) {
    const got = lines(run.stdout);
    for (const want of lines(text)) {
      const count = got.filter((line) => line === want).length;
      if (count !== 1) wrong.push(`${phase}${run.task ? ' with task' : ''}: got ${count} lines, want 1: ${want}`);
    }
  }
  assert.deepEqual(wrong, [], 'the lines are not printed as stated');
});

Then(P + 'no run of {string} prints any of {string}', function (name, list) {
  const printed = [];
  for (const run of runsOf(this, name)) {
    assert.notEqual(run.stdout, '', `${name}, phase ${run.phase} printed nothing`);
    for (const word of list.split(', ')) {
      if (run.stdout.includes(word)) printed.push(`${run.phase}: ${word}`);
    }
  }
  assert.deepEqual(printed, [], `the folder ${name} gets Elixir entries`);
});

Then(P + 'every build run of {string} prints one line starting with {string} and ending with:', function (name, start, end) {
  for (const run of runsOf(this, name, 'build')) {
    const found = lines(run.stdout).filter((line) => line.startsWith(start));
    assert.equal(found.length, 1, `build: got ${found.length} lines starting with ${start}, want 1`);
    assert.ok(found[0].endsWith(' ' + end), `build: got ${found[0]}\nwant it to end with ${end}`);
  }
});

Then(P + 'the file {string} contains exactly these lines:', function (file, text) {
  const got = fs.readFileSync(file, 'utf8');
  assert.equal(got, text + '\n', `${file}: got other text than want`);
});

Then(P + 'these files have these SHA-256 values:', function (table) {
  const want = table.hashes();
  const got = want.map(({ file }) => ({ file, sha256: createHash('sha256').update(fs.readFileSync(file)).digest('hex') }));
  assert.deepEqual(got, want, 'got other file contents than want');
});

Then(P + 'INDEX.tsv states the byte size of each of these files:', function (table) {
  for (const [file] of table.raw()) {
    assert.equal(indexRow(file).bytes, String(fs.statSync(file).size), `INDEX.tsv: got a wrong size for ${file}`);
  }
});

Then(P + 'INDEX.tsv has these values:', function (table) {
  const want = table.hashes();
  const got = want.map(({ file, column }) => ({ file, column, value: indexRow(file)[column] }));
  assert.deepEqual(got, want, 'INDEX.tsv: got other values than want');
});

Then(P + 'SOURCES.md has exactly one row for each of {string}', function (ids) {
  for (const id of ids.split(', ')) {
    assert.equal(sourceRows(id).length, 1, `SOURCES.md: got ${sourceRows(id).length} rows for ${id}, want 1`);
  }
});

Then(P + 'the SOURCES.md row of {string} names each of these:', function (id, table) {
  const rows = sourceRows(id);
  assert.equal(rows.length, 1, `SOURCES.md: got ${rows.length} rows for ${id}, want 1`);
  for (const [name] of table.raw()) {
    assert.ok(rows[0].includes(name), `SOURCES.md: got ${rows[0]}\nwant it to name ${name}`);
  }
});

Then(P + 'the command {string} passes in the repository', T, function (command) {
  const r = spawnSync(command, { shell: true, encoding: 'utf8' });
  assert.equal(r.status, 0, `${command}: got exit ${r.status}, want 0: ${r.error || ''}\n${r.stdout}${r.stderr}`);
});
