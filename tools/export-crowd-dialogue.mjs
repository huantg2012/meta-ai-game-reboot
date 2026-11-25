import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';

const source = new URL('../design/presentation/crowd-salute-lines.md', import.meta.url);
const target = new URL('../game/data/crowd-salutes.json', import.meta.url);
const rules = JSON.parse(readFileSync(new URL('../game/data/round-02.json', import.meta.url), 'utf8'));
const headings = readFileSync(source, 'utf8').split(/^## L\d+ (\w+) · .+$/m).slice(1);
const phases = new Map([
  ['起跳', 'jump'], ['落地', 'land'], ['俯身', 'bow'], ['回身', 'return'], ['半拍后', 'reply'],
]);
const positions = new Map([
  ['一人', ''], ['另一人', ''], ['又一人', ''],
  ['近处', 'near'], ['前排', 'near'], ['远处', 'far'], ['后排', 'far'],
]);

function readCues(description) {
  const named = new Map();
  let speaker = -1;
  let nextSpeaker = 0;
  return description.split(' → ').map(part => {
    const match = /^(\S+)·([^「]+)(?:「([^」]+)」)?$/.exec(part);
    assert.ok(match, `无法读取台词提示 ${part}`);
    const [, action, role, text] = match;
    const phase = phases.get(action);
    assert.ok(phase, action);
    if (role === '静默') {
      assert.equal(text, undefined);
      return { phase };
    }
    assert.ok(text, part);
    if (role === '同一人') {
      assert.ok(speaker >= 0, part);
    } else if (positions.has(role)) {
      speaker = nextSpeaker++;
    } else {
      assert.ok(['甲', '乙'].includes(role), role);
      if (!named.has(role)) named.set(role, nextSpeaker++);
      speaker = named.get(role);
    }
    return { phase, speaker, position: positions.get(role) ?? '', text };
  });
}

assert.equal(headings.length, rules.stages.length * 2);
const models = rules.stages.map(({ name }, level) => {
  assert.equal(headings[level * 2], name);
  const section = headings[level * 2 + 1];
  const purchases = [...section.matchAll(/^- `(\w+-P\d{2})` 「([^」]+)」$/gm)];
  const releases = [...section.matchAll(/^- `(\w+-R\d{2})` \*\*[^*]+\*\*　(.+)$/gm)];
  assert.equal(purchases.length, 6, name);
  assert.equal(releases.length, level === 0 ? 0 : 4, name);
  for (const [prefix, rows] of [['P', purchases], ['R', releases]]) {
    rows.forEach(([, id], index) => assert.equal(id, `${name}-${prefix}0${index + 1}`));
  }
  return { name, purchase: purchases.map(([, , text]) => text), release: releases.map(([, , cues]) => readCues(cues)) };
});

const output = '[\n' + models.map(model => '  ' + JSON.stringify(model)).join(',\n') + '\n]\n';
if (process.argv.includes('--check')) {
  assert.equal(readFileSync(target, 'utf8'), output, '运行 node tools/export-crowd-dialogue.mjs 更新游戏台词。');
} else {
  writeFileSync(target, output);
}
