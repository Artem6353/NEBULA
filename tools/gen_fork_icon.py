from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
IMAGE = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
DRAW = ImageDraw.Draw(IMAGE)
CYAN = (111, 227, 210, 255)
DRAW.line([(11, 3), (11, 16)], fill=CYAN, width=2)
DRAW.line([(21, 3), (21, 16)], fill=CYAN, width=2)
DRAW.arc([11, 10, 21, 22], start=0, end=180, fill=CYAN, width=2)
DRAW.line([(16, 20), (16, 27)], fill=CYAN, width=2)
DRAW.ellipse([14, 26, 18, 30], fill=CYAN)
IMAGE = IMAGE.resize((128, 128), Image.Resampling.NEAREST)

for relative in (
    "web/public/assets/icons/fork.png",
    "art-source/exports/icons/fork.png",
):
    target = ROOT / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    IMAGE.save(target)
    print(f"wrote {target}")
