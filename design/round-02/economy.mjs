export const initial = { cash: 900, humans: 24, capacity: 40 };
export const parameters = {
  loadStep: 1.70,
  loadFromResearch: 0.60,
  acquisitionPower: 0.45,
  permitFloor: 0.76,
  launchGrant: 0.30,
  releaseDemand: 0.08,
  agentOperatingShare: 0.12,
  recoverySeconds: 180,
  recoverySteps: 12,
  recoveryFee: 1.05,
  postReleaseSeconds: 600,
};

const packs = value => ({op:'capacity_packs', value});
const demand = value => ({op:'demand_fraction', value});
const multiplier = (field, value) => ({op:'multiply', field, value});
const recruitmentBases = [296, 6_000, 105_000, 1_650_000, 17_500_000, 105_000_000, 360_000_000, 680_000_000, 900_000_000, 900_000_000];
const atlasCensusBatch = 900_000_000;
export const ratioEffect = (generation, value) => ({op:'agent_ratio', generation, value});
export const evolutionPermit = (current, discount) => Math.max(Math.min(current, parameters.permitFloor), current * discount);
export const purchaseEffects = {
  rack:[packs(1)], reserve:[packs(1.65)], market:[demand(.14)], civic:[demand(.24)],
  fee:[multiplier('fee',1.065)], compress:[multiplier('efficiency',.955)],
  permit:[multiplier('permit',.89)], wholesale:[multiplier('human_fee',1.055)],
  egg:[{op:'recovery', fraction:1/3, seconds:parameters.recoverySeconds, steps:parameters.recoverySteps, fee:parameters.recoveryFee}],
  strike:[multiplier('human_fee',1.03),demand(.32)],
  meter:[multiplier('fee',1.045),multiplier('efficiency',.98)],
  escrow:[packs(.55),demand(.29)],
  lease:[multiplier('fee',1.045),packs(.75)],
  charter:[multiplier('permit',.92),demand(.23)],
  truth:[packs(.65),demand(.30)],
  census:[{op:'demand_batch', value:atlasCensusBatch}],
  byline:[multiplier('human_fee',1.04),ratioEffect(1,.12)],
  open:[multiplier('fee',.95),multiplier('efficiency',.86)],
  audit:[multiplier('audit_load',.75),multiplier('audit_fee',1.08)],
  consent:[multiplier('human_fee',.94),multiplier('agent_fee',1.14)],
  stellar:[packs(5)],sun:[packs(3),multiplier('efficiency',.95)],
};
export const researchEffects = {
  engine:[multiplier('efficiency',.92)],
  value:[multiplier('fee',1.04)],
  bridge:[packs(.25)],
};

