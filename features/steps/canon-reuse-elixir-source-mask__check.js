'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-reuse-elixir-source-mask: ';
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build failed: ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function findings(stdout, check) {
  return stdout.split('\n').filter(l => l.startsWith(check + ' ') && /:\d+ \S/.test(l)).map(l => l.replace(/^\S+ (\S+:\d+) .+$/, '$1'));
}
function functionBody(name) {
  const source = fs.readFileSync('elixir_extra.go', 'utf8');
  const start = source.indexOf(`\nfunc ${name}(`);
  assert.ok(start >= 0, `elixir_extra.go has no function ${name}`);
  const end = source.indexOf('\n}\n', start);
  assert.ok(end > start, `elixir_extra.go function ${name} has no closing brace`);
  return source.slice(start, end);
}
After(function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-fixture-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});
When(P + 'I run the check command', function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8', timeout: 60000 });
});
Then(P + 'the {word} findings are exactly, in order:', function (check, table) {
  const expected = table.raw().map(row => row[0]);
  assert.deepEqual(findings(this.result.stdout, check), expected, `stdout: ${this.result.stdout}\nstderr: ${this.result.stderr}`);
});
Then(P + 'the function {word} computes codeOnly once before its declaration loop and reuses it for the offset check', function (name) {
  const body = functionBody(name);
  const calls = [...body.matchAll(/codeOnly\(/g)].map(m => m.index);
  assert.equal(calls.length, 1, `${name} calls codeOnly ${calls.length} times, expected exactly once`);
  const loop = body.search(/for _, m := range \w+\.FindAllStringSubmatchIndex\(/);
  assert.ok(loop >= 0, `${name} has no declaration loop`);
  assert.ok(calls[0] < loop, `${name} calls codeOnly inside its declaration loop`);
  assert.match(body, /\[m\[0\]:m\[0\]\+\d\]/, `${name} no longer checks the declaration offset`);
});
