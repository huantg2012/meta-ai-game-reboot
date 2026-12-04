import {readFileSync,writeFileSync} from 'node:fs';
import {stripTypeScriptTypes} from 'node:module';
import {attributes,methods,relationships,stages,purchases,research,routes,scenarios,parameters} from './economy.mjs';
import {allRuns} from './simulate.mjs';
import {continuityCase,progressionDesign} from './progression.mjs';
import {gameData} from '../../tools/export-game-data.mjs';
import assert from 'node:assert/strict';

const catalog = gameData()['round-02.json'];
const models = catalog.stages.map((stage, level) => ({
  ...stage,
  recruitmentBase:stage.recruitment_base,
  unit:catalog.tuning.load_step ** level,
  horizon:stages[level].horizon,
  source:stages[level].source,
  evolution:stage.evolution && {
    ...stage.evolution, iqBonus:stage.evolution.iq_bonus, targets:stages[level].evolution.targets,
  },
}));
const agentRules = catalog.agents.map(rule => ({
  ...rule, jobYield:rule.job_yield, unlock:models.findIndex(stage => stage.id === rule.stage),
}));
const n=value=>new Intl.NumberFormat('zh-CN',{maximumFractionDigits:3}).format(value);
const effects={
  rack:['CAP','FREE'], reserve:['CAP','FREE'], market:['WAIT','HUM'],civic:['WAIT','HUM'],fee:['FEE','REV'],compress:['LOAD','FREE'],
  permit:['EVO','IQ','LOCK'],wholesale:['FEE','REV'],egg:['POL','HUM','USED','REV','FEE'],
  strike:['POL','WAIT','HUM','FEE'],meter:['POL','FEE','LOAD'],escrow:['POL','WAIT','HUM','CAP'],lease:['POL','FEE','CAP'],
  charter:['POL','WAIT','HUM','CAP','IQ','EVO'],truth:['POL','WAIT','HUM','CAP'],census:['POL','WAIT','HUM'],
  sun:['POL','CAP','LOAD','FREE'],stellar:['CAP','FREE','AGT'],byline:['POL','FEE','AGT','RATIO'],
  open:['POL','FEE','LOAD','FREE'],audit:['POL','FEE','LOAD','AGT'],consent:['POL','FEE','REV','AGT'],
};
const directory=catalog.purchases.map((row,index)=>{
  const {level,key,target}=purchases[index];
  const stage=models[level];
  const kind=row.generation?'Agent派生':row.event?'政策事件':'直接购买';
  const count=key==='permit'?'买至本代减免上限':row.cap==null?'可持续购买':'本代限 '+row.cap+' 次';
  const growth = row.growth_after_third ? '第 2、3 笔各涨 '+n((row.growth-1)*100)+'%，此后每笔涨 '+n((row.growth_after_third-1)*100)+'%' : '涨价 ×'+row.growth;
  const next=row.cap===1?count:growth+' · '+count;
  const spec=row.effects.map(effect=>{
    if(effect.op==='capacity_packs')return ' · 每次 +'+n(Math.ceil(stage.pack*effect.value))+' 算力';
    if(effect.op==='agent_ratio')return ' · A'+effect.generation+' 派生比 +'+n(effect.value);
    return '';
  }).join('');
  return {id:row.id,name:row.name,level,kind,group:row.group,effect:row.description,
    values:'首购 '+n(row.price)+' 钱 · '+next+spec,
    targets:[...new Set([target,'BUY',...(row.generation?['LIC','RATIO','AGT','SUB','REV','USED']:effects[key]??[])])]};
});
const computeLock = (minimum, share) =>
  share ? '至少 '+n(minimum)+' 算力，服务占用的 '+n(share*100)+'% 更高时取其值' : n(minimum)+' 算力';
for(const [index,row] of catalog.research.entries()) {
  const {level,target}=research[index];
  const stage=models[level];
  const demand=row.effects.find(effect=>effect.op==='demand_fraction').value;
  directory.push({id:row.id,name:row.name,level,kind:'能力研究',group:row.group,
    effect:row.description+' 智能 +'+n(row.points*100)+'% 基准。该研究的招募基数为 '+n(stage.recruitmentBase*demand)+' 人，结算时乘获客倍率与完工后的智能增益。',
    values:n(row.cash)+' 钱 · '+computeLock(row.capacity,row.service_share)+' · '+n(row.seconds)+' 秒 · 本代一次',targets:[...new Set([target,'RES','IQ','WAIT','LOCK'])]});
}
for(const [level,stage] of models.entries()) {
  const evo=stage.evolution;
  if(!evo)continue;
  const next=models[level+1];
  directory.push({id:evo.id,name:stage.name+' → '+next.name,level,kind:'进化',group:'主线进化',
    effect:'解锁 '+next.id+' '+next.name+'（'+next.meaning.gloss+'）。'+next.meaning.connection+' 获客基数 '+n(next.recruitmentBase)+'，智能基准 '+n(next.iq)+'，单客基础订阅费 '+n(next.fee)+' 钱/分。到账 '+n(Math.ceil(next.pack*catalog.tuning.release_capacity))+' 算力和 '+n(Math.floor(next.recruitmentBase*catalog.tuning.release_demand*next.acquisition+1e-7))+' 名候补，再按算力接入。',
    values:'基础门槛 '+n(evo.cash)+' 钱 · '+computeLock(evo.capacity,evo.service_share)+' · '+n(stage.iq*(1+evo.iqBonus))+' 智能 · '+n(evo.seconds)+' 秒。进化准备影响实际报价，存量迁移量随负载计算。',
    targets:['EVO','LV','IQ','MKT','CAP','FEE','LOAD','WAIT','LOCK'],
  });
}

