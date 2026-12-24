'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'ios-best-practices';
const P = SLUG + ': ';
const T = { timeout: -1 };
const PHASES = ['build', 'review', 'doctor'];
const NEW_ID = /\b(IS[1-5]|IT[12]|ID[56]|IP[12])\./;

function state(world) {
  world[SLUG] ??= { dirs: [], folders: {}, output: {}, lines: [] };
  return world[SLUG];
}

function tempDir(s) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-best-'));
  s.dirs.push(dir);
  return dir;
}

function rules(s, args) {
  if (!s.binary) {
    s.binary = path.join(tempDir(s), 'kogen-canon');
    const built = spawnSync('go', ['build', '-o', s.binary, '.'], { encoding: 'utf8' });
    assert.equal(built.status, 0, `go build: ${built.stdout}${built.stderr}`);
  }
  const r = spawnSync(s.binary, ['rules', ...args], { encoding: 'utf8' });
  assert.equal(r.status, 0, `rules ${args.join(' ')}: got exit ${r.status}, want 0; stderr: ${r.stderr}`);
  assert.equal(r.stderr, '', `rules ${args.join(' ')}: unexpected stderr`);
  return r.stdout.split('\n');
}

function lineFor(s, id) {
  const line = s.lines.find((l) => l.startsWith(id + '. '));
  assert.ok(line, `the feature gives no line for ${id}`);
  return line;
}

function newLines(s) {
  return s.lines.filter((l) => NEW_ID.test(l.split(' ')[0]));
}

const words = (list) => list.split(',').map((w) => w.trim());

After(T, function () {
  if (!this[SLUG]) return;
  for (const dir of this[SLUG].dirs) fs.rmSync(dir, { recursive: true, force: true });
  delete this[SLUG];
});

Given(P + 'the iOS rule lines without their dash:', function (text) {
  state(this).lines = text.split('\n');
});

Given(P + 'the folder {string} holds only the file {string} with:', function (name, file, content) {
  const s = state(this);
  s.folders[name] = tempDir(s);
  fs.writeFileSync(path.join(s.folders[name], file), content + '\n');
});

When(P + 'I run kogen-canon rules on each folder in the phases build, review and doctor', T, function () {
  const s = state(this);
  for (const [name, dir] of Object.entries(s.folders)) {
    s.output[name] = Object.fromEntries(PHASES.map((phase) => [phase, rules(s, [dir, '--phase', phase])]));
  }
});

When(P + 'I run kogen-canon rules for the file {string}', T, function (file) {
  const s = state(this);
  s.answer = rules(s, [file]);
});

Then(P + '{string} consists of exactly the rules {string}', function (file, ids) {
  const s = state(this);
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const want = words(ids).map((id) => `- ${lineFor(s, id)}\n`).join('');
  assert.equal(fs.readFileSync(file, 'utf8'), want, `${file}: got other text, want exactly ${ids}`);
});

function assertPrinted(world, name, phases, prefix) {
  const s = state(world);
  const lines = newLines(s);
  assert.equal(lines.length, 11, 'the feature must give 11 new rule lines');
  const missing = phases.flatMap((phase) =>
    lines.filter((l) => !s.output[name][phase].includes(prefix + l)).map((l) => `${phase}: ${prefix}${l.split(' ')[0]}`));
  assert.deepEqual(missing, [], `folder ${name}: rule lines not printed`);
}

Then(P + 'the folder {string} prints each new rule line without its dash in the phases build and doctor', function (name) {
  assertPrinted(this, name, ['build', 'doctor'], '');
});

Then(P + 'the folder {string} prints each new rule line after {string} in the phases review and doctor', function (name, prefix) {
  assertPrinted(this, name, ['review', 'doctor'], prefix);
});

Then(P + 'the folder {string} prints none of the new rule ids in any phase', function (name) {
  const s = state(this);
  for (const phase of PHASES) {
    const output = s.output[name][phase];
    assert.ok(output.some((l) => l !== ''), `folder ${name} phase ${phase}: got no output`);
    assert.deepEqual(output.filter((l) => NEW_ID.test(l)), [], `folder ${name} phase ${phase}: new iOS rules printed`);
  }
});

Then(P + 'that answer has the rule file lines of {string}', function (ids) {
  const s = state(this);
  const missing = words(ids).filter((id) => !s.answer.includes('- ' + lineFor(s, id)));
  assert.deepEqual(missing, [], 'rule lines missing from the answer');
});

Then(P + 'INDEX.tsv has these rows, each with the size of its file as bytes:', function (table) {
  const [header, ...rows] = fs.readFileSync('INDEX.tsv', 'utf8').trimEnd().split('\n').map((l) => l.split('\t'));
  const shape = (row) => ({ ...row, keywords: words(row.keywords).sort().join(',') });
  const want = table.hashes().map((row) => {
    assert.ok(fs.existsSync(row.path), `${row.path} does not exist`);
    return shape({ ...row, bytes: String(fs.statSync(row.path).size) });
  });
  const got = want.map(({ path: file }) => {
    const hits = rows.filter((r) => r[0] === file);
    assert.equal(hits.length, 1, `INDEX.tsv: got ${hits.length} rows for ${file}, want 1`);
    return shape(Object.fromEntries(header.map((column, i) => [column, hits[0][i]])));
  });
  assert.deepEqual(got, want, 'INDEX.tsv rows');
});

Then(P + 'SOURCES.md has a table row for each of the ids {string}', function (ids) {
  const lines = fs.readFileSync('SOURCES.md', 'utf8').split('\n');
  const missing = words(ids).filter((id) => !lines.some((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l)));
  assert.deepEqual(missing, [], 'ids without a SOURCES.md row');
});
