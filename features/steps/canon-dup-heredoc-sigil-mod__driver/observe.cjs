'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

function run(command, args, input) {
  const { error, status, signal, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8', input });
  if (error) throw error;
  return { status, signal, stdout, stderr };
}

function scratch(observe) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-sigil-mod-'));
  try {
    return observe(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

function build(dir, flags) {
  const binary = path.join(dir, 'canon');
  const args = ['build', ...flags, '-o', binary, '.'];
  const got = run('go', args);
  assert.equal(got.status, 0, `go ${args.join(' ')} got ${JSON.stringify(got)}; want successful build`);
  return binary;
}

function normalize(source) {
  return scratch(dir => {
    const overlay = path.join(dir, 'overlay.json');
    const helper = path.join(__dirname, 'normalize.go.txt');
    fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('main.go')]: helper } }));
    return run(build(dir, ['-overlay', overlay]), [], source + '\n');
  });
}

function check(sources) {
  return scratch(dir => {
    const repo = path.join(dir, 'repo');
    fs.mkdirSync(repo);
    fs.writeFileSync(path.join(repo, 'mix.exs'), '\n');
    for (const [i, name] of ['a.ex', 'b.ex'].entries()) {
      fs.writeFileSync(path.join(repo, name), sources[i] + '\n');
    }
    return run(build(dir, []), ['check', repo]);
  });
}

function expectResult(got, status, output) {
  const want = { status, signal: null, stdout: output + '\n', stderr: '' };
  assert.deepEqual(got, want, `got ${JSON.stringify(got)}\nwant ${JSON.stringify(want)}`);
}

module.exports = { normalize, check, expectResult };
