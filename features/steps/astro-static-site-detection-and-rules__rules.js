'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const SLUG = 'astro-static-site-detection-and-rules';
const P = SLUG + ': ';
const FOLDERS = SLUG + ':folders';
const TEMPS = SLUG + ':temps';
const RUNS = SLUG + ':runs';
const FILE_RUN = SLUG + ':file-run';
const T = { timeout: 110000 };
const PHASES = ['build', 'review', 'doctor'];
const BREACH = 'Breach: ';

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-astro-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(dir, 'kogen-canon'), '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build failed (exit ${r.status}): ${r.error || ''}${r.stdout}${r.stderr}`);
    binaryDir = dir;
  }
  return path.join(binaryDir, 'kogen-canon');
}

const lines = (text) => text.split('\n').filter(Boolean);
const names = (list) => list.split(',').map((name) => name.trim());

function temp(world) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-astro-'));
  (world[TEMPS] ??= []).push(dir);
  return dir;
}

function folder(world, name) {
  world[FOLDERS] ??= {};
  world[FOLDERS][name] ??= temp(world);
  return world[FOLDERS][name];
}

function run(args) {
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8' });
  assert.equal(r.status, 0, `kogen-canon ${args.join(' ')} exited ${r.status}: ${r.error || ''}${r.stderr}`);
  assert.equal(r.stderr, '', `kogen-canon ${args.join(' ')} wrote to standard error`);
  return r.stdout;
}

function outputs(world, name) {
  const found = (world[RUNS] || {})[name];
  assert.ok(found, `no run for the folder ${name}`);
  return found;
}

function indexRow(file) {
  const [header, ...rows] = lines(fs.readFileSync('INDEX.tsv', 'utf8')).map((line) => line.split('\t'));
  const matching = rows.filter((row) => row[0] === file);
  assert.equal(matching.length, 1, `INDEX.tsv: want one row for ${file}, got ${matching.length}`);
  return Object.fromEntries(header.map((column, i) => [column, matching[0][i]]));
}

