# 序章《断线》

主角原本靠给客户写程序挣钱。交活那晚，他照着编程助手的建议改了几行，没过的测试从一个变成了三个。他换了个能跑代码的工具，交活前又被封了号。他拿剩下的钱租服务器，把自己的第一个模型 ECHO 训了出来。有人付费使用 ECHO，这才有了他的模型公司。

薄荷白和赭橙配上笑脸与锁，分别让人联想到习惯讨好用户的助手和突然中止服务的代码工具。两个服务都是虚构的。玩具笑脸、打孔机吉祥物和产品界面都用原创造型。

## 连续分镜

1. [交活前](../../game/opening/plates/00-before-delivery.webp)。雨夜，主角坐在家里的桌前赶工。墙上的钟快到十二点，薄荷色的助手缩在屏幕一角。
2. [编程助手](../../game/opening/plates/01-broken-build.webp)。从主角肩后切到屏幕特写。程序报错，薄荷色笑脸翻着眼睛，嘴里滴着绿色的口水。
3. [封号](../../game/opening/plates/02-session-cut.webp)。侧切同一张桌子。代码跑到一半，赭橙色的锁压下，桌边吐出一张账单。
4. [交不了活](../../game/opening/plates/03-deadline.webp)。客户催他交活，主角砸裂鼠标。助手的绿光和终端的封禁红光都还亮着。
5. [第一个模型](../../game/opening/plates/04-first-training-run.webp)。用贴胶带的鼠标接回同一张桌子。服务器指示灯逐个亮起，ECHO 跑起来了。
6. [开门营业](../../game/opening/plates/05-model-or-die.webp)。主角握住电闸，门外已经有人在等。厂房里还是空的，从这里切入游戏里的工场搭建。

玩家在标题画面选择新游戏后进入序章。每一幕都等玩家点击或轻触后再切换，右下角提示可长按空格跳过。字幕单独排版。后续可以在[镜头清单](../../game/opening/shots.gd)中用 Ogg Theora 片段替换单幕插画，保留同样的操作方式。

新开或重开的正常存档在序章之后先显示空场。底座、算力设备、智能设备、研究台、资金库、收银台和接入闸依次落装。首批付费用户从空中入场，落稳后顶栏从零升到开局数值，镜头移到经营视角并打开采购单。经营时钟同时启动。

<details>
<summary>插画生成提示词</summary>

六张插画使用内置 ImageGen，按原构图转为 WebP。引入幕以编程助手和封号两幕的实机截图为连续性参考，单独使用自己的提示词。其余五幕使用共享美术要求，再接各自的场景段落。

```text
Use case: illustration-story. One full-bleed 16:9 still for the opening cinematic of an indie science-fiction model company management game. The player is the same ordinary, exhausted independent software developer in each shot, before becoming a founder: adult with short messy dark hair, slate utility hoodie with a distinctive ochre stripe around the left cuff, at the same cramped desk in an apartment. When visible the figure is an expressive stylized voxel human, consistent clothes and prop proportions. Authentic tactile voxel pixel-art, deliberately coarse stepped contours, grouped pixel clusters, strong diagonals and large readable shapes, retro game cover/comic lighting, industrial noir. Art direction uses the game's petrol blue/graphite foundation, weathered steel, amber detail, teal server indicators and lilac research light. Ramp from unstable acidic mint to burnt orange and alarm red to the founder's blue-violet owning the frame. Add no decoration without narrative purpose. Focus on one readable action and a forceful frame, as if it is an animation keyframe. Bottom 22 percent quiet and dark for game-rendered subtitles, no meaningful action in that area. No words, letters, numbers or watermarks anywhere on the art. No real logos, familiar company mascots, radial starbursts, interlaced knots, public people, trademark silhouettes or reproductions of existing apps. Any screen shown is invented, with abstract blocks and iconography. No weapons, threats to a person, bodily injury, or gore.
```

**00-before-delivery**

```text
Redraw shot 1 as a new, calm establishing shot for the same cinematic sequence, with a completely different composition. Image 1 is a continuity reference for the figure in a slate hoodie with one ochre cuff stripe, rain-lit apartment, screen palette and little translucent mint assistant. Image 2 is the unchanged next shot, a continuity reference for the desk, table lamp, mug and printer. The references are game preview captures. Paint only the widescreen picture, with no subtitles, symbols referring to input, UI overlay, title, watermarks, or copied footer. The actual game supplies captions separately.

Camera at seated eye level from across the cramped apartment, a stable, wide three-quarter view that shows the entire home work corner. The person, their hands and desk are the visual center. Establish the person and their night of work before the sequence punches in on the computers. The lone adult freelance programmer hunches quietly over the keyboard at their small apartment desk, still trying to get a project out tonight. Tired, intent expression in profile, restrained emotion. Behind the desk a large dark rainy window and a few amber windows across the street. A plain, small analog wall clock shows roughly 11:55. A little paper project sketch and cold mug under a worn amber desk lamp. The monitor at a three-quarter angle is part of the room rather than filling it. On most of its surface, a fictional code editor with a few desaturated abstract indented bars and a discrete row of three red test status cells. A genuinely small mint assistant side panel contains a thumb-sized familiar lopsided smiling green toy avatar, with a hint of digital drool, like the one in reference 1. The mascot occupies only a tiny part of the image. The screen and assistant are tools on the desk, secondary to the person and the evening atmosphere. Soft ink-blue ambient rain against one worn warm amber lamp and restrained mint screen reflection. Large readable forms, grounded voxel pixel art with the coarse stepped contours and tactile low-poly sprites in the provided captures. Strong night silhouette, quieter than shot two. Preserve the bottom 22 percent as dark quiet negative space for two lines of separately rendered game text. Full-bleed 16:9 still, no panel borders, no lettering, no row of readable keys, no brand symbols, no recognizable existing app interface.
```

