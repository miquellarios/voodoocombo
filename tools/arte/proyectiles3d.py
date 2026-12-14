"""Fase 20: proyectiles y minas de las habilidades en 3D (Blender por código, sin assets de terceros).

Sustituye a los dibujos planos de export_fase17.py para que las habilidades tengan el mismo aspecto que los
muñecos y las arenas. Saca assets/items/proyectiles.png: 6 fotogramas de 192×192 en fila, en el orden que
espera el juego (PROJECTILE_ORDER en scenes/main/main.gd):

    ember (bola de brasa) · skull (calavera) · wrench (llave) · bomb (bomba) · mine (mina) · mine_armed

Todo apunta hacia la derecha (+x): el juego gira el fotograma hacia donde vuela.

Uso:
    /opt/bpyenv/bin/python tools/arte/proyectiles3d.py [--out assets/items/proyectiles.png] [--samples 64]
"""
import argparse
import math
import os
import sys
import tempfile

import bpy
from mathutils import Vector, Euler

FRAME = 192
SUPERSAMPLE = 2
ORDER = ["ember", "skull", "wrench", "bomb", "mine", "mine_armed"]


def srgb(c):
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c) + (1.0,)


def hexcol(h):
    h = h.lstrip("#")
    return srgb((int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255))


# ---------------------------------------------------------------- escena

