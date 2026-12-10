# Personajes de VoodooCombo en 3D (Blender por código, sin assets de terceros).
#
# Se ejecuta con el módulo bpy de Blender (pip install bpy, Python 3.11):
#   /opt/bpyenv/bin/python tools/arte/personajes3d.py --preview out/preview3d.png
#   /opt/bpyenv/bin/python tools/arte/personajes3d.py --sheets assets/characters
#
# Cada muñeco se monta con primitivas (esferas, conos, cilindros) con subdivisión,
# tela de arpillera procedural (trama + relieve) y costuras de verdad. Se renderiza
# con Cycles, luz de estudio (principal, relleno y contraluz) y fondo transparente.
# Las hojas tienen el mismo formato que las de sprites3.py (frames 224x256,
# origen (112,168), pies en y≈227), así que el juego las usa sin cambios.

import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

FRAME_W, FRAME_H = 224, 256
SUPERSAMPLE = 2
SAMPLES = 48
ANIMATIONS = [  # nombre, frames, fps, bucle (mismo orden de filas que antes)
    ("idle", 6, 6, True),
    ("walk", 8, 12, True),
    ("dash", 2, 12, True),
    ("hurt", 2, 10, False),
    ("win", 6, 10, True),
]
COLORS = {
    "coral": (0.85, 0.28, 0.31),
    "azul": (0.24, 0.50, 0.82),
    "lima": (0.39, 0.66, 0.23),
    "hueso": (0.85, 0.82, 0.74),
}
CHARACTERS = ["mago", "trol", "gnomo", "nigro"]
YAW = -62.0


