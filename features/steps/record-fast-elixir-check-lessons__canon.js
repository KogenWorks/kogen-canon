'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'record-fast-elixir-check-lessons: ';
const KEY = 'record-fast-elixir-check-lessons:state';
const T = { timeout: 110000 };

After(function () {
  const state = this[KEY];
  if (state) {
    for (const dir of state.dirs) fs.rmSync(dir, { recursive: true, force: true });
    delete this[KEY];
  }
});

function tempDir(world, prefix) {
  world[KEY] = world[KEY] || { dirs: [] };
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), prefix));
  world[KEY].dirs.push(dir);
  return dir;
}

Then(P + 'the file {string} holds exactly these lines:', function (file, text) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  assert.equal(fs.readFileSync(file, 'utf8'), text + '\n', `${file}: got other text than want`);
});

Given(P + 'a folder with only an empty {string}', function (name) {
  const dir = tempDir(this, 'canon-fast-check-repo-');
  fs.writeFileSync(path.join(dir, name), '');
  this[KEY].repo = dir;
});

When(P + 'I run kogen-canon rules on the folder in the phase {string}', T, function (phase) {
  const binary = path.join(tempDir(this, 'canon-fast-check-bin-'), 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  assert.equal(built.status, 0, `go build: got exit ${built.status}, want 0: ${built.stdout}${built.stderr}`);
  const run = spawnSync(binary, ['rules', this[KEY].repo, '--phase', phase], { encoding: 'utf8' });
  this[KEY].run = { status: run.status, stdout: run.stdout || '', stderr: run.stderr || '' };
});

Then(P + 'it exits {int} and a line starting with {string} contains {string}', function (status, start, part) {
  const run = this[KEY].run;
  assert.equal(run.status, status, `exit: got ${run.status}, want ${status}; stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(start));
  assert.ok(line, `got no line starting with ${JSON.stringify(start)}; stdout:\n${run.stdout}`);
  assert.ok(line.includes(part), `got ${line}\nwant it to contain ${JSON.stringify(part)}`);
});

Then(P + 'INDEX.tsv has one row for {string} with stack {string}, kind {string}, globs {string}, keywords {string} and the byte count of the file', function (file, stack, kind, globs, keywords) {
  const rows = fs.readFileSync('INDEX.tsv', 'utf8').split('\n').map((row) => row.split('\t')).filter((row) => row[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv: got ${rows.length} rows for ${file}, want 1`);
  const [, gotStack, gotGlobs, gotKeywords, gotBytes, gotKind] = rows[0];
  assert.deepEqual(
    { stack: gotStack, kind: gotKind, globs: gotGlobs, keywords: gotKeywords, bytes: gotBytes },
    { stack, kind, globs, keywords, bytes: String(fs.statSync(file).size) },
    `INDEX.tsv row of ${file}`,
  );
});

Then(P + 'one sentence outside the table rows of {string} contains {string} and {string}', function (file, name, source) {
  const notes = fs.readFileSync(file, 'utf8').split('\n').filter((line) => !line.startsWith('|')).join('\n');
  const sentences = notes.split(/\n\s*\n/).flatMap((paragraph) => paragraph.replace(/\s+/g, ' ').split(/(?<=\.) /));
  assert.ok(
    sentences.some((s) => s.includes(name) && s.includes(source)),
    `${file}: got no note sentence with ${JSON.stringify(name)} and ${JSON.stringify(source)}`,
  );
});
