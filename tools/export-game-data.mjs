import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { initial, parameters, stages, purchases, research, agentRules, purchaseEffects, ratioEffect, routes, scenarios } from '../design/round-02/economy.mjs';

import { run } from '../design/round-02/simulate.mjs';

// Translate the design baseline to declarative, versioned rules. Both local and
// eventual remote rulesets use this same shape and stable catalog identifiers.

const data = {
  schema:1,
  ruleset:'round-02-v6',
  initial,
  tuning:{
    load_step:parameters.loadStep,
    research_load:parameters.loadFromResearch,
    acquisition_power:parameters.acquisitionPower,
    release_capacity:parameters.launchGrant,
    release_demand:parameters.releaseDemand,
    agent_operating_share:parameters.agentOperatingShare,
    permit_floor:parameters.permitFloor,
  },
  stages:stages.map(({id,name,meaning,capability,power,recruitmentBase,iq,fee,acquisition,pack,evolution},level)=>({
    id,name,meaning,capability,power,recruitment_base:recruitmentBase,iq,fee,acquisition,pack,
    evolution:evolution && {
      id:id+'/EVO/'+stages[level+1].id, next:stages[level+1].id,
      cash:evolution.cash, iq_bonus:evolution.iqBonus, capacity:evolution.capacity, service_share:evolution.serviceShare, seconds:evolution.seconds,
    },
  })),
  purchases:purchases.map(({id,level,key,name,group,event=false,price,growth,growthAfterThird,cap,effect,generation,ratio:increment,operations})=>{
    const effects = generation ? [ratioEffect(generation,increment)] : (operations ?? purchaseEffects[key]);
    assert(effects, 'Missing purchase effects for '+id);
    return {id,stage:stages[level].id,name,group,event,price,growth,...(growthAfterThird === undefined ? {} : {growth_after_third:growthAfterThird}),cap,description:effect,generation:generation??0,effects};
  }),
  research:research.map(({id,level,key,name,group,points,cash,duration,capacity,serviceShare,demand:interest,effect,operations})=>({
    id,stage:stages[level].id,name,group,points,cash,seconds:duration,capacity,service_share:serviceShare,description:effect,
    effects:[...operations, {op:'demand_fraction',value:interest}],
  })),
  agents:agentRules.map(({generation,unlock,load,fee,jobYield,work})=>({
    generation,stage:stages[unlock].id,load,fee,job_yield:jobYield,work,
  })),
};
const presets = {release:{}, expanded:{}};
const route = routes.find(row => row.id === 'standard');
const scenario = scenarios.find(row => row.id === 'active');

function checkpoint(stage) {
  const id = stages[stage.level].id;
  assert(!stage.job && !stage.policy && !stage.paused, id + ' checkpoint must be ready to play');
  return {
    schema:1, ruleset:data.ruleset,
    state:{
      time:0, level:stage.level, cash:stage.cash, seats:stage.humanSeats, capacity:stage.capacity,
      pending:stage.waiting, agents:stage.agents, ratios:stage.ratios, points:stage.points,
      fee:stage.fee, human_fee:stage.humanFee, agent_fee:stage.agentFee,
      audit_load:stage.auditLoad, audit_fee:stage.auditFee, efficiency:stage.efficiency, permit:stage.permit,
      paused:false, policy:{}, job:{},
      bought:Object.fromEntries(Object.entries(stage.bought).map(([key, count]) => [id+'/BUY/'+key, count])),
      learned:Object.fromEntries([...stage.learned].map(key => [id+'/RES/'+key, true])),
    },
  };
}

run(route, scenario, {
  onLevelEntered(stage) {
    assert(!Object.keys(stage.bought).length && !stage.learned.size, 'Release must precede current-stage purchases');
    presets.release[stages[stage.level].id] = checkpoint(stage);
  },
  onLevelExpanded(stage, revenue, nextCapacityPrice) {
    // Leave an operating budget and guarantee one more expansion is testable.
    stage.cash = Math.max(stage.cash + revenue * 10, nextCapacityPrice);
    presets.expanded[stages[stage.level].id] = checkpoint(stage);
  },
});
for (const group of Object.values(presets)) assert.equal(Object.keys(group).length, stages.length);

const documents = {
  'round-02.json': data,
  'playtest-checkpoints.json': {schema:2, ruleset:data.ruleset, presets},
};

export function gameData(check = true) {
  return Object.fromEntries(Object.entries(documents).map(([name, value]) => {
    const document = JSON.stringify(value, null, 2)+'\n';
    const path = new URL('../game/data/'+name, import.meta.url);
    if(!check) writeFileSync(path, document);
    const actual = readFileSync(path, 'utf8');
    assert.ok(actual === document, name+' 与设计源有差异。运行 node tools/export-game-data.mjs 更新游戏数据。');
    return [name, JSON.parse(actual)];
  }));
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  gameData(process.argv.includes('--check'));
}
