"""Build and render 4 detailed Indonesian ethnomathematics 3D scenes in Blender 5.2 LTS.

Generates:
  - High-resolution editorial miniature renders (1200x800 PNG) for both:
      app/assets/images/hero_<topic>.png
      dashboard/public/images/<topic>.png
  - Clean GLB models for:
      app/assets/models/<topic>.glb (plus atap_kampung_naga.glb for ARCore compatibility)

Run headless with:
  blender.exe -b --python scripts/build_blender_assets.py
"""

from __future__ import annotations

import math
import shutil
from pathlib import Path

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector


ROOT = Path(__file__).resolve().parent.parent
APP_IMG_DIR = ROOT / "app" / "assets" / "images"
APP_MODEL_DIR = ROOT / "app" / "assets" / "models"
DASH_IMG_DIR = ROOT / "dashboard" / "public" / "images"

for d in (APP_IMG_DIR, APP_MODEL_DIR, DASH_IMG_DIR):
    d.mkdir(parents=True, exist_ok=True)


# ---------------------------------------------------------------------------
# Scene & render helpers
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def configure_render(samples: int = 48, width: int = 1200, height: int = 800):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences

    used_gpu = False
    for backend in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
        try:
            prefs.compute_device_type = backend
            prefs.get_devices()
            devs = [d for d in prefs.devices if d.type == backend]
            if devs:
                for d in prefs.devices:
                    d.use = (d.type == backend) or (d.type == "CPU")
                scene.cycles.device = "GPU"
                used_gpu = True
                break
        except Exception:
            continue
    if not used_gpu:
        scene.cycles.device = "CPU"

    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.02
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3

    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX" if "AgX" in [
        i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items
    ] else "Filmic"
    scene.view_settings.look = "Medium High Contrast" if "Medium High Contrast" in [
        i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["look"].enum_items
    ] else "None"
    scene.view_settings.exposure = 0.15


