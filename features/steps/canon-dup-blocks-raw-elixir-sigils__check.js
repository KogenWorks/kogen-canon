'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-dup-blocks-raw-elixir-sigils: ';
const options = { timeout: -1 };
const test = 'TestCanonAcceptanceRawSigilNormalization';

function run(command, args) {
  const result = spawnSync(command, args, { encoding: 'utf8' });
  if (result.error) throw new Error(`${command} ${args.join(' ')}: ${result.error.message}`, { cause: result.error });
  return result;
}

function normalize(dir, source) {
  const overlay = path.join(dir, 'overlay.json');
  const input = path.join(dir, 'source.ex');
  const output = path.join(dir, 'numbered-lines');
  const helper = path.resolve(__dirname, 'canon-dup-blocks-raw-elixir-sigils__driver/normalize.go.txt');
  fs.writeFileSync(input, source + '\n');
  fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('canon_raw_sigil_acceptance_test.go')]: helper } }));
  const args = ['test', '-v', '-count=1', '-overlay', overlay, '-run', `^${test}$`, '.', '-args', input, output];
  const result = run('go', args);
  const report = `${test} in go ${args.join(' ')} got exit ${result.status}, signal ${result.signal}\n${result.stdout}${result.stderr}`;
  assert.equal(result.status, 0, `${report}\nwant a passing named test`);
  assert.equal(result.stdout.split('\n').filter(line => line.startsWith(`--- PASS: ${test} (`)).length, 1, `${report}\nwant exactly one passing ${test}`);
  assert.ok(fs.existsSync(output), `${report}\nwant ${test} to write its observed lines`);
  return fs.readFileSync(output, 'utf8');
}

function check(dir) {
  const binary = path.join(dir, 'kogen-canon');
  const build = run('go', ['build', '-o', binary, '.']);
  assert.equal(build.status, 0, `go build . got exit ${build.status}; want 0\n${build.stdout}${build.stderr}`);
  const { status, signal, stdout, stderr } = run(binary, ['check', path.join(dir, 'repo')]);
  return { status, signal, stdout, stderr };
}

function assertNormalized(got, expected) {
  assert.equal(got, expected + '\n', `${test} via go test .: got numbered normalized lines\n${got}want numbered normalized lines\n${expected}\n`);
}

function assertCheck(got, status, output) {
  assert.deepEqual(got, { status, signal: null, stdout: output + '\n', stderr: '' }, 'kogen-canon check: got a different result than wanted');
}

exports.normalize = normalize;
exports.check = check;
exports.assertNormalized = assertNormalized;
exports.assertCheck = assertCheck;

function scratch(world) {
  if (!world.canonRawSigilDir) world.canonRawSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-raw-sigil-'));
  return world.canonRawSigilDir;
}

After(options, function () {
  if (this.canonRawSigilDir) fs.rmSync(this.canonRawSigilDir, { recursive: true, force: true });
});

Given(P + 'this Elixir source:', options, function (source) {
  this.canonRawSigilSource = source;
});

When(P + 'I normalize the Elixir source', options, function () {
  this.canonRawSigilLines = normalize(scratch(this), this.canonRawSigilSource);
});

Then(P + 'the numbered normalized lines are exactly:', options, function (expected) {
  assertNormalized(this.canonRawSigilLines, expected);
});

Given(P + 'the repository file {string} contains:', options, function (name, source) {
  const repo = path.join(scratch(this), 'repo');
  fs.mkdirSync(repo, { recursive: true });
  fs.writeFileSync(path.join(repo, name), source + '\n');
});

When(P + 'I run the check command', options, function () {
  this.canonRawSigilResult = check(scratch(this));
});

Then(P + 'the check exits {int} with exactly this output:', options, function (status, output) {
  assertCheck(this.canonRawSigilResult, status, output);
});
