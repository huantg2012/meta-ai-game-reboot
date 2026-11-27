import assert from 'node:assert/strict';
import {initial,parameters,stages,purchases,research,attributes,methods,relationships} from './economy.mjs';
import {createEconomy,allRuns} from './simulate.mjs';
import {rushStudy} from './balance-audit.mjs';

assert.equal(stages.length,10);
assert.equal(new Set([...purchases,...research].map(x=>x.id)).size,purchases.length+research.length);
assert(relationships.every(([a,b])=>[...attributes,...methods].some(x=>x.id===a)&&[...attributes,...methods].some(x=>x.id===b)));
assert(purchases.length>=100 && research.length===70);
assert(purchases.every(item=>item.cap===null || item.event));
const startup=createEconomy();
assert.equal(startup.snapshot().humans,initial.humans);
assert(!startup.buy('agent1')&&!startup.buy('egg'),'阶段提前购买');
assert(!startup.start('evolve'),'未满足智能门槛');
assert(startup.buy('market'));
assert(startup.snapshot().pending>0);
assert(!startup.start('signal'),'服务挤占研究余量');
startup.setPaused(true);
assert(startup.buy('rack'));
assert(startup.start('signal'));
assert(!startup.start('engine'),'研究槽不能并行');
startup.advance(startup.s.job.end);
assert.equal(startup.snapshot().locked,0);
assert(startup.snapshot().iq>stages[0].iq);

const argus=createEconomy();
Object.assign(argus.s,{level:2,points:2,cash:1e14,capacity:1e10});
assert(argus.buy('permit'));
assert(argus.start('evolve'));
const evolving=argus.snapshot();
assert(!argus.buy('permit'),'进化启动后，不能购买已锁定的本代减免');
assert.deepEqual(argus.snapshot(),evolving);
assert(argus.buy('rack'),'进化期间仍可扩容');
const discount=createEconomy();
Object.assign(discount.s,{level:6,cash:1e18,capacity:1e12});
for (let i=0;i<3;i++) assert(discount.buy('permit'));
assert.equal(discount.s.permit,parameters.permitFloor);
assert(!discount.quote('permit')&&!discount.buy('permit'));
const waitlist=discount.snapshot().humans+discount.snapshot().pending;
assert(discount.buy('charter'),'已达折扣上限时仍可买含有招募的订单');
assert.equal(discount.s.permit,parameters.permitFloor);
assert(discount.snapshot().humans+discount.snapshot().pending>waitlist);

const policy=createEconomy();
Object.assign(policy.s,{level:1,humanSeats:100,cash:1e6,capacity:500});
const before=policy.snapshot();
assert(policy.buy('egg'));
assert.equal(policy.snapshot().humans,67);
assert.equal(policy.snapshot().occupied,before.occupied,'已清退的人类席位要预留');
policy.advance(90);
assert.equal(policy.snapshot().humans,83);
policy.advance(179);
assert(policy.snapshot().revenue<before.revenue);
policy.advance(180);
assert.equal(policy.snapshot().humans,100);
assert.equal(policy.snapshot().revenue,before.revenue*1.05);
assert(!policy.buy('egg'),'一次性事件不可重复触发');

const atlas=createEconomy();
Object.assign(atlas.s,{level:8,humanSeats:8_000_000_000,waiting:123,cash:1e17,capacity:1e14,paused:true});
assert(atlas.buy('census'));
assert.equal(atlas.snapshot().pending,900_000_123,'登记批次追加到现有候补');
atlas.setPaused(false);
assert.equal(atlas.snapshot().humans,8_900_000_123,'接入超过旧人口上限的候补');

const recursion=createEconomy();
Object.assign(recursion.s,{level:9,humanSeats:atlas.s.humanSeats,cash:1e17,capacity:1e15});
for(let i=0;i<6;i++) assert(recursion.buy('market'),'ALEPH 可持续招募');
const humanCount=recursion.snapshot().humans;
assert(humanCount>atlas.s.humanSeats);
for(let i=1;i<=5;i++)for(let n=0;n<6;n++) assert(recursion.buy('agent'+i));
let sample=recursion.snapshot();
assert(sample.total>humanCount);
for(const [i,agent] of sample.agents.entries()){
  const parent=i?sample.agents[i-1]:sample.humans;
  assert.equal(agent,Math.floor(parent*sample.ratios[i]+1e-7));
  const protocol=purchases.find(row=>row.level===9&&row.generation===i+1);
  assert(Math.abs(sample.ratios[i]-6*protocol.ratio)<1e-9);
}
assert(sample.work.every(w=>w.retained>0));
recursion.s.agentFee=3;
recursion.setPaused(false);
assert.equal(recursion.snapshot().total,humanCount,'任务净收入付不起订阅时停止派生');
assert(!recursion.start('evolve'),'主线已经完成');
const results=allRuns();
assert.equal(results.length,12);
for (const run of results) {
  assert(run.endgame.agents[0]>0);
  if(run.scenario!=='heavy') assert(run.endgame.agents.at(-1)>0);
  for(const record of run.chapters) {
    assert.equal(record.after.level,record.before.level+1);
    assert.equal(record.after.locked,0);
    assert.equal(record.after.humans>=record.before.humans,true);
    const next=stages[record.after.level];
    const released=Math.floor(next.recruitmentBase*parameters.releaseDemand*next.acquisition+1e-7);
    assert.equal(record.after.humanSeats+record.after.pending-record.before.humanSeats-record.before.pending,released);
    assert(record.after.fee>record.before.fee);
    assert(record.after.revenue>record.before.revenue);
    assert(Math.abs(record.after.time-record.entry.time-record.cashWait-record.research-record.returnWait)<.005);
  }
  assert(run.events.every((e,i)=>!i||e.time>=run.events[i-1].time-1e-7));
}

// Real-time route baselines pinned to the pre-rebalance v4 economy.
const baselineHours = {standard:246.73, efficient:230.99, satire:244.25};
function assertDouble(seconds, before, route) {
  const ratio = seconds / 3600 / before;
  assert(ratio >= 1.95 && ratio <= 2.05, route + ' 通关历时倍率为 ' + ratio.toFixed(3));
}
for (const result of results.filter(row => row.scenario === 'active')) {
  assertDouble(result.ending.time, baselineHours[result.route], result.route);
  assert(result.chapters[0].after.time < 8*60, 'ECHO 保持短节奏');
}
const rush = rushStudy();
assertDouble(rush.fastest.ending.time, 195.66, 'rush');
assert(rush.quickest.slice(2).every(chapter => chapter.studies >= 4), '满额减免后的中后期进化仍至少需要四项研究');
console.log('通过：12 套路线情景、108 次进化、招募接入、算力预约、政策恢复及通关节奏。');
