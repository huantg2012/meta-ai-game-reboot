# 推理工场 · L01～L07 设备与用户

[玩家镜头 · 七代智能外形](intelligence-silhouettes.png)　**[设备近看 · L01～L07 单体模型](seven-generations.png)**　[七代智能设备近看](intelligence-valves.png) · [实机同机位](hardware-in-context.png) · [转镜对照](hardware-angled.png)

## 模型资产索引

这里收录 ECHO、HERMES、ARGUS、PROMETHEUS、TALOS、HYDRA、THEMIS 使用的体素设备和订户模型。模型由 Godot 源码生成网格。设备近看器和可操作工场从同一套模型源码加载，可在近看器中放大和旋转单件，再到工场检查安装效果。[模型入口](../../../../game/preview/objects/models.gd) · [单体近看场景](../../../../game/preview/objects/study.tscn) · [工场模型安装](../../../../game/preview/argus/exchange.gd)

- **算力设备**　L01～L02 使用早期机柜，L03 开放冷板直接在模型入口定义，L04 使用独立的冷却芯，L05～L07 使用后期机柜和阵列耦合装置。[L01～L02](../../../../game/preview/objects/compute_early.gd) · [L03](../../../../game/preview/objects/models.gd) · [L04](../../../../game/preview/objects/prometheus_compute.gd) · [L05～L07](../../../../game/preview/objects/compute_late.gd) · [阵列](../../../../game/preview/argus/array_structure.gd)
- **智能设备**　七代各有一套设备外壳和可逐段增加的知识载体。工场负责安装设备并播放研究和读写反馈。[模型入口](../../../../game/preview/objects/intelligence_growth.gd) · [工场安装与动效](../../../../game/preview/argus/knowledge_bay.gd)
- **研究设施**　同一套研究夹具位置随代升级，工场负责开工和完工反馈。[研究夹具](../../../../game/preview/objects/research_growth.gd)
- **资金储存**　七代库体与各自的资金存储单元。[资金库和存储单元](../../../../game/preview/objects/funds_growth.gd)
- **订户代表**　近景和远景人类、费率外观、Agent A1／A2，以及工场按实际用户数选取代表的逻辑。[模型](../../../../game/preview/argus/crowd_units.gd) · [群流](../../../../game/preview/argus/crowd.gd)

## 工场实机和设备近看

![七代设备装到同一座工场后的游戏取景，同等存量，同等订户模型数](hardware-in-context.png)

七代在同一座工场用同一机位实渲。摄像机共用 ARGUS 的 34° 透视、32° 默认方位和 30° 俯角，以及同一像素后处理。每格固定设备存量和 650 个付费代表。算力、研究夹具、知识存储和资金储备设备使用共用工场的安装位置。 [转镜对照](hardware-angled.png) · [共享摄像机](../../../../game/preview/argus/orbit_camera.gd)

![同源透视下的七代体素对象近看](seven-generations.png)

算力设备依次采用旧机风冷、开放插卡、开放冷板、镂空冷却芯、翼式冷却、双核耦合和三极场核。L05～L07 还在阵列顶部安装共用的单、双、三组光场耦合器。紫色标记知识载体，外形随记录介质变化。资金储备从现金托盘、票砖和金属压缩块演进到储备芯、磁约束金库、双核财富库与场约束库。 [设备少量状态](hardware-sparse.png) · [密集扩容状态](hardware-dense.png) · [模型近看](seven-generations.png)

此前的设备围绕固定宽高的长方体设计，游戏再把它们压进同一个安装尺寸并重复排列，结构细节和颜色变化被密集队列吞没。现在模型先定义裸露的工作部件、空腔和连接方式，再使用体素构造。后期算力的耦合器跨设备放置，并随实际阵列位置移动。智能设备随代际更换读写装置和存储介质。共用安装面、工场布局和操作反馈继续沿用。

## 资源识别色

算力使用青绿、智能使用紫色、资金使用金色。机械构件保留中性金属与早期材料色，三种资源的活跃区域使用各自的识别色。THEMIS 的算力发光从紫色调整为青蓝色，研究开工反馈使用紫色。

