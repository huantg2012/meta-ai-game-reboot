import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';
import { agentRules, stages, routes, scenarios } from '../../design/round-02/economy.mjs';
import { createEconomy, run } from '../../design/round-02/simulate.mjs';

const entries = [];
const reference = run(routes.find(route => route.id === 'standard'),
  scenarios.find(scenario => scenario.id === 'active'), entry => { entries[entry.level] = entry; });
const scales = JSON.parse(readFileSync(new URL('scale.json', import.meta.url)));
const agentKey = [null, null, null, null, 'agent1', 'agent2', 'agent2', 'agent3', 'agent4', 'agent5'];
assert.equal(scales.length, stages.length, 'Every model must have a storyboard');
assert.equal(entries.length, stages.length, 'Every model must have a simulation checkpoint');

function at(level) {
  const game = createEconomy();
  Object.assign(game.s, structuredClone(entries[level]));
  return game;
}

function view(state) {
  return {level:state.level, cash:state.cash, revenue:state.revenue, humans:state.humans,
    agents:state.agents, pending:state.pending, capacity:state.capacity, used:state.occupied,
    free:state.free, locked:state.locked, iq:state.iq};
}

function compare(label, before, after) {
  return {label, before:view(before), after:view(after)};
}

function buy(game, key) {
  fund(game, game.quote(key).cash);
  assert(game.buy(key), `Sample purchase unavailable: ${stages[game.s.level].name}/${key}`);
}

function fund(game, cost) {
  const current = game.snapshot();
  if (cost > current.cash) {
    assert(current.revenue > 0);
    game.advance(current.time + Math.ceil((cost - current.cash) * 60 / current.revenue) + 1);
  }
}

function purchase(game, key) {
  const quote = game.quote(key);
  fund(game, quote.cash);
  const before = game.snapshot();
  buy(game, key);
  return compare(quote.name, before, game.snapshot());
}

function study(level) {
  const game = at(level);
  const job = game.jobQuote('product');
  game.setPaused(true);
  for (let i=0; game.s.capacity<game.need(job); i++) {
    assert(i<12);
    buy(game, level===9 ? 'stellar' : 'rack');
  }
  fund(game, job.cash);
  assert(game.start('product'));
  const before = game.snapshot();
  game.advance(game.s.job.end);
  return compare(job.name, before, game.snapshot());
}

const samples = stages.map((stage, level) => {
  const expansion = at(level);
  const recruitment = at(level);
  const pack = level === 9 ? 'stellar' : 'rack';
  const subscriber = agentKey[level] ?? 'market';
  if (level === 9) {
    for (let i=0, cap=recruitment.quote(pack).cap; i<cap; i++) {
      const state=recruitment.snapshot();
      if (state.agents[3]>0 && state.free>=state.unit*agentRules[4].load) break;
      buy(recruitment, pack);
    }
  } else if (level >= 4) {
    for (let i=0; i<2; i++) buy(recruitment, pack);
    if (level === 5) buy(recruitment, 'agent1');
  }
  buy(expansion, subscriber);
  const last = reference.events.findLast(event => event.level === level && event.kind === 'buy');
  const previous = reference.chapters[level - 1];
  return {name:stage.name, meaning:stage.meaning, capability:stage.capability, power:stage.power,
    ...scales[level],
    base:view(level === 0 ? at(level).snapshot() : level === 9 ? reference.endgame : last),
    actions:[purchase(expansion, pack), purchase(recruitment, subscriber), purchase(at(level), 'fee'), study(level)],
    release:previous ? compare(stages[level-1].name+' → '+stage.name, previous.before, previous.after) : null};
});
const document = '[\n' + samples.map(stage => JSON.stringify(stage)).join(',\n') + '\n]\n';
const path = new URL('samples.json', import.meta.url);
if (process.argv.includes('--check')) assert.equal(readFileSync(path,'utf8'),document,'Rebuild prototype samples');
else writeFileSync(path,document);
