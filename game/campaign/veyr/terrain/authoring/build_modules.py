"""Build the original Veyr modular meshes in Blender 4.3+.

From the repository root:
    blender --background --factory-startup --python game/campaign/veyr/terrain/authoring/build_modules.py

Dimensions are metres, using Blender X across, Y forward and Z up. glTF export
converts that to Godot X across, -Z forward, Y up. Each module uses origin at
its footprint centre. Gameplay collision and interaction anchors live in Godot.
"""

from math import cos, pi, sin, tau
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[1] / "modules"


def channel(hex_pair):
    value = int(hex_pair, 16) / 255.0
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name, hex_color, metallic=0.0, roughness=0.78):
    rgba = tuple(channel(hex_color[i : i + 2]) for i in (0, 2, 4)) + (1.0,)
    result = bpy.data.materials.new(name)
    result.diffuse_color = rgba
    result.use_nodes = True
    shader = result.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return result


def finish_mesh(obj, finish, chamfer):
    obj.data.materials.append(PALETTE[finish])
    if chamfer:
        bevel = obj.modifiers.new("Worn edges", "BEVEL")
        bevel.width = chamfer
        bevel.segments = 1
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=bevel.name)
    return obj


def box(name, position, dimensions, finish, chamfer=0.025, tilt=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.y = tilt
    return finish_mesh(obj, finish, chamfer)


def cylinder(name, position, radius, depth, finish, *, axis="z", vertices=12, radius_top=None):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius,
        radius2=radius if radius_top is None else radius_top,
        depth=depth,
        location=position,
    )
    obj = bpy.context.object
    obj.name = name
    if axis == "x":
        obj.rotation_euler.y = pi / 2
    elif axis == "y":
        obj.rotation_euler.x = pi / 2
    return finish_mesh(obj, finish, 0)


def ring_sector(name, inner, outer, start, end, height, depth, finish, *, x=0.0, y=0.0):
    vertices = [
        (x + radius * cos(angle), y + side * depth / 2, height + radius * sin(angle))
        for side in (-1, 1)
        for radius, angle in ((inner, start), (outer, start), (outer, end), (inner, end))
    ]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish_mesh(obj, finish, 0)


def arch(broken=False):
    inner, outer, rise = 2.12, 2.74, 2.04
    for side in (-1, 1):
        x = side * 2.43
        box("Plinth", (x, 0, 0.14), (0.9, 1.28, 0.28), "slate", 0.045)
        rows = 4 if not broken or side == -1 else 2
        for row in range(rows):
            shift = (row % 2 - 0.5) * 0.06
            box("Pier ashlar", (x + shift, 0, 0.49 + row * 0.43), (0.63, 0.95, 0.422),
                "ash" if row % 3 == 0 else "stone", 0.038)
        if rows == 4:
            box("Springer", (x, 0, 1.98), (0.88, 1.11, 0.23), "slate", 0.03)
    indices = range(5, 11) if broken else range(11)
    for i in indices:
        start, end = i * pi / 11 + 0.008, (i + 1) * pi / 11 - 0.008
        radius = outer - (0.12 if broken and i == 5 else 0)
        ring_sector("Arch voussoir", inner, radius, start, end, rise, 0.97,
                    "ash" if i % 3 == 1 else "stone")
        ring_sector("Inset moulding", inner, inner + 0.105, start, end, rise, 1.08, "slate")
    if not broken:
        box("Keystone", (0, -0.56, 4.53), (0.38, 0.2, 0.55), "bronze", 0.05)


def bridge_deck():
    box("Laminated deck", (0, 0, -0.29), (4.6, 3, 0.53), "iron", 0.055)
    for i in range(8):
        y = (i - 3.5) * 0.375
        box("Bridge slat", (0, y, -0.08), (4.55, 0.354, 0.16), "wood" if i % 3 else "wood_light", 0.018)
    for side in (-1, 1):
        x = side * 2.08
        box("Iron band", (x, 0, -0.035), (0.15, 2.99, 0.075), "bronze", 0.018)
        for y in (-1.22, 0, 1.22):
            cylinder("Deck rivet", (x, y, 0.012), 0.07, 0.035, "iron", vertices=8)


