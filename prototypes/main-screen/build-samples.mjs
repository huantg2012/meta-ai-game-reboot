import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';
import { stages, routes, scenarios } from '../../design/round-02/economy.mjs';
import { createEconomy, run } from '../../design/round-02/simulate.mjs';

const entries = [];
const reference = run(routes.find(r=>r.id==='standard'), scenarios.find(s=>s.id==='active'),
  entry => { entries[entry.level] = entry; });
function at(level) {
  const game = createEconomy();
  Object.assign(game.s, structuredClone(entries[level]));
  return game;
}
function measured(label, before, after) {
  return {label, before: project(before), after: project(after)};
}
function project(s) {
  return {level:s.level, name:stages[s.level].name, cash:s.cash, revenue:s.revenue,
    humans:s.humans, agents:s.agents, pending:s.pending, capacity:s.capacity, used:s.occupied,
    free:s.free, locked:s.locked, iq:s.iq};
}
function buy(game,key) {
  assert(game.buy(key), 'sample unavailable: '+key);
}
function purchase(game,key) {
  const before=game.snapshot();
  const quote=game.quote(key);
  buy(game,key);
  return measured(quote.name,before,game.snapshot());
}
function study(level) {
  const game=at(level), job=game.jobQuote('product');
  game.setPaused(true);
  for(let i=0;game.s.capacity<game.need(job);i++) {
    assert(i<12);
    buy(game,level===9?'stellar':'rack');
  }
  assert(game.start('product'));
  const before=game.snapshot();
  game.advance(game.s.job.end);
  return measured(job.name,before,game.snapshot());
}

const samples = [0,5,9].map(level => {
  const growth=at(level);
  const expansion=at(level);
  let base, grow, expand;
  if(level===0) {
    grow=purchase(growth,'market');
    buy(expansion,'market');
    expand=purchase(expansion,'rack');
    base=project(at(level).snapshot());
  } else if(level===5) {
    buy(growth,'rack');
    buy(growth,'rack');
    buy(growth,'agent1');
    grow=purchase(growth,'agent2');
    buy(expansion,'agent2');
    expand=purchase(expansion,'rack');
    const scene=reference.events.findLast(e=>e.level===level && e.kind==='buy' && e.agents[1]>0);
    base=project(scene);
  } else {
    for (let i=0;i<3;i++) buy(growth,'stellar');
    grow=purchase(growth,'agent5');
    buy(expansion,'agent5');
    expand=purchase(expansion,'stellar');
    base=project(reference.endgame);
  }
  const release=level===0 ? measured('ECHO · 启动',at(0).snapshot(),at(0).snapshot())
    : measured(stages[level-1].name+' → '+stages[level].name,reference.chapters[level-1].before,reference.chapters[level-1].after);
  return {base, actions:[expand,grow,study(level),release]};
});
const document=JSON.stringify(samples,null,2)+'\n';
const path=new URL('samples.json',import.meta.url);
if(process.argv.includes('--check')) assert.equal(readFileSync(path,'utf8'),document,'Rebuild prototype samples');
else writeFileSync(path,document);
