'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

function run(command, args) {
  const { error, status, signal, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8' });
  if (error) throw error;
  return { status, signal, stdout, stderr };
}

function withTemp(action) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-hash-char-'));
  try {
    return action(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

function build(dir, flags = []) {
  const binary = path.join(dir, 'canon');
  const args = ['build', ...flags, '-o', binary, '.'];
  const result = run('go', args);
  assert.equal(result.status, 0, `go ${args.join(' ')}: got exit ${result.status} (signal ${result.signal}), want 0\n${result.stdout}${result.stderr}`);
  return binary;
}

function check(source) {
  return withTemp(dir => {
    const repo = path.join(dir, 'repo');
    fs.mkdirSync(path.join(repo, 'lib'), { recursive: true });
    fs.writeFileSync(path.join(repo, 'mix.exs'), '');
    fs.writeFileSync(path.join(repo, 'lib', 'reader.ex'), source + '\n');
    return run(build(dir), ['check', repo]);
  });
}

function classify(source) {
  return withTemp(dir => {
    const driver = path.join(__dirname, 'canon-elixir-hash-char-literal__driver', 'observe.go.txt');
    const overlay = path.join(dir, 'overlay.json');
    fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('main.go')]: driver } }));
    return run(build(dir, ['-overlay', overlay]), source.split('\n'));
  });
}

function assertResult(name, actual, status, output) {
  assert.deepEqual(actual, { status, signal: null, stdout: output + '\n', stderr: '' },
    `${name}: got a different process result than wanted`);
}

if (require.main === module) {
  const mode = process.argv[2];
  assert.ok(['good', 'bad'].includes(mode), `got ${mode}, want good or bad`);
  const checked = check('defmodule Foo.Bar do\n  System.get_env("SECRET")\nend');
  const output = [
    'elixir-env-in-lib lib/reader.ex:2 environment access outside a Config or Release module',
    'exunit-serial-without-reason: 0',
    'elixir-env-in-lib: 1',
    'per-test-db: 0',
    'swallowed-errors: 0',
    'home-config-defaults: 0',
    'handwritten-test-db: 0',
    'duplicate-code-block: 0',
  ].join('\n');
  const classified = classify('foo?#');
  assertResult('check', checked, 1, output);
  assertResult('classify', classified, 0, 'literal=false token=true');
  if (mode === 'good') {
    console.log('Both observers accepted known-good results.');
  } else {
    const mismatch = { code: 'ERR_ASSERTION' };
    assert.throws(() => assertResult('check', checked, 1, output.replace(':2 environment', ':3 environment')), mismatch);
    assert.throws(() => assertResult('classify', classified, 0, 'literal=true token=true'), mismatch);
    assert.throws(() => assertResult('classify', classified, 0, 'literal=false token=false'), mismatch);
    console.log('Both observers rejected known-bad results.');
    process.exitCode = 23;
  }
} else {
  const { Given, Then } = require('@cucumber/cucumber');
  const prefix = 'canon-elixir-hash-char-literal: ';
  const options = { timeout: 120000 };

  Given(prefix + 'the Elixir library source is:', function (source) {
    this.hashLibrarySource = source;
  });

  Then(prefix + 'the check exits {int} with this exact output:', options, function (status, output) {
    assertResult('kogen-canon check', check(this.hashLibrarySource), status, output);
  });

  Given(prefix + 'these source lines each contain a hash to classify:', function (source) {
    this.hashTokenSource = source;
  });

  Then(prefix + 'the classifier and tokenizer report in order:', options, function (output) {
    assertResult('quoteCharacter and elixirTokens', classify(this.hashTokenSource), 0, output);
  });
}