def srgb(c):
    """Color sRGB (0-1) -> lineal, que es lo que esperan los materiales."""
    def ch(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (ch(c[0]), ch(c[1]), ch(c[2]), 1.0)


def hexcol(h):
    h = h.lstrip("#")
    return srgb((int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255))


# ---------------------------------------------------------------- escena

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.render.film_transparent = True
    scene.render.resolution_x = FRAME_W * SUPERSAMPLE
    scene.render.resolution_y = FRAME_H * SUPERSAMPLE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    # "Standard" conserva los colores de equipo saturados (AgX los apagaba sobre el suelo oscuro).
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = -0.35
    world = bpy.data.worlds.new("mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.05, 0.045, 0.07, 1)
    bg.inputs[1].default_value = 0.6
    scene.world = world
    return scene


def add_light(name, kind, location, rotation, energy, color, size=1.0):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = color
    if kind == "AREA":
        data.size = size
    obj = bpy.data.objects.new(name, data)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    bpy.context.collection.objects.link(obj)
    return obj


def setup_studio():
    # Luz principal cálida arriba-izquierda, relleno frío y contraluz morado: volumen sin dibujo de contorno.
    add_light("principal", "AREA", (-3.0, -4.0, 5.0), (52, 0, -35), 900, (1.0, 0.93, 0.85), 3.0)
    add_light("relleno", "AREA", (4.0, -3.5, 2.0), (70, 0, 50), 220, (0.75, 0.85, 1.0), 4.0)
    add_light("contraluz", "AREA", (1.0, 4.0, 3.5), (-60, 0, 170), 650, (0.85, 0.6, 1.0), 2.0)
    add_light("suelo", "AREA", (0.0, -1.0, -1.5), (180, 0, 0), 60, (1.0, 0.75, 0.55), 3.0)


def setup_camera(scene, ortho=2.55, target_z=1.02, elevation=18.0):
    cam_data = bpy.data.cameras.new("camara")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho
    cam_data.sensor_fit = "VERTICAL"
    cam = bpy.data.objects.new("camara", cam_data)
    bpy.context.collection.objects.link(cam)
    dist = 20.0
    el = math.radians(elevation)
    cam.location = (0.0, -dist * math.cos(el), target_z + dist * math.sin(el))
    cam.rotation_euler = Euler((math.radians(90 - elevation), 0.0, 0.0))
    scene.camera = cam
    return cam


# ---------------------------------------------------------------- materiales

def _bsdf_material(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    return mat, nodes, mat.node_tree.links, nodes["Principled BSDF"]


def mat_burlap(name, color, scale=55.0, rough=0.92, sheen=0.35):
    """Arpillera: trama en X e Y que da relieve y varía un poco el color."""
    mat, nodes, links, bsdf = _bsdf_material(name)
    coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (scale, scale, scale)
    links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    wave_x = nodes.new("ShaderNodeTexWave")
    wave_x.wave_type = "BANDS"
    wave_x.bands_direction = "X"
    wave_x.inputs["Distortion"].default_value = 1.2
    wave_y = nodes.new("ShaderNodeTexWave")
    wave_y.wave_type = "BANDS"
    wave_y.bands_direction = "Z"
    wave_y.inputs["Distortion"].default_value = 1.2
    links.new(mapping.outputs["Vector"], wave_x.inputs["Vector"])
    links.new(mapping.outputs["Vector"], wave_y.inputs["Vector"])
    mult = nodes.new("ShaderNodeMath")
    mult.operation = "MULTIPLY"
    links.new(wave_x.outputs["Fac"], mult.inputs[0])
    links.new(wave_y.outputs["Fac"], mult.inputs[1])
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6.0
    links.new(coord.outputs["Object"], noise.inputs["Vector"])
    ramp = nodes.new("ShaderNodeMixRGB")
    ramp.blend_type = "MULTIPLY"
    ramp.inputs["Fac"].default_value = 0.35
    ramp.inputs["Color1"].default_value = color
    links.new(noise.outputs["Fac"], ramp.inputs["Color2"])
    weave_tint = nodes.new("ShaderNodeMixRGB")
    weave_tint.blend_type = "MULTIPLY"
    weave_tint.inputs["Fac"].default_value = 0.22
    links.new(ramp.outputs["Color"], weave_tint.inputs["Color1"])
    links.new(mult.outputs["Value"], weave_tint.inputs["Color2"])
    links.new(weave_tint.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    bump.inputs["Distance"].default_value = 0.02
    links.new(mult.outputs["Value"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Sheen Weight"].default_value = sheen
    return mat


def mat_plain(name, color, rough=0.5, metallic=0.0, emission=None, strength=0.0, coat=0.0):
    mat, nodes, links, bsdf = _bsdf_material(name)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Coat Weight"].default_value = coat
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def mat_fluff(name, color):
    """Barba/pelo de lana: blanco cálido con relieve de ruido."""
    mat, nodes, links, bsdf = _bsdf_material(name)
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 28.0
    noise.inputs["Detail"].default_value = 8.0
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.6
    links.new(noise.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = 0.95
    bsdf.inputs["Sheen Weight"].default_value = 0.6
    return mat


# ---------------------------------------------------------------- piezas

class Doll:
    """Muñeco hecho de piezas. Las piezas animables cuelgan de pivotes (empties)."""

    def __init__(self, name):
        self.name = name
        # Tamaño global y altura del salto de victoria (el mago es el más alto
        # y con 1.0 / 0.32 el sombrero se salía del frame).
        self.size = 1.0
        self.win_jump = 0.32
        self.root = self.empty("raiz")
        self.body = self.empty("cuerpo", self.root)
        self.head = self.empty("cabeza", self.body, (0, 0, 1.05))
        self.arm_l = self.empty("brazo_i", self.body, (-0.0, 0.42, 0.78))
        self.arm_r = self.empty("brazo_d", self.body, (0.0, -0.42, 0.78))
        self.leg_l = self.empty("pierna_i", self.root, (0.0, 0.2, 0.32))
        self.leg_r = self.empty("pierna_d", self.root, (0.0, -0.2, 0.32))

    def empty(self, name, parent=None, location=(0, 0, 0)):
        obj = bpy.data.objects.new(f"{self.name}_{name}", None)
        bpy.context.collection.objects.link(obj)
        obj.location = location
        if parent is not None:
            obj.parent = parent
        return obj

    def part(self, kind, parent, location=(0, 0, 0), scale=(1, 1, 1), rotation=(0, 0, 0), material=None, subdiv=2, **kw):
        ops = {
            "sphere": lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1.0),
            "cyl": lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=kw.get("vertices", 24), radius=1.0, depth=1.0),
            "cone": lambda: bpy.ops.mesh.primitive_cone_add(vertices=kw.get("vertices", 32), radius1=1.0, radius2=kw.get("tip", 0.0), depth=1.0),
            "torus": lambda: bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=kw.get("minor", 0.25), major_segments=32, minor_segments=12),
            "cube": lambda: bpy.ops.mesh.primitive_cube_add(size=1.0),
        }
        ops[kind]()
        obj = bpy.context.active_object
        obj.location = location
        obj.scale = scale
        obj.rotation_euler = Euler([math.radians(a) for a in rotation])
        obj.parent = parent
        if material is not None:
            obj.data.materials.append(material)
        if kind == "cube" and kw.get("bevel", 0) > 0:
            mod = obj.modifiers.new("bisel", "BEVEL")
            mod.width = kw["bevel"]
            mod.segments = 3
        if subdiv:
            mod = obj.modifiers.new("suave", "SUBSURF")
            mod.levels = subdiv
            mod.render_levels = subdiv
        bpy.ops.object.shade_smooth()
        return obj

    def stitches_line(self, parent, start, end, count, material, size=0.018, cross=False):
        """Puntadas a lo largo de un segmento (costura de muñeco)."""
        start, end = Vector(start), Vector(end)
        direction = (end - start).normalized()
        for i in range(count):
            t = (i + 0.5) / count
            p = start.lerp(end, t)
            angle = math.degrees(math.atan2(direction.z, direction.x))
            rot = (0, -angle + 90, 0)
            self.part("cyl", parent, tuple(p), (size, size, 0.085), rot, material, subdiv=1)
            if cross:
                self.part("cyl", parent, tuple(p), (size, size, 0.085), (0, -angle, 0), material, subdiv=1)

    def x_mark(self, parent, location, size, material):
        for a in (45, -45):
            self.part("cyl", parent, location, (0.022, 0.022, size), (a, 0, 0), material, subdiv=1)

    def button_eye(self, parent, location, radius, material, thread):
        eye = self.part("cyl", parent, location, (radius, radius, 0.035), (0, 90, 0), material, subdiv=1, vertices=32)
        for dy, dz in ((-0.3, 0.3), (0.3, 0.3), (-0.3, -0.3), (0.3, -0.3)):
            self.part("cyl", parent, (location[0] + 0.022, location[1] + dy * radius, location[2] + dz * radius), (radius * 0.13, radius * 0.13, 0.02), (0, 90, 0), thread, subdiv=0, vertices=12)
        return eye


# ---------------------------------------------------------------- personajes

def common_body(d, body_mat, thread, button, height=0.78, width=0.48, leg_mat=None):
    leg_mat = leg_mat or body_mat
    d.part("sphere", d.body, (0, 0, 0.62), (width * 0.92, width, height * 0.62), (0, 0, 0), body_mat)
    for leg in (d.leg_l, d.leg_r):
        d.part("sphere", leg, (0.02, 0, -0.13), (0.16, 0.15, 0.22), (0, 0, 0), leg_mat)
        d.part("sphere", leg, (0.08, 0, -0.28), (0.2, 0.17, 0.09), (0, 0, 0), leg_mat)
    # Costura vertical del pecho y un parche cosido: es un muñeco vudú.
    d.stitches_line(d.body, (width * 0.9, 0, 0.36), (width * 0.86, 0, 0.92), 6, thread)
    d.x_mark(d.body, (width * 0.9, -0.17, 0.66), 0.17, thread)
    return d


def arm(d, pivot, mat, length=0.42, radius=0.11, hand_mat=None):
    d.part("sphere", pivot, (0, 0, -length * 0.5), (radius, radius, length * 0.55), (0, 0, 0), mat)
    d.part("sphere", pivot, (0.01, 0, -length * 0.98), (radius * 1.15, radius * 1.15, radius * 1.15), (0, 0, 0), hand_mat or mat)


def build_mago(color):
    d = Doll("mago")
    robe = mat_burlap("tunica", srgb(color), scale=60)
    skin = mat_burlap("arpillera", hexcol("c9a77c"), scale=70)
    thread = mat_plain("hilo", hexcol("2a1d1a"), rough=0.7)
    hat = mat_burlap("sombrero", hexcol("3a2463"), scale=50)
    beard = mat_fluff("barba", hexcol("e9e2d4"))
    wood = mat_plain("madera", hexcol("6b4428"), rough=0.6)
    ember = mat_plain("brasa", hexcol("ff6a2b"), emission=hexcol("ff7a2b"), strength=9.0)
    star = mat_plain("estrella", hexcol("ffd23f"), emission=hexcol("ffd23f"), strength=4.0)
    button = mat_plain("boton", hexcol("1a1220"), rough=0.25, coat=1.0)
    common_body(d, robe, thread, button, height=0.86, width=0.5)
    d.part("cone", d.body, (0, 0, 0.18), (0.56, 0.56, 0.5), (0, 0, 0), robe, tip=0.62)
    # Cabeza de arpillera con ojos de botón y nariz cosida.
    d.part("sphere", d.head, (0, 0, 0.22), (0.43, 0.43, 0.4), (0, 0, 0), skin)
    d.button_eye(d.head, (0.38, 0.15, 0.3), 0.075, button, thread)
    d.button_eye(d.head, (0.38, -0.15, 0.3), 0.075, button, thread)
    d.part("sphere", d.head, (0.43, 0, 0.18), (0.07, 0.06, 0.065), (0, 0, 0), skin)
    # Barba larga.
    d.part("cone", d.head, (0.3, 0, -0.08), (0.3, 0.32, 0.55), (0, 160, 0), beard, tip=0.05)
    d.part("sphere", d.head, (0.34, 0, 0.08), (0.12, 0.3, 0.1), (0, 0, 0), beard)
    # Sombrero puntiagudo doblado con estrellas.
    d.part("cyl", d.head, (0, 0, 0.5), (0.62, 0.62, 0.06), (0, 0, 0), hat)
    d.part("cone", d.head, (-0.04, 0, 0.8), (0.4, 0.4, 0.62), (0, -8, 0), hat, tip=0.03)
    d.part("cone", d.head, (-0.24, 0, 1.13), (0.15, 0.15, 0.3), (0, -62, 0), hat, tip=0.0)
    for (x, y, z) in ((0.3, 0.12, 0.74), (0.24, -0.2, 0.92), (0.35, -0.05, 0.6)):
        d.part("sphere", d.head, (x, y, z), (0.03, 0.03, 0.03), (0, 0, 0), star, subdiv=1)
    # Brazos y bastón con brasa.
    arm(d, d.arm_l, robe, hand_mat=skin)
    arm(d, d.arm_r, robe, hand_mat=skin)
    d.part("cyl", d.arm_l, (0.08, 0, -0.25), (0.035, 0.035, 1.35), (0, 6, 0), wood)
    d.part("sphere", d.arm_l, (0.15, 0, 0.45), (0.1, 0.1, 0.1), (0, 0, 0), ember)
    d.part("torus", d.arm_l, (0.15, 0, 0.45), (0.13, 0.13, 0.13), (0, 0, 0), wood, minor=0.18)
    d.head_top = 2.38
    d.size = 0.88
    d.win_jump = 0.22
    return d


def build_trol(color):
    d = Doll("trol")
    body = mat_burlap("piel", srgb(color), scale=55)
    thread = mat_plain("hilo", hexcol("1c1414"), rough=0.7)
    bone = mat_plain("hueso", hexcol("efe5cf"), rough=0.35, coat=0.3)
    hair = mat_fluff("pelo", hexcol("8a2f22"))
    button = mat_plain("boton", hexcol("15101a"), rough=0.2, coat=1.0)
    belt = mat_plain("cuero", hexcol("4a2c1c"), rough=0.55)
    pin = mat_plain("alfiler", hexcol("cfd6de"), metallic=1.0, rough=0.2)
    pin_head = mat_plain("cabeza_alfiler", hexcol("7be04f"), rough=0.3, coat=1.0)
    common_body(d, body, thread, button, height=0.9, width=0.58)
    d.part("torus", d.body, (0, 0, 0.4), (0.47, 0.51, 0.5), (0, 0, 0), belt, minor=0.14)
    d.head.location = (0, 0, 0.98)
    d.part("sphere", d.head, (0.02, 0, 0.18), (0.48, 0.5, 0.42), (0, 0, 0), body)
    d.button_eye(d.head, (0.44, 0.17, 0.27), 0.095, button, thread)
    d.button_eye(d.head, (0.44, -0.17, 0.27), 0.095, button, thread)
    # Mandíbula ancha con colmillos hacia arriba y ceja marcada.
    d.part("sphere", d.head, (0.22, 0, -0.02), (0.34, 0.46, 0.2), (0, 0, 0), body)
    # Boca oscura y colmillos que salen de la mandíbula hacia arriba (más abajo
    # que los ojos para que no parezcan lágrimas).
    mouth = mat_plain("boca", hexcol("2a1012"), rough=0.8)
    d.part("sphere", d.head, (0.5, 0, -0.04), (0.06, 0.24, 0.035), (0, -10, 0), mouth)
    for y in (0.2, -0.2):
        d.part("cone", d.head, (0.53, y, 0.0), (0.06, 0.06, 0.12), (math.copysign(14, -y), -18, 0), bone, tip=0.0)
    d.part("sphere", d.head, (0.36, 0, 0.45), (0.12, 0.38, 0.065), (0, 12, 0), body)
    # Orejas puntiagudas.
    for side in (1, -1):
        d.part("cone", d.head, (-0.02, side * 0.55, 0.28), (0.13, 0.1, 0.45), (side * 70, 0, 0), body, tip=0.0)
    # Moño de pelo y un alfiler vudú clavado.
    d.part("sphere", d.head, (-0.12, 0, 0.58), (0.2, 0.18, 0.16), (0, 0, 0), hair)
    d.part("torus", d.head, (-0.1, 0, 0.5), (0.18, 0.18, 0.1), (0, 0, 0), hair, minor=0.35)
    d.part("cyl", d.head, (-0.05, -0.25, 0.48), (0.012, 0.012, 0.42), (40, 0, 0), pin)
    d.part("sphere", d.head, (-0.05, -0.39, 0.64), (0.05, 0.05, 0.05), (0, 0, 0), pin_head, subdiv=1)
    arm(d, d.arm_l, body, length=0.5, radius=0.14)
    arm(d, d.arm_r, body, length=0.5, radius=0.14)
    d.arm_l.location = (0, 0.52, 0.8)
    d.arm_r.location = (0, -0.52, 0.8)
    d.head_top = 1.9
    return d


def build_gnomo(color):
    d = Doll("gnomo")
    body = mat_burlap("ropa", srgb(color), scale=60)
    skin = mat_burlap("arpillera", hexcol("c9a77c"), scale=70)
    thread = mat_plain("hilo", hexcol("2a1d1a"), rough=0.7)
    beard = mat_fluff("barba", hexcol("f1ece2"))
    brass = mat_plain("laton", hexcol("c9953a"), metallic=1.0, rough=0.3)
    glass = mat_plain("cristal", hexcol("5fd1e6"), rough=0.05, coat=1.0, emission=hexcol("2a8fa3"), strength=0.6)
    nose = mat_plain("nariz", hexcol("e0525a"), rough=0.35, coat=0.6)
    button = mat_plain("boton", hexcol("1a1220"), rough=0.25, coat=1.0)
    steel = mat_plain("acero", hexcol("9aa3ad"), metallic=1.0, rough=0.35)
    common_body(d, body, thread, button, height=0.72, width=0.5)
    d.head.location = (0, 0, 0.9)
    d.part("sphere", d.head, (0, 0, 0.18), (0.42, 0.42, 0.38), (0, 0, 0), skin)
    d.part("sphere", d.head, (0.44, 0, 0.12), (0.12, 0.12, 0.12), (0, 0, 0), nose)
    d.part("cone", d.head, (0.28, 0, -0.18), (0.36, 0.42, 0.5), (0, 150, 0), beard, tip=0.08)
    d.part("sphere", d.head, (0.33, 0, 0.0), (0.16, 0.38, 0.14), (0, 0, 0), beard)
    # Gafas de inventor sobre la frente con cristales que brillan.
    for y in (0.15, -0.15):
        d.part("torus", d.head, (0.38, y, 0.42), (0.11, 0.11, 0.11), (0, 90, 0), brass, minor=0.3)
        d.part("cyl", d.head, (0.39, y, 0.42), (0.09, 0.09, 0.03), (0, 90, 0), glass, subdiv=1)
    d.button_eye(d.head, (0.38, 0.14, 0.22), 0.055, button, thread)
    d.button_eye(d.head, (0.38, -0.14, 0.22), 0.055, button, thread)
    # Engranaje a la espalda.
    gear = d.part("cyl", d.body, (-0.5, 0, 0.75), (0.26, 0.26, 0.06), (0, 90, 0), steel, subdiv=0, vertices=16)
    for k in range(10):
        a = k * math.tau / 10
        d.part("cube", d.body, (-0.52, 0.3 * math.cos(a), 0.75 + 0.3 * math.sin(a)), (0.05, 0.07, 0.07), (math.degrees(a), 0, 0), steel, subdiv=0)
    arm(d, d.arm_l, body, hand_mat=skin)
    arm(d, d.arm_r, body, hand_mat=skin)
    # Llave inglesa en la mano.
    d.part("cyl", d.arm_r, (0.1, 0, -0.62), (0.03, 0.03, 0.4), (0, 70, 0), steel)
    d.part("torus", d.arm_r, (0.28, 0, -0.55), (0.07, 0.07, 0.07), (0, 90, 0), steel, minor=0.4)
    d.head_top = 1.6
    return d


def build_nigro(color):
    d = Doll("nigro")
    dark = tuple(0.22 * c + 0.06 for c in color)
    cloak = mat_burlap("capucha", srgb(dark), scale=50, sheen=0.5)
    trim = mat_burlap("ribete", srgb(color), scale=60)
    face = mat_burlap("cara", hexcol("e4dccb"), scale=75)
    thread = mat_plain("hilo", hexcol("1a1220"), rough=0.7)
    soul = mat_plain("alma", hexcol("c78bff"), emission=hexcol("b06bff"), strength=22.0)
    button = mat_plain("boton", hexcol("120c18"), rough=0.2, coat=1.0)
    common_body(d, cloak, thread, button, height=0.95, width=0.5, leg_mat=cloak)
    d.part("cone", d.body, (0, 0, 0.2), (0.6, 0.6, 0.55), (0, 0, 0), cloak, tip=0.6)
    d.part("torus", d.body, (0, 0, 1.0), (0.36, 0.38, 0.4), (0, 0, 0), trim, minor=0.32)
    d.head.location = (0, 0, 1.0)
    d.part("sphere", d.head, (0.12, 0, 0.2), (0.36, 0.38, 0.36), (0, 0, 0), face)
    # Capucha que envuelve la cara por detrás y por arriba.
    d.part("sphere", d.head, (-0.12, 0, 0.3), (0.48, 0.52, 0.54), (0, 0, 0), cloak)
    d.part("cone", d.head, (-0.32, 0, 0.78), (0.22, 0.22, 0.42), (0, -38, 0), cloak, tip=0.0)
    # Ojos cosidos (líneas) y boca de cremallera de puntadas.
    glow = mat_plain("ojo", hexcol("d6a6ff"), emission=hexcol("b06bff"), strength=12.0)
    for y in (0.14, -0.14):
        d.part("sphere", d.head, (0.44, y, 0.28), (0.035, 0.05, 0.03), (0, 0, 0), glow, subdiv=1)
    for k in range(6):
        y = -0.12 + k * 0.048
        d.part("cyl", d.head, (0.465, y, 0.1), (0.012, 0.012, 0.1), (0, 0, 0), thread, subdiv=1)
    d.part("cyl", d.head, (0.465, 0, 0.1), (0.012, 0.012, 0.28), (90, 0, 0), thread, subdiv=1)
    # Almas que flotan alrededor.
    for (x, y, z) in ((0.25, 0.6, 0.9), (0.1, -0.62, 1.25), (-0.3, 0.5, 1.5)):
        d.part("sphere", d.root, (x, y, z), (0.06, 0.06, 0.06), (0, 0, 0), soul, subdiv=1)
    arm(d, d.arm_l, cloak, hand_mat=face)
    arm(d, d.arm_r, cloak, hand_mat=face)
    d.head_top = 2.05
    return d


BUILDERS = {"mago": build_mago, "trol": build_trol, "gnomo": build_gnomo, "nigro": build_nigro}


# ---------------------------------------------------------------- animación

def pose(d, anim, frame, frames):
    """Coloca las piezas para un frame. Sin esqueleto: rotaciones de pivotes."""
    t = frame / frames
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    d.root.location = (0, 0, 0)
    d.root.rotation_euler = Euler((0, 0, math.radians(YAW)))
    d.root.scale = (1, 1, 1)
    d.body.rotation_euler = Euler((0, 0, 0))
    d.head.rotation_euler = Euler((0, 0, 0))
    for p in (d.arm_l, d.arm_r, d.leg_l, d.leg_r):
        p.rotation_euler = Euler((0, 0, 0))
    d.arm_l.rotation_euler = Euler((math.radians(-24), 0, 0))
    d.arm_r.rotation_euler = Euler((math.radians(24), 0, 0))
    if anim == "idle":
        d.root.scale = (1.0 + 0.015 * s, 1.0 + 0.015 * s, 1.0 - 0.02 * s)
        d.head.rotation_euler = Euler((math.radians(3 * s), 0, 0))
        d.arm_l.rotation_euler = Euler((math.radians(-24 - 4 * s), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(24 + 4 * s), 0, 0))
    elif anim == "walk":
        hop = abs(math.sin(t * math.tau))
        d.root.location = (0, 0, 0.12 * hop)
        d.body.rotation_euler = Euler((0, math.radians(8), math.radians(4 * s)))
        d.leg_l.rotation_euler = Euler((0, math.radians(35 * s), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(-35 * s), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-14), math.radians(-30 * s), 0))
        d.arm_r.rotation_euler = Euler((math.radians(14), math.radians(30 * s), 0))
        d.root.scale = (1.0, 1.0, 1.0 - 0.05 * (1 - hop))
    elif anim == "dash":
        d.root.location = (0, 0, 0.08)
        d.root.scale = (1.12, 1.0, 0.9)
        d.body.rotation_euler = Euler((0, math.radians(24 + 4 * s), 0))
        d.leg_l.rotation_euler = Euler((0, math.radians(-50), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(-30), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-30), math.radians(-70), 0))
        d.arm_r.rotation_euler = Euler((math.radians(30), math.radians(-70), 0))
    elif anim == "hurt":
        k = 1.0 - frame / max(1, frames - 1) * 0.5
        d.root.scale = (0.92, 1.05, 1.0 - 0.12 * k)
        d.body.rotation_euler = Euler((math.radians(10 * k), math.radians(-18 * k), 0))
        d.head.rotation_euler = Euler((math.radians(-14 * k), math.radians(-10 * k), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-70), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(70), 0, 0))
    elif anim == "win":
        jump = max(0.0, math.sin(t * math.tau))
        d.root.location = (0, 0, d.win_jump * jump)
        d.root.scale = (1.0, 1.0, 1.0 + 0.05 * jump - 0.06 * (1 - jump))
        d.root.rotation_euler = Euler((0, 0, math.radians(YAW + 18 * s)))
        d.arm_l.rotation_euler = Euler((math.radians(-150 - 15 * c), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(150 + 15 * c), 0, 0))
        d.head.rotation_euler = Euler((0, math.radians(-10), 0))
    k = d.size
    if k != 1.0:
        sx, sy, sz = d.root.scale
        d.root.scale = (sx * k, sy * k, sz * k)


# ---------------------------------------------------------------- render

def render_to(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def downscale(path, size, outline=2):
    """Reduce a su tamaño (más nítido que renderizar pequeño) y añade un contorno oscuro fino.

    El contorno no es de dibujo animado: es una línea de 2 px semitransparente que separa
    el muñeco del suelo oscuro de las arenas, como en los juegos con sprites renderizados."""
    from PIL import Image, ImageChops, ImageFilter
    im = Image.open(path).convert("RGBA")
    im = im.resize(size, Image.LANCZOS)
    if outline > 0:
        alpha = im.getchannel("A")
        grown = alpha.filter(ImageFilter.MaxFilter(outline * 2 + 1))
        ring = ImageChops.subtract(grown, alpha).point(lambda v: int(v * 0.85))
        line = Image.new("RGBA", size, (11, 7, 16, 0))
        line.putalpha(ring)
        base = Image.new("RGBA", size, (0, 0, 0, 0))
        base.alpha_composite(line)
        base.alpha_composite(im)
        im = base
    im.save(path)


def build(character, color_key):
    scene = reset_scene()
    setup_studio()
    setup_camera(scene)
    return scene, BUILDERS[character](COLORS[color_key])


def render_sheet(character, color_key, out_dir, tmp_dir):
    from PIL import Image
    scene, doll = build(character, color_key)
    columns = max(f for _, f, _, _ in ANIMATIONS)
    sheet = Image.new("RGBA", (FRAME_W * columns, FRAME_H * len(ANIMATIONS)), (0, 0, 0, 0))
    for row, (anim, frames, _fps, _loop) in enumerate(ANIMATIONS):
        for frame in range(frames):
            pose(doll, anim, frame, frames)
            bpy.context.view_layer.update()
            path = os.path.join(tmp_dir, f"{character}_{color_key}_{anim}_{frame}.png")
            render_to(path)
            downscale(path, (FRAME_W, FRAME_H))
            sheet.alpha_composite(Image.open(path), (frame * FRAME_W, row * FRAME_H))
    sheet.save(os.path.join(out_dir, f"{character}_{color_key}.png"))


def render_portrait(character, out_dir, tmp_dir, color_key="coral"):
    scene, doll = build(character, color_key)
    scene.render.resolution_x = 512 * SUPERSAMPLE
    scene.render.resolution_y = 640 * SUPERSAMPLE
    scene.camera.data.ortho_scale = 2.7
    scene.camera.location.z += 0.25
    pose(doll, "idle", 0, 6)
    bpy.context.view_layer.update()
    path = os.path.join(out_dir, f"portrait_{character}.png")
    render_to(path)
    downscale(path, (512, 640))


def render_preview(path, tmp_dir, colors=("coral", "azul", "lima", "hueso")):
    from PIL import Image
    tiles = []
    for character, color_key in zip(CHARACTERS, colors):
        scene, doll = build(character, color_key)
        pose(doll, "idle", 0, 6)
        bpy.context.view_layer.update()
        tile = os.path.join(tmp_dir, f"prev_{character}.png")
        render_to(tile)
        downscale(tile, (FRAME_W, FRAME_H))
        tiles.append(Image.open(tile))
    out = Image.new("RGBA", (FRAME_W * len(tiles), FRAME_H), (0, 0, 0, 0))
    for i, tile in enumerate(tiles):
        out.alpha_composite(tile, (i * FRAME_W, 0))
    out.save(path)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview")
    parser.add_argument("--sheets")
    parser.add_argument("--only", default="")
    parser.add_argument("--samples", type=int, default=48)
    parser.add_argument("--skip-existing", action="store_true",
                        help="no repite las hojas y retratos que ya existen")
    args = parser.parse_args(argv)
    global SAMPLES
    SAMPLES = args.samples
    tmp_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "tmp3d")
    os.makedirs(tmp_dir, exist_ok=True)
    if args.preview:
        render_preview(args.preview, tmp_dir)
    if args.sheets:
        os.makedirs(args.sheets, exist_ok=True)
        characters = [c for c in CHARACTERS if not args.only or c in args.only.split(",")]
        for character in characters:
            for color_key in COLORS:
                done = os.path.join(args.sheets, f"{character}_{color_key}.png")
                if args.skip_existing and os.path.exists(done):
                    continue
                render_sheet(character, color_key, args.sheets, tmp_dir)
            done = os.path.join(args.sheets, f"portrait_{character}.png")
            if not (args.skip_existing and os.path.exists(done)):
                render_portrait(character, args.sheets, tmp_dir)
        print("hojas en", args.sheets)


if __name__ == "__main__":
    main()
