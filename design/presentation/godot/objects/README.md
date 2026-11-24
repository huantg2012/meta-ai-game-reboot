# 推理工场 · L01～L07 体素对象样板

![七代算力设备、智力设备、资金设备和用户的同机位对照](seven-generations.png)

每列是一代，每行是一类对象。算力柜沿用开放安装面，依次从插卡、冷板和液冷发展到悬架光导与三联背板。智力装置保留一个研究夹具和旁边的档架，后期读头悬在定位框中。资金装置把收银机和敞开库架分开，票束逐代换成磁托结算片。L05 加入 A1，L06～L07 同时展示人类、A1 和 A2。

![同一个订户在七代、三个付费装置档位下的外观](subscriber-fees.png)

同一人物与站姿用于比较付费装置。纵向是薄票、读卡器与厚票、展开终端与结算片。横向是同一档的代际材质和接口。三档是样板选项，正式费率阈值在试玩时校准。

## 在 Godot 查看

从仓库根目录启动。单击对象放大，拖动旋转，Home 恢复机位，Esc 返回对照。按 F 打开费率板，或在四类对象板中按 1～3 切换订户装置。

```sh
godot --path game --resolution 1440x900 res://preview/objects/study.tscn
```

模型使用与 ARGUS 一致的 0.125 世界单位体素。相同一行用统一尺度和角度。研究夹具、档架、收银机、资金库和随身装置是独立子网格，便于后续编排动作。工场布局与增长演出见[共用工场方案](../../shared-voxel-growth.md)。 [体素模型源码](../../../../game/preview/objects/models.gd)

对照图由同一个 Godot 场景输出。

```sh
godot --path game --resolution 1680x1040 res://preview/objects/study.tscn -- --capture-object-study "$PWD/design/presentation/godot/objects"
```
