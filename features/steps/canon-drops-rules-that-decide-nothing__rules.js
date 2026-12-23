'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'canon-drops-rules-that-decide-nothing';
const P = SLUG + ': ';
const FOLDER = SLUG + ':folder';
const RUNS = SLUG + ':runs';
const T = { timeout: 110000 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-drops-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(dir, 'kogen-canon'), '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.error || ''}${r.stdout}${r.stderr}`);
    binaryDir = dir;
  }
  return path.join(binaryDir, 'kogen-canon');
}

const words = (text) => text.split(/[\s,]+/).filter(Boolean);
const lines = (text) => text.split('\n').filter(Boolean);
const indexRows = () => lines(fs.readFileSync('INDEX.tsv', 'utf8')).slice(1).map((line) => line.split('\t'));
const sourceIds = () => lines(fs.readFileSync('SOURCES.md', 'utf8')).map((line) => /^\| (\S+) \| \S/.exec(line)).filter(Boolean).map((m) => m[1]);
const ruleIds = (file) => lines(fs.readFileSync(file, 'utf8')).map((line) => /^- ([A-Z]+[0-9]+)\. /.exec(line)).filter(Boolean).map((m) => m[1]);
const columnIds = (column) => column.split(';').map((entry) => entry.split(':')[0]);

After(function () {
  if (this[FOLDER]) fs.rmSync(this[FOLDER], { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder with only the file {string} containing:', function (name, text) {
  this[FOLDER] = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-drops-'));
  fs.writeFileSync(path.join(this[FOLDER], name), text + '\n');
});

When(P + 'I run kogen-canon rules on the folder in the phases build, review and doctor', T, function () {
  this[RUNS] = {};
  for (const phase of ['build', 'review', 'doctor']) {
    const r = spawnSync(builtBinary(), ['rules', this[FOLDER], '--phase', phase], { encoding: 'utf8' });
    assert.equal(r.status, 0, `phase ${phase} exited ${r.status}: ${r.error || ''}${r.stderr}`);
    assert.equal(r.stderr, '', `phase ${phase} wrote to standard error`);
    this[RUNS][phase] = r.stdout;
  }
});

Then(P + 'no phase prints a line that starts with one of these ids and a full stop, with or without {string} before it:', function (breach, ids) {
  const removed = words(ids);
  const printed = [];
  for (const [phase, stdout] of Object.entries(this[RUNS])) {
    assert.notEqual(stdout, '', `phase ${phase} printed nothing`);
    for (const line of lines(stdout)) {
      const rule = line.startsWith(breach) ? line.slice(breach.length) : line;
      if (removed.some((id) => rule.startsWith(id + '.'))) printed.push(`${phase}: ${line}`);
    }
  }
  assert.deepEqual(printed, [], 'removed rules are still printed');
});

Then(P + 'the phases {word} and {word} still print each of these lines:', function (first, second, text) {
  const missing = [];
  for (const phase of [first, second]) {
    const got = new Set(lines(this[RUNS][phase]));
    for (const line of lines(text)) if (!got.has(line)) missing.push(`${phase}: ${line}`);
  }
  assert.deepEqual(missing, [], 'kept rules are missing or changed');
});

Then(P + 'the answers have these sizes and SHA-256 values:', function (table) {
  const want = table.hashes();
  const got = want.map(({ phase }) => {
    const stdout = this[RUNS][phase];
    return { phase, bytes: String(Buffer.byteLength(stdout)), sha: createHash('sha256').update(stdout).digest('hex') };
  });
  assert.deepEqual(got, want, 'the answer differs from the recorded answer');
});

Then(P + 'every row of INDEX.tsv of the kind {string} states the size of its file', function (kind) {
  const rows = indexRows().filter((row) => row[5] === kind);
  assert.notEqual(rows.length, 0, `INDEX.tsv has no row of the kind ${kind}`);
  const wrong = rows.filter((row) => row[4] !== String(fs.statSync(row[0]).size))
    .map((row) => `${row[0]}: got ${row[4]}, want ${fs.statSync(row[0]).size}`);
  assert.deepEqual(wrong, [], 'INDEX.tsv states wrong sizes');
});

Then(P + 'no row of INDEX.tsv names one of these rules:', function (ids) {
  const removed = words(ids);
  const named = [];
  for (const row of indexRows()) {
    for (const id of new Set([...columnIds(row[6]), ...columnIds(row[7])])) {
      if (removed.includes(id)) named.push(`${row[0]}: ${id}`);
    }
  }
  assert.deepEqual(named, [], 'INDEX.tsv still names removed rules');
});

Then(P + 'these rule files and their rows of INDEX.tsv keep these rules in this order and these globs and keywords:', function (table) {
  const want = table.hashes();
  const rows = indexRows();
  const got = want.map(({ file, rules }) => {
    const row = rows.find((r) => r[0] === file);
    assert.ok(row, `INDEX.tsv has no row for ${file}`);
    const kept = (ids) => ids.filter((id) => words(rules).includes(id)).join(' ');
    const inFile = kept(ruleIds(file));
    for (const column of [row[6], row[7]]) {
      assert.equal(kept(columnIds(column)), inFile, `INDEX.tsv: the row of ${file} names other rules than the file`);
    }
    return { file, rules: inFile, globs: row[2], keywords: row[3] };
  });
  assert.deepEqual(got, want, 'a rule file or its INDEX.tsv row lost something it keeps');
});

Then(P + 'SOURCES.md has no row for any of these rules:', function (ids) {
  const rows = sourceIds();
  assert.deepEqual(words(ids).filter((id) => rows.includes(id)), [], 'SOURCES.md still has rows for removed rules');
});

Then(P + 'SOURCES.md keeps one row for each of these rules:', function (ids) {
  const rows = sourceIds();
  assert.deepEqual(words(ids).filter((id) => rows.filter((row) => row === id).length !== 1), [], 'SOURCES.md lost or repeats rows of kept rules');
});

Then(P + 'README.md says:', function (sentence) {
  const plain = (text) => text.replace(/\s+/g, ' ').trim();
  assert.ok(plain(fs.readFileSync('README.md', 'utf8')).includes(plain(sentence)), `README.md does not say: ${plain(sentence)}`);
});

Then(P + 'make check passes in the repository', T, function () {
  const r = spawnSync('make', ['check'], { encoding: 'utf8' });
  assert.equal(r.status, 0, `make check exited ${r.status}: ${r.error || ''}\n${r.stdout}${r.stderr}`);
});
