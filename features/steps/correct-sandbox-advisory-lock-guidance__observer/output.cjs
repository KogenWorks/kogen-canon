'use strict';
const assert = require('node:assert/strict');
const phases = ['build', 'review', 'doctor'];

function noObsoleteGuidance(outputs, obsolete) {
  const banned = [obsolete, 'No lock that outlives a test\'s transaction', 'config switch the sandbox turns off'];
  const repeats = phases.flatMap(phase => banned.filter(text => outputs[phase].includes(text)).map(text => `${phase}: ${text}`));
  assert.deepEqual(repeats, [], 'obsolete PT3 guidance');
}

function correctGuidance(outputs, rule) {
  const breach = 'Breach: ' + rule;
  const wanted = { build: [rule], review: [breach], doctor: [rule, breach] };
  const actual = Object.fromEntries(phases.map(phase => [phase, outputs[phase].split('\n').filter(line => /^(Breach: )?PT3\./.test(line))]));
  assert.deepEqual(actual, wanted, 'rendered PT3 lines');
}

function postgresqlRecipe(outputs) {
  const counts = phases.map(phase => outputs[phase].split('\n').filter(line => line.startsWith('Recipe diagnose-lock-contention: ')).length);
  assert.deepEqual(counts, [1, 0, 1], 'PostgreSQL lock recipe in Build, Review and Doctor');
}

module.exports = { noObsoleteGuidance, correctGuidance, postgresqlRecipe };
