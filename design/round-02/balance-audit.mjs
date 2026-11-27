import assert from 'node:assert/strict';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import * as rules from './economy.mjs';
import { createEconomy, allRuns, run } from './simulate.mjs';

const active = rules.scenarios.find(row => row.id === 'active');
const researchPlans = (catalog, level) => {
  const items = catalog.research.filter(row => row.level === level);
  return Array.from({length: 2 ** items.length}, (_, mask) => {
    const rows = items.filter((_, index) => mask & (1 << index));
    return {
      keys: rows.map(row => row.key),
      points: rows.reduce((sum, row) => sum + row.points, 0),
      seconds: rows.reduce((sum, row) => sum + row.duration, 0),
      cash: rows.reduce((sum, row) => sum + row.cash, 0),
    };
  });
};

function rush(catalog, makeEconomy, options, plans) {
  const { s, snapshot, quote, buy, start, jobQuote, need, advance, nextEvent, setPaused } = makeEconomy();
  const stages = catalog.stages;
  const events = [], chapters = [];
  let waiting = 0;
  function record(kind, name, action = null) {
    events.push({...snapshot(), kind, name, action});
  }
  function move(time) {
    advance(time, event => record(event.kind, event.name));
  }
  function afford(cash) {
    for (let steps = 0; s.cash + Math.max(1e-8, cash * 1e-12) < cash; steps++) {
      assert(steps < 32 && snapshot().revenue > 0);
      const ideal = s.time + (cash - s.cash) * 60 / snapshot().revenue;
      const boundary = Math.min(ideal + Number.EPSILON * Math.max(1, ideal), nextEvent());
      waiting += boundary - s.time;
      move(boundary);
    }
  }
  function order(key) {
    const item = quote(key);
    if (!item) return false;
    afford(item.cash);
    assert(buy(key), item.id);
    record('buy', item.name, {type:'purchase', id:item.id});
    return true;
  }
  function admission(paused) {
    if (s.paused === paused) return;
    setPaused(paused);
    record('allocate', paused ? '暂停新接入' : '恢复新接入', {type:'set_admission_paused', paused});
  }
  function expand(goal) {
    for (let count = 0; s.capacity < goal(); count++) {
      assert(count < 70, 'rush capacity did not converge');
      const missing = goal() - s.capacity;
      const rack = quote('rack'), reserve = quote('reserve');
      const extra = Math.ceil(stages[s.level].pack * catalog.purchaseEffects.reserve[0].value);
      if (!reserve || rack.cash / Math.min(stages[s.level].pack, missing) <= reserve.cash / Math.min(extra, missing)) {
        order('rack');
      } else order('reserve');
    }
  }
  function perform(key) {
    admission(true);
    expand(() => need(jobQuote(key)));
    afford(jobQuote(key).cash);
    while (s.capacity < need(jobQuote(key))) {
      expand(() => need(jobQuote(key)));
      afford(jobQuote(key).cash);
    }
    const job = jobQuote(key);
    assert(start(key), job.id);
    const action = key === 'evolve'
      ? {type:'evolve', id:stages[s.level].id + '/EVO/' + stages[s.level + 1].id}
      : {type:'research', id:job.id};
    record('research', job.name + '启动', action);
    move(s.job.end);
  }

  record('start', '开局');
  while (s.level < stages.length - 1) {
    const stage = stages[s.level];
    const entry = snapshot();
    const since = waiting;
    if (options.customers) {
      for (let n = 0; n < options.customers; n++) order(n % 2 ? 'civic' : 'market');
      if (options.specials) for (const item of catalog.purchases.filter(row => row.level === s.level && row.event && row.key !== 'charter')) {
        order(item.key);
      }
      if (s.waiting) {
        const goal = Math.min(s.waiting, Math.ceil(stage.recruitmentBase * .24 * options.customers));
        admission(true);
        const initial = snapshot();
        expand(() => initial.occupied + goal * initial.unit);
        admission(false);
      }
    }
    for (let n = 0; n < options.fees; n++) order('fee');
    for (let n = 0; n < options.engineering; n++) order('compress');
    if (options.protocols) for (const rule of catalog.agentRules) order('agent' + rule.generation);
    if (options.specials) order('charter');

    const discount = catalog.purchaseEffects.permit[0].value;
    const floor = catalog.parameters.permitFloor ?? 0;
    const finance = snapshot().revenue / 60;
    const choices = [];
    for (let n = 0, factor = s.permit, paid = 0; n <= options.maxPermits; n++) {
      const gate = stage.evolution.iqBonus * factor;
      for (const plan of plans[s.level]) if (plan.points + 1e-12 >= gate) {
        const total = paid + plan.cash + Math.ceil(stage.evolution.cash * factor);
        // Rank feasible research bundles by slot time plus the unfunded principal at the current run rate.
        const score = plan.seconds + Math.max(0, total - s.cash) / finance;
        choices.push({...plan, n, score, total});
      }
      const next = Math.max(floor, factor * discount);
      if (next >= factor || !quote('permit')) break;
      paid += Math.ceil(quote('permit').price * quote('permit').growth ** ((s.bought.permit ?? 0) + n));
      factor = next;
    }
    const choice = choices.sort((a, b) => a.score - b.score || a.total - b.total || a.n - b.n)[0];
    assert(choice, 'unreachable evolution');
    for (let n = 0; n < choice.n; n++) assert(order('permit'));
    for (const key of choice.keys) perform(key);
    const gate = jobQuote('evolve');
    perform('evolve');
    const after = snapshot();
    chapters.push({entry, after, research:choice.keys.length, permits:choice.n,
      labSeconds:choice.seconds, cashWait:waiting - since, price:gate.cash});
  }
  return {options, chapters, events, ending:snapshot()};
}