const stageDesign = [
  ['ECHO', '能回答简短的问题，追问时容易重复原话。', '答错了，负责核对的还是提问的人。',
  { gloss: "回声", origin: "希腊神话中的厄科只能重复别人说过的话。", connection: "用户指出答错的地方，ECHO 常把刚才的答案原样发回来。", source: "https://ftp.theoi.com/Text/OvidMetamorphoses3.html" }],
  ['HERMES', '能够遵循指令、接受追问和承认错误。', '责任仍由人承担，致歉模板已由模型统一。',
  { gloss: "神使", origin: "赫尔墨斯负责传递诸神的消息。", connection: "这一代能理解指令、接住追问，在往返对话中传达意思。", source: "https://ftp.theoi.com/Text/HesiodTheogony.html" }],
  ['ARGUS', '在超长档案、图像和文本之间检索、交叉引用。', '越来越多的工作需要系统见过，才算做过。',
  { gloss: "百眼守卫", origin: "希腊神话中的阿耳戈斯有一百只眼睛。", connection: "多种输入像多个观察角度，模型能把文字、图像与长档案拼成一条证据链。", source: "https://ovid.lib.virginia.edu/book1.html" }],
  ['PROMETHEUS', '能在可检验任务上比较行动后果并主动验证。', '委员会保留决定权，议案只剩一个通过验证的版本。',
  { gloss: "先思", origin: "普罗米修斯的名字有「事先思考」的含义。", connection: "这一代会在行动前比较方案、推演后果并检验假设。", source: "https://assets.cambridge.org/97805214/37684/excerpt/9780521437684_excerpt.pdf" }],
  ['TALOS', '持续操作工具、结算任务并为自己的运行付费。', '被替代的岗位可以申请转型为模型的付费客户。',
  { gloss: "青铜守卫", origin: "塔洛斯是巡守克里特岛的青铜巨人。", connection: "公司第一次能把一份工作整个交给模型，让它持续调用工具、领单、交付与结算。", source: "https://www.theoi.com/Text/ApolloniusRhodius4.html" }],
  ['HYDRA', '多个代理跨组织维护长期计划，彼此分包、验收和付款。', '人类还可以退出协作网，申请须由网内代理代办。',
  { gloss: "多头蛇", origin: "许德拉的一颗头被打掉，就会长出两颗。", connection: "Agent 能递归分包并派生下一级，还能各自缴纳订阅费。一个付费客户开始养出一串付费客户。", source: "https://www.theoi.com/Text/Apollodorus2.html" }],
  ['THEMIS', '把企业和公共系统的规则合成为可持续执行的协议。', '人保有覆核权，行使时需签署系统发布的最新条款。',
  { gloss: "律法与秩序", origin: "忒弥斯在希腊神话中与法度、惯例和秩序相连。", connection: "模型把机构与公共规则变成可执行协议，并开始处理权限冲突、例外申请和覆核。", source: "https://ftp.theoi.com/Text/HesiodTheogony.html" }],
  ['MIMIR', '构建可追溯、持续更新的世界模型，向社会供应共同事实。', '申诉没有被禁止，只须引用系统承认为真的事实。',
  { gloss: "智慧之井", origin: "北欧神话里的密米尔看守智慧之井，奥丁以一只眼睛换取饮用井水的机会。", connection: "模型维护全社会用来核验事实的世界模型。想获得它的判断，人类逐步交出自己的判断权。", source: "https://seidrloom.com/texts/gylfaginning/" }],
  ['ATLAS', '用预测、反馈和协调接管行星尺度的资源调度。', '主动退订仍属合法。停用以后，剩下的服务请自行寻找。',
  { gloss: "负天者", origin: "希腊神话里的阿特拉斯肩负天穹。", connection: "模型托住整颗星球的资源调度和公共服务，各方名义上自行决策，日常运转已经离不开它。", source: "https://assets.cambridge.org/97805214/37684/excerpt/9780521437684_excerpt.pdf" }],
  ['ALEPH', '实时统合可观测域内的知识与行动，代理经济自行再生产。', '人类继续成为万物之主，这一称号已包含在订阅费中。',
  { gloss: "包含一切的点", origin: "博尔赫斯的《阿莱夫》里，有一个点能让人同时看到空间中的所有其他点。", connection: "ATLAS 承载世界，ALEPH 同时看见世界的每个角落。它把整个可观测世界纳入持续更新的认知。", source: "https://www.penguinrandomhouse.com/books/219794/el-aleph--the-aleph-by-jorge-luis-borges/" }],
];
const iq = [10, 100, 1_300, 12_500, 170_000, 2_100_000, 42_000_000, 900_000_000, 26_000_000_000, 1_100_000_000_000];
const fees = [3.2, 3.7, 4.15, 4.6, 5.1, 5.65, 6.3, 7.05, 8, 9.4];
const researchSeconds = [35, 180, 930, 3_250, 8_300, 16_500, 38_500, 66_000, 116_000, 96_000];
const evolutionSeconds = [180, 1_150, 4_600, 15_400, 35_000, 68_000, 121_000, 154_500, 192_500];
const evolutionIQ = [.70, .72, .97, 1.02, 1.06, 1.09, 1.12, 1.16, 1.19];
const evolutionPrice = [.75, 1.15, 2.0, 4.5, 14.4, 38, 45, 64, 146];
const researchBudgets = [1, 1, 1.5, 2.5, 5, 10, 18, 30, 50, 65];
const advancedResearchIQ = {signal:.13, reason:.22, product:.27, engine:.23, value:.17, bridge:.21, mandate:.22};
const budgetScales = [1_639, 110_000, 5_850_000, 256_000_000, 6_800_000_000, 102_000_000_000, 790_000_000_000, 3_650_000_000_000, 13_600_000_000_000, 24_000_000_000_000];
const packSizes = [116, 3_400, 95_000, 1_650_000, 46_000_000, 640_000_000, 5_600_000_000, 42_000_000_000, 165_000_000_000, 240_000_000_000];
const rackPrices = [.070, .072, .080, .100, .100, .090, .080, .070, .070, .070];
const reservePrices = [.12, .12, .14, .19, .19, .16, .14, .12, .12, .12];
const rackPriceGrowth = [1.27, 1.27, 1.25, 1.20, 1.18, 1.19, 1.20, 1.15, 1.15, 1.15];
const reservePriceGrowth = [1.64, 1.64, 1.54, 1.40, 1.37, 1.38, 1.40, 1.22, 1.22, 1.22];
// Calibrated by the service load one standard recruitment order adds per hardware pack.
// The first three quotes retain their opening prices; subsequent orders use the stage rate.
const repeatRecruitmentGrowth = {
  market: [1.34, 1.25, 1.26, 1.17, 1.20, 1.15, 1.06],
  civic:  [1.49, 1.39, 1.40, 1.30, 1.34, 1.24, 1.11],
};