## 七代智能设备装进工场后怎样升级

![三段载体在七代安装装置上的分配，玩家镜头](intelligence-silhouettes.png)

低存量图中每代共有三段知识载体。全景白框标出同一机位的取样位置，局部图按原像素放大两倍。高存量图把载体增到二十一段，用户、算力、资金和摄像机均与低存量图相同。[满载工场对照](intelligence-installations-full.png)

- **L01 ECHO → L02 HERMES**　从细夹头吊着的一只小晶管，变成挂在共同横梁上的三管匣。
- **L03 ARGUS**　图像与文字底片并排放在倾斜灯台上，伸出的镜头对准片窗。研究时读光扫过双窗，台下片匣中露出的紫色片边显示已存底片。
- **L04 PROMETHEUS**　偏置的动力背架托住上下钳口，写入脉冲沿绝缘馈线进入夹具。
- **L05 TALOS**　光信号经过存储环，再沿回程送回研究端。玩家能看到一次完整的回读。
- **L06 HYDRA**　一个入口接入光信号，分光器将光送往两条读写支路。同一台设备可以同时读写两支，知识载体随智能增加装入机内。
- **L07 THEMIS**　参考光与数据光从两个方向照进同一块透明全息存储体。两束光在介质中相交，知识增加时，存储体内逐层出现可见记录。

七代每台设备都容纳七段可见载体。第八段启用第二台，第十五段启用第三台，第二十一段填满三台。机组数表示存量扩张，单台内的读写部件解释这一代如何使用它的介质。[三代单体近看](intelligence-revision.png) · [七代单体满载](intelligence-valves.png)

运行动图把三台设备放回同一工场机位，均显示三段存量。ARGUS 在研究中扫描片窗，HYDRA 与 THEMIS 在营业中分别展示分光和双束会聚。[三代运行动图](intelligence-operation.webp)

在四类近看板点击智能设备，可单独放大、旋转单台设备。也可以直接打开指定代际，例如 L03。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/objects/study.tscn -- --inspect-intelligence 3
```

下方的 `--intelligence-silhouettes` 命令生成玩家视角对照，附加 `--resource-high` 生成二十一段载体的同场对照，`--capture-object-study` 同时生成单体近看图和四类对象样板。

在仓库根目录运行 `python3 tools/intelligence-operation.py` 可从 Godot 重新录制 L03、L06、L07 的同机位循环动图。脚本使用 Pillow 编码 WebP。

## 智能和资金的存量变化

[少量存储状态](storage-low.png) · [高存储状态](storage-high.png)

两张图使用相同算力和用户模型数量。少量状态的智能为 1,300、基础智能为 1,300、余额为 20,000；高存量状态的智能为 2,700、基础智能为 1,300、余额为 10 亿。单体查看板的智能行包含研究夹具和一组完整知识载体，资金行展示储备库及其内容。单体和实机共用各代模型和载体位置。

当前表现层最多显示 3 组各 7 个知识载体，以及 8 个各容纳 10 个资金单元的库位。智能载体的显示数由智能与基础智能的比值决定，资金单元的显示数按余额的对数映射。数值继续增长时，显示数量会达到这些预算；本轮保留原有映射和游戏数值。[智能模型](../../../../game/preview/objects/intelligence_growth.gd) · [资金模型](../../../../game/preview/objects/funds_growth.gd)

## L04 PROMETHEUS · 镂空冷却芯

![L04 镂空冷却芯正面](l04-compute-close.png)

冷却芯固定在上下冷却座之间，四周留有开口。多台竖向叠装时通过角部支点承接上层设备。背面也能看见核心和夹层。

![L04 镂空冷却芯背面](l04-compute-back.png)

![L04 试玩检查点的 38 个算力单元](l04-compute-workshop.png)

这张图取自 L04 试玩检查点，画面中有 38 个算力单元。工场沿用 ARGUS 的默认透视、实际安装间距和负载指示灯。可以直接打开单体，按住鼠标左键转到背面，按 Home 回到上图方位。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/objects/study.tscn -- --inspect-compute 4
```