def pillar():
    box("Plinth", (0, 0, 0.12), (1.35, 1.35, 0.24), "slate", 0.04)
    for row in range(4):
        offset = (row % 2 - 0.5) * 0.025
        box("Pier ashlar", (offset, 0, 0.47 + row * 0.45), (1.19, 1.17, 0.444),
            "ash" if row % 3 == 1 else "stone", 0.022)
    box("Capital", (0, 0, 2.16), (1.35, 1.35, 0.28), "slate", 0.04)
    for y in (-0.597, 0.597):
        box("Recessed band", (0, y, 1.2), (0.16, 0.04, 1.23), "bronze", 0.014)


def portcullis():
    for x in (-1.98, 1.98):
        box("Jamb", (x, 0.18, 1.44), (0.29, 0.45, 2.88), "stone", 0.04)
    for z in (0.42, 1.55, 2.55):
        box("Crossrail", (0, 0, z), (4.1, 0.17, 0.18), "iron")
    for i in range(-5, 6):
        x = i * 0.35
        box("Wrought picket", (x, 0.06, 1.51), (0.1, 0.115, 2.61), "iron", 0.012)
        cylinder("Spear finial", (x, 0.06, 2.91), 0.092, 0.32, "bronze", vertices=4, radius_top=0.0)
        for z in (0.42, 1.55, 2.55):
            cylinder("Clench bolt", (x, -0.12, z), 0.073, 0.07, "bronze", axis="y", vertices=8)


def wheel():
    axle = 1.98
    for y in (-0.37, 0.37):
        for i in range(12):
            start = tau * i / 12 + 0.018
            ring_sector("Rim segment", 1.52, 1.78, start, start + tau / 12 - 0.036,
                        axle, 0.19, "wood_light" if i % 2 else "wood", y=y)
        for i in range(8):
            angle = tau * i / 8
            box("Oak spoke", (0.92 * cos(angle), y, axle + 0.92 * sin(angle)), (1.43, 0.16, 0.18),
                "wood", 0.026, -angle)
    for i in range(12):
        angle = tau * i / 12
        box("Sluice paddle", (1.77 * cos(angle), 0, axle + 1.77 * sin(angle)), (0.34, 1.12, 0.15),
            "slate", 0.016, -angle)
    cylinder("Axle", (0, 0, axle), 0.26, 1.39, "bronze", axis="y")
    cylinder("Axle cap", (0, -0.73, axle), 0.13, 0.18, "iron", axis="y", vertices=8)


def winch():
    box("Bolt plate", (0, 0, 0.085), (0.96, 0.79, 0.17), "iron", 0.045)
    for x in (-0.38, 0.38):
        box("Upright", (x, 0, 0.54), (0.17, 0.28, 0.81), "stone", 0.04)
    cylinder("Drum", (0, 0, 0.7), 0.24, 0.74, "iron", axis="x")
    for x in [-0.24, -0.12, 0.0, 0.12, 0.24]:
        cylinder("Wound track", (x, 0, 0.7), 0.253, 0.062, "bronze", axis="x")
    cylinder("Spindle", (0.52, 0, 0.7), 0.093, 0.37, "iron", axis="x")
    box("Crank", (0.64, 0, 0.97), (0.11, 0.13, 0.66), "iron", 0.02)
    cylinder("Grip", (0.86, 0, 1.24), 0.083, 0.37, "bronze", axis="x")


