type Named = {id:string;name:string};
type NodeInfo = Named & {unit?:string;definition:string;inputs?:string;scope?:string};
type Stage = Named & {meaning:{gloss:string;origin:string;connection:string;source:string};recruitmentBase:number;iq:number;fee:number;unit:number;pack:number;acquisition:number;capability:string;power:string;horizon:string;source?:string;
  evolution:{cash:number;capacity:number;seconds:number;iqBonus:number;targets:number[]}|null};
type Directory = Named & {level:number;kind:string;group:string;effect:string;values:string;targets:string[]};
type Shot = {time:number;cash:number;humans:number;humanSeats:number;pending:number;agents:number[];potential:number[];ratios:number[];work:{earnings:number;operating:number;subscription:number;retained:number}[];total:number;revenue:number;iq:number;fee:number;capacity:number;occupied:number;locked:number;free:number;unit:number};
type Phase = {level:number;entry:Shot;launch:Shot;before:Shot;after:Shot;followup:Shot & {name:string};first:number;last:number;cashWait:number;returnWait:number;research:number;
  gate:{cash:number;capacity:number;iq:number;duration:number}};
type EventRow = [name:string,kind:string,time:number,humans:number,agents:number,revenue:number,cash:number,free:number,unit:number];
type Run = {route:string;scenario:string;chapters:Phase[];ending:Shot;endgame:Shot;events:EventRow[];tail:{first:number}};
type Agent = {generation:number;unlock:number;load:number;fee:number;jobYield:number;work:string};
type DesignStep = {
  level:string;status:string;action:string;unlock:string;current?:string;
  research:[id:string,role:string][];purchases:[id:string,role:string][];
  feedback:string;inherits:string;
};
type Continuity = {
  title:string;setup:string;steps:{level:string;question:string;action:string;result:string}[];
};
type GameRules = {ruleset:string;initial:{cash:number;humans:number;capacity:number};tuning:Record<string,number>;
  recovery:{fraction:number;seconds:number;steps:number;fee:number}};
type LiveGame = {model:string;stage:string;playtest:boolean;speed:number;cash:number;revenue:number;iq:number;humans:number;pending:number;subscribers:number;
  capacity:number;used:number;locked:number;free:number;paused:boolean;activity:string;remaining:number};
type ReviewStatus = {phase:'checking'|'ready'|'error';revision:string;message:string;session:LiveGame|null;sessionMessage:string};
type Report = {game:GameRules;stages:Stage[];directory:Directory[];attributes:NodeInfo[];methods:NodeInfo[];relationships:[string,string,string][];
  agentRules:Agent[];runs:Run[];routes:(Named & {description:string})[];scenarios:(Named & {interval:number;load:number})[];parameters:Record<string,number>;progressionDesign:DesignStep[];continuityCase:Continuity};

