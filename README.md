# AI 模型公司增量游戏

[0.1 交互设计页](design/round-01/review.html)保留第一次推演。

## 当前评审版本

[0.2 交互设计页](design/round-02/review.html)可直接在浏览器离线打开。系统画布支持拖移和缩放，点击属性可查看定义、输入、输出和相关目录；进化推演包含分代付费人口、时间构成与逐笔结算。

- `design/round-02/economy.mjs` 是数值及内容源，包含模型代际、属性和关系、购买项、研究及路线。每一代的模型代号、中文释义、出处和对应能力统一保存在代际数据的 `name` 与 `meaning` 中，后续调整沿用这组字段。
- `design/round-02/progression.mjs` 记录每次进化新增的操作、关联研究和购买项，以及 THEMIS 到 ALEPH 的连续案例。玩法提案在对应条目中显式标出。
- `design/round-02/simulate.mjs` 负责现金、服务容量、Agent 递归与事件结算。
- 用 `node design/round-02/verify.mjs` 复验，再用 `node --no-warnings design/round-02/build.mjs` 生成交互页。可向生成脚本传入 Canvas 输出绝对路径。
- 主线以 L10 第一次上线为结束；参考推演分别比较连续操作、8 小时回访、12 小时回访和算力翻倍。人类封顶 80 亿，L10 的递归扩容样本保留五代 Agent 的实付与潜在规模，便于继续调参。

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
