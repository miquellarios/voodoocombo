"""Fase 20 ("mezcla"): los muñecos 3D de personajes3d.py renderizados POR PIEZAS para animarlos en código.

Miquel no acababa de ver el movimiento con hojas de fotogramas vistas desde arriba. Aquí cada muñeco se
renderiza en su pose de reposo, de 3/4 (como en los menús), pero pieza a pieza: pierna de atrás, pierna de
delante, cuerpo, cabeza, brazo de atrás y brazo de delante. El juego las monta como un títere y las mueve con
rotaciones alrededor de cadera, hombro y cuello (core/puppet.gd): pasos, balanceo de brazos, inclinación,
golpe, lanzar, morir y bailar, a cualquier velocidad y sin saltos entre fotogramas.

Saca, para cada personaje y color, assets/characters/piezas/<personaje>_<color>.png (las piezas recortadas
en fila) y un único assets/characters/piezas/piezas.json con, por pieza: rectángulo en la hoja, posición de la
esquina en el lienzo, pivote y orden de dibujo; y por personaje: el punto de los pies y la altura de la cabeza.

Uso:
    /opt/bpyenv/bin/python tools/arte/personajes_piezas.py [--only mago] [--colors coral] [--samples 32]
"""
import argparse
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from mathutils import Euler, Vector  # noqa: E402

import personajes3d as p3  # noqa: E402

