"""Compose review plates and native-rendered animation previews from Godot captures."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(sys.argv[1])
ROUTES = ("terrain", "incarnation", "authority")
STAGES = ("ECHO", "HERMES", "ARGUS", "PROMETHEUS", "TALOS", "HYDRA", "THEMIS", "MIMIR", "ATLAS", "ALEPH")
MOTIONS = ("expand", "derive", "research", "release")
NATIVE_SIZE = (1280, 800)
ART = (0, 118, 1280, 662)
BACK = "#131620"
TYPE = "#f8eddf"
FONT = ImageFont.load_default(size=17)


def open_capture(path):
    with Image.open(path) as image:
        if image.size != NATIVE_SIZE:
            raise ValueError(f"{path}: expected 1280×800 capture")
        return image.convert("RGB")


def plate(rows, cols, width, height):
    return Image.new("RGB", (12 + cols * (width + 12), 12 + rows * (height + 37)), BACK)


def paste(sheet, row, col, width, height, image, text):
    x, y = 12 + col * (width + 12), 10 + row * (height + 37)
    ImageDraw.Draw(sheet).text((x, y), text, TYPE, font=FONT)
    sheet.paste(image.resize((width, height), Image.Resampling.LANCZOS), (x, y + 24))


sheet = plate(3, 3, 480, 204)
for row, route in enumerate(ROUTES):
    route_sheet = plate(2, 5, 312, 133)
    for stage, name in enumerate(STAGES, start=1):
        image = open_capture(OUT / f"{route}-{stage:02}.png").crop(ART)
        paste(route_sheet, (stage-1)//5, (stage-1)%5, 312, 133, image, f"L{stage:02}    {name}")
        if stage in (1, 6, 10):
            paste(sheet, row, (1, 6, 10).index(stage), 480, 204, image, f"{'ABC'[row]}    L{stage:02}    {name}")
    route_sheet.save(OUT / f"{route}-scale.png", optimize=True)

sheet.save(OUT / "comparison.png", optimize=True)

for motion in MOTIONS:
    sets = [sorted((OUT / f"{route}-{motion}").glob("*.png")) for route in ROUTES]
    if any(len(sequence) != 24 for sequence in sets):
        raise ValueError(f"{motion}: expected three sets of 24 frames")
    animation = []
    for group in zip(*sets, strict=True):
        frame = plate(3, 1, 640, 272)
        for row, capture in enumerate(group):
            image = open_capture(capture).crop(ART)
            paste(frame, row, 0, 640, 272, image, "ABC"[row])
        animation.append(frame)
    animation[0].save(
        OUT / f"{motion}.webp", save_all=True, append_images=animation[1:],
        duration=[111] * 23 + [1000], loop=0, quality=87, method=4,
    )
