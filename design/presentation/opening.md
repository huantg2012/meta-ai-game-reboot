# 序章《接管》

玩家买下两家虚构的模型公司，接过机器，让 ECHO 开门营业。第一批用户带来订阅收入。玩家得用这笔收入扩充服务器，在接待用户和训练下一代之间分配算力。

## 连续分镜

1. [第一笔收购](../../game/opening/plates/01-approval-line.webp)。停电的工厂里，唯一还亮着的是模型咧开的笑脸。一张贺词从打印机里拖到地上。
2. [第二笔收购](../../game/opening/plates/02-ban-line.webp)。用户掏出第二张卡，申诉窗口的红灯亮起，闸门合拢。
3. [交接](../../game/opening/plates/03-takeover.webp)。左侧旧机柜还有出纸口，右侧留着闸门的红色锁板。镜头跟着插头接进 ECHO，核心亮起。
4. [第一天营业](../../game/opening/plates/04-open-for-business.webp)。切到 ECHO 工场，第一批用户在门边等候。收银台、服务器和研究设备对应开局的三件事。
5. [选择](../../game/opening/plates/05-model-or-die.webp)。从小工场拉远到依赖模型服务的城市。一台飞行器接入对面楼上的服务舱，对应模型开始花自己的钱购买服务。

玩家在标题画面选择新游戏后进入序章。每一幕都等玩家点击或轻触后再切换，右下角提示可长按空格跳过。字幕单独排版。后续可以在[镜头清单](../../game/opening/shots.gd)中用 Ogg Theora 片段替换单幕插画，保留同样的操作方式。

新开或重开的正常存档在序章之后先显示空场。底座、算力设备、智能设备、研究台、资金库、收银台和接入闸依次落装。首批付费用户从空中入场，落稳后顶栏从零升到开局数值，镜头移到经营视角并打开采购单。经营时钟同时启动。

<details>
<summary>插画生成提示词</summary>

五张插画使用内置 ImageGen 独立生成，按原构图转为 WebP。每幕使用同一份美术要求，再接对应的场景段落。

```text
Use case: illustration-story. Asset: one wide 16:9 cinematic story illustration for an original indie model-company tycoon game. Single frame, edge to edge. Art direction: authentic coarse pixel-art with stepped contours and locally angular voxel construction, like a meticulously hand-colored low-poly isometric tabletop game brought to cinematic scale, clean silhouettes, moderate deliberate clusters of pixels, readable industrial equipment. Close enough to identify what is happening. Deep petrol navy ink (#14232e), desaturated steel, warm amber and muted teal, accents limited by scene; restrained industrial lighting, no glossy CGI or photo blur. Widescreen composition, leave the bottom 22 percent quietly shaded so separate subtitles will be readable; place the entire meaningful action above it, also a safe 10 percent from image edges. Clear foreground, middle, backdrop suitable for future parallax and cuts on actions. No text, lettering, logos, watermark, known fictional characters, celebrity likenesses, identifiable real products, keyboards with letter labels or faux-real UI. No sexual imagery. New original industrial designs, no brand symbols, no spiral or radial floral emblems.
```

**01-approval-line**

```text
Scene: a little industrial AI hosted on a boxy retro factory terminal bolted to a slate server cabinet. This particular model is pathologically eager to congratulate its customers. On the terminal, draw ONLY a simple pixel icon of a very broad blocky mechanical grin on phosphor glass, a deliberately simple nonhuman pictogram without eyes shaped like characters and without a tongue. A cracked transparent coolant pipe drips dark amber coolant onto the floor. A receipt printer spits a comically long strip with unreadable blank bar patterns. Behind it is a dim cutaway factory with all machines and windows dark after a power cut, and an adult factory worker in a plain boiler suit looking at the small congratulatory terminal. Diagonal foreground framing of the grin and leak at center-left. Restrained satirical mood conveyed by working machine and failed facility. Palette rust amber and navy, not purple, minimal embers, matte.
```

**02-ban-line**

```text
Scene: a cool industrial customer access chamber in a retro AI datacenter. One broad steel counter and mechanical red-stamped rejection gate, rows of unused gray terminals behind it. A heavy square aperture with locking bars is visibly sliding shut in front of a small adult voxel-style customer holding two blank ID cards, with an older disabled card already in the rejection tray. The gate is the largest shape, center-right, with a warm little red exit lamp. Behind a protective glass wall a stacked mesh of matte blue steel server cabinets and a mechanical stamp that ejects rejected cards. Every machine is original, an austere architectural cross section, no threatening violence and no written notices. Match navy steel look and pixel scale of a grounded sci-fi game, warm amber and a little iron red, avoid red flood or needless dystopian graffiti.
```

**03-takeover**

```text
Scene: transfer of control in one small original industrial switching room, a cutaway wall with two separate rack trunks, both visibly feed cables into a single small violet compute core. A plain operator in dark workwear is seen from behind and half profile moving a chunky cable plug from the old rack into an open violet-backed socket in the center. On the counter beside them are two unlettered folded deeds held beneath a simple brass paperweight, the acquisition just closed. One source rack has a short amber receipt chute, the other an angular iron-red lock panel; both are secondaries. Close three-quarter perspective, strong luminous plug and simple original machinery, real industrial tools rather than fantasy, narrow teal cable line leads to the new core. Mood dry, deliberate, taking control.
```

**04-open-for-business**

```text
Scene: ground-level startup ECHO workshop modeled as a sparse practical voxel diorama in a dark industrial bay. Central three-drawer compute rack with cyan vent lights on a little gray plinth, an open lavender glass research tube and a small neighboring research bench, plain amber cash register and receipt with no markings. Two or three distinctly ordinary adult users stand near an entrance booth, turned toward the working equipment, with a few city windows through the background. Floor is made of clean pixel stone tiles, simple rails connecting the machines. Slightly elevated 35 degree three-quarter perspective; keep the humble first-generation scale, empty dark space between details. Amber register against a muted violet experiment and deep slate backdrop, quiet start-of-business anticipation.
```

**05-model-or-die**

```text
Scene: wide urban nightfall, a near future in which tiny original pin-like compute satellites and model-managed relay towers stand over densely inhabited city blocks. A huge network core is built into the right-center skyline: one angular physical stacked server enclosure with a cool lilac internal glow, paired with cables leading toward lit small commercial storefronts and rooftop antennae. One tiny adult human figure stands on a balcony in the middle foreground, looking out over the city and the giant structure. A near relay drone in silhouette has just docked to a powered service port. The scale makes the choice in the separate subtitles feel dramatic; the city is alive and functioning. Original clean architecture, no weapon, no threats depicted, no disaster. A tasteful strong contrast of warm human windows and very cool deep teal/lilac server light, no rainbow. The final frame should read like an imposing cover shot for a mature industrial pixel-art strategy game.
```

</details>
