# AI 模型公司主画面原型

三套方案在独立的 Godot 工程中运行。上方可以切换「机柜长城」「递归星图」「董事会公报」，并选择 ECHO、HYDRA、ALEPH。下方可以重播扩容、获客或派生、研究完成、发布。所有反馈重播使用独立样本，切换代际可回到该代的概览。

用 Godot 导入本目录的 `project.godot` 后按 F5，或在仓库根目录运行：

```sh
godot --path prototypes/main-screen
```

`samples.json` 里的数值由正式规则的设计推演生成。再生成或核对样本用：

```sh
node prototypes/main-screen/build-samples.mjs
node prototypes/main-screen/build-samples.mjs --check
```

Godot 使用同一视野采集九幅完整画面。每套方案还会采集扩容、派生、研究和发布四段动画。导出需要本机渲染器。评审页制作脚本使用 Pillow。

```sh
godot --path prototypes/main-screen --resolution 1280x800 -- --capture /absolute/output
python3 prototypes/main-screen/render-review.py /absolute/output
```

正式游戏工程位于 `game/`，这三套主画面都在本独立工程中等待方向评审。