def bell_mold():
    box("Casting table", (0, 0, 0.12), (2.7, 2.8, 0.24), "iron", 0.06)
    cylinder("Bottom flange", (0, 0, 0.34), 1.1, 0.22, "bronze", vertices=16)
    cylinder("Mold skirt", (0, 0, 0.75), 1.02, 0.65, "stone", vertices=16, radius_top=0.77)
    cylinder("Mold crown", (0, 0, 1.36), 0.77, 0.57, "slate", vertices=16, radius_top=0.55)
    cylinder("Riser", (0, 0, 1.75), 0.27, 0.29, "bronze", vertices=12, radius_top=0.22)
    for i in range(8):
        angle = i * tau / 8
        cylinder("Flange clamp", (1.02 * cos(angle), 1.02 * sin(angle), 0.51), 0.067, 0.22, "iron", vertices=8)


def banner():
    box("Bronze foot", (0, 0, 0.16), (1.0, 0.71, 0.32), "stone", 0.05)
    cylinder("Standard", (-0.58, 0, 2.27), 0.07, 4.19, "iron", vertices=8)
    cylinder("Finial", (-0.58, 0, 4.51), 0.13, 0.38, "bronze", radius_top=0.0, vertices=8)
    cylinder("Crossbar", (0.23, 0, 4.06), 0.07, 1.96, "bronze", axis="x", vertices=10)
    vertices = [(-0.49, 0.01, 4.0), (1.11, 0.01, 4.0), (1.09, -0.06, 2.31),
                (0.75, 0.07, 2.58), (0.4, -0.02, 2.43), (0.07, 0.07, 2.54),
                (-0.53, 0.04, 2.22), (0.28, 0.13, 3.21)]
    mesh = bpy.data.meshes.new("Folded red wool")
    mesh.from_pydata(vertices, [], [(i, (i + 1) % 7, 7) for i in range(7)])
    mesh.update()
    cloth = bpy.data.objects.new("Crimson standard", mesh)
    bpy.context.collection.objects.link(cloth)
    cloth.data.materials.append(PALETTE["cloth"])
    modifier = cloth.modifiers.new("Cloth thickness", "SOLIDIFY")
    modifier.thickness = 0.012
    bpy.context.view_layer.objects.active = cloth
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    for i in range(3):
        box("Bronze emblem stitch", (0.27, -0.045, 3.4 - i * 0.18), (0.59 - i * 0.12, 0.018, 0.055), "bronze", 0)


def tower():
    box("Pier foundation", (0, 0, 0.3), (3.45, 3.45, 0.6), "slate", 0.09)
    for i in range(9):
        width = 2.95 - i * 0.082
        box("Tapered ashlar course", (0, 0, 0.87 + i * 0.58), (width, width, 0.575),
            "ash" if i % 3 == 0 else "stone", 0.04)
    box("Cornice", (0, 0, 6.01), (2.75, 2.75, 0.28), "slate", 0.055)
    for x, y in ((-0.92, -0.92), (0.92, -0.92), (-0.92, 0.92), (0.92, 0.92)):
        box("Broken crenel", (x, y, 6.37), (0.63, 0.63, 0.52), "stone", 0.06)
    for x in (-0.52, 0.52):
        box("Arrow slit", (x, -1.34, 3.4), (0.16, 0.09, 1.13), "iron", 0.009)


def cart():
    box("Split cart bed", (0, 0, 0.48), (2.16, 1.74, 0.18), "wood", 0.04, -0.12)
    for x in (-1.07, 1.07):
        box("Cart rail", (x, 0, 0.68), (0.13, 1.88, 0.27), "wood_light", 0.021)
    for y in (-0.95, 0.95):
        cylinder("Detached wheel", (0.59, y, 0.36), 0.34, 0.12, "wood_light", axis="y")
        cylinder("Iron wheel hub", (0.59, y * 1.095, 0.36), 0.12, 0.13, "iron", axis="y")
    box("Shaft", (-0.83, 0.62, 0.395), (0.16, 2.22, 0.09), "wood_light", 0.02)



