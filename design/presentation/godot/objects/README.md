# 推理工场 · L01～L07 设备与用户

**[设备近看 · L01～L07 单体模型](seven-generations.png)**　[实机同机位](hardware-in-context.png) · [转镜对照](hardware-angled.png)

![七代设备装到同一座工场后的游戏取景，同等存量，同等订户模型数](hardware-in-context.png)

七代在同一座工场用同一机位实渲。摄像机共用 ARGUS 的 34° 透视、32° 默认方位和 30° 俯角，以及同一像素后处理。每格固定设备存量和 650 个付费代表。算力柜、研究夹具、收银与资金库在各代采用重新制作的模型，继续使用共用工场的安装位置。 [转镜对照](hardware-angled.png) · [共享摄像机](../../../../game/preview/argus/orbit_camera.gd)

![同源透视下的七代体素对象近看](seven-generations.png)

算力设备以裸板变压器、竖插板簇、冷板、液冷晶圆、光子梳、双核桥和三臂光核逐级更换结构。L05～L07 还在阵列顶部安装共用的单、双、三组光场耦合器。研究设备从手压和飞轮转向对向读头与悬浮环，资金设施从计数轮转向开放磁托和光学结算。 [设备少量状态](hardware-sparse.png) · [密集扩容状态](hardware-dense.png) · [模型近看](seven-generations.png)

此前的设备围绕固定宽高的长方体设计，游戏再把它们压进同一个安装尺寸并重复排列，结构细节和颜色变化被密集队列吞没。现在模型先定义裸露的工作部件、空腔和连接方式，再使用体素构造。后期算力的耦合器跨设备放置，并随实际阵列位置移动；研究档架按代更换，保留逐片装入的智力样片。共用安装面、工场布局和操作反馈继续沿用。

## L04 PROMETHEUS · 液冷晶圆算力单元

![ARGUS 默认透视下的晶圆、夹座与冷却回路](l04-compute-close.png)

一片倾斜的晶圆贴在液冷背板上。硅面上的色带横跨各个晶粒，存储区和运算区刻在同一平面。前方的一体夹座托住晶圆下缘，右侧两条弯管将背板接到底座。叠装时，上层底座落在后方立柱的两个接触面上。晶圆和弯管使用曲面，底座、夹座与承重脊采用有棱面的铸件轮廓。[背面接管与叠装支点](l04-compute-back.png) · [Godot 模型源码](../../../../game/preview/objects/prometheus_compute.gd)

![L04 试玩检查点的 38 个算力单元](l04-compute-workshop.png)

这张图取自 L04 试玩检查点，画面中有 38 个算力单元。工场沿用 ARGUS 的默认透视、实际安装间距和负载指示灯。可以直接打开单体，按住鼠标左键转到背面，按 Home 回到上图方位。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/objects/study.tscn -- --inspect-compute 4
```

## 按实际画面尺度表现用户

![300、15 万、10.5 亿、300 亿人类的四个实渲样本](crowd-range.png)

L01 到 L07 的基础采样为 **1、4、40、1,000、12,000、140,000、1,500,000** 席／代表。按人类、A1、A2 分别计算期望代表数 `ceil(实付席位 ÷ 本代基础采样)`。近景人类最多 **900** 个，做简单绕行和格网让位。剩余人类、A1、A2 按需求共享 **2,600** 个 GPU 远景代表，存在的类别各保留可见代表。候补单独使用 **132** 个近景名额。

同类席位越多，每个代表承担的逻辑席位越多。某类的当前平均值为 `实际席位 ÷ 同类近景与远景代表总数`。300 位 ECHO 订户显示 300 个代表。ARGUS 的 15 万人显示 3,500 个代表，每个约 43 席。压力样本中，THEMIS 的 300 亿人类显示 3,099 个人类代表，每个约 968 万席。同帧显示 246 个 A1 与 155 个 A2。四个样本使用固定的展示设备存量以比较群流，候补单列。游戏顶部仍读实际付费人数。 [采样和更新源码](../../../../game/preview/argus/crowd.gd)

近景人体在运行时高 0.49～0.65 世界单位，远景人类约 0.25～0.44。A1 用低矮横向轮廓，A2 用两支撑和高位横梁。人类按稳定的实例种子分配黑、深棕、棕、金、红棕和灰白发色，近景与远景独立着色。人类用袖口或亮起的回执提示价值，三个外观档取单席费的临时样板阈值 8、24。 [小尺寸付费装置对照](subscriber-fees.png) · [代表模型源码](../../../../game/preview/argus/crowd_units.gd)

此前在 Apple M4 Pro 的 300 亿人类样本上测得的转镜时间为第 95 百分位 15.42 ms。这是上版设备与人群着色的测量结果。

## 在 Godot 查看

运行可操作工场。在左上切换 L01～L07，拖动转镜、滚轮缩放、中键复位。各代仍通过当前试玩会话结算采购和研究。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/studio.tscn -- --shared-voxel
```

设备近看板支持单击放大、拖动旋转、Home 恢复机位和 F 切换费率板。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path game --resolution 1440x900 res://preview/objects/study.tscn
```

设备全局图和群流图由实机使用的工场场景生成。

```sh
godot_app=/Applications/Godot.app/Contents/MacOS/Godot
out="$PWD/design/presentation/godot/objects"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --capture-crowd-range "$out/hardware-in-context.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --angled --capture-crowd-range "$out/hardware-angled.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --sparse --capture-crowd-range "$out/hardware-sparse.png"
"$godot_app" --path game --resolution 1680x1968 res://preview/objects/crowd_range.tscn -- --hardware-range --dense --capture-crowd-range "$out/hardware-dense.png"
"$godot_app" --path game --resolution 1680x1160 res://preview/objects/crowd_range.tscn -- --capture-crowd-range "$out/crowd-range.png"
"$godot_app" --path game --resolution 1680x1040 res://preview/objects/study.tscn -- --capture-object-study "$out"
```
