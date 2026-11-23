import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';
import { initial, parameters, stages, purchases, research, agentRules, purchaseEffects, researchEffects, ratioEffect } from '../design/round-02/economy.mjs';

// Translate the design baseline to declarative, versioned rules. Both local and
// eventual remote rulesets use this same shape and stable catalog identifiers.

const data = {
  schema:1,
  ruleset:'round-02-v1',
  initial,
  tuning:{
    population:parameters.population,
    load_step:parameters.loadStep,
    research_load:parameters.loadFromResearch,
    acquisition_power:parameters.acquisitionPower,
    release_capacity:parameters.launchGrant,
    release_demand:parameters.releaseDemand,
    agent_operating_share:parameters.agentOperatingShare,
  },
  stages:stages.map(({id,name,meaning,capability,power,cap,gap,iq,fee,acquisition,pack,evolution},level)=>({
    id,name,meaning,capability,power,cap,gap,iq,fee,acquisition,pack,
    evolution:evolution && {
      id:id+'/EVO/'+stages[level+1].id, next:stages[level+1].id,
      cash:evolution.cash, iq_bonus:evolution.iqBonus, capacity:evolution.capacity, seconds:evolution.seconds,
    },
  })),
  purchases:purchases.map(({id,level,key,name,group,price,growth,cap,effect,generation,ratio:increment})=>{
    const operations = generation ? [ratioEffect(generation,increment)] : purchaseEffects[key];
    assert(operations, 'Missing purchase effects for '+id);
    return {id,stage:stages[level].id,name,group,price,growth,cap,description:effect,generation:generation??0,effects:operations};
  }),
  research:research.map(({id,level,key,name,group,points,cash,duration,capacity,demand:interest,effect})=>({
    id,stage:stages[level].id,name,group,points,cash,seconds:duration,capacity,description:effect,
    effects:[...(researchEffects[key]??[]), {op:'demand_fraction',value:interest}],
  })),
  agents:agentRules.map(({generation,unlock,max,load,fee,jobYield,work})=>({
    generation,stage:stages[unlock].id,max,load,fee,job_yield:jobYield,work,
  })),
};
const document = JSON.stringify(data, null, 2)+'\n';
const path = new URL('../game/data/round-02.json', import.meta.url);
if(process.argv.includes('--check')) assert.equal(readFileSync(path,'utf8'),document,'Run node tools/export-game-data.mjs');
else writeFileSync(path, document);