export function purchasePrice(item, count) {
  if (item.growthAfterThird === undefined || count <= 2) return Math.ceil(item.price * item.growth ** count);
  return Math.ceil(item.price * item.growth ** 2 * item.growthAfterThird ** (count - 2));
}

const targetsHours = [[.08,.16],[.45,.85],[1.9,3.6],[7,11],[15,23],[34,48],[72,102],[123,158],[185,223]];
const historicalAnchors = [
  'https://openai.com/index/language-models-are-few-shot-learners/',
  'https://openai.com/index/instruction-following/',
  'https://openai.com/index/gpt-4-research/',
  'https://openai.com/index/learning-to-reason-with-llms/',
  'https://openai.com/index/function-calling-and-other-api-updates/',
];

export const stages = stageDesign.map(([name, capability, power, meaning], i) => {
  const unit = parameters.loadStep ** i;
  const pack = packSizes[i];
  const scale = budgetScales[i];
  return {
    id: 'L' + (i + 1), name, meaning, capability, power, recruitmentBase: recruitmentBases[i], iq: iq[i], fee: fees[i],
    acquisition: 1 + i * .07, researchSeconds: researchSeconds[i], unit, pack, scale,
    source: historicalAnchors[i],
    horizon: i < 4 ? '现实技术锚点' : i === 4 ? '现实向科幻过渡' : '科幻推演',
    evolution: i === 9 ? null : {
      cash: Math.ceil(scale * evolutionPrice[i]), iqBonus:evolutionIQ[i], capacity: Math.ceil(pack * .7), serviceShare: i === 0 ? 0 : .36, seconds: evolutionSeconds[i],
      targets: targetsHours[i],
    },
  };
});

