"""Render Vesper and MOON portraits from the shipped meshes, without changing their materials.

From the repository root, using Blender 4.x or later:
  blender -b -t 4 --python tests/tools/capture/render_signature_loadout_icons.py -- OUTPUT_DIR
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
OUTPUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUTPUT.mkdir(parents=True, exist_ok=True)


def import_asset(relative_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / relative_path))
    return bpy.context.scene


def moon_stage():
    scene = import_asset("game/weapons/gauntlets/moon.glb")
    # Lay out the two actual fists as a matching pair, crest/front facing camera.
    # Hide the greaves here so the thumbnail emphasizes the weapon rather than the outfit.
    face_front = Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
    for part in scene.objects:
        if part.name.startswith(("Shin", "Foot")):
            part.hide_render = True
    for name, offset, lean, yaw in [
        ("FistL", Vector((-0.091, 0.004, -0.012)), -13, 13),
        ("FistR", Vector((0.091, 0.021, 0.016)), 15, -17),
    ]:
        fist = scene.objects[name]
        fist.matrix_world = (
            Matrix.Translation(offset)
            @ Matrix.Rotation(math.radians(yaw), 4, "Z")
            @ Matrix.Rotation(math.radians(lean), 4, "Y")
            @ face_front
        )
    return scene


def vesper_stage():
    scene = import_asset("game/weapons/katana/vesper.glb")
    model = scene.objects["Model"]
    model.matrix_world = Matrix.Rotation(math.radians(224), 4, "Y") @ model.matrix_world
    return scene


def render(scene, name):
    bpy.context.view_layer.update()
    points = [
        obj.matrix_world @ Vector(corner)
        for obj in scene.objects
        if obj.type == "MESH" and not obj.hide_render
        for corner in obj.bound_box
    ]
    lo = Vector(min(point[axis] for point in points) for axis in range(3))
    hi = Vector(max(point[axis] for point in points) for axis in range(3))
    center = (lo + hi) / 2
    span = max(hi.x - lo.x, hi.z - lo.z)
    scale = span * 1.14
    camera_data = bpy.data.cameras.new("Orthographic portrait")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = scale
    camera = bpy.data.objects.new(camera_data.name, camera_data)
    scene.collection.objects.link(camera)
    camera.location = center + Vector((0, -span * 3, 0))
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera

    # Broad neutral key/fill strips keep the violet gems and silver bevels legible.
    # Their energy scales with distance, so no material edits or saturation tricks are needed.
    for label, x, y, z, power, color, spread in [
        ("Key", -0.95, -1.35, 1.50, 130, (1.00, 0.98, 0.96), 1.38),
        ("Fill", 0.65, -1.10, 0.20, 54, (0.88, 0.94, 1.00), 1.65),
        ("Rim", 0.85, 0.35, 0.95, 90, (1.00, 0.95, 0.83), 1.32),
        ("Bounce", -0.32, -0.65, -0.80, 20, (0.94, 0.91, 1.00), 1.85),
    ]:
        data = bpy.data.lights.new(label, "AREA")
        data.energy = power * span * span
        data.size = spread * span
        data.color = color
        light = bpy.data.objects.new(label, data)
        scene.collection.objects.link(light)
        light.location = center + Vector((x, y, z)) * span
        light.rotation_euler = (center - light.location).to_track_quat("-Z", "Y").to_euler()

    scene.world = bpy.data.worlds.new("Studio ambient")
    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes["Background"]
    background.inputs[0].default_value = (0.46, 0.46, 0.50, 1)
    background.inputs[1].default_value = 0.38
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 64
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "AgX"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(OUTPUT / f"{name}.png")
    bpy.ops.render.render(write_still=True)


render(vesper_stage(), "katana")
render(moon_stage(), "gauntlets")
