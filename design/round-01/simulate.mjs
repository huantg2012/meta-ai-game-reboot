import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

export const data = JSON.parse(readFileSync(new URL('economy.json', import.meta.url)));

export const scenarios = [
  { id: 'continuous', name: '连续操作', cadence: 0, loadStep: data.parameters.defaultLoadStep },
  { id: 'checkin', name: '每 3 分钟回访', cadence: 180, loadStep: data.parameters.defaultLoadStep },
  { id: 'sparse', name: '每 8 分钟回访', cadence: 480, loadStep: data.parameters.defaultLoadStep },
  { id: 'heavy', name: '连续操作 · 代际负载 ×2', cadence: 0, loadStep: 2 },
];

export function researchSpec(level, id) {
  const track = data.researchTracks.find(item => item.id === id);
  const stage = data.stages[level];
  if (!stage || !track) throw new Error('未知研究');
  return {
    ...track, name: stage.research[data.researchTracks.indexOf(track)],
    cash: Math.ceil(stage.researchCost * track.cost),
    capacity: Math.ceil(stage.rack * track.rackShare),
    seconds: Math.ceil(stage.researchSeconds * track.time),
    baseDemand: stage.market * track.demand,
  };
}

export function createEconomy(loadStep = data.parameters.defaultLoadStep) {
  const p = data.parameters;
  const affordable = price => state.cash + Math.max(1e-8, price * 1e-12) >= price;
  const state = {
    time: 0, level: 0, ...data.initial, pending: 0, points: 0, compression: 0, fees: 0,
    efficient: 0, admissionsPaused: false, purchases: {}, learned: new Set(), job: null,
  };
  const stage = () => data.stages[state.level];
  function unit(loadLevel = state.level, points = state.points, efficient = state.efficient) {
    return loadStep ** loadLevel * (1 + p.intelligenceLoad * points)
      * p.compression ** state.compression * p.efficientResearch ** efficient;
  }
  const revenue = () => state.users * stage().fee * p.feeBoost ** state.fees;
  const iq = () => stage().baseIQ * (1 + state.points);
  const acquisition = () => stage().acquisition * (iq() / stage().baseIQ) ** p.acquisitionExponent;
  const slots = (capacity, perUser) => Math.floor((capacity + 1e-8) / perUser);
  function admit() {
    if (state.admissionsPaused) return;
    const available = state.capacity - (state.job?.capacity ?? 0);
    let limit = slots(available, unit());
    if (state.job) limit = Math.min(limit, slots(state.capacity, state.job.futureUnit()));
    const added = Math.min(state.pending, limit - state.users);
    assert(added >= 0, '存量用户超出算力容量');
    state.users += added;
    state.pending -= added;
  }
  function reward(baseDemand) {
    state.pending += Math.floor(baseDemand * acquisition() + 1e-8);
    admit();
  }
  function purchaseQuote(id) {
    const item = data.purchases.find(row => row.id === id);
    const count = state.purchases[id] ?? 0;
    if (!item || stage().prices[id] === undefined || (item.cap !== null && count >= item.cap)) return null;
    return Math.ceil(stage().prices[id] * item.growth ** count);
  }
  function purchase(id) {
    const price = purchaseQuote(id);
    if (price === null || !affordable(price)) return false;
    state.cash = Math.max(0, state.cash - price);
    state.purchases[id] = (state.purchases[id] ?? 0) + 1;
    if (id === 'rack') state.capacity += stage().rack;
    if (id === 'market') reward(stage().market);
    if (id === 'fee') state.fees++;
    if (id === 'compress') state.compression++;
    admit();
    return true;
  }
  function jobQuote(id) {
    if (id !== 'evolve') {
      if (state.learned.has(id)) return null;
      const spec = researchSpec(state.level, id);
      return {
        ...spec, minIQ: 0,
        futureUnit: () => unit(state.level, state.points + spec.points, state.efficient + Number(id === 'efficiency')),
        finish: () => {
          state.points += spec.points;
          state.efficient += Number(id === 'efficiency');
          state.learned.add(id);
          reward(spec.baseDemand);
        },
      };
    }
    const evolution = stage().evolution;
    if (!evolution) return null;
    const discount = p.permitDiscount ** (state.purchases.permit ?? 0);
    return {
      ...evolution, name: '模型进化',
      cash: Math.ceil(evolution.cash * discount), capacity: Math.ceil(evolution.capacity * discount),
      minIQ: stage().baseIQ * (1 + p.evolutionIntelligenceBonus * discount),
      futureUnit: () => unit(state.level + 1, 0),
      finish: () => {
        state.level++;
        state.capacity += Math.ceil(stage().rack * p.releaseRackFraction);
        state.points = 0;
        state.learned.clear();
        state.purchases = {};
        reward(evolution.demand);
      },
    };
  }
  function capacityRequired(quote) {
    return Math.max(state.users * unit() + quote.capacity, state.users * quote.futureUnit());
  }
  function start(id) {
    if (state.job) return false;
    const quote = jobQuote(id);
    if (!quote || !affordable(quote.cash) || iq() + 1e-8 < quote.minIQ
      || state.capacity + 1e-8 < capacityRequired(quote)) return false;
    state.cash = Math.max(0, state.cash - quote.cash);
    state.job = { ...quote, id, end: state.time + quote.seconds };
    setAdmissionsPaused(false);
    return true;
  }
  function advance(to, onFinish = () => {}) {
    assert(to >= state.time, '不可倒拨时钟');
    if (state.job && state.job.end <= to) {
      const { end, finish, id, name } = state.job;
      state.cash += revenue() * (end - state.time) / 60;
      state.time = end;
      const before = snapshot();
      state.job = null;
      finish();
      onFinish(id, name, before);
    }
    state.cash += revenue() * (to - state.time) / 60;
    state.time = to;
  }
  function setAdmissionsPaused(paused) {
    state.admissionsPaused = paused;
    admit();
  }
  function snapshot() {
    const occupied = state.users * unit();
    const locked = state.job?.capacity ?? 0;
    return {
      time: state.time, level: state.level, cash: state.cash, users: state.users,
      pending: state.pending, revenue: revenue(), iq: iq(), capacity: state.capacity, occupied,
      locked, admissionsPaused: state.admissionsPaused, unit: unit(), acquisition: acquisition(), fee: revenue() / state.users,
      free: Math.max(0, state.capacity - occupied - locked),
    };
  }
  return { state, snapshot, purchaseQuote, purchase, jobQuote, capacityRequired, start, advance, setAdmissionsPaused };
}