CANVAS = 320            # lienzo de cada pieza (px finales); se renderiza al doble y se reduce
SUPERSAMPLE = 2
ELEVATION = 24.0        # un poco más alto que los menús (18°): la arena se ve desde arriba
ORTHO = 2.75
YAW = -62.0
PARTS = ["leg_back", "leg_front", "arm_back", "body", "head", "arm_front"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters", "piezas")


def subtree(obj):
    result = [obj]
    for child in obj.children:
        result.extend(subtree(child))
    return result


def neutral_pose(doll):
    doll.root.location = (0, 0, 0)
    doll.root.rotation_euler = Euler((0, 0, math.radians(YAW)))
    k = doll.size
    doll.root.scale = (k, k, k)
    for pivot in (doll.body, doll.head, doll.leg_l, doll.leg_r):
        pivot.rotation_euler = Euler((0, 0, 0))
    # Brazos algo separados del cuerpo para que al girarlos no se metan dentro.
    doll.arm_l.rotation_euler = Euler((math.radians(-14), 0, 0))
    doll.arm_r.rotation_euler = Euler((math.radians(14), 0, 0))
    bpy.context.view_layer.update()


def project(scene, point):
    co = world_to_camera_view(scene, scene.camera, Vector(point))
    return (co.x * CANVAS, (1.0 - co.y) * CANVAS, co.z)


def part_groups(doll):
    """Mallas de cada pieza (sin las de las piezas hijas)."""
    head = set(subtree(doll.head))
    arm_l = set(subtree(doll.arm_l))
    arm_r = set(subtree(doll.arm_r))
    leg_l = set(subtree(doll.leg_l))
    leg_r = set(subtree(doll.leg_r))
    body = set(subtree(doll.body)) - head - arm_l - arm_r
    # Lo que cuelga de la raíz (las almas del nigromante) va con el cuerpo.
    for child in doll.root.children:
        if child not in (doll.body, doll.leg_l, doll.leg_r):
            body |= set(subtree(child))
    meshes = lambda group: [o for o in group if o.type == "MESH"]  # noqa: E731
    return {"head": meshes(head), "arm_l": meshes(arm_l), "arm_r": meshes(arm_r), "leg_l": meshes(leg_l), "leg_r": meshes(leg_r), "body": meshes(body)}


def render_part(scene, objects, all_meshes, path):
    visible = set(objects)
    for obj in all_meshes:
        obj.hide_render = obj not in visible
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def crop(path):
    from PIL import Image
    image = Image.open(path).convert("RGBA").resize((CANVAS, CANVAS), Image.LANCZOS)
    box = image.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox()
    if box is None:
        return image.crop((0, 0, 1, 1)), (0, 0)
    pad = 2
    box = (max(0, box[0] - pad), max(0, box[1] - pad), min(CANVAS, box[2] + pad), min(CANVAS, box[3] + pad))
    return image.crop(box), (box[0], box[1])


def outline(image, width=2):
    from PIL import Image, ImageChops, ImageFilter
    alpha = image.getchannel("A")
    grown = alpha.filter(ImageFilter.MaxFilter(width * 2 + 1))
    ring = ImageChops.subtract(grown, alpha).point(lambda v: int(v * 0.8))
    line = Image.new("RGBA", image.size, (11, 7, 16, 0))
    line.putalpha(ring)
    base = Image.new("RGBA", image.size, (0, 0, 0, 0))
    base.alpha_composite(line)
    base.alpha_composite(image)
    return base


def render_character(character, color_key, tmp_dir, samples):
    from PIL import Image
    p3.SAMPLES = samples
    scene = p3.reset_scene()
    scene.render.resolution_x = CANVAS * SUPERSAMPLE
    scene.render.resolution_y = CANVAS * SUPERSAMPLE
    p3.setup_studio()
    p3.setup_camera(scene, ortho=ORTHO, target_z=1.0, elevation=ELEVATION)
    doll = p3.BUILDERS[character](p3.COLORS[color_key])
    neutral_pose(doll)
    groups = part_groups(doll)
    all_meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    # Qué brazo y qué pierna quedan delante (más cerca de la cámara).
    depth = lambda pivot: project(scene, pivot.matrix_world.translation)[2]  # noqa: E731
    arm_front, arm_back = ("arm_l", "arm_r") if depth(doll.arm_l) < depth(doll.arm_r) else ("arm_r", "arm_l")
    leg_front, leg_back = ("leg_l", "leg_r") if depth(doll.leg_l) < depth(doll.leg_r) else ("leg_r", "leg_l")
    names = {"leg_back": leg_back, "leg_front": leg_front, "arm_back": arm_back, "body": "body", "head": "head", "arm_front": arm_front}
    pivots = {
        "leg_back": getattr(doll, leg_back), "leg_front": getattr(doll, leg_front),
        "arm_back": getattr(doll, arm_back), "arm_front": getattr(doll, arm_front),
        "body": doll.root, "head": doll.head,
    }
    images = {}
    info = {}
    for part in PARTS:
        path = os.path.join(tmp_dir, f"{character}_{color_key}_{part}.png")
        render_part(scene, groups[names[part]], all_meshes, path)
        image, corner = crop(path)
        images[part] = outline(image)
        px, py, _ = project(scene, pivots[part].matrix_world.translation)
        info[part] = {"corner": [corner[0], corner[1]], "size": [image.width, image.height], "pivot": [round(px, 1), round(py, 1)]}
    # Hoja: piezas en fila.
    width = sum(images[p].width for p in PARTS) + 2 * len(PARTS)
    height = max(images[p].height for p in PARTS)
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = 0
    for part in PARTS:
        sheet.alpha_composite(images[part], (x, 0))
        info[part]["region"] = [x, 0, images[part].width, images[part].height]
        x += images[part].width + 2
    sheet.save(os.path.join(OUT, f"{character}_{color_key}.png"))
    feet = project(scene, doll.root.matrix_world.translation)
    head_top = project(scene, doll.root.matrix_world @ Vector((0, 0, doll.head_top * 0.5)))
    return {"parts": info, "feet": [round(feet[0], 1), round(feet[1], 1)], "head_top": round(head_top[1], 1)}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", default="")
    parser.add_argument("--colors", default="")
    parser.add_argument("--samples", type=int, default=32)
    args = parser.parse_args(argv)
    os.makedirs(OUT, exist_ok=True)
    tmp_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "tmp_piezas")
    os.makedirs(tmp_dir, exist_ok=True)
    meta_path = os.path.join(OUT, "piezas.json")
    meta = json.load(open(meta_path)) if os.path.exists(meta_path) else {}
    meta["canvas"] = CANVAS
    meta["order"] = PARTS
    meta.setdefault("characters", {})
    characters = [c for c in p3.CHARACTERS if not args.only or c in args.only.split(",")]
    colors = [c for c in p3.COLORS if not args.colors or c in args.colors.split(",")]
    for character in characters:
        for color_key in colors:
            result = render_character(character, color_key, tmp_dir, args.samples)
            # La geometría (pivotes, recortes) puede variar un píxel entre colores; se guarda por color.
            meta["characters"].setdefault(character, {})[color_key] = result
            json.dump(meta, open(meta_path, "w"), indent=1)
            print("hecho", character, color_key)


if __name__ == "__main__":
    main()