## 按实际画面尺度表现用户

![300、15 万、10.5 亿、300 亿人类的四个实渲样本](crowd-range.png)

L01 到 L07 的基础采样为 **1、4、40、1,000、12,000、140,000、1,500,000** 席／代表。按人类、A1、A2 分别计算期望代表数 `ceil(实付席位 ÷ 本代基础采样)`。近景人类最多 **900** 个，参与绕行和格网让位。剩余人类、A1、A2 按需求共享 **16,384** 个 GPU 远景代表，每个已有订阅的类别至少分到一席。候补单独使用 **132** 个近景名额。

300 位 ECHO 订户显示 300 个代表。ARGUS 的 15 万人显示 3,750 个代表，每个 40 席。THEMIS 的压力样本同时展示 14,765 个人类、1,550 个 A1 和 969 个 A2，人类代表平均对应约 203 万个实际席位。四格使用相同的设备存量，候补单列。游戏顶部仍读实际付费人数。 [采样和更新源码](../../../../game/preview/argus/crowd.gd)

近景人体在运行时高 0.49～0.65 世界单位，远景人类约 0.29～0.52。远景模型保留头发、脸、衣服与两脚之间的空隙。A1 用低矮横向轮廓，A2 用两支撑和高位横梁。人类按稳定的实例种子分配发色。近景人物用袖口或亮起的回执提示价值，三个外观档取单席费的临时样板阈值 8、24。 [小尺寸付费装置对照](subscriber-fees.png) · [代表模型源码](../../../../game/preview/argus/crowd_units.gd)

远景每个色块只提交朝向镜头的三个面，转镜和俯视都保留体积。每个人类用 35 个共享顶点、30 个三角形，每个 A1 或 A2 用 28 个共享顶点、24 个三角形。三类人群各自批量绘制。接入时分配环带位置，GPU 根据个人步速和所在椭圆的半径推进；离模型较远的人绕一圈需要更久。巡游中可以看到个别人停步、朝模型俯身，周围的人继续走。

此前在 Apple M4 Pro 的 300 亿人类样本上测得的转镜时间为第 95 百分位 15.42 ms。这是上版设备与人群着色的测量结果。

## 在 Godot 查看

直接启动游戏进入正式经营场景。L01～L07 随存档进度换装，使用左上模型菜单里的「试玩测试」可在独立存档跳代验收。主场景支持拖动转镜、滚轮缩放、中键复位。

```sh
godot --path game
```

取样时可启动评审工场。左上代号可直接切换阶段，采购与研究使用评审会话。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/studio.tscn
```

设备近看板支持单击放大、拖动旋转、Home 恢复机位和 F 切换费率板。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/objects/study.tscn
```

设备全局图和群流图由实机使用的工场场景生成。

```sh
godot_app=/Applications/Godot.app/Contents/MacOS/Godot
out="$PWD/design/presentation/godot/objects"
"$godot_app" --path game --resolution 2128x832 res://preview/objects/crowd_range.tscn -- --intelligence-silhouettes --capture-crowd-range "$out/intelligence-silhouettes.png"
"$godot_app" --path game --resolution 2128x832 res://preview/objects/crowd_range.tscn -- --intelligence-silhouettes --resource-high --capture-crowd-range "$out/intelligence-installations-full.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --capture-crowd-range "$out/hardware-in-context.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --angled --capture-crowd-range "$out/hardware-angled.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --sparse --capture-crowd-range "$out/hardware-sparse.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --dense --capture-crowd-range "$out/hardware-dense.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --resource-low --capture-crowd-range "$out/storage-low.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --resource-high --capture-crowd-range "$out/storage-high.png"
"$godot_app" --path game --resolution 1680x1160 res://preview/objects/crowd_range.tscn -- --capture-crowd-range "$out/crowd-range.png"
"$godot_app" --path game --resolution 1680x1040 res://preview/objects/study.tscn -- --capture-object-study "$out"
```