def ash_outcrop():
    rocks = [
        ((-1.6, -0.15, 0.61), (3.5, 2.75, 1.95), -0.39, "basalt"),
        ((1.05, 0.24, 0.51), (3.0, 3.28, 1.53), 0.53, "basalt"),
        ((0.18, 1.28, 1.04), (2.66, 2.69, 2.05), 0.24, "stone"),
        ((-2.37, -1.34, 0.26), (1.08, 1.4, 0.73), 0.61, "slate"),
        ((2.48, 0.02, 0.35), (1.27, 1.62, 0.83), -0.36, "slate"),
        ((-0.2, -1.4, 0.19), (1.28, 0.94, 0.56), 0.63, "ash"),
    ]
    for position, dimensions, yaw, finish in rocks:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=position)
        obj = bpy.context.object
        obj.name = "Basalt scree"
        obj.dimensions = dimensions
        obj.rotation_euler.z = yaw
        finish_mesh(obj, finish, 0)


def red_flowers():
    for x, y, height in ((-0.13, 0.08, 0.33), (0.11, 0.1, 0.41), (0.03, -0.15, 0.36),
                         (0.23, -0.22, 0.27), (-0.28, -0.14, 0.29)):
        cylinder("Stem", (x, y, height * 0.5), 0.016, height, "moss", vertices=6)
        cylinder("Petals", (x, y, height), 0.061, 0.035, "cloth", vertices=5, radius_top=0.082)
        cylinder("Pollen", (x, y, height + 0.02), 0.022, 0.012, "bronze", vertices=5)



def trip_hammer():
    for y in (-2.03, 2.03):
        box("Stone footing", (0, y, 0.22), (3.04, 0.67, 0.44), "slate", 0.06)
        box("Cross brace", (0, y, 2.92), (3.12, 0.26, 0.3), "wood_light", 0.04)
        for x in (-1.29, 1.29):
            box("Hammer frame post", (x, y, 1.61), (0.32, 0.31, 2.93), "wood", 0.055)
    for x in (-1.29, 1.29):
        box("Overhead frame beam", (x, 0, 3.07), (0.29, 4.61, 0.27), "wood_light", 0.05)
    cylinder("Cam shaft", (0, -0.16, 2.46), 0.17, 3.09, "iron", axis="x")
    for x, angle in ((-0.62, -0.2), (0.62, 0.13)):
        cylinder("Bronze cam", (x, -0.15, 2.59), 0.39, 0.2, "bronze", axis="x", vertices=12)
        lever = box("Hammer helve", (x, 0.17, 1.92), (0.21, 2.55, 0.21), "wood_light", 0.023)
        lever.rotation_euler.x = angle
        box("Forged strike head", (x, 1.49, 1.72 + angle), (0.46, 0.53, 0.67), "iron", 0.062)
        box("Bed anvil", (x, 1.49, 0.55), (0.91, 0.64, 0.35), "slate", 0.064)
        box("Anvil face", (x, 1.49, 0.78), (0.73, 0.6, 0.12), "bronze", 0.03)
    for i in range(12):
        start = tau * i / 12
        ring_sector("Flywheel rim", 0.68, 0.87, start + 0.013, start + tau / 12 - 0.013,
                    1.11, 0.2, "iron", x=0.0, y=-1.42)
        if i % 2 == 0:
            box("Flywheel spoke", (0.42 * cos(start), -1.42, 1.11 + 0.42 * sin(start)),
                (0.65, 0.13, 0.07), "bronze", 0.013, -start)
    cylinder("Flywheel hub", (0, -1.42, 1.11), 0.23, 0.36, "bronze", axis="y")


