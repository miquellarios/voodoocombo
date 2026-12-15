#!/usr/bin/env python3
"""Fase 19: arenas en 3D (Blender por código, sin assets de terceros).

Miquel: "no puede ser muñecos 3D y el mapa como un dibujo". Este script monta cada arena en Blender con la
misma cámara que los muñecos de la partida (personajes3d_cenital.py: ortográfica, 38° sobre el suelo) y la
renderiza con Cycles. Saca dos imágenes por arena:

  assets/arenas/<arena>/fondo3d.png     suelo, muros y obstáculos (2560×1360, como fondo.png)
  assets/arenas/<arena>/objetos3d.png   solo los obstáculos, con transparencia: el juego los vuelve a pintar
                                        encima de un muñeco que pasa por detrás (así lo tapan)
  assets/arenas/<arena>/objetos3d.json  rectángulo en pantalla de cada obstáculo (en píxeles del mundo)

Coordenadas: el juego es una vista desde arriba de 1200×600 px (más 40 px de borde). Para que un punto del
suelo caiga en el mismo píxel que en el juego, la profundidad se estira: x_blender = x / U y
y_blender = -y / (U·sen 38°). Las alturas no se tocan, así que los objetos tienen su forma real.
U = 48,55 px por unidad, la escala a la que se ven los muñecos (hoja de 256 px = 2,9 u, dibujada al 0,55).

Uso: /opt/bpyenv/bin/python tools/arte/arenas3d.py --only cripta [--preview] [--samples 32] [--out DIR]
"""
import argparse
import json
import math
import os
import random
import sys

import bpy
from mathutils import Euler, Vector
from bpy_extras.object_utils import world_to_camera_view

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ELEVATION = 38.0
U = 48.55
S = math.sin(math.radians(ELEVATION))
ARENA_W, ARENA_H, BORDER = 1200.0, 600.0, 40.0
RES_X, RES_Y = 2560, 1360
SAMPLES = 32
CLEAN_FACTOR = 0.3  # fase 21: Miquel pidió mapas más limpios (menos huesos, escombros y cosas por el suelo)


def CLEAN(count):
    """Cuántas cosas sueltas se ponen por el suelo de juego (no las de los muros)."""
    return max(1, round(count * CLEAN_FACTOR))


# ---------------------------------------------------------------- utilidades