const entries=new Map(directory.map(entry=>[entry.id,entry]));
assert.deepEqual(progressionDesign.map(step=>step.level),stages.map(stage=>stage.id));
for(const step of progressionDesign) {
  for(const [id] of step.research) {
    assert(id.startsWith(step.level+'/RES/')&&entries.get(id)?.kind==='能力研究',id);
  }
  for(const [id] of step.purchases) {
    assert(id.startsWith(step.level+'/BUY/')&&entries.has(id),id);
  }
}
assert.deepEqual(continuityCase.steps.map(step=>step.level),stages.slice(6).map(stage=>stage.id));

const runs=allRuns().map(({events,...run})=>({...run,events:events.map(e=>[e.name,e.kind,e.time,e.humans,e.total-e.humans,e.revenue,e.cash,e.free,e.unit])}));
const recovery = catalog.purchases.flatMap(row=>row.effects).find(effect=>effect.op==='recovery');
const game = {ruleset:catalog.ruleset, initial:catalog.initial, tuning:catalog.tuning, recovery};
const dataset=JSON.stringify({attributes,methods,relationships,stages:models,directory,agentRules,routes,scenarios,parameters,runs,progressionDesign,continuityCase,game},
  (_,value)=>typeof value==='number'&&!Number.isInteger(value)?+value.toFixed(6):value).replaceAll('<','\\u003c');
const view=readFileSync(new URL('view.mts',import.meta.url),'utf8');
const css=readFileSync(new URL('style.css',import.meta.url),'utf8');
const script=stripTypeScriptTypes(view).replace(/[ \t]+$/gm,'').trim();
const liveRevision=process.argv[2]==='--live' ? process.argv[3] : undefined;
const html='<!doctype html>\n<html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'+
  '<title>Model or Die｜游戏评审</title><style>'+css+'</style><body><main id="design"></main><script>\n'+script+
  '\nconst data='+dataset+';\nmount(document.querySelector("#design"),data,'+JSON.stringify(liveRevision)+');\n</script></body></html>\n';
if(liveRevision) {
  process.stdout.write(html);
} else if(process.argv[2]==='--check') {
  assert.ok(readFileSync(new URL('review.html',import.meta.url),'utf8')===html,'评审页已过期。运行 node --no-warnings design/round-02/build.mjs。');
} else {
  writeFileSync(new URL('review.html',import.meta.url),html);
}
if(process.argv[2]&&!liveRevision&&process.argv[2]!=='--check') {
  const nativeCss=css.slice(css.indexOf('*{box-sizing')).replace('*{box-sizing:border-box}body{margin:0;background:var(--page);color:var(--text)}','#design,#design *{box-sizing:border-box}');
  const canvas='// Generated by design/round-02/build.mjs.\nimport {useRef,useEffect,useHostTheme,type CSSProperties} from "cursor/canvas";\n'+view+
    '\nconst nativeCss='+JSON.stringify(nativeCss)+';\nconst data:Report='+dataset+';\n'+
    `export default function DesignReview(){
 const ref=useRef<HTMLDivElement>(null);
 const theme=useHostTheme();
 useEffect(()=>ref.current ? mount(ref.current,data):undefined,[]);
 const colors={"--page":theme.bg.editor,"--paper":theme.bg.elevated,"--text":theme.text.primary,"--muted":theme.text.secondary,
 "--line":theme.stroke.secondary,"--soft":theme.fill.tertiary,"--accent":theme.accent.primary,"--accent-soft":theme.fill.secondary,
 "--purchase":theme.chart.sequence[1],"--purchase-soft":theme.fill.secondary,"--agent":theme.chart.sequence[2],
 "--agent-soft":theme.fill.tertiary,"--warning":theme.text.primary} as CSSProperties;
 return <><style>{nativeCss}</style><div id="design" ref={ref} style={colors}/></>;
}\n`;
  writeFileSync(process.argv[2],canvas);
}
if(!liveRevision)console.log(directory.length+' 个目录条目，'+attributes.length+' 个属性，'+runs.length+' 套推演。');
