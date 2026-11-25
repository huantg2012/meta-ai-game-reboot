import { readFileSync, writeFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { data, researchSpec, run, scenarios } from './simulate.mjs';

const parameters = data.parameters;
const num = value => value.toLocaleString('zh-CN', { maximumFractionDigits: 2 });
const catalog = [];
const add = (id, stage, category, name, description, values, depends) =>
  catalog.push({ id, stage, category, name, description, values, depends });

for (const [level, stage] of data.stages.entries()) {
  for (const purchase of data.purchases) {
    if (!(purchase.id in stage.prices)) continue;
    const cap = purchase.cap === null ? '次数随资金与涨价约束' : '本代最多 ' + purchase.cap + ' 次';
    const prices = purchase.cap === null ? [] : Array.from({ length: purchase.cap }, (_, i) =>
      num(Math.ceil(stage.prices[purchase.id] * purchase.growth ** i)));
    const extra = purchase.id === 'rack' ? ' 单次 +' + num(stage.rack) + ' 算力。'
      : purchase.id === 'market' ? ' 单次基础需求 ' + stage.market + ' 人。' : '';
    add(stage.id + '/BUY/' + purchase.id, stage.id, '直接购买', purchase.labels[level] + ' · ' + purchase.name, purchase.effect + '。' + extra,
      '首购 ' + num(stage.prices[purchase.id]) + ' 钱 · 涨价 ×' + purchase.growth + ' · ' + cap
      + (prices.length > 1 ? ' · 逐次 ' + prices.join(' / ') + ' 钱' : ''), ['CASH', ...new Set(purchase.connects.filter(id => id !== 'CASH'))]);
  }
  for (const track of data.researchTracks) {
    const s = researchSpec(level, track.id);
    add(stage.id + '/RES/' + track.id, stage.id, '能力研究', s.name + ' · ' + track.name,
      '智能增加本代基准的 ' + num(s.points * 100) + '%，增加基础候补需求 ' + num(s.baseDemand)
      + '。' + (s.id === 'efficiency' ? '单客负载永久 ×' + parameters.efficientResearch + '。' : ''),
      num(s.cash) + ' 钱 · ' + num(s.capacity) + ' 研究算力 · ' + num(s.seconds) + ' 秒 · 本代一次', s.connects);
  }
  if (!stage.evolution) continue;
  const next = data.stages[level + 1];
  const e = stage.evolution;
  const quotes = [0, 1, 2].map(count => {
    const discount = parameters.permitDiscount ** count;
    return '准备 ' + count + ' 次：' + num(Math.ceil(e.cash * discount)) + ' 钱 / ' + num(Math.ceil(e.capacity * discount))
      + ' 研究算力 / ' + num(stage.baseIQ * (1 + parameters.evolutionIntelligenceBonus * discount)) + ' 智能';
  });
  add(stage.id + '/EVO/' + next.id, stage.id, '进化', stage.name + ' → ' + next.name,
    '进入 ' + next.id + '，智能基准 ×' + num(next.baseIQ / stage.baseIQ) + '，单客基础费率切到 ' + next.fee
    + ' 钱/分，原始单客算力按情景代际倍率上升。基础候补 +' + e.demand + '，发布算力 +'
    + num(Math.ceil(next.rack * parameters.releaseRackFraction)) + '。',
    quotes.join('；') + '。训练 ' + e.seconds + ' 秒，还须满足存量迁移算力。', ['CASH','CAP','IQ','ACC','REV']);
}
const snapshot = {
  version: data.version, stages: data.stages, initial: data.initial, parameters, catalog,
  scenarios, routes: data.routes,
  runs: scenarios.flatMap(scenario => data.routes.map(route => run(route, scenario))),
};
const encoded = JSON.stringify(snapshot, (_, value) => typeof value === 'number' && !Number.isInteger(value) ? +value.toFixed(7) : value)
  .replaceAll('<', '\\u003c');

const css = `
.design{box-sizing:border-box;font:14px/1.65 system-ui,sans-serif;max-width:1180px;margin:auto;padding:28px clamp(14px,3.7vw,46px) 64px;color:var(--text);background:var(--background)}
.design *{box-sizing:border-box}.design h1,.design h2,.design h3,.design p{margin:0}.design h1{font-size:24px;font-weight:720;letter-spacing:-.025em}.design h2{font-size:18px;margin:0 0 12px}.design h3{font-size:16px;margin:5px 0}.design p+p{margin-top:8px}.design section{margin-top:30px}
.design .eyebrow,.design small,.design .muted{font-size:12px;color:var(--secondary)}.design a{color:var(--link)}.design .intro{color:var(--secondary);margin-bottom:12px}
.design header{padding-bottom:16px;border-bottom:1px solid var(--border)}.design nav{display:flex;flex-wrap:wrap;gap:8px;margin:15px 0}.design nav button,.design .filters select,.design .filters input{font:inherit;color:var(--text);border:1px solid var(--border);border-radius:6px;background:var(--background);padding:5px 10px}.design nav button{cursor:pointer}.design nav button[aria-pressed=true]{background:var(--tint);border-color:var(--accent)}
.design .filters{display:flex;gap:12px;align-items:end;flex-wrap:wrap;margin-bottom:22px}.design .filters label{display:grid;gap:4px;color:var(--secondary);font-size:12px}.design .filters input{width:min(270px,75vw)}
.design .metrics{display:grid;grid-template-columns:repeat(auto-fit,minmax(145px,1fr));gap:1px;background:var(--border);border:1px solid var(--border);border-radius:8px;overflow:hidden}.design .metric{display:grid;padding:14px 12px;background:var(--panel);gap:2px}.design .metric strong{font-size:21px;letter-spacing:-.025em;font-variant-numeric:tabular-nums}.design .metric span{font-size:12px}.design .metric:first-child strong{color:var(--accent)}
.design .legend{font-size:12px;color:var(--secondary);display:flex;align-items:center;gap:8px}.design .legend span{width:10px;height:10px;border-radius:2px;margin-left:5px}.design .cash{background:var(--accent)}.design .research{background:var(--mid)}.design .cadence{background:var(--dim)}
.design .time-row{display:grid;grid-template-columns:minmax(125px,1fr) minmax(45px,2fr) minmax(65px,auto) minmax(65px,auto);align-items:center;gap:9px;padding:7px 0;border-bottom:1px solid var(--border);font-variant-numeric:tabular-nums}.design .bar{height:10px;display:flex;border-radius:4px;overflow:hidden;background:var(--tint)}.design .bar i{display:block;height:100%}.design .over{color:var(--text);font-weight:700;text-decoration:underline}.design .time-row + .muted{margin-top:8px}
.design .chapter{border-top:1px solid var(--border);scroll-margin:16px}.design .chapter:last-child{border-bottom:1px solid var(--border)}.design summary{cursor:pointer;padding:9px 3px;font-weight:620}.design summary b{color:var(--accent);font-size:12px;margin-left:10px}.design .detail{padding:1px 0 13px}.design table{width:100%;border-collapse:collapse;font-size:13px;font-variant-numeric:tabular-nums}.design .scroll{overflow:auto;margin:9px 0 11px;border-top:1px solid var(--border);border-bottom:1px solid var(--border)}.design td,.design th{padding:8px 10px;text-align:left;border-bottom:1px solid var(--border);vertical-align:top}.design th{background:var(--panel);white-space:nowrap;color:var(--secondary);font-size:12px}.design td:first-child,.design td:nth-child(2){min-width:110px}.design tr:last-child td{border-bottom:0}
.design .ladder{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:14px}.design .ladder article{padding-top:8px;border-top:2px solid var(--border)}.design .ladder .power{color:var(--secondary);font-size:13px}.design .ladder a{font-size:12px}
.design .cycle{display:flex;align-items:center;flex-wrap:wrap;gap:7px;margin:10px 0 14px}.design .cycle b{padding:4px 8px;border:1px solid var(--border);border-radius:5px}.design .cycle span{color:var(--accent)}.design .flow-grid{display:grid;gap:4px}.design .flow-grid div{display:grid;grid-template-columns:1fr .95fr 1fr;gap:6px;align-items:center;padding:8px 9px;background:var(--panel)}.design .flow-grid span{color:var(--accent);font-size:12px}.design .flow{padding:10px;background:var(--panel)}.design .formulas{margin:0;display:grid;grid-template-columns:minmax(105px,.48fr) 2fr;gap:10px}.design .formulas dt{font-weight:660}.design .formulas dd{margin:0;color:var(--secondary)}
@media(max-width:520px){.design .time-row{font-size:12px;gap:5px;grid-template-columns:1.6fr .7fr auto}.design .time-row small{grid-column:1 / -1}.design .formulas{grid-template-columns:1fr}.design .formulas dd{margin-bottom:8px}}
`;
const view = readFileSync(new URL('view.mts', import.meta.url), 'utf8');
const choices = ['节奏推演','目录','依赖与公式'];
const categories = ['直接购买','能力研究','进化'];
const shell = `<header><div class="eyebrow">第一轮设计 · v${data.version}</div><h1>AI 模型公司｜系统设计与经济推演</h1></header>
<nav aria-label="设计页签">${choices.map(key => '<button type="button" data-view="' + key + '" aria-pressed="' + (key === choices[0]) + '">' + key + '</button>').join('')}</nav>`;
const select = (id, label, rows) => '<label data-filter="' + id + '">' + label + '<select aria-label="' + label + '" name="' + id + '">'
  + rows.map(({id, name}) => '<option value="' + id + '">' + name + '</option>').join('') + '</select></label>';
const filters = '<div class="filters">' + select('route', '路线', data.routes)
  + select('scenario', '操作情景', scenarios)
  + select('level', '模型等级', [{id:'',name:'全部代际'}, ...data.stages])
  + select('category', '类别', [{id:'',name:'全部类别'}, ...categories.map(id => ({id,name:id}))])
  + '<label data-filter="query">检索<input type="search" aria-label="检索" name="query" placeholder="名称、编号、效果、依赖"></label></div>';

const theme = 'body{margin:0;color-scheme:light dark;background:var(--background)}[hidden]{display:none!important}:root{--background:#f7f7f5;--panel:#efefed;--tint:#e6e9e4;--text:#202922;--secondary:#4b584e;--border:#d4dbd4;--accent:#245d44;--link:#245d44;--mid:#71937e;--dim:#aebbb1}@media(prefers-color-scheme:dark){:root{--background:#171a18;--panel:#1f2521;--tint:#26332c;--text:#edf2ec;--secondary:#b2c0b5;--border:#35423a;--accent:#a2dbb6;--link:#a2dbb6;--mid:#638975;--dim:#4a6558}}';
const html = `<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>AI 模型公司｜系统设计与经济推演</title><style>${theme}${css}</style></head>
<body><main class="design">${shell}${filters}<div id="report"></div></main>
<script>${stripTypeScriptTypes(view).replace(/[ \t]+$/gm, '').trimStart()}
const data = ${encoded};
const filters = { view: '节奏推演', route: 'standard', scenario: 'continuous', level: '', category: '', query: '' };
function update() {
  document.querySelectorAll('[data-filter]').forEach(el => {
    const name = el.dataset.filter;
    el.hidden = filters.view === '依赖与公式' || (['category','query'].includes(name) && filters.view !== '目录')
      || (['route','scenario'].includes(name) && filters.view !== '节奏推演');
  });
  document.querySelector('#report').innerHTML = render(data, filters);
}
document.querySelector('nav').addEventListener('click', event => {
  if (!event.target.dataset.view) return;
  filters.view = event.target.dataset.view;
  document.querySelectorAll('[data-view]').forEach(button => button.setAttribute('aria-pressed', String(button.dataset.view === filters.view)));
  update();
});
document.querySelector('.filters').addEventListener('input', event => {
  filters[event.target.name] = event.target.value;
  update();
});
document.querySelector('#report').addEventListener('click', event => {
  const target = event.target.closest('a[href^="#L"]');
  if (!target) return;
  const id = target.hash.slice(1);
  if (filters.level && filters.level !== id) {
    filters.level = id;
    document.querySelector('[name="level"]').value = id;
    update();
  }
  const detail = document.getElementById(id);
  if (detail) detail.open = true;
});
update();
</script></body></html>\n`;
writeFileSync(new URL('review.html', import.meta.url), html);

const canvas = `// 由 design/round-01/build.mjs 生成。
import { useState, useHostTheme, type CSSProperties } from "cursor/canvas";
${view}
const data: ReportData = ${encoded};
const css = ${JSON.stringify(css)};
const choices = ${JSON.stringify(choices)};
const categories = ${JSON.stringify(categories)};

export default function DesignReview() {
  const theme = useHostTheme();
  const [filters, setFilters] = useState<Filters>({view:'节奏推演',route:'standard',scenario:'continuous',level:'',category:'',query:''});
  const set = (key: keyof Filters, value: string) => setFilters(current => ({...current, [key]:value}));
  const colors = {
    "--background": theme.bg.editor, "--panel": theme.bg.elevated, "--tint": theme.fill.tertiary,
    "--text": theme.text.primary, "--secondary": theme.text.secondary,
    "--border": theme.stroke.secondary, "--accent": theme.accent.primary, "--link": theme.text.link,
    "--mid": theme.chart.sequence[1], "--dim": theme.fill.secondary,
  } as CSSProperties;
  const select = (key: keyof Filters, label: string, items: Named[]) =>
    <label>{label}<select aria-label={label} value={filters[key]} onChange={e => set(key,e.target.value)}>
      {items.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}
    </select></label>;
  const progress = filters.view === '节奏推演';
  const directory = filters.view === '目录';
  return <main className="design" style={colors}>
    <style>{css}</style>
    <header><div className="eyebrow">第一轮设计 · v{data.version}</div><h1>AI 模型公司｜系统设计与经济推演</h1></header>
    <nav aria-label="设计页签">{choices.map(choice => <button key={choice} aria-pressed={filters.view === choice}
      onClick={() => set('view',choice)}>{choice}</button>)}</nav>
    {(progress || directory) && <div className="filters">
      {progress && select('route','路线',data.routes)}
      {progress && select('scenario','操作情景',data.scenarios)}
      {select('level','模型等级',[{id:'',name:'全部代际'},...data.stages])}
      {directory && select('category','类别',[{id:'',name:'全部类别'},...categories.map(id => ({id,name:id}))])}
      {directory && <label>检索<input type="search" aria-label="检索" value={filters.query} placeholder="名称、编号、效果、依赖"
        onChange={event => set('query',event.target.value)}/></label>}
    </div>}
    <div onClick={event => {
      const anchor = (event.target as Element).closest<HTMLAnchorElement>('a[href^="#L"]');
      if (!anchor) return;
      const target = event.currentTarget.querySelector<HTMLDetailsElement>(anchor.hash);
      if (target) target.open = true;
      else set('level',anchor.hash.slice(1));
    }} dangerouslySetInnerHTML={{__html:render(data,filters)}}/>
  </main>;
}
`;
const destination = process.argv[2];
if (destination) writeFileSync(destination, canvas);
console.log('已生成离线设计页：' + catalog.length + ' 个目录条目，' + snapshot.runs.length + ' 套情景。');