def srgb(c):
    def ch(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (ch(c[0]), ch(c[1]), ch(c[2]), 1.0)


def hexcol(h):
    h = h.lstrip("#")
    return srgb((int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255))


def g(wx, wy, z=0.0):
    """Punto del mundo del juego (px) a Blender."""
    return Vector(((wx - ARENA_W / 2) / U, -(wy - ARENA_H / 2) / (U * S), z))


def gw(w):
    return w / U


def gd(h):
    return h / (U * S)


def reset_scene(transparent=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 5
    scene.render.film_transparent = transparent
    scene.render.resolution_x = RES_X
    scene.render.resolution_y = RES_Y
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.45
    world = bpy.data.worlds.new("mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.03, 0.025, 0.05, 1)
    bg.inputs[1].default_value = 0.35
    scene.world = world
    return scene


def setup_camera(scene):
    data = bpy.data.cameras.new("camara")
    data.type = "ORTHO"
    data.sensor_fit = "HORIZONTAL"
    data.ortho_scale = (ARENA_W + 2 * BORDER) / U
    data.clip_end = 500
    cam = bpy.data.objects.new("camara", data)
    bpy.context.collection.objects.link(cam)
    dist = 60.0
    el = math.radians(ELEVATION)
    cam.location = (0.0, -dist * math.cos(el), dist * math.sin(el))
    cam.rotation_euler = Euler((math.radians(90 - ELEVATION), 0.0, 0.0))
    scene.camera = cam
    return cam


def light(name, kind, location, energy, color, size=1.0, rotation=(0, 0, 0), radius=0.1):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = color
    if kind == "AREA":
        data.size = size
    if kind in ("POINT", "SPOT"):
        data.shadow_soft_size = radius
    obj = bpy.data.objects.new(name, data)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    bpy.context.collection.objects.link(obj)
    return obj


def link(obj, collection=None):
    (collection or bpy.context.collection).objects.link(obj)
    return obj


def new_box(name, center, size, mat, bevel=0.04, rot_z=0.0, segments=2):
    """Caja de tamaño size (x, y, z en unidades de Blender) apoyada en center.z."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(center.x, center.y, center.z + size[2] / 2))
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.rotation_euler.z = rot_z
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("bisel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
    obj.data.materials.append(mat)
    return obj


def new_cylinder(name, center, radius, depth, mat, vertices=24, bevel=0.03):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=(center.x, center.y, center.z + depth / 2))
    obj = bpy.context.active_object
    obj.name = name
    if bevel > 0:
        mod = obj.modifiers.new("bisel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    obj.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return obj


def new_sphere(name, center, radius, mat, scale=(1, 1, 1), segments=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=segments // 2, radius=radius, location=center)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return obj


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    return obj


# ---------------------------------------------------------------- materiales

def _mat(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    return mat, nodes, mat.node_tree.links, nodes["Principled BSDF"]


def mat_plain(name, color, rough=0.6, metallic=0.0, emission=None, strength=0.0):
    mat, nodes, links, bsdf = _mat(name)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def mat_stone(name, color_a, color_b, scale=3.0, bump=0.4, rough=0.85):
    """Piedra: dos tonos mezclados con ruido y vetas de Voronoi, con relieve."""
    mat, nodes, links, bsdf = _mat(name)
    coord = nodes.new("ShaderNodeTexCoord")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 8.0
    links.new(coord.outputs["Object"], noise.inputs["Vector"])
    vor = nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = scale * 1.7
    links.new(coord.outputs["Object"], vor.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = color_a
    ramp.color_ramp.elements[1].color = color_b
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    crack = nodes.new("ShaderNodeMapRange")
    crack.inputs["From Min"].default_value = 0.0
    crack.inputs["From Max"].default_value = 0.06
    links.new(vor.outputs["Distance"], crack.inputs["Value"])
    mix = nodes.new("ShaderNodeMixRGB")
    mix.blend_type = "MULTIPLY"
    mix.inputs["Fac"].default_value = 0.5
    links.new(ramp.outputs["Color"], mix.inputs["Color1"])
    links.new(crack.outputs["Result"], mix.inputs["Color2"])
    links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    bmp = nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = bump
    mixh = nodes.new("ShaderNodeMath")
    mixh.operation = "MULTIPLY"
    links.new(noise.outputs["Fac"], mixh.inputs[0])
    links.new(crack.outputs["Result"], mixh.inputs[1])
    links.new(mixh.outputs["Value"], bmp.inputs["Height"])
    links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def mat_tiles(name, color_a, color_b, mortar, tile_w, tile_d, bump=0.6, rough=0.9, moss=None, offset=0.0, grain=False, mortar_size=0.05):
    """Suelo de losas: textura de ladrillo sin desplazar (losas en rejilla) del tamaño de una casilla."""
    mat, nodes, links, bsdf = _mat(name)
    coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0 / tile_w, 1.0 / tile_d, 1.0)
    links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    brick = nodes.new("ShaderNodeTexBrick")
    brick.offset = offset
    brick.squash = 1.0
    brick.inputs["Scale"].default_value = 1.0
    brick.inputs["Brick Width"].default_value = 1.0
    brick.inputs["Row Height"].default_value = 1.0
    brick.inputs["Mortar Size"].default_value = 0.035
    brick.inputs["Mortar Smooth"].default_value = 0.3
    brick.inputs["Bias"].default_value = 0.0
    brick.inputs["Mortar Size"].default_value = mortar_size
    brick.inputs["Color1"].default_value = color_a
    brick.inputs["Color2"].default_value = color_b
    brick.inputs["Mortar"].default_value = mortar
    links.new(mapping.outputs["Vector"], brick.inputs["Vector"])
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 2.5
    noise.inputs["Detail"].default_value = 10.0
    links.new(coord.outputs["Object"], noise.inputs["Vector"])
    dirt = nodes.new("ShaderNodeMixRGB")
    dirt.blend_type = "MULTIPLY"
    dirt.inputs["Fac"].default_value = 0.55
    links.new(brick.outputs["Color"], dirt.inputs["Color1"])
    links.new(noise.outputs["Fac"], dirt.inputs["Color2"])
    out_color = dirt.outputs["Color"]
    if grain:
        # Vetas de madera a lo largo de las tablas.
        gmap = nodes.new("ShaderNodeMapping")
        gmap.inputs["Scale"].default_value = (0.6, 14.0, 1.0)
        links.new(coord.outputs["Object"], gmap.inputs["Vector"])
        wave = nodes.new("ShaderNodeTexWave")
        wave.wave_type = "BANDS"
        wave.bands_direction = "Y"
        wave.inputs["Scale"].default_value = 2.0
        wave.inputs["Distortion"].default_value = 5.0
        wave.inputs["Detail"].default_value = 3.0
        links.new(gmap.outputs["Vector"], wave.inputs["Vector"])
        gmix = nodes.new("ShaderNodeMixRGB")
        gmix.blend_type = "MULTIPLY"
        gmix.inputs["Fac"].default_value = 0.35
        links.new(out_color, gmix.inputs["Color1"])
        links.new(wave.outputs["Color"], gmix.inputs["Color2"])
        out_color = gmix.outputs["Color"]
    if moss is not None:
        mnoise = nodes.new("ShaderNodeTexNoise")
        mnoise.inputs["Scale"].default_value = 1.2
        mnoise.inputs["Detail"].default_value = 6.0
        links.new(coord.outputs["Object"], mnoise.inputs["Vector"])
        mramp = nodes.new("ShaderNodeValToRGB")
        mramp.color_ramp.elements[0].position = 0.55
        mramp.color_ramp.elements[1].position = 0.7
        links.new(mnoise.outputs["Fac"], mramp.inputs["Fac"])
        mmix = nodes.new("ShaderNodeMixRGB")
        mmix.inputs["Color2"].default_value = moss
        links.new(mramp.outputs["Color"], mmix.inputs["Fac"])
        links.new(out_color, mmix.inputs["Color1"])
        out_color = mmix.outputs["Color"]
    links.new(out_color, bsdf.inputs["Base Color"])
    bmp = nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = bump
    links.new(brick.outputs["Fac"], bmp.inputs["Height"])
    nb = nodes.new("ShaderNodeBump")
    nb.inputs["Strength"].default_value = 0.25
    links.new(noise.outputs["Fac"], nb.inputs["Height"])
    links.new(nb.outputs["Normal"], bmp.inputs["Normal"])
    links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def mat_wood(name, color_a, color_b, scale=6.0, rough=0.7):
    mat, nodes, links, bsdf = _mat(name)
    coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, 8.0, 1.0)
    links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    wave = nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.inputs["Scale"].default_value = scale
    wave.inputs["Distortion"].default_value = 6.0
    wave.inputs["Detail"].default_value = 4.0
    links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = color_a
    ramp.color_ramp.elements[1].color = color_b
    links.new(wave.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bmp = nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = 0.2
    links.new(wave.outputs["Fac"], bmp.inputs["Height"])
    links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def mat_emit(name, color, strength):
    mat, nodes, links, bsdf = _mat(name)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Emission Color"].default_value = color
    bsdf.inputs["Emission Strength"].default_value = strength
    return mat


# ---------------------------------------------------------------- piezas comunes

def floor_and_walls(floor_mat, wall_mat, cap_mat, wall_h=1.1):
    """Suelo de toda la imagen y un muro bajo alrededor de la arena (por fuera de los 1200×600)."""
    objs = []
    floor = new_box("suelo", g(600, 300, -0.2), (gw(1600), gd(1000), 0.2), floor_mat, bevel=0)
    objs.append(floor)
    t = gd(BORDER) * 0.9
    # Norte (se ve la cara), sur, oeste y este.
    walls = [
        ("muro_n", g(600, -BORDER / 2), (gw(ARENA_W + 2 * BORDER), gd(BORDER), wall_h)),
        ("muro_s", g(600, ARENA_H + BORDER / 2 + 4), (gw(ARENA_W + 2 * BORDER), gd(BORDER) * 0.8, wall_h * 0.45)),
        ("muro_o", g(-BORDER / 2, 300), (gw(BORDER), gd(ARENA_H + 2 * BORDER), wall_h * 0.7)),
        ("muro_e", g(ARENA_W + BORDER / 2, 300), (gw(BORDER), gd(ARENA_H + 2 * BORDER), wall_h * 0.7)),
    ]
    for name, center, size in walls:
        objs.append(new_box(name, center, size, wall_mat, bevel=0.05))
        objs.append(new_box(name + "_remate", center + Vector((0, 0, size[2])), (size[0] + 0.08, size[1] + 0.08, 0.12), cap_mat, bevel=0.03))
    return objs


def torch(center, flame_color, height=1.2, energy=60.0):
    wood = bpy.data.materials.get("antorcha_madera") or mat_plain("antorcha_madera", hexcol("#3b2a22"), 0.8)
    metal = bpy.data.materials.get("antorcha_metal") or mat_plain("antorcha_metal", hexcol("#2a2630"), 0.4, 0.8)
    flame = mat_emit("llama_" + str(len(bpy.data.materials)), flame_color, 18.0)
    parts = [new_cylinder("antorcha", center, 0.06, height, wood, 8, 0),
             new_cylinder("antorcha_copa", center + Vector((0, 0, height)), 0.13, 0.12, metal, 10, 0.01)]
    fl = new_sphere("llama", center + Vector((0, 0, height + 0.2)), 0.12, flame, (1, 1, 1.7), 10)
    light("luz_antorcha", "POINT", center + Vector((0, -0.2, height + 0.35)), energy, flame_color[:3], radius=0.15)
    return parts + [fl]


# ---------------------------------------------------------------- piezas de ambiente

def brazier(center, flame_color, energy=120.0, scale=1.0):
    """Brasero de hierro con fuego: la luz cálida principal de las arenas oscuras."""
    metal = bpy.data.materials.get("brasero_metal") or mat_plain("brasero_metal", hexcol("#26222c"), 0.45, 0.85)
    coal = bpy.data.materials.get("brasas") or mat_emit("brasas", hexcol("#ff5a1f"), 6.0)
    fire = mat_emit("fuego_%d" % len(bpy.data.materials), flame_color, 22.0)
    parts = [new_cylinder("brasero_pie", center, 0.07 * scale, 0.55 * scale, metal, 10, 0),
             new_cylinder("brasero_cuenco", center + Vector((0, 0, 0.55 * scale)), 0.32 * scale, 0.18 * scale, metal, 16, 0.02),
             new_cylinder("brasero_brasas", center + Vector((0, 0, 0.7 * scale)), 0.27 * scale, 0.04, coal, 16, 0)]
    for k in range(3):
        ang = k * 2.1
        off = Vector((math.cos(ang) * 0.09, math.sin(ang) * 0.09, 0)) * scale
        parts.append(new_sphere("llama", center + off + Vector((0, 0, (0.88 + 0.08 * k) * scale)), 0.14 * scale, fire, (1, 1, 2.0 - 0.3 * k), 10))
    light("luz_brasero", "POINT", center + Vector((0, -0.3, 1.25 * scale)), energy, flame_color[:3], radius=0.25)
    return parts


def candle_cluster(center, flame_color, count=3, rng=None, energy=14.0):
    rng = rng or random.Random(1)
    wax = bpy.data.materials.get("cera") or mat_plain("cera", hexcol("#e9e0c9"), 0.5)
    fire = bpy.data.materials.get("llamita") or mat_emit("llamita", flame_color, 30.0)
    parts = []
    for k in range(count):
        off = Vector((rng.uniform(-0.18, 0.18), rng.uniform(-0.12, 0.12), 0))
        h = rng.uniform(0.12, 0.3)
        parts.append(new_cylinder("vela", center + off, 0.045, h, wax, 8, 0))
        parts.append(new_sphere("llamita", center + off + Vector((0, 0, h + 0.05)), 0.04, fire, (1, 1, 1.8), 8))
    light("luz_velas", "POINT", center + Vector((0, -0.2, 0.55)), energy, flame_color[:3], radius=0.08)
    return parts


def fog_volume(density=0.012, color=(0.55, 0.5, 0.75), height=3.0):
    """Niebla baja: da profundidad y deja ver los haces de luz de braseros y velas."""
    vol = bpy.data.materials.new("niebla")
    vol.use_nodes = True
    nodes = vol.node_tree.nodes
    links = vol.node_tree.links
    nodes.remove(nodes["Principled BSDF"])
    scatter = nodes.new("ShaderNodeVolumePrincipled")
    scatter.inputs["Density"].default_value = density
    scatter.inputs["Color"].default_value = (*color, 1)
    scatter.inputs["Anisotropy"].default_value = 0.25
    links.new(scatter.outputs[0], nodes["Material Output"].inputs["Volume"])
    box = new_box("niebla", g(600, 300, 0.0), (gw(1500), gd(900), height), vol, bevel=0)
    box.visible_shadow = False
    return box


def puddle(center, rx, ry, rot=0.0):
    """Charco: refleja las velas y los braseros."""
    water = bpy.data.materials.get("charco") or mat_plain("charco", hexcol("#3a3150"), 0.15, 0.0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1.0, depth=0.01, location=(center.x, center.y, 0.006))
    obj = bpy.context.active_object
    obj.scale = (rx, ry, 1)
    obj.rotation_euler.z = rot
    obj.data.materials.append(water)
    return obj


def broken_tile(center, size, mat, rng):
    tile = new_box("losa_rota", center, (size[0], size[1], 0.07), mat, 0.02, rng.uniform(-0.2, 0.2))
    tile.rotation_euler.x = rng.uniform(-0.08, 0.08)
    tile.rotation_euler.y = rng.uniform(-0.08, 0.08)
    return tile


def rune_circle(center, radius, color, strength=2.5, segments=48):
    """Círculo de runas grabado en el suelo que brilla un poco."""
    # Grabado oscuro con un brillo muy leve (con mucho brillo competía con los muñecos y parecía interfaz).
    glow = mat_plain("runa_%d" % len(bpy.data.materials), (color[0] * 0.35, color[1] * 0.35, color[2] * 0.35, 1.0), 0.4, 0.6, color, strength * 0.25)
    parts = []
    for r in (radius, radius * 0.86):
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.018, major_segments=segments, minor_segments=4, location=(center.x, center.y, 0.005))
        ring = bpy.context.active_object
        ring.scale = (1.0, 1.0 / S, 0.2)   # círculo en el juego (que es vista desde arriba)
        ring.data.materials.append(glow)
        parts.append(ring)
    for k in range(10):
        ang = k * math.tau / 10
        p = center + Vector((math.cos(ang) * radius * 0.93, math.sin(ang) * radius * 0.93 / S, 0.004))
        rune = new_box("runa", p, (0.16, 0.05, 0.01), glow, bevel=0, rot_z=ang + 0.6)
        parts.append(rune)
        rune2 = new_box("runa", p, (0.05, 0.16, 0.01), glow, bevel=0, rot_z=ang)
        parts.append(rune2)
    return parts


def cobweb(center, size, rot):
    web = bpy.data.materials.get("telarana")
    if web is None:
        web = mat_plain("telarana", (0.85, 0.85, 0.9, 1), 0.9)
        web.blend_method = "BLEND" if hasattr(web, "blend_method") else None
    parts = []
    for k in range(5):
        ang = rot + k * (math.pi / 2) / 4
        strand = new_box("hilo", center, (size, 0.006, 0.006), web, bevel=0, rot_z=ang)
        strand.location += Vector((math.cos(ang) * size / 2, math.sin(ang) * size / 2, 0.6))
        parts.append(strand)
    return parts


# ---------------------------------------------------------------- Cripta de Huesos

def build_cripta(data):
    floor = mat_tiles("losas", hexcol("#504562"), hexcol("#2f2939"), hexcol("#120e17"), gw(40), gd(40), bump=1.0, moss=hexcol("#2f4a35"))
    wall = mat_tiles("muro_bloques", hexcol("#433a52"), hexcol("#352d42"), hexcol("#17121d"), gw(40), 0.35, bump=0.9)
    cap = mat_stone("remate", hexcol("#5a5068"), hexcol("#3e3649"), 2.0)
    stone = mat_stone("piedra", hexcol("#6b6079"), hexcol("#463e53"), 2.5, bump=0.5)
    stone_dark = mat_stone("piedra_oscura", hexcol("#4a4157"), hexcol("#2f2939"), 2.5, bump=0.5)
    bone = mat_plain("hueso", hexcol("#dcd2bf"), 0.55)
    bronze = mat_plain("bronce", hexcol("#7a6a8a"), 0.35, 0.9)
    cloth = mat_plain("mantel", hexcol("#6a1f33"), 0.9)
    flame = hexcol("#ffae52")
    soul = hexcol("#9b6bff")
    rng = random.Random(7)
    obstacles = []
    deco = floor_and_walls(floor, wall, cap)
    for i, ob in enumerate(data["obstacles"]):
        x, y, w, h = ob["hitbox"]
        cx, cy = x + w / 2, y + h / 2
        base = g(cx, cy)
        parts = []
        if ob["kind"] == "sarc":
            parts.append(new_box("sarc_zocalo", base, (gw(w) + 0.06, gd(h) + 0.06, 0.12), stone_dark, 0.03))
            parts.append(new_box("sarc_base", base + Vector((0, 0, 0.12)), (gw(w), gd(h), 0.6), stone_dark, 0.05))
            parts.append(new_box("sarc_tapa", base + Vector((0, 0, 0.72)), (gw(w) + 0.1, gd(h) + 0.1, 0.18), stone, 0.06))
            parts.append(new_box("sarc_cruz_v", base + Vector((0, 0, 0.9)), (0.13, gd(h) * 0.72, 0.06), bronze, 0.015))
            parts.append(new_box("sarc_cruz_h", base + Vector((0, gd(h) * 0.14, 0.9)), (gw(w) * 0.36, 0.13, 0.06), bronze, 0.015))
            deco_c = candle_cluster(base + Vector((gw(w) * 0.42, -gd(h) * 0.25, 0.9)), flame, 2, rng, 10.0)
            parts += deco_c
        elif ob["kind"] == "column":
            r = 0.36
            parts.append(new_box("col_base", base, (r * 2.7, r * 2.7, 0.22), stone, 0.05))
            parts.append(new_cylinder("col_fuste", base + Vector((0, 0, 0.22)), r, 1.6, stone, 24, 0.02))
            for ring_z in (0.5, 1.4):
                parts.append(new_cylinder("col_anillo", base + Vector((0, 0, ring_z)), r * 1.08, 0.06, bronze, 24, 0.01))
            parts.append(new_box("col_capitel", base + Vector((0, 0, 1.82)), (r * 2.6, r * 2.6, 0.2), stone, 0.05))
            parts += candle_cluster(base + Vector((0, 0, 2.02)), flame, 3, rng, 26.0)
        elif ob["kind"] == "altar":
            parts.append(new_box("altar_escalon", base, (gw(w) + 0.35, gd(h) + 0.35, 0.16), stone_dark, 0.04))
            parts.append(new_box("altar_mesa", base + Vector((0, 0, 0.16)), (gw(w), gd(h), 0.7), stone, 0.05))
            parts.append(new_box("altar_mantel", base + Vector((0, 0, 0.86)), (gw(w) * 0.92, gd(h) * 0.55, 0.03), cloth, 0.0))
            parts.append(new_box("altar_mantel_cae", base + Vector((0, -gd(h) * 0.5 + 0.02, 0.42)), (gw(w) * 0.6, 0.03, 0.45), cloth, 0.0))
            parts.append(new_sphere("altar_calavera", base + Vector((0, 0.05, 1.05)), 0.2, bone, (1, 0.9, 0.95), 16))
            for side in (-1, 1):
                parts += candle_cluster(base + Vector((side * gw(w) * 0.36, 0.05, 0.89)), flame, 3, rng, 20.0)
            # Luz de almas sobre el altar.
            light("luz_almas", "POINT", base + Vector((0, -0.4, 1.8)), 90.0, soul[:3], radius=0.3)
        obstacles.append((i, parts))
    # Fase 21 (mapas más limpios): sin círculo de runas alrededor del altar.
    # Charcos y losas rotas para que el suelo no sea una cuadrícula lisa.
    for wx, wy, rx, ry in ((150, 300, 0.7, 0.4), (1050, 280, 0.8, 0.45), (870, 540, 0.6, 0.35)):
        deco.append(puddle(g(wx, wy), rx, ry / S * 0.6, rng.uniform(-0.3, 0.3)))
    for _ in range(CLEAN(14)):
        tx, ty = rng.randrange(0, 30) * 40 + 20, rng.randrange(0, 15) * 40 + 20
        if abs(tx - 600) < 200 and abs(ty - 300) < 160: continue
        deco.append(broken_tile(g(tx, ty), (gw(36), gd(36)), stone_dark, rng))
    # Huesos y calaveras sueltos (lejos de los obstáculos).
    for _ in range(CLEAN(34)):
        wx, wy = rng.uniform(20, 1180), rng.uniform(20, 580)
        if any(abs(wx - (o["hitbox"][0] + o["hitbox"][2] / 2)) < 70 and abs(wy - (o["hitbox"][1] + o["hitbox"][3] / 2)) < 50 for o in data["obstacles"]):
            continue
        if abs(wx - 600) < 160 and abs(wy - 300) < 110:
            continue
        p = g(wx, wy, 0.02)
        if rng.random() < 0.25:
            deco.append(new_sphere("calavera", p + Vector((0, 0, 0.1)), 0.11, bone, (1, 0.9, 0.85), 12))
        else:
            b = new_cylinder("hueso", p + Vector((0, 0, 0.03)), 0.03, 0.38, bone, 8, 0)
            b.rotation_euler = (math.radians(90), 0, rng.uniform(0, math.pi))
            deco.append(b)
    # Escombros pegados a los muros.
    for _ in range(40):
        side = rng.choice(["n", "s", "o", "e"])
        wx = rng.uniform(0, 1200) if side in "ns" else (rng.uniform(4, 22) if side == "o" else rng.uniform(1178, 1196))
        wy = rng.uniform(0, 600) if side in "oe" else (rng.uniform(4, 18) if side == "n" else rng.uniform(584, 596))
        deco.append(new_box("escombro", g(wx, wy), (rng.uniform(0.12, 0.3), rng.uniform(0.12, 0.3), rng.uniform(0.06, 0.18)), stone_dark, 0.03, rng.uniform(0, 3)))
    # Braseros en las esquinas y a media pared: islas de luz cálida.
    for wx, wy in ((-6, -6), (1206, -6), (-6, 606), (1206, 606)):
        deco += brazier(g(wx, wy), flame, 160.0, 1.0)
    for wx in (300, 900):
        deco += candle_cluster(g(wx, -14, 0.0) + Vector((0, 0, 1.12)), flame, 4, rng, 30.0)
    # Telarañas en las esquinas de arriba.
    deco += cobweb(g(0, 0), 1.6, 0.0)
    deco += cobweb(g(1200, 0), 1.6, math.pi / 2)
    # Luz: luna fría muy suave, relleno morado y niebla baja.
    light("luna", "SUN", (0, 0, 10), 0.9, (0.6, 0.66, 1.0), rotation=(40, 15, -25))
    light("relleno", "AREA", (0, -8, 14), 220, (0.62, 0.5, 1.0), size=30, rotation=(28, 0, 0))
    deco.append(fog_volume(0.02, (0.6, 0.55, 0.8), 2.5))
    return obstacles, deco



# ---------------------------------------------------------------- Ciénaga Embrujada

def mat_ground(name, color_a, color_b, scale=1.5, bump=0.5, rough=0.95, moss=None):
    """Tierra/hierba: manchas grandes y pequeñas, sin losas."""
    mat, nodes, links, bsdf = _mat(name)
    coord = nodes.new("ShaderNodeTexCoord")
    big = nodes.new("ShaderNodeTexNoise")
    big.inputs["Scale"].default_value = scale * 0.25
    big.inputs["Detail"].default_value = 6.0
    links.new(coord.outputs["Object"], big.inputs["Vector"])
    small = nodes.new("ShaderNodeTexNoise")
    small.inputs["Scale"].default_value = scale * 6.0
    small.inputs["Detail"].default_value = 12.0
    links.new(coord.outputs["Object"], small.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = color_a
    ramp.color_ramp.elements[1].color = color_b
    links.new(big.outputs["Fac"], ramp.inputs["Fac"])
    mix = nodes.new("ShaderNodeMixRGB")
    mix.blend_type = "MULTIPLY"
    mix.inputs["Fac"].default_value = 0.45
    links.new(ramp.outputs["Color"], mix.inputs["Color1"])
    links.new(small.outputs["Fac"], mix.inputs["Color2"])
    links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    bmp = nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = bump
    links.new(small.outputs["Fac"], bmp.inputs["Height"])
    links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def grass_tufts(rng, count, mat, avoid, area=(10, 10, 1190, 590)):
    parts = []
    for _ in range(count):
        wx, wy = rng.uniform(area[0], area[2]), rng.uniform(area[1], area[3])
        if any(abs(wx - ax) < aw and abs(wy - ay) < ah for ax, ay, aw, ah in avoid):
            continue
        base = g(wx, wy)
        for k in range(rng.randint(3, 6)):
            blade = new_box("hierba", base + Vector((rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), 0)), (0.03, 0.015, rng.uniform(0.15, 0.32)), mat, 0, rng.uniform(0, 3))
            blade.rotation_euler.x = rng.uniform(-0.4, 0.4)
            blade.rotation_euler.y = rng.uniform(-0.4, 0.4)
            parts.append(blade)
    return parts


def build_cienaga(data):
    ground = mat_ground("tierra", hexcol("#40532e"), hexcol("#2c3a22"), 1.6, 0.7)
    dirt = mat_ground("camino", hexcol("#4a4030"), hexcol("#352d22"), 3.0, 0.8)
    leaf = mat_ground("hojas", hexcol("#36552a"), hexcol("#24391c"), 5.0, 0.6)
    reed = mat_plain("junco", hexcol("#5f6b33"), 0.8)
    pebble = mat_stone("guijarro", hexcol("#6d6a72"), hexcol("#4d4a52"), 4.0, 0.5)
    mud = mat_plain("barro", hexcol("#3b2f1c"), 0.06)
    mud_edge = mat_ground("barro_borde", hexcol("#3b3423"), hexcol("#29261a"), 3.0, 0.8)
    wall = mat_stone("muro_musgo", hexcol("#2f3a2c"), hexcol("#1e251c"), 1.6, 0.7)
    cap = mat_stone("remate_musgo", hexcol("#3d4a37"), hexcol("#2a3427"), 2.0)
    stone = mat_stone("lapida", hexcol("#6a6878"), hexcol("#45434f"), 2.5, 0.6)
    moss = mat_ground("musgo", hexcol("#3f5a2c"), hexcol("#2a3d20"), 4.0, 0.4)
    bark = mat_wood("corteza", hexcol("#3a2c22"), hexcol("#241a14"), 9.0, 0.9)
    wood_end = mat_plain("madera_corte", hexcol("#8a6a45"), 0.8)
    grass = mat_plain("hierba", hexcol("#3d5a2a"), 0.8)
    wisp = hexcol("#7dffb0")
    flame = hexcol("#ffb35c")
    rng = random.Random(11)
    obstacles = []
    deco = floor_and_walls(ground, wall, cap, 0.9)
    # Charcos de lodo donde están en el juego (frenan): barro brillante con borde.
    for hz in data["hazards"]:
        if hz.get("type") != "lodo": continue
        cx, cy = hz["center"]
        rx, ry = hz["radius"]
        bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=1.0, depth=0.02, location=(*g(cx, cy).xy, 0.0))
        edge = bpy.context.active_object
        edge.scale = (gw(rx) * 1.12, gd(ry) * 1.15, 1)
        edge.data.materials.append(mud_edge)
        bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=1.0, depth=0.02, location=(*g(cx, cy).xy, 0.012))
        pool = bpy.context.active_object
        pool.scale = (gw(rx), gd(ry), 1)
        pool.data.materials.append(mud)
        deco += [edge, pool]
        for _ in range(5):
            ang = rng.uniform(0, math.tau)
            p = g(cx + math.cos(ang) * rx * 0.5, cy + math.sin(ang) * ry * 0.5, 0.02)
            deco.append(new_sphere("burbuja", p, 0.05, mat_plain("burbuja", hexcol("#5a5232"), 0.2), (1, 1, 0.5), 8))
    for i, ob in enumerate(data["obstacles"]):
        x, y, w, h = ob["hitbox"]
        cx, cy = x + w / 2, y + h / 2
        base = g(cx, cy)
        parts = []
        if ob["kind"] == "stone":
            parts.append(new_box("lapida_pie", base, (gw(w) * 1.3, gd(h) * 0.9, 0.12), stone, 0.03))
            parts.append(new_box("lapida", base + Vector((0, 0.05, 0.12)), (gw(w) * 1.05, 0.22, 0.75), stone, 0.06, 0.06))
            parts.append(new_cylinder("lapida_arco", base + Vector((0, 0.05, 0.86)), gw(w) * 0.525, 0.22, stone, 20, 0.02))
            parts[-1].rotation_euler.x = math.radians(90)
            parts[-1].location.z = 0.86
            parts.append(new_box("lapida_cruz_v", base + Vector((0, -0.07, 0.42)), (0.06, 0.02, 0.36), mat_plain("grabado", hexcol("#2a2833"), 0.9), 0))
            parts.append(new_box("lapida_cruz_h", base + Vector((0, -0.07, 0.62)), (0.24, 0.02, 0.06), mat_plain("grabado2", hexcol("#2a2833"), 0.9), 0))
            parts.append(new_sphere("musgo_lapida", base + Vector((gw(w) * 0.25, 0, 0.14)), 0.16, moss, (1.4, 1, 0.5), 10))
        elif ob["kind"] == "log":
            log = new_cylinder("tronco", base + Vector((0, 0, 0)), gd(h) * 0.42 * S * 1.3, gw(w) * 0.98, bark, 16, 0.02)
            log.rotation_euler = (0, math.radians(90), 0)
            log.location = base + Vector((0, 0, gd(h) * 0.42 * S * 1.3))
            parts.append(log)
            for side in (-1, 1):
                cut = new_cylinder("corte", base, gd(h) * 0.42 * S * 1.25, 0.02, wood_end, 16, 0)
                cut.rotation_euler = (0, math.radians(90), 0)
                cut.location = base + Vector((side * gw(w) * 0.49, 0, gd(h) * 0.42 * S * 1.3))
                parts.append(cut)
            parts.append(new_sphere("musgo_tronco", base + Vector((rng.uniform(-0.3, 0.3), 0, gd(h) * 0.42 * S * 2.3)), 0.2, moss, (1.8, 0.8, 0.4), 10))
        elif ob["kind"] == "tree":
            trunk = new_cylinder("arbol", base, 0.2, 1.7, bark, 10, 0.02)
            parts.append(trunk)
            for k in range(5):
                ang = k * math.tau / 5 + rng.uniform(-0.3, 0.3)
                br = new_cylinder("rama", base + Vector((0, 0, 1.2 + k * 0.1)), 0.06, 0.9, bark, 6, 0)
                br.rotation_euler = (math.radians(55) * math.cos(ang), math.radians(55) * math.sin(ang), 0)
                br.location = base + Vector((math.sin(ang) * 0.25, -math.cos(ang) * 0.25, 1.3 + k * 0.1))
                parts.append(br)
            for k in range(4):
                ang = k * math.tau / 4
                root = new_cylinder("raiz", base, 0.07, 0.6, bark, 6, 0)
                root.rotation_euler = (math.radians(75) * math.cos(ang), math.radians(75) * math.sin(ang), 0)
                root.location = base + Vector((math.sin(ang) * 0.25, -math.cos(ang) * 0.25, 0.06))
                parts.append(root)
        elif ob["kind"] == "bigstone":
            parts.append(new_box("rip_base", base, (gw(w) * 1.1, gd(h) * 1.1, 0.16), stone, 0.04))
            parts.append(new_box("rip", base + Vector((0, 0.05, 0.16)), (gw(w) * 0.95, 0.35, 1.0), stone, 0.08))
            arc = new_cylinder("rip_arco", base, gw(w) * 0.475, 0.35, stone, 24, 0.03)
            arc.rotation_euler.x = math.radians(90)
            arc.location = base + Vector((0, 0.05 + 0.175, 1.16))
            parts.append(arc)
            for k, letter_x in enumerate((-0.3, 0.0, 0.3)):
                parts.append(new_box("rip_letra", base + Vector((letter_x, -0.13, 0.75)), (0.16, 0.02, 0.22), mat_plain("grabado3", hexcol("#2a2833"), 0.9), 0))
            parts += candle_cluster(base + Vector((gw(w) * 0.55, -0.25, 0.0)), flame, 3, rng, 22.0)
            parts += candle_cluster(base + Vector((-gw(w) * 0.55, -0.25, 0.0)), flame, 2, rng, 18.0)
        obstacles.append((i, parts))
    # Caminos de tierra en cruz (de lado a lado y de arriba abajo) con piedras planas.
    for k, (wx, wy, ww, wh) in enumerate(((600, 300, 1200, 70), (600, 300, 90, 600))):
        path = new_box("camino", g(wx, wy, -0.005 + 0.004 * k), (gw(ww), gd(wh), 0.012), dirt, 0)
        deco.append(path)
    for k in range(28):
        horizontal = k % 2 == 0
        wx = rng.uniform(30, 1170) if horizontal else 600 + rng.uniform(-30, 30)
        wy = 300 + rng.uniform(-25, 25) if horizontal else rng.uniform(30, 570)
        if abs(wx - 600) < 90 and abs(wy - 300) < 70: continue
        deco.append(new_box("losa_camino", g(wx, wy), (rng.uniform(0.25, 0.4), rng.uniform(0.3, 0.5), 0.05), pebble, 0.04, rng.uniform(0, 3)))
    avoid = [(o["hitbox"][0] + o["hitbox"][2] / 2, o["hitbox"][1] + o["hitbox"][3] / 2, 50, 40) for o in data["obstacles"]]
    avoid += [(hz["center"][0], hz["center"][1], hz["radius"][0] + 10, hz["radius"][1] + 10) for hz in data["hazards"] if hz.get("type") == "lodo"]
    deco += grass_tufts(rng, CLEAN(140), grass, avoid)
    # Juncos alrededor del lodo y matorrales junto a los muros.
    for hz in data["hazards"]:
        if hz.get("type") != "lodo": continue
        cx, cy = hz["center"]
        rx, ry = hz["radius"]
        for k in range(14):
            ang = rng.uniform(0, math.tau)
            p = g(cx + math.cos(ang) * (rx + 12), cy + math.sin(ang) * (ry + 10))
            for r in range(rng.randint(3, 6)):
                stalk = new_box("junco", p + Vector((rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), 0)), (0.025, 0.025, rng.uniform(0.35, 0.6)), reed, 0, rng.uniform(0, 3))
                stalk.rotation_euler.x = rng.uniform(-0.25, 0.25)
                deco.append(stalk)
    for _ in range(22):
        side = rng.choice(["n", "s", "o", "e"])
        wx = rng.uniform(20, 1180) if side in "ns" else (rng.uniform(10, 30) if side == "o" else rng.uniform(1170, 1190))
        wy = rng.uniform(20, 580) if side in "oe" else (rng.uniform(8, 24) if side == "n" else rng.uniform(578, 592))
        p = g(wx, wy)
        for k in range(rng.randint(2, 4)):
            deco.append(new_sphere("matorral", p + Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.2, 0.2), 0.15)), rng.uniform(0.18, 0.32), leaf, (1, 1, 0.75), 10))
    # Setas que brillan y fuegos fatuos: la luz verde de la ciénaga.
    glow_cap = mat_emit("seta_brillo", wisp, 3.0)
    stem = mat_plain("seta_pie", hexcol("#d8d2c0"), 0.7)
    for _ in range(CLEAN(18)):
        wx, wy = rng.uniform(20, 1180), rng.uniform(20, 580)
        if any(abs(wx - ax) < aw and abs(wy - ay) < ah for ax, ay, aw, ah in avoid): continue
        p = g(wx, wy)
        for k in range(rng.randint(2, 4)):
            off = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 0))
            hgt = rng.uniform(0.08, 0.18)
            deco.append(new_cylinder("seta_pie", p + off, 0.025, hgt, stem, 6, 0))
            deco.append(new_sphere("seta", p + off + Vector((0, 0, hgt)), 0.07, glow_cap, (1, 1, 0.5), 8))
        light("luz_seta", "POINT", p + Vector((0, -0.1, 0.4)), 6.0, wisp[:3], radius=0.1)
    for wx, wy in ((300, 300), (900, 300), (600, 110), (600, 490)):
        p = g(wx, wy, 1.4)
        deco.append(new_sphere("fuego_fatuo", p, 0.09, mat_emit("fatuo_%d" % wx, wisp, 25.0), (1, 1, 1), 10))
        light("luz_fatuo", "POINT", p, 30.0, wisp[:3], radius=0.15)
    for wx, wy in ((-6, -6), (1206, -6), (-6, 606), (1206, 606)):
        deco += brazier(g(wx, wy), flame, 120.0, 1.0)
    light("luna", "SUN", (0, 0, 10), 3.2, (0.65, 0.75, 1.0), rotation=(42, 18, -30))
    light("relleno", "AREA", (0, -8, 14), 520, (0.6, 0.8, 0.7), size=30, rotation=(28, 0, 0))
    deco.append(fog_volume(0.01, (0.75, 0.85, 0.78), 1.4))
    return obstacles, deco


# ---------------------------------------------------------------- Taller Gnómico

def build_taller(data):
    floor = mat_tiles("tablones", hexcol("#7a5638"), hexcol("#5e402a"), hexcol("#2a1d14"), gw(160), gd(20), bump=0.5, rough=0.7, offset=0.5, grain=True, mortar_size=0.018)
    grate = mat_plain("rejilla", hexcol("#6a6672"), 0.35, 0.9)
    barrel_wood = mat_wood("barril_madera", hexcol("#7a4f2e"), hexcol("#5a371f"), 9.0, 0.7)
    wall = mat_tiles("ladrillo", hexcol("#5c3b2f"), hexcol("#4a2f26"), hexcol("#211612"), gw(40), 0.3, bump=0.8)
    cap = mat_plain("remate_metal", hexcol("#3a3640"), 0.4, 0.8)
    metal = mat_plain("hierro", hexcol("#3e3b46"), 0.35, 0.9)
    metal_dark = mat_plain("hierro_oscuro", hexcol("#2a2730"), 0.45, 0.9)
    copper = mat_plain("cobre", hexcol("#b8693a"), 0.28, 1.0)
    brass = mat_plain("laton", hexcol("#a08a5a"), 0.3, 1.0)
    crate_wood = mat_wood("caja", hexcol("#8a6038"), hexcol("#6a4628"), 5.0, 0.75)
    plate = mat_plain("chapa", hexcol("#4a4652"), 0.5, 0.8)
    glow = hexcol("#ff8a3c")
    lamp = hexcol("#ffd27a")
    rng = random.Random(23)
    obstacles = []
    deco = floor_and_walls(floor, wall, cap, 1.0)
    # Chapas metálicas debajo de las cintas y rejillas (las cintas y el vapor los pinta el juego encima).
    for hz in data["hazards"]:
        if hz.get("type") == "cinta":
            xs = [t[0] for t in hz["tiles"]]
            ys = [t[1] for t in hz["tiles"]]
            x0, x1, y0 = min(xs), max(xs) + 40, ys[0]
            deco.append(new_box("chapa_cinta", g((x0 + x1) / 2, y0 + 20, 0.0), (gw(x1 - x0 + 16), gd(52), 0.03), plate, 0.01))
        elif hz.get("type") == "vapor":
            cx, cy = hz["center"]
            ring = new_cylinder("base_vapor", g(cx, cy), gw(36), 0.05, grate, 24, 0.01)
            ring.scale.y = 1.0 / S
            deco.append(ring)
            for k in range(5):
                bar = new_box("rejilla_barra", g(cx, cy - 24 + k * 12, 0.05), (gw(52), 0.05, 0.03), metal_dark, 0)
                deco.append(bar)
    for i, ob in enumerate(data["obstacles"]):
        x, y, w, h = ob["hitbox"]
        cx, cy = x + w / 2, y + h / 2
        base = g(cx, cy)
        parts = []
        if ob["kind"] == "crate":
            size = (gw(w) * 1.1, gd(h) * 1.0, 0.85)
            parts.append(new_box("caja", base, size, crate_wood, 0.04))
            for dz in (0.05, 0.62):
                parts.append(new_box("caja_fleje", base + Vector((0, 0, dz)), (size[0] + 0.02, size[1] + 0.02, 0.07), metal_dark, 0.01))
            parts.append(new_box("caja_tapa", base + Vector((0, 0, 0.75)), (size[0] * 0.92, size[1] * 0.92, 0.03), mat_wood("caja2", hexcol("#9a6c40"), hexcol("#7a5230"), 5.0), 0.01))
        elif ob["kind"] == "anvil":
            parts.append(new_box("yunque_tocon", base, (gw(w) * 1.0, gd(h) * 0.8, 0.35), mat_wood("tocon", hexcol("#5a3e28"), hexcol("#3e2a1a"), 7.0), 0.03))
            parts.append(new_box("yunque_cuerpo", base + Vector((0, 0, 0.35)), (gw(w) * 0.55, gd(h) * 0.4, 0.22), metal, 0.03))
            parts.append(new_box("yunque_cara", base + Vector((0, 0, 0.57)), (gw(w) * 1.1, gd(h) * 0.5, 0.14), metal, 0.03))
            horn = new_cylinder("yunque_cuerno", base, 0.1, 0.35, metal, 10, 0)
            horn.rotation_euler = (0, math.radians(90), 0)
            horn.location = base + Vector((gw(w) * 0.7, 0, 0.64))
            parts.append(horn)
        elif ob["kind"] == "boiler":
            r = gw(w) * 0.5
            hgt = 1.9
            body = new_cylinder("caldera", base, r, hgt, copper, 32, 0.05)
            parts.append(body)
            for z in (0.2, 0.95, 1.7):
                parts.append(new_cylinder("caldera_aro", base + Vector((0, 0, z)), r * 1.04, 0.08, brass, 32, 0.01))
            parts.append(new_sphere("caldera_cupula", base + Vector((0, 0, hgt)), r, copper, (1, 1, 0.45), 24))
            parts.append(new_cylinder("chimenea", base + Vector((0, 0, hgt + r * 0.3)), 0.16, 0.8, metal_dark, 12, 0.01))
            gauge = new_cylinder("manometro", base, 0.22, 0.06, brass, 20, 0.01)
            gauge.rotation_euler.x = math.radians(90)
            gauge.location = base + Vector((0, -r - 0.02, 1.25))
            parts.append(gauge)
            face = new_cylinder("manometro_cara", base, 0.18, 0.02, mat_plain("esfera", hexcol("#efe7da"), 0.4), 20, 0)
            face.rotation_euler.x = math.radians(90)
            face.location = base + Vector((0, -r - 0.05, 1.25))
            parts.append(face)
            fire = new_box("caldera_fuego", base + Vector((0, -r + 0.05, 0.25)), (0.5, 0.06, 0.25), mat_emit("boca_fuego", glow, 12.0), 0.02)
            parts.append(fire)
            light("luz_caldera", "POINT", base + Vector((0, -r - 0.5, 0.45)), 160.0, glow[:3], radius=0.3)
            for side in (-1, 1):
                pipe = new_cylinder("tubo", base, 0.07, 1.2, brass, 10, 0)
                pipe.rotation_euler = (0, math.radians(90), 0)
                pipe.location = base + Vector((side * (r + 0.55), 0.2, 1.4))
                parts.append(pipe)
        obstacles.append((i, parts))
    # Engranajes, tuercas y manchas de aceite por el suelo.
    oil = mat_plain("aceite", hexcol("#30241b"), 0.22)
    for _ in range(CLEAN(5)):
        wx, wy = rng.uniform(30, 1170), rng.uniform(30, 570)
        deco.append(puddle(g(wx, wy), rng.uniform(0.3, 0.7), rng.uniform(0.3, 0.6) / S * 0.6, rng.uniform(0, 3)))
        deco[-1].data.materials[0] = oil
    for _ in range(CLEAN(22)):
        wx, wy = rng.uniform(20, 1180), rng.uniform(20, 580)
        if abs(wx - 600) < 120 and abs(wy - 300) < 120: continue
        gear = new_cylinder("engranaje", g(wx, wy), rng.uniform(0.08, 0.18), 0.04, brass if rng.random() < 0.5 else metal, 10, 0.01)
        deco.append(gear)
    # Bancos de trabajo, barriles y tuberías pegados a los muros.
    for wx in (180, 420, 780, 1020):
        bench = new_box("banco", g(wx, -6), (gw(110), gd(26), 0.55), barrel_wood, 0.03)
        deco.append(bench)
        for k in range(3):
            deco.append(new_box("herramienta", g(wx - 40 + k * 35, -8, 0.55), (0.2, 0.08, 0.06), metal, 0.01, rng.uniform(-0.4, 0.4)))
    for wx, wy in ((-22, 120), (-22, 480), (1222, 120), (1222, 480)):   # en el muro: dentro de la arena no chocarían
        b = new_cylinder("barril", g(wx, wy), 0.3, 0.75, barrel_wood, 18, 0.03)
        deco.append(b)
        for z in (0.12, 0.6):
            deco.append(new_cylinder("barril_aro", g(wx, wy, z), 0.31, 0.05, metal_dark, 18, 0.005))
    for wy in (60, 540):
        pipe = new_cylinder("tuberia", g(600, wy), 0.09, gw(1180), brass, 12, 0)
        pipe.rotation_euler = (0, math.radians(90), 0)
        pipe.location = g(600, -10 if wy == 60 else 612, 0.7)
        deco.append(pipe)
    # Lámparas colgadas (luz cálida) y braseros de forja en las esquinas.
    for wx, wy in ((300, 140), (900, 140), (300, 460), (900, 460)):
        light("luz_lampara", "POINT", g(wx, wy, 2.4), 110.0, lamp[:3], radius=0.4)
    for wx, wy in ((-6, -6), (1206, -6), (-6, 606), (1206, 606)):
        deco += brazier(g(wx, wy), glow, 130.0, 1.0)
    light("luna", "SUN", (0, 0, 10), 2.4, (0.9, 0.85, 1.0), rotation=(42, 18, -30))
    light("relleno", "AREA", (0, -8, 14), 420, (1.0, 0.8, 0.6), size=30, rotation=(28, 0, 0))
    deco.append(fog_volume(0.015, (0.8, 0.7, 0.6), 2.5))
    return obstacles, deco


# ---------------------------------------------------------------- Biblioteca Arcana

def build_biblioteca(data):
    floor = mat_tiles("parque", hexcol("#70504a"), hexcol("#5c403b"), hexcol("#2a1a1c"), gw(160), gd(13), bump=0.3, rough=0.45, offset=0.37, grain=True, mortar_size=0.012)
    globe_mat = mat_plain("globo", hexcol("#3d6a8a"), 0.35)
    wall = mat_tiles("muro_biblio", hexcol("#2e2440"), hexcol("#251d34"), hexcol("#100c16"), gw(40), 0.35, bump=0.7)
    cap = mat_wood("remate_madera", hexcol("#4a3040"), hexcol("#352030"), 6.0)
    shelf_wood = mat_wood("estanteria", hexcol("#4a2e3a"), hexcol("#33202a"), 6.0, 0.7)
    carpet = mat_ground("alfombra", hexcol("#6a1d36"), hexcol("#4e1528"), 6.0, 0.2, 1.0)
    trim = mat_plain("ribete", hexcol("#7a6aa0"), 0.4, 0.7)
    book_colors = ["#7a2a3a", "#2a4a7a", "#3a6a3a", "#7a5a2a", "#5a2a6a", "#2a6a6a", "#8a3a2a"]
    books_mats = [mat_plain("libro_%d" % k, hexcol(c), 0.7) for k, c in enumerate(book_colors)]
    crystal = hexcol("#7fe7ff")
    arcane = hexcol("#b38bff")
    rng = random.Random(31)
    obstacles = []
    deco = floor_and_walls(floor, wall, cap, 1.0)
    # Alfombra larga del centro (la del dibujo) con ribete.
    deco.append(new_box("alfombra", g(600, 300, 0.0), (gw(960), gd(90), 0.025), carpet, 0.005))
    for dy in (-45, 45):
        deco.append(new_box("alfombra_ribete", g(600, 300 + dy, 0.0), (gw(964), gd(5), 0.03), trim, 0.002))
    # Fase 21 (mapas más limpios): sin círculo de runas en el centro.
    for i, ob in enumerate(data["obstacles"]):
        x, y, w, h = ob["hitbox"]
        cx, cy = x + w / 2, y + h / 2
        base = g(cx, cy)
        parts = []
        if ob["kind"] == "shelf":
            W, D, H = gw(w), gd(h) * 0.85, 1.7
            parts.append(new_box("estante_fondo", base + Vector((0, D * 0.4, 0)), (W, 0.08, H), shelf_wood, 0.02))
            for side in (-1, 1):
                parts.append(new_box("estante_lado", base + Vector((side * W / 2, 0, 0)), (0.1, D, H), shelf_wood, 0.02))
            for k in range(4):
                z = 0.1 + k * 0.42
                parts.append(new_box("estante_balda", base + Vector((0, 0, z)), (W, D, 0.06), shelf_wood, 0.01))
                if k < 3:
                    bx = -W / 2 + 0.12
                    while bx < W / 2 - 0.12:
                        bw = rng.uniform(0.07, 0.13)
                        bh = rng.uniform(0.26, 0.36)
                        tilt = rng.uniform(-0.15, 0.15) if rng.random() < 0.15 else 0
                        b = new_box("libro", base + Vector((bx + bw / 2, 0.02, z + 0.06)), (bw, D * 0.75, bh), rng.choice(books_mats), 0.005)
                        b.rotation_euler.y = tilt
                        parts.append(b)
                        bx += bw + 0.01
            parts.append(new_box("estante_techo", base + Vector((0, 0, H)), (W + 0.12, D + 0.08, 0.1), shelf_wood, 0.02))
        elif ob["kind"] == "books":
            parts.append(new_cylinder("atril_pie", base, gw(w) * 0.35, 0.75, shelf_wood, 12, 0.02))
            parts.append(new_box("atril_mesa", base + Vector((0, 0, 0.75)), (gw(w) * 0.9, gd(h) * 0.7, 0.08), shelf_wood, 0.02))
            book = new_box("libro_abierto", base + Vector((0, 0, 0.83)), (gw(w) * 0.75, gd(h) * 0.45, 0.06), mat_plain("paginas", hexcol("#e9dfc8"), 0.8), 0.01)
            parts.append(book)
            parts.append(new_sphere("cristal", base + Vector((0, 0, 1.25)), 0.16, mat_emit("cristal_%d" % i, crystal, 8.0), (1, 1, 1.3), 14))
            light("luz_cristal", "POINT", base + Vector((0, -0.2, 1.3)), 45.0, crystal[:3], radius=0.15)
        obstacles.append((i, parts))
    # Pergaminos y libros tirados, velas en candelabros por los bordes.
    for _ in range(CLEAN(26)):
        wx, wy = rng.uniform(20, 1180), rng.uniform(20, 580)
        if abs(wy - 300) < 60 or any(abs(wx - (o["hitbox"][0] + o["hitbox"][2] / 2)) < 80 and abs(wy - (o["hitbox"][1] + o["hitbox"][3] / 2)) < 45 for o in data["obstacles"]): continue
        if rng.random() < 0.5:
            deco.append(new_box("libro_suelo", g(wx, wy), (rng.uniform(0.18, 0.28), rng.uniform(0.25, 0.35), 0.06), rng.choice(books_mats), 0.01, rng.uniform(0, 3)))
        else:
            sc = new_cylinder("pergamino", g(wx, wy, 0.04), 0.04, 0.3, mat_plain("pergamino", hexcol("#d9c9a3"), 0.8), 8, 0)
            sc.rotation_euler = (math.radians(90), 0, rng.uniform(0, 3))
            deco.append(sc)
    for wx, wy in ((40, 20), (1160, 20), (40, 580), (1160, 580), (600, 18), (600, 582)):
        deco += candle_cluster(g(wx, wy), hexcol("#ffcf8a"), 4, rng, 45.0)
    for wx, wy in ((-6, -6), (1206, -6), (-6, 606), (1206, 606)):
        deco += brazier(g(wx, wy), arcane, 110.0, 1.0)
    light("luna", "SUN", (0, 0, 10), 2.6, (0.75, 0.72, 1.0), rotation=(42, 18, -30))
    light("relleno", "AREA", (0, -8, 14), 560, (0.75, 0.62, 1.0), size=30, rotation=(28, 0, 0))
    deco.append(fog_volume(0.01, (0.7, 0.62, 0.9), 2.2))
    return obstacles, deco


BUILDERS = {"cripta": build_cripta, "cienaga": build_cienaga, "taller": build_taller, "biblioteca": build_biblioteca}


# ---------------------------------------------------------------- render

def screen_rect(scene, cam, objects):
    """Rectángulo en píxeles del mundo (x, y, ancho, alto) que ocupan unos objetos en la imagen."""
    xs, ys = [], []
    for obj in objects:
        depsgraph = bpy.context.evaluated_depsgraph_get()
        ev = obj.evaluated_get(depsgraph)
        for corner in ev.bound_box:
            co = world_to_camera_view(scene, cam, ev.matrix_world @ Vector(corner))
            xs.append(co.x)
            ys.append(1.0 - co.y)
    px = lambda v, size, total: v * total - BORDER
    x0 = min(xs) * (ARENA_W + 2 * BORDER) - BORDER
    x1 = max(xs) * (ARENA_W + 2 * BORDER) - BORDER
    y0 = min(ys) * (ARENA_H + 2 * BORDER) - BORDER
    y1 = max(ys) * (ARENA_H + 2 * BORDER) - BORDER
    return [round(x0 - 3, 1), round(y0 - 3, 1), round(x1 - x0 + 6, 1), round(y1 - y0 + 6, 1)]


def render(arena_id, out_dir, preview=False):
    data = json.load(open(os.path.join(ROOT, "assets/arenas/arenas.json")))["arenas"][arena_id]
    scene = reset_scene(transparent=False)
    if preview:
        scene.render.resolution_x, scene.render.resolution_y = RES_X // 2, RES_Y // 2
    cam = setup_camera(scene)
    obstacles, deco = BUILDERS[arena_id](data)
    os.makedirs(out_dir, exist_ok=True)
    scene.render.filepath = os.path.join(out_dir, "fondo3d.png")
    bpy.ops.render.render(write_still=True)
    rects = [{"index": i, "rect": screen_rect(scene, cam, parts)} for i, parts in obstacles]
    if preview:
        return
    # Segunda pasada: solo los obstáculos, con el resto como "holdout" (transparente pero tapa lo que hay detrás).
    scene.render.film_transparent = True
    scene.cycles.samples = max(12, SAMPLES // 2)
    obstacle_objects = {o for _, parts in obstacles for o in parts}
    for obj in scene.objects:
        if obj.type != "MESH" or obj in obstacle_objects: continue
        if obj.name.startswith("niebla"): obj.hide_render = True   # la niebla taparía todo como "holdout"
        else: obj.is_holdout = True
    scene.render.filepath = os.path.join(out_dir, "objetos3d.png")
    bpy.ops.render.render(write_still=True)
    with open(os.path.join(out_dir, "objetos3d.json"), "w") as f:
        json.dump({"file": "objetos3d.png", "note": "Rectángulo de cada obstáculo en píxeles del mundo (x, y, ancho, alto); la imagen cubre de (-40,-40) a (1240,640) al doble de resolución.", "obstacles": rects}, f, ensure_ascii=False, indent=1)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", default="cripta")
    parser.add_argument("--out", default=None)
    parser.add_argument("--samples", type=int, default=SAMPLES)
    parser.add_argument("--preview", action="store_true")
    args = parser.parse_args(argv)
    globals()["SAMPLES"] = args.samples
    for arena_id in args.only.split(","):
        out = args.out or os.path.join(ROOT, "assets/arenas", arena_id)
        render(arena_id, os.path.join(out, arena_id) if args.out else out, args.preview)


if __name__ == "__main__":
    main()
