'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'kogen-canon-check-command: ';
const FINDING = /^([a-z][a-z0-9-]*) (\S+):(\d+) (\S.*)$/;

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function lines(world) {
  return world.stdout.split('\n').filter((l) => l !== '');
}

function describe(world) {
  return `\nexit ${world.status}\nstdout:\n${world.stdout}\nstderr:\n${world.stderr}`;
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

Given(P + 'a repository file {string} containing:', function (rel, content) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-repo-'));
  const file = path.join(this.repo, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
});

When(P + 'I run kogen-canon check on the repository', function () {
  const r = spawnSync(builtBinary(), ['check', this.repo], { encoding: 'utf8', timeout: 20000 });
  this.status = r.status;
  this.stdout = r.stdout || '';
  this.stderr = r.stderr || '';
});

Then(P + 'the findings are exactly:', function (table) {
  const expected = table.hashes().map((row) => `${row.check} ${row.location.trim()}`).sort();
  const actual = lines(this)
    .map((l) => FINDING.exec(l))
    .filter(Boolean)
    .map((m) => `${m[1]} ${m[2]}:${m[3]}`)
    .sort();
  assert.deepStrictEqual(actual, expected, `finding lines differ${describe(this)}`);
});

Then(P + 'the output lists no findings', function () {
  const found = lines(this).filter((l) => FINDING.test(l));
  assert.deepStrictEqual(found, [], `expected no finding lines${describe(this)}`);
});

Then(P + 'the count for {string} is {int} and follows every finding', function (check, count) {
  const all = lines(this);
  const countLines = all.map((l, i) => ({ l, i })).filter(({ l }) => new RegExp(`^${check}\\W+\\d+$`).test(l));
  assert.strictEqual(countLines.length, 1, `expected one count line for ${check}${describe(this)}`);
  assert.strictEqual(Number(/(\d+)$/.exec(countLines[0].l)[1]), count, `count for ${check}${describe(this)}`);
  const lastFinding = all.reduce((last, l, i) => (FINDING.test(l) ? i : last), -1);
  assert.ok(countLines[0].i > lastFinding, `count line for ${check} comes before a finding${describe(this)}`);
});

Then(P + 'the exit code is {int}', function (code) {
  assert.strictEqual(this.status, code, `exit code${describe(this)}`);
});

Then(P + 'each check has one INDEX.tsv line and is named in its stack\'s checks file:', function (table) {
  const index = fs.readFileSync('INDEX.tsv', 'utf8').split('\n');
  for (const { check, stack } of table.hashes()) {
    const hits = index.filter((l) => l.includes(check));
    assert.strictEqual(hits.length, 1, `INDEX.tsv lines naming ${check}: ${JSON.stringify(hits)}`);
    assert.strictEqual(hits[0].split('\t')[1], stack, `INDEX.tsv stack column for ${check}`);
    const rules = fs.readFileSync(`checks/${stack}.md`, 'utf8');
    assert.ok(rules.includes(check), `checks/${stack}.md does not name ${check}`);
  }
});

Then(P + 'the project\'s configured checks pass', function () {
  const yaml = fs.readFileSync('.kogen/project.yaml', 'utf8');
  const section = yaml.split(/^\s*checks:\s*$/m)[1].split(/^\s*acceptance:/m)[0];
  const commands = [...section.matchAll(/^\s*run:\s*'(.*)'\s*$/gm)].map((m) => m[1].replace(/''/g, "'"));
  assert.ok(commands.length > 0, 'no checks found in .kogen/project.yaml');
  for (const command of commands) {
    const r = spawnSync('sh', ['-c', command], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
    assert.strictEqual(r.status, 0, `configured check \`${command}\` failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
});
