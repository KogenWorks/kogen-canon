'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { mkdirSync, mkdtempSync, rmSync, writeFileSync } = require('node:fs');
const { tmpdir } = require('node:os');
const { join, resolve } = require('node:path');
const { inspect } = require('node:util');

function run(command, args, input) {
  const { error, status, signal, stdout, stderr } = spawnSync(command, args, { input, encoding: 'utf8' });
  if (error) throw error;
  return { status, signal, stdout, stderr };
}

function withBinary(args, observe) {
  const dir = mkdtempSync(join(tmpdir(), 'canon-dup-raw-sigil-escapes-'));
  try {
    const binary = join(dir, 'kogen-canon');
    const result = run('go', ['build', '-o', binary, ...args(dir), '.']);
    if (result.status !== 0 || result.signal !== null) {
      throw new Error(`go build .: got ${inspect(result)}; want a successful build`);
    }
    return observe(binary, dir);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function normalize(source) {
  return withBinary(dir => {
    const overlay = join(dir, 'overlay.json');
    writeFileSync(overlay, JSON.stringify({
      Replace: { [resolve('main.go')]: join(__dirname, 'normalize.go.txt') },
    }));
    return ['-overlay', overlay];
  }, binary => run(binary, [], source + '\n'));
}

function check(rows) {
  return withBinary(() => [], (binary, dir) => {
    const repo = join(dir, 'repo');
    mkdirSync(repo);
    writeFileSync(join(repo, 'mix.exs'), '');
    for (const { file, group, assignment } of rows) {
      writeFileSync(join(repo, file), `${assignment}\na = :${group}\nb = 2\nc = 3\nd = 4\ne = 5\n`);
    }
    return run(binary, ['check', repo]);
  });
}

function expectResult(command, got, status, stdout) {
  const want = { status, signal: null, stdout, stderr: '' };
  assert.deepEqual(got, want, `${command}: got ${inspect(got)}; want ${inspect(want)}`);
}

module.exports = { normalize, check, expectResult };
