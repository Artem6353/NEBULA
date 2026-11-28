"""Original key art for every location: architecture first, light second, atmosphere third."""
from __future__ import annotations

import json
import math
import random

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

from .common import (EXPORTS, GAME_ASSETS, ROOT, WEB_ASSETS, add_noise, flatten, font, FONT_MONO_BOLD,
                     glow, mix, rgba, save, scanlines, starfield, vertical_gradient, vignette)

W, H = 1600, 900


def _floor(d, horizon: int, color: str, glow_layer, accent: str):
    d.rectangle((0, horizon, W, H), fill=rgba(mix('#0b1a2a', '#000000', 0.35)))
    for i in range(14):
        y = horizon + int((H - horizon) * (i / 14) ** 1.6)
        d.line((0, y, W, y), fill=rgba('#1d3242', 140), width=2)
    for x in range(-800, W + 800, 160):
        d.line((W / 2 + (x - W / 2) * 0.15, horizon, x, H), fill=rgba('#1d3242', 120), width=2)
    d.line((0, horizon, W, horizon), fill=rgba(accent, 140), width=3)
    glow_layer.line((0, horizon, W, horizon), fill=rgba(accent, 90), width=6)


def _windows(d, y, count, color, glow_layer):
    for i in range(count):
        x = 80 + i * (W - 160) / (count - 1)
        d.rectangle((x - 46, y - 60, x + 46, y + 60), fill=rgba('#050d16'), outline=rgba('#2a3b4d'), width=3)
        d.rectangle((x - 38, y - 52, x + 38, y + 52), fill=rgba(mix(color, '#050d16', 0.55)))
        glow_layer.rectangle((x - 30, y - 44, x + 30, y + 44), fill=rgba(color, 40))


