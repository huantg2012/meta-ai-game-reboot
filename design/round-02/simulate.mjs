import assert from 'node:assert/strict';
import { initial, parameters as config, stages, purchases, research, agentRules, routes, scenarios, purchaseEffects, researchEffects, ratioEffect, evolutionPermit, purchasePrice } from './economy.mjs';

const epsilon = value => Math.max(1e-8, Math.abs(value) * 1e-12);
const effectFields = {human_fee:'humanFee',agent_fee:'agentFee',audit_fee:'auditFee',audit_load:'auditLoad'};
const buyByLevel = stages.map((_, level) => new Map(purchases.filter(row=>row.level===level).map(row=>[row.key,row])));
const researchByLevel = stages.map((_, level) => new Map(research.filter(row=>row.level===level).map(row=>[row.key,row])));

export function createEconomy(loadStep = config.loadStep) {
  const s = {
    time:0, level:0, cash:initial.cash, humanSeats:initial.humans, capacity:initial.capacity,
    waiting:0, agents:agentRules.map(()=>0), ratios:agentRules.map(()=>0), points:0,
    fee:1, humanFee:1, agentFee:1, auditLoad:1, auditFee:1, efficiency:1, permit:1, policy:null, paused:false,
    bought:{}, learned:new Set(), job:null,
  };
  const stage = () => stages[s.level];
  const iq = () => stage().iq * (1+s.points);
  const load = (level=s.level, points=s.points, efficiency=s.efficiency) =>
    loadStep ** level * (1+config.loadFromResearch * points) * efficiency;
  const human = () => s.humanSeats-(s.policy?.out ?? 0);
  const rawSeats = () => [s.humanSeats,...s.agents];
  const agentLoad = i => agentRules[i].load*(i===2?s.auditLoad:1);
  const weighted = seats => seats.reduce((sum,x,i)=>sum+x*(i ? agentLoad(i-1) : 1),0);
  const feeBase=()=>stage().fee*s.fee;
  const agentFee=i=>feeBase()*agentRules[i].fee*s.agentFee*(i===2?s.auditFee:1);
  const revenue=()=>human()*feeBase()*s.humanFee+s.agents.reduce((sum,x,i)=>sum+x*agentFee(i),0);
  function workTerms(i) {
    const benchmark=feeBase()*agentRules[i].fee;
    const earnings=benchmark*agentRules[i].jobYield, operating=benchmark*config.agentOperatingShare, subscription=agentFee(i);
    return {earnings,operating,subscription,retained:earnings-operating-subscription};
  }
  const viable=i=>workTerms(i).retained>=0;
  function potentials() {
    let parent = human();
    return s.ratios.map((ratio,i) => (parent=viable(i)?Math.floor(parent*ratio+1e-7):0));
  }
  function rebalance() {
    const current = load();
    const limit = Math.min((s.capacity-(s.job?.capacity??0))/current,
      s.job ? s.capacity/s.job.futureLoad() : Infinity);
    assert(limit+epsilon(limit)>=s.humanSeats, '不能抢占人类恢复与服务席位');
    const add = s.paused ? 0 : Math.max(0,Math.min(s.waiting,Math.floor(limit+1e-7)-s.humanSeats));
    s.humanSeats += add;
    s.waiting -= add;
    let left = Math.max(0,limit-s.humanSeats), parent = human();
    s.agents = s.ratios.map((ratio,i)=>{
      const perAgent = agentLoad(i);
      const eligible = viable(i)?Math.min(Math.floor(parent*ratio+1e-7),Math.floor(left/perAgent+1e-7)):0;
      const active = s.paused ? Math.min(eligible,s.agents[i]) : eligible;
      left = Math.max(0,left-active*perAgent);
      parent = active;
      return active;
    });
  }
  function setPaused(paused) {
    s.paused=paused;
    rebalance();
  }
  function recruit(base) {
    s.waiting+=Math.floor(base*stage().acquisition*(1+s.points)**config.acquisitionPower+1e-7);
  }
  function quote(key) {
    const item=buyByLevel[s.level].get(key), count=s.bought[key]??0;
    if (!item || (item.cap!==null && count>=item.cap)) return null;
    const effects=purchaseEffects[key];
    if (s.job?.key==='evolve' && effects?.some(effect=>effect.op==='multiply'&&effect.field==='permit')) return null;
    if (effects?.length===1 && effects[0].op==='multiply' && effects[0].field==='permit'
      && evolutionPermit(s.permit,effects[0].value)===s.permit) return null;
    if (s.policy && effects?.some(effect=>effect.op==='recovery')) return null;
    return {...item, cash:purchasePrice(item,count)};
  }
  function afford(cash) {return Number.isFinite(cash)&&s.cash+epsilon(cash)>=cash;}
  function buy(key) {
    const item=quote(key);
    if(!item || !afford(item.cash)) return false;
    s.cash=Math.max(0,s.cash-item.cash);
    s.bought[key]=(s.bought[key]??0)+1;
    applyEffects(item.generation ? [ratioEffect(item.generation,item.ratio)] : (item.operations ?? purchaseEffects[key]));
    rebalance();
    return true;
  }
  function applyEffects(effects) {
    for (const effect of effects) {
      switch (effect.op) {
        case 'capacity_packs': s.capacity+=Math.ceil(stage().pack*effect.value); break;
        case 'demand_fraction': recruit(stage().recruitmentBase*effect.value); break;
        case 'demand_batch': s.waiting+=effect.value; break;
        case 'multiply':
          if (effect.field==='permit') s.permit=evolutionPermit(s.permit,effect.value);
          else s[effectFields[effect.field]??effect.field]*=effect.value;
          break;
        case 'agent_ratio': {
          const index=effect.generation-1;
          s.ratios[index]+=effect.value;
          break;
        }
        case 'recovery': {
          const out=Math.floor(human()*effect.fraction+1e-8);
          s.policy={started:s.time,count:out,out,step:0,seconds:effect.seconds,steps:effect.steps,fee:effect.fee};
          break;
        }
        default: throw new Error('未知结算效果 '+effect.op);
      }
    }
  }
  function jobQuote(key) {
    const tier=stage();
    const serviceLoad = weighted(rawSeats()) * load();
    if(key==='evolve') {
      const item=tier.evolution;
      if(!item) return null;
      return {
        key,id:tier.id+'/EVO',name:'模型进化',cash:Math.ceil(item.cash*s.permit),
        capacity:Math.ceil(Math.max(item.capacity, serviceLoad * item.serviceShare) * s.permit),duration:item.seconds,
        minIQ:tier.iq*(1+item.iqBonus*s.permit),
        futureLoad:()=>load(s.level+1,0),
        finish:()=>{
          s.level++;
          s.points=0;s.permit=1;s.bought={};s.learned.clear();
          s.capacity+=Math.ceil(stage().pack*config.launchGrant);
          recruit(stage().recruitmentBase*config.releaseDemand);
        }
      };
    }
    const item=researchByLevel[s.level].get(key);
    if(!item || s.learned.has(key)) return null;
    const effects=item.operations ?? researchEffects[key] ?? [];
    const efficiency=effects.filter(effect=>effect.op==='multiply'&&effect.field==='efficiency').reduce((value,effect)=>value*effect.value,1);
    return {...item,minIQ:0,capacity:Math.ceil(Math.max(item.capacity, serviceLoad * item.serviceShare)),
      futureLoad:()=>load(s.level,s.points+item.points,s.efficiency*efficiency),
      finish:()=>{
        s.points+=item.points;
        applyEffects(effects);
        s.learned.add(key);
        recruit(tier.recruitmentBase*item.demand);
      }
    };
  }
  const need = job => Math.ceil(Math.max(weighted(rawSeats())*load()+job.capacity,weighted(rawSeats())*job.futureLoad()));
  function start(key) {
    const job=jobQuote(key);
    if(s.job || !job || !afford(job.cash) || iq()+epsilon(job.minIQ)<job.minIQ || s.capacity<need(job)) return false;
    s.cash=Math.max(0,s.cash-job.cash);
    s.job={...job,end:s.time+job.duration};
    setPaused(false);
    return true;
  }
  const nextPolicy = () => s.policy ? s.policy.started+s.policy.seconds*(s.policy.step+1)/s.policy.steps : Infinity;
  const nextEvent = () => Math.min(nextPolicy(),s.job?.end??Infinity);
  function snapshot() {
    const capacity=s.capacity, unit=load(), occupied=weighted(rawSeats())*unit, locked=s.job?.capacity??0;
    return {time:s.time,level:s.level,cash:s.cash,humans:human(),humanSeats:s.humanSeats,pending:s.waiting,
      agents:[...s.agents],ratios:[...s.ratios],potential:potentials(),total:human()+s.agents.reduce((a,b)=>a+b,0),
      revenue:revenue(),iq:iq(),fee:stage().fee*s.fee*s.humanFee,capacity,unit,occupied,locked,
      free:Math.max(0,capacity-occupied-locked), paused:s.paused, work:agentRules.map((_,i)=>workTerms(i))};
  }
  function advance(until,onEvent=()=>{}) {
    assert(until>=s.time-1e-7);
    while(nextEvent()<=until) {
      const time=nextEvent();
      s.cash+=revenue()*(time-s.time)/60;
      s.time=time;
      if(nextPolicy()===time) {
        s.policy.step++;
        s.policy.out=s.policy.count-Math.floor(s.policy.count*s.policy.step/s.policy.steps);
        const ended=s.policy.step===s.policy.steps;
        if(ended) {s.fee*=s.policy.fee;s.policy=null;}
        rebalance();
        onEvent({kind:'policy',name:ended?'一粒蛋事件恢复 · 全平台收入 +5%':'一粒蛋事件 · 分批复原'});
      }
      if(s.job?.end===time) {
        const before=snapshot(), done=s.job;
        s.job=null;
        done.finish();
        rebalance();
        onEvent({kind:'finish',key:done.key,name:done.key==='evolve'?'发布 '+stage().name:done.name+'完成',before});
      }
    }
    s.cash+=revenue()*(until-s.time)/60;
    s.time=until;
  }
  return {s,snapshot,quote,buy,start,need,jobQuote,advance,nextEvent,setPaused};
}