export function run(route, scenario) {
  const game = createEconomy(scenario.loadStep);
  const { state, snapshot, purchaseQuote, purchase, jobQuote, capacityRequired, start, advance, setAdmissionsPaused } = game;
  const events = [];
  const chapters = [];
  function log(label, kind) {
    const s = snapshot();
    assert(s.capacity + 1e-7 >= s.occupied + s.locked && s.cash >= 0);
    events.push({ label, kind, ...s });
  }
  function finish(id, name, before) {
    log(id === 'evolve' ? '发布 ' + data.stages[state.level].name : name + '完成', 'finish');
    if (id === 'evolve') {
      chapter.before = before;
      chapter.after = snapshot();
    }
  }
  function checkIn(time) {
    return scenario.cadence ? Math.ceil((time - 1e-7) / scenario.cadence) * scenario.cadence : time;
  }
  function waitFor(cost) {
    const now = snapshot();
    if (now.cash + 1e-8 >= cost) return;
    assert(now.revenue > 0, '没有可恢复的收入');
    const delay = (cost - now.cash) / now.revenue * 60;
    const nextAction = checkIn(now.time + delay);
    chapter.cashWait += delay;
    chapter.checkinWait += Math.max(0, nextAction - now.time - delay);
    advance(nextAction, finish);
  }
  function buy(id, reason = '') {
    const price = purchaseQuote(id);
    assert(price !== null, id + ' 已到购买上限');
    waitFor(price);
    assert(purchase(id), id + ' 购买失败: ' + JSON.stringify({price,cash:state.cash,level:state.level,time:state.time}));
    const title = data.purchases.find(row => row.id === id).labels[state.level];
    log(title + reason, 'buy');
  }
  let chapter;
  log('开局', 'start');
  while (state.level < data.stages.length - 1) {
    chapter = { level: state.level, entry: snapshot(), firstEvent: events.length, extraRacks: 0, cashWait: 0, checkinWait: 0, researchTime: 0 };
    for (const id of route.actions) {
      if (scenario.cadence) {
        const nextAction = Math.max(state.time, checkIn(state.time));
        chapter.checkinWait += nextAction - state.time;
        advance(nextAction, finish);
      }
      if (purchaseQuote(id) !== null) {
        buy(id);
        continue;
      }
      const quote = jobQuote(id);
      assert(snapshot().iq + 1e-8 >= quote.minIQ, '路线未满足智能门槛');
      if (state.capacity + 1e-8 < capacityRequired(quote)) {
        setAdmissionsPaused(true);
        log('暂停候补接入 · 为研究扩容', 'reserve');
      }
      while (state.capacity + 1e-8 < capacityRequired(quote)) {
        assert(chapter.extraRacks < 24, '扩容补不上算力');
        buy('rack', '（补足研究条件）');
        chapter.extraRacks++;
      }
      waitFor(quote.cash);
      assert(start(id), '研究未能启动');
      log(quote.name + '启动', 'research');
      if (id === 'evolve') {
        chapter.launch = snapshot();
        chapter.gate = { cash: quote.cash, capacity: quote.capacity, minIQ: quote.minIQ, seconds: quote.seconds };
      }
      chapter.researchTime += quote.seconds;
      advance(state.job.end, finish);
    }
    assert(chapter.after, '路线缺少进化');
    chapter.lastEvent = events.length;
    chapters.push(chapter);
  }
  for (const chapter of chapters) {
    const sampleAt = chapter.after.time + data.parameters.postReleaseSeconds;
    const sample = events.findLast(event => event.time <= sampleAt);
    const { label, kind, ...values } = sample;
    chapter.followUp = {
      title: label,
      ...values,
      time: sampleAt,
      cash: sample.cash + (sampleAt - sample.time) * sample.revenue / 60,
    };
  }
  return { route: route.id, scenario: scenario.id, chapters, events };
}
