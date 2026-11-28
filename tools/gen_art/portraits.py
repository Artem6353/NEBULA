"""Crew dossier portraits: geometric bust silhouettes per character, not copied faces."""
from __future__ import annotations

import json
import math
import random

from PIL import Image, ImageDraw, ImageFilter

from .common import (EXPORTS, FONT_DISPLAY, FONT_MONO, FONT_MONO_BOLD, FONT_SANS, FONT_SANS_BOLD, GAME_ASSETS,
                     ROOT, WEB_ASSETS, add_noise, flatten, font, glow, hex_rgb, mix, rgba, scanlines, text_width,
                     vertical_gradient, vignette)

W, H = 640, 800


def portrait(char: dict) -> Image.Image:
    accent = char.get('accent', '#63d6c4')
    rng = random.Random(char['id'])
    img = vertical_gradient((W, H), '#0d1b2a', '#04070d')
    d = ImageDraw.Draw(img)

    # sensor grid
    for x in range(0, W, 40):
        d.line((x, 0, x, H), fill=(255, 255, 255, 6))
    for y in range(0, H, 40):
        d.line((0, y, W, y), fill=(255, 255, 255, 6))

    # halo
    halo = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    for r in range(300, 0, -10):
        a = int(2 + 26 * (1 - r / 300))
        hd.ellipse((W / 2 - r, 330 - r, W / 2 + r, 330 + r), fill=rgba(accent, a))
    img = Image.alpha_composite(img, halo.filter(ImageFilter.GaussianBlur(18)))

    # bust silhouette
    sil = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sil)
    base_y = 700
    sd.polygon([(120, base_y), (160, 560), (250, 500), (390, 500), (480, 560), (520, base_y)], fill=(8, 16, 26, 255))
    sd.ellipse((230, 300, 410, 500), fill=(8, 16, 26, 255))
    sd.ellipse((248, 330, 392, 486), fill=rgba(mix(accent, '#0d1b2a', 0.72)))
    sd.polygon([(250, 500), (390, 500), (410, 560), (230, 560)], fill=rgba(mix(accent, '#0d1b2a', 0.82)))
    img = Image.alpha_composite(img, sil)

    d = ImageDraw.Draw(img)
    # visor glint + suit seams
    d.arc((270, 350, 370, 450), 200, 340, fill=rgba(accent, 220), width=5)
    d.line((260, 470, 260, 700), fill=rgba(accent, 90), width=3)
    d.line((380, 470, 380, 700), fill=rgba(accent, 90), width=3)
    d.line((300, 620, 340, 620), fill=rgba(accent, 140), width=4)
    d.line((300, 650, 340, 650), fill=rgba(accent, 80), width=4)
    d.ellipse((310, 520, 330, 540), fill=rgba('#f2b544'))

    # identity block
    d.rectangle((0, H - 190, W, H), fill=(4, 8, 14, 235))
    d.line((0, H - 190, W, H - 190), fill=rgba(accent, 200), width=3)
    name = char['name']['en'].upper()
    d.text((40, H - 160), name, font=font(FONT_DISPLAY, 46), fill=rgba('#e8eef5'))
    d.text((42, H - 106), char['role']['en'].upper(), font=font(FONT_MONO, 18), fill=rgba('#8aa0b8'))
    d.text((42, H - 76), f"CREW ID  //  {char['id'].upper()}", font=font(FONT_MONO, 16), fill=rgba(accent, 200))
    status = char['status']['en'].upper()
    tw = text_width(d, status, font(FONT_MONO_BOLD, 15))
    d.rounded_rectangle((W - 50 - tw - 24, H - 158, W - 42, H - 128), radius=8, outline=rgba(accent, 180), width=2)
    d.text((W - 50 - tw - 12, H - 150), status, font=font(FONT_MONO_BOLD, 15), fill=rgba(accent, 230))

    # barcode
    for i in range(38):
        x = 40 + i * 6
        h = rng.randint(10, 26)
        d.line((x, 40, x, 40 + h), fill=rgba('#8aa0b8', 110), width=rng.choice([1, 2, 3]))

    img = flatten(img)
    img = add_noise(img, 5, seed=hash(char['id']) % 1000)
    img = scanlines(img, 5, 12)
    img = vignette(img, 0.5)
    return img


def main() -> None:
    chars = json.loads((ROOT / 'content' / 'characters.json').read_text(encoding='utf-8'))
    for char in chars:
        img = portrait(char)
        save_name = f"{char['id']}.png"
        (EXPORTS / 'portraits').mkdir(parents=True, exist_ok=True)
        img.save(EXPORTS / 'portraits' / save_name)
        (GAME_ASSETS / 'sprites' / 'portraits').mkdir(parents=True, exist_ok=True)
        img.save(GAME_ASSETS / 'sprites' / 'portraits' / save_name)
        (WEB_ASSETS / 'portraits').mkdir(parents=True, exist_ok=True)
        img.save(WEB_ASSETS / 'portraits' / save_name)
    print(f'portraits written: {len(chars)}')

if __name__ == '__main__':
    main()
