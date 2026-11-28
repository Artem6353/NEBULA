"""Icons, textures, logo, social card — original vector-style art drawn with Pillow."""
from __future__ import annotations

import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from .common import (EXPORTS, FONT_DISPLAY, FONT_MONO, FONT_MONO_BOLD, FONT_SANS, FONT_SANS_BOLD,
                     GAME_ASSETS, PALETTE, WEB_ASSETS, add_noise, font, glow, hex_rgb, mix, radial_gradient,
                     rgba, rounded_panel, save, save_layers, scanlines, starfield, text_width, vertical_gradient,
                     vignette)

ICON = 96


def icon(name: str, color: str = '#63d6c4') -> Image.Image:
    img = Image.new('RGBA', (ICON, ICON), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = rgba(color)
    w = 5
    m = 14
    if name == 'compass':
        d.ellipse((m, m, ICON - m, ICON - m), outline=c, width=w)
        d.polygon([(ICON * 0.62, ICON * 0.36), (ICON * 0.54, ICON * 0.56), (ICON * 0.4, ICON * 0.64),
                   (ICON * 0.48, ICON * 0.44)], fill=c)
    elif name == 'pulse':
        d.ellipse((34, 34, 62, 62), outline=c, width=w)
        for r in (22, 32, 42):
            d.arc((48 - r, 48 - r, 48 + r, 48 + r), 0, 360, fill=rgba(color, 120), width=3)
    elif name == 'circuit':
        pts = [(18, 70), (40, 70), (40, 44), (62, 44), (62, 26), (80, 26)]
        d.line(pts, fill=c, width=w, joint='curve')
        for p in (pts[0], pts[-1]):
            d.ellipse((p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6), fill=c)
    elif name == 'wave':
        for i in range(5):
            h = (12, 26, 40, 26, 12)[i]
            x = 22 + i * 14
            d.line((x, 48 - h / 2, x, 48 + h / 2), fill=c, width=w)
    elif name == 'branch':
        d.line((30, 18, 30, 78), fill=c, width=w)
        d.line((30, 40, 66, 40), fill=c, width=w)
        d.line((30, 64, 56, 64), fill=c, width=w)
        for p in ((30, 18), (66, 40), (56, 64), (30, 78)):
            d.ellipse((p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6), fill=c)
    elif name == 'tag':
        d.rounded_rectangle((22, 30, 74, 66), radius=8, outline=c, width=w)
        d.ellipse((32, 42, 42, 52), fill=c)
        d.line((50, 48, 66, 48), fill=c, width=w)
    elif name == 'document':
        d.polygon([(28, 16), (60, 16), (72, 28), (72, 80), (28, 80)], outline=c, width=w)
        for y in (40, 52, 64):
            d.line((38, y, 62, y), fill=c, width=4)
    elif name == 'key':
        d.ellipse((24, 34, 50, 60), outline=c, width=w)
        d.line((48, 47, 78, 47), fill=c, width=w)
        d.line((70, 47, 70, 60), fill=c, width=w)
        d.line((62, 47, 62, 57), fill=c, width=w)
    elif name == 'shard':
        d.polygon([(48, 14), (68, 44), (48, 82), (28, 44)], outline=c, width=w)
        d.line((48, 20, 48, 76), fill=rgba(color, 140), width=3)
    elif name == 'seed':
        d.ellipse((30, 30, 66, 66), outline=c, width=w)
        d.arc((30, 30, 66, 66), 200, 340, fill=rgba(color, 160), width=4)
        d.line((48, 20, 48, 34), fill=c, width=4)
    elif name == 'beacon':
        d.ellipse((38, 38, 58, 58), fill=c)
        for r in (18, 28, 38):
            d.arc((48 - r, 48 - r, 48 + r, 48 + r), 300, 60, fill=rgba(color, 150), width=4)
    elif name == 'tape':
        d.rounded_rectangle((18, 34, 78, 62), radius=14, outline=c, width=w)
        d.ellipse((38, 38, 62, 58), outline=c, width=4)
        d.ellipse((46, 46, 54, 52), fill=c)
    elif name == 'notebook':
        d.rounded_rectangle((26, 16, 70, 80), radius=6, outline=c, width=w)
        d.line((26, 28, 70, 28), fill=c, width=4)
        for y in (42, 54, 66):
            d.line((36, y, 60, y), fill=rgba(color, 150), width=4)
    elif name == 'drawing':
        d.rounded_rectangle((20, 26, 76, 72), radius=6, outline=c, width=w)
        d.polygon([(30, 64), (44, 40), (54, 58), (62, 46), (70, 64)], fill=rgba(color, 120))
        d.ellipse((58, 32, 66, 40), fill=c)
    elif name == 'save':
        d.rounded_rectangle((22, 22, 74, 74), radius=8, outline=c, width=w)
        d.rectangle((34, 22, 62, 44), fill=rgba(color, 120))
        d.rectangle((34, 56, 62, 74), outline=c, width=4)
    elif name == 'settings':
        d.ellipse((38, 38, 58, 58), outline=c, width=w)
        for a in range(0, 360, 45):
            x1 = 48 + math.cos(math.radians(a)) * 22
            y1 = 48 + math.sin(math.radians(a)) * 22
            x2 = 48 + math.cos(math.radians(a)) * 32
            y2 = 48 + math.sin(math.radians(a)) * 32
            d.line((x1, y1, x2, y2), fill=c, width=5)
    elif name == 'journal':
        d.rounded_rectangle((24, 20, 72, 78), radius=6, outline=c, width=w)
        d.line((48, 26, 48, 72), fill=c, width=4)
        for y in (38, 50, 62):
            d.line((32, y, 42, y), fill=rgba(color, 160), width=4)
            d.line((54, y, 64, y), fill=rgba(color, 160), width=4)
    else:
        d.ellipse((26, 26, 70, 70), outline=c, width=w)
    return img


ICONS = ['compass', 'pulse', 'circuit', 'wave', 'branch', 'tag', 'document', 'key', 'shard', 'seed', 'beacon',
         'tape', 'notebook', 'drawing', 'save', 'settings', 'journal']


def texture_panel(seed: int = 3) -> Image.Image:
    rng = random.Random(seed)
    size = 512
    img = vertical_gradient((size, size), '#16283a', '#0a1622')
    d = ImageDraw.Draw(img)
    for _ in range(70):
        x = rng.randint(0, size)
        d.line((x, 0, x, size), fill=(255, 255, 255, rng.randint(2, 7)))
    d.rectangle((0, 0, size - 1, size - 1), outline=rgba('#3c5568', 200), width=8)
    d.line((0, 64, size, 64), fill=rgba('#2c4256', 220), width=6)
    for i in range(4):
        x = 40 + i * 110
        d.ellipse((x, 34, x + 12, 46), fill=rgba('#54708a'))
        d.ellipse((x + 3, 37, x + 9, 43), fill=rgba('#0b1a2a'))
    for i in range(6):
        y = 300 + i * 8
        d.line((40, y, 240, y), fill=rgba('#2a3f52', 160), width=3)
    stencil = font(FONT_MONO_BOLD, 26)
    d.text((40, 96), 'NEBULA / HULL-07', font=stencil, fill=rgba('#7f98ac', 200))
    d.text((40, 132), 'PANEL 3-A  \u00b7  DO NOT CUT', font=font(FONT_MONO, 18), fill=rgba('#5f778b', 190))
    d.polygon([(330, 380), (480, 380), (480, 470), (330, 470)], outline=rgba('#f2b544', 120))
    d.line((340, 425, 470, 425), fill=rgba('#f2b544', 120), width=4)
    return add_noise(img, 8, seed).convert('RGBA')


def texture_metal(seed: int = 5) -> Image.Image:
    rng = random.Random(seed)
    size = 512
    base = np.zeros((size, size, 3), dtype=np.float32)
    base[:, :] = np.array(hex_rgb('#243646'))
    for i in range(160):
        x = rng.randint(0, size - 1)
        base[:, x:x + 1] += rng.uniform(-9, 9)
    arr = np.clip(base, 0, 255).astype(np.uint8)
    img = Image.fromarray(arr, 'RGB').convert('RGBA')
    d = ImageDraw.Draw(img)
    for i in range(0, size, 128):
        d.line((i, 0, i, size), fill=rgba('#12202c', 200), width=6)
        d.line((i + 6, 0, i + 6, size), fill=rgba('#3d5568', 80), width=2)
    for y in (100, 300):
        for x in range(24, size, 128):
            d.ellipse((x, y, x + 10, y + 10), fill=rgba('#0d1922'))
            d.arc((x, y, x + 10, y + 10), 200, 340, fill=rgba('#7d94a6'))
    return add_noise(img, 6, seed).convert('RGBA')


def texture_plant(seed: int = 9) -> Image.Image:
    rng = random.Random(seed)
    size = 512
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(120):
        x = rng.randint(0, size)
        y = rng.randint(30, size)
        h = rng.randint(40, 150)
        lean = rng.randint(-30, 30)
        col = rng.choice(['#2f6b3a', '#3d8a4b', '#8fe36a', '#5aa85f'])
        d.line((x, y, x + lean, y - h), fill=rgba(col, rng.randint(120, 220)), width=rng.randint(2, 5))
        for k in range(3):
            t = rng.uniform(0.3, 0.9)
            lx = x + lean * t
            ly = y - h * t
            d.ellipse((lx - 7, ly - 4, lx + 7, ly + 4), fill=rgba(col, 200))
    return img


def logo_mark(size: int = 256, color: str = '#63d6c4') -> Image.Image:
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = rgba(color)
    cx = cy = size / 2
    for r in (0.44, 0.34):
        d.ellipse((cx - size * r, cy - size * r, cx + size * r, cy + size * r), outline=c, width=max(2, size // 48))
    d.ellipse((cx - size * 0.2, cy - size * 0.2, cx + size * 0.2, cy + size * 0.2), outline=rgba(color, 150), width=size // 42)
    d.ellipse((cx - size * 0.05, cy - size * 0.05, cx + size * 0.05, cy + size * 0.05), fill=c)
    pts = []
    for i in range(90):
        t = i / 89
        x = cx - size * 0.44 + t * size * 0.88
        y = cy + math.sin(t * math.pi * 4) * size * 0.055 * (1 - t * 0.4)
        pts.append((x, y))
    d.line(pts, fill=rgba('#f2b544'), width=max(2, size // 64))
    return img


def logo_banner(width: int = 1400, height: int = 300) -> Image.Image:
    img = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    size = height - 90
    mark = logo_mark(size)
    img.alpha_composite(mark, (24, (height - size) // 2))
    d = ImageDraw.Draw(img)
    text_x = 24 + size + 36
    title = font(FONT_DISPLAY, 104)
    d.text((text_x, 22), 'NEBULA', font=title, fill=rgba('#e8eef5'))
    sub = font(FONT_MONO, 24)
    d.text((text_x + 4, 138), 'ECHOES OF THE LOST SIGNAL', font=sub, fill=rgba('#63d6c4'))
    d.line((text_x + 4, 182, width - 40, 182), fill=rgba('#2a3b4d'), width=2)
    tag = font(FONT_SANS, 22)
    d.text((text_x + 4, 198), '\u041d\u0415\u0411\u0423\u041b\u0410  \u00b7  \u042d\u0425\u041e \u041f\u041e\u0422\u0415\u0420\u042f\u041d\u041d\u041e\u0413\u041e \u0421\u0418\u0413\u041d\u0410\u041b\u0410', font=tag, fill=rgba('#8aa0b8'))
    return img


def social_card() -> Image.Image:
    w, h = 1200, 630
    img = vertical_gradient((w, h), '#0a1524', '#04070d')
    img = starfield(img, 420, seed=21)
    ring = logo_mark(700, '#63d6c4')
    ring = ring.filter(ImageFilter.GaussianBlur(0.6))
    img.alpha_composite(ring, (w - 590, 20))
    scrim = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scrim)
    for x in range(0, 1000):
        a = int(235 * max(0.0, 1 - x / 1000) ** 1.1)
        sd.line((x, 0, x, h), fill=(5, 8, 15, a))
    img = Image.alpha_composite(img, scrim)
    glow_layer = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_layer)
    gd.arc((560, -40, 1220, 620), 20, 250, fill=(99, 214, 196, 120), width=3)
    img = Image.alpha_composite(img, glow(glow_layer, 10, 1.4))
    d = ImageDraw.Draw(img)
    d.text((70, 90), 'NEBULA', font=font(FONT_DISPLAY, 132), fill=rgba('#e8eef5'))
    d.text((74, 232), 'ECHOES OF THE LOST SIGNAL', font=font(FONT_MONO, 30), fill=rgba('#63d6c4'))
    d.text((74, 300), 'A 60\u2013120 minute atmospheric 2.5D exploration game.', font=font(FONT_SANS, 26), fill=rgba('#b9c8d6'))
    d.text((74, 342), 'Three chapters \u00b7 eight systems puzzles \u00b7 one signal.', font=font(FONT_SANS, 26), fill=rgba('#8aa0b8'))
    chip = rounded_panel((360, 62), '#0b1a2a', '#2a3b4d', 14)
    img.alpha_composite(chip, (70, 430))
    d = ImageDraw.Draw(img)
    d.text((94, 446), 'LOCAL RELEASE CANDIDATE', font=font(FONT_MONO_BOLD, 24), fill=rgba('#f2b544'))
    d.text((94, 500), 'Windows x64  \u00b7  RU / EN  \u00b7  v0.9.0-rc1', font=font(FONT_MONO, 22), fill=rgba('#8aa0b8'))
    return vignette(img, 0.5).convert('RGBA')


def ui_kit() -> Image.Image:
    w, h = 512, 512
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    img.alpha_composite(rounded_panel((440, 120), '#0b1a2a', '#2a3b4d', 16), (36, 30))
    d = ImageDraw.Draw(img)
    d.text((60, 52), 'SYSTEM // READOUT', font=font(FONT_MONO_BOLD, 22), fill=rgba('#63d6c4'))
    d.text((60, 92), 'RING POWER  ........  74%', font=font(FONT_MONO, 20), fill=rgba('#b9c8d6'))
    d.rectangle((60, 122, 450, 130), outline=rgba('#2a3b4d'), width=1)
    d.rectangle((61, 123, 61 + int(389 * 0.74), 129), fill=rgba('#63d6c4'))
    img.alpha_composite(rounded_panel((200, 64), '#0b1a2a', '#63d6c4', 12), (36, 180))
    d = ImageDraw.Draw(img)
    d.text((62, 198), 'INTERACT  [E]', font=font(FONT_MONO_BOLD, 22), fill=rgba('#e8eef5'))
    img.alpha_composite(rounded_panel((200, 64), '#0b1a2a', '#2a3b4d', 12), (256, 180))
    d = ImageDraw.Draw(img)
    d.text((282, 198), 'ECHO PULSE [Q]', font=font(FONT_MONO, 20), fill=rgba('#8aa0b8'))
    img.alpha_composite(rounded_panel((440, 90), '#0b1a2a', '#2a3b4d', 16), (36, 270))
    d = ImageDraw.Draw(img)
    d.text((60, 288), 'SLOT 01  \u00b7  RING CORRIDOR', font=font(FONT_MONO_BOLD, 20), fill=rgba('#e8eef5'))
    d.text((60, 318), '17.11.2076  02:14  \u00b7  00:42:18', font=font(FONT_MONO, 18), fill=rgba('#8aa0b8'))
    img.alpha_composite(rounded_panel((440, 90), '#0b1a2a', '#f2b544', 16), (36, 384))
    d = ImageDraw.Draw(img)
    d.text((60, 402), 'MEMORY SHARD ACQUIRED', font=font(FONT_MONO_BOLD, 20), fill=rgba('#f2b544'))
    d.text((60, 432), '\u041e\u0441\u043a\u043e\u043b\u043e\u043a \u00ab\u041c\u043d\u0435\u043c\u043e\u0437\u0438\u043d\u044b\u00bb  \u00b7  \u0413\u043b\u0430\u0432\u0430 II', font=font(FONT_SANS, 20), fill=rgba('#b9c8d6'))
    return img


def main() -> None:
    icons = {}
    for name in ICONS:
        img = icon(name)
        icons[name] = img
        save(img, EXPORTS / 'icons' / f'{name}.png', GAME_ASSETS / 'sprites' / 'icons' / f'{name}.png',
             WEB_ASSETS / 'icons' / f'{name}.png')
    mark = logo_mark(512)
    banner = logo_banner()
    card = social_card()
    panel_t = texture_panel()
    metal_t = texture_metal()
    plant_t = texture_plant()
    kit = ui_kit()
    save(mark, EXPORTS / 'logo_mark.png', WEB_ASSETS / 'logo-mark.png', GAME_ASSETS / 'textures' / 'logo_mark.png')
    save(banner, EXPORTS / 'logo_banner.png', WEB_ASSETS / 'logo-banner.png')
    save(card, EXPORTS / 'og_card.png', WEB_ASSETS / 'og.png')
    save(panel_t, GAME_ASSETS / 'textures' / 'panel.png', WEB_ASSETS / 'textures' / 'panel.png')
    save(metal_t, GAME_ASSETS / 'textures' / 'metal.png', WEB_ASSETS / 'textures' / 'metal.png')
    save(plant_t, GAME_ASSETS / 'textures' / 'plant.png', WEB_ASSETS / 'textures' / 'plant.png')
    save(kit, EXPORTS / 'ui_kit.png')
    save_layers('ui_kit', {'panels': kit, 'logo': banner})
    save_layers('logo', {'mark': mark, 'banner': banner})
    print('ui assets written')

if __name__ == '__main__':
    main()
