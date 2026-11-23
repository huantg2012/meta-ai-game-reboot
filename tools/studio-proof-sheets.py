"""Make paired, native-pixel scene comparisons from the Godot capture and its snapshots."""
import argparse
import json
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "design/presentation/godot"
CATALOG = ROOT / "game/data/round-02.json"
# The capture scene opens at 1152 × 648; its 400 × 230 camera is shown at exactly 2×.
CAMERA = (16, 89, 816, 549)
CELL = 800
MARGIN = 40
GAP = 24
HEAD = 124
ROW = 575
DARK = "#16272e"
PALE = "#eee2c5"
SOFT = "#adc1bb"
RULE = "#486168"
MINT = "#96d6bd"
LILAC = "#d4b7d3"
GOLD = "#fad098"
FOCUS = ("market", "egg", "strike", "meter", "agent1", "agent2", "charter", "audit", "census", "agent5")


def font_path():
    choices = [
        os.environ.get("STUDIO_PROOF_FONT"),
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/System/Library/Fonts/STHeiti Medium.ttc",
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
        "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
        "C:/Windows/Fonts/msyh.ttc",
    ]
    for path in choices:
        if path and Path(path).is_file():
            return path
    raise SystemExit("请将 STUDIO_PROOF_FONT 指向支持中文的 TrueType 或 OpenType 字体。")


def number(value, digits=2):
    for scale, suffix in ((1e16, "京"), (1e12, "万亿"), (1e8, "亿"), (1e4, "万"), (1, "")):
        if abs(value) >= scale or scale == 1:
            result = f"{value / scale:.{digits}f}".rstrip("0").rstrip(".") if digits else f"{value / scale:.0f}"
            return result + suffix


def trade_metrics(level, r):
    humans = f"付费人类 {number(r['humans'])}"
    rate = f"实收 {number(r['revenue'])}／分"
    if level in (1, 2):
        return f"{humans}    ·    {rate}"
    if level == 3:
        return f"{humans}    ·    人类会费 {number(r['fee'], 4)}／席／分"
    if level == 4:
        return f"服务占用 {number(r['used'])}    ·    {rate}"
    if level in (5, 6, 10):
        gen = {5: 1, 6: 2, 10: 5}[level]
        parent = humans if gen == 1 else f"实付 A{gen-1} {number(r['agent_counts'][gen-2])}"
        return f"{parent}    ·    实付 A{gen} {number(r['agent_counts'][gen-1])}"
    if level == 7:
        return f"{humans}    ·    进化所需智力 {number(r['min_iq'])}"
    if level == 8:
        return f"A3 单席占用 {number(r['a3_load'], 3)}    ·    A3 会费 {number(r['a3_fee'], 3)}／席／分"
    return f"候补 {number(r['pending'])}    ·    {humans}"


def paired_rows(level, states, focus_name, compute_name):
    study_name = states["lab"]["job"]["name"]
    result = [(compute_name, "", "after", "营业中", "扩容后", "capacity", MINT),
              (focus_name, "order", "trade", "成交前", "成交后", "trade", GOLD)]
    if level == 2:
        result.append(("政策恢复", "half", "recovery", "90 秒 · 第六批", "180 秒 · 全员复原", "policy", GOLD))
    if level == 9:
        result.append(("人类接入", "trade", "admit", "新接入已暂停", "恢复接入后", "trade", GOLD))
        result.append(("替身再保险 · 独立重放", "a4-ready", "a4", "已留足余量", "A4 自付后", "agent4", GOLD))
    result.append((study_name, "lab", "learned", "实验运行中", "研究已完成", "study", LILAC))
    if level < 10:
        result.append(("模型发布", "publish", "next", "进化研究中", "新代上线", "evolution", MINT))
    return result


def caption(kind, level, r):
    if kind == "capacity" and level == 8:
        return f"总算力 {number(r['capacity'])}    ·    空闲 {number(r['free'])}    ·    实付 A3 {number(r['agent_counts'][2])}"
    if kind == "agent4":
        return f"实付 A3 {number(r['agent_counts'][2])}    ·    实付 A4 {number(r['agent_counts'][3])}    ·    实收 {number(r['revenue'])}／分"
    if kind == "capacity":
        return f"总算力 {number(r['capacity'])}    ·    空闲 {number(r['free'])}    ·    候补 {number(r['pending'])}"
    if kind in ("trade", "policy"):
        return trade_metrics(level, r)
    if kind == "study":
        return f"智力 {number(r['iq'])}    ·    科研锁定 {number(r['locked'])}    ·    实收 {number(r['revenue'])}／分"
    return f"{r['model']}    ·    智力 {number(r['iq'])}    ·    科研锁定 {number(r['locked'])}"


