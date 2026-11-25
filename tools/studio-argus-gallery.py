"""Package the ARGUS Godot replay as a pixel-exact gallery and WebP."""
import argparse
import json
from pathlib import Path
from shutil import copyfile
from tempfile import TemporaryDirectory

from PIL import Image, ImageDraw, ImageFont

TITLES = (
    "营业 · 订户绕行", "暂停 · 候补区排队", "扩容 · 吊装到顶层",
    "恢复接入 · 新订户从空中落进外圈", "涨费 · 收银出单", "开工 · 压头扣住试件",
    "运行 · 算力锁定与紫流", "交付 · 智能片落入档架", "旋转 · 观察另一侧结构",
    "缩放 · 读设备与人群", "进化 · 发布研究占用夹具", "发布 · PROMETHEUS 上线",
)
CAMERA = (16, 89, 816, 549)


def font(size):
    for candidate in (
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/System/Library/Fonts/STHeiti Medium.ttc",
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
        "C:/Windows/Fonts/msyh.ttc",
    ):
        if Path(candidate).is_file():
            return ImageFont.truetype(candidate, size)
    raise RuntimeError("请安装一款支持中文的系统字体。")


def package(source, output):
    document = json.loads((source / "states.json").read_text())
    states = document["states"]
    assert len(states) == len(TITLES), "Key states differ from gallery labels"
    output.mkdir(parents=True, exist_ok=True)
    copyfile(source / "states.json", output / "states.json")
    for state in document.get("large_window", []):
        filename = state["file"]
        copyfile(source / filename, output / filename)
    panel_width = 800
    gutter, row = 20, 520
    gallery = Image.new("RGB", (panel_width*2+gutter*3,row*6+gutter), "#19242e")
    draw = ImageDraw.Draw(gallery)
    heading = font(26)
    index_font = font(20)
    for index, (state, title) in enumerate(zip(states,TITLES)):
        filename = state["file"]
        copyfile(source / filename, output / filename)
        x = gutter+(index%2)*(gutter+panel_width)
        y = gutter+(index//2)*row
        draw.text((x+2,y+3), f"{index+1:02}", fill="#7dd0b7", font=index_font)
        draw.text((x+48,y), title, fill="#f1e2c4", font=heading)
        with Image.open(source / filename) as frame:
            assert frame.size == (1152,648), filename
            gallery.paste(frame.crop(CAMERA),(x,y+38))
    gallery.save(output / "state-gallery.png", optimize=True)

    frames = []
    for index in range(document["frames"]):
        with Image.open(source / "frames" / f"{index:03d}.png") as frame:
            frames.append(frame.convert("RGB"))
    with TemporaryDirectory(dir=output) as temporary:
        movie = Path(temporary) / "argus-shift.webp"
        frames[0].save(movie, save_all=True, append_images=frames[1:],
                       duration=1000//document["fps"], loop=0, quality=86, method=4)
        movie.replace(output / movie.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("output",type=Path)
    args = parser.parse_args()
    package(args.source,args.output)
