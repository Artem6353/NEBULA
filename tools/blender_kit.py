"""NEBULA modular station kit: build, material and export GLB modules from Blender 5.3 headless.

Run: blender.exe -b --python tools/blender_kit.py
Outputs: art-source/blender/modules.blend, art-source/exports/models/*.glb,
         game/assets/models/*.glb
"""
import math
import math
import os
import sys

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLEND_DIR = os.path.join(ROOT, 'art-source', 'blender')
EXPORT_DIR = os.path.join(ROOT, 'art-source', 'exports', 'models')
GAME_DIR = os.path.join(ROOT, 'game', 'assets', 'models')
TEX_DIR = os.path.join(ROOT, 'game', 'assets', 'textures')


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0


def material(name, color, metallic=0.6, roughness=0.45, emission=None, strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes['Principled BSDF']
    bsdf.inputs['Base Color'].default_value = (*color, 1.0)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    if emission is not None:
        bsdf.inputs['Emission Color'].default_value = (*emission, 1.0)
        bsdf.inputs['Emission Strength'].default_value = strength
    return mat


def textured_material(name, image_path, metallic=0.3, roughness=0.6):
    mat = material(name, (0.5, 0.55, 0.6), metallic, roughness)
    if not os.path.exists(image_path):
        return mat
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    tex = nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(image_path)
    bsdf = nodes['Principled BSDF']
    links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


def box(name, size, loc, mat, collection):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    for col in obj.users_collection:
        col.objects.unlink(obj)
    collection.objects.link(obj)
    return obj


def cylinder(name, radius, depth, loc, mat, collection, verts=24, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    if mat is not None:
        obj.data.materials.append(mat)
    for col in obj.users_collection:
        col.objects.unlink(obj)
    collection.objects.link(obj)
    return obj


def torus(name, major, minor, loc, mat, collection, rot=(1.5708, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=48, minor_segments=12)
    obj = bpy.context.active_object
    obj.name = name
    if mat is not None:
        obj.data.materials.append(mat)
    for col in obj.users_collection:
        col.objects.unlink(obj)
    collection.objects.link(obj)
    return obj


def build():
    reset()
    os.makedirs(EXPORT_DIR, exist_ok=True)
    os.makedirs(GAME_DIR, exist_ok=True)
    os.makedirs(BLEND_DIR, exist_ok=True)

    steel = material('Hull Steel', (0.055, 0.10, 0.14), 0.75, 0.42)
    steel_light = material('Hull Plate', (0.11, 0.16, 0.21), 0.6, 0.5)
    dark = material('Dark Trim', (0.02, 0.035, 0.05), 0.4, 0.6)
    cyan = material('Cyan Emissive', (0.02, 0.05, 0.05), 0.0, 0.3, (0.39, 0.84, 0.77), 6.0)
    amber = material('Amber Emissive', (0.05, 0.04, 0.02), 0.0, 0.3, (0.95, 0.71, 0.27), 5.0)
    green = material('Hydro Emissive', (0.03, 0.06, 0.03), 0.0, 0.4, (0.56, 0.89, 0.42), 3.5)
    coral = material('Alert Emissive', (0.06, 0.02, 0.02), 0.0, 0.3, (1.0, 0.48, 0.35), 4.5)
    panel_tex = textured_material('Panel Texture', os.path.join(TEX_DIR, 'panel.png'))

    modules = {}

    # 1. wall panel 4 x 3 x 0.3 with a lit strip
    c = bpy.data.collections.new('mod_wall')
    bpy.context.scene.collection.children.link(c)
    box('WallBody', (4, 0.3, 3), (0, 0, 1.5), panel_tex, c)
    box('WallTrimTop', (4, 0.36, 0.12), (0, 0, 2.94), steel_light, c)
    box('WallTrimBottom', (4, 0.36, 0.14), (0, 0, 0.07), dark, c)
    box('WallStrip', (3.2, 0.08, 0.06), (0, -0.17, 2.62), cyan, c)
    box('WallRib_A', (0.12, 0.4, 2.6), (-1.5, 0, 1.45), steel, c)
    box('WallRib_B', (0.12, 0.4, 2.6), (1.5, 0, 1.45), steel, c)
    modules['mod_wall'] = c

    # 2. floor plate 4 x 4 with grating and edge light
    c = bpy.data.collections.new('mod_floor')
    bpy.context.scene.collection.children.link(c)
    box('FloorBody', (4, 4, 0.22), (0, 0, -0.11), steel_light, c)
    for i in range(-3, 4):
        box(f'FloorSlat_{i}', (3.9, 0.06, 0.05), (0, i * 0.55, 0.01), dark, c)
    box('FloorEdge', (4, 0.1, 0.05), (0, 1.95, 0.02), amber, c)
    modules['mod_floor'] = c

    # 3. ceiling beam with two lamp tubes
    c = bpy.data.collections.new('mod_beam')
    bpy.context.scene.collection.children.link(c)
    box('BeamBody', (4, 0.7, 0.28), (0, 0, 0), dark, c)
    box('BeamHousing_A', (3.4, 0.16, 0.1), (0, -0.18, -0.16), steel, c)
    box('BeamLamp_A', (3.1, 0.09, 0.04), (0, -0.18, -0.22), cyan, c)
    box('BeamLamp_B', (3.1, 0.09, 0.04), (0, 0.18, -0.22), cyan, c)
    for x in (-1.9, 1.9):
        box(f'BeamBracket_{x}', (0.1, 0.5, 0.5), (x, 0, 0.3), steel, c)
    modules['mod_beam'] = c

    # 4. door frame 2.2 x 2.8 with amber status bar
    c = bpy.data.collections.new('mod_door')
    bpy.context.scene.collection.children.link(c)
    box('DoorLeft', (0.25, 0.5, 2.8), (-1.2, 0, 1.4), steel, c)
    box('DoorRight', (0.25, 0.5, 2.8), (1.2, 0, 1.4), steel, c)
    box('DoorLintel', (2.65, 0.5, 0.3), (0, 0, 2.85), steel_light, c)
    box('DoorPanel_A', (1.0, 0.12, 2.5), (-0.55, 0.1, 1.25), dark, c)
    box('DoorPanel_B', (1.0, 0.12, 2.5), (0.55, 0.1, 1.25), dark, c)
    box('DoorStatus', (0.9, 0.06, 0.06), (0, -0.2, 2.55), amber, c)
    box('DoorSeam', (0.04, 0.16, 2.5), (0, 0.04, 1.25), cyan, c)
    modules['mod_door'] = c

    # 5. terminal 1.4 x 0.6 x 1.2 with screen
    c = bpy.data.collections.new('mod_terminal')
    bpy.context.scene.collection.children.link(c)
    box('TermBase', (1.4, 0.7, 0.9), (0, 0, 0.45), steel, c)
    box('TermScreen', (1.1, 0.08, 0.62), (0, -0.36, 1.05), dark, c)
    box('TermGlow', (1.0, 0.04, 0.5), (0, -0.41, 1.05), cyan, c)
    box('TermKeyboard', (1.0, 0.3, 0.05), (0, -0.5, 0.92), steel_light, c)
    modules['mod_terminal'] = c

    # 6. power pylon 1 x 1 x 4
    c = bpy.data.collections.new('mod_pylon')
    bpy.context.scene.collection.children.link(c)
    box('PylonBase', (1, 1, 0.3), (0, 0, 0.15), dark, c)
    box('PylonSpine', (0.34, 0.34, 4.0), (0, 0, 2.15), steel, c)
    for i in range(4):
        box(f'PylonFin_{i}', (0.9, 0.08, 0.1), (0, 0, 0.7 + i * 0.9), steel_light, c)
        cylinder(f'PylonCoil_{i}', 0.26, 0.12, (0, 0, 0.7 + i * 0.9), cyan, c)
    box('PylonCap', (0.5, 0.5, 0.12), (0, 0, 4.2), cyan, c)
    modules['mod_pylon'] = c

    # 7. cargo crate 1.2 cube
    c = bpy.data.collections.new('mod_crate')
    bpy.context.scene.collection.children.link(c)
    box('CrateBody', (1.2, 1.2, 1.1), (0, 0, 0.55), steel_light, c)
    for x in (-0.55, 0.55):
        box(f'CrateEdge_{x}', (0.1, 1.26, 1.16), (x, 0, 0.55), steel, c)
    box('CrateLabel', (0.7, 0.02, 0.3), (0, -0.61, 0.7), amber, c)
    modules['mod_crate'] = c

    # 8. hydroponic row 3 x 1.2 x 1.0
    c = bpy.data.collections.new('mod_hydro')
    bpy.context.scene.collection.children.link(c)
    box('HydroTrough', (3, 1.0, 0.5), (0, 0, 0.45), steel, c)
    box('HydroWater', (2.9, 0.9, 0.06), (0, 0, 0.72), green, c)
    box('HydroLamp', (2.8, 0.2, 0.08), (0, 0, 1.5), green, c)
    for x in (-1.45, 1.45):
        box(f'HydroPost_{x}', (0.09, 0.09, 1.05), (x, 0, 1.0), steel, c)
    for i in range(5):
        x = -1.1 + i * 0.55
        cylinder(f'HydroPlant_{i}', 0.14, 0.5, (x, 0, 0.95), green, c, verts=10)
    modules['mod_hydro'] = c

    # 9. antenna ring 6 m diameter
    c = bpy.data.collections.new('mod_antenna')
    bpy.context.scene.collection.children.link(c)
    torus('AntennaRing', 3.0, 0.16, (0, 0, 0), steel_light, c)
    torus('AntennaInner', 1.8, 0.1, (0, 0, 0), cyan, c)
    for i in range(8):
        a = i * math.pi / 4
        spoke = box(f'AntennaSpoke_{i}', (2.9, 0.08, 0.08), (0, 0, 0), steel, c)
        spoke.location = (1.45 * math.cos(a), 1.45 * math.sin(a), 0)
        spoke.rotation_euler = (0, 0, a)
    cylinder('AntennaHub', 0.5, 0.4, (0, 0, 0), coral, c)
    modules['mod_antenna'] = c

    # 10. observation glass 4 x 3 with frame
    c = bpy.data.collections.new('mod_glass')
    bpy.context.scene.collection.children.link(c)
    glass = bpy.data.materials.new('Observation Glass')
    glass.use_nodes = True
    bsdf = glass.node_tree.nodes['Principled BSDF']
    bsdf.inputs['Base Color'].default_value = (0.02, 0.05, 0.08, 1)
    bsdf.inputs['Metallic'].default_value = 0.1
    bsdf.inputs['Roughness'].default_value = 0.05
    bsdf.inputs['Alpha'].default_value = 0.35
    glass.blend_method = 'BLEND'
    box('GlassPane', (4, 0.06, 3), (0, 0, 1.5), glass, c)
    box('GlassFrameTop', (4.2, 0.2, 0.18), (0, 0, 3.02), steel, c)
    box('GlassFrameBottom', (4.2, 0.2, 0.18), (0, 0, -0.02), steel, c)
    for x in (-2, 0, 2):
        box(f'GlassMullion_{x}', (0.12, 0.2, 3), (x, 0, 1.5), steel, c)
    modules['mod_glass'] = c

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, 'modules.blend'))

    for name, collection in modules.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in collection.objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = collection.objects[0]
        out = os.path.join(EXPORT_DIR, f'{name}.glb')
        bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True,
                                  export_apply=True, export_yup=True)
        print(f'exported {out}')

    # combined scene for the site render
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.open_mainfile(filepath=os.path.join(BLEND_DIR, 'modules.blend'))
    cols = [c for c in bpy.data.collections]
    for c in cols:
        c.hide_viewport = True
    print('MODULE COUNT', len(modules))
    print('BLENDER KIT OK')


if __name__ == '__main__':
    build()