After(function () {
  for (const dir of this[TEMPS] || []) fs.rmSync(dir, { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'these fixture folders with their files:', function (table) {
  for (const { folder: name, file, content } of table.hashes()) {
    const target = path.join(folder(this, name), file);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, content + '\n');
  }
});

Given(P + 'the folder {string} has a symbolic link {string} to a file outside it containing {string}', function (name, file, content) {
  const target = path.join(temp(this), file);
  fs.writeFileSync(target, content + '\n');
  fs.symlinkSync(target, path.join(folder(this, name), file));
});

When(P + 'I run kogen-canon rules on every fixture folder in the phases build, review and doctor', T, function () {
  this[RUNS] = {};
  for (const [name, dir] of Object.entries(this[FOLDERS])) {
    this[RUNS][name] = Object.fromEntries(PHASES.map((phase) => [phase, run(['rules', dir, '--phase', phase])]));
  }
});

When(P + 'I run kogen-canon rules for the file name {string}', T, function (file) {
  this[FILE_RUN] = run(['rules', file]);
});

Then(P + 'the folders {string} print each of these rules once in build and doctor, and as a breach once in review and doctor:', function (list, text) {
  const rules = lines(text);
  const wrong = [];
  for (const name of names(list)) {
    const got = outputs(this, name);
    const want = { build: rules, review: rules.map((r) => BREACH + r), doctor: [...rules, ...rules.map((r) => BREACH + r)] };
    for (const phase of PHASES) {
      const printed = lines(got[phase]);
      for (const line of want[phase]) {
        const count = printed.filter((l) => l === line).length;
        if (count !== 1) wrong.push(`${name}, ${phase}: got ${count} lines, want 1: ${line}`);
      }
    }
  }
  assert.deepEqual(wrong, [], 'the rules are not printed as stated');
});

Then(P + 'the folders {string} print in no phase a {string} rule, its breach or the recipe {string}', function (list, prefix, recipe) {
  const printed = [];
  for (const name of names(list)) {
    for (const [phase, stdout] of Object.entries(outputs(this, name))) {
      assert.notEqual(stdout, '', `${name}, ${phase} printed nothing`);
      for (const line of lines(stdout)) {
        const rule = line.startsWith(BREACH) ? line.slice(BREACH.length) : line;
        if (new RegExp(`^${prefix}[0-9]+\\.`).test(rule) || line.startsWith(`Recipe ${recipe}:`)) printed.push(`${name}, ${phase}: ${line}`);
      }
    }
  }
  assert.deepEqual(printed, [], 'Vite entries are printed');
});

Then(P + 'the folders {string} print in no phase an {string} rule or its breach', function (list, prefix) {
  const printed = [];
  for (const name of names(list)) {
    for (const [phase, stdout] of Object.entries(outputs(this, name))) {
      for (const line of lines(stdout)) {
        const rule = line.startsWith(BREACH) ? line.slice(BREACH.length) : line;
        if (new RegExp(`^${prefix}[0-9]+\\.`).test(rule)) printed.push(`${name}, ${phase}: ${line}`);
      }
    }
  }
  assert.deepEqual(printed, [], 'Astro rules are printed');
});

Then(P + 'the build and doctor answers of the folder {string} have lines starting with these, in this order:', function (name, text) {
  for (const phase of ['build', 'doctor']) {
    const printed = lines(outputs(this, name)[phase]);
    const positions = lines(text).map((start) => {
      const at = printed.findIndex((line) => line.startsWith(start));
      assert.notEqual(at, -1, `${phase}: no line starts with ${start}`);
      return { start, at };
    });
    const got = [...positions].sort((a, b) => a.at - b.at).map((p) => p.start);
    assert.deepEqual(got, lines(text), `${phase}: the lines come in another order`);
  }
});

Then(P + 'the answer holds the complete text of {string}', function (file) {
  assert.ok(this[FILE_RUN].includes(fs.readFileSync(file, 'utf8')), `the answer does not hold ${file}:\n${this[FILE_RUN]}`);
});

Then(P + 'the answer has no line of {string}', function (file) {
  const printed = new Set(lines(this[FILE_RUN]));
  assert.deepEqual(lines(fs.readFileSync(file, 'utf8')).filter((l) => printed.has(l)), [], `the answer holds lines of ${file}`);
});

Then(P + 'the file {string} consists of exactly these lines:', function (file, text) {
  assert.equal(fs.readFileSync(file, 'utf8'), text + '\n', `${file} differs`);
});

Then(P + 'the INDEX.tsv row of {string} states the file size and has these columns:', function (file, table) {
  const row = indexRow(file);
  assert.equal(row.bytes, String(fs.statSync(file).size), `INDEX.tsv states a wrong size for ${file}`);
  const want = table.hashes();
  const got = want.map(({ column }) => ({ column, value: row[column] }));
  assert.deepEqual(got, want, `INDEX.tsv: the columns of ${file} differ`);
});

Then(P + 'SOURCES.md has exactly one row for each rule, naming its source:', function (table) {
  const rows = lines(fs.readFileSync('SOURCES.md', 'utf8')).map((line) => /^\| (\S+) \| (.*) \|$/.exec(line)).filter(Boolean);
  for (const { rule, source } of table.hashes()) {
    const found = rows.filter((row) => row[1] === rule);
    assert.equal(found.length, 1, `SOURCES.md: got ${found.length} rows for ${rule}, want 1`);
    assert.ok(found[0][2].includes(source), `SOURCES.md: the row of ${rule} does not name ${source}: ${found[0][0]}`);
  }
});

Then(P + 'the file {string} mentions each of these:', function (file, table) {
  const text = fs.readFileSync(file, 'utf8');
  assert.deepEqual(table.raw().map(([value]) => value).filter((value) => !text.includes(value)), [], `${file} lacks these`);
});

Then(P + 'the file {string} does not mention {string}', function (file, value) {
  assert.ok(!fs.readFileSync(file, 'utf8').includes(value), `${file} mentions ${value}`);
});

Then(P + 'the README.md route table row {string} mentions each of these:', function (route, table) {
  const rows = lines(fs.readFileSync('README.md', 'utf8')).filter((line) => line.startsWith(`| ${route} |`));
  assert.equal(rows.length, 1, `README.md: got ${rows.length} route rows for ${route}, want 1`);
  assert.deepEqual(table.raw().map(([value]) => value).filter((value) => !rows[0].includes(value)), [], `README.md: the ${route} row lacks these`);
});

Then(P + 'these files have these SHA-256 values:', function (table) {
  const want = table.hashes();
  const got = want.map(({ file }) => ({ file, sha256: createHash('sha256').update(fs.readFileSync(file)).digest('hex') }));
  assert.deepEqual(got, want, 'an unchanged file differs');
});

Then(P + 'the existing Go test TestRulesPhases passes when run alone', T, function () {
  const r = spawnSync('go', ['test', '-run', '^TestRulesPhases$', '-v', '.'], { encoding: 'utf8', env: { ...process.env, GOFLAGS: '-trimpath' } });
  const command = "go test -run '^TestRulesPhases$' -v .";
  assert.equal(r.status, 0, `TestRulesPhases: ${command} exited ${r.status}: ${r.error || ''}\n${r.stdout}${r.stderr}`);
  assert.ok(r.stdout.includes('--- PASS: TestRulesPhases '), `TestRulesPhases: ${command} did not run and pass it:\n${r.stdout}${r.stderr}`);
});
