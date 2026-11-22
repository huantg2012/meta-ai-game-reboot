type Snapshot = {
  time: number; cash: number; users: number; pending: number; revenue: number; iq: number;
  capacity: number; occupied: number; locked: number; free: number; unit: number; fee: number;
};
type EventRow = Snapshot & { label: string; kind: string };
type Chapter = {
  level: number; entry: Snapshot; launch: Snapshot; before: Snapshot; after: Snapshot;
  followUp: Snapshot & { title: string }; firstEvent: number; lastEvent: number;
  gate: { cash: number; capacity: number; minIQ: number; seconds: number };
  extraRacks: number; cashWait: number; checkinWait: number; researchTime: number;
};
type Run = { route: string; scenario: string; chapters: Chapter[]; events: EventRow[] };
type Stage = {
  id: string; name: string; status: string; capability: string; power: string; beat: string;
  source?: string; baseIQ: number; acquisition: number; fee: number; rack: number; market: number;
  prices: Record<string, number>;
  evolution: { cash: number; capacity: number; seconds: number; demand: number; targetMinutes: number[] } | null;
};
type Named = { id: string; name: string };
type Line = { id: string; stage: string; category: string; name: string; description: string; values: string; depends: string[] };
type ReportData = {
  version: string; stages: Stage[]; catalog: Line[]; initial: { cash: number; users: number; capacity: number };
  parameters: Record<string, number>;
  routes: (Named & { note: string })[]; scenarios: (Named & { loadStep: number; cadence: number })[];
  runs: Run[];
};
type Filters = { view: string; route: string; scenario: string; level: string; category: string; query: string };

const n = (value: number, max = 0) => value.toLocaleString('zh-CN', { maximumFractionDigits: max });
const signed = (value: number) => (value > 0 ? '+' : '') + n(value, 1);
const duration = (value: number) => {
  const seconds = Math.round(value);
  const mins = Math.floor(seconds / 60);
  return (mins ? mins + '分' : '') + (seconds % 60 ? seconds % 60 + '秒' : mins ? '' : '0秒');
};
const esc = (text: string) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

function table(headers: string[], rows: string[][]) {
  return '<div class="scroll"><table><thead><tr>' + headers.map(h => '<th scope="col">' + esc(h) + '</th>').join('')
    + '</tr></thead><tbody>' + rows.map(row => '<tr>' + row.map(c => '<td>' + c + '</td>').join('') + '</tr>').join('')
    + '</tbody></table></div>';
}
function metric(label: string, value: string, detail: string) {
  return '<div class="metric"><span>' + label + '</span><strong>' + value + '</strong><small>' + detail + '</small></div>';
}

