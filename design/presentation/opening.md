# 序章《断线》

主角原本靠给客户写程序挣钱。交活那晚，他照着编程助手的建议改了几行，没过的测试从一个变成了三个。他换了个能跑代码的工具，交活前又被封了号。他拿剩下的钱租服务器，把自己的第一个模型 ECHO 训了出来。有人付费使用 ECHO，这才有了他的模型公司。

薄荷白的对话框和赭橙色的命令行把两种工具区分开。聊天助手的头像由宽带交织成外框，终端工具用夹住命令的像素蟹。两个服务和它们的界面都是虚构的。

## 连续分镜

1. [交活前](../../game/opening/plates/00-before-delivery.webp)。雨夜，主角坐在家里的桌前赶工。墙上的钟快到十二点，薄荷色的助手缩在屏幕一角。
2. [编程助手](../../game/opening/plates/01-broken-build.webp)。从主角肩后切到屏幕特写。象牙白的宽带在笑脸外一上一下地穿过，绿色口水滴过下沿。右侧对话框下方亮着红色报错。
3. [封号](../../game/opening/plates/02-session-cut.webp)。侧切同一张桌子。测试跑到一半，陶橙色的像素蟹用带锁的钳子夹住命令行，桌边吐出一张账单。
4. [交不了活](../../game/opening/plates/03-deadline.webp)。客户催他交活，主角砸裂鼠标。助手的绿光和终端的封禁红光都还亮着。
5. [第一个模型](../../game/opening/plates/04-first-training-run.webp)。用贴胶带的鼠标接回同一张桌子。服务器指示灯逐个亮起，ECHO 跑起来了。
6. [开门营业](../../game/opening/plates/05-model-or-die.webp)。主角握住电闸，门外已经有人在等。厂房里还是空的，从这里切入游戏里的工场搭建。

玩家在标题画面选择新游戏后进入序章。每一幕都等玩家点击或轻触后再切换，右下角提示可长按空格跳过。字幕单独排版。后续可以在[镜头清单](../../game/opening/shots.gd)中用 Ogg Theora 片段替换单幕插画，保留同样的操作方式。

新开或重开正常存档在序章之后进入工场搭建。从标题画面继续游戏或读取 L01–L07 的存档，也会播放这段演出。底座、机架、塔顶阵列、智能设备、研究台、资金库、收银台和接入闸按当前工场实际配置落装。付费用户、候补用户和 Agent 按各自规模入场。顶栏以稳定的单位和字号升到结算离线收益后的数值。订单栏从右侧滑入，营业栏从底边滑入，工场视窗随之让出空间。演出结束后恢复操作和计时。

<details>
<summary>插画生成提示词</summary>

六张插画使用内置 ImageGen，按原构图转为 WebP。引入幕以编程助手和封号两幕的实机截图为连续性参考。这两幕的新版各以上一版实机截图为底图，其余三幕沿用共享美术要求和各自的场景段落。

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
Use case: illustration-story. Edit the 16:9 in-game voxel illustration in the reference for the second shot of an original satire about model companies. Reference is a game capture: use its scene as the base only, render a clean full-bleed panel with no captions and no game overlays. Keep the same rainy apartment, artist's point of view tilted over the same left shoulder, human developer posture and ochre cuff, keyboard, monitor position, amber desk lighting, rough voxels and strong hard pixel clusters. Retain the dark bottom 22 percent for engine-rendered subtitles. Redesign only the contents of the monitor so it strongly reads as a general purpose AI CHAT ASSISTANT rather than game creature art. At center is a big recognizable mint/ivory avatar with the same grotesque ear-to-ear grin, two eyes rolled up and green digital drool. Replace the ear and shiny crystal animal outline. The head is a round chat balloon made of three thick off-white curved ceramic segments separated by visible big seams, wrapping like a single open coil around a mint center. One segment ends in an angled little speech-bubble tail. Three curved pieces forming an original uneven open silhouette, no closed flower, no hexagon, no interlocking bands, no sixfold knot, no real trademark. Inside this clearly readable ring, exaggerate the previous mascot's rolling eyes and dripping grin. Surround the avatar with distinct turns of a chat, two small offset cream/white rectangular speech cards to the right against dark green, a pale empty composer pill and subtle mint cursor near the bottom of the monitor. Keep the red failed-test mark with a tiny progress bar as a contrasting inset, secondary to the avatar. Chat cards are original simplified pixel props using short abstract bars, never duplicate a real product's screen. Use ivory white and familiar jade mint as the main combination plus the small red fault. The ring, human figure, and chat elements should be legible at thumbnail size. No words, numbers, branding, existing logo, watermark, subtitles, or prompt hint.
```

头像外框调整提示词

```text
Use case: localized edit, 16:9 game cinematic still, pixel voxel art. The attached game screenshot is the full visual reference. Repaint ONLY the large mint assistant avatar's white outer frame on the monitor, keeping its same size and location. Keep its EXACT distinctive green face with rolled-up white eyes, toothy vacant grin and long drips of glowing pixel drool. Keep the rest of the scene as close to the reference as possible: developer, hands, lamp, apartment, monitor border, right-side speech bubbles, red test failure, compose field. The subtitles and space-bar hint in the reference are game UI; erase both lines and the hint from the bottom in the output, so the bottom 22 percent is clean dark art for separately composited captions. No new writing anywhere.