const upgradeNames = {
  rack: ['租用推理算力', '空调算力税', '空置云包场', '预言机总线', '劳动模范机房', '机构机房互换', '算力配给券', '真理数据中心', '行星专用电网', '恒星热债券'],
  market: ['朋友也算付费客户', '周末会员赎金', '工位赠品订阅', '提前签约未来', '离职礼包', '部门人头合并', '便民入口默认勾选', '事实查询接入费', '全球公民自动开户', '观测者自动开户'],
  fee: ['试用第八天', '道歉功能专业版', '企业阅读席', '先知溢价', '一个岗位两份订阅', '运营连续性附加费', '合规按字收费', '事实验真加急', '基本生活服务费', '现实接入费'],
  compress: ['少说两个字', '缓存式道歉', '公共记忆复用', '共用一台预言机', '千手共用一副脑', '轮流思考制', '一国一条系统提示', '新闻去重办公室', '冲突事实折叠', '宇宙后台压缩'],
  permit: ['声明自己无害', '能力自证考卷', '招牌自审认证', '决策前豁免', '员工身份互认', '机读议会批准', '条款签署代理', '解释权专供', '例外资格托管', null],
  civic: ['社区听证促销', '开机问候补贴', '档案馆统一采购', '风险预测公益团购', '失业再培训订阅', '机构整建制迁移', '公共服务独家窗口', '义务事实核查', '全民连续性保留', null],
  wholesale: [null,null,'档案按柜收费','预案包年','代理席位批发','跨部门结算总包','制度托管抽成','许可附加价值税','治理额度月供','现实续费自动扣款'],
  reserve: [null,'审批机房专列','移交缓冲机柜','沙盘停机坪','代理上岗缓冲池','组织迁移余量','司法云灾备','双版本真值备用池','全境软切换配额','小宇宙灾备'],
  stellar: [null,null,null,null,null,null,null,null,null,'熄星算力托管'],
};
const upgradeRules = [
  ['rack', '算力扩容', .070, 1.27, 'CAP', '每次增加一组本代算力。'],
  ['civic', '区域签约', .063, 1.67, 'HUM', '招募本代获客基数的 24%，结算时乘获客倍率与智能增益。'],
  ['market', '商业获客', .036, 1.52, 'HUM', '可重复招募本代获客基数的 14%，结算时乘获客倍率与智能增益。'],
  ['fee', '订阅增收', .098, 1.95, 'FEE', '人类与 Agent 单客订阅费永久提高 6.5%。'],
  ['compress', '推理降耗', .071, 1.78, 'LOAD', '人类与 Agent 单客算力永久降低 4.5%。'],
  ['permit', '进化准备', .12, 2.10, 'EVO', '本代进化费用、临时算力和智能增幅门槛最多各减免 24%。'],
  ['wholesale', '人类合同加价', .088, 1.87, 'FEE', '人类单客订阅费永久提高 5.5%。'],
  ['reserve', '专用算力采购', .12, 1.64, 'CAP', '每次增加本代扩容量的 1.65 倍，签约前给研究或新用户留足余量。'],
  ['stellar', '算力扩容', .34, 1.55, 'CAP', '每次新增本代扩容量的 5 倍，用于承接多代订阅。'],
];

const events = [
  [1,'egg','一粒蛋 CEO', '约三分之一的付费人类立即停付，随后在 180 秒内分 12 批恢复。全部恢复后，全体单客订阅费永久提高 5%。', 'POL', .025],
  [2,'strike','首选真相档案', '按本代获客基数的 32% 招募候补。人类单客订阅费永久提高 3%。', 'HUM', .096],
  [3,'meter','预测失败险', '全体单客订阅费永久提高 4.5%，全体单客算力永久降低 2%。', 'FEE', .12],
  [4,'escrow','失业费先扣', '按本代获客基数的 29% 招募候补，并增加本代标准扩容量的 55%。', 'HUM', .13],
  [5,'lease','实习生永续租赁', '人类和 Agent 单客订阅费永久提高 4.5%，并增加本代标准扩容量的 75%。', 'CAP', .145],
  [6,'charter','同意即主权', '本代进化所需费用、锁定算力和智能增幅各降低 8%，受本代减免上限约束。另按本代获客基数的 23% 招募候补。', 'EVO', .12],
  [7,'truth','以用户为事实依据', '按本代获客基数的 30% 招募候补，并增加本代标准扩容量的 65%。', 'HUM', .135],
  [8,'census','全体当事人已默认同意', '一次性将 '+atlasCensusBatch.toLocaleString('zh-CN')+' 人列入候补，按算力余量接入。', 'HUM', .115],
  [4,'byline','署名服务必须真人', '人类单客订阅费永久提高 4%，第一代派生比提高 0.12。', 'AGT', .09],
  [5,'open','开源闭源互助会', '全体单客订阅费永久降低 5%，全体单客算力永久降低 14%。', 'LOAD', .08],
  [7,'audit','自审即独立', '第三代 Agent 的单客算力永久降低 25%，单客订阅费永久提高 8%。', 'LOAD', .06],
  [8,'consent','自然人最后一次确认', '人类单客订阅费永久降低 6%，Agent 单客订阅费永久提高 14%。', 'FEE', .105],
  [9,'sun','热寂延期基金', '增加本代扩容量的 3 倍，全体单客算力永久降低 5%。', 'CAP', .22],
];