export function run(route,scenario,{onLevelEntered,onLevelExpanded}={}) {
  const game=createEconomy(scenario.load), {s,snapshot,quote,buy,start,need,jobQuote,advance,nextEvent,setPaused}=game;
  const events=[], chapters=[];
  let chapter;
  function log(name,kind) {
    const shot=snapshot();
    assert(shot.occupied+shot.locked<=shot.capacity+epsilon(shot.capacity), '算力超用');
    assert(shot.cash>=0 && shot.humans>=0 && shot.pending>=0);
    events.push({name,kind,...shot});
  }
  function onEvent(item) {
    log(item.name,item.kind);
    if(item.key==='evolve') {
      chapter.before=item.before;
      chapter.after=snapshot();
      onLevelEntered?.(structuredClone(s));
    }
  }
  function checkIn(time) {
    const shorter=[0,0,1200,3600,7200,14400][s.level];
    const slot=shorter===undefined?scenario.interval:Math.min(scenario.interval,shorter);
    return slot?Math.max(time,Math.ceil((time-1e-8)/slot)*slot):time;
  }
  function ready(cash=0) {
    const now=snapshot();
    const check=checkIn(now.time);
    if(check>now.time) {
      chapter.returnWait+=check-now.time;
      advance(check,onEvent);
    }
    for(let n=0; s.cash+epsilon(cash)<cash; n++) {
      assert(n<30,'余额等待不收敛');
      const rate=snapshot().revenue;
      assert(rate>0,'没有任何现金来源');
      const duration=(cash-s.cash)/rate*60;
      let ideal=s.time+duration;
      if(ideal-s.time<duration) ideal+=Number.EPSILON*Math.max(1,ideal);
      const step=Math.min(ideal,nextEvent());
      chapter.cashWait+=step-s.time;
      advance(step,onEvent);
      if(s.cash+epsilon(cash)>=cash) {
        const next=checkIn(s.time);
        chapter.returnWait+=next-s.time;
        advance(next,onEvent);
      }
    }
  }
  function purchase(key,reason='') {
    const q=quote(key);
    if(!q) return false;
    ready(q.cash);
    assert(buy(key));
    log(q.name+reason,'buy');
    return true;
  }
  function racksUntil(goal,reason) {
    for(let count=0;!goal();count++) {
      assert(count<35,'扩容目标未达成 '+route.id+'/'+scenario.id+' '+stages[s.level].id+' · '+reason);
      if(count===0 && reason==='研究') {
        setPaused(true);
        log('暂停候补与 Agent 新接入 · 为研究扩容','allocate');
      }
      const qualifier='（'+reason+'）';
      // The reference route uses its first two reserve purchases before switching to standard racks.
      const boughtReserve=(s.bought.reserve??0)<2 && purchase('reserve',qualifier);
      if(!boughtReserve) assert(purchase('rack',qualifier));
    }
  }
  function doJob(key) {
    ready();
    racksUntil(()=>s.capacity>=need(jobQuote(key)),'研究');
    ready(jobQuote(key).cash);
    while (s.capacity < need(jobQuote(key))) {
      racksUntil(()=>s.capacity>=need(jobQuote(key)),'研究');
      ready(jobQuote(key).cash);
    }
    const q=jobQuote(key);
    assert(start(key),'研究无法启动 '+q.name);
    log(q.name+'启动','research');
    const launch=snapshot();
    if(key==='evolve') {
      chapter.launch=launch;
      chapter.gate={cash:q.cash,capacity:q.capacity,iq:q.minIQ,duration:q.duration};
    }
    chapter.research+=s.job.end-s.time;
    advance(s.job.end,onEvent);
  }
  function agentContracts(count) {
    for(const rule of agentRules) for(let i=0;i<count;i++) purchase('agent'+rule.generation);
  }
  log('开局','start');
  onLevelEntered?.(structuredClone(s));
  while(s.level<stages.length-1) {
    chapter={level:s.level,entry:snapshot(),first:events.length,cashWait:0,returnWait:0,research:0};
    const specials=purchases.filter(x=>x.level===s.level&&x.event);
    for(const key of route.plan) {
      if(key==='special') {for(const special of specials) purchase(special.key);}
      else purchase(key);
    }
    for(const key of route.research) doJob(key);
    if(s.level>=7) doJob(route.late);
    for(const key of route.end) purchase(key);
    // Stay with the route's preferred research wherever it reaches the release gate.
    while (snapshot().iq+epsilon(jobQuote('evolve').minIQ)<jobQuote('evolve').minIQ) {
      const available=research.filter(item=>item.level===s.level&&!s.learned.has(item.key));
      const best=available.sort((a,b)=>b.points/b.duration-a.points/a.duration)[0];
      assert(best,'智能门槛超过当代全部研究');
      doJob(best.key);
    }
    racksUntil(()=>s.waiting===0,'兑现人类候补');
    agentContracts(route.id==='satire'?3:2);
    onLevelExpanded?.(structuredClone(s), snapshot().revenue, quote('rack').cash);
    doJob('evolve');
    chapter.last=events.length;
    chapters.push(chapter);
  }
  const ending=snapshot();
  chapter={level:s.level,entry:ending,first:events.length,cashWait:0,returnWait:0,research:0};
  purchase('sun');
  purchase('agent5');
  for(let orders=0;orders<32 && s.agents.at(-1)===0;orders++) {
    assert(purchase('stellar','（承接递归订阅）'));
  }
  const endgame=snapshot();
  onLevelExpanded?.(structuredClone(s), endgame.revenue, quote('stellar').cash);
  chapter.last=events.length;
  for(const row of chapters) {
    const time=row.after.time+config.postReleaseSeconds;
    const preceding=events.findLast(event=>event.time<=time);
    row.followup={...preceding,time,cash:preceding.cash+(time-preceding.time)*preceding.revenue/60};
  }
  return {route:route.id,scenario:scenario.id,chapters,ending,endgame,tail:chapter,events};
}

export function allRuns() {
  return scenarios.flatMap(scenario=>routes.map(route=>run(route,scenario)));
}
