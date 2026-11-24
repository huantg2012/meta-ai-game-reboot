# 推理工场 · L01～L07 设备与用户

![七代设备装到同一座工场后的游戏取景，同等存量，同等订户模型数](hardware-in-context.png)

七代在同一座工场用同一机位实渲。摄像机共用 ARGUS 的 34° 透视、32° 默认方位和 30° 俯角，以及同一像素后处理。每格固定设备存量和 650 个付费代表。算力柜装在相同接口上，夹具与资金设备也沿用原安装位置。L03 正式取景使用原机柜、夹具、库存与收银机。 [共享摄像机](../../../../game/preview/argus/orbit_camera.gd)

![同源透视下的七代体素对象近看](seven-generations.png)

机柜从 ECHO 的裸露铜排与回收板架、HERMES 的赭色快拆卡匣，进到 ARGUS 的薄荷色冷板。PROMETHEUS 在外侧露出蓝色双循环。TALOS 在正面露出单根黄绿光导，HYDRA 双列分别对接，THEMIS 的紫外阶梯背板将三列连起来。智力设备用样片介质、读头形态和工作色块换代。资金保持金色回款识别，收银和仓储分别从压力滚轮、敞开的分拣轨升级到磁托和同步刻印。

## 按实际画面尺度表现用户

![300、15 万、10.5 亿、300 亿人类的四个实渲样本](crowd-range.png)

L01 到 L07 的基础采样为 **1、4、40、1,000、12,000、140,000、1,500,000** 席／代表。按人类、A1、A2 分别计算期望代表数 `ceil(实付席位 ÷ 本代基础采样)`。近景人类最多 **900** 个，做简单绕行和格网让位。剩余人类、A1、A2 按需求共享 **2,600** 个 GPU 远景代表，存在的类别各保留可见代表。候补单独使用 **132** 个近景名额。

同类席位越多，每个代表承担的逻辑席位越多。某类的当前平均值为 `实际席位 ÷ 同类近景与远景代表总数`。300 位 ECHO 订户显示 300 个代表。ARGUS 的 15 万人显示 3,500 个代表，每个约 43 席。压力样本中，THEMIS 的 300 亿人类显示 3,099 个人类代表，每个约 968 万席。同帧显示 246 个 A1 与 155 个 A2。四个样本使用固定的展示设备存量以比较群流，候补单列。游戏顶部仍读实际付费人数。 [采样和更新源码](../../../../game/preview/argus/crowd.gd)

近景人体在运行时高 0.49～0.65 世界单位，远景人类约 0.25～0.44。A1 用低矮横向轮廓，A2 用两支撑和高位横梁。人类只用袖口或一片亮起的回执提示价值，三个外观档取人类实际单席费的临时样板阈值 8、24。 [小尺寸付费装置对照](subscriber-fees.png) · [代表模型源码](../../../../game/preview/argus/crowd_units.gd)

本机 Apple M4 Pro 在 1920 × 1080 游戏窗口、1551 × 892 三维视口下，关闭垂直同步连续转镜。用 300 亿人类压力样本预热 20 帧，再记录 180 帧。场景更新至绘制回调的中位数为 8.88 ms，第 95 百分位为 15.42 ms。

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
"$godot_app" --path game --resolution 1680x1160 res://preview/objects/crowd_range.tscn -- --capture-crowd-range "$out/crowd-range.png"
"$godot_app" --path game --resolution 1680x1040 res://preview/objects/study.tscn -- --capture-object-study "$out"
```