function renderProgress(data: ReportData, filter: Filters) {
  const run = data.runs.find(x => x.route === filter.route && x.scenario === filter.scenario)!;
  const route = data.routes.find(x => x.id === filter.route)!;
  const scenario = data.scenarios.find(x => x.id === filter.scenario)!;
  const last = run.chapters.at(-1)!;
  const total = last.after.time;
  const gains = run.chapters.map(row => row.after.revenue / row.before.revenue);
  const pass = run.chapters.filter(row => {
    const [min, max] = data.stages[row.level].evolution!.targetMinutes;
    const minutes = (row.after.time - row.entry.time) / 60;
    return minutes >= min && minutes <= max;
  }).length;
  const max = Math.max(...run.chapters.map(row => row.after.time - row.entry.time));
  const first = run.chapters[0], opening = first.after.time;
  const missedOpening = opening > data.stages[0].evolution!.targetMinutes[1] * 60;
  const findings = '<div class="flow"><b>本情景的评审重点</b><p>'
    + (missedOpening ? '首代超出建议上限，' + (first.checkinWait > first.cashWait ? '主要受回访间隔影响。' : '主要受前置支出影响。') : '首代在建议节奏内发布。')
    + ' 最后一代准备耗时 ' + duration(last.after.time - last.entry.time) + '，其中攒钱 ' + duration(last.cashWait)
    + '、研究运行 ' + duration(last.researchTime) + '。'
    + (last.after.pending ? ' 发布后仍有候补，占付费用户数的 ' + n(last.after.pending / last.after.users * 100, 1) + '%。' : ' 最终候补已全部接纳。')
    + '</p></div>';
  const cards = run.chapters.map((row, i) => {
    const stage = data.stages[i], next = data.stages[i + 1];
    const [min, upper] = stage.evolution!.targetMinutes;
    const span = row.after.time - row.entry.time;
    const minutes = span / 60;
    const bar = (val: number, className: string, label: string) =>
      '<i class="' + className + '" style="width:' + (val / max * 100) + '%" title="' + label + ' ' + duration(val) + '"></i>';
    return '<div class="time-row"><a href="#' + stage.id + '">' + stage.name + ' → ' + next.name + '</a>'
      + '<div class="bar" aria-label="攒款 ' + duration(row.cashWait) + '，研究 ' + duration(row.researchTime)
      + '，回访等待 ' + duration(row.checkinWait) + '">' + bar(row.cashWait, 'cash', '攒款')
      + bar(row.researchTime, 'research', '研究') + bar(row.checkinWait, 'cadence', '回访') + '</div>'
      + '<b>' + duration(span) + '</b><small class="' + (minutes >= min && minutes <= upper ? '' : 'over') + '">'
      + min + '–' + upper + '分目标</small></div>';
  }).join('');
  const detail = run.chapters.filter(row => !filter.level || data.stages[row.level].id === filter.level)
    .map(row => {
      const from = data.stages[row.level], to = data.stages[row.level + 1];
      const before = row.before, after = row.after;
      const late = row.followUp;
      const snapshots = [
        ['进入本代', row.entry], ['启动进化 · 扣款后', row.launch],
        ['发布前一刻', before], ['发布即刻', after], ['发布后 +' + duration(data.parameters.postReleaseSeconds), late],
      ] as const;
      const rows = snapshots.map(([label, s]) => [label, duration(s.time), n(s.cash), n(s.iq), n(s.users), n(s.pending),
        n(s.revenue, 1), n(s.capacity), n(s.occupied, 1), n(s.locked), n(s.free, 1), n(s.unit, 2)]);
      const events = run.events.slice(row.firstEvent, row.lastEvent)
        .map(e => [duration(e.time), esc(e.label), n(e.cash), n(e.users), n(e.pending), n(e.revenue, 1), n(e.free, 1)]);
      const gate = row.gate;
      return '<details id="' + from.id + '" class="chapter"' + (filter.level || row.level === 0 ? ' open' : '') + '>'
        + '<summary><span>' + from.id + ' → ' + to.id + '　' + from.name + ' → ' + to.name + '</span>'
        + '<b>收入 ×' + n(after.revenue / before.revenue, 2) + ' · 付费用户 ' + signed(after.users - before.users) + '</b></summary>'
        + '<div class="detail"><p>' + from.beat + '</p><p class="muted">本次启动门槛为 ' + n(gate.cash) + ' 钱、'
        + n(gate.capacity) + ' 研究算力、' + n(gate.minIQ, 2)
        + ' 智力点，耗时 ' + duration(gate.seconds) + '。本次为研究补扩容 ' + row.extraRacks + ' 次。</p>'
        + table(['采样点', '累计时间', '余额（钱）', '智力点', '付费用户', '候补', '钱/分', '总算力', '服务占用', '研究锁定', '空闲', '单客算力'], rows)
        + '<p class="muted">发布后快照沿所选路线继续推演；本次采样前最后一项事件为「' + esc(late.title) + '」。</p>'
        + '<details><summary>展开逐笔记录 · ' + events.length + ' 个事件</summary>'
        + table(['累计时间', '动作', '余额（钱）', '付费用户', '候补', '钱/分', '空闲算力'], events) + '</details></div></details>';
    }).join('');
  const lastNotice = filter.level === data.stages.at(-1)!.id
    ? '<p class="flow">L6 为主线终点。最后一次部署的前后快照属于 L5 → L6。模型可继续研究与经营。</p>' : '';
  return '<p class="intro">' + esc(route.note) + ' ' + (scenario.cadence ? '按全局时钟每 ' + scenario.cadence / 60
    + ' 分钟上线，有钱时可连做多步。' : '资源就绪时立即操作。') + ' 算力代际系数 ×' + n(scenario.loadStep, 2) + '。</p>'
    + '<div class="metrics">' + metric('主线总时长', duration(total), '开局到神谕总署部署')
    + metric('发布即刻收入倍率', '×' + n(Math.min(...gains), 2) + '–' + n(Math.max(...gains), 2), '发布后 ÷ 发布前，五次进化')
    + metric('落在目标时长', pass + ' / ' + run.chapters.length, '按所选情景与阶段目标对照')
    + metric('终点付费用户', n(last.after.users), '另有 ' + n(last.after.pending) + ' 名候补') + '</div>'
    + '<section>' + findings + '</section><section><h2>阶段时长拆解</h2><p class="legend"><span class="cash"></span>攒钱 <span class="research"></span>研究运行 <span class="cadence"></span>回访等待</p>'
    + cards + '<p class="muted">横轴为各阶段经过时间（分/秒），同一比例尺。来源为本版确定性推演，区间从开局至最后一次发布。</p></section>'
    + '<section><h2>进化前后与玩家轨迹</h2>' + (detail || lastNotice) + '</section>'
    + '<section><h2>每一代改变了什么</h2><div class="ladder">' + data.stages.map(stage =>
      '<article><small>' + stage.id + ' · ' + stage.status + '</small><h3>' + stage.name + '</h3><p>' + stage.capability
      + '</p><p class="power">' + stage.power + '</p>' + (stage.source ? '<a href="' + stage.source
      + '" target="_blank" rel="noreferrer">历史技术对照</a>' : '') + '</article>').join('') + '</div></section>';
}

