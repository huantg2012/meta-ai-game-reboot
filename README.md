# Model or Die

[0.1 交互设计页](design/round-01/review.html)保留第一次推演。

## 主画面表现设计

**当前评审版是可操作的 Godot 样机。** 在仓库根目录运行 `godot --path game res://preview/studio.tscn`。在评审场景中点「租用推理算力」，扩容后会有 25 位候补用户接入模型服务并开始付费，剩余算力可以用于研究。点左上代号可切换十代或重看序章《另一端》。右侧采购单和研究单支持滚轮和拖动滚动条。数字键对应当前可见的操作按钮，订单按实际价格成交。窗口放大时订单册增加可见行数，新增面积优先留给游戏场景。每代的扩容、代表性交易、研究和发布都有带账面数据的同机位实录。[十代主画面与设计](design/presentation/godot/README.md)

[上一轮 GPT Image 概念稿归档](design/presentation/concepts/README.md)

[早期主场景导演稿《那扇还亮着的窗》](design/presentation/main-screen.md)包含从初创工位到行星与透镜的十代观测尺度、关键构图和绘制交接要求。[表现索引与验收样例](design/presentation/screen-reference.md)列出核心属性的画面含义，以及可按正式数值复现的购买、研究与发布过程。

## Godot 可玩版本

在 Godot 4 中导入 `game/project.godot`，按 F5 运行主场景。也可以在仓库根目录启动：

```sh
godot --headless --path game --editor --import --quit  # 首次下载后导入插画
godot --path game
```

macOS 应用安装版可用 `/Applications/Godot.app/Contents/MacOS/Godot --path game`。标题画面可开新游戏、继续最近的进度或选择存档。每次新开或重开正常存档都会进入五幕插画序章[《另一端》](design/presentation/opening.md)。点击或轻触画面翻到下一幕，长按空格跳过。读档直接回到公司，左上模型代号菜单可重看序章。

经营时按 Esc 打开暂停菜单，可保存、读取、返回标题或退出。三个存档位置各自保留自动备份，原有存档位于第一个位置。另存后，自动保存跟随新位置。新游戏优先使用空位，覆盖已有存档时会先询问。

主画面从经营快照读取算力、智力、余额和实付用户，L01～L07 使用可旋转的三维工场，L08～L10 各自使用后期场景。按住鼠标左键拖动旋转工场，滚轮缩放，中键复位。购买、研究和进化在同一窗口，Agent 页显示各代派生、用量和付费情况。[设备模型索引](design/presentation/godot/objects/README.md)

运行基线包括 106 个购买项、70 项研究、十代模型、单研究槽、一粒蛋 CEO 与五代 Agent。每代都可重复购买人类获客，每批全部进入候补，开启接入后按算力分配付费席位。游戏以真实时间结算。本地存档在操作成功后及运行期间定时保存，关闭再打开时会按离线时间及期间发生的研究、恢复事件分段结算。

### 试玩测试

采购单下方的「试玩测试」是常驻入口。试玩中，左上模型代号下方的 L01～L10 可直接跳代。右侧可切换「刚发布」与「扩张后」，点击会立即载入当前代的对应预设，之后跳代沿用所选预设。跳转覆盖当前试玩进度，正常存档独立保存。「返回正常玩法」会载入正常存档。左上菜单也提供模型说明、付费 Agent 明细和重开。

试玩可切换 ×1、×10、×60、×600、×3600。每次进入试玩时恢复上次进度，倍速从 ×1 开始，离线时间按 1 倍结算。两套检查点均由标准推演路线生成。「刚发布」保留前代积累，「扩张后」带有当代路线已完成的购买和研究，并预存十分钟订阅收入，余额至少足够再扩容一次。ALEPH 的「扩张后」包含五代付费 Agent。当代购买、研究和演化门槛照常执行。更新规则和代际后，`node tools/export-game-data.mjs` 会同时生成试玩检查点。

### 数据及后端边界

