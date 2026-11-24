"""Record one fixed-camera comparison of the three revised intelligence installations."""
import argparse
import os
from pathlib import Path
from shutil import which
from subprocess import run
from tempfile import TemporaryDirectory

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
GODOT_MAC = "/Applications/Godot.app/Contents/MacOS/Godot"
DEFAULT_OUTPUT = ROOT / "design/presentation/godot/objects/intelligence-operation.webp"
LABELS = ("L03  ARGUS  ·  底片比对", "L06  HYDRA  ·  一束分两路", "L07  THEMIS  ·  双束寻址")


def record(output):
    godot = os.environ.get("GODOT_BIN") or which("godot") or GODOT_MAC
    font = ImageFont.truetype(next(font for font in (
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
        "C:/Windows/Fonts/msyh.ttc",
    ) if Path(font).exists()), 22)
    with TemporaryDirectory() as directory:
        run([godot, "--path", str(ROOT / "game"), "--resolution", "960x540",
             "res://preview/objects/crowd_range.tscn", "--", "--intelligence-silhouettes",
             "--capture-intelligence-frames", directory], check=True)
        frames = []
        for step in range(48):
            shots = []
            for stage in (3, 6, 7):
                with Image.open(Path(directory) / f"L{stage:02}-{step:02}.png") as shot:
                    shots.append(shot.convert("RGB").resize((2*shot.width, 2*shot.height), Image.Resampling.NEAREST))
            width, height = shots[0].size
            canvas = Image.new("RGB", (3*width+48, height+62), "#13232e")
            draw = ImageDraw.Draw(canvas)
            for index, shot in enumerate(shots):
                x = 12 + index*(width+12)
                draw.text((x+2, 8), LABELS[index], fill="#efe2c3", font=font)
                canvas.paste(shot, (x, 48))
            frames.append(canvas)
        frames[0].save(output, format="WEBP", save_all=True, append_images=frames[1:],
                       duration=80, loop=0, lossless=True, method=4)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", nargs="?", type=Path, default=DEFAULT_OUTPUT)
    record(parser.parse_args().output)