const esc = (value:string) => value.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const num = (value:number, decimals=0) => new Intl.NumberFormat('zh-CN',{maximumFractionDigits:decimals}).format(value);
const compact = (value:number) => {
  for(const [ratio,label] of [[1e12,'万亿'],[1e8,'亿'],[1e4,'万']] as const) if(Math.abs(value)>=ratio) return num(value/ratio,2)+' '+label;
  return num(value,2);
};
const timeText = (value:number) => {
  let left=Math.round(value); const parts=[];
  for(const [size,name] of [[86400,'天'],[3600,'小时'],[60,'分'],[1,'秒']] as const) {
    if(left>=size){parts.push(Math.floor(left/size)+name);left%=size;}
  }
  return parts.slice(0,2).join(' ')||'0 秒';
};
const seats = (s:Shot) => s.total-s.humans;
const tabNames = ['系统画布','进化推演','购买与研究','结算规则','进化玩法','游戏现状'];
const lenses = ['核心经济','算力约束','Agent 派生','全部关系'];
const layout:Record<string,[number,number]> = {
  BUY:[104,112],RES:[104,245],EVO:[104,378],POL:[104,511],LIC:[104,644],
  LV:[344,109],IQ:[344,250],MKT:[344,384],FEE:[344,520],CAP:[344,653],
  WAIT:[628,115],HUM:[628,285],AGT:[628,461],LOAD:[628,646],RATIO:[628,546],WORK:[914,335],
  SUB:[914,210],USED:[914,479],LOCK:[914,653],
  REV:[1238,116],CASH:[1238,307],FREE:[1238,609],
};
const nodeW=168, nodeH=62, mapWidth=1360, mapHeight=740;
const featured = new Set([
  'BUY-WAIT','WAIT-HUM','HUM-SUB','SUB-REV','FEE-REV','REV-CASH','CASH-BUY','RES-IQ','IQ-WAIT','EVO-LV','LV-MKT','MKT-WAIT',
  'BUY-CAP','CAP-FREE','LOAD-USED','USED-FREE','LOCK-FREE','RES-LOCK','FREE-RES','HUM-AGT','AGT-AGT','LIC-RATIO','RATIO-AGT','WORK-AGT','AGT-SUB','FREE-AGT',
]);
const economic = new Set(['BUY','WAIT','HUM','SUB','REV','CASH','FEE','RES','IQ','EVO','LV','MKT']);
const capacity = new Set(['CAP','FREE','USED','LOCK','LOAD','RES','EVO','BUY','HUM','SUB','AGT']);
const agents = new Set(['HUM','AGT','LIC','RATIO','WORK','SUB','REV','FREE','CAP','LOAD','CASH','FEE']);
function formulas({initial,tuning,recovery}:GameRules) {
  return [
    ['LV / IQ · 等级与智能','智能 = 本代基准 ×（1 + 本代已研项目增幅之和）。各代基础进化门槛见目录。进化准备可降低智能增幅门槛、资金和临时算力。'],
    ['MKT / WAIT · 招募与接入',`单批招募量 = ⌊本代获客基数 × 项目比例 × 本代获客倍率 × (智能 ÷ 智能基准)^${tuning.acquisition_power}⌋。各批完整追加到候补。商业获客可重复购买，ATLAS 的「全体当事人已默认同意」按固定人数追加。开放接入时，人类优先，其次按 Agent 代际分配。暂停时暂停新增人类和 Agent 席位。`],
    ['AGT / LIC · 自费派生',`A1 的父节点是活跃付费人类，后代父节点是上一代活跃付费 Agent。可派生人数为 ⌊付费父节点数 × 累积派生比⌋，实际接入受剩余算力约束。任务收入和成本均以本代统一费率乘该代费率折扣为基准，分别再乘任务收入系数和 ${num(tuning.agent_operating_share*100,2)}%。任务收入须覆盖任务成本和实际会费。`],
    ['FEE / REV / CASH · 订阅经济',`每分钟收入 = 活跃人类 × 人类费率 + Σ(各代活跃 Agent × 对应费率)。从 ${num(initial.cash)} 钱、${num(initial.humans)} 人、${num(initial.capacity)} 算力开局。现金按经过的时间结算，跨研究完工或政策恢复点分段。第 n 次购买价 = ⌈首购价 × 涨价系数^(n−1)⌉。换代重置购买计数和本代进化减免。`],
    ['BUY / POL · 购买次数',`扩容、获客、订阅加价、降耗和派生协议可持续购买。进化准备达到本代 ${num((1-tuning.permit_floor)*100,2)}% 减免后停售。限次事件的次数见目录。`],
    ['CAP / LOAD / FREE · 算力',`人类单席算力 = ${tuning.load_step}^(代际−1) × (1 + ${tuning.research_load} × 本代研究增幅之和) × 累计降耗。服务占用包含全部人类席位（含政策恢复期间预留）和各代 Agent 的负载。空闲 = 总量 − 服务 − 研究锁定。`],
    ['RES / EVO · 启动与换代',`研究和进化共用一个槽位。启动时同时校验运行中占用和完工后的存量负载，开工时恢复接入。研究期间新接入服从两套容量约束。进化启动后暂停购买含本代进化减免的订单。发布释放锁定，赠送新代扩容包的 ${num(tuning.release_capacity*100,2)}%（向上取整），并按新代获客基数的 ${num(tuning.release_demand*100,2)}% 结算一批候补。`],
    ['POL · 一粒蛋 CEO',`购买时暂停当时一部分付费人类的缴费（比例 ${num(recovery.fraction*100,3)}%，向下取整），继续预留算力席位。每 ${num(recovery.seconds/recovery.steps,2)} 秒按线性进度恢复，${num(recovery.seconds)} 秒后完全恢复，全平台订阅产出永久 ×${recovery.fee}。新增客户收取正常订阅费。`],
  ];
}