export function rushStudy(catalog = rules, makeEconomy = createEconomy) {
  const plans = catalog.stages.map((_, level) => researchPlans(catalog, level));
  const finishes = [];
  for (const customers of [0, 1, 3, 5]) for (const fees of [0, 2, 5]) {
    for (const maxPermits of [0, 3, 6, 14]) for (const approach of [
      {engineering:0, specials:false, protocols:false},
      {engineering:2, specials:true, protocols:true},
    ]) {
      const result = rush(catalog, makeEconomy, {customers, fees, maxPermits, ...approach}, plans);
      finishes.push(result);
    }
  }
  const fastest = finishes.reduce((best, row) => row.ending.time < best.ending.time ? row : best);
  const quickest = plans.slice(0, -1).map((choices, level) => {
    const stage = catalog.stages[level];
    const floor = catalog.parameters.permitFloor ?? 0;
    // Positive IQ remains necessary with any finite number of old-rule discounts.
    const possible = choices.filter(plan => plan.points > 0 && plan.points + 1e-12 >= stage.evolution.iqBonus * floor);
    const plan = possible.reduce((best, row) => row.seconds < best.seconds ? row : best);
    return {seconds:stage.evolution.seconds + plan.seconds, studies:plan.keys.length, gate:stage.evolution.iqBonus * floor};
  });
  return {fastest, quickest, policies:finishes.length,
    perStageBest:quickest.map((_, i) => Math.min(...finishes.map(row => row.chapters[i].after.time))),
    perPolicy:finishes.map(row => ({options:row.options, seconds:row.ending.time})),
  };
}

