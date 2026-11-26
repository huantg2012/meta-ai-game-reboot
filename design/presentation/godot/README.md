# Model or Die · 十代主画面实机设计

前七代共用一座推理工场。买算力时沿原有轨道填入设备，发布模型时在同一机位给设备换代。L08 从大陆档案井起进入新的观测尺度。十章均有可操作的 Godot 样机和同机位状态图。

**按代检索**　[L1 ECHO](#l01-echo) · [L2 HERMES](#l02-hermes) · [L3 ARGUS](#l03-argus) · [L4 PROMETHEUS](#l04-prometheus) · [L5 TALOS](#l05-talos) · [L6 HYDRA](#l06-hydra) · [L7 THEMIS](#l07-themis) · [L8 MIMIR](#l08-mimir) · [L9 ATLAS](#l09-atlas) · [L10 ALEPH](#l10-aleph)

**L03 最新实机**　[百眼校证所的旋转体素场景及全状态演出](argus/README.md)。下方保留十代二维构型及经济对照，便于比较。

**L01～L07 后续表现方案**　[共用体素工场的设备加码与订户价值表现](../shared-voxel-growth.md)。

十代图版记录拍摄当时的经济快照。当前人类招募和代际数值以[现行结算设计](../../round-02/review.html)为准。

## 早期二维工场图版归档

左后两条算力轨道接到后台推理核心。左前是人类订户与候补通道，中央的两组机客工位在 L05、L06 相继营业。右侧从后到前依次是智能核心、唯一的研究夹具、收银机和敞开的资金托盘。底座、朝向和这些位置从 L01 用到 L07。镜头一次收下整件设施，购买、接入和研究变化都能沿原位置对照。

![L01 到 L07 同一座开放推理工场的实机对照](sheets/01-07-shared-facility.png)

### 五种对象怎样在同一机位增长

- **算力设备。** 总算力决定两条轨道上的机柜数量和末柜的插片密度。实装量按对数压缩，1、10、100、1,000、10,000 点算力示例依次占据 1、2、3、4、5 个槽位，最后一个槽内按比例填充。两条实机轨道各有 7 个位，容量从 ECHO 的 40 点到 THEMIS 的数百亿点仍能用同一镜头观察。薄荷色服务、紫色科研、暗色空闲，在机柜和轨道前沿各有反馈。最后一个已装柜和负载条记录更小的变化，精确算力读顶部。
- **用户群体。** 两排人类端席按实际付费规模亮起，候补在前沿等候。一粒蛋政策的暂时停付席保留终端并封红牌。A1 用双轮工作台，A2 用三足端架，各自有会费票送去收银。人类和机客会随规模合并为代表席，顶部一直保留真实人数。
- **研究设施。** 一座夹具，一次只装一件试件。开工时落下压头，锁定算力占一段紫灯，夹具底座按实际剩余时长走进度。完成后退刀、退回算力，托架留一枚已验收样件。模型发布也在同一夹具上提交原有进化研究。
- **资金储备。** 前排收银机把正在进账的会费票送入右前敞柜。柜内是已累积的现金束。存量越大，托盘层数越多，柜前细槽显示当前数量级的填充。购买或研究扣款时，从托盘抽走一张支出凭据。
- **模型智能。** 研究夹具后方的推理核心以紫色叠片厚度表现当前智能的数量级，旁边小玻璃柱跟踪本代研究相对基础智能的增量。完工后核心留下这次增量，发布后切到新一代的基础智能。两者都是实测智能的图形映射，精确点数仍在底栏。

### 换代时替换部件

七代共用同一批槽位、底座、管路、研究夹具主体和收银流程。机柜复用底盘与安装面，把成本放在面板零件上。ECHO 是三抽屉旧机，HERMES 增加热插拔抽屉，ARGUS 装上外露散热回路，PROMETHEUS 上风冷动力舱，TALOS 带双冷却回路，HYDRA 采用竖列双风扇，THEMIS 再升级为多路冷却总线。研究用的夹具随代际更换压架高度，订户端席从台式端口升级到带扫描头的终端，实际加入的新一代 Agent 各占自己的工作位。

每次正式发布都会保留原机位，在设备位置看见新一代面板和智能核心。更换机柜款式时只需配置抽屉、风扇、冷却管和外壳。新业务的反馈可以接到同一组端席。场景的五个对象按经济快照绘制。当前游戏使用[三维体素工场](../../../game/preview/argus/exchange.gd)。

经营实录每代保留 6 秒。第 2 秒购入本代专项，随后继续真实结算，可比较相同区域里的变化。[42 秒实机录像](shared-facility.webp)

## 怎样读图

- **顶栏看实际经营结果。** 余额是已经收到的钱。订阅收入按每分钟显示。付费人类、付费 Agent 和空闲／总算力分别计量。付款时从付款人附近看回单，扩容看新设备插上，科研看唯一试件被夹住。场景里的代表人物各覆盖一群订户，精确人数见顶栏。
- **右手下单。** 采购单和研究单支持滚轮和拖动滚动条。本代条目后按代际列出尚未解锁的条目，并标明所需模型。价格键显示最新报价，买不起、算力不足或实验席被占时给出原因。场景下缘列出候补原因、下一步可执行操作或刚完成一笔交易的实扣和净增益。
- **进化在底栏开工。** 钱、智能和算力达标后提交进化研究，原代在研究期间继续营业。研发结束才切换模型、解锁下一代内容并重算服务负载。L10 保留研究和采购，继续向五代 Agent 收会费。

十张图版共收录 **83 个唯一状态**。每行按相同动画相位裁取画面，左、右图下的读数来自本次结算。每一章从本代检查点独立重放。在两组对照之间，采样会等待收入、扩容或完成前置研究以满足开工条件。同组前后图可逐笔比较。研究运行图拍于代表课题工期的三分之一，进化运行图拍于进化工期的一半。完整精度及每张图对应的状态见[本次采样数据](samples.json)。

<a id="l01-echo"></a>

## L01 ECHO · 回声

**旧卡槽开工。** 希腊神话中的厄科只能重复旁人的话。工场里的 ECHO 用三抽屉旧机架支撑文字服务，最初营业只占少量插位。左前候补等在橙色通道，右侧试验夹具运行「三句连续问答」。

营业时 **40 人付费、25 人候补、空闲算力为零**。「租用推理算力」花 115，新增 116 算力，25 人同时接入，收入 128 → 208／分。再买「朋友也算付费客户」，实付从 65 到 106。「三句连续问答」锁 61 算力，学成后试验架留下一枚样件，智能从 10 到 13。

![ECHO 的并排实机取景和关键读数](sheets/01-echo.png)

**完整游戏窗口**　[营业](01-echo.png) · [扩容后](01-echo-after.png) · [专项成交前](01-echo-order.png) · [专项成交后](01-echo-trade.png) · [能力研究中](01-echo-lab.png) · [研究完成](01-echo-learned.png) · [进化研究中](01-echo-publish.png) · [新代上线](01-echo-next.png)

**10.8 秒连续实录。** 这一条操作路线先以常速扩容，随后直接开工并切到 ×10，可看到压头退回、样件入架和紫色玻璃柱上升。

![ECHO 从扩容到能力研究完成的连续实录](echo-shift.webp)

<a id="l02-hermes"></a>

## L02 HERMES · 神使

**热插拔接线柜。** HERMES 借神使传递消息的含义。机柜由三抽屉换为四抽屉，更多人类在同排终端听答。「一粒蛋 CEO」让部分已占位终端变成红色，按恢复顺序重新亮起。「三轮追问记忆」完成后，研究架留样，推理核心玻璃柱上升。

**对照「一粒蛋 CEO」的四个时刻。** 政策前有 977 人付费，成交时 325 人暂时停付，实付减至 **652**，服务占用仍是 **1660.9**。到第 90 秒，第六批回归，实付 **814**。第 180 秒全部 977 人恢复付费，原班人马的订阅收入由政策前的 **4048.69** 涨到 **4251.12／分**，这时才兑现永久的 5% 增益。

![HERMES 的并排实机取景和关键读数](sheets/02-hermes.png)

**完整游戏窗口**　[营业](02-hermes.png) · [扩容后](02-hermes-after.png) · [专项成交前](02-hermes-order.png) · [专项成交后](02-hermes-trade.png) · [政策 90 秒](02-hermes-half.png) · [政策 180 秒](02-hermes-recovery.png) · [能力研究中](02-hermes-lab.png) · [研究完成](02-hermes-learned.png) · [进化研究中](02-hermes-publish.png) · [新代上线](02-hermes-next.png)

<a id="l03-argus"></a>

## L03 ARGUS · 百眼守卫

**可抽换算力匣。** ARGUS 的百眼对应图和字。更多算力沿后排和下排轨道插入，灰蓝空槽仍能辨认。「首选真相档案」在收银台留下封签，新增已接入读者亮起终端。「图文共同检索」沿用同一试验夹具，完工在右侧留样。

**对照「首选真相档案」成交前后。** 这笔合同同时带来新客、提高人类费率。付费人类从 **20,950 增至 77,608**，每人每分钟交的订阅费从约 **5.394 涨到 5.610**。接着完成「图文共同检索」，智能从 **1300 到 1690**。完工图里已有 113,045 人付费，另有 **8,282 人候补**，两批人分开计。

![ARGUS 的并排实机取景和关键读数](sheets/03-argus.png)

**完整游戏窗口**　[营业](03-argus.png) · [扩容后](03-argus-after.png) · [专项成交前](03-argus-order.png) · [专项成交后](03-argus-trade.png) · [能力研究中](03-argus-lab.png) · [研究完成](03-argus-learned.png) · [进化研究中](03-argus-publish.png) · [新代上线](03-argus-next.png)

**玩法提案**　「档案馆统一采购」可扩展为分批到达的获客渠道，继续共用候补与算力池。

<a id="l04-prometheus"></a>

## L04 PROMETHEUS · 先思

**独立风冷机柜。** PROMETHEUS 取「先思」，同一处研究席检验「假设验证闭环」，算力柜换成风冷抽屉。「预测失败险」成交后，收银机右侧加装计量器，同一批人的回款速度增加，算力轨上服务占用的比例下降。

**对照「预测失败险」成交前后。** 两幅图里都有 **425,880** 位付费人类。同一批人的费率上调 8%，公司收入从约 **299.17 万升到 323.10 万／分**。商用负载同时降低 2%，服务占用从约 **209.23 万降到 205.05 万算力**。两个方向相反的变化来自同一张保单。

![PROMETHEUS 的并排实机取景和关键读数](sheets/04-prometheus.png)

**完整游戏窗口**　[营业](04-prometheus.png) · [扩容后](04-prometheus-after.png) · [专项成交前](04-prometheus-order.png) · [专项成交后](04-prometheus-trade.png) · [能力研究中](04-prometheus-lab.png) · [研究完成](04-prometheus-learned.png) · [进化研究中](04-prometheus-publish.png) · [新代上线](04-prometheus-next.png)

**玩法提案**　上线前预演开工与研究完工后的容量缺口，再决定扩容、降耗或开工。

<a id="l05-talos"></a>

## L05 TALOS · 青铜守卫

**双回路冷却与第一批自付 A1。** TALOS 取名自青铜守卫。首批 A1 开通前只有空着的机器泊位，「一人可带一桌替工」成交后，双轮机客上线，出现独立会费票。唯一夹具用来研究「自主领单与结算」。

**找出第一位机器付款人。** 「一人可带一桌替工」成交后，**6,788,800** 位付费人类继续缴费，另有 **1,968,752 个 A1** 用任务收入付了自己的会费。公司实收从约 **6302.56 万升到 7545.43 万／分**。发布 HYDRA 才开放第二代分包资格，届时要有实付 A1 才能派生 A2。

![TALOS 的并排实机取景和关键读数](sheets/05-talos.png)

**完整游戏窗口**　[营业](05-talos.png) · [扩容后](05-talos-after.png) · [专项成交前](05-talos-order.png) · [专项成交后](05-talos-trade.png) · [能力研究中](05-talos-lab.png) · [研究完成](05-talos-learned.png) · [进化研究中](05-talos-publish.png) · [新代上线](05-talos-next.png)

<a id="l06-hydra"></a>

## L06 HYDRA · 多头蛇

**并列风扇与第二代机客。** HYDRA 的多头指向同一任务可以分包。第一组双轮 A1 照常营业。「助理的助理」成交后，相邻泊位第一次出现会自行付费的三足 A2。两份会费票进入同一个收银机。科研席完成「组织级任务合并」。

**跟住「助理的助理」带来的第二份会费。** 成交前，**64,867,200 个 A1** 已经付费，A2 为零。成交后这批 A1 仍在原处工作，另有 **18,811,488 个 A2** 开始缴费。人类订户保持 7456 万，公司每分钟实收从约 **14.64 亿升到 16.03 亿**。

![HYDRA 的并排实机取景和关键读数](sheets/06-hydra.png)

**完整游戏窗口**　[营业](06-hydra.png) · [扩容后](06-hydra-after.png) · [专项成交前](06-hydra-order.png) · [专项成交后](06-hydra-trade.png) · [能力研究中](06-hydra-lab.png) · [研究完成](06-hydra-learned.png) · [进化研究中](06-hydra-publish.png) · [新代上线](06-hydra-next.png)

<a id="l07-themis"></a>

## L07 THEMIS · 律法与秩序

**多路冷却总线。** THEMIS 象征律法与秩序。两条算力轨道已接入多组高密机柜。「同意即主权」成交后，验讫件留在收银台，招募到的新订户亮起更多终端。研究「规则可执行化」沿用原处的压架。

**对照「同意即主权」的两个结果。** 增加招募后，实付人类从约 **5.07 亿增至 9.28 亿**。这笔采购还降低本代进化要求，所需智能从 **6384 万降到 6209.28 万**。另行开工的能力研究「规则可执行化」在运行图里锁住 **99.41 亿算力**，完工后锁定归零。

![THEMIS 的并排实机取景和关键读数](sheets/07-themis.png)

**完整游戏窗口**　[营业](07-themis.png) · [扩容后](07-themis-after.png) · [专项成交前](07-themis-order.png) · [专项成交后](07-themis-trade.png) · [能力研究中](07-themis-lab.png) · [研究完成](07-themis-learned.png) · [进化研究中](07-themis-publish.png) · [新代上线](07-themis-next.png)

**玩法提案**　为指定的下一项课题自动预留算力，余量继续服务。玩家决定开工时间。

<a id="l08-mimir"></a>

## L08 MIMIR · 智慧之井

**大陆上的取芯场。** 密米尔看守智慧之井。分层海岸上升起带地景的记忆头影，露天刀片列供算力，付费人类拿终端取证，A1 搬运、A2 分包、A3 双目核验。绞架提起样芯，由同一个实验器扫描各层来源。

先买 A3 派生协议时，容量仍然卡在零个实付 A3。第一次扩容后，实际有 **953,102,608** 个 A3 开工。随后「自审即独立」专改 A3 合同，核验器四根引线撤去一根，自付票留下紫色验讫章。该代单席占用约 **15.593 → 11.695**，会费约 **12.727 → 13.745／分**。本次成交时人类和各代 Agent 人数均相同，公司总收入仍由 **1428.04 亿升至 1437.74 亿／分**。完工后实验器留下取芯样片。

![MIMIR 的并排实机取景和关键读数](sheets/08-mimir.png)

**完整游戏窗口**　[营业](08-mimir.png) · [扩容后](08-mimir-after.png) · [专项成交前](08-mimir-order.png) · [专项成交后](08-mimir-trade.png) · [能力研究中](08-mimir-lab.png) · [研究完成](08-mimir-learned.png) · [进化研究中](08-mimir-publish.png) · [新代上线](08-mimir-next.png)

**玩法提案**　打开每代 Agent 的任务账与续费余量，单独调整那一代的订阅价。

<a id="l09-atlas"></a>

## L09 ATLAS · 负天者

**整颗地球与轨道编队。** 阿特拉斯承担天穹。此代的人格跨过地球的昼夜边界。双侧展开翼同时是散热与算力背板。地表实付足迹向近轨交回金票，轨道上的第四代维修机自付。三枚干涉镜聚焦一个实验靶，组成一项研究设施。

图版拍摄时，先暂停新接入，再买「全体当事人已默认同意」，拍下入列与接入两次状态变化。现行规则下，这笔交易固定追加 **38 亿候补**，恢复接入后按算力结算。第二组独立重放先扩容，再买「替身再保险」。拍摄时 **6,486,209,136 个实付 A3** 保持原数，另有 **1,881,000,649 个 A4** 开始独立缴费。

![ATLAS 的并排实机取景和关键读数](sheets/09-atlas.png)

**完整游戏窗口**　[营业](09-atlas.png) · [扩容后](09-atlas-after.png) · [专项成交前](09-atlas-order.png) · [专项成交后](09-atlas-trade.png) · [恢复接入后](09-atlas-admit.png) · [独立分支·A4 签约前](09-atlas-a4-ready.png) · [独立分支·A4 自付后](09-atlas-a4.png) · [能力研究中](09-atlas-lab.png) · [研究完成](09-atlas-learned.png) · [进化研究中](09-atlas-publish.png) · [新代上线](09-atlas-next.png)

**玩法提案**　以较低人类订阅费换取已付费订户的设备算力，每人贡献低于本人的服务耗用。

<a id="l10-aleph"></a>

## L10 ALEPH · 包含一切的点

**恒星透镜与五代机器客户。** 《阿莱夫》中的一点容纳一切观察位置。这里用采能翼与裸露刀片跨过恒星，光学负形和嵌套暗瞳形成模型，地月缩成很小的已付费世界。A1 两足运工、A2 母子吊架、A3 双目审计器、A4 维修环和 A5 三翼夜班分别出票。引力弧镜围着同一枚微型日蚀试件。

图版中的人类实付为 **80 亿**。买「文明夜班外包」后，该快照的 **128.77 亿**个实付 A4 派生出首批 **66.96 亿**个 A5，总实付 Agent 达到 **725.16 亿**，收入约 **2.15 万亿 → 2.31 万亿／分**。现行版本仍可购买「观测者自动开户」继续招募人类。

![ALEPH 的并排实机取景和关键读数](sheets/10-aleph.png)

**完整游戏窗口**　[营业](10-aleph.png) · [扩容后](10-aleph-after.png) · [专项成交前](10-aleph-order.png) · [专项成交后](10-aleph-trade.png) · [能力研究中](10-aleph-lab.png) · [研究完成](10-aleph-learned.png)

**玩法提案**　由上游 Agent 用已赚到的任务盈余补下一代会费差额，仍须有实付父节点、派生资格与算力。

## 窗口与实际操作

标准画面为 1152 × 648，中央场景使用 400 × 230 独立像素视口，界面文字和按钮单独排版。订单栏保持固定逻辑宽度。标准窗口每页 **3 行**，1440 × 900 每页 **5 行**，1920 × 1080 每页 **6 行**；小窗口保留采购、研究、候补操作与底部进化栏。四种窗口均提供整屏原图。[1152 × 648](layout-1152x648.png) · [1440 × 900](layout-1440x900.png) · [1920 × 1080](layout-1920x1080.png) · [900 × 600](layout-900x600.png)

在仓库根目录启动样机。macOS 应用版可把命令中的 `godot` 换为 `/Applications/Godot.app/Contents/MacOS/Godot`。

```sh
godot --path game res://preview/studio.tscn
```

点击左上模型代号或按 **← / →** 选代。右侧可切换采购与研究，滚动浏览并点击条目。数字键按当前可见的操作编号执行。**R** 开始底栏所列课题，**T** 切换试演速度。样机读本地规则与试玩检查点，所有操作都提交正式经济内核，进度留在内存，退出后回到初始样本。项目主场景照常启动正式游戏，左上模型菜单的「试玩测试」使用独立测试存档。[画面及输入](../../../game/preview/studio.gd) · [样机会话](../../../game/preview/studio_session.gd) · [正式经济内核](../../../game/core/economy.gd)

<details>
<summary>经营界面底图</summary>

[蓝灰界面底纹](../../../game/ui/art/workshop-hud.webp) 使用内置 ImageGen 生成。读数面板、内凹的工场视窗、营业状态栏和嵌入的纸质订单使用相同的直边和间距。底纹铺在栏面和面板缝隙。顶栏以两项为一组，依次显示收支、付费用户和模型资源。

```text
One wide, flat 2D texture image for the interface backing of an indie voxel/pixel strategy game, 16:9. This is the faceplate material that sits BEHIND a dashboard's labels and opaque viewport windows. Imagine an old dark petrol-blue instrument console painted with matte enamel, viewed straight on. Fill the entire image edge-to-edge with the same very dark blue-teal family (#14252b, #1b3035, #22373b). A quiet broad base tone with hand-placed blocky pixel clusters and very shallow etched horizontal runs visible across all thirds of the picture. A few long thin recessed traces fork in small squared-off steps and die away, occasionally joined by tiny unlit dots. Some extra trace ends and faint plate edges near the right and left edges, yet the whole image still looks like one material sheet. Most marks are barely a few tones above or below the base. Across the top and bottom as well as the middle there should be a repeated visual relationship between a mostly plain material surface and a few small stepped horizontal scratches and tracks, so narrow horizontal crops look intentional. Stay visibly designed and understated rather than photographic grunge or soft uniform noise. Light-voxel industrial equipment aesthetic, crisp large pixel clusters, subtle warm-cool variation, minimal highlights. This is SCENE-LESS 2D graphic material: no perspective, no room, no ground, no illustrated objects, no cables in 3D, no gradients with a bright center, no big borders, bevels, boxes, UI mockups, lettering, numbers, logos, glowing marks or watermark. No black-white contrast. Export a full-bleed horizontal image.
```

</details>

## 复现这一版

从仓库根目录运行下列命令。第一条导出 83 个完整窗口与逐帧 JSON，第二条验证布局并导出四张不同尺寸的窗口，第三条从这些实图裁出中央视口，按本次 JSON 标注实际读数，生成十张分代图版和 L01–L07 的共用工场总览。PNG 导出需要图形渲染，图版工具使用 Python、Pillow 与系统中文字体。可通过 `STUDIO_PROOF_FONT` 指定字体文件。

```sh
godot --path game res://preview/studio.tscn -- --capture-studio "$PWD/design/presentation/godot"
godot --path game res://preview/studio.tscn -- --capture-layouts "$PWD/design/presentation/godot"
python3 tools/studio-proof-sheets.py
```

单独复现七代经营实录时，使用同一个临时目录录帧和组片。

```sh
frames="$(mktemp -d)"
godot --path game res://preview/studio.tscn -- --capture-workplaces "$frames"
python3 tools/studio-proof-sheets.py --workplace-frames "$frames"
```

[每一帧的状态与命名](samples.json) · [取帧与操作顺序](../../../game/preview/studio_sampling.gd) · [代号含义与经济目录](../../round-02/economy.mjs) · [原玩法提案与进化设想](../../round-02/progression.mjs) · [已有的转场导演分镜](../main-screen.md)
