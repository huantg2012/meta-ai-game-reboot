import assert from 'node:assert/strict';
import {initial,parameters,stages,purchases,research,agentRules,attributes,methods,relationships} from './economy.mjs';
import {createEconomy,allRuns} from './simulate.mjs';

assert.equal(stages.length,10);
assert.equal(stages.at(-1).cap,parameters.population);
assert.equal(new Set([...purchases,...research].map(x=>x.id)).size,purchases.length+research.length);
assert(relationships.every(([a,b])=>[...attributes,...methods].some(x=>x.id===a)&&[...attributes,...methods].some(x=>x.id===b)));
assert(purchases.length>=100 && research.length===70);
const startup=createEconomy();
assert.equal(startup.snapshot().humans,initial.humans);
assert(!startup.buy('agent1')&&!startup.buy('egg'),'阶段提前购买');
assert(!startup.start('evolve'),'未满足智力门槛');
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

const recursion=createEconomy();
Object.assign(recursion.s,{level:9,humanSeats:parameters.population,cash:1e17,capacity:1e14});
for(let i=1;i<=5;i++)for(let n=0;n<3;n++)recursion.buy('agent'+i);
let sample=recursion.snapshot();
assert(sample.total>parameters.population);
for(const [i,agent] of sample.agents.entries()){
  const parent=i?sample.agents[i-1]:sample.humans;
  assert.equal(agent,Math.floor(parent*sample.ratios[i]+1e-7));
  assert(sample.ratios[i]<=agentRules[i].max);
}
assert(sample.work.every(w=>w.retained>0));
recursion.s.agentFee=3;
recursion.setPaused(false);
assert.equal(recursion.snapshot().total,parameters.population,'任务净收入付不起订阅时停止派生');
assert.equal(recursion.quote('civic'),null,'80 亿以后不卖无效的人类获客');
assert(!recursion.start('evolve'),'主线已经完成');
const results=allRuns();
assert.equal(results.length,12);
for (const run of results) {
  assert.equal(run.ending.humans,8_000_000_000);
  assert(run.endgame.total>=96_000_000_000);
  assert(run.endgame.agents.every(x=>x>0));
  for(const record of run.chapters) {
    assert.equal(record.after.level,record.before.level+1);
    assert.equal(record.after.locked,0);
    assert.equal(record.after.humans>=record.before.humans,true);
    const min=run.scenario==='heavy'?1.15:1.30;
    assert(record.after.revenue>=record.before.revenue*min);
    assert(Math.abs(record.after.time-record.entry.time-record.cashWait-record.research-record.returnWait)<.005);
  }
  assert(run.events.every((e,i)=>!i||e.time>=run.events[i-1].time-1e-7));
}
console.log('通过：12 套路线情景、108 次进化、80 亿人口边界、五代递归、算力预约与政策恢复。');
