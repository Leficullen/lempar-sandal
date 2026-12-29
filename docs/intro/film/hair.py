"""Jagoan's hair for the film: his "pendek" cut in finer, layered locks than the
game can afford. Run from the repository root:

    blender -b -P docs/intro/film/hair.py
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts"))
sys.dont_write_bytecode = True
from hair import hair_u, strand, under  # noqa: E402
from shapes import DARK, LIGHT, Shape, interpolate  # noqa: E402

rng = random.Random(4)
shape = Shape()
under(shape)


def lock(spots, width, lift=0.0, bulge=0.0048, light=False):
    first = len(shape.faces)
    strand(shape, spots, width, lift, "point", bulge, 26, False)
    if light:
        while len(shape.mats) < len(shape.faces):
            shape.mats.append(DARK)
        for i in range(first, len(shape.faces)):
            shape.mats[i] = LIGHT


# Sides and back: three layers falling from the crown, each shorter than the one below.
for layer, (ends, step, width, out) in enumerate((
        (((55, 0.50), (80, 0.47), (120, 0.40), (180, 0.33)), 11, 0.0185, 0.000),
        (((55, 0.60), (120, 0.55), (180, 0.50)), 13, 0.0175, 0.004),
        (((55, 0.74), (120, 0.71), (180, 0.68)), 16, 0.0165, 0.0075))):
    a = 62 + layer * 5
    while a < 300 - layer * 5:
        angle = a - 360 if a > 180 else a
        turn = math.sin(math.radians(angle))
        end = interpolate(ends, abs(angle)) + rng.uniform(-0.035, 0.03)
        lean = rng.uniform(-5, 5)
        lock(((angle - 30 * turn, 0.988, 0.004), (angle - 12 * turn, 0.905, 0.017 + out),
              (angle + lean * 0.4, 0.5 * (0.88 + end), 0.018 + out), (angle + lean, end, 0.007 + out * 0.6)),
             width * rng.uniform(0.9, 1.12), rng.uniform(0, 0.002))
        a += step * rng.uniform(0.85, 1.12)

# The curtains: out of the parting, over the forehead and down past the brow.
for s in (1, -1):
    for i, (rise, over, low, end, out) in enumerate((
            (0.885, 14, 27, 0.700, 0.012), (0.905, 20, 36, 0.640, 0.014), (0.925, 27, 44, 0.590, 0.016),
            (0.945, 34, 52, 0.540, 0.017), (0.960, 42, 60, 0.500, 0.018), (0.972, 50, 68, 0.490, 0.018))):
        k = rng.uniform(-2, 2)
        lock(((s * 1, rise, 0.004), (s * over, rise - 0.015, 0.006 + out), (s * (low - 2 + k), max(0.78, end + 0.12), 0.004 + out),
              (s * (low + 5 + k), end + rng.uniform(-0.02, 0.02), 0.003 + out * 0.4)), 0.0155, 0.0008 * (i % 2))
    # loose ones on top, a little lighter
    lock(((s * 2, 0.940, 0.007), (s * 22, 0.935, 0.024), (s * 40, 0.80, 0.025), (s * 47, 0.60, 0.014)), 0.0062, 0.002, 0.003, True)
    lock(((s * 2, 0.975, 0.008), (s * 40, 0.962, 0.026), (s * 62, 0.83, 0.028), (s * 70, 0.64, 0.020)), 0.0058, 0.002, 0.003, True)
    lock(((s * 64, 0.60, 0.006), (s * 68, 0.48, 0.008), (s * 66, 0.33, 0.004)), 0.0085, 0.0, 0.004)
# Two that never lie down.
lock(((150, 0.985, 0.004), (120, 1.0 - 0.012, 0.030), (100, 0.955, 0.048)), 0.0060, 0.0, 0.003)
lock(((-160, 0.985, 0.004), (-140, 0.985, 0.028), (-150, 0.945, 0.044)), 0.0055, 0.0, 0.003)

while len(shape.mats) < len(shape.faces):
    shape.mats.append(DARK)
bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("JagoanHair")
mesh.from_pydata(shape.verts, [], shape.faces)
uv = mesh.uv_layers.new(name="UVMap")
for poly, mat in zip(mesh.polygons, shape.mats):
    poly.use_smooth = True
    for li in poly.loop_indices:
        uv.data[li].uv = (hair_u(shape, mat, mesh.vertices[mesh.loops[li].vertex_index].co), 0.5)
for v in mesh.vertices:
    v.co += Vector((0, 0.018, 0.026))  # HEAD_SHIFT in make_character.py
thing = bpy.data.objects.new("JagoanHair", mesh)
bpy.context.collection.objects.link(thing)
bpy.context.view_layer.objects.active = thing
thing.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=str(Path(__file__).with_name("jagoan_hair.glb")), export_format="GLB", use_selection=True)
print("faces", len(mesh.polygons))
