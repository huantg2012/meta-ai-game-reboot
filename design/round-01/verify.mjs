import assert from 'node:assert/strict';
import { createEconomy, data, run, scenarios } from './simulate.mjs';

const fresh = createEconomy();
assert.equal(fresh.snapshot().revenue, 288);
assert(fresh.purchase('market'));
assert.equal(fresh.snapshot().users, 32);
assert.equal(fresh.snapshot().pending, 10);
assert(!fresh.start('quick'), '满载时研究不能启动');
assert(!fresh.start('evolve'), '未达到智能门槛不能进化');
fresh.setAdmissionsPaused(true);
assert(fresh.purchase('rack'));
assert.equal(fresh.snapshot().users, 32, '为研究扩容不会被候补占满');
assert(fresh.start('quick'));
assert(!fresh.start('impact'), '研究槽不可并行');
assert(!fresh.purchase('compress'), '现金不足不能购买');
assert.equal(fresh.snapshot().locked, 7);
const before = fresh.snapshot();
fresh.advance(90, (id, _, settled) => {
  assert.equal(id, 'quick');
  assert.equal(settled.time, 18);
  assert.equal(settled.cash, before.cash + before.revenue * 18 / 60);
});
const after = fresh.snapshot();
assert.equal(after.locked, 0);
assert(after.users > before.users && after.revenue > before.revenue);
assert(after.occupied <= after.capacity);
assert.equal(after.iq, 10 * 1.13);
assert.equal(fresh.jobQuote('quick'), null);
assert.equal(after.cash, before.cash + before.revenue * 18 / 60 + after.revenue * 72 / 60);

const migration = createEconomy(2.1);
migration.state.cash = 1e6;
migration.state.points = 0.36;
migration.state.capacity = 48;
const quote = migration.jobQuote('evolve');
assert(migration.snapshot().free >= quote.capacity);
assert(!migration.start('evolve'), '够训练算力时仍须能迁移存量');
migration.setAdmissionsPaused(true);
assert(migration.purchase('rack'));
assert(migration.start('evolve'));
assert(migration.purchase('market'), '研究期间仍可直接购买');
assert(migration.purchase('rack'), '研究期间扩容须同时保留上线容量');
assert(migration.purchase('compress'), '运行中降耗应实时扩大安全容量');
assert(migration.snapshot().users * quote.futureUnit() <= migration.snapshot().capacity);
migration.advance(quote.seconds);
assert.equal(migration.snapshot().level, 1);
assert(migration.snapshot().occupied <= migration.snapshot().capacity);
assert.equal(migration.snapshot().locked, 0);

const baseline = run(data.routes[0], scenarios[0]);
for (const chapter of baseline.chapters) {
  const minutes = (chapter.after.time - chapter.entry.time) / 60;
  const [min, max] = data.stages[chapter.level].evolution.targetMinutes;
  assert(minutes >= min && minutes <= max, '常规路线达到提议的阶段时长');
}
for (const scenario of scenarios) for (const route of data.routes) {
  const result = run(route, scenario);
  assert.equal(result.chapters.length, 5);
  for (const stage of result.chapters) {
    assert(stage.after.iq > stage.before.iq);
    assert(stage.after.revenue > stage.before.revenue * 1.5);
    assert(stage.after.users > stage.before.users);
    assert.equal(stage.after.locked, 0);
    assert(Math.abs(stage.after.time - stage.entry.time - stage.cashWait - stage.checkinWait - stage.researchTime) < 1e-6);
    assert(stage.followUp.time > stage.after.time);
  }
  assert(result.events.every((event, index) => !index || event.time >= result.events[index - 1].time));
}
console.log('通过：12 套场景、60 次进化，以及满载、智能门槛、并发、购买资金、迁移与研究跨时结算回归。');