**01-broken-build**

```text
From very close behind the protagonist's shoulder, low canted camera. The big screen dominates, displaying a fictitious model mascot in its own spectral mint and chalk-white rectangular frame. It is an original asymmetric translucent mint screen creature like a cracked toothy hard plastic toy: eyes roll upward into two pale half moons, an idiotic wide grin leaks luminous green digital drool in a few heavy pixel strands into the lower part of the monitor. Nonsexual grotesque puppet satire. Beside the mascot is a visibly wrecked software build in a distinct small pane: a red broken progress bar made of square lights, one red failure shape, no text. You can see the player's left hand gripping an amber-striped frayed sleeve at the rim of the keyboard. Familiar contrast of sterile mint assistant and smug automatic praise, with rage held in the human's tense shoulder. Tight composition, real room around the screen so it is obviously the user's work going wrong, not a corporate factory. Acidic mint confined mostly to the monitor, ink and narrow scarlet failures outside it.
```

**02-session-cut**

```text
Cut to the very same late-night desk, canted profile seeing the player lean close as the new paid coding service abruptly locks up a running command. The whole visual system of this fictional service is burnt orange and warm parchment. Large wide fictional terminal of pale rectangular command fragments and one half-complete chain of tiny green blocks, brutally bisected by an oversized vermilion-orange mechanical lock shutter symbol that appears suspended in the screen. Off to one side a very small original top-heavy burnt-clay ticket punch has a solid square keyhole face, depicted as a dry corporate mascot (pure geometric cube with jaw-like ticket slot, no spikes, no star). One pale billing slip comes out of the player's tiny desktop printer. Strong orange horizontal light spills over their shocked face and hand suspended above the keyboard. The shut lock and dead terminal dominate, supported by the burnt clay and cream palette. Angular condensed layout clearly invented, no text or faux letters. Never show a futuristic office or remote service gate; this is the user's own room.
```

**03-deadline**

```text
Peak rage close-up in the same developer's apartment. Freeze the moment after the adult independent developer in the dark slate utility hoodie and ochre stripe has slammed a wired computer mouse against the desktop. The mouse shell has cracked open in two large recognizable pieces, a keycap and paper twitch in air. Their hunched shoulder and furious, tired face are visible in three-quarter profile, gritted teeth, one hand balled on the work surface, no wounds. Two looming desktop screens in the upper background, one mint dimmed failed software test and one dirty orange lock light, only simple colored squares. An unread incoming message sign is a single tiny red square; no content. Hard tilted camera near the mouse at desk height, aggressive perspective, dominant scarlet spill and tiny ochre detail. Rage is personal and unglamorous, cathartic dark humor, clearly not a corporate press image. Lower edge dark for captions.
```

**04-first-training-run**

```text
The founder channels rage into a first training run. Canted low close view in the same cramped apartment, end of the night. The same tense, exhausted adult developer, dark slate hoodie with one ochre stripe along their left cuff, has shoved a bare silver compute drawer on a gritty desk. A bulky slate metal rented compute box with three horizontal teal status slits, an improvised power lead, and a violet diagnostic glass capsule sit under one harsh practical lamp, like the low-tech first-generation hardware in a voxel game. Their face is in the violet spill looking wild-eyed and grimly determined, grinning a little in disbelief as one row of cyan status lamps finally lights, fingers on the physical power switch. A mouse with a strip of tape across its shell sits back on the desk as a match cut to the previous shot. Dense close details around the central subject, side window warm dawn, theatrical contrast, a glint of cyan and dominant electric lilac. No server farm yet, one person building their own first model from a desk.
```

**05-model-or-die**

```text
The moment the developer commits to starting an AI model company. Epic full-width keyframe from behind shoulder and slightly low, the same hooded adult with an ochre cuff holds one chunky industrial breaker handle at left-center, in a plain newly rented near-empty workshop bay. One row of floor anchors or cable sockets on the ground recedes to a few simple lifting tracks on each side. Looking through the high half-raised shop door at a petrol blue dawn, 5 tiny human customer silhouettes await entry on the near sidewalk, immediately readable as people, framed by the sunless city; one distant warehouse and rooftop antennas. The founder's dark profile and scratched forearm fill the near left. They raise the switch and a streak of sharp electric violet and cyan joins the bay's warm lamp, visually declaring they control the power now. The sheer amount of empty room is dominant: a charcoal blocky loading floor full of potential before the game's machines drop into place. Pale violet edge highlights, hard black shadows, restrained tiny warning orange, strong silhouette and unhinged resolve. No title text, no war, no bombs, no catastrophe, no sleek city center, no inventory of finished machines.
```

</details>
