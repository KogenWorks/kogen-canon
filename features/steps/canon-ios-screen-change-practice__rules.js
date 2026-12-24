'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'canon-ios-screen-change-practice';
const P = SLUG + ': ';
const T = { timeout: -1 };

function state(world) {
  world[SLUG] ??= { dirs: [], lines: [], output: [] };
  return world[SLUG];
}

function tempDir(s) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-screen-'));
  s.dirs.push(dir);
  return dir;
}

function makeFolder(s, files) {
  const dir = tempDir(s);
  for (const [name, content] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(dir, name)), { recursive: true });
    fs.writeFileSync(path.join(dir, name), content);
  }
  return dir;
}

function rules(s, dir, phase) {
  if (!s.binary) {
    s.binary = path.join(tempDir(s), 'kogen-canon');
    const built = spawnSync('go', ['build', '-o', s.binary, '.'], { encoding: 'utf8' });
    assert.equal(built.status, 0, `go build: ${built.stdout}${built.stderr}`);
  }
  const r = spawnSync(s.binary, ['rules', dir, '--phase', phase], { encoding: 'utf8' });
  assert.equal(r.status, 0, `rules --phase ${phase}: got exit ${r.status}, want 0; stderr: ${r.stderr}`);
  assert.equal(r.stderr, '', `rules --phase ${phase}: unexpected stderr`);
  return r.stdout.split('\n');
}

const words = (list) => list.split(',').map((w) => w.trim());

function lineFor(s, id) {
  const line = s.lines.find((l) => l.startsWith(id + '. '));
  assert.ok(line, `the feature gives no line for ${id}`);
  return line;
}

function assertPrinted(s, ids, prefix) {
  const missing = words(ids).filter((id) => !s.output.includes(prefix + lineFor(s, id)));
  assert.deepEqual(missing, [], `rule lines not printed after ${JSON.stringify(prefix)}`);
}

After(T, function () {
  if (!this[SLUG]) return;
  for (const dir of this[SLUG].dirs) fs.rmSync(dir, { recursive: true, force: true });
  delete this[SLUG];
});

Given(P + 'the iOS rule lines without their dash:', function (text) {
  state(this).lines = text.split('\n');
});

Given(P + 'a made-up folder holding a project.yml with a {string} line and one Swift file', function (marker) {
  const s = state(this);
  s.ios = makeFolder(s, {
    'project.yml': `name: Demo\n${marker}\n  Demo:\n    type: application\n`,
    'Sources/ContentView.swift': 'import SwiftUI\n',
  });
});

Given(P + 'a made-up folder holding only a Go module', function () {
  const s = state(this);
  s.go = makeFolder(s, { 'go.mod': 'module example.com/demo\n' });
});

When(P + 'I run kogen-canon rules on the folder for the phase {string}', T, function (phase) {
  const s = state(this);
  s.output = rules(s, s.ios, phase);
});

Then(P + 'the output prints the lines of {string}', function (ids) {
  assertPrinted(state(this), ids, '');
});

Then(P + 'the output prints the lines of {string} after {string}', function (ids, prefix) {
  assertPrinted(state(this), ids, prefix);
});

Then(P + 'the output does not hold {string}', function (text) {
  const s = state(this);
  assert.deepEqual(s.output.filter((l) => l.includes(text)), [], `the output still holds ${JSON.stringify(text)}`);
});

Then(P + 'the Go module folder prints none of the lines of {string} in the phase {string}', T, function (ids, phase) {
  const s = state(this);
  const output = rules(s, s.go, phase);
  assert.ok(output.some((l) => l !== ''), 'the Go module folder got no output');
  const leaked = words(ids).filter((id) => output.some((l) => l.includes(lineFor(s, id))));
  assert.deepEqual(leaked, [], 'iOS rules printed for the Go module folder');
});

Then(P + 'INDEX.tsv and SOURCES.md record these rules:', function (table) {
  const [header, ...rows] = fs.readFileSync('INDEX.tsv', 'utf8').trimEnd().split('\n').map((l) => l.split('\t'));
  const sources = fs.readFileSync('SOURCES.md', 'utf8').split('\n');
  const problems = [];
  for (const { path: file, ids } of table.hashes()) {
    const hits = rows.filter((r) => r[0] === file);
    assert.equal(hits.length, 1, `INDEX.tsv: got ${hits.length} rows for ${file}, want 1`);
    const row = Object.fromEntries(header.map((column, i) => [column, hits[0][i]]));
    const size = String(fs.statSync(file).size);
    if (row.bytes !== size) problems.push(`INDEX.tsv: ${file} bytes got ${row.bytes}, want ${size}`);
    const text = fs.readFileSync(file, 'utf8').split('\n');
    for (const id of words(ids)) {
      if (!text.includes('- ' + lineFor(this[SLUG], id))) problems.push(`${file}: no line for ${id}`);
      for (const [column, value] of [['check_could_replace', 'none'], ['model_follows_unprompted', 'no']]) {
        if (!row[column].split(';').includes(`${id}:${value}`)) problems.push(`INDEX.tsv: ${file} ${column} lacks ${id}:${value}`);
      }
      if (!sources.some((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l))) problems.push(`SOURCES.md: no row for ${id}`);
    }
  }
  assert.deepEqual(problems, [], 'rule records');
});