function purchaseAudit(catalog, simulator) {
  const checkpoints = [];
  simulator.run(catalog.routes[0], active, {onLevelEntered:state => checkpoints.push(state)});
  return catalog.purchases.map(item => {
    const stage = catalog.stages[item.level];
    const operations = item.generation ? [catalog.ratioEffect(item.generation, item.ratio)] : (item.operations ?? catalog.purchaseEffects[item.key]);
    function probe(context) {
      function prepare() {
        const game = simulator.createEconomy();
        Object.assign(game.s, structuredClone(checkpoints[item.level]));
        game.s.cash = Math.max(game.s.cash, item.price * 2);
        if (context !== 'release') {
          // Hold the upstream contracts constant across releases and leave headroom for the audited transaction.
          for (let i = 0; i < game.s.ratios.length; i++) {
            game.s.ratios[i] = i + 1 < (item.generation ?? 6) && catalog.agentRules[i].unlock <= item.level ? .65 : 0;
          }
          game.s.capacity += stage.pack * 8;
          game.setPaused(false);
        }
        if (context === 'saturated') {
          const shot = game.snapshot();
          if (item.generation || ['audit', 'byline', 'consent'].includes(item.key)) {
            // Fix capacity to the already paying parent chain so a child has no spare slot.
            game.s.capacity = Math.ceil(shot.occupied);
          } else {
            game.s.waiting += Math.ceil(game.s.capacity * 2 / shot.unit);
          }
          game.setPaused(false);
        }
        return game;
      }
      const control = prepare(), experiment = prepare();
      const before = control.snapshot(), gate = control.jobQuote('evolve');
      const price = experiment.quote(item.key).cash;
      assert(experiment.buy(item.key), item.id);
      const after = experiment.snapshot(), newGate = experiment.jobQuote('evolve');
      const amount = field => after[field] - before[field];
      control.advance(before.time + 3600);
      experiment.advance(before.time + 3600);
      const revenue = experiment.snapshot().revenue - control.snapshot().revenue;
      const net = experiment.snapshot().cash - control.snapshot().cash;
      const recovery = operations.find(effect => effect.op === 'recovery');
      const payback = revenue > 0 ? (recovery ? 60 - net / revenue : price / revenue) : null;
      return {instant:amount('revenue'), revenue, net, payback, humans:amount('humans'), pending:amount('pending'),
        agents:after.total - after.humans - (before.total - before.humans), free:amount('free'),
        capacity:amount('capacity'), unit:amount('unit'), fee:amount('fee'),
        evoCash:gate ? gate.cash - newGate.cash : null, evoIQ:gate ? gate.minIQ - newGate.minIQ : null,
        evoCompute:gate ? gate.capacity - newGate.capacity : null,
        agentMargins:after.work.filter((_, i) => catalog.agentRules[i].unlock <= item.level).map(row => row.retained / row.earnings),
      };
    }
    return {id:item.id, level:item.level, key:item.key, name:item.name, group:item.group,
      price:item.price, growth:item.growth, cap:item.cap, operation:operations, description:item.effect,
      prices:[0, 1, 2, 5].map(n => {
        const capped = item.cap !== null && n >= item.cap;
        const atFloor = item.key === 'permit' && operations[0].value ** n <= (catalog.parameters.permitFloor ?? 0);
        return capped || atFloor ? null : Math.ceil(item.price * item.growth ** n);
      }),
      release:probe('release'), supplied:probe('supplied'), saturated:probe('saturated'),
    };
  });
}

function collect(catalog, simulator) {
  const {fastest, quickest, policies, perPolicy, perStageBest} = rushStudy(catalog, simulator.createEconomy);
  const summary = rows => rows.map(({after, entry, ...row}) => ({
    hours:after.time / 3600, cash:after.cash, revenue:after.revenue, humans:after.humans, users:after.total,
    capacity:after.capacity, unitFee:after.fee, entryCash:entry.cash, ...row,
  }));
  return {
    stages:catalog.stages, parameters:catalog.parameters, purchases:purchaseAudit(catalog, simulator),
    rush:{options:fastest.options, stages:summary(fastest.chapters), quickest, policies, perPolicy, perStageBest},
    routes:simulator.allRuns().map(row => ({route:row.route, scenario:row.scenario,
      stages:summary(row.chapters.map(chapter => ({...chapter, before:undefined, followup:undefined, launch:undefined}))),
      endgame:row.endgame,
    })),
  };
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) {
  const baseline = process.argv[2];
  assert(baseline, 'Usage: node design/round-02/balance-audit.mjs <baseline-round-02-directory>');
  const [oldRules, oldSim] = await Promise.all(['economy.mjs', 'simulate.mjs'].map(file =>
    import(pathToFileURL(resolve(baseline, file)).href)));
  const before = collect(oldRules, oldSim);
  const after = collect(rules, {createEconomy, allRuns, run});
  assert.deepEqual(before.purchases.map(item => item.id), after.purchases.map(item => item.id));
  console.log(JSON.stringify({before, after}));
}