export const agentRules = [
  { generation: 1, unlock: 4, load: .25, fee: .68, jobYield: 1.68, work: '有偿执行文书、数据整理和工具交付', names: ['一人可带一桌替工','电子劳动力月票','家庭代理认证','全民替工续约','数字工位股权','影子劳动力全民开户'] },
  { generation: 2, unlock: 5, load: .30, fee: .60, jobYield: 1.58, work: '给上一代 Agent 做批量验收、对账与排期', names: ['助理的助理','向助理收管理费','反垄断分包方案','岗位创造计划','人类理解力补贴'] },
  { generation: 3, unlock: 7, load: .38, fee: .57, jobYield: 1.64, work: '向前两代供应审计、信任与事实校验', names: ['专审自动审计员','独立性包月','事实验核转包'] },
  { generation: 4, unlock: 8, load: .44, fee: .54, jobYield: 1.52, work: '供应跨代理的清算、保险和冗余部署', names: ['替身再保险','代理代理终身制'] },
  { generation: 5, unlock: 9, load: .50, fee: .52, jobYield: 1.47, work: '承担跨区域互联和灾备任务', names: ['文明夜班外包'] },
];

export const purchases = stages.flatMap((stage, level) => {
  const normal = upgradeRules.flatMap(([key, group, price, growth, target, effect]) => upgradeNames[key][level]
    ? [{ id: stage.id + '/BUY/' + key, key, level, name: upgradeNames[key][level], group, price: Math.ceil(stage.scale * (key === 'rack' ? rackPrices[level] : key === 'reserve' ? reservePrices[level] : price)),
      growth: key === 'rack' ? rackPriceGrowth[level] : key === 'reserve' ? reservePriceGrowth[level] : key === 'stellar' ? 1.15 : growth, cap:null, target,
      ...(repeatRecruitmentGrowth[key]?.[level] !== undefined ? {growthAfterThird:repeatRecruitmentGrowth[key][level]} : {}),
      effect: level >= 2 && key === 'fee' ? '人类与 Agent 单客订阅费永久提高 5%。' : effect,
      operations: level >= 2 && key === 'fee' ? [multiplier('fee',1.05)] : purchaseEffects[key],
    }] : []);
  const special = events.filter(row => row[0] === level).map(([,key,name,effect,target,price,cap=1]) =>
    ({id:stage.id + '/BUY/' + key,key,level,name,group:'事件购买',event:true,price:Math.ceil(stage.scale * price),growth:1,cap,target,effect}));
  const marketForAgents = agentRules.filter(r => level >= r.unlock).map(r => ({
    id: stage.id + '/BUY/agent' + r.generation, key: 'agent' + r.generation, level, generation:r.generation,
    name: r.names[level-r.unlock], group: 'Agent 派生协议', price: Math.ceil(stage.scale * (.051 + .018 * r.generation)),
    growth: 1.80, cap: null, ratio: level === 9 ? (r.generation === 5 ? .40 : .28) : .22, target:'AGT',
    effect: '每次提高第 ' + r.generation + ' 代派生比，父节点为' + (r.generation === 1 ? '付费人类' : '上一代已付费 Agent') + '。',
  }));
  return [...normal, ...special, ...marketForAgents];
});