Design an original braided frame. Replace the four detached ivory arcs and speech-bubble tail with three continuous broad flat straps of pale ivory/seafoam that visibly weave into each other around the perimeter of the face. Draw a clear over-under crossing at the top, a second at lower left, and a third at lower right: in each crossing the upper strap must visibly interrupt and cast a thin green-tinted shadow over the strap that passes behind. A legible braid, not disconnected fragments or concentric rings, set in a slightly asymmetric rounded triangle/droplet silhouette. Let the joint on the lower right hang a bit longer and bend around the face. Limit the design to three broad straps and three crossings at an uneven spacing. Leave the center completely open for the full face and the front teeth and drool to be unobstructed; drool may spill over its lower edge. Match gently stepped, close-packed pale ceramic pixel clusters at the same local scale as the rest of the art. The shape evokes the idea of an interlaced AI insignia. Use an independently drawn three-part contour, no sixfold rosette, no hexagonal hub, no exact corporate logo or trademark. Strong silhouette at thumbnail size, real woven depth. Do not put braiding in any other part of the monitor.
```

**02-session-cut**

```text
Use case: illustration-story. Edit this 16:9 game-rendered reference to improve the recognition of the terracotta TERMINAL CODING AGENT in the third shot of an original voxel satire. The reference is a game capture: use its scene as the base, produce clean standalone art without subtitle or input-hint overlays. Retain the left profile of the same shocked adult with dark hoodie and ochre cuff, original desk and keyboard, the monitor perspective, tabletop printer actively spitting out a bill, rainy apartment, night lighting, bold coarse blocky game pixel art. Bottom 22 percent quietly dark for subtitles. Replace the generic big sci-fi lock wall and tiny punch-stamp cube WITH a visually unmistakable vintage programming command terminal. Large charcoal terminal with warm ivory monospaced groups of square blocks, two or three relatively distinct command prompt chevrons, progress dots and a terracotta box with a semivisible command log interrupted halfway; a crisp row of green test ticks ends in a cinnabar square padlock status icon. Keep lock clear in the right corner, do not obscure the terminal or the character. Center of the monitor is its terracotta orange pixel mascot, bright and legible, occupying about a third of the display. It is an ORIGINAL crustacean-like desktop debugging brick, built with a stepped terracotta top in a low wide body, two dark square eyes, warm salmon pixels in its underside, short uneven feet, and ONE big off-center clamp with a black square keyhole where it shuts across the halted command. Its opposite side has a small open receipt slot. Small inverted slate shape above it implies an error badge. This uneven shell-and-clamp silhouette has no relation to any official mascot sprite outline or logo. Use warm parchment whites, soft burnt clay lettering blocks, terracotta/coral, charcoal, only a few true red and green indicators. Make the distinctive terminal and small 8-bit orange creature memorable, avoid dramatic orange saturation filling the entire screen. Content is an original abstract visual, no real brand, real mascot sprites, radial burst, legible words or numbers, product screenshot, or watermark.
```

终端顶栏清理提示词

```text
Make a tiny localized cleanup in the attached 16:9 pixel art. Remove the alphabetic lettering in the long dark strip across the top of the laptop monitor. Fill its area with the same blank flat dark pixels as the rest of that narrow header strip. Keep the small chevron and neutral rectangles at its left and the four green ticks and red status icon at far right. The middle of the strip should be completely empty, with no shapes or writing. Keep the layout, frame, characters, pose, pixel cluster scale, colors, orange crab on the monitor and the lower dark area pixel-for-pixel as close as possible to the reference. Return clean full-bleed art at the same aspect ratio.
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
