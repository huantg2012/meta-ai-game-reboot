import assert from 'node:assert/strict';
import { initial, parameters as config, stages, purchases, research, agentRules, routes, scenarios } from './economy.mjs';

const epsilon = value => Math.max(1e-8, Math.abs(value) * 1e-12);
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
    const earnings=benchmark*agentRules[i].jobYield, operating=benchmark*.12, subscription=agentFee(i);
    return {earnings,operating,subscription,retained:earnings-operating-subscription};
  }
  const viable=i=>workTerms(i).retained>=0;
  function potentials() {
    let parent = human();
    return s.ratios.map((ratio,i) => (parent=viable(i)?Math.floor(parent*ratio+1e-7):0));
  }
  function rebalance() {
    if(s.paused) return;
    const current = load();
    const limit = Math.min((s.capacity-(s.job?.capacity??0))/current,
      s.job ? s.capacity/s.job.futureLoad() : Infinity);
    assert(limit+epsilon(limit)>=s.humanSeats, '不能抢占人类恢复与服务席位');
    const add = Math.max(0,Math.min(s.waiting,Math.floor(limit+1e-7)-s.humanSeats));
    s.humanSeats += add;
    s.waiting -= add;
    let left = Math.max(0,limit-s.humanSeats), parent = human();
    s.agents = s.ratios.map((ratio,i)=>{
      const perAgent = agentLoad(i);
      const active = viable(i)?Math.min(Math.floor(parent*ratio+1e-7),Math.floor(left/perAgent+1e-7)):0;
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
    const newPeople=Math.floor(base*stage().acquisition*(1+s.points)**config.acquisitionPower);
    s.waiting+=Math.max(0,Math.min(newPeople,stage().cap-s.humanSeats-s.waiting));
    rebalance();
  }
  function quote(key) {
    const item=buyByLevel[s.level].get(key), count=s.bought[key]??0;
    if (!item || (item.cap!==null && count>=item.cap)) return null;
    if (item.generation && s.ratios[item.generation-1]>=agentRules[item.generation-1].max-epsilon(1)) return null;
    return {...item, cash:Math.ceil(item.price*item.growth**count)};
  }
  function afford(cash) {return s.cash+epsilon(cash)>=cash;}
  function buy(key) {
    const item=quote(key);
    if(!item || !afford(item.cash)) return false;
    s.cash=Math.max(0,s.cash-item.cash);
    s.bought[key]=(s.bought[key]??0)+1;
    const tier=stage();
    switch(key) {
      case 'rack': s.capacity+=tier.pack; break;
      case 'reserve': s.capacity+=Math.ceil(tier.pack*1.5); break;
      case 'market': recruit(tier.gap*.14); break;
      case 'civic': recruit(tier.gap*.23); break;
      case 'fee': s.fee*=1.12; break;
      case 'compress': s.efficiency*=.93; break;
      case 'permit': s.permit*=.89; break;
      case 'wholesale': s.humanFee*=1.13; break;
      case 'egg': {
        const out=Math.floor(human()/3);
        s.policy={started:s.time, count:out, out, step:0};
        break;
      }
      case 'strike': s.humanFee*=1.04; recruit(tier.gap*.35); break;
      case 'meter': s.fee*=1.08; s.efficiency*=.98; break;
      case 'escrow': s.capacity+=Math.ceil(tier.pack*.4); recruit(tier.gap*.32); break;
      case 'lease': s.fee*=1.07; s.capacity+=Math.ceil(tier.pack*.65); break;
      case 'charter': s.permit*=.92; recruit(tier.gap*.23); break;
      case 'truth': s.capacity+=Math.ceil(tier.pack*.50); recruit(tier.gap*.34); break;
      case 'census': s.waiting=tier.cap-s.humanSeats; break;
      case 'byline': s.humanFee*=1.06; s.ratios[0]=Math.min(agentRules[0].max,s.ratios[0]+.16); break;
      case 'open': s.fee*=.95; s.efficiency*=.82; break;
      case 'audit': s.auditLoad*=.75; s.auditFee*=1.08; break;
      case 'consent': s.humanFee*=.92; s.agentFee*=1.19; break;
      case 'stellar': s.capacity+=Math.ceil(tier.pack*5); break;
      case 'sun': s.capacity+=Math.ceil(tier.pack*2.6); s.efficiency*=.94; break;
      default: {
        const index=item.generation-1;
        s.ratios[index]=Math.min(agentRules[index].max,s.ratios[index]+item.ratio);
      }
    }
    rebalance();
    return true;
  }
  function jobQuote(key) {
    const tier=stage();
    if(key==='evolve') {
      const item=tier.evolution;
      if(!item) return null;
      return {
        key,id:tier.id+'/EVO',name:'模型进化',cash:Math.ceil(item.cash*s.permit),
        capacity:Math.ceil(item.capacity*s.permit),duration:item.seconds,
        minIQ:tier.iq*(1+item.iqBonus*s.permit),
        futureLoad:()=>load(s.level+1,0),
        finish:()=>{
          s.level++;
          s.points=0;s.permit=1;s.bought={};s.learned.clear();
          s.capacity+=Math.ceil(stage().pack*config.launchGrant);
          recruit(stage().gap*.08);
        }
      };
    }
    const item=researchByLevel[s.level].get(key);
    if(!item || s.learned.has(key)) return null;
    return {...item,minIQ:0,
      futureLoad:()=>load(s.level,s.points+item.points,s.efficiency*(key==='engine'?.92:1)),
      finish:()=>{
        s.points+=item.points;
        if(key==='engine') s.efficiency*=.92;
        if(key==='value') s.fee*=1.07;
        if(key==='bridge') s.capacity+=Math.ceil(tier.pack*.25);
        s.learned.add(key);
        recruit(tier.gap*item.demand);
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
  const nextPolicy = () => s.policy ? s.policy.started+config.recoverySeconds*(s.policy.step+1)/config.recoverySteps : Infinity;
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
        s.policy.out=s.policy.count-Math.floor(s.policy.count*s.policy.step/config.recoverySteps);
        const ended=s.policy.step===config.recoverySteps;
        if(ended) {s.policy=null;s.fee*=config.recoveryFee;}
        rebalance();
        onEvent({kind:'policy',name:ended?'一粒蛋事件恢复 · 全平台收入 +5%':'一粒蛋事件 · 分批复原'});
      }
      if(s.job?.end===time) {
        const before=snapshot(), done=s.job;
        s.job=null;
        done.finish();
        onEvent({kind:'finish',key:done.key,name:done.key==='evolve'?'发布 '+stage().name:done.name+'完成',before});
      }
    }
    s.cash+=revenue()*(until-s.time)/60;
    s.time=until;
  }
  return {s,snapshot,quote,buy,start,need,jobQuote,advance,nextEvent,setPaused};
}

export function run(route,scenario) {
  const game=createEconomy(scenario.load), {s,snapshot,quote,buy,start,need,jobQuote,advance,nextEvent,setPaused}=game;
  const events=[], chapters=[];
  let chapter;
  function log(name,kind) {
    const shot=snapshot();
    assert(shot.occupied+shot.locked<=shot.capacity+epsilon(shot.capacity), '算力超用');
    assert(shot.cash>=0 && shot.humans<=config.population && shot.humanSeats+shot.pending<=stages[shot.level].cap);
    events.push({name,kind,...shot});
  }
  function onEvent(item) {
    log(item.name,item.kind);
    if(item.key==='evolve') {
      chapter.before=item.before;
      chapter.after=snapshot();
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
      const ideal=s.time+(cash-s.cash)/rate*60;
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
      assert(count<35,'本代购买算力上限测试失败');
      if(count===0 && reason==='研究') {
        setPaused(true);
        log('暂停候补与 Agent 新接入 · 为研究扩容','allocate');
      }
      const qualifier='（'+reason+'）';
      if(!purchase('stellar',qualifier) && !purchase('reserve',qualifier)) assert(purchase('rack',qualifier));
    }
  }
  function doJob(key) {
    const q=jobQuote(key);
    ready();
    racksUntil(()=>s.capacity>=need(q),'研究');
    ready(q.cash);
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
  function fillHumans() {
    const stage=stages[s.level];
    for(let tries=0;s.humanSeats+s.waiting<stage.cap;tries++) {
      assert(tries<15 && ['census','civic','market'].some(key=>purchase(key)), '可达人口缺招募渠道 '+stage.id);
    }
    racksUntil(()=>s.humanSeats===stage.cap,'兑现人类候补');
  }
  function agentContracts(count) {
    for(const rule of agentRules) for(let i=0;i<count;i++) purchase('agent'+rule.generation);
  }
  log('开局','start');
  while(s.level<stages.length-1) {
    chapter={level:s.level,entry:snapshot(),first:events.length,cashWait:0,returnWait:0,research:0};
    const specials=purchases.filter(x=>x.level===s.level&&x.group==='事件购买');
    for(const key of route.plan) {
      if(key==='special') {for(const special of specials) purchase(special.key);}
      else purchase(key);
    }
    for(const key of route.research) doJob(key);
    if(s.level>=7) doJob(route.late);
    for(const key of route.end) purchase(key);
    fillHumans();
    agentContracts(route.id==='satire'?3:2);
    doJob('evolve');
    chapter.last=events.length;
    chapters.push(chapter);
  }
  const ending=snapshot();
  chapter={level:s.level,entry:ending,first:events.length,cashWait:0,returnWait:0,research:0};
  purchase('sun');
  agentContracts(3);
  const endOfficeFloor=ending.humans*12;
  racksUntil(()=>snapshot().total>=endOfficeFloor && s.agents.at(-1)>0,'承接递归订阅');
  const endgame=snapshot();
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