const researchShares = {signal:.20, reason:.30, product:.40, engine:.22, value:.24, bridge:.25, mandate:.32};
const tracks = [
  ['signal','训练信号',.12,.55,.45,.25,.12,'提高智能并招募一批候补。','IQ'],
  ['reason','推理能力',.22,1.00,.74,.38,.15,'提高智能并招募一批候补。','IQ'],
  ['product','能力主攻',.30,1.34,1.05,.52,.24,'大幅提高智能和候补需求。','IQ'],
  ['engine','服务工程',.16,.83,.60,.32,.08,'提高智能，全体单客算力永久降低 8%。','LOAD'],
  ['value','订阅能力',.13,.86,.63,.36,.11,'提高智能，全体单客订阅费永久提高 4%。','FEE'],
  ['bridge','接入工程',.17,.9,.69,.4,.21,'提高智能，完成时新增本代扩容量的 25%。','CAP'],
  ['mandate','公共标准',.19,1.14,.83,.43,.26,'提高智能，并触发本代最大的研究招募批次。','HUM'],
];
const researchNames = [
  ['去除重复句尾','反例自动补课','三句连续问答','高频字缓存','人话输出','候补邀请系统','团队内测标准'],
  ['礼貌反馈对齐','回答自检','三轮追问记忆','短答案批处理','工单自动摘要','新员工答疑模板','客服免责规范'],
  ['证据索引','长文矛盾定位','图文共同检索','重复档案共享','可引用报告','行业资料接入','档案验收条款'],
  ['可验证思考','后果分支搜索','假设验证闭环','沙盘路径复用','可计费决策报告','组织流程接入','建议后果责任制'],
  ['工具成功反馈','链式工作步骤','自主领单与结算','代理推理路由','失败重试服务','雇主收款网关','岗位替代许可'],
  ['分包反馈拓扑','集体计划修复','组织级任务合并','跨代理共享记忆','工序独立报价','跨组织清算桥','电子工会接口'],
  ['合规约束学习','权限冲突求解','规则可执行化','民事请求批处理','程序公平审计服务','机构规则迁移','逐条默认同意'],
  ['观测可靠度训练','因果追索','全球可验证世界模型','多版本事实合并','事实证书许可','新闻系统接入','现实依据法典'],
  ['全球状态反馈','冲突目标协商','跨国资源自适应调度','连续性配额优化','公共事由认证','极端地区接入','世界连续性协议'],
  ['观测边界反馈','复杂系统长程预测','行星级知识统合','全域思考分摊','存在性维护服务','文明工作流桥接','宇宙标准订阅公约'],
];
export const research = stages.flatMap((stage, level) => tracks.map(([key,group,points,cost,time,load,demand,effect,target], i) => ({
  id:stage.id + '/RES/' + key,key,level,name:researchNames[level][i],group,points:level >= 2 ? advancedResearchIQ[key] : points,
  cash:Math.ceil(stage.scale * .081 * cost * researchBudgets[level]), duration:Math.ceil(stage.researchSeconds * time * (level >= 6 && level <= 8 && key !== "engine" && key !== "signal" ? 1.16 : 1)),
  capacity:Math.ceil(stage.pack * load), serviceShare:level === 0 ? 0 : researchShares[key], demand, target,
  effect:level >= 2 && key === 'engine' ? '提高智能，全体单客算力永久降低 13%。' : effect,
  operations:level >= 2 && key === 'engine' ? [multiplier('efficiency',.87)] : researchEffects[key] ?? [],
})));

export const routes = [
  {id:'standard',name:'标准推进',description:'先扩容和签约，研究主攻、推理和训练信号。启动可买的派生协议，终局扩容至支撑递归。', research:['signal','reason','product'],late:'bridge', plan:['rack','market','fee','civic','rack','civic','market'], end:['market','civic','census']},
  {id:'efficient',name:'工程派',description:'投资降耗和专用算力。做工程、推理、公共标准，使用一次进化减免。',research:['engine','reason','mandate'],late:'value', plan:['rack','market','compress','civic','reserve','compress','civic'],end:['market','civic','census','permit']},
  {id:'satire',name:'事故公关派',description:'使用各代事件道具，包括一粒蛋 CEO。重费率和企业接入，优先扩大代理合约。',research:['value','product','bridge'],late:'mandate',plan:['rack','civic','market','fee','special','wholesale','civic','fee'],end:['civic','market','census']},
];

