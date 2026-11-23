"""Package captured Godot frames into an offline review page and comparison sheet."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(sys.argv[1])
SOURCE = Path(__file__).with_name("review-template.html")
MODES = ("facility", "network", "dispatch")
STAGES = ("ECHO", "HYDRA", "ALEPH")
ACTIONS = ("expand", "growth", "research", "publish")

for mode in MODES:
    for action in ACTIONS:
        frames = sorted((OUT / f"{mode}-{action}").glob("*.png"))
        if len(frames) != 25:
            raise ValueError(f"{mode}-{action}: expected 25 captured frames")
        images = []
        for frame in frames:
            with Image.open(frame) as source:
                images.append(source.convert("RGB"))
        images[0].save(
            OUT / f"{mode}-{action}.webp",
            save_all=True,
            append_images=images[1:],
            duration=[83] * 24 + [1100],
            loop=0,
            quality=84,
            method=4,
        )

dark = "#0e141c"
crop = (18, 184, 1262, 675)
width = 504
height = round(width * (crop[3] - crop[1]) / (crop[2] - crop[0]))
sheet = Image.new("RGB", (3 * width + 66, 3 * (height + 15) + 39), dark)
draw = ImageDraw.Draw(sheet)
font = ImageFont.load_default(size=18)
for row, mode in enumerate(MODES):
    for col, stage in enumerate(STAGES):
        with Image.open(OUT / f"{mode}-{stage}.png") as source:
            if source.size != (1280, 800):
                raise ValueError(f"{mode}-{stage}: expected 1280×800 capture")
            # The contact sheet crops the shared UI. The review page shows full frames.
            art = source.crop(crop).resize((width, height), Image.Resampling.LANCZOS)
        x, y = 25 + col * (width + 8), 36 + row * (height + 15)
        sheet.paste(art, (x, y))
        if row == 0:
            draw.text((x, 10), stage, font=font, fill="#f2f6fc")
        if col == 0:
            draw.text((7, y + 6), "ABC"[row], font=font, fill="#f2f6fc")
sheet.save(OUT / "comparison.png", optimize=True)
(OUT / "review.html").write_text(SOURCE.read_text(encoding="utf-8"), encoding="utf-8")