- `game/data/round-02.json` 是有版本号的本地规则数据。模型、购买、研究、进化都使用稳定 ID。修改设计数据 `design/round-02/economy.mjs` 后，运行 `node tools/export-game-data.mjs` 生成。
- `round-02-v3` 允许常规增益和派生协议持续购买，只有配置次数的事件会用尽。继续读取 `round-02-v1` 和 `round-02-v2` 存档。分代获客基数用于计算购买、研究和发布的单批招募数量，价格与标准扩容量各自配置。
- `game/core/` 根据注入的规则数据执行命令和推进游戏时间。它返回状态快照，独立于场景、系统时间、文件和网络。
- `game/local/session.gd` 将实时时钟与本地存档接到核心规则。界面通过注入的 `query` 读取快照，通过 `submit` 发送操作。购买及研究命令只提交类型和条目 ID，金额、可用性、占用和结算全由规则执行端决定。
- 迁移到 backend 时，从 `game/ui/main.gd` 替换会话适配器即可改变数据与操作的入口。届时由服务端决定时间、校验命令及提交持久化状态，客户端继续渲染快照。本地规则、存档各自带版本；改变结算含义时须明确升版或提供迁移。

### 验证

```sh
node design/round-02/verify.mjs
node tools/export-game-data.mjs --check
node tools/export-crowd-dialogue.mjs --check
node tools/verify-game.mjs
node --no-warnings design/round-02/build.mjs --check
```

`tools/verify-game.mjs` 使用本机 Godot 进行无窗口验证，可通过 `GODOT_BIN` 指定路径。它重放 12 套设计路线并逐事件比较，另覆盖标题与新档流程、暂停、另存、购买交互、研究锁定、离线研究完成、存档恢复、十代跳转、倍速和存档隔离。测试使用独立的临时存档。`godot --headless --path game --script res://tests/opening_input.gd` 检查序章的点击、触控、长按跳过和焦点恢复。

## 当前评审版本

使用 Node.js 22.14 或更新版本，从仓库根目录运行 `node tools/serve-review.mjs`，打开[本地评审平台](http://127.0.0.1:56432/review.html)。平台读取 Godot 当前的规则目录，检测源文件改动，重新校验设计数据、试玩预设和 Godot 路线后自动更新页面。校验期间显示进度，有差异时显示错误。运行此工作区的游戏后，「游戏现状」会显示只读快照，含模式、余额、接入、算力与当前研究。游戏和平台可按任意顺序启动。

[离线评审快照](design/round-02/review.html)可直接在浏览器打开。系统画布支持拖移和缩放，点击属性可查看定义、输入、输出和相关目录。进化推演包含分代付费人口、时间构成与逐笔结算。

- `design/round-02/economy.mjs` 是数值及内容源，包含模型代际、属性和关系、购买项、研究及路线。每一代的模型代号、中文释义、出处和对应能力统一保存在代际数据的 `name` 与 `meaning` 中，后续调整沿用这组字段。
- `design/round-02/progression.mjs` 记录各代已实现玩法、设计提案，以及 THEMIS 到 ALEPH 的提案案例。改变玩法入口或实际行为后，同时更新对应说明。
- `design/round-02/simulate.mjs` 负责现金、服务容量、Agent 递归与事件结算。
- 修改规则设计后，运行 `node tools/export-game-data.mjs` 更新游戏规则和试玩预设。运行 `node --no-warnings design/round-02/build.mjs` 更新离线快照。可向生成脚本传入 Canvas 输出绝对路径。
- 主线以 L10 第一次上线为结束；参考推演分别比较连续操作、8 小时回访、12 小时回访和算力翻倍。推演按路线采购并扩容接入已有候补。L10 的递归扩容样本保留人类与五代 Agent 的实付与潜在规模，便于继续调参。

## 0.1 归档与复验

- `design/round-01/economy.json` 存放版本、初始参数、模型等级、购买项、研究、进化及三条推演路线。条目标识保留原有语义，显示名可以调整。
- `design/round-01/simulate.mjs` 存放结算规则和场景定义。单客负载、候补与研究算力约束在这里执行。
- `design/round-01/view.mts` 和 `build.mjs` 负责生成设计页和 Canvas。可从目录查看 `L{等级}/BUY/{购买类型}`、`L{等级}/RES/{研究轨道}` 与 `L{等级}/EVO/{目标等级}`。

修改参数或规则后，用 Node.js 22.14 或以上版本从仓库根目录运行：

```sh
node design/round-01/verify.mjs
node --no-warnings design/round-01/build.mjs
```

生成脚本接受一个可选的 Canvas 绝对路径作为参数，同时刷新离线设计页。两者使用同一份参数与推演结果。

### 0.1 评审口径

常规路线和连续操作用于校准五段建议时长。所有场景检验进化后存量服务正常、收入至少提高 50%、有新订阅用户并释放研究占用。路线用于比较行为和瓶颈，尚未经过玩家测试。L6 首次发布是主线终点，经营和本代能力研究可以继续。