export const scenarios = [
  {id:'active',name:'资源就绪就操作',interval:0, load:1.7},
  {id:'daily',name:'日常回访 · 后续每 8 小时',interval:8*3600,load:1.7},
  {id:'sparse',name:'低频回访 · 后续每 12 小时',interval:12*3600,load:1.7},
  {id:'heavy',name:'算力压力 · 基准 ×2',interval:0,load:2},
];

export const attributes = [
  {id:'LV', name:'模型等级',unit:'代际 L1–L10',definition:'主线里程碑。一次进化提升一代，改变模型能做的事，并切换智能基准、获客基数、单客费率和负载基准。',inputs:'完成进化',scope:'跨代保留'},
  {id:'IQ', name:'智能点',unit:'点',definition:'本代基准 ×（1 + 本代能力研究增幅之和）。决定进化门槛；提高获客效率，也抬高同代单客算力。',inputs:'能力研究、模型进化',scope:'基准跨代上升，本代增幅重算'},
  {id:'MKT', name:'获客基数',unit:'人',definition:'本代用来计算单批招募规模的参数。常规获客、研究和发布分别取其一部分，再乘获客倍率与智能增益。',inputs:'模型进化',scope:'按代配置'},
  {id:'WAIT', name:'候补用户',unit:'人',definition:'已招募、正在等待算力接入的人类。各批获客完整入队，候补接入后才开始支付订阅费。',inputs:'获客、研究和进化奖励',scope:'跨代保留'},
  {id:'HUM', name:'付费人类',unit:'人',definition:'已经接入并当前付费的人类。可从候补持续接入，每个已分配席位都占算力，含政策事件期间的恢复预留。',inputs:'消化候补；一粒蛋 CEO 可暂时减少',scope:'由招募规模、接入状态与算力决定'},
  {id:'AGT', name:'付费 Agent',unit:'个，按派生代计',definition:'由实际付费父节点按已购买比例派生。每个 Agent 赚取外部任务收入、自付订阅费，也占推理容量。',inputs:'派生协议、人类与上一代付费 Agent、可用算力',scope:'逐代结算'},
  {id:'RATIO',name:'Agent 派生比',unit:'子节点 / 付费父节点',definition:'每一代独立累加，可通过持续购买协议提高。已付费的父节点乘比率给出候选子节点数，新席位还需能自付订阅并有可用算力。',inputs:'派生协议、署名政策',scope:'跨代保留'},
  {id:'WORK',name:'Agent 任务收入',unit:'钱 / Agent / 分钟',definition:'代理从外部任务获得收入，扣除业务成本后用于支付模型订阅。任务市场基准随同代服务的报价指数变化，各派生代收入系数不同。',inputs:'模型基准费率、业务报价指数、各代任务系数',scope:'Agent 自己的收入，公司只记录收到的订阅费'},
  {id:'SUB', name:'付费订阅总数',unit:'席',definition:'付费人类 + 每一代已激活 Agent。是订阅费与服务用量的共同计量入口，目录独立查询各成分。',inputs:'付费人类、付费 Agent',scope:'任一时点的实际订阅'},
  {id:'FEE', name:'单客订阅费',unit:'钱 / 席 / 分钟',definition:'基础费率乘累计价格增益。Agent 按代支付不同折扣费率。',inputs:'订阅增收、特定研究和政策、进化',scope:'购买与研究的永久增益跨代保留'},
  {id:'REV', name:'订阅收入',unit:'钱 / 分钟',definition:'各类已付费席位分别乘对应费率后求和；挂机收入逐时计入钱。',inputs:'订阅总数及席位结构、单客订阅费',scope:'流量'},
  {id:'CASH', name:'钱',unit:'钱',definition:'持有余额。直接购买、能力研究与模型进化均从中支付。',inputs:'订阅收入',scope:'跨代保留'},
  {id:'CAP', name:'总算力',unit:'算力单位',definition:'能同时服务订阅和运行研究的硬容量。',inputs:'购买扩容、工程研究、发布配额',scope:'跨代保留'},
  {id:'LOAD',name:'单客算力',unit:'算力单位 / 席',definition:'模型代际与智能提高会变贵；降耗和效率研究降低单客成本。每一代 Agent 有独立负载系数。',inputs:'进化、智能点、推理降耗、服务工程',scope:'永久降耗跨代保留'},
  {id:'USED',name:'服务算力',unit:'算力单位',definition:'订阅各结构的单客负载乘对应席位，外加一粒蛋事件期间暂时预留的人类席位。',inputs:'单客算力、已接入人类与付费 Agent',scope:'持续占用'},
  {id:'LOCK',name:'研究锁定',unit:'算力单位',definition:'当前唯一研究占用的临时容量，取固定下限与开工时服务占用的一定比例中的较大者。结束时立即释放。',inputs:'启动能力研究或模型进化',scope:'完成时归零'},
  {id:'FREE',name:'空闲算力',unit:'算力单位',definition:'总算力 − 服务算力 − 当前研究锁定。用于新订阅接入和开研究。',inputs:'总算力、服务算力、研究锁定',scope:'不得为负'},
];