def _pipe(d, x, y0, y1, color='#2f4658', width=10):
    d.rectangle((x - width // 2, y0, x + width // 2, y1), fill=rgba(color))
    for y in range(y0, y1, 90):
        d.rectangle((x - width, y, x + width, y + 12), fill=rgba(mix(color, '#000000', 0.3)))


def _plant(d, x, y, scale, rng, color='#5aa85f'):
    for _ in range(rng.randint(3, 6)):
        lean = rng.randint(-30, 30)
        h = int(rng.randint(40, 130) * scale)
        d.line((x, y, x + lean, y - h), fill=rgba(rng.choice([color, '#8fe36a', '#2f6b3a']), 220), width=max(2, int(4 * scale)))
        for k in range(rng.randint(2, 4)):
            t = rng.uniform(0.35, 0.95)
            lx, ly = x + lean * t, y - h * t
            rw = int(rng.randint(8, 22) * scale)
            d.ellipse((lx - rw, ly - rw // 2, lx + rw, ly + rw // 2), fill=rgba(rng.choice(['#3d8a4b', '#5aa85f', '#8fe36a']), rng.randint(150, 230)))


def draw_dock(d, accent, rng, glow_layer):
    d.ellipse((-500, -260, 1200, 900), outline=rgba('#1b2c3a'), width=70)
    d.ellipse((-420, -180, 1120, 820), outline=rgba('#243a4c'), width=26)
    for i in range(8):
        a = math.radians(-80 + i * 18)
        x, y = 350 + 800 * math.cos(a), 320 + 800 * math.sin(a)
        d.line((x, y, x + 90 * math.cos(a + 1.2), y + 90 * math.sin(a + 1.2)), fill=rgba('#3a5568'), width=16)
    d.polygon([(1050, 380), (1180, 300), (1210, 470), (1080, 520)], fill=rgba('#16283a'), outline=rgba('#456179'))
    d.polygon([(1180, 300), (1240, 330), (1210, 470)], fill=rgba('#0d1a26'))
    _floor(d, 700, '#1b2c3a', glow_layer, accent)
    _windows(d, 300, 3, accent, glow_layer)
    for x in (200, 520, 1320):
        _pipe(d, x, 0, 700)
    for i in range(6):
        x = 180 + i * 250
        d.line((x, 700, x + 120, 760), fill=rgba('#f2b544', 90), width=10)
    glow_layer.ellipse((1010, 330, 1260, 560), outline=rgba(accent, 90), width=10)


def draw_corridor(d, accent, rng, glow_layer):
    vx, vy = W / 2, 420
    for i in range(9):
        t = i / 9
        inset = 60 + t * 640
        d.rectangle((inset, 90 + t * 180, W - inset, 760 - t * 170), outline=rgba(mix('#2a3b4d', '#0b1a2a', t), 255), width=6)
    for side in (-1, 1):
        for i in range(12):
            t = i / 12
            x0 = vx + side * (60 + t * 700)
            x1 = vx + side * (60 + (t + 1 / 12) * 700)
            d.rectangle((min(x0, x1), 90 + t * 180, max(x0, x1), 760 - t * 170), outline=rgba('#223444', 150), width=2)
    for i in range(7):
        t = i / 7
        x = vx + 40 + t * 700
        glow_layer.line((x, 720 - t * 120, x + 60, 700 - t * 118), fill=rgba(accent, 60), width=8)
    d.line((vx, 90, vx, 720), fill=rgba('#12202c', 160), width=2)
    d.ellipse((vx - 90, vy - 90, vx + 90, vy + 90), fill=rgba(mix(accent, '#05080f', 0.6)), outline=rgba(accent, 120), width=4)
    _floor(d, 720, '#16283a', glow_layer, accent)
    for x in (120, 1480):
        _pipe(d, x, 120, 720, '#243848', 14)
    d.line((0, 640, W, 640), fill=rgba('#0d1a26'), width=10)


def draw_locker(d, accent, rng, glow_layer):
    _floor(d, 760, '#1b2c3a', glow_layer, accent)
    cols, rows = 9, 4
    for c in range(cols):
        for r in range(rows):
            x = 60 + c * 168
            y = 130 + r * 150
            d.rectangle((x, y, x + 140, y + 130), fill=rgba('#12212e'), outline=rgba('#2c4256'), width=3)
            d.rectangle((x + 12, y + 14, x + 128, y + 20), fill=rgba('#1f3344'))
            d.ellipse((x + 112, y + 62, x + 122, y + 72), fill=rgba('#5f778b'))
            if (c, r) in ((3, 1), (6, 2)):
                d.rectangle((x + 10, y + 10, x + 130, y + 120), fill=rgba('#05080f'))
                glow_layer.rectangle((x + 10, y + 10, x + 130, y + 120), fill=rgba(accent, 45))
                d.polygon([(x + 140, y + 10), (x + 200, y - 10), (x + 200, y + 120), (x + 140, y + 120)], fill=rgba('#183042'))
    d.rectangle((0, 100, W, 108), fill=rgba('#2a3b4d'))
    d.text((60, 50), 'CREW STORAGE // 28', font=font(FONT_MONO_BOLD, 34), fill=rgba('#7f98ac'))
    glow_layer.line((0, 760, W, 760), fill=rgba(accent, 80), width=8)


def draw_atrium(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#071410'))
    for tier in range(3):
        y = 300 + tier * 210
        d.rectangle((0, y, W, y + 26), fill=rgba('#1c3a28'))
        glow_layer.rectangle((0, y, W, y + 26), fill=rgba(accent, 30))
        for i in range(26):
            x = rng.randint(-20, W + 20)
            _plant(d, x, y + 10, rng.uniform(0.7, 1.5), rng, '#4f9c54')
    for i in range(5):
        x = 120 + i * 340
        d.rectangle((x, 40, x + 200, 64), fill=rgba('#1a3324'), outline=rgba('#2e5a3a'))
        glow_layer.rectangle((x + 10, 46, x + 190, 58), fill=rgba(accent, 120))
    for i in range(3):
        _pipe(d, 180 + i * 600, 0, 300, '#2f5a40', 16)
    _floor(d, 820, '#12241a', glow_layer, accent)


def draw_rows(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#061209'))
    for row in range(4):
        y = 260 + row * 150
        d.rectangle((0, y, W, y + 46), fill=rgba('#1d3a28'))
        d.rectangle((0, y + 46, W, y + 62), fill=rgba('#0c1c13'))
        for i in range(30):
            x = 30 + i * 54 + rng.randint(-10, 10)
            _plant(d, x, y + 10, rng.uniform(0.5, 1.1), rng, '#5aa85f')
        for i in range(4):
            x = 200 + i * 380
            d.ellipse((x - 22, y + 30, x + 22, y + 74), fill=rgba('#254a33'), outline=rgba(accent, 120), width=3)
            glow_layer.ellipse((x - 16, y + 36, x + 16, y + 68), fill=rgba(accent, 26))
    _floor(d, 840, '#0d1d13', glow_layer, accent)


def draw_vault(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#0a1016'))
    for i in range(5):
        depth = i / 5
        y = 180 + depth * 380
        x0 = 120 - depth * 80
        x1 = W - 120 + depth * 80
        d.line((x0, y, x1, y), fill=rgba('#243848', 200), width=10 - i)
        for j in range(9 + i * 2):
            vx = x0 + (x1 - x0) * (j + 0.5) / (9 + i * 2)
            h = 60 - i * 6
            d.rounded_rectangle((vx - 10, y - h, vx + 10, y), radius=8, fill=rgba('#0d2230'), outline=rgba(accent, 150), width=2)
            glow_layer.ellipse((vx - 7, y - h + 8, vx + 7, y - h + 26), fill=rgba(accent, 120))
    d.rectangle((W / 2 - 260, 120, W / 2 + 260, 160), fill=rgba('#16293a'), outline=rgba('#2f4658'))
    glow_layer.rectangle((W / 2 - 250, 132, W / 2 + 250, 148), fill=rgba(accent, 70))
    _floor(d, 760, '#0d1a24', glow_layer, accent)


def draw_approach(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#070a14'))
    for side in (-1, 1):
        for i in range(5):
            x = W / 2 + side * (260 + i * 180)
            top = 120 + i * 20
            d.polygon([(x, 760), (x + side * 70, 760), (x + side * 60, top), (x + side * 10, top)],
                      fill=rgba('#0f1a2a'), outline=rgba('#263c50'))
            for k in range(5):
                y = top + 80 + k * 110
                d.line((x + side * 18, y, x + side * 52, y), fill=rgba(accent, 120), width=4)
                glow_layer.line((x + side * 18, y, x + side * 52, y), fill=rgba(accent, 50), width=8)
    d.arc((W / 2 - 380, 60, W / 2 + 380, 700), 200, 340, fill=rgba('#2a3b4d'), width=18)
    d.arc((W / 2 - 340, 100, W / 2 + 340, 660), 205, 335, fill=rgba(accent, 80), width=4)
    _floor(d, 760, '#0c1622', glow_layer, accent)
    for x in range(100, W, 220):
        _pipe(d, x, 0, 200, '#1a2937', 8)


def draw_hall(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#08060f'))
    cx, cy = W / 2, 430
    for r in (120, 210, 300, 390):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=rgba(accent, 70), width=3)
    for i in range(24):
        a = math.radians(i * 15)
        x0, y0 = cx + 300 * math.cos(a), cy + 300 * math.sin(a)
        x1, y1 = cx + 390 * math.cos(a), cy + 390 * math.sin(a)
        d.line((x0, y0, x1, y1), fill=rgba(accent, 60), width=2)
    for i in range(9):
        x = cx - 200 + i * 50
        top = 180 + abs(i - 4) * 26
        d.rounded_rectangle((x - 12, top, x + 12, 660), radius=10, fill=rgba('#221a38'), outline=rgba('#3c3060'))
        glow_layer.line((x, top + 30, x, 640), fill=rgba(accent, 45), width=6)
    d.ellipse((cx - 90, cy - 60, cx + 90, cy + 120), fill=rgba('#120e22'), outline=rgba('#c4a1ff', 160), width=4)
    glow_layer.ellipse((cx - 70, cy - 40, cx + 70, cy + 100), fill=rgba(accent, 60))
    _floor(d, 780, '#0b0916', glow_layer, accent)


def draw_array(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#06040f'))
    cx, cy = W / 2, 430
    for r in (420, 330, 240, 150):
        d.ellipse((cx - r, cy - r * 0.7, cx + r, cy + r * 0.7), outline=rgba(accent, 120), width=14)
        glow_layer.ellipse((cx - r, cy - r * 0.7, cx + r, cy + r * 0.7), outline=rgba(accent, 45), width=18)
    for i in range(16):
        a = math.radians(i * 22.5)
        x0, y0 = cx + 150 * math.cos(a), cy + 105 * math.sin(a)
        x1, y1 = cx + 420 * math.cos(a), cy + 294 * math.sin(a)
        d.line((x0, y0, x1, y1), fill=rgba(accent, 60), width=2)
    d.ellipse((cx - 100, cy - 70, cx + 100, cy + 70), fill=rgba('#120b24'), outline=rgba('#ff7a59', 160), width=3)
    glow_layer.polygon([(cx - 40, cy), (cx + 40, cy), (cx + 260, 0), (cx - 260, 0)], fill=rgba(accent, 26))
    d.polygon([(cx - 18, cy), (cx + 18, cy), (cx + 120, 0), (cx - 120, 0)], fill=rgba(accent, 24))


def draw_deck(d, accent, rng, glow_layer):
    d.rectangle((0, 0, W, H), fill=rgba('#05080f'))
    d.rounded_rectangle((120, 80, W - 120, 640), radius=120, fill=rgba('#04070f'), outline=rgba('#2a3b4d'), width=16)
    stars = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    stars = starfield(stars, 500, seed=44)
    mask = Image.new('L', (W, H), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((138, 98, W - 138, 622), radius=105, fill=255)
    d._image.paste(stars, (0, 0), mask)
    for i in range(3):
        y = 640 + i * 40
        d.line((80, y, W - 80, y), fill=rgba('#243848'), width=6)
    d.ellipse((1080, 260, 1220, 400), fill=rgba('#0d1a26'), outline=rgba('#ff7a59', 150), width=4)
    d.line((1150, 400, 1150, 470), fill=rgba('#7f98ac'), width=3)
    glow_layer.ellipse((1080, 260, 1220, 400), outline=rgba('#ff7a59', 60), width=10)
    glow_layer.ellipse((0, 500, W, 640), fill=rgba(accent, 18))


DRAW = {
    'dock-a': draw_dock,
    'ring-corridor': draw_corridor,
    'locker-bay': draw_locker,
    'hydro-atrium': draw_atrium,
    'grow-rows': draw_rows,
    'seed-vault': draw_vault,
    'core-approach': draw_approach,
    'mnemosyne-hall': draw_hall,
    'array-chamber': draw_array,
    'observation-deck': draw_deck,
}


def scene(loc: dict) -> Image.Image:
    accent = loc.get('accent', '#63d6c4')
    rng = random.Random(loc['id'])
    img = vertical_gradient((W, H), '#0d1d2c', '#04070d')
    glow_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glow_layer = ImageDraw.Draw(glow_layer)
    painter = DRAW.get(loc['id'])
    if painter:
        out = painter(d, accent, rng, glow_layer)
        if out is not None:
            img = out
    img = Image.alpha_composite(img.convert('RGBA'), glow_layer._image.filter(ImageFilter.GaussianBlur(16)))
    img = flatten(img, '#04070d')
    # foreground silhouette band gives the flat composition depth
    fg = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    fd.rectangle((0, H - 90, W, H), fill=(2, 4, 8, 235))
    for i in range(9):
        x = i * 210 - 60
        fd.polygon([(x, H), (x + 26, H - 120), (x + 58, H - 118), (x + 82, H)], fill=(3, 6, 11, 240))
    img = Image.alpha_composite(img, fg)
    img = ImageEnhance.Brightness(img).enhance(1.32)
    img = ImageEnhance.Contrast(img).enhance(1.08)
    img = add_noise(img, 4, seed=abs(hash(loc['id'])) % 999)
    img = scanlines(img, 6, 10)
    img = vignette(img, 0.5)
    return img


def hero() -> Image.Image:
    w, h = 2400, 1200
    img = vertical_gradient((w, h), '#0a1524', '#03050a')
    img = starfield(img, 900, seed=5)
    d = ImageDraw.Draw(img)
    cx, cy = w * 0.72, h * 0.44
    for i, r in enumerate((620, 500, 380, 260)):
        d.ellipse((cx - r, cy - r * 0.6, cx + r, cy + r * 0.6), outline=rgba('#63d6c4', 150 - i * 25), width=6 + i * 2)
    d.ellipse((cx - 60, cy - 60, cx + 60, cy + 60), fill=rgba('#63d6c4'))
    halo = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse((cx - 360, cy - 260, cx + 360, cy + 260), fill=rgba('#63d6c4', 40))
    img = Image.alpha_composite(img, halo.filter(ImageFilter.GaussianBlur(120)))
    d = ImageDraw.Draw(img)
    for k in range(3):
        pts = []
        for i in range(160):
            t = i / 159
            pts.append((cx - 900 + t * 1800, cy + math.sin(t * math.pi * (2 + k)) * (50 + k * 30) * (1 - t * 0.5)))
        d.line(pts, fill=rgba('#f2b544', 120 - k * 30), width=3)
    d.rectangle((0, h - 260, w, h), fill=(4, 7, 13, 220))
    img = flatten(img)
    img = vignette(img, 0.6)
    return img


def main() -> None:
    locs = json.loads((ROOT / 'content' / 'locations.json').read_text(encoding='utf-8'))
    for loc in locs:
        img = scene(loc)
        (EXPORTS / 'locations').mkdir(parents=True, exist_ok=True)
        save(img, EXPORTS / 'locations' / f"{loc['id']}.png")
        (WEB_ASSETS / 'locations').mkdir(parents=True, exist_ok=True)
        img.convert('RGB').save(WEB_ASSETS / 'locations' / f"{loc['id']}.webp", 'WEBP', quality=82, method=6)
        (GAME_ASSETS / 'textures' / 'locations').mkdir(parents=True, exist_ok=True)
        img.resize((800, 450), Image.Resampling.LANCZOS).save(GAME_ASSETS / 'textures' / 'locations' / f"{loc['id']}.png")
    h = hero()
    h = ImageEnhance.Brightness(h).enhance(1.15)
    save(h, EXPORTS / 'hero.png')
    h.convert('RGB').save(WEB_ASSETS / 'hero.webp', 'WEBP', quality=84, method=6)
    h.convert('RGB').resize((1600, 800), Image.Resampling.LANCZOS).save(WEB_ASSETS / 'hero.jpg', 'JPEG', quality=86)
    print(f'location art written: {len(locs)} + hero')

if __name__ == '__main__':
    main()
