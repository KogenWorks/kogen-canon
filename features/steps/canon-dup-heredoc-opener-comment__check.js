'use strict';
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

function run(command, args, input) {
  const { error, status, signal, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8', input });
  if (error) throw error;
  return { status, signal, stdout, stderr };
}

function normalize(source) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-opener-'));
  try {
    const binary = path.join(dir, 'normalize');
    const overlay = path.join(dir, 'overlay.json');
    const helper = path.join(__dirname, 'canon-dup-heredoc-opener-comment__driver', 'normalize.go.txt');
    fs.writeFileSync(overlay, JSON.stringify({ Replace: { [path.resolve('main.go')]: helper } }));
    const build = run('go', ['build', '-overlay', overlay, '-o', binary, '.']);
    assert.equal(build.status, 0, `go build got ${JSON.stringify(build)}; want exit 0`);
    return run(binary, [], source + '\n');
  } finally {
    fs.rmSync(dir, { recursive: true });
  }
}

function expectLines(got, lines) {
  const want = { status: 0, signal: null, stdout: lines + '\n', stderr: '' };
  assert.deepEqual(got, want, `got ${JSON.stringify(got)}\nwant ${JSON.stringify(want)}`);
}

if (require.main === module) {
  const mode = process.argv[2];
  assert.ok(['good', 'bad'].includes(mode), `got ${mode}; want good or bad`);
  const last = mode === 'good' ? 'a = 1 # trailing' : 'a = "1 # trailing"';
  const got = normalize(['x = """ \t', '  a " # literal', '  # still inside', '  body', '  """', last].join('\n'));
  const expected = '1 x = """\n2 a " # literal\n3 # still inside\n4 body\n5 """\n6 ';
  if (mode === 'good') {
    expectLines(got, expected + 'a = 1');
    console.log('Accepted the known-good normalized lines.');
  } else {
    expectLines(got, expected + 'a = "1 # trailing"');
    assert.throws(() => expectLines(got, expected + 'a = 1'), assert.AssertionError);
    console.log('Rejected the known-bad normalized lines.');
    process.exitCode = 23;
  }
} else {
  const { Given, When, Then } = require('@cucumber/cucumber');
  const prefix = 'canon-dup-heredoc-opener-comment: ';

  Given(prefix + 'this Elixir source', function (source) {
    this.elixirSource = source;
  });

  When(prefix + 'the duplicate checker normalizes the source', function () {
    this.normalized = normalize(this.elixirSource);
  });

  Then(prefix + 'the normalized lines are exactly', function (lines) {
    expectLines(this.normalized, lines);
  });
}