def write_stage(source, output, level, stage, records, items, fonts):
    stem = f"{level:02d}-{stage['name'].lower()}"
    states = {}
    for r in records:
        basename = Path(r["image"]).stem
        if basename == stem or basename.startswith(stem+"-"):
            states[basename[len(stem):].lstrip("-")] = r
    key = stage["id"] + "/BUY/"
    pairs = paired_rows(level, states, items[key+FOCUS[level-1]], items[key+("stellar" if level == 10 else "rack")])
    used = {suffix for _, left, right, *_ in pairs for suffix in (left, right)}
    if set(states) != used:
        raise ValueError(f"{stem} 的采样状态不全或有未编入图版的新状态。")
    sheet = Image.new("RGB", (2 * CELL + 2 * MARGIN + GAP, HEAD + ROW * len(pairs) + 11), DARK)
    d = ImageDraw.Draw(sheet)
    d.text((MARGIN, 18), f"L{level:02d}   {stage['name']}   ·   {stage['meaning']['gloss']}", font=fonts[44], fill=PALE)
    footer = "终代维持经营；第五代付款人可继续增长" if level == 10 else "每行对照同一操作，最后一行展示真实发布"
    d.text((MARGIN, 81), footer, font=fonts[22], fill=SOFT)
    for idx, (label, left, right, a, b, kind, tint) in enumerate(pairs):
        top = HEAD + idx * ROW
        d.line((MARGIN, top, sheet.width - MARGIN, top), fill=RULE, width=2)
        for col, (suffix, title) in enumerate(((left, a), (right, b))):
            r = states[suffix]
            x = MARGIN + col * (CELL + GAP)
            d.rectangle((x, top+17, x+4, top+44), fill=tint)
            d.text((x+14, top+10), f"{label}  /  {title}", font=fonts[28], fill=PALE)
            with Image.open(source / r["image"]) as frame:
                if frame.size != (1152, 648):
                    raise ValueError(f"{r['image']} 的尺寸为 {frame.size}，请使用标准窗口录制的场景帧。")
                sheet.paste(frame.crop(CAMERA).convert("RGB"), (x, top + 58))
            metric = caption(kind, level, r)
            if d.textlength(metric, font=fonts[23]) > CELL:
                raise ValueError(f"{r['image']} 的图注超出栏宽。")
            d.text((x, top+527), metric, font=fonts[23], fill=tint)
    sheet.save(output / f"{stem}.png", optimize=True)


def write_operating_scenes(source, output, stages, fonts):
    scenes = [
        (1, "after", "第一组扩容机柜插入轨道"),
        (2, "recovery", "停付席恢复付费，收银票据继续入柜"),
        (3, "trade", "校勘席扩张，收银台加装封签"),
        (4, "learned", "风冷机柜上架，智力核心保留研究增量"),
        (5, "trade", "第一批双轮 A1 自付"),
        (6, "trade", "三足 A2 在相邻工位自付"),
        (7, "trade", "双风扇液冷柜与多组实付终端"),
        (7, "learned", "同一设施内完成规则可执行化"),
    ]
    header = 64
    row_height = header + CAMERA[3] - CAMERA[1] + GAP
    sheet = Image.new("RGB", (2 * CELL + 3 * GAP, 4 * row_height + GAP), DARK)
    draw = ImageDraw.Draw(sheet)
    for index, (level, state, action) in enumerate(scenes):
        name = stages[level - 1]["name"]
        x = GAP + (index % 2) * (CELL + GAP)
        y = GAP + (index // 2) * row_height
        draw.text((x, y + 6), f"L{level:02d}  {name}", font=fonts[28], fill=MINT)
        draw.text((x + CELL, y + 8), action, font=fonts[23], fill=PALE, anchor="rt")
        with Image.open(source / f"{level:02d}-{name.lower()}-{state}.png") as frame:
            sheet.paste(frame.crop(CAMERA), (x, y + header))
    sheet.save(output / "01-07-shared-facility.png", optimize=True)


def write_workplace_reel(frames, output):
    images = []
    for index in range(420):
        with Image.open(frames / f"{index:03d}.png") as frame:
            images.append(frame.convert("RGB"))
    images[0].save(output, save_all=True, append_images=images[1:],
                   duration=100, loop=0, lossless=True, method=3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--output", type=Path, help="默认写入采样目录下的 sheets")
    parser.add_argument("--workplace-frames", type=Path, help="将 --capture-workplaces 的 420 帧编成实机录像")
    args = parser.parse_args()
    out = args.output or args.source / "sheets"
    out.mkdir(parents=True, exist_ok=True)
    records = json.loads((args.source / "samples.json").read_text())
    names = [row["image"] for row in records]
    if len(set(names)) != len(names):
        raise ValueError("采样清单含重复图名。")
    rules = json.loads(CATALOG.read_text())
    items = {entry["id"]: entry["name"] for entry in rules["purchases"]}
    font = font_path()
    fonts = {size: ImageFont.truetype(font, size) for size in (22, 23, 28, 44)}
    for level, stage in enumerate(rules["stages"], 1):
        write_stage(args.source, out, level, stage, records, items, fonts)
    write_operating_scenes(args.source, out, rules["stages"], fonts)
    if args.workplace_frames:
        write_workplace_reel(args.workplace_frames, args.source / "shared-facility.webp")
    print(f"已编入 {len(names)} 个真实状态，写入十代图版与 L01～L07 共用设施总览。")


if __name__ == "__main__":
    main()
