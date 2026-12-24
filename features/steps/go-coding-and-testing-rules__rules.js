'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'go-coding-and-testing-rules';
const P = SLUG + ': ';
const FOLDERS = SLUG + ':folders';
const RUNS = SLUG + ':runs';
const OUTPUT = SLUG + ':output';
const T = { timeout: 110000 };
const PHASES = ['build', 'review', 'doctor'];

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-go-rules-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(dir, 'kogen-canon'), '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed, got exit ${r.status}, want 0: ${r.error || ''}${r.stdout}${r.stderr}`);
    binaryDir = dir;
  }
  return path.join(binaryDir, 'kogen-canon');
}

function rules(args) {
  const r = spawnSync(builtBinary(), ['rules', ...args], { encoding: 'utf8' });
  assert.equal(r.status, 0, `rules ${args.join(' ')}: got exit ${r.status}, want 0: ${r.error || ''}${r.stderr}`);
  assert.equal(r.stderr, '', `rules ${args.join(' ')} wrote to standard error`);
  return r.stdout;
}

const lines = (text) => text.split('\n').filter(Boolean);

function missingLines(runs, phases, prefix, text) {
  const missing = [];
  for (const phase of phases) {
    const got = new Set(lines(runs[phase]));
    for (const line of lines(text)) if (!got.has(prefix + line)) missing.push(`${phase}: ${prefix}${line}`);
  }
  return missing;
}

function indexRows() {
  const [header, ...rows] = lines(fs.readFileSync('INDEX.tsv', 'utf8')).map((line) => line.split('\t'));
  return rows.map((row) => Object.fromEntries(header.map((name, i) => [name, row[i]])));
}

function indexRow(file) {
  const found = indexRows().filter((row) => row.path === file);
  assert.equal(found.length, 1, `INDEX.tsv rows for ${file}: got ${found.length}, want 1`);
  return found[0];
}

After(function () {
  for (const folder of this[FOLDERS] || []) fs.rmSync(folder, { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder with only the file {string} containing {string}', function (name, content) {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-go-rules-'));
  this[FOLDERS] = [...(this[FOLDERS] || []), folder];
  fs.writeFileSync(path.join(folder, name), content + '\n');
});

When(P + 'I run kogen-canon rules on the folder in the phases build, review and doctor', T, function () {
  const folder = this[FOLDERS].at(-1);
  this[RUNS] = Object.fromEntries(PHASES.map((phase) => [phase, rules([folder, '--phase', phase])]));
});

Then(P + 'the phases {word} and {word} print each of these lines:', function (first, second, text) {
  assert.deepEqual(missingLines(this[RUNS], [first, second], '', text), [], 'got output without these lines, want each of them');
});

Then(P + 'the phases {word} and {word} print {string} followed by each of these lines:', function (first, second, prefix, text) {
  assert.deepEqual(missingLines(this[RUNS], [first, second], prefix, text), [], 'got output without these lines, want each of them');
});

Then(P + 'no phase prints a line that starts with one of {string}, with or without {string} before it', function (ids, breach) {
  const printed = [];
  for (const phase of PHASES) {
    assert.notEqual(this[RUNS][phase], '', `phase ${phase}: got no output, want the rules of the folder's stack`);
    for (const line of lines(this[RUNS][phase])) {
      const rule = line.startsWith(breach) ? line.slice(breach.length) : line;
      if (ids.split(' ').some((id) => rule.startsWith(id))) printed.push(`${phase}: ${line}`);
    }
  }
  assert.deepEqual(printed, [], 'got Go rules for a folder without go.mod, want none');
});

When(P + 'I run kogen-canon rules on the file name {string}', T, function (name) {
  this[OUTPUT] = rules([name]);
});

Then(P + 'it prints the text of each of these rules:', function (text) {
  const missing = lines(text).filter((rule) => !this[OUTPUT].includes(rule));
  assert.deepEqual(missing, [], `got output without these rules, want each of them; got:\n${this[OUTPUT]}`);
});

Then(P + 'the file {string} holds exactly these lines:', function (file, text) {
  assert.equal(fs.readFileSync(file, 'utf8'), text + '\n', `${file}: got other content than the wanted lines`);
});

Then(P + 'INDEX.tsv states the byte size that {string} gives for {string}', function (command, file) {
  const [program, ...args] = command.split(' ');
  const r = spawnSync(program, [...args, file], { encoding: 'utf8' });
  assert.equal(r.status, 0, `${command} ${file}: got exit ${r.status}, want 0: ${r.error || ''}${r.stderr}`);
  const size = r.stdout.trim().split(/\s+/)[0];
  assert.equal(indexRow(file).bytes, size, `INDEX.tsv bytes of ${file}: got ${indexRow(file).bytes}, want ${size}`);
});

Then(P + 'the INDEX.tsv rows have these values:', function (table) {
  const want = table.hashes();
  const got = want.map((wanted) => {
    const row = indexRow(wanted.path);
    return Object.fromEntries(Object.keys(wanted).map((column) => [column, row[column]]));
  });
  assert.deepEqual(got, want, 'got other INDEX.tsv values than wanted');
});

Then(P + 'SOURCES.md has exactly one row with a source for each of {string}', function (ids) {
  const rows = lines(fs.readFileSync('SOURCES.md', 'utf8'));
  const wrong = ids.split(' ')
    .map((id) => ({ id, rows: rows.filter((row) => row.startsWith(`| ${id} |`)) }))
    .filter(({ rows: found }) => found.length !== 1 || !/^\|[^|]+\|\s*[^|\s].*\|$/.test(found[0]))
    .map(({ id, rows: found }) => `${id}: got ${found.length} rows, want one with a source`);
  assert.deepEqual(wrong, [], 'SOURCES.md rows are missing, repeated or without a source');
});

Then(P + 'the command {string} passes in the repository', T, function (command) {
  const [program, ...args] = command.split(' ');
  const r = spawnSync(program, args, { encoding: 'utf8' });
  assert.equal(r.status, 0, `${command}: got exit ${r.status}, want 0: ${r.error || ''}\n${r.stdout}${r.stderr}`);
});
