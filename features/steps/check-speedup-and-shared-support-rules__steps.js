'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { Given, When, Then, After } = require('@cucumber/cucumber');

const P = 'check-speedup-and-shared-support-rules: ';
const sha256 = text => createHash('sha256').update(text).digest('hex');

After(function () {
  if (this.speedupRulesTmp) fs.rmSync(this.speedupRulesTmp, { recursive: true, force: true });
});

Given(P + 'the repository checkout', function () {
  for (const file of ['rules/any/code.md', 'INDEX.tsv', 'SOURCES.md']) {
    assert.ok(fs.existsSync(file), file + ' must exist');
  }
});

Then(P + '{string} is its old content with SHA-256 {string} followed by exactly these lines:', function (file, digest, lines) {
  const content = fs.readFileSync(file, 'utf8');
  const appended = lines + '\n';
  assert.ok(content.endsWith(appended), `${file} got tail ${JSON.stringify(content.slice(-appended.length))}, want ${JSON.stringify(appended)}`);
  assert.equal(sha256(content.slice(0, -appended.length)), digest, `${file}: the content before the appended lines changed`);
});

Then(P + 'the INDEX.tsv row of {string} states its byte count and these values:', function (file, table) {
  const [header, ...rows] = fs.readFileSync('INDEX.tsv', 'utf8').trimEnd().split('\n').map(line => line.split('\t'));
  const matching = rows.filter(row => row[0] === file);
  assert.equal(matching.length, 1, `INDEX.tsv: got ${matching.length} rows for ${file}, want 1`);
  const got = Object.fromEntries(header.map((name, i) => [name, matching[0][i]]));
  for (const [name, want] of Object.entries(table.hashes()[0])) {
    assert.equal(got[name], want, `INDEX.tsv ${name} of ${file}: got ${got[name]}, want ${want}`);
  }
  assert.equal(got.bytes, String(fs.statSync(file).size), `INDEX.tsv bytes of ${file}`);
});

Then(P + '{string} is its old content with SHA-256 {string} plus one table row each for {string} and {string} citing {string}', function (file, digest, first, second, date) {
  const lines = fs.readFileSync(file, 'utf8').split('\n');
  const cited = new RegExp(date.replace('December', 'Dec(ember)?'));
  const added = [];
  for (const id of [first, second]) {
    const found = lines.flatMap((line, i) => (line.startsWith(`| ${id} |`) ? [i] : []));
    assert.equal(found.length, 1, `${file}: got ${found.length} rows for ${id}, want 1`);
    const row = lines[found[0]];
    assert.match(row, cited, `${file}: the ${id} row must cite ${date}, got ${row}`);
    assert.match(lines[found[0] - 1], /^\|.*\|$/, `${file}: the ${id} row must be part of the table`);
    added.push(found[0]);
  }
  const kept = lines.filter((_, i) => !added.includes(i)).join('\n');
  assert.equal(sha256(kept), digest, `${file}: content other than the ${first} and ${second} rows changed`);
});

Given(P + 'a Go repository and the built kogen-canon', function () {
  this.speedupRulesTmp = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ac12-'));
  this.speedupRulesRepo = path.join(this.speedupRulesTmp, 'repo');
  fs.mkdirSync(this.speedupRulesRepo);
  fs.writeFileSync(path.join(this.speedupRulesRepo, 'go.mod'), 'module example.com/demo\n');
  this.speedupRulesBin = path.join(this.speedupRulesTmp, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', this.speedupRulesBin, '.'], { encoding: 'utf8' });
  assert.equal(build.status, 0, `go build failed: ${build.stderr}`);
});

When(P + 'I run its rules command for the build, review and doctor phases', function () {
  this.speedupRulesOutput = {};
  for (const phase of ['build', 'review', 'doctor']) {
    const run = spawnSync(this.speedupRulesBin, ['rules', this.speedupRulesRepo, '--phase', phase], { encoding: 'utf8' });
    assert.equal(run.status, 0, `kogen-canon rules --phase ${phase} failed: ${run.stderr}`);
    this.speedupRulesOutput[phase] = run.stdout.split('\n');
  }
});

Then(P + 'the {string} phase prints a line starting with {string}', function (phase, prefix) {
  const found = this.speedupRulesOutput[phase].some(line => line.startsWith(prefix + ' '));
  assert.ok(found, `the ${phase} phase printed no line starting with "${prefix} "`);
});