function renderCatalog(data: ReportData, filter: Filters) {
  const query = filter.query.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const rows = data.catalog.filter(row => (!filter.level || filter.level === row.stage)
    && (!filter.category || filter.category === row.category)
    && query.every(word => [row.id, row.stage, row.category, row.name, row.description, row.values, ...row.depends]
      .join(' ').toLowerCase().includes(word)));
  return '<h2>系统与功能目录 <small>' + rows.length + ' / ' + data.catalog.length + '</small></h2>'
    + (rows.length ? table(['编号 / 代际', '类别 / 项目', '耗费与门槛', '效果 / 依赖'], rows.map(row => [
      '<b>' + esc(row.id) + '</b><br><small>' + esc(row.stage) + '</small>',
      '<small>' + row.category + '</small><br><b>' + esc(row.name) + '</b>',
      esc(row.values), esc(row.description) + '<br><small>' + row.depends.map(esc).join(' · ') + '</small>',
    ])) : '<p>没有符合筛选条件的条目。可以清除关键词或放宽代际与类别。</p>');
}

function renderRules(data: ReportData) {
  const p = data.parameters, initial = data.initial;
  const bullets = [
    ['IQ · 智力点与获客', '智力点 = 本代基准 × (1 + 本代已完成研究增幅之和)。每次候补数 = ⌊需求基数 × 本代获客系数 × (智力点 / 本代基准)^' + p.acquisitionExponent
      + '⌋。能力研究按完成后的智力点计算，进化按新代系数计算。候补保留，付费用户不流失。'],
    ['CAP · 单客负载与承载', '单客算力 = 代际负载系数^(等级序号 − 1) × (1 + ' + p.intelligenceLoad + ' × 本代研究增幅之和) × '
      + p.compression + '^累计降耗购买次数 × ' + p.efficientResearch + '^已完成的历代效率研究数。标准单代基准乘 '
      + p.defaultLoadStep + '。研究开始时同时检查训练算力和完工后迁移存量所需容量。'],
    ['ACC · 候补接入', '接入量 = min(候补, 可服务上限 − 已付费用户)。平时上限 = ⌊总算力 / 当前单客算力⌋。研究期间取 ⌊(总算力 − 研究锁定) / 当前单客算力⌋ 和 ⌊总算力 / 完工后单客算力⌋ 的较小值。为研究买算力时可先暂停候补接入，研究启动后恢复，已有用户全程照常付费。'],
    ['REV · 订阅费与现金', '每分钟收入 = 付费用户 × 本代基准订阅费 × ' + p.feeBoost + '^累计增收购买次数。推演按秒比例结算；研究结束跨时段按两段费率结算。开局 '
      + n(initial.cash) + ' 钱、' + n(initial.users) + ' 位付费用户、' + n(initial.capacity) + ' 算力。'],
    ['CASH · 直接购买', '第 n 次本代购买价 = ⌈本代首购价 × 涨价系数^(n − 1)⌉。购买只付钱，可在研究期间购买。代际切换重置本代购买计数，保留实付用户、候补、总算力、现金、累计费率与降耗。没有自动购买。'],
    ['RES · 能力研究', '每代三项，每项一次。启动扣钱，锁定算力至完成，一次只能运行一项。完成时先释放研究占用，再结算能力和候补。效率能力额外永久降低单客算力。已经运行的研究跨离线完成。'],
    ['EVO · 进化与迁移', '现金与训练算力乘 ' + p.permitDiscount + '^本代进化准备次数后向上取整。智力门槛 = 本代基准 × (1 + '
      + p.evolutionIntelligenceBonus + ' × 同一折扣因子)。训练结束后换代，智力改用新代基准，研究增幅归零，保留效率研究的全局效果。发布同时获得 ⌈下代扩容包 × '
      + p.releaseRackFraction + '⌉ 算力，释放研究占用，用新代负载接纳候补。进入 L6 即完成主线。'],
  ];
  const nodes = [
    ['研究与进化', '提高智力或升级 →', '智力点与模型等级'],
    ['智力点与模型等级', '提高获客倍率 →', '候补需求'],
    ['购买获客', '增加一批 →', '候补需求'],
    ['候补需求', '空闲算力够时转入 →', '订阅用户'],
    ['订阅用户 × 单客订阅费', '每分钟计入 →', '现金'],
    ['现金', '支付 →', '直接购买 / 研究 / 进化'],
    ['购买算力与降耗', '扩容或释放 →', '可用算力'],
    ['订阅用户 × 单客算力', '长期锁定 →', '可用算力'],
    ['研究与进化', '运行期临时锁定 →', '可用算力'],
    ['智力点与模型等级', '增加 →', '单客算力'],
    ['模型发布', '增加配额与收入，重算存量 →', '算力、候补、订阅'],
  ];
  return '<section><h2>核心经济循环与算力回路</h2><div class="cycle">'
    + '<b>提升模型</b><span>→</span><b>获客需求</b><span>→</span><b>付费订阅</b><span>→</span><b>现金收入</b><span>→</span><b>再投资</b><span>↺ 提升模型</span>'
    + '</div><div class="flow-grid">'
    + nodes.map(([a, arrow, b]) => '<div><b>' + a + '</b><span>' + arrow + '</span><b>' + b + '</b></div>').join('')
    + '</div></section><section><h2>结算顺序与公式</h2><dl class="formulas">'
    + bullets.map(([a, b]) => '<dt>' + a + '</dt><dd>' + b + '</dd>').join('')
    + '</dl></section><section><h2>每代基础参数</h2>'
    + table(['代际', '智力基准', '获客系数', '订阅费 / 人 / 分', '扩容算力 / 包', '获客需求 / 批'], data.stages.map(s =>
      [s.id + ' ' + s.name, n(s.baseIQ), n(s.acquisition, 2), n(s.fee), n(s.rack), n(s.market)]))
    + '</section><section><h2>推演口径</h2><p>三条固定购买和研究路线各跑四种情景。补扩容由路线在研究前按需购买。每次发布都检查存量上线、研究释放、用户数和现金。回访情景按全局时钟离散操作；模拟期间费率与能力按实际发生时点更新。</p>'
    + '<p>这组结果用于验证经济闭环和节奏。仍需真人试玩确认：扩容重复感、能力名称传达的跨越感，以及慢回访开局是否值得单独调参。</p></section>';
}

function render(data: ReportData, filter: Filters) {
  if (filter.view === '目录') return renderCatalog(data, filter);
  if (filter.view === '依赖与公式') return renderRules(data);
  return renderProgress(data, filter);
}