function table(headers:string[],rows:string[][]) {
  return '<div class="scroll" tabindex="0" aria-label="'+esc(headers[0]+'表格，可横向滚动')+'"><table><thead><tr>'+
    headers.map(x=>'<th scope="col">'+esc(x)+'</th>').join('')+'</tr></thead><tbody>'+
    rows.map(row=>'<tr>'+row.map(x=>'<td>'+esc(x)+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>';
}
function select(label:string,key:string,rows:Named[],current:string) {
  return '<label>'+esc(label)+'<select name="'+key+'" aria-label="'+esc(label)+'">'+rows.map(row=>
    '<option value="'+esc(row.id)+'"'+(row.id===current?' selected':'')+'>'+esc(row.name)+'</option>').join('')+'</select></label>';
}
const named = (names:string[]) => names.map(name=>({id:name,name}));

function pathFor(a:string,b:string) {
  const [ax,ay]=layout[a], [bx,by]=layout[b];
  if(a===b)return {path:'M '+(ax+82)+' '+(ay-12)+' c 92 -59 92 78 0 24',tx:ax+145,ty:ay+4};
  if(a==='CASH' && b==='BUY')return {path:'M 1238 276 V 37 H 104 V 80',tx:690,ty:31};
  const dx=bx-ax,dy=by-ay;
  if(!dx) {
    const sign=Math.sign(dy);
    return {path:'M '+ax+' '+(ay+sign*32)+' V '+(by-sign*34),tx:ax+10,ty:(ay+by)/2-4};
  }
  const sign=Math.sign(dx), start=ax+sign*(nodeW/2), end=bx-sign*(nodeW/2+3), bend=(start+end)/2;
  const lane = Math.abs(dx)>400 ? (a==='BUY'||a==='LIC' ? -35:25) : 0;
  return {path:'M '+start+' '+ay+' C '+bend+' '+(ay+lane)+', '+bend+' '+(by+lane)+', '+end+' '+by,tx:bend,ty:(ay+by)/2+lane/1.3-5};
}

function mapContent(data:Report,lens:number,current:string) {
  const all=[...data.attributes,...data.methods];
  const byId=new Map(all.map(x=>[x.id,x]));
  const scope=[economic,capacity,agents][lens];
  const edges=data.relationships.filter(([a,b])=>current ? a===current||b===current : !scope||
    scope.has(a)&&scope.has(b)&&(lens!==0||featured.has(a+'-'+b)));
  const inFocus=new Set(edges.flatMap(edge=>edge.slice(0,2)));
  const paths=edges.map(([a,b,caption])=>{
    const {path,tx,ty}=pathFor(a,b);
    const cls=a==='FREE'||b==='FREE'||a==='LOCK'||b==='LOCK'?'capacity':a==='BUY'||a==='POL'||a==='LIC'?'purchase':'';
    const labels=current || (!!scope&&featured.has(a+'-'+b));
    return '<path class="edge '+cls+(current?' focus':'')+'" d="'+path+'" marker-end="url(#arrow-'+(cls||'main')+')"><title>'+
      esc(byId.get(a)!.name+' → '+byId.get(b)!.name+'：'+caption)+'</title></path>'+
      (labels?'<text class="edge-label" x="'+tx+'" y="'+ty+'" text-anchor="'+(layout[a][0]===layout[b][0]?'start':'middle')+'">'+esc(caption)+'</text>':'');
  }).join('');
  const nodes=all.map(item=>{
    const [x,y]=layout[item.id];
    const cls=(!item.unit?'method ':item.id==='AGT'||item.id==='RATIO'||item.id==='WORK'||item.id==='FREE'||item.id==='LOCK'?'synthetic ':'')+
      (current===item.id?'active':scope||current?inFocus.has(item.id)?'':'dim':'');
    return '<g class="node '+cls+'" data-node="'+item.id+'" role="button" tabindex="0" aria-label="'+esc(item.name)+'">'+
      '<rect x="'+(x-nodeW/2)+'" y="'+(y-nodeH/2)+'" width="'+nodeW+'" height="'+nodeH+'" rx="8"/>'+
      '<text text-anchor="middle" x="'+x+'" y="'+(y-1)+'">'+esc(item.name)+'</text>'+
      '<text class="unit" text-anchor="middle" x="'+x+'" y="'+(y+19)+'">'+esc(item.unit||'提升手段')+'</text></g>';
  }).join('');
  return paths+nodes;
}

function inspect(data:Report,current:string) {
  const all=[...data.attributes,...data.methods];
  const names=new Map(all.map(x=>[x.id,x.name]));
  const item=all.find(x=>x.id===current);
  if(!item)return '<h3>从一个属性开始</h3><p>点击节点可查看口径、提升手段和受影响的属性。</p><p class="muted">默认视图展示经济主线。可切换算力和 Agent，也可显示全部关系后单独聚焦。</p><button data-node="HUM">查看付费人类</button><button data-node="AGT">查看 Agent 派生</button>';
  const inbound=data.relationships.filter(x=>x[1]===item.id);
  const outbound=data.relationships.filter(x=>x[0]===item.id);
  const rows=(links:[string,string,string][],inward:boolean)=>links.map(x=>'<li><button data-node="'+x[inward?0:1]+'">'+esc(names.get(x[inward?0:1])!)+'</button> '+esc(x[2])+'</li>').join('');
  return '<small>'+esc(item.id+(item.unit?' · '+item.unit:' · 提升手段'))+'</small><h3>'+esc(item.name)+'</h3><p>'+esc(item.definition)+'</p>'+
    (item.inputs?'<p class="edge-note">提升或改变它的手段：'+esc(item.inputs)+'</p>':'')+
    (item.scope?'<p class="edge-note">作用范围：'+esc(item.scope)+'</p>':'')+
    (inbound.length?'<h4>流入</h4><ul>'+rows(inbound,true)+'</ul>':'')+
    (outbound.length?'<h4>流出</h4><ul>'+rows(outbound,false)+'</ul>':'')+
    (data.directory.some(x=>x.targets.includes(item.id))?'<button data-dir="'+item.id+'">查看对应购买与研究</button>':'')+
    '<button data-node="">取消聚焦</button>';
}

function stat(title:string,value:string,context:string) {
  return '<div class="stat"><small>'+esc(title)+'</small><strong>'+esc(value)+'</strong><small>'+esc(context)+'</small></div>';
}
function currentGame(data:Report) {
  const count=(kind:string)=>data.directory.filter(row=>row.kind===kind).length;
  return '<h2>游戏现状</h2><p class="muted">Godot 主场景「Model or Die」 · '+esc(data.game.ruleset)+'</p>'+
    '<section class="live-panel"><h3>正在运行的游戏</h3><p data-session-message class="muted"></p><div data-session></div></section>'+
    '<section><h3>当前规则目录</h3><div class="stats">'+
    stat('模型',num(data.stages.length),'从 ECHO 至 ALEPH')+
    stat('购买',num(data.directory.length-count('能力研究')-count('进化')),'含派生协议和政策')+
    stat('研究',num(count('能力研究')),'和进化共用一个槽位')+
    stat('进化',num(count('进化')),'终代可继续经营')+'</div></section>'+
    '<section><h3>游戏内入口</h3><ul>'+
    '<li>采购单和研究单可滚动。场景内的研究和进化按钮显示可用性与进度。</li>'+
    '<li>接入开关可暂停新用户接入。左上模型菜单提供模型说明、付费 Agent 明细和重开。</li>'+
    '<li>采购单下方可进入独立存档的「试玩测试」，切换倍速并载入各代的「刚发布」或「扩张后」预设。</li>'+
    '<li>L1–L7 使用可旋转工场，L8–L10 使用各自的后期场景。</li></ul>'+
    '<button data-tab="4">查看各代已实现玩法与提案</button></section>';
}
function drawSession(root:HTMLElement,status:ReviewStatus|null,online:boolean) {
  const message=root.querySelector<HTMLElement>('[data-session-message]');
  if(!message)return;
  message.textContent=status?.sessionMessage || (online?'正在读取游戏运行状态…':'在本地评审服务中打开可查看运行快照。');
  const session=status?.session;
  root.querySelector<HTMLElement>('[data-session]')!.innerHTML=session ? '<p><b>'+esc(session.stage+' '+session.model)+'</b> · '+
    (session.playtest?'试玩测试 · ×'+num(session.speed):'正常玩法')+' · '+(session.paused?'暂停新接入':'接入开启')+'</p>'+
    '<div class="stats">'+stat('余额',num(session.cash,1),num(session.revenue,1)+' 钱 / 分')+
    stat('付费订阅',num(session.subscribers),num(session.humans)+' 人类 · '+num(session.subscribers-session.humans)+' Agent')+
    stat('候补',num(session.pending),'等待接入的人类')+
    stat('总算力',num(session.capacity,2),'空闲 '+num(session.free,2)+' · 服务 '+num(session.used,2)+' · 研究 '+num(session.locked,2))+'</div>'+
    '<p>智能 '+num(session.iq,2)+' · '+(session.activity?esc(session.activity)+' · 剩余 '+timeText(session.remaining):'研究槽空闲')+'</p>' : '';
}
function progression(data:Report,run:Run) {
  const {ending,endgame,chapters,events}=run;
  const route=data.routes.find(x=>x.id===run.route)!, scenario=data.scenarios.find(x=>x.id===run.scenario)!;
  const formatShot=(label:string,s:Shot)=>[label,timeText(s.time),num(s.humans),num(seats(s)),num(s.total),num(s.revenue,1),num(s.iq,1),num(s.cash),num(s.capacity,1),num(s.occupied,1),num(s.locked),num(s.free,1),num(s.unit,3)];
  const stats='<div class="stats">'+stat('首次部署 '+data.stages.at(-1)!.name,timeText(ending.time),'从开局累计的现实经过时间')+
    stat('付费人类',compact(ending.humans),'L10 发布时点')+
    stat('发布时付费订阅',compact(ending.total),compact(seats(ending))+' 付费 Agent')+
    stat('递归扩容后付费订阅',compact(endgame.total),timeText(endgame.time)+' 时点 · 非上限')+'</div>';
  const max=Math.max(...chapters.map(x=>x.after.time-x.entry.time));
  const elapsed=chapters.map(x=>{
    const stage=data.stages[x.level],next=data.stages[x.level+1],span=x.after.time-x.entry.time;
    const bar=(seconds:number,cls:string)=>'<i class="'+cls+'" style="width:'+(seconds/max*100)+'%" title="'+timeText(seconds)+'"></i>';
    return '<div class="time-row"><button data-phase="'+stage.id+'">'+stage.name+' → '+next.name+'</button><div class="time-bar" aria-label="攒钱 '+timeText(x.cashWait)+'，研究 '+timeText(x.research)+'，回访 '+timeText(x.returnWait)+'">'+
      bar(x.cashWait,'cash')+bar(x.research,'research')+bar(x.returnWait,'return')+'</div><b>'+timeText(span)+'</b></div>';
  }).join('');
  const populations=[{label:'开局',shot:chapters[0].entry},...chapters.map(x=>({label:data.stages[x.level+1].name,shot:x.after})),{label:'递归扩容样本',shot:endgame}];
  const popRows=populations.map(({label,shot})=>{
    const magnitude=Math.log10(shot.total)/Math.log10(endgame.total)*100;
    const percent=shot.humans/shot.total;
    return '<div class="pop-row"><span>'+label+'</span><div class="pop-bar" aria-label="人类 '+num(shot.humans)+'，Agent '+num(seats(shot))+'"><i class="human" style="width:'+magnitude*percent+'%"></i><i class="agent" style="width:'+magnitude*(1-percent)+'%"></i></div><b>'+compact(shot.total)+'</b></div>';
  }).join('');
  const phases=chapters.map(x=>{
    const a=data.stages[x.level],b=data.stages[x.level+1],m=x.after.revenue/x.before.revenue;
    const [lo,hi]=a.evolution!.targets;
    return '<details class="phase" id="phase-'+a.id+'"'+(x.level===0?' open':'')+'><summary>'+a.id+' '+a.name+' → '+b.name+
      ' <span>即时收入 ×'+num(m,2)+' · 时长 '+timeText(x.after.time-x.entry.time)+'</span></summary>'+
      '<p><b>'+esc(b.name+' · '+b.meaning.gloss)+'</b>。'+esc(b.meaning.connection)+'</p><p>'+esc(b.capability)+' '+esc(b.power)+'</p><p class="muted">连续操作目标 '+timeText(lo*3600)+'–'+timeText(hi*3600)+
      '。本次门槛：'+num(x.gate.cash)+' 钱，'+num(x.gate.capacity)+' 研究算力，'+num(x.gate.iq,2)+' 智能，训练 '+timeText(x.gate.duration)+'。</p>'+
      table(['采样点','累计时间','付费人类','付费 Agent','订阅合计','钱 / 分','智能点','持有钱','总算力','服务占用','研究锁定','空闲算力','单客算力'],[
        formatShot('进入本代',x.entry),formatShot('进化启动 · 扣款后',x.launch),formatShot('发布前一刻',x.before),formatShot('发布即刻',x.after),formatShot('发布后 +10 分钟',x.followup)])+
      '<p class="muted">发布后快照沿所选路线继续；最后事件为「'+esc(x.followup.name)+'」。</p>'+
      '<details><summary>展开逐笔记录 · '+(x.last-x.first)+' 个事件</summary>'+
      table(['动作','累计时间','付费人类','付费 Agent','钱 / 分','持有钱','空闲算力'],events.slice(x.first,x.last).map(e=>[e[0],timeText(e[2]),num(e[3]),num(e[4]),num(e[5],1),num(e[6]),num(e[7],1)]))+'</details></details>';
  }).join('');
  const lineages=data.agentRules.map((r,i)=>['A'+r.generation,i?'A'+i:'付费人类',num(endgame.ratios[i],2),num(ending.agents[i]),num(endgame.agents[i]),num(endgame.potential[i]),num(endgame.work[i].earnings,2),num(endgame.work[i].operating,2),num(endgame.work[i].subscription,2),num(endgame.work[i].retained,2),r.work]);
  const minRelease=Math.min(...chapters.map(x=>x.after.revenue/x.before.revenue));
  return '<p class="muted">计划路线推演。'+esc(route.description)+' '+(scenario.interval?'早期逐级拉长回访，此后每 '+scenario.interval/3600+' 小时操作一次。':'资源就绪即操作。')+
    ' 单客负载代际系数 ×'+scenario.load+'。阶段内筹资、运行研究、等回访的时间分别统计。</p>'+stats+
    '<p class="reading">本情景进化即时收入最小增幅为 <b>×'+num(minRelease,2)+'</b>。'+(scenario.load>data.parameters.loadStep?
      '较重负载会吞掉换代赠送的空间，重点检查高代 Agent 接入与发布后的再投资步骤。':'后期以多项长研究和代理部署推进。优先验收 L8、L9 有无值得布局的间隔。')+'</p>'+
    '<section><h2>九次进化的时间成本</h2><p class="muted">每行自进入本代至发布下一代，条长按现实时间线性比较。棕色＝攒钱，绿色＝运行研究，蓝色＝等待回访。</p><div class="time-chart">'+elapsed+'</div></section>'+
    '<section><h2>付费覆盖与递归增长</h2><p class="muted">逐代发布时点；横向条长为总席位的对数，条内比例为实际人类（绿）与 Agent（蓝）份额。来源为所选推演。</p>'+
    '<div class="pop-axis">'+popRows+'</div><h3>终局派生链</h3>'+table(['代际','付费父节点','已购派生比','L10 发布时','递归扩容后','不限算力时的规模','任务收入 / 分','任务成本 / 分','订阅支出 / 分','自付后留存 / 分','外部收入来源'],lineages)+
    '<details><summary>展开终局扩容与新增协议</summary>'+
    table(['动作','累计时间','付费人类','付费 Agent','钱 / 分','持有钱','空闲算力'],events.slice(run.tail.first).map(e=>[e[0],timeText(e[2]),num(e[3]),num(e[4]),num(e[5],1),num(e[6]),num(e[7],1)]))+'</details></section>'+
    '<section><h2>进化前后的数值对比</h2>'+phases+'</section>'+
    modelIndex(data);
}

function modelIndex(data:Report) {
  return '<section><h2>十代模型代号与含义</h2><div class="ladder">'+data.stages.map(s=>'<article><small>'+s.id+' · '+s.horizon+ '</small><h3>'+s.name+' · '+esc(s.meaning.gloss)+'</h3><p>'+esc(s.meaning.origin)+'</p><p>'+esc(s.meaning.connection)+'</p><p class="muted">'+s.power+'</p>'+
      '<p><a href="'+esc(s.meaning.source)+'" target="_blank" rel="noreferrer">代号出处</a></p>'+
      (s.source?'<a href="'+esc(s.source)+'" target="_blank" rel="noreferrer">历史技术锚点</a>':'')+'</article>').join('')+'</div></section>';
}

function gameplayProgression(data:Report) {
  const entries=new Map(data.directory.map(entry=>[entry.id,entry]));
  const stages=new Map(data.stages.map(stage=>[stage.id,stage]));
  const example=data.continuityCase;
  const refs=(items:[string,string][])=>'<ul class="linked-items">'+items.map(([id,role])=>
    '<li><button data-entry="'+esc(id)+'">'+esc(entries.get(id)!.name)+'</button><span>'+esc(role)+'</span></li>').join('')+'</ul>';
  const jump=(level:string,title:string)=>'<button data-step="'+esc(level)+'">'+esc(title)+'</button>';
  const route=data.progressionDesign.map(step=>{
    const stage=stages.get(step.level)!;
    return '<li>'+jump(step.level,stage.id+' '+stage.name)+'<small>'+esc(step.action)+'</small></li>';
  }).join('');
  const cards=data.progressionDesign.map((step,i)=>{
    const stage=stages.get(step.level)!;
    const gate=i ? data.directory.find(entry=>entry.id===data.stages[i-1].id+'/EVO/'+stage.id) : undefined;
    return '<article class="play-stage" id="play-'+stage.id+'"><header><div><small>'+stage.id+' · '+step.status+'</small><h3>'+esc(stage.name+' · '+stage.meaning.gloss)+'</h3></div>'+
      (gate?'<button data-entry="'+esc(gate.id)+'">查看进化门槛</button>':'')+'</header>'+
      '<p class="muted">'+esc(stage.meaning.connection)+'</p>'+
      (step.current?'<p class="current-rule"><b>当前游戏</b>　'+esc(step.current)+'</p>':'')+
      '<h4>'+esc(step.action)+'</h4><p>'+esc(step.unlock)+'</p>'+
      '<div class="play-links"><div><h4>用什么研究做成</h4>'+refs(step.research)+'</div><div><h4>玩家买什么</h4>'+refs(step.purchases)+'</div></div>'+
      '<dl class="play-result"><dt>怎么玩出差异</dt><dd>'+esc(step.feedback)+'</dd><dt>给下一代留下什么</dt><dd>'+esc(step.inherits)+'</dd></dl></article>';
  }).join('');
  const late=example.steps.map(step=>'<article><small>'+step.level+' · '+stages.get(step.level)!.name+'</small><h3>'+esc(step.question)+'</h3><p>'+esc(step.action)+
    '</p><p class="muted">'+esc(step.result)+'</p>'+jump(step.level,'查看本代玩法')+'</article>').join('');
  return '<h2>各代玩法与提案</h2><p class="muted">标为「设计提案」的卡片先列出当前游戏行为，下方为待评审交互。关联目录中的价格与研究耗时取自游戏规则数据。</p>'+
    '<ol class="play-route" aria-label="十代玩法跳转">'+route+'</ol>'+
    '<section><h2>'+esc(example.title)+'</h2><p>'+esc(example.setup)+'</p><div class="late-case">'+late+'</div></section>'+
    '<section><h2>十代解锁、研究与购买</h2>'+cards+'</section>';
}

function directory(data:Report,keyword:string,level:string,kind:string,target:string) {
  const terms=keyword.toLowerCase().trim().split(/\s+/).filter(Boolean);
  const rows=data.directory.filter(row=>(!level||data.stages[row.level].id===level)&&(!kind||row.kind===kind)&&(!target||row.targets.includes(target))
    && terms.every(term=>[row.id,row.name,row.kind,row.group,row.effect,row.values,...row.targets].join(' ').toLowerCase().includes(term)));
  const names=new Map([...data.attributes,...data.methods].map(x=>[x.id,x.name]));
  return '<p class="muted" role="status">'+rows.length+' / '+data.directory.length+' 项'+(target?' · 影响 '+esc(names.get(target)!):'')+'</p>'+
    (rows.length?'<div class="directory">'+rows.map(row=>'<article class="card" data-kind="'+row.kind+'"><small>'+esc(row.id)+' · '+row.group+'</small><h3>'+esc(row.name)+'</h3>'+
      '<p>'+esc(row.effect)+'</p><div class="values">'+esc(row.values)+'</div><small>'+row.targets.filter(x=>names.has(x)).map(x=>esc(names.get(x)!)).join(' · ')+'</small></article>').join('')+'</div>':
      '<p>没有符合条件的条目。可放宽筛选或修改关键词。</p>');
}
function rules(data:Report) {
  const policy=data.runs.find(x=>x.route==='satire'&&x.scenario==='active')!.events;
  const at=policy.findIndex(e=>e[0]==='一粒蛋 CEO');
  const samples=[policy[at-1],policy[at],...policy.slice(at+1).filter(e=>e[1]==='policy')];
  return '<h2>公式、边界和事件样本</h2><dl class="rules">'+formulas(data.game).map(([name,body])=>'<dt>'+name+'</dt><dd>'+esc(body)+'</dd>').join('')+'</dl>'+
    '<section><h3>一粒蛋 CEO · 真正减少付费人口的三分钟</h3><p class="muted">取事故公关派连续操作样本。恢复期玩家可以继续买其他项目，因此新招募和加价也会反映在当时收入里。模型只恢复购买时被冻结的那一批人。</p>'+
    table(['事件','累计时间','活跃付费人类','钱 / 分'],samples.map(e=>[e[0],timeText(e[2]),num(e[3]),num(e[5],2)]))+'</section>'+
    '<section><h3>每代基础值</h3>'+table(['代际','智能基准','获客基数（人）','人类基础费 / 分','默认代际负载基准','标准扩容包','获客倍率'],
      data.stages.map(s=>[s.id+' '+s.name,num(s.iq),num(s.recruitmentBase),num(s.fee,2),num(s.unit,3),num(s.pack),num(s.acquisition,2)]))+'</section>'+
    '<section><h3>Agent 合约系数</h3>'+table(['代际','开放代际','人类负载折扣','统一费率折扣','任务收入系数','工作'],
      data.agentRules.map(r=>['A'+r.generation,data.stages[r.unlock].id,num(r.load,2),num(r.fee,2),num(r.jobYield,2),r.work]))+'</section>';
}
function graphShell(data:Report) {
  const marker=(id:string,fill:string)=>'<marker id="arrow-'+id+'" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M 0 0 L 10 5 L 0 10 z" fill="var(--'+fill+')"/></marker>';
  return '<div class="map-title"><div><h2>核心经济循环与算力回路</h2><p class="muted">点选属性查看定义和提升手段。拖动画布移动，使用 + / − 缩放，或在画布上按方向键移动。</p></div></div>'+
    '<div class="map-shell"><div class="map-frame"><div class="map-toolbar"><div>'+lenses.map((label,i)=>'<button data-lens="'+i+'" aria-pressed="'+(i===0)+'">'+label+'</button>').join('')+
    '</div><div><button data-zoom="out" aria-label="缩小画布">−</button><button data-zoom="in" aria-label="放大画布">＋</button><button data-zoom="fit">适应窗口</button></div></div><div class="quick-definition" hidden></div>'+
    '<svg class="map" aria-label="可交互经济依赖图" tabindex="0" viewBox="0 0 '+mapWidth+' '+mapHeight+'"><defs>'+marker('main','accent')+marker('capacity','agent')+marker('purchase','purchase')+
    '<pattern id="design-dots" width="22" height="22" patternUnits="userSpaceOnUse"><circle cx="1" cy="1" r="0.85" fill="var(--line)"/></pattern></defs>'+
    '<rect width="100%" height="100%" fill="url(#design-dots)"/><g class="map-world"></g></svg><div class="legend"><span><i></i>属性</span><span><i class="purchase"></i>提升手段</span><span><i class="agent"></i>派生与算力约束</span><span>箭头指向被影响的属性</span></div></div><aside class="inspect" aria-live="polite"></aside></div>'+
    '<section><h2>核心属性字典</h2><div class="attribute-list">'+data.attributes.map(a=>'<details><summary>'+a.name+' <small>'+a.id+' · '+a.unit+'</small></summary>'+
    '<p>'+a.definition+'</p><p class="muted">改变它的手段：'+a.inputs+'。</p><button data-node="'+a.id+'">在图中聚焦</button></details>').join('')+'</div></section>';
}

function mount(root:HTMLElement,data:Report,liveRevision?:string) {
  const savedTab=liveRevision ? sessionStorage.getItem('review-tab') : null;
  const selectedTab=tabNames.findIndex((_,i)=>String(i)===savedTab);
  const state={tab:selectedTab>=0?selectedTab:liveRevision?5:0,lens:0,current:'',route:'standard',scenario:'daily',query:'',kind:'',target:'',level:'',x:0,y:0,scale:1};
  let status:ReviewStatus|null=null;
  let stopped=false;
  let nextCheck=0;
  const pane=()=>root.querySelector<HTMLElement>('.pane')!;
  const room=()=>root.querySelector<SVGSVGElement>('.map');
  const world=()=>root.querySelector<SVGGElement>('.map-world');
  const nav = () => root.querySelectorAll<HTMLButtonElement>('[data-tab]').forEach((b,i)=>b.setAttribute('aria-pressed',String(i===state.tab)));
  const move=()=>world()?.setAttribute('transform','translate('+state.x+' '+state.y+') scale('+state.scale+')');
  function map(focus=false) {
    const element=world();
    if(!element)return;
    element.innerHTML=mapContent(data,state.lens,state.current);
    move();
    root.querySelector<HTMLElement>('.inspect')!.innerHTML=inspect(data,state.current);
    const definition=root.querySelector<HTMLElement>('.quick-definition')!;
    const item=[...data.attributes,...data.methods].find(x=>x.id===state.current);
    definition.hidden=!item;
    if(item)definition.innerHTML='<b>'+esc(item.name)+'</b>　'+esc(item.definition)+' <button data-inspect>查看详细关系</button>';
    if(focus&&state.current)element.querySelector<SVGElement>('[data-node="'+state.current+'"]')?.focus();
  }
  function drawResults() {
    root.querySelector<HTMLElement>('.results')!.innerHTML=directory(data,state.query,state.level,state.kind,state.target);
  }
  function draw() {
    nav();
    if(state.tab===0) {
      pane().innerHTML=graphShell(data);
      root.querySelectorAll('[data-lens]').forEach((b,i)=>b.setAttribute('aria-pressed',String(i===state.lens)));
      map();
    } else if(state.tab===1) {
      const run=data.runs.find(r=>r.route===state.route&&r.scenario===state.scenario)!;
      pane().innerHTML='<div class="filters">'+select('路线','route',data.routes,state.route)+select('操作情景','scenario',data.scenarios,state.scenario)+'</div>'+
        progression(data,run);
    } else if(state.tab===2) {
      const kinds=['直接购买','政策事件','Agent派生','能力研究','进化'];
      const names=[{id:'',name:'全部属性与手段'},...data.attributes,...data.methods];
      pane().innerHTML='<h2>设计黄页</h2><div class="filters">'+select('模型等级','level',[{id:'',name:'全部代际'},...data.stages],state.level)+
        select('类别','kind',[{id:'',name:'全部类别'},...named(kinds)],state.kind)+select('影响属性或手段','target',names,state.target)+
        '<label>检索<input type="search" name="query" aria-label="检索" value="'+esc(state.query)+'" placeholder="名称、编号、效果"></label></div><div class="results"></div>';
      drawResults();
    } else if(state.tab===4) pane().innerHTML=gameplayProgression(data);
    else if(state.tab===5) {
      pane().innerHTML=currentGame(data);
      drawSession(root,status,!!liveRevision);
    }
    else pane().innerHTML=rules(data);
  }
  root.id='design';
  root.innerHTML='<header><div><h1>Model or Die｜游戏评审</h1>'+
    '<p class="muted" data-review-status role="status">'+(liveRevision?'正在检查同步状态…':'离线评审快照 · '+esc(data.game.ruleset))+'</p></div></header><nav aria-label="设计页签">'+
    tabNames.map((name,i)=>'<button data-tab="'+i+'">'+name+'</button>').join('')+'</nav><div class="pane"></div>';
  draw();
  async function refreshStatus() {
    try {
      const response=await fetch('/review-status.json',{cache:'no-store',signal:AbortSignal.timeout(3000)});
      if(!response.ok)throw new Error('Review service unavailable');
      status=await response.json() as ReviewStatus;
      if(stopped)return;
      if(status.phase==='ready'&&status.revision!==liveRevision) {
        sessionStorage.setItem('review-tab',String(state.tab));
        location.reload();
        return;
      }
    } catch {
      status=null;
    }
    if(stopped)return;
    const ready=status?.phase==='ready';
    const message=root.querySelector<HTMLElement>('[data-review-status]')!;
    const label=ready?'已与 Godot 规则和推演核对 · '+data.game.ruleset:status?.message||'评审服务暂时无法连接，正在重试。';
    if(message.textContent!==label)message.textContent=label;
    pane().hidden=!ready;
    drawSession(root,status,true);
    nextCheck=window.setTimeout(refreshStatus,500);
  }
  if(liveRevision)void refreshStatus();
  function zoom(factor:number,point=[mapWidth/2,mapHeight/2]) {
    const next=Math.min(3.5,Math.max(.62,state.scale*factor)), ratio=next/state.scale;
    state.x=point[0]-(point[0]-state.x)*ratio;state.y=point[1]-(point[1]-state.y)*ratio;state.scale=next;move();
  }
  let drag:null|{pointer:number;x:number;y:number;oldX:number;oldY:number;ratio:number}=null;
  const onClick=(event:MouseEvent)=>{
    const button=(event.target as Element).closest<HTMLElement>('[data-tab],[data-zoom],[data-lens],[data-node],[data-dir],[data-phase],[data-inspect],[data-step],[data-entry]');
    if(!button)return;
    if(button.dataset.tab!==undefined) {state.tab=Number(button.dataset.tab);draw();return;}
    if(button.dataset.zoom) {
      if(button.dataset.zoom==='fit') {state.x=0;state.y=0;state.scale=1;move();}
      else zoom(button.dataset.zoom==='in'?1.25:.8);
      return;
    }
    if(button.dataset.lens!==undefined) {
      state.current='';state.lens=Number(button.dataset.lens);
      root.querySelectorAll('[data-lens]').forEach((b,i)=>b.setAttribute('aria-pressed',String(i===state.lens)));
      map();return;
    }
    if(button.dataset.node!==undefined){state.current=button.dataset.node;map(event.detail===0);return;}
    if(button.dataset.step){
      root.querySelector('#play-'+button.dataset.step)?.scrollIntoView({block:'start'});return;
    }
    if(button.dataset.entry){
      state.tab=2;state.target='';state.level='';state.kind='';state.query=button.dataset.entry;
      draw();pane().scrollIntoView({block:'start'});return;
    }
    if(button.dataset.dir) {state.tab=2;state.target=button.dataset.dir;state.query='';state.level='';state.kind='';draw();return;}
    if(button.hasAttribute('data-inspect')){root.querySelector('.inspect')?.scrollIntoView({block:'nearest'});return;}
    if(button.dataset.phase) {
      const detail=root.querySelector<HTMLDetailsElement>('#phase-'+button.dataset.phase)!;
      detail.open=true;detail.scrollIntoView({block:'nearest'});
    }
  };
  const onInput=(event:Event)=>{
    const target=event.target as HTMLInputElement;
    const field=target.name;
    if(field==='query'||field==='kind'||field==='target'||field==='level'){state[field]=target.value;drawResults();}
    if(field==='route'||field==='scenario'){
      state[field]=target.value;draw();root.querySelector<HTMLSelectElement>('select[name="'+field+'"]')?.focus({preventScroll:true});
    }
  };
  const onDown=(event:PointerEvent)=>{
    const svg=room();
    if(!svg||!svg.contains(event.target as Node)||(event.target as Element).closest('.node')||event.button!==0)return;
    const rect=svg.getBoundingClientRect();
    drag={pointer:event.pointerId,x:event.clientX,y:event.clientY,oldX:state.x,oldY:state.y,ratio:Math.min(rect.width/mapWidth,rect.height/mapHeight)};
    svg.setPointerCapture(event.pointerId);svg.classList.add('dragging');
  };
  const onMove=(event:PointerEvent)=>{
    if(!drag||drag.pointer!==event.pointerId)return;
    state.x=drag.oldX+(event.clientX-drag.x)/drag.ratio;state.y=drag.oldY+(event.clientY-drag.y)/drag.ratio;move();
  };
  const onEnd=()=>{drag=null;room()?.classList.remove('dragging');};
  const onKey=(event:KeyboardEvent)=>{
    const svg=room(),target=event.target as HTMLElement;
    if(!svg||!svg.contains(target))return;
    if(target.dataset.node&&(event.key==='Enter'||event.key===' ')) {
      event.preventDefault();state.current=target.dataset.node;map(true);return;
    }
    const offsets:Record<string,[number,number]>={ArrowLeft:[30,0],ArrowRight:[-30,0],ArrowUp:[0,30],ArrowDown:[0,-30]};
    const offset=offsets[event.key];
    if(offset){event.preventDefault();state.x+=offset[0];state.y+=offset[1];move();}
    if(event.key==='+'||event.key==='='){event.preventDefault();zoom(1.25);}
    if(event.key==='-'){event.preventDefault();zoom(.8);}
  };
  root.addEventListener('click',onClick);
  root.addEventListener('input',onInput);
  root.addEventListener('pointerdown',onDown);
  root.addEventListener('pointermove',onMove);
  root.addEventListener('pointerup',onEnd);
  root.addEventListener('pointercancel',onEnd);
  root.addEventListener('keydown',onKey);
  return ()=>{
    stopped=true;
    window.clearTimeout(nextCheck);
    root.removeEventListener('click',onClick);root.removeEventListener('input',onInput);
    root.removeEventListener('pointerdown',onDown);root.removeEventListener('pointermove',onMove);
    root.removeEventListener('pointerup',onEnd);root.removeEventListener('pointercancel',onEnd);root.removeEventListener('keydown',onKey);
  };
}