def setup_world_and_lights(warm_key: float = 3.2):
    scene = bpy.context.scene
    world = bpy.data.worlds.new("VELWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.04, 0.14, 0.095, 1.0)
    mid = ramp.color_ramp.elements.new(0.495)
    mid.color = (0.095, 0.23, 0.16, 1.0)
    top_low = ramp.color_ramp.elements.new(0.515)
    top_low.color = (0.58, 0.74, 0.67, 1.0)
    ramp.color_ramp.elements[3].position = 0.78
    ramp.color_ramp.elements[3].color = (0.85, 0.92, 0.88, 1.0)

    nt.links.new(tex_coord.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.05
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    # Warm golden morning sun key light
    key_data = bpy.data.lights.new("KeySun", type="SUN")
    key_data.energy = warm_key
    key_data.angle = math.radians(5.0)
    key_data.color = (1.0, 0.93, 0.80)
    key_obj = bpy.data.objects.new("KeySun", key_data)
    scene.collection.objects.link(key_obj)
    key_obj.rotation_euler = Euler((math.radians(48), math.radians(16), math.radians(46)))

    # Soft cool sky fill light
    fill_data = bpy.data.lights.new("FillArea", type="AREA")
    fill_data.energy = 160.0
    fill_data.size = 12.0
    fill_data.color = (0.82, 0.94, 1.0)
    fill_obj = bpy.data.objects.new("FillArea", fill_data)
    scene.collection.objects.link(fill_obj)
    fill_obj.location = (-8.0, -5.0, 6.0)
    direction = Vector((0, 0, 1.3)) - fill_obj.location
    fill_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    # Subtle warm rim backlight to outline silhouettes crisply
    rim_data = bpy.data.lights.new("RimArea", type="AREA")
    rim_data.energy = 210.0
    rim_data.size = 8.0
    rim_data.color = (1.0, 0.84, 0.56)
    rim_obj = bpy.data.objects.new("RimArea", rim_data)
    scene.collection.objects.link(rim_obj)
    rim_obj.location = (-3.5, 8.5, 5.2)
    direction = Vector((0, 0, 1.4)) - rim_obj.location
    rim_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def setup_camera(location: tuple[float, float, float], target: tuple[float, float, float], lens: float = 48.0):
    cam_data = bpy.data.cameras.new("HeroCam")
    cam_data.lens = lens
    cam_data.clip_start = 0.05
    cam_data.clip_end = 200.0
    cam_data.dof.use_dof = True
    cam_data.dof.focus_distance = (Vector(target) - Vector(location)).length
    cam_data.dof.aperture_fstop = 7.1

    cam_obj = bpy.data.objects.new("HeroCam", cam_data)
    bpy.context.scene.collection.objects.link(cam_obj)
    cam_obj.location = location
    direction = Vector(target) - Vector(location)
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam_obj
    return cam_obj


# ---------------------------------------------------------------------------
# Procedural PBR material library (locale-safe node lookup by node.type)
# ---------------------------------------------------------------------------

def _principled(mat):
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    return nt, bsdf


def make_wood_material(name: str, color_a: tuple, color_b: tuple, roughness: float = 0.58, scale: float = 6.0):
    mat = bpy.data.materials.new(name)
    nt, bsdf = _principled(mat)
    bsdf.inputs["Roughness"].default_value = roughness

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale, scale * 0.25, scale)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 3.5
    noise.inputs["Detail"].default_value = 8.0
    noise.inputs["Distortion"].default_value = 1.6

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = (*color_a, 1.0)
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = (*color_b, 1.0)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.14
    bump.inputs["Distance"].default_value = 0.01

    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_woven_bamboo_material(name: str):
    mat = bpy.data.materials.new(name)
    nt, bsdf = _principled(mat)
    bsdf.inputs["Roughness"].default_value = 0.72

    tc = nt.nodes.new("ShaderNodeTexCoord")
    wave1 = nt.nodes.new("ShaderNodeTexWave")
    wave1.wave_type = "BANDS"
    wave1.bands_direction = "X"
    wave1.inputs["Scale"].default_value = 14.0
    wave1.inputs["Distortion"].default_value = 0.4

    wave2 = nt.nodes.new("ShaderNodeTexWave")
    wave2.wave_type = "BANDS"
    wave2.bands_direction = "Y"
    wave2.inputs["Scale"].default_value = 14.0
    wave2.inputs["Distortion"].default_value = 0.4

    mix = nt.nodes.new("ShaderNodeMath")
    mix.operation = "ADD"

    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.5

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.15
    ramp.color_ramp.elements[0].color = (0.58, 0.45, 0.24, 1.0)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (0.85, 0.73, 0.47, 1.0)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.25
    bump.inputs["Distance"].default_value = 0.015

    nt.links.new(tc.outputs["Object"], wave1.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], wave2.inputs["Vector"])
    nt.links.new(wave1.outputs["Fac"], mix.inputs[0])
    nt.links.new(wave2.outputs["Fac"], mix.inputs[1])
    nt.links.new(mix.outputs["Value"], mul.inputs[0])
    nt.links.new(mul.outputs["Value"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(mul.outputs["Value"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_thatch_material(name: str):
    mat = bpy.data.materials.new(name)
    nt, bsdf = _principled(mat)
    bsdf.inputs["Roughness"].default_value = 0.94

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (24.0, 2.5, 24.0)

    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 9.0
    noise.inputs["Detail"].default_value = 14.0
    noise.inputs["Roughness"].default_value = 0.78

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.22
    ramp.color_ramp.elements[0].color = (0.025, 0.020, 0.017, 1.0)
    ramp.color_ramp.elements[1].position = 0.80
    ramp.color_ramp.elements[1].color = (0.095, 0.072, 0.055, 1.0)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.62
    bump.inputs["Distance"].default_value = 0.035

    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_stone_material(name: str, base_dark=(0.14, 0.14, 0.14), base_light=(0.30, 0.29, 0.27), roughness=0.82, bump_str=0.35):
    mat = bpy.data.materials.new(name)
    nt, bsdf = _principled(mat)
    bsdf.inputs["Roughness"].default_value = roughness

    tc = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 8.0
    noise.inputs["Detail"].default_value = 10.0
    noise.inputs["Roughness"].default_value = 0.7

    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 6.0

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.2
    ramp.color_ramp.elements[0].color = (*base_dark, 1.0)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (*base_light, 1.0)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_str
    bump.inputs["Distance"].default_value = 0.02

    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], vor.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_clay_tile_material(name: str):
    mat = bpy.data.materials.new(name)
    nt, bsdf = _principled(mat)
    bsdf.inputs["Roughness"].default_value = 0.48

    tc = nt.nodes.new("ShaderNodeTexCoord")
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "Z"
    wave.inputs["Scale"].default_value = 14.0
    wave.inputs["Distortion"].default_value = 0.5

    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6.0
    noise.inputs["Detail"].default_value = 6.0

    mix = nt.nodes.new("ShaderNodeMath")
    mix.operation = "ADD"
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.5

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.18
    ramp.color_ramp.elements[0].color = (0.28, 0.10, 0.04, 1.0)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (0.62, 0.24, 0.09, 1.0)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.34
    bump.inputs["Distance"].default_value = 0.02

    nt.links.new(tc.outputs["Object"], wave.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(wave.outputs["Fac"], mix.inputs[0])
    nt.links.new(noise.outputs["Fac"], mix.inputs[1])
    nt.links.new(mix.outputs["Value"], mul.inputs[0])
    nt.links.new(mul.outputs["Value"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(mul.outputs["Value"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_simple_pbr(name: str, color: tuple[float, float, float], metallic: float = 0.0, roughness: float = 0.5, emission: tuple[float, float, float] | None = None, emission_strength: float = 0.0):
    mat = bpy.data.materials.new(name)
    _, bsdf = _principled(mat)
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


# ---------------------------------------------------------------------------
# Geometry creation utilities
# ---------------------------------------------------------------------------

def link_obj(obj, collection=None):
    col = collection or bpy.context.scene.collection
    if obj.name not in col.objects:
        col.objects.link(obj)
    return obj


def add_box(name: str, size: tuple[float, float, float], location: tuple[float, float, float], mat, bevel: float = 0.0, rotation=(0.0, 0.0, 0.0)):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj)
    obj.location = location
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)

    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    return obj


def shade_smooth(obj):
    if hasattr(obj.data, "polygons"):
        for poly in obj.data.polygons:
            poly.use_smooth = True


def add_cylinder(name: str, radius: float, depth: float, location: tuple[float, float, float], mat, vertices: int = 32, rotation=(0.0, 0.0, 0.0), bevel: float = 0.0, smooth: bool = True, crisp_caps: bool = True):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=vertices, radius1=radius, radius2=radius, depth=depth)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj)
    obj.location = location
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    if smooth:
        shade_smooth(obj)
        if crisp_caps:
            es = obj.modifiers.new("EdgeSplit", "EDGE_SPLIT")
            es.split_angle = math.radians(35)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    return obj


def add_ground_stage(radius: float = 48.0):
    grass_mat = make_stone_material(
        "ForestGround",
        base_dark=(0.045, 0.145, 0.090),
        base_light=(0.105, 0.245, 0.148),
        roughness=0.92,
        bump_str=0.22,
    )
    return add_cylinder("GroundDisc", radius=radius, depth=0.36, location=(0, 0, -0.18), mat=grass_mat, vertices=64)


def add_foliage_cluster(x: float, y: float, z: float, scale: float, leaf_mat, seed: int = 0):
    for i in range(5):
        ang = seed * 1.4 + i * 1.28
        dx = math.cos(ang) * 0.28 * scale
        dy = math.sin(ang) * 0.28 * scale
        r = (0.30 + 0.11 * ((i + seed) % 3)) * scale
        mesh = bpy.data.meshes.new(f"Bush_{seed}_{i}")
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
        for v in bm.verts:
            n = math.sin(v.co.x * 5.0 + seed) * math.cos(v.co.y * 5.0 + i) * 0.06 * r
            v.co += v.co.normalized() * n
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"Bush_{seed}_{i}", mesh)
        link_obj(obj)
        obj.location = (x + dx, y + dy, z + r * 0.62)
        obj.scale = (1.0, 1.0, 0.78)
        obj.data.materials.append(leaf_mat)
        shade_smooth(obj)


# ---------------------------------------------------------------------------
# 1. Kampung Naga (Rumah Adat Sunda Julang Ngapak - Prisma Segitiga)
# ---------------------------------------------------------------------------

def build_kampung_naga(export_glb: Path):
    clear_scene()
    configure_render()
    setup_world_and_lights(warm_key=3.4)

    teak = make_wood_material("Teak", (0.11, 0.065, 0.036), (0.24, 0.14, 0.08), roughness=0.52)
    warm_wood = make_wood_material("FloorWood", (0.22, 0.14, 0.08), (0.38, 0.25, 0.14), roughness=0.60)
    bamboo = make_woven_bamboo_material("Bilik")
    ijuk = make_thatch_material("IjukThatch")
    riverstone = make_stone_material("RiverStone", (0.22, 0.22, 0.21), (0.42, 0.40, 0.37), roughness=0.84, bump_str=0.35)
    moss_leaf = make_stone_material("LeafFoliage", (0.04, 0.16, 0.08), (0.11, 0.30, 0.14), roughness=0.82, bump_str=0.35)
    interior_glow = make_simple_pbr("WarmInterior", (0.85, 0.55, 0.22), roughness=0.9, emission=(1.0, 0.62, 0.25), emission_strength=1.4)

    add_ground_stage(radius=8.5)

    # Stone garden terrace courtyard & perimeter boulders
    add_box("Courtyard", (5.4, 7.0, 0.10), (0.0, 0.0, 0.05), riverstone, bevel=0.02)

    # Stilt umpak plinths & timber posts
    xs = [-1.55, 0.0, 1.55]
    ys = [-2.55, -0.85, 0.85, 2.55]
    for xi in xs:
        for yi in ys:
            add_cylinder("Umpak", radius=0.14, depth=0.22, location=(xi, yi, 0.19), mat=riverstone, vertices=8, bevel=0.015)
            add_box("StiltPost", (0.11, 0.11, 0.42), (xi, yi, 0.46), teak, bevel=0.01)

    # Underframe floor beams & timber veranda deck
    for yi in ys:
        add_box("CrossBeam", (3.35, 0.12, 0.14), (0.0, yi, 0.64), teak, bevel=0.01)
    for xi in (-1.55, -0.78, 0.0, 0.78, 1.55):
        add_box("LongBeam", (0.11, 5.4, 0.12), (xi, 0.0, 0.72), teak, bevel=0.01)

    # Planked veranda deck + golodog bamboo stair steps with aligned stringers
    for k in range(28):
        py = -2.62 + k * (5.24 / 27)
        add_box(f"DeckPlank_{k}", (3.4, 0.17, 0.05), (0.0, py, 0.80), warm_wood, bevel=0.008)
    for step_i in range(3):
        add_box(f"Stair_{step_i}", (0.78, 0.20, 0.055), (0.85, -2.85 - step_i * 0.22, 0.62 - step_i * 0.21), warm_wood, bevel=0.01)
    add_box("RailL", (0.06, 0.86, 0.07), (0.47, -3.05, 0.39), teak, rotation=(math.radians(43), 0, 0))
    add_box("RailR", (0.06, 0.86, 0.07), (1.23, -3.05, 0.39), teak, rotation=(math.radians(43), 0, 0))

    # Woven bamboo cabin walls set back behind front porch
    wall_y_front = -1.65
    wall_y_back = 2.45
    cabin_len = wall_y_back - wall_y_front
    cabin_cy = (wall_y_front + wall_y_back) * 0.5
    add_box("CabinBilik", (2.88, cabin_len, 1.48), (0.0, cabin_cy, 1.54), bamboo, bevel=0.015)

    # Timber framing posts & horizontal lintels around cabin
    for px in (-1.45, 0.0, 1.45):
        add_box("FrontFrame", (0.11, 0.11, 1.56), (px, wall_y_front - 0.03, 1.56), teak, bevel=0.01)
        add_box("RearFrame", (0.11, 0.11, 1.56), (px, wall_y_back + 0.03, 1.56), teak, bevel=0.01)
    add_box("TopPlateL", (0.12, 5.25, 0.12), (-1.48, 0.0, 2.28), teak, bevel=0.01)
    add_box("TopPlateR", (0.12, 5.25, 0.12), (1.48, 0.0, 2.28), teak, bevel=0.01)

    # Porch posts up to eave
    for py in (-2.55,):
        add_box("PorchColL", (0.11, 0.11, 1.50), (-1.48, py, 1.54), teak, bevel=0.01)
        add_box("PorchColR", (0.11, 0.11, 1.50), (1.48, py, 1.54), teak, bevel=0.01)

    # Traditional wooden paneled door & slatted lattice window on front facade
    add_box("DoorFrame", (0.76, 0.12, 1.24), (0.62, wall_y_front - 0.05, 1.42), teak, bevel=0.01)
    add_box("DoorPanel", (0.60, 0.09, 1.12), (0.62, wall_y_front - 0.07, 1.40), warm_wood, bevel=0.008)
    add_box("DoorGlow", (0.38, 0.05, 0.28), (0.62, wall_y_front - 0.10, 1.72), interior_glow)
    add_box("WinFrame", (1.02, 0.12, 0.66), (-0.65, wall_y_front - 0.05, 1.66), teak, bevel=0.01)
    add_box("WinBack", (0.88, 0.07, 0.52), (-0.65, wall_y_front - 0.07, 1.66), interior_glow)
    for bar in range(6):
        add_box(f"WinBar_{bar}", (0.045, 0.08, 0.56), (-1.04 + bar * 0.155, wall_y_front - 0.09, 1.66), teak)

    # --- Triangular Prism Roof (Julang Ngapak layered ijuk thatch) ---
    # Scaled 6 x 4 x 10 m -> half_base = 2.08, prism_height = 2.02, half_len = 2.96
    hb = 2.08
    rh = 2.02
    hl = 2.96
    base_z = 2.22

    # Gable triangles (woven bamboo + crisp dark timber bargeboards)
    for sign, gy in ((-1, -hl + 0.08), (1, hl - 0.08)):
        mesh = bpy.data.meshes.new(f"GableTri_{sign}")
        bm = bmesh.new()
        v0 = bm.verts.new((-hb * 0.90, gy, base_z))
        v1 = bm.verts.new((hb * 0.90, gy, base_z))
        v2 = bm.verts.new((0, gy, base_z + rh * 0.94))
        bm.faces.new((v0, v1, v2))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.06)
        bm.to_mesh(mesh)
        bm.free()
        gobj = bpy.data.objects.new(f"GableTri_{sign}", mesh)
        link_obj(gobj)
        gobj.data.materials.append(bamboo)

    # Continuous solid sloped roof planes + layered overlapping ijuk shingle courses
    slope_len = math.hypot(hb, rh)
    slope_ang = math.atan2(rh, hb)
    for side_sign in (-1, 1):
        # Continuous dark timber/ijuk deck underneath courses so zero gaps show
        add_box(
            f"RoofDeck_{side_sign}",
            (slope_len + 0.18, hl * 2.02, 0.08),
            (side_sign * hb * 0.5, 0.0, base_z + rh * 0.5 + 0.02),
            ijuk,
            bevel=0.015,
            rotation=(0.0, side_sign * slope_ang, 0.0),
        )
        courses = 9
        for c in range(courses):
            t_mid = (c + 0.5) / courses
            flare = 0.08 if c == 0 else (0.03 if c == 1 else 0.0)
            cx = side_sign * hb * (1.0 - t_mid)
            cz = base_z + rh * t_mid + 0.09 - flare * 0.5
            course_w = slope_len / courses * 1.18
            add_box(
                f"Ijuk_{side_sign}_{c}",
                (course_w, hl * 2.04, 0.075),
                (cx, 0.0, cz),
                ijuk,
                bevel=0.015,
                rotation=(0.0, side_sign * (slope_ang - flare * 1.6), 0.0),
            )
        # Bargeboard trim strips along front/back gables highlighting triangle outline
        for gy in (-hl + 0.02, hl - 0.02):
            add_box(
                f"Barge_{side_sign}_{gy}",
                (slope_len + 0.18, 0.07, 0.10),
                (side_sign * hb * 0.5, gy, base_z + rh * 0.5 + 0.05),
                teak,
                bevel=0.012,
                rotation=(0.0, side_sign * slope_ang, 0.0),
            )

    # Thick ridge cap (suhunan) + crossed bamboo horn finials (cagak gunting)
    add_box("RidgeCap", (0.28, hl * 2.08, 0.16), (0.0, 0.0, base_z + rh + 0.09), teak, bevel=0.025)
    for hy in (-hl - 0.04, hl + 0.04):
        for h_sign in (-1, 1):
            add_cylinder(
                f"Horn_{hy}_{h_sign}",
                radius=0.052,
                depth=0.96,
                location=(h_sign * 0.03, hy, base_z + rh + 0.28),
                mat=teak,
                vertices=14,
                rotation=(0.0, h_sign * math.radians(26), 0.0),
            )

    # Lush Sundanese foliage clusters flanking the stilt house
    add_foliage_cluster(-3.4, -1.6, 0.0, 1.15, moss_leaf, seed=1)
    add_foliage_cluster(3.4, 1.5, 0.0, 1.25, moss_leaf, seed=2)
    add_foliage_cluster(-3.0, 2.9, 0.0, 1.05, moss_leaf, seed=3)

    # Render editorial 3/4 architectural hero with generous headroom for crossed horns
    setup_camera(location=(8.0, -10.0, 4.35), target=(0.0, -0.15, 2.05), lens=44.0)
    app_out = APP_IMG_DIR / "hero_kampung_naga.png"
    bpy.context.scene.render.filepath = str(app_out)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(app_out, DASH_IMG_DIR / "kampung_naga.png")

    # Build clean prism GLB in meters scale for ARCore viewer (save separately without terrain)
    export_prism_glb(export_glb)


def export_prism_glb(out_path: Path):
    """Exports clean architectural Kampung Naga roof prism mesh (centered over origin) to GLB."""
    clear_scene()
    mesh = bpy.data.meshes.new("AtapKampungNaga")
    bm = bmesh.new()
    # Normalized AR scale (~18 cm wide over 12 cm marker)
    hb, h, hl = 0.09, 0.12, 0.15
    a = bm.verts.new((-hb, 0.0, -hl))
    b = bm.verts.new((hb, 0.0, -hl))
    c = bm.verts.new((0.0, h, -hl))
    d = bm.verts.new((-hb, 0.0, hl))
    e = bm.verts.new((hb, 0.0, hl))
    f = bm.verts.new((0.0, h, hl))
    f1 = bm.faces.new((a, c, b))
    f2 = bm.faces.new((d, e, f))
    f3 = bm.faces.new((a, d, f, c))
    f4 = bm.faces.new((b, c, f, e))
    f1.material_index = 0
    f2.material_index = 0
    f3.material_index = 1
    f4.material_index = 1
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("AtapKampungNaga", mesh)
    link_obj(obj)
    obj.data.materials.append(make_simple_pbr("MintGable", (0.50, 0.89, 0.71), roughness=0.45))
    obj.data.materials.append(make_thatch_material("IjukGLB"))
    bpy.ops.export_scene.gltf(filepath=str(out_path), export_format="GLB", use_selection=False)


# ---------------------------------------------------------------------------
# 2. Pendopo Joglo (Limas Segiempat - Arsitektur Jawa)
# ---------------------------------------------------------------------------

def build_pendopo_joglo():
    clear_scene()
    configure_render()
    setup_world_and_lights(warm_key=3.5)

    teak = make_wood_material("JogloTeak", (0.14, 0.08, 0.04), (0.28, 0.16, 0.08), roughness=0.48)
    clay = make_clay_tile_material("GentengClay")
    stone = make_stone_material("PendopoStone", (0.24, 0.22, 0.19), (0.44, 0.40, 0.35), roughness=0.78)
    brass = make_simple_pbr("BrassFinial", (0.88, 0.65, 0.22), metallic=0.88, roughness=0.25)
    lantern_glow = make_simple_pbr("LanternGlow", (1.0, 0.78, 0.36), roughness=0.3, emission=(1.0, 0.72, 0.28), emission_strength=4.0)
    leaf = make_stone_material("Foliage", (0.04, 0.15, 0.07), (0.10, 0.28, 0.13), roughness=0.82)

    add_ground_stage(radius=8.5)

    # Raised stepped batur stone terrace (8x8 proportion -> 5.2 x 5.2 units)
    add_box("BaturLower", (5.6, 5.6, 0.24), (0, 0, 0.12), stone, bevel=0.025)
    add_box("BaturUpper", (5.1, 5.1, 0.22), (0, 0, 0.34), stone, bevel=0.02)
    # Front stone steps
    add_box("Steps1", (1.6, 0.55, 0.16), (0, -2.9, 0.08), stone, bevel=0.015)
    add_box("Steps2", (1.4, 0.35, 0.16), (0, -2.7, 0.24), stone, bevel=0.015)

    # 4 Soko Guru inner main pillars + 12 perimeter pillars on stone umpak
    inner = 1.05
    outer = 2.20
    for sx in (-inner, inner):
        for sy in (-inner, inner):
            add_cylinder("UmpakIn", radius=0.14, depth=0.18, location=(sx, sy, 0.54), mat=stone, vertices=4, rotation=(0, 0, math.radians(45)), bevel=0.01)
            add_box("SokoGuru", (0.16, 0.16, 2.05), (sx, sy, 1.56), teak, bevel=0.015)
    for sx in (-outer, -0.75, 0.75, outer):
        for sy in (-outer, -0.75, 0.75, outer):
            if abs(sx) < outer and abs(sy) < outer:
                continue
            add_cylinder("UmpakOut", radius=0.11, depth=0.14, location=(sx, sy, 0.52), mat=stone, vertices=8, bevel=0.01)
            add_box("SokoOut", (0.12, 0.12, 1.55), (sx, sy, 1.32), teak, bevel=0.01)

    # Stepped tumpang sari beams
    add_box("OuterBeam", (outer * 2 + 0.15, outer * 2 + 0.15, 0.14), (0, 0, 2.10), teak, bevel=0.01)
    add_box("InnerBeam1", (inner * 2 + 0.3, inner * 2 + 0.3, 0.16), (0, 0, 2.55), teak, bevel=0.015)
    add_box("InnerBeam2", (inner * 1.4, inner * 1.4, 0.14), (0, 0, 2.75), teak, bevel=0.015)

    # Warm glowing Javanese brass lamp hanging inside center
    add_cylinder("LampChain", radius=0.015, depth=0.65, location=(0, 0, 2.38), mat=brass, vertices=8)
    add_cylinder("LampBody", radius=0.14, depth=0.22, location=(0, 0, 1.98), mat=lantern_glow, vertices=12)
    add_cylinder("LampCap", radius=0.20, depth=0.06, location=(0, 0, 2.10), mat=brass, vertices=12)

    # Tier 1 perimeter shallow pyramid skirt + Tier 2 steep square pyramid (Limas Segiempat)
    def add_pyramid_skirt(base_r: float, top_r: float, z0: float, z1: float, mat):
        mesh = bpy.data.meshes.new("PySkirt")
        bm = bmesh.new()
        b = [
            bm.verts.new((-base_r, -base_r, z0)),
            bm.verts.new((base_r, -base_r, z0)),
            bm.verts.new((base_r, base_r, z0)),
            bm.verts.new((-base_r, base_r, z0)),
        ]
        t = [
            bm.verts.new((-top_r, -top_r, z1)),
            bm.verts.new((top_r, -top_r, z1)),
            bm.verts.new((top_r, top_r, z1)),
            bm.verts.new((-top_r, top_r, z1)),
        ]
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((b[i], b[j], t[j], t[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.09)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("PySkirt", mesh)
        link_obj(obj)
        obj.data.materials.append(mat)
        return obj

    # Lower sweeping brunjung eaves + main upper Limas Segiempat roof
    add_pyramid_skirt(2.85, 1.65, 2.02, 2.72, clay)

    # Main upper steep Limas Segiempat cone
    mesh = bpy.data.meshes.new("UpperLimas")
    bm = bmesh.new()
    hr = 1.72
    bz, az = 2.66, 4.35
    v0 = bm.verts.new((-hr, -hr, bz))
    v1 = bm.verts.new((hr, -hr, bz))
    v2 = bm.verts.new((hr, hr, bz))
    v3 = bm.verts.new((-hr, hr, bz))
    apex = bm.verts.new((0, 0, az))
    for v_pair in ((v0, v1), (v1, v2), (v2, v3), (v3, v0)):
        bm.faces.new((v_pair[0], v_pair[1], apex))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.09)
    bm.to_mesh(mesh)
    bm.free()
    top_obj = bpy.data.objects.new("UpperLimas", mesh)
    link_obj(top_obj)
    top_obj.data.materials.append(clay)

    # Diagonal hip ridge trims + brass mustaka crown at apex
    for sx in (-1, 1):
        for sy in (-1, 1):
            p_bot = Vector((sx * hr, sy * hr, bz + 0.04))
            p_top = Vector((0, 0, az + 0.05))
            mid = (p_bot + p_top) * 0.5
            d = p_top - p_bot
            add_box(
                f"HipRidge_{sx}_{sy}",
                (0.11, d.length, 0.10),
                tuple(mid),
                teak,
                bevel=0.02,
                rotation=d.to_track_quat("Y", "Z").to_euler(),
            )

    add_cylinder("MustakaBase", radius=0.14, depth=0.16, location=(0, 0, az + 0.10), mat=brass, vertices=16)
    add_cylinder("MustakaSpire", radius=0.06, depth=0.35, location=(0, 0, az + 0.30), mat=brass, vertices=12)

    add_foliage_cluster(-3.8, -2.5, 0.0, 1.3, leaf, seed=4)
    add_foliage_cluster(3.9, 2.2, 0.0, 1.25, leaf, seed=5)

    setup_camera(location=(7.8, -9.4, 3.05), target=(0.0, 0.0, 1.95), lens=44.0)
    app_out = APP_IMG_DIR / "hero_pendopo_joglo.png"
    bpy.context.scene.render.filepath = str(app_out)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(app_out, DASH_IMG_DIR / "pendopo_joglo.png")

    bpy.ops.export_scene.gltf(filepath=str(APP_MODEL_DIR / "pendopo_joglo.glb"), export_format="GLB", use_selection=False)


# ---------------------------------------------------------------------------
# 3. Undakan Batu Candi Borobudur (Balok batu candi 6 x 4 x 3 m + stupa)
# ---------------------------------------------------------------------------

def build_candi_borobudur():
    clear_scene()
    configure_render()
    setup_world_and_lights(warm_key=3.6)

    andesite = make_stone_material("Andesite", (0.085, 0.088, 0.092), (0.20, 0.195, 0.185), roughness=0.86, bump_str=0.45)
    dark_andesite = make_stone_material("AndesiteCrevice", (0.045, 0.048, 0.050), (0.125, 0.125, 0.120), roughness=0.92, bump_str=0.50)
    paver = make_stone_material("CandiFlagstone", (0.18, 0.18, 0.17), (0.31, 0.30, 0.28), roughness=0.86)
    leaf = make_stone_material("TropicalMoss", (0.04, 0.15, 0.06), (0.09, 0.26, 0.11), roughness=0.85)

    add_ground_stage(radius=8.5)
    add_box("StoneCourtyard", (6.2, 5.2, 0.12), (0, 0, 0.06), paver, bevel=0.02)

    # Main Balok stone podium (6 x 4 x 3 proportion -> 3.8 x 2.6 x 1.9 units)
    bw, bd, bh = 3.8, 2.6, 1.9
    add_box("MainStoneBalok", (bw, bd, bh), (0, 0, 0.12 + bh * 0.5), andesite, bevel=0.03)

    # Carved cornice molding bands (top rim, mid relief frieze, lower plinth)
    add_box("PlinthBase", (bw + 0.26, bd + 0.26, 0.24), (0, 0, 0.24), dark_andesite, bevel=0.025)
    add_box("UpperCornice", (bw + 0.24, bd + 0.24, 0.22), (0, 0, 0.12 + bh - 0.11), dark_andesite, bevel=0.025)
    add_box("BalustradeRim", (bw + 0.10, bd + 0.10, 0.14), (0, 0, 0.12 + bh + 0.07), andesite, bevel=0.02)

    # Ashlar relief panels + pilasters on front/sides
    for sx in (-1.45, -0.50, 0.50, 1.45):
        add_box(f"PilasterF_{sx}", (0.24, 0.10, bh - 0.52), (sx, -bd * 0.5 - 0.03, 0.12 + bh * 0.5), dark_andesite, bevel=0.015)
        add_box(f"PilasterB_{sx}", (0.24, 0.10, bh - 0.52), (sx, bd * 0.5 + 0.03, 0.12 + bh * 0.5), dark_andesite, bevel=0.015)
    for sy in (-0.85, 0.0, 0.85):
        add_box(f"PilasterL_{sy}", (0.10, 0.24, bh - 0.52), (-bw * 0.5 - 0.03, sy, 0.12 + bh * 0.5), dark_andesite, bevel=0.015)
        add_box(f"PilasterR_{sy}", (0.10, 0.24, bh - 0.52), (bw * 0.5 + 0.03, sy, 0.12 + bh * 0.5), dark_andesite, bevel=0.015)

    # Front grand stone staircase cutting up to the terrace
    for s_i in range(6):
        sy = -bd * 0.5 - 0.72 + s_i * 0.13
        sz = 0.18 + s_i * 0.30
        add_box(f"CandiStep_{s_i}", (0.96, 0.22, 0.26), (0.0, sy, sz), andesite, bevel=0.015)
    add_box("StairCheekL", (0.18, 0.92, 1.45), (-0.56, -bd * 0.5 - 0.36, 0.84), dark_andesite, bevel=0.02)
    add_box("StairCheekR", (0.18, 0.92, 1.45), (0.56, -bd * 0.5 - 0.36, 0.84), dark_andesite, bevel=0.02)

    # Perforated lotus stupa centered atop the 6x4 stone terrace + 4 corner finials
    top_z = 0.12 + bh + 0.14
    add_cylinder("PadmaBase", radius=0.76, depth=0.18, location=(0, 0, top_z + 0.09), mat=dark_andesite, vertices=24, bevel=0.015)
    # Stupa bell
    mesh = bpy.data.meshes.new("StupaBell")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=24, radius1=0.64, radius2=0.40, depth=0.78)
    bm.to_mesh(mesh)
    bm.free()
    bell = bpy.data.objects.new("StupaBell", mesh)
    link_obj(bell)
    bell.location = (0, 0, top_z + 0.56)
    bell.data.materials.append(andesite)
    shade_smooth(bell)
    es = bell.modifiers.new("EdgeSplit", "EDGE_SPLIT")
    es.split_angle = math.radians(32)

    # Perforated diamond stupa apertures (signature Borobudur bell reliefs)
    for k in range(10):
        ang = (2.0 * math.pi * k) / 10
        r_slot = 0.51
        sx = math.cos(ang) * r_slot
        sy = math.sin(ang) * r_slot
        add_box(
            f"StupaSlot_{k}",
            (0.11, 0.11, 0.11),
            (sx, sy, top_z + 0.52),
            dark_andesite,
            rotation=(math.radians(45), math.radians(16), ang),
        )

    add_box("Harmika", (0.44, 0.44, 0.20), (0, 0, top_z + 1.05), dark_andesite, bevel=0.02)
    add_cylinder("Yasti", radius=0.10, depth=0.46, location=(0, 0, top_z + 1.36), mat=andesite, vertices=12, bevel=0.01)

    for cx in (-bw * 0.44, bw * 0.44):
        for cy in (-bd * 0.40, bd * 0.40):
            add_box(f"CornerPinnacle_{cx}_{cy}", (0.28, 0.28, 0.34), (cx, cy, top_z + 0.17), dark_andesite, bevel=0.02)
            add_cylinder(f"CornerTip_{cx}_{cy}", radius=0.10, depth=0.24, location=(cx, cy, top_z + 0.44), mat=andesite, vertices=8)

    add_foliage_cluster(-3.4, -1.6, 0.0, 1.15, leaf, seed=6)
    add_foliage_cluster(3.4, 1.7, 0.0, 1.25, leaf, seed=7)

    setup_camera(location=(6.2, -7.4, 3.85), target=(0.0, -0.1, 1.45), lens=44.0)
    app_out = APP_IMG_DIR / "hero_candi_borobudur.png"
    bpy.context.scene.render.filepath = str(app_out)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(app_out, DASH_IMG_DIR / "candi_borobudur.png")

    bpy.ops.export_scene.gltf(filepath=str(APP_MODEL_DIR / "candi_borobudur.glb"), export_format="GLB", use_selection=False)


# ---------------------------------------------------------------------------
# 4. Bedug Masjid Nusantara (Tabung r = 7 dm, t = 10 dm + jagrag kayu ukir)
# ---------------------------------------------------------------------------

def build_bedug_tabung():
    clear_scene()
    configure_render()
    setup_world_and_lights(warm_key=3.4)

    mahogany = make_wood_material("MahoganyStave", (0.14, 0.065, 0.032), (0.29, 0.14, 0.07), roughness=0.42, scale=4.5)
    stand_wood = make_wood_material("StandTeak", (0.09, 0.055, 0.03), (0.19, 0.11, 0.06), roughness=0.52)
    cowhide = make_stone_material("CowhideSkin", (0.76, 0.62, 0.41), (0.90, 0.78, 0.56), roughness=0.68, bump_str=0.14)
    iron = make_simple_pbr("ForgedIron", (0.10, 0.10, 0.11), metallic=0.82, roughness=0.38)
    brass = make_simple_pbr("BrassTacks", (0.90, 0.68, 0.24), metallic=0.92, roughness=0.24)
    tile_floor = make_stone_material("SerambiFloor", (0.20, 0.22, 0.20), (0.34, 0.36, 0.33), roughness=0.72)

    add_ground_stage(radius=8.5)
    add_box("SerambiDeck", (5.4, 4.4, 0.16), (0, 0, 0.08), tile_floor, bevel=0.025)

    # Heavy carved teak X-trestle stand (jagrag) at both ends
    drum_z = 1.48
    drum_r = 0.88
    drum_len = 2.52
    for end_x in (-0.82, 0.82):
        for tilt in (-34, 34):
            add_box(
                f"Leg_{end_x}_{tilt}",
                (0.14, 0.16, 2.05),
                (end_x, 0.0, 0.92),
                stand_wood,
                bevel=0.018,
                rotation=(math.radians(tilt), 0.0, 0.0),
            )
    add_box("TrestleTieF", (2.15, 0.12, 0.12), (0.0, -0.62, 0.42), stand_wood, bevel=0.015)
    add_box("TrestleTieB", (2.15, 0.12, 0.12), (0.0, 0.62, 0.42), stand_wood, bevel=0.015)
    add_box("TrestleCenter", (2.00, 0.14, 0.14), (0.0, 0.0, 0.84), stand_wood, bevel=0.015)

    # Cylindrical barrel built from 24 coopering wooden staves along X axis
    staves = 24
    stave_w = 2.0 * math.pi * drum_r / staves * 0.96
    for i in range(staves):
        ang = (2.0 * math.pi * i) / staves
        # Slight barrel belly curve? Keep exact cylindrical silhouette to teach true cylinder!
        cy = math.cos(ang) * drum_r
        cz = drum_z + math.sin(ang) * drum_r
        add_box(
            f"Stave_{i}",
            (drum_len, stave_w, 0.075),
            (0.0, cy, cz),
            mahogany,
            bevel=0.008,
            rotation=(ang + math.pi * 0.5, 0.0, 0.0),
        )

    # Inner cylinder core so seams never leak light + stretched circular cowhide drumheads at ends
    add_cylinder(
        "DrumCore",
        radius=drum_r - 0.02,
        depth=drum_len - 0.02,
        location=(0.0, 0.0, drum_z),
        mat=cowhide,
        vertices=36,
        rotation=(0.0, math.pi * 0.5, 0.0),
    )

    # Forged iron hoops & brass decorative tacks at both circular rims
    for bx in (-1.10, -0.55, 0.55, 1.10):
        add_cylinder(
            f"Hoop_{bx}",
            radius=drum_r + 0.048,
            depth=0.07,
            location=(bx, 0.0, drum_z),
            mat=iron,
            vertices=36,
            rotation=(0.0, math.pi * 0.5, 0.0),
        )

    for end_sign in (-1, 1):
        rim_x = end_sign * (drum_len * 0.5 - 0.05)
        for ti in range(18):
            ang = (2.0 * math.pi * ti) / 18
            ty = math.cos(ang) * (drum_r + 0.042)
            tz = drum_z + math.sin(ang) * (drum_r + 0.042)
            add_cylinder(
                f"Tack_{end_sign}_{ti}",
                radius=0.026,
                depth=0.03,
                location=(rim_x, ty, tz),
                mat=brass,
                vertices=10,
                rotation=(ang + math.pi * 0.5, 0.0, 0.0),
            )

    # Wooden mallet beater resting next to stand
    add_cylinder(
        "MalletHandle",
        radius=0.032,
        depth=1.15,
        location=(0.25, -1.35, 0.21),
        mat=stand_wood,
        vertices=12,
        rotation=(0.0, math.radians(82), math.radians(18)),
    )
    add_cylinder(
        "MalletHead",
        radius=0.11,
        depth=0.16,
        location=(0.76, -1.18, 0.28),
        mat=cowhide,
        vertices=18,
        rotation=(0.0, math.radians(82), math.radians(18)),
    )

    setup_camera(location=(5.1, -5.3, 2.85), target=(0.05, 0.0, 1.25), lens=44.0)
    app_out = APP_IMG_DIR / "hero_bedug_tabung.png"
    bpy.context.scene.render.filepath = str(app_out)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(app_out, DASH_IMG_DIR / "bedug_tabung.png")

    bpy.ops.export_scene.gltf(filepath=str(APP_MODEL_DIR / "bedug_tabung.glb"), export_format="GLB", use_selection=False)


def main():
    print("Rendering 1/4: Kampung Naga...")
    build_kampung_naga(APP_MODEL_DIR / "atap_kampung_naga.glb")
    print("Rendering 2/4: Pendopo Joglo...")
    build_pendopo_joglo()
    print("Rendering 3/4: Candi Borobudur...")
    build_candi_borobudur()
    print("Rendering 4/4: Bedug Tabung...")
    build_bedug_tabung()
    print("All 4 Blender architectural renders and GLBs finished!")


if __name__ == "__main__":
    main()
