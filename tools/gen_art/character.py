"""Original pixel-art character: drawn from parts, never a single flat PNG."""
from __future__ import annotations

import math

from PIL import Image, ImageDraw

from .common import LAYERS, EXPORTS, GAME_ASSETS, PALETTE, rgba, save, save_layers

W, H = 48, 64
SCALE = 4

C = {
    'outline': '#04090f',
    'suit': '#c3d3dd',
    'suit_mid': '#93a9b9',
    'suit_dark': '#6b8296',
    'suit_deep': '#3f5468',
    'visor': '#0c1b27',
    'glint': '#7fe3d5',
    'amber': '#f2b544',
    'boot': '#26384a',
    'pack': '#7e93a5',
}

ANIMS = {
    'idle': 4,
    'walk': 6,
    'jump': 2,
    'scan': 4,
    'interact': 2,
}


def _rect(d, x0, y0, x1, y1, color, outline=True):
    if outline:
        d.rectangle((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=rgba(C['outline']))
    d.rectangle((x0, y0, x1, y1), fill=rgba(color))


def draw_frame(anim: str, index: int) -> Image.Image:
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    n = ANIMS[anim]
    t = index / n
    phase = t * math.tau

    bob = 0
    leg_a, leg_b = 0, 0
    lift_a, lift_b = 0, 0
    arm_swing = 0
    arm_raise = 0
    glow_r = 0

    if anim == 'idle':
        bob = [0, 1, 1, 0][index]
        arm_swing = [0, 0, 1, 0][index]
    elif anim == 'walk':
        swing = math.sin(phase)
        bob = 1 if index % 3 == 1 else 0
        leg_a = round(3 * swing)
        leg_b = -leg_a
        lift_a = 1 if swing > 0.55 else 0
        lift_b = 1 if swing < -0.55 else 0
        arm_swing = -round(2 * swing)
    elif anim == 'jump':
        bob = -2 if index == 0 else -1
        leg_a, leg_b = (-2 if index == 0 else 1), (1 if index == 0 else -1)
        lift_a = lift_b = 2 if index == 0 else 3
        arm_raise = 2
    elif anim == 'scan':
        bob = [0, 1, 1, 0][index]
        arm_raise = [1, 2, 2, 1][index]
        glow_r = [2, 4, 6, 3][index]
    elif anim == 'interact':
        bob = 0
        arm_raise = 0 if index == 0 else 0
        arm_swing = 0 if index == 0 else 3

    top = 3 + bob

    # backpack behind the torso
    _rect(d, 32, top + 20, 40, top + 34, C['pack'])
    d.rectangle((34, top + 24, 38, top + 25), fill=rgba(C['suit_deep']))
    d.rectangle((34, top + 29, 38, top + 30), fill=rgba(C['suit_deep']))
    d.rectangle((33, top + 34, 39, top + 36), fill=rgba(C['suit_deep']))

    # legs: 13 px of visible leg keeps the walk cycle readable
    _rect(d, 17 + leg_a, top + 37 - lift_a, 21 + leg_a, top + 51 - lift_a, '#a9bccd')
    _rect(d, 25 + leg_b, top + 37 - lift_b, 29 + leg_b, top + 51 - lift_b, '#93a9b9')
    d.rectangle((18 + leg_a, top + 43 - lift_a, 21 + leg_a, top + 44 - lift_a), fill=rgba(C['suit_deep']))
    d.rectangle((26 + leg_b, top + 43 - lift_b, 29 + leg_b, top + 44 - lift_b), fill=rgba(C['suit_deep']))
    _rect(d, 15 + leg_a, top + 50 - lift_a, 22 + leg_a, top + 57 - lift_a, C['boot'])
    _rect(d, 24 + leg_b, top + 50 - lift_b, 31 + leg_b, top + 57 - lift_b, C['boot'])
    d.rectangle((15 + leg_a, top + 50 - lift_a, 21 + leg_a, top + 51 - lift_a), fill=rgba('#33506a'))
    d.rectangle((24 + leg_b, top + 50 - lift_b, 30 + leg_b, top + 51 - lift_b), fill=rgba('#33506a'))

    # torso
    _rect(d, 15, top + 19, 32, top + 35, C['suit'])
    d.rectangle((28, top + 20, 32, top + 34), fill=rgba(C['suit_mid']))
    d.rectangle((16, top + 20, 17, top + 34), fill=rgba('#dbe7ef'))
    d.rectangle((19, top + 25, 27, top + 26), fill=rgba(C['suit_deep']))
    d.rectangle((19, top + 30, 25, top + 31), fill=rgba(C['suit_deep']))

    # shoulders and arms, hands above the belt line
    _rect(d, 11, top + 21, 15, top + 28, C['suit_dark'])
    _rect(d, 32, top + 21, 36, top + 28, C['suit_mid'])
    _rect(d, 10 + arm_swing, top + 27 - arm_raise, 14 + arm_swing, top + 35 - arm_raise, C['suit_dark'])
    _rect(d, 33 - arm_swing, top + 27 - arm_raise, 37 - arm_swing, top + 35 - arm_raise, C['suit_mid'])
    _rect(d, 9 + arm_swing, top + 34 - arm_raise, 14 + arm_swing, top + 37 - arm_raise, C['boot'])
    _rect(d, 33 - arm_swing, top + 34 - arm_raise, 38 - arm_swing, top + 37 - arm_raise, C['boot'])

    # belt and tool
    _rect(d, 15, top + 34, 32, top + 37, C['boot'])
    d.rectangle((23, top + 34, 25, top + 37), fill=rgba(C['amber']))
    d.rectangle((17, top + 35, 19, top + 38), fill=rgba(C['suit_mid']))

    # neck and helmet
    _rect(d, 21, top + 17, 26, top + 20, C['suit_deep'])
    d.ellipse((13, top + 1, 33, top + 20), fill=rgba(C['outline']))
    d.ellipse((14, top + 2, 32, top + 19), fill=rgba(C['suit']))
    d.ellipse((20, top + 2, 28, top + 6), fill=rgba('#dbe7ef'))
    d.rectangle((18, top + 8, 29, top + 15), fill=rgba(C['visor']))
    d.rectangle((19, top + 9, 24, top + 10), fill=rgba(C['glint']))
    d.rectangle((19, top + 12, 21, top + 13), fill=rgba('#2f7f7a'))
    d.rectangle((13, top + 12, 15, top + 16), fill=rgba(C['suit_deep']))
    d.rectangle((31, top + 12, 33, top + 16), fill=rgba(C['suit_deep']))

    # memory shard on the chest
    d.rectangle((21, top + 27, 25, top + 32), fill=rgba(C['outline']))
    d.rectangle((22, top + 28, 24, top + 31), fill=rgba(C['amber']))

    if glow_r > 0:
        halo = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        hd = ImageDraw.Draw(halo)
        cx, cy = 23, top + 32
        for r in range(2, glow_r + 3):
            alpha = max(0, 90 - r * 12)
            hd.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(242, 181, 68, alpha))
        img = Image.alpha_composite(img, halo)

    return img


