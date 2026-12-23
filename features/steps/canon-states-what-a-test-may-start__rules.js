'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'canon-states-what-a-test-may-start';
const P = SLUG + ': ';
const FOLDERS = SLUG + ':folders';
const RUNS = SLUG + ':runs';
const T = { timeout: 110000 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-may-start-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(dir, 'kogen-canon'), '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.error || ''}${r.stdout}${r.stderr}`);
    binaryDir = dir;
  }
  return path.join(binaryDir, 'kogen-canon');
}

const lines = (text) => text.split('\n').filter(Boolean);

function indexRow(file) {
  const [header, ...rows] = lines(fs.readFileSync('INDEX.tsv', 'utf8')).map((line) => line.split('\t'));
  const matching = rows.filter((row) => row[0] === file);
  assert.equal(matching.length, 1, `INDEX.tsv: want one row for ${file}, got ${matching.length}`);
  return Object.fromEntries(header.map((column, i) => [column, matching[0][i]]));
}

function assertPrintedOnce(runs, phases, prefix, text) {
  const rules = lines(text);
  assert.notEqual(rules.length, 0, 'the step names no rule');
  const wrong = [];
  for (const phase of phases) {
    const got = lines(runs[phase]);
    for (const rule of rules) {
      const count = got.filter((line) => line === prefix + rule).length;
      if (count !== 1) wrong.push(`${phase}: got ${count} lines, want 1: ${prefix + rule}`);
    }
  }
  assert.deepEqual(wrong, [], 'the rules are not printed as stated');
}

After(function () {
  for (const folder of Object.values(this[FOLDERS] || {})) fs.rmSync(folder, { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder with only the file {string} containing {string}', function (name, content) {
  this[FOLDERS] ??= {};
  this[FOLDERS][name] = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-may-start-'));
  fs.writeFileSync(path.join(this[FOLDERS][name], name), content + '\n');
});

When(P + 'I run kogen-canon rules on each folder in the phases build, review and doctor', T, function () {
  this[RUNS] = {};
  for (const [name, folder] of Object.entries(this[FOLDERS])) {
    this[RUNS][name] = {};
    for (const phase of ['build', 'review', 'doctor']) {
      const r = spawnSync(builtBinary(), ['rules', folder, '--phase', phase], { encoding: 'utf8' });
      assert.equal(r.status, 0, `${name}, phase ${phase} exited ${r.status}: ${r.error || ''}${r.stderr}`);
      assert.equal(r.stderr, '', `${name}, phase ${phase} wrote to standard error`);
      this[RUNS][name][phase] = r.stdout;
    }
  }
});

Then(P + 'for the folder with {string} the phases {word} and {word} each print exactly one line equal to each of these rules:', function (name, first, second, text) {
  assertPrintedOnce(this[RUNS][name], [first, second], '', text);
});

Then(P + 'for the folder with {string} the phases {word} and {word} each print exactly one line equal to {string} followed by each of these rules:', function (name, first, second, prefix, text) {
  assertPrintedOnce(this[RUNS][name], [first, second], prefix, text);
});

Then(P + 'for the folder with {string} no phase prints a line that starts with {string} or {string}, with or without {string} before it', function (name, firstId, secondId, breach) {
  const printed = [];
  for (const [phase, stdout] of Object.entries(this[RUNS][name])) {
    assert.notEqual(stdout, '', `phase ${phase} printed nothing`);
    for (const line of lines(stdout)) {
      const rule = line.startsWith(breach) ? line.slice(breach.length) : line;
      if (rule.startsWith(firstId) || rule.startsWith(secondId)) printed.push(`${phase}: ${line}`);
    }
  }
  assert.deepEqual(printed, [], `the folder with ${name} gets the rules`);
});

Then(P + 'the file {string} begins with these lines:', function (file, text) {
  const want = lines(text);
  assert.deepEqual(lines(fs.readFileSync(file, 'utf8')).slice(0, want.length), want, `${file} does not begin with these lines`);
});

Then(P + 'the INDEX.tsv row of {string} keeps the globs {string} and the keywords {string}', function (file, globs, keywords) {
  const row = indexRow(file);
  assert.deepEqual({ globs: row.globs, keywords: row.keywords }, { globs, keywords }, `INDEX.tsv: the row of ${file} changed`);
});

Then(P + 'the INDEX.tsv row of {string} states the size of the file', function (file) {
  assert.equal(indexRow(file).bytes, String(fs.statSync(file).size), `INDEX.tsv states a wrong size for ${file}`);
});

Then(P + 'the INDEX.tsv row of {string} has these check columns:', function (file, table) {
  const row = indexRow(file);
  const want = table.hashes();
  const got = want.map(({ column }) => ({ column, value: row[column] }));
  assert.deepEqual(got, want, `INDEX.tsv: the check columns of ${file} differ`);
});

Then(P + 'SOURCES.md has exactly one row for each of {string} and {string}, with the source {string}', function (firstId, secondId, source) {
  const rows = lines(fs.readFileSync('SOURCES.md', 'utf8')).map((line) => /^\| (\S+) \| (.*) \|$/.exec(line)).filter(Boolean);
  for (const id of [firstId, secondId]) {
    const found = rows.filter((row) => row[1] === id);
    assert.equal(found.length, 1, `SOURCES.md: got ${found.length} rows for ${id}, want 1`);
    assert.ok(found[0][2].includes(source), `SOURCES.md: the row of ${id} does not name the source ${source}: ${found[0][0]}`);
  }
});

Then(P + 'make check passes in the repository', T, function () {
  const r = spawnSync('make', ['check'], { encoding: 'utf8' });
  assert.equal(r.status, 0, `make check exited ${r.status}: ${r.error || ''}\n${r.stdout}${r.stderr}`);
});