def reset_scene(samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.resolution_x = FRAME * SUPERSAMPLE
    scene.render.resolution_y = FRAME * SUPERSAMPLE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = -0.2
    world = bpy.data.worlds.new("mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.06, 0.05, 0.09, 1)
    bg.inputs[1].default_value = 0.8
    scene.world = world
    return scene


def camera(elevation_deg, ortho=2.2, target=(0, 0, 0)):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    elev = math.radians(elevation_deg)
    distance = 10.0
    cam.location = Vector(target) + Vector((0, -math.cos(elev) * distance, math.sin(elev) * distance))
    direction = Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam


def add_light(name, kind, location, energy, color=(1, 1, 1), size=1.0):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = color
    if kind == "AREA":
        data.size = size
    obj = bpy.data.objects.new(name, data)
    obj.location = location
    bpy.context.collection.objects.link(obj)
    direction = Vector((0, 0, 0)) - Vector(location)
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return obj


def default_lights(key=500.0):
    add_light("clave", "AREA", (-3, -3, 6), key, (1.0, 0.95, 0.9), 3.0)
    add_light("relleno", "AREA", (4, -2, 3), key * 0.35, (0.75, 0.7, 1.0), 3.0)
    add_light("contra", "AREA", (1, 4, 3), key * 0.5, (1.0, 0.85, 0.7), 2.0)


def link(obj):
    bpy.context.collection.objects.link(obj)
    return obj


def smooth(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def sphere(name, location, radius, mat, scale=(1, 1, 1), segments=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=segments // 2, radius=radius, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    return smooth(obj)


def cylinder(name, location, radius, depth, mat, rotation=(0, 0, 0), vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    bevel(obj, 0.02)
    return smooth(obj)


def box(name, location, size, mat, rotation=(0, 0, 0), bevel_width=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.data.materials.append(mat)
    bpy.ops.object.transform_apply(scale=True)
    bevel(obj, bevel_width)
    return smooth(obj)


def torus(name, location, major, minor, mat, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=location, rotation=rotation, major_segments=48, minor_segments=16)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return smooth(obj)


def bevel(obj, width):
    mod = obj.modifiers.new("bisel", "BEVEL")
    mod.width = width
    mod.segments = 3
    mod.limit_method = "ANGLE"


def boolean_cut(obj, cutter):
    mod = obj.modifiers.new("corte", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = cutter
    cutter.hide_render = True
    cutter.display_type = "WIRE"


def tube(name, points, radius, mat, taper=True):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 6
    curve.use_fill_caps = True
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points) - 1)
    for point, location in zip(spline.bezier_points, points):
        point.co = location
        point.handle_left_type = "AUTO"
        point.handle_right_type = "AUTO"
    if taper:
        for index, point in enumerate(spline.bezier_points):
            point.radius = 1.0 - 0.85 * index / max(1, len(points) - 1)
    obj = bpy.data.objects.new(name, curve)
    obj.data.materials.append(mat)
    return link(obj)


# ---------------------------------------------------------------- materiales

def mat_plain(name, color, rough=0.5, metallic=0.0, coat=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    return mat


def mat_emit(name, color, strength):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs[0].default_value = color
    emit.inputs[1].default_value = strength
    mat.node_tree.links.new(emit.outputs[0], out.inputs[0])
    return mat


def mat_glow(name, color_center, color_edge, strength, edge_alpha=0.0, center_alpha=1.0):
    """Emisión más fuerte en el centro y transparente en el borde (llama, alma)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nodes = nt.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    weight = nodes.new("ShaderNodeLayerWeight")
    weight.inputs[0].default_value = 0.35
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = color_center
    ramp.color_ramp.elements[1].color = color_edge
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs[1].default_value = strength
    alpha_ramp = nodes.new("ShaderNodeMapRange")
    alpha_ramp.inputs["From Min"].default_value = 0.0
    alpha_ramp.inputs["From Max"].default_value = 1.0
    alpha_ramp.inputs["To Min"].default_value = center_alpha
    alpha_ramp.inputs["To Max"].default_value = edge_alpha
    transparent = nodes.new("ShaderNodeBsdfTransparent")
    mix = nodes.new("ShaderNodeMixShader")
    nt.links.new(weight.outputs["Facing"], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], emit.inputs[0])
    nt.links.new(weight.outputs["Facing"], alpha_ramp.inputs[0])
    nt.links.new(alpha_ramp.outputs[0], mix.inputs[0])
    nt.links.new(transparent.outputs[0], mix.inputs[1])
    nt.links.new(emit.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else None
    return mat


def noise_displace(obj, strength, scale):
    tex = bpy.data.textures.new(obj.name + "_ruido", "CLOUDS")
    tex.noise_scale = scale
    mod = obj.modifiers.new("ruido", "DISPLACE")
    mod.texture = tex
    mod.strength = strength
    sub = obj.modifiers.new("suave", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 3
    obj.modifiers.move(len(obj.modifiers) - 1, 0)


# ---------------------------------------------------------------- piezas

def teardrop(obj, tail=1.9, taper=0.6):
    """Estira la mitad de atrás de una esfera en punta (llama que deja cola hacia la izquierda)."""
    for vertex in obj.data.vertices:
        if vertex.co.x < 0.0:
            u = -vertex.co.x / max(0.001, obj.dimensions.x * 0.5 / max(obj.scale.x, 0.001))
            factor = max(0.08, 1.0 - u * taper)
            vertex.co.y *= factor
            vertex.co.z *= factor
            vertex.co.x *= tail


def build_ember():
    camera(90.0, 2.2)
    # Bola de brasa: tres capas en forma de gota (roja por fuera, naranja, núcleo casi blanco) y cola hacia la
    # izquierda; el juego la gira hacia donde vuela.
    layers = [(0.46, "#ff5a26", "#a81f1a", 1.1, 0.0, 1.0, 0.06, (0.22, 0, -0.15)),
              (0.32, "#ff9a3b", "#ff5a26", 1.25, 0.5, 1.0, 0.04, (0.33, 0, 0.0)),
              (0.18, "#fffbe8", "#ffd27a", 1.6, 0.8, 1.0, 0.0, (0.44, 0, 0.15))]
    for index, (radius, center, edge, strength, edge_alpha, center_alpha, rough, location) in enumerate(layers):
        mat = mat_glow("llama_%d" % index, hexcol(center), hexcol(edge), strength, edge_alpha, center_alpha)
        obj = sphere("llama_%d" % index, location, radius, mat, segments=48)
        teardrop(obj, 2.1 - index * 0.35, 0.75)
        if rough > 0.0: noise_displace(obj, rough, 0.3)
    for index, (dx, dy, radius) in enumerate([(-0.62, 0.2, 0.045), (-0.85, -0.16, 0.035), (-1.02, 0.08, 0.03)]):
        sphere("chispa_%d" % index, (dx, dy, 0.1), radius, mat_emit("chispa_%d" % index, hexcol("#ff9a3b"), 1.4))


def build_skull():
    camera(18.0, 2.2, (0.05, 0, 0.05))
    default_lights(420.0)
    bone = mat_plain("hueso", hexcol("#ebe1cc"), 0.55)
    dark = mat_plain("cuenca", hexcol("#1a1020"), 0.9)
    soul = mat_emit("ojo", hexcol("#7dffb0"), 6.0)
    cranium = sphere("craneo", (0.12, 0, 0.18), 0.5, bone, (1.0, 0.92, 0.9))
    sphere("pomulos", (0.12, -0.1, -0.08), 0.36, bone, (1.05, 0.8, 0.6))
    jaw = box("mandibula", (0.12, -0.05, -0.36), (0.52, 0.42, 0.24), bone, bevel_width=0.08)
    for side in (-1, 1):
        socket = sphere("cuenca_%d" % side, (0.12 + side * 0.19, -0.4, 0.08), 0.15, dark, (1.0, 0.6, 1.1))
        sphere("ojo_%d" % side, (0.12 + side * 0.19, -0.47, 0.08), 0.065, soul)
    sphere("nariz", (0.12, -0.46, -0.12), 0.06, dark, (0.8, 0.5, 1.3))
    for tooth in range(5):
        box("diente_%d" % tooth, (0.12 + (tooth - 2) * 0.085, -0.28, -0.32), (0.065, 0.05, 0.11), bone, bevel_width=0.015)
    box("boca", (0.12, -0.26, -0.255), (0.46, 0.06, 0.035), dark, bevel_width=0.01)
    # Almas verdes que salen por detrás (a la izquierda).
    wisp = mat_glow("alma", hexcol("#7dffb0"), hexcol("#1f8f55"), 1.8, 0.0)
    tube("alma_a", [(-0.3, 0.1, 0.35), (-0.7, 0.15, 0.55), (-1.0, 0.1, 0.45)], 0.09, wisp)
    tube("alma_b", [(-0.3, 0.1, 0.0), (-0.75, 0.2, 0.08), (-1.05, 0.1, -0.08)], 0.08, wisp)
    tube("alma_c", [(-0.25, 0.1, -0.3), (-0.6, 0.2, -0.4), (-0.85, 0.1, -0.55)], 0.06, wisp)


def build_wrench():
    camera(90.0, 2.05)
    default_lights(520.0)
    steel = mat_plain("acero", hexcol("#b9c3d3"), 0.28, 0.9)
    grip = mat_plain("puno", hexcol("#5a3a6e"), 0.6)
    box("mango", (-0.25, 0, 0), (1.2, 0.26, 0.12), steel, bevel_width=0.05)
    box("puno", (-0.6, 0, 0), (0.5, 0.32, 0.16), grip, bevel_width=0.07)
    head = cylinder("cabeza", (0.52, 0, 0), 0.32, 0.12, steel, vertices=48)
    cutter_a = box("hueco", (0.66, 0, 0), (0.42, 0.2, 0.4), steel)
    boolean_cut(head, cutter_a)
    ring = cylinder("ojo_llave", (-0.92, 0, 0), 0.17, 0.1, steel, vertices=40)
    cutter_b = cylinder("hueco_ojo", (-0.92, 0, 0), 0.08, 0.4, steel, vertices=24)
    boolean_cut(ring, cutter_b)


def build_bomb():
    camera(35.0, 2.2, (0, 0, 0.05))
    default_lights(480.0)
    body = mat_plain("bomba", hexcol("#2c2340"), 0.25, 0.1, 0.6)
    metal = mat_plain("tapon", hexcol("#8f97a8"), 0.35, 0.8)
    rope = mat_plain("mecha", hexcol("#6b4a2e"), 0.9)
    sphere("cuerpo", (0, 0, 0), 0.55, body)
    cylinder("tapon", (0.24, 0, 0.5), 0.15, 0.16, metal, rotation=(0, math.radians(28), 0))
    tube("mecha", [(0.3, 0, 0.58), (0.42, 0, 0.75), (0.6, 0, 0.8)], 0.035, rope, taper=False)
    sphere("chispa", (0.63, 0, 0.82), 0.07, mat_emit("chispa", hexcol("#fff2b0"), 14.0))
    for index in range(6):
        angle = index * math.tau / 6
        sphere("chispita_%d" % index, (0.63 + math.cos(angle) * 0.13, math.sin(angle) * 0.05, 0.82 + math.sin(angle) * 0.13), 0.025, mat_emit("chispita_%d" % index, hexcol("#ffb03b"), 10.0))


def build_mine(armed):
    camera(55.0, 2.1, (0, 0, 0.05))
    default_lights(460.0)
    shell = mat_plain("carcasa", hexcol("#3b3550"), 0.4, 0.6)
    rim = mat_plain("borde", hexcol("#8f97a8"), 0.3, 0.85)
    cylinder("base", (0, 0, 0), 0.6, 0.18, shell, vertices=48)
    torus("aro", (0, 0, 0.09), 0.55, 0.05, rim)
    for index in range(8):
        angle = index * math.tau / 8
        cylinder("pincho_%d" % index, (math.cos(angle) * 0.42, math.sin(angle) * 0.42, 0.14), 0.05, 0.12, rim, vertices=16)
    sphere("cupula", (0, 0, 0.1), 0.24, shell, (1, 1, 0.7))
    light_color = hexcol("#ff3b3b") if armed else hexcol("#7a2a33")
    sphere("luz", (0, 0, 0.26), 0.11, mat_emit("luz", light_color, 12.0 if armed else 1.5))
    if armed:
        glow = mat_glow("halo", hexcol("#ff8a8a"), hexcol("#ff3b3b"), 3.0, 0.0)
        sphere("halo", (0, 0, 0.26), 0.2, glow)


BUILDERS = {
    "ember": build_ember,
    "skull": build_skull,
    "wrench": build_wrench,
    "bomb": build_bomb,
    "mine": lambda: build_mine(False),
    "mine_armed": lambda: build_mine(True),
}


def render_one(kind, samples, folder):
    scene = reset_scene(samples)
    BUILDERS[kind]()
    path = os.path.join(folder, kind + ".png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=os.path.join(os.path.dirname(__file__), "..", "..", "assets", "items", "proyectiles.png"))
    parser.add_argument("--samples", type=int, default=64)
    parser.add_argument("--only", default="")
    args = parser.parse_args(argv)
    folder = tempfile.mkdtemp(prefix="proyectiles3d_")
    kinds = [k for k in ORDER if not args.only or k in args.only.split(",")]
    paths = {kind: render_one(kind, args.samples, folder) for kind in kinds}
    from PIL import Image
    sheet = Image.new("RGBA", (FRAME * len(ORDER), FRAME), (0, 0, 0, 0))
    if os.path.exists(args.out) and args.only:
        old = Image.open(args.out).convert("RGBA")
        if old.size == sheet.size: sheet = old
    for index, kind in enumerate(ORDER):
        if kind not in paths: continue
        frame = Image.open(paths[kind]).convert("RGBA").resize((FRAME, FRAME), Image.LANCZOS)
        sheet.paste(frame, (index * FRAME, 0))
    sheet.save(args.out)
    print("hecho", args.out)


if __name__ == "__main__":
    main()
