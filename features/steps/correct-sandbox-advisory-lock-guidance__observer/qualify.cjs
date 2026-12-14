'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { noObsoleteGuidance, correctGuidance, postgresqlRecipe } = require('./output.cjs');
const intent = '.kogen/intents/correct-sandbox-advisory-lock-guidance';
const feature = fs.readFileSync(`${intent}/acceptance.feature`, 'utf8');
const obsolete = feature.match(/^      (No lock that outlives .*?)$/m)[1];
const expected = feature.match(/^      (PT3\. .*?)$/m)[1];
const { correct } = JSON.parse(fs.readFileSync(`${intent}/controls.json`, 'utf8'));
const rule = correct.files['rules/phoenix/suite-speed.md'].match(/^- (PT3\. .*?) Check: /m)[1];
const lockRecipe = 'Recipe diagnose-lock-contention: 1. ' + fs.readFileSync('recipes/postgresql/diagnose-lock-contention.md', 'utf8').split('\n')[0].slice(3);
const good = { build: `${rule}\n${lockRecipe}\n`, review: `Breach: ${rule}\n`, doctor: `${rule}\n${lockRecipe}\nBreach: ${rule}\n` };
function verify(outputs) {
  noObsoleteGuidance(outputs, obsolete);
  correctGuidance(outputs, expected);
  postgresqlRecipe(outputs);
}

if (process.argv[2] === 'good') {
  verify(good);
  console.log('accepted correct Build, Review and Doctor output');
} else if (process.argv[2] === 'bad') {
  const doctorChange = (from, to) => ({ ...good, doctor: good.doctor.replace(from, to) });
  const bad = [
    ['obsolete PT3 guidance', { ...good, build: good.build + obsolete + '\n' }],
    ['rendered PT3 lines', doctorChange('released at transaction end', 'released at session end')],
    ['rendered PT3 lines', doctorChange('or the session ends', 'or the transaction ends')],
    ['rendered PT3 lines', doctorChange('only to the current transaction', 'to all later transactions in the session')],
    ['rendered PT3 lines', doctorChange('causing real contention', 'without causing contention')],
    ['rendered PT3 lines', doctorChange('with independent transactions on separate connections', 'within a shared transaction')],
    ['rendered PT3 lines', doctorChange('do not globally switch off locks', 'globally switch off locks')],
    ['rendered PT3 lines', { ...good, review: 'Breach: PT3. Disable locks in sandbox tests.\n' }],
    ['PostgreSQL lock recipe in Build, Review and Doctor', { ...good, build: `${rule}\n` }],
  ];
  for (const [reason, fixture] of bad) {
    assert.throws(() => verify(fixture), { code: 'ERR_ASSERTION', message: new RegExp('^' + reason) });
  }
  console.log('rejected stale guidance, incorrect scopes and contention advice, conflicting Review and missing PostgreSQL routing');
  process.exitCode = 23;
} else {
  throw new Error('expected good or bad');
}
