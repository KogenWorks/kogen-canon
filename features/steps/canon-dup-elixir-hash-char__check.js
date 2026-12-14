'use strict';
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const test = 'TestCanonAcceptanceElixirHashNormalization';

function run(command, args) {
  const result = spawnSync(command, args, { encoding: 'utf8' });
  if (result.error) throw new Error(`${command} ${args.join(' ')} got ${result.error.message}; want a completed process`, { cause: result.error });
  return result;
}

function normalize(dir, source, expected) {
  const overlay = path.join(dir, 'overlay.json');
  const input = path.join(dir, 'source.ex');
  const output = path.join(dir, 'numbered-lines');
  const helper = path.join(__dirname, 'canon-dup-elixir-hash-char__driver', 'normalize.go.txt');
  fs.writeFileSync(input, source + '\n');
  fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('canon_elixir_hash_acceptance_test.go')]: helper } }));
  const args = ['test', '-v', '-count=1', '-overlay', overlay, '-run', `^${test}$`, '.', '-args', input, output];
  const result = run('go', args);
  const report = `${test} via go ${args.join(' ')} got exit ${result.status}, signal ${result.signal}\n${result.stdout}${result.stderr}`;
  assert.equal(result.status, 0, `${report}\nwant a passing named test`);
  assert.equal(result.stdout.split('\n').filter(line => line.startsWith(`--- PASS: ${test} (`)).length, 1, `${report}\nwant exactly one passing ${test}`);
  assert.ok(fs.existsSync(output), `${report}\nwant the named test to write its observed lines`);
  const actual = fs.readFileSync(output, 'utf8');
  assert.equal(actual, expected + '\n', `${report}\ngot numbered normalized lines:\n${actual}want numbered normalized lines:\n${expected}\n`);
}

function writeSource(dir, name, source) {
  const repo = path.join(dir, 'repo');
  fs.mkdirSync(repo, { recursive: true });
  fs.writeFileSync(path.join(repo, 'mix.exs'), '# Mix fixture\n');
  fs.writeFileSync(path.join(repo, name), source + '\n');
}

function check(dir, expectedStatus, expectedOutput) {
  const binary = path.join(dir, 'kogen-canon');
  const build = run('go', ['build', '-o', binary, '.']);
  assert.equal(build.status, 0, `go build . got exit ${build.status}; want 0\n${build.stdout}${build.stderr}`);
  const { status, signal, stdout, stderr } = run(binary, ['check', path.join(dir, 'repo')]);
  assert.deepEqual({ status, signal, stdout, stderr }, { status: expectedStatus, signal: null, stdout: expectedOutput + '\n', stderr: '' }, 'kogen-canon check: got a different result than wanted');
}

function scratch() {
  return fs.mkdtempSync(path.join(os.tmpdir(), 'canon-elixir-hash-'));
}

function clean(dir) {
  fs.rmSync(dir, { recursive: true, force: true });
}

if (require.main === module) {
  const mode = process.argv[2];
  assert.ok(['good', 'bad'].includes(mode), `observer control got ${mode}; want good or bad`);
  const dir = scratch();
  try {
    const source = 'value = ?# + 1 # comment';
    const summary = 'exunit-serial-without-reason: 0\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\nduplicate-code-block: ';
    writeSource(dir, 'sample.ex', source);
    if (mode === 'good') {
      normalize(dir, source, '1: value = ?# + 1');
      check(dir, 0, summary + '0');
      console.log('Both observers accepted the known-good results.');
    } else {
      assert.throws(() => normalize(dir, source, '1: value = ?#'), { code: 'ERR_ASSERTION', actual: '1: value = ?# + 1\n', expected: '1: value = ?#\n' });
      assert.throws(() => check(dir, 0, summary + '1'), {
        code: 'ERR_ASSERTION',
        actual: { status: 0, signal: null, stdout: summary + '0\n', stderr: '' },
        expected: { status: 0, signal: null, stdout: summary + '1\n', stderr: '' },
      });
      console.log('Both observers rejected the known-bad results.');
      process.exitCode = 23;
    }
  } finally {
    clean(dir);
  }
} else {
  const { Given, Then, After } = require('@cucumber/cucumber');
  const P = 'canon-dup-elixir-hash-char: ';
  const options = { timeout: -1 };

  Given(P + 'the Elixir source is:', function (source) {
    this.canonElixirHashSource = source;
  });

  Then(P + 'the numbered normalized lines are exactly:', options, function (expected) {
    this.canonElixirHashDir = scratch();
    normalize(this.canonElixirHashDir, this.canonElixirHashSource, expected);
  });

  Given(P + 'the Mix repository file {string} contains:', function (name, source) {
    if (!this.canonElixirHashDir) this.canonElixirHashDir = scratch();
    writeSource(this.canonElixirHashDir, name, source);
  });

  Then(P + 'the check exits {int} with exactly this output:', options, function (status, output) {
    check(this.canonElixirHashDir, status, output);
  });

  After(function () {
    if (this.canonElixirHashDir) clean(this.canonElixirHashDir);
  });
}