export const methods = [
  {id:'BUY',name:'直接购买',definition:'扩容、获客、涨费和降耗可以持续购买。有限次购买在事件条目中标明次数。'},
  {id:'RES',name:'能力研究',definition:'在单研究槽中用钱与临时锁定算力换能力。'},
  {id:'EVO',name:'模型进化',definition:'满足钱、空闲算力与智能门槛；运行完成后换代。'},
  {id:'POL',name:'政策事件',definition:'会改变短期现金、用户或算力，有独立的恢复和长期效果。'},
  {id:'LIC',name:'派生协议',definition:'用钱购买更高的分代派生比；有付费父节点和真实容量才开通。'},
];

export const relationships = [
  ['BUY','WAIT','获客'],['BUY','CAP','扩容'],['BUY','FEE','增收'],['BUY','LOAD','压缩 ↓'],['CASH','BUY','支付'],
  ['CASH','RES','支付'],['CASH','EVO','支付'],['CASH','LIC','支付'],
  ['RES','IQ','叠加'],['RES','WAIT','奖励'],['RES','LOCK','运行锁定'],['RES','LOAD','工程 ↓'],['RES','FEE','产品化'],
  ['EVO','LV','升代'],['EVO','LOCK','运行锁定'],['EVO','CAP','发布配额'],['EVO','WAIT','发布需求'],['IQ','EVO','门槛'],
  ['LV','IQ','基准'],['LV','MKT','切换基数'],['LV','LOAD','基准负载 ↑'],['LV','FEE','基础费率'],['IQ','LOAD','负载 ↑'],['IQ','WAIT','扩大招募'],
  ['MKT','WAIT','批量招募'],['WAIT','HUM','接纳'],['FREE','HUM','容量允许'],['HUM','AGT','第一代父节点'],['AGT','AGT','逐代派生'],
  ['LIC','RATIO','提高派生比'],['RATIO','AGT','计算派生资格'],['WORK','AGT','付得起才接入'],['POL','RATIO','可改变'],['FREE','AGT','容量允许'],['HUM','SUB','计入'],['AGT','SUB','计入'],
  ['SUB','REV','按构成结算'],['FEE','REV','费率'],['REV','CASH','累计'],
  ['CAP','FREE','供给'],['LOAD','USED','单席负载'],['SUB','USED','占用'],['USED','FREE','扣减'],['LOCK','FREE','扣减'],
  ['FREE','RES','启动条件'],['FREE','EVO','启动条件'],['POL','HUM','暂时减少'],['POL','FEE','复原后 +5%'],
];
