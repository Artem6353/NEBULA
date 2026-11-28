"""Assemble layered GIMP .xcf sources from the generated layer PNGs.

Run with: gimp-console-3.2 -n -d -f -s -c --quit --batch-interpreter=python-fu-eval \
          -b "exec(open(r'D:/NEBULA/art-source/gimp/build_xcf.py').read())"
"""
import os

from gi.repository import Gio, GLib

import gi
gi.require_version('Gimp', '3.0')
from gi.repository import Gimp

ROOT = r'D:\NEBULA'
LAYERS = os.path.join(ROOT, 'art-source', 'gimp', 'layers')
OUT = os.path.join(ROOT, 'art-source', 'gimp')


def collect(folder):
    files = sorted(f for f in os.listdir(folder) if f.lower().endswith('.png'))
    return [os.path.join(folder, f) for f in files]


def build(name):
    folder = os.path.join(LAYERS, name)
    files = collect(folder)
    if not files:
        print(f'SKIP {name}: no layers')
        return
    sizes = []
    for path in files:
        img = Gimp.file_load(Gimp.RunMode.NONINTERACTIVE, Gio.File.new_for_path(path))
        sizes.append((img.get_width(), img.get_height()))
    width = max(s[0] for s in sizes)
    height = sum(s[1] for s in sizes)
    image = Gimp.Image.new(width, height, Gimp.ImageBaseType.RGB)
    y = 0
    for index, path in enumerate(files):
        layer = Gimp.file_load_layer(Gimp.RunMode.NONINTERACTIVE, image, Gio.File.new_for_path(path))
        layer.set_name(os.path.splitext(os.path.basename(path))[0])
        image.insert_layer(layer, None, index)
        layer.set_offsets(0, y)
        y += sizes[index][1]
    target = Gio.File.new_for_path(os.path.join(OUT, f'{name}.xcf'))
    image.set_file(target)
    Gimp.file_save(Gimp.RunMode.NONINTERACTIVE, image, target)
    print(f'XCF {name}: {len(files)} layers, {width}x{height}')


for folder in sorted(os.listdir(LAYERS)):
    if os.path.isdir(os.path.join(LAYERS, folder)):
        try:
            build(folder)
        except Exception as exc:  # noqa: BLE001 - batch script must report and continue
            print(f'FAIL {folder}: {exc}')
print('XCF BUILD DONE')
