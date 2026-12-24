'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'cross-stack-workflow-and-cucumber-rules';
const P = SLUG + ': ';
const FOLDERS = SLUG + ':folders';
const RUNS = SLUG + ':runs';
const T = { timeout: 110000 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cross-stack-bin-'));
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

function output(world, folder, phase) {
  const stdout = world[RUNS][folder][phase];
  assert.notEqual(stdout, undefined, `the folder ${folder} was not run in phase ${phase}`);
  return lines(stdout);
}

function assertPrintedOnce(world, folder, phases, prefix, text) {
  const wrong = [];
  for (const phase of phases) {
    const got = output(world, folder, phase);
    for (const rule of lines(text)) {
      const count = got.filter((line) => line === prefix + rule).length;
      if (count !== 1) wrong.push(`${phase}: got ${count} lines, want 1: ${prefix + rule}`);
    }
  }
  assert.deepEqual(wrong, [], `folder ${folder}: the rules are not printed as stated`);
}

function makeFolder(world, folder, file, content) {
  world[FOLDERS] ??= {};
  world[FOLDERS][folder] = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cross-stack-'));
  fs.writeFileSync(path.join(world[FOLDERS][folder], file), content + '\n');
}

After(function () {
  for (const folder of Object.values(this[FOLDERS] || {})) fs.rmSync(folder, { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder {string} with only the file {string} containing {string}', function (folder, file, content) {
  makeFolder(this, folder, file, content);
});

Given(P + 'a folder {string} with only the file {string} containing:', function (folder, file, content) {
  makeFolder(this, folder, file, content);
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

Then(P + 'the folder {string} prints each of these lines exactly once in the phases {word} and {word}:', function (folder, first, second, text) {
  assertPrintedOnce(this, folder, [first, second], '', text);
});

Then(P + 'the folder {string} prints each of these lines exactly once in the phase {word}:', function (folder, phase, text) {
  assertPrintedOnce(this, folder, [phase], '', text);
});

Then(P + 'the folder {string} prints {string} followed by each of these lines exactly once in the phase {word}:', function (folder, prefix, phase, text) {
  assertPrintedOnce(this, folder, [phase], prefix, text);
});

Then(P + 'the folder {string} prints no rule with the id {string}, {string} or {string} in any phase', function (folder, first, second, third) {
  const printed = [];
  for (const phase of ['build', 'review', 'doctor']) {
    const got = output(this, folder, phase);
    assert.notEqual(got.length, 0, `folder ${folder} phase ${phase} printed nothing`);
    for (const line of got) {
      const rule = line.replace(/^Breach: /, '');
      if ([first, second, third].some((id) => rule.startsWith(id + '.'))) printed.push(`${phase}: ${line}`);
    }
  }
  assert.deepEqual(printed, [], `the folder ${folder} gets the Cucumber rules`);
});

Then(P + 'the INDEX.tsv row of {string} states the byte count that {string} gives', function (file, command) {
  const [program, ...args] = command.split(' ');
  const r = spawnSync(program, [...args, file], { encoding: 'utf8' });
  assert.equal(r.status, 0, `${command} ${file} exited ${r.status}: ${r.error || ''}${r.stderr}`);
  assert.equal(indexRow(file).bytes, r.stdout.trim().split(/\s+/)[0], `INDEX.tsv states a wrong size for ${file}`);
});

Then(P + 'the INDEX.tsv rows have these values:', function (table) {
  const want = table.hashes();
  const got = want.map((expected) => {
    const row = indexRow(expected.path);
    return Object.fromEntries(Object.keys(expected).map((column) => [column, row[column]]));
  });
  assert.deepEqual(got, want, 'INDEX.tsv rows differ');
});

Then(P + 'SOURCES.md has exactly one row with a source for each of the ids {string}', function (ids) {
  const rows = lines(fs.readFileSync('SOURCES.md', 'utf8'));
  const wrong = ids.split(' ')
    .map((id) => [id, rows.filter((row) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*[^\\s|].*\\|$`).test(row)).length])
    .filter(([, count]) => count !== 1)
    .map(([id, count]) => `${id}: got ${count} rows, want 1`);
  assert.deepEqual(wrong, [], 'SOURCES.md rows are wrong');
});

Then(P + 'the file {string} is its old content with SHA-256 {string} followed by exactly these lines:', function (file, digest, text) {
  const content = fs.readFileSync(file, 'utf8');
  const added = text + '\n';
  assert.ok(content.endsWith(added), `${file} does not end with the new lines as stated; got:\n${content}`);
  const old = content.slice(0, -added.length);
  assert.equal(createHash('sha256').update(old).digest('hex'), digest, `${file}: the existing rules changed or other lines were added; got:\n${old}`);
});

Then(P + 'the command {string} passes in the repository', T, function (command) {
  const [program, ...args] = command.split(' ');
  const r = spawnSync(program, args, { encoding: 'utf8' });
  assert.equal(r.status, 0, `${command} exited ${r.status}: ${r.error || ''}\n${r.stdout}${r.stderr}`);
});
