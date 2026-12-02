import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { purchases,research,stages,routes,scenarios } from '../design/round-02/economy.mjs';
import { run } from '../design/round-02/simulate.mjs';
import { rushStudy } from '../design/round-02/balance-audit.mjs';

const app = '/Applications/Godot.app/Contents/MacOS/Godot';
const godot = process.env.GODOT_BIN || (existsSync(app) ? app : 'godot');
const game = fileURLToPath(new URL('../game', import.meta.url));
const temp = mkdtempSync(join(tmpdir(),'model-company-'));

function replayFixture(name, load, series) {
  return {
    name,
    load,
    events:series.events.map(event=>{
      let action=event.action??null;
      if(event.kind==='buy' && !action) {
        const entry=purchases.find(x=>x.level===event.level&&(x.name===event.name||event.name.startsWith(x.name+'（')));
        assert(entry,event.name);
        action={type:'purchase',id:entry.id};
      } else if(event.kind==='research' && !action) {
        const entry=research.find(x=>x.level===event.level&&x.name+'启动'===event.name);
        assert(entry||event.name==='模型进化启动',event.name);
        action=entry?{type:'research',id:entry.id}:{type:'evolve',id:stages[event.level].id+'/EVO/'+stages[event.level+1].id};
      } else if(event.kind==='allocate' && !action) action={type:'set_admission_paused',paused:true};
      return {
        name:event.name,kind:event.kind,action,time:event.time,level:event.level,cash:event.cash,humans:event.humans,
        pending:event.pending,subscribers:event.total,revenue:event.revenue,capacity:event.capacity,
        used:event.occupied,locked:event.locked,iq:event.iq,agents:event.agents,
      };
    }),
  };
}

const fixture = scenarios.flatMap(scenario=>routes.map(route=>
  replayFixture(route.id+'/'+scenario.id, scenario.load, run(route,scenario))));
fixture.push(replayFixture('rush/fastest', scenarios[0].load, rushStudy().fastest));
const file=join(temp,'replay.json');
try {
  writeFileSync(file,JSON.stringify(fixture));
  const result=spawnSync(godot,['--headless','--path',game,'--script','res://tests/verify.gd','--',file,temp],{stdio:'inherit',timeout:30000});
  if(result.error) throw result.error;
  if (result.status !== 0) {
    process.exitCode=result.status??1;
  } else {
    for (const suite of ['world_events', 'totem_economy', 'totem_orbits', 'totem_workshop', 'eye_test_save']) {
      const run = spawnSync(godot, ['--headless', '--path', game, '--script', 'res://tests/'+suite+'.gd'], {stdio:'inherit', timeout:30000});
      if (run.error) throw run.error;
      if (run.status !== 0) {
        process.exitCode = run.status ?? 1;
        break;
      }
    }
  }
} finally {
  rmSync(temp,{recursive:true,force:true});
}