def bridge_chain():
    for y in (-2.11, 2.11):
        box("Pier shoe", (0, y, 0.15), (0.45, 0.69, 0.3), "stone", 0.044)
        box("Chain post", (0, y, 0.87), (0.23, 0.23, 1.35), "iron", 0.04)
        box("Post cap", (0, y, 1.53), (0.34, 0.34, 0.18), "bronze", 0.04)
    for i in range(-9, 10):
        y = i * 0.22
        height = 0.83 + 0.091 * y * y
        if i % 2 == 0:
            link = cylinder("Edge link", (0, y, height), 0.105, 0.235, "iron", axis="y", vertices=8)
            link.scale.x = 0.45
        else:
            ring_sector("Forged link", 0.063, 0.119, 0, pi, height, 0.08, "bronze", y=y)
            ring_sector("Forged link return", 0.063, 0.119, pi, tau, height, 0.08, "bronze", y=y)


def furnace_stack():
    box("Stack foundation", (0, 0, 0.17), (2.56, 2.77, 0.34), "slate", 0.055)
    cylinder("Refractory crucible", (0, 0, 0.88), 1.13, 1.31, "stone", vertices=12, radius_top=0.89)
    cylinder("Riveted smoke hood", (0, 0, 1.75), 1.15, 0.68, "iron", vertices=12, radius_top=0.54)
    cylinder("Flue", (0, 0, 2.76), 0.43, 1.45, "iron", vertices=12)
    cylinder("Weather hood", (0, 0, 3.57), 0.63, 0.29, "bronze", vertices=12, radius_top=0.49)
    cylinder("Soot mouth", (0, 0, 3.721), 0.37, 0.023, "basalt", vertices=12)
    for z in (0.43, 1.38, 2.41, 3.11):
        radius = 1.02 if z < 2 else 0.47
        cylinder("Retaining band", (0, 0, z), radius, 0.09, "bronze", vertices=12)
    for x in (-0.66, 0.66):
        box("Stove leg", (x, -0.87, 0.53), (0.32, 0.45, 0.84), "iron", 0.033)
    box("Grate back", (0, -0.92, 0.9), (0.92, 0.18, 0.6), "iron", 0.053)
    for x in (-0.36, -0.18, 0, 0.18, 0.36):
        box("Hot vent", (x, -1.02, 0.94), (0.07, 0.055, 0.36), "bronze", 0.012)


def export_module(name, sculpt):
    before = set(bpy.context.scene.objects)
    sculpt()
    parts = sorted(set(bpy.context.scene.objects) - before, key=lambda node: node.name)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    module = bpy.context.object
    module.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), use_selection=True,
                             export_format="GLB", export_yup=True, export_materials="EXPORT")
    bpy.data.objects.remove(module, do_unlink=True)


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
PALETTE = {
    "ash": material("Pearl ash", "7c716a"),
    "basalt": material("Weathered basalt", "504753"),
    "moss": material("Ash garden stem", "66715a"),
    "stone": material("Volcanic tuff", "625752"),
    "slate": material("Soot-dark coping", "49474d"),
    "iron": material("Hammered iron", "3e3c46", 0.55, 0.62),
    "bronze": material("Dull bell bronze", "af8659", 0.54, 0.53),
    "wood": material("Blackened oak", "574338"),
    "wood_light": material("Oak endgrain", "826351"),
    "cloth": material("Red wool", "a23d3d", 0.0, 0.96),
}
OUTPUT.mkdir(exist_ok=True)
for name, sculpt in {
    "ash_cart": cart,
    "ash_outcrop": ash_outcrop,
    "ashlar_pillar": pillar,
    "bell_mold": bell_mold,
    "bridge_deck": bridge_deck,
    "broken_arch": lambda: arch(broken=True),
    "crimson_standard": banner,
    "gate_arch": arch,
    "iron_portcullis": portcullis,
    "red_flowers": red_flowers,
    "sluice_wheel": wheel,
    "weir_tower": tower,
    "winding_drum": winch,
    "bridge_chain": bridge_chain,
    "furnace_stack": furnace_stack,
    "trip_hammer": trip_hammer,
}.items():
    export_module(name, sculpt)
