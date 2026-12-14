'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-dup-blocks-heredoc-close: ';
const options = { timeout: -1 };

function run(command, args, input) {
  const { error, status, signal, stdout, stderr } = spawnSync(command, args, { input, encoding: 'utf8' });
  if (error) throw error;
  return { status, signal, stdout, stderr };
}

function inScratch(observe) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-close-'));
  try {
    return observe(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

function build(dir, flags) {
  const binary = path.join(dir, 'kogen-canon');
  const args = ['build', ...flags, '-o', binary, '.'];
  const built = run('go', args);
  assert.equal(built.status, 0, `go ${args.join(' ')} got exit ${built.status}, signal ${built.signal}; want 0\n${built.stdout}${built.stderr}`);
  return binary;
}

function normalize(source) {
  return inScratch(dir => {
    const overlay = path.join(dir, 'overlay.json');
    const helper = path.join(__dirname, 'canon-dup-blocks-heredoc-close__driver', 'normalize.go.txt');
    fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('main.go')]: helper } }));
    return run(build(dir, ['-overlay', overlay]), [], source + '\n');
  });
}

function check(source) {
  return inScratch(dir => {
    const repo = path.join(dir, 'repo');
    fs.mkdirSync(repo);
    fs.writeFileSync(path.join(repo, 'mix.exs'), '\n');
    for (const name of ['a.ex', 'b.ex']) fs.writeFileSync(path.join(repo, name), source + '\n');
    return run(build(dir, []), ['check', repo]);
  });
}

function assertResult(got, status, output) {
  const want = { status, signal: null, stdout: output + '\n', stderr: '' };
  assert.deepEqual(got, want, `got ${JSON.stringify(got)}\nwant ${JSON.stringify(want)}`);
}

Given(prefix + 'this Elixir source:', options, function (source) {
  this.heredocSource = source;
});

When(prefix + 'I normalize the source', options, function () {
  this.heredocResult = normalize(this.heredocSource);
});

When(prefix + 'I check two copies of the source in a Mix repository', options, function () {
  this.heredocResult = check(this.heredocSource);
});

Then(prefix + 'the numbered normalized lines are exactly:', options, function (output) {
  assertResult(this.heredocResult, 0, output);
});

Then(prefix + 'check exits {int} with exactly this output:', options, function (status, output) {
  assertResult(this.heredocResult, status, output);
});

module.exports = { normalize, check, assertResult };
