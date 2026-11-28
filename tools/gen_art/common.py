"""Shared drawing helpers for the NEBULA original art pipeline."""
from __future__ import annotations

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LAYERS = ROOT / 'art-source' / 'gimp' / 'layers'
EXPORTS = ROOT / 'art-source' / 'exports'
GAME_ASSETS = ROOT / 'game' / 'assets'
WEB_ASSETS = ROOT / 'web' / 'public' / 'assets'

FONT_SANS = 'C:/Windows/Fonts/segoeui.ttf'
FONT_SANS_BOLD = 'C:/Windows/Fonts/segoeuib.ttf'
FONT_MONO = 'C:/Windows/Fonts/consola.ttf'
FONT_MONO_BOLD = 'C:/Windows/Fonts/consolab.ttf'
FONT_DISPLAY = 'C:/Windows/Fonts/bahnschrift.ttf'

PALETTE = {
    'void': '#05080f',
    'hull': '#0b1a2a',
    'steel': '#2a3b4d',
    'steel_light': '#456179',
    'cyan': '#63d6c4',
    'amber': '#f2b544',
    'green': '#8fe36a',
    'violet': '#9c7bff',
    'coral': '#ff7a59',
    'paper': '#e8eef5',
}


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default(size)


def hex_rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip('#')
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))  # type: ignore[return-value]


def mix(a: str, b: str, t: float) -> tuple[int, int, int]:
    ca, cb = hex_rgb(a), hex_rgb(b)
    return tuple(round(ca[i] + (cb[i] - ca[i]) * t) for i in range(3))


def rgba(color: str | tuple[int, int, int], alpha: int = 255) -> tuple[int, int, int, int]:
    c = hex_rgb(color) if isinstance(color, str) else color
    return (c[0], c[1], c[2], alpha)


def vertical_gradient(size: tuple[int, int], top: str, bottom: str) -> Image.Image:
    w, h = size
    base = Image.new('RGB', (1, h))
    px = base.load()
    for y in range(h):
        px[0, y] = mix(top, bottom, y / max(1, h - 1))
    return base.resize((w, h), Image.Resampling.BILINEAR).convert('RGBA')


def radial_gradient(size: tuple[int, int], inner: str, outer: str, center=(0.5, 0.5), radius=0.8) -> Image.Image:
    w, h = size
    ys, xs = np.mgrid[0:h, 0:w]
    cx, cy = center[0] * w, center[1] * h
    d = np.sqrt(((xs - cx) / (w * radius)) ** 2 + ((ys - cy) / (h * radius)) ** 2)
    d = np.clip(d, 0, 1)
    ci, co = np.array(hex_rgb(inner)), np.array(hex_rgb(outer))
    arr = ci[None, None, :] * (1 - d[..., None]) + co[None, None, :] * d[..., None]
    alpha = np.full((h, w, 1), 255)
    return Image.fromarray(np.concatenate([arr, alpha], axis=2).astype(np.uint8), 'RGBA')


def add_noise(img: Image.Image, amount: float = 6.0, seed: int = 7) -> Image.Image:
    rng = np.random.default_rng(seed)
    arr = np.asarray(img.convert('RGBA')).astype(np.int16)
    noise = rng.normal(0, amount, (arr.shape[0], arr.shape[1], 1))
    arr[:, :, :3] = np.clip(arr[:, :, :3] + noise, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), 'RGBA')


def glow(layer: Image.Image, radius: float = 12, strength: float = 1.2) -> Image.Image:
    blurred = layer.filter(ImageFilter.GaussianBlur(radius))
    return Image.eval(blurred, lambda v: min(255, int(v * strength)))


def vignette(img: Image.Image, strength: float = 0.55) -> Image.Image:
    w, h = img.size
    ys, xs = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xs - w / 2) / (w / 2)) ** 2 + ((ys - h / 2) / (h / 2)) ** 2) / 1.414
    mask = np.clip(1 - strength * (d ** 2), 0, 1)[..., None]
    arr = np.asarray(img.convert('RGBA')).astype(np.float32)
    arr[:, :, :3] *= mask
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGBA')


def starfield(img: Image.Image, count: int = 260, seed: int = 11, brightness: int = 190) -> Image.Image:
    rng = random.Random(seed)
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    for _ in range(count):
        x, y = rng.uniform(0, w), rng.uniform(0, h * 0.8)
        r = rng.choice([0, 0, 0, 1, 1, 2])
        a = rng.randint(60, brightness)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(230, 240, 255, a))
    return Image.alpha_composite(img, layer)


def scanlines(img: Image.Image, step: int = 4, alpha: int = 18) -> Image.Image:
    w, h = img.size
    layer = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for y in range(0, h, step):
        d.line([(0, y), (w, y)], fill=(0, 0, 0, alpha))
    return Image.alpha_composite(img, layer)


def rounded_panel(size: tuple[int, int], fill: str = '#0b1a2a', border: str = '#2a3b4d', radius: int = 12,
                  border_width: int = 2, alpha: int = 235) -> Image.Image:
    w, h = size
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=rgba(fill, alpha), outline=rgba(border, 255),
                        width=border_width)
    return img


def text_width(draw: ImageDraw.ImageDraw, text: str, f: ImageFont.FreeTypeFont) -> int:
    box = draw.textbbox((0, 0), text, font=f)
    return box[2] - box[0]


def draw_centered(draw: ImageDraw.ImageDraw, xy, text: str, f, fill):
    box = draw.textbbox((0, 0), text, font=f)
    w, h = box[2] - box[0], box[3] - box[1]
    draw.text((xy[0] - w / 2 - box[0], xy[1] - h / 2 - box[1]), text, font=f, fill=fill)


def flatten(img: Image.Image, bg: str = '#04070d') -> Image.Image:
    """Composite semi-transparent draws onto an opaque base so PNGs keep intended colour."""
    base = Image.new('RGBA', img.size, rgba(bg))
    return Image.alpha_composite(base, img.convert('RGBA'))


def save(img: Image.Image, *paths: Path) -> None:
    for p in paths:
        p.parent.mkdir(parents=True, exist_ok=True)
        img.save(p)


def save_layers(name: str, layers: dict[str, Image.Image]) -> Path:
    """Persist each art layer as PNG so GIMP can assemble a real .xcf source."""
    target = LAYERS / name
    target.mkdir(parents=True, exist_ok=True)
    for idx, (layer_name, image) in enumerate(layers.items()):
        image.save(target / f'{idx:02d}_{layer_name}.png')
    return target