def build() -> dict[str, Image.Image]:
    strips: dict[str, Image.Image] = {}
    for anim, frames in ANIMS.items():
        strip = Image.new('RGBA', (W * frames, H), (0, 0, 0, 0))
        for i in range(frames):
            strip.paste(draw_frame(anim, i), (i * W, 0))
        strips[anim] = strip

    atlas = Image.new('RGBA', (W * 6, H * len(ANIMS)), (0, 0, 0, 0))
    for row, (anim, frames) in enumerate(ANIMS.items()):
        for i in range(frames):
            atlas.paste(draw_frame(anim, i), (i * W, row * H))

    big = {name: img.resize((img.width * SCALE, img.height * SCALE), Image.Resampling.NEAREST) for name, img in strips.items()}
    atlas_big = atlas.resize((atlas.width * SCALE, atlas.height * SCALE), Image.Resampling.NEAREST)
    return {**big, 'atlas': atlas_big}


def main() -> dict[str, Image.Image]:
    images = build()
    for name, img in images.items():
        save(img, EXPORTS / f'char_{name}.png', GAME_ASSETS / 'sprites' / f'char_{name}.png')
    # layered GIMP source: one layer per animation row
    layers = {}
    for anim in ANIMS:
        layers[anim] = images[anim]
    save_layers('character_sheet', layers)
    return images

if __name__ == '__main__':
    main()
    print('character sprites written')