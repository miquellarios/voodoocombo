"""Muñecos vudú vistos desde arriba (fase 18), con Blender por código.

Usa los mismos muñecos que personajes3d.py (mismas piezas y materiales), pero:
- cámara alta (55°), como la arena, que se ve desde arriba;
- tres direcciones: abajo (mirando a la cámara), lado (derecha; la izquierda es el espejo) y arriba;
- más fotogramas para que se muevan suave: reposo 8, andar 12, dash 4, golpe 4, victoria 8.

Hoja de cada muñeco y color (224×256 por fotograma), filas en este orden:
  reposo abajo/lado/arriba, andar abajo/lado/arriba, dash abajo/lado/arriba,
  golpe abajo/lado/arriba, victoria (mirando a la cámara).

Cada muñeco se renderiza una vez con la tela neutra (hoja _base) y una máscara de la tela (_mask);
los 4 colores salen después multiplicando en luz lineal (recolor), cuatro veces más rápido que renderizar cada color.

Uso:
  /opt/bpyenv/bin/python tools/arte/personajes3d_cenital.py --sheets tools/arte/out/cenital --samples 20
  (--only mago,trol para repetir algunos; --skip-existing para seguir donde se quedó; --test para una prueba)
"""
import argparse
import math
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import personajes3d as P  # noqa: E402
import bpy  # noqa: E402
from mathutils import Euler  # noqa: E402

FRAME_W, FRAME_H = P.FRAME_W, P.FRAME_H
ELEVATION = 38.0  # (fase 18: a 55° el sombrero del mago le tapaba la cara; a 38° se ve desde arriba y se le ve la cara)
ORTHO = 2.9
TARGET_Z = 0.62
# Hacia dónde mira el muñeco (giro en Z). Su cara está en +X; la cámara mira desde -Y.
DIRECTIONS = [("down", -90.0), ("side", 0.0), ("up", 90.0)]
ANIMATIONS = [  # nombre, fotogramas, fps, bucle, con direcciones
    ("idle", 8, 8, True, True),
    ("walk", 12, 16, True, True),
    ("dash", 4, 16, True, True),
    ("hurt", 4, 12, False, True),
    ("win", 8, 10, True, False),
    # Fase 19: lanzar una habilidad (prepara, golpea y vuelve) y caer al morir.
    ("cast", 6, 18, False, True),
    ("death", 8, 12, False, False),
]


def rows():
    """Lista de filas (animación, dirección) en el orden de la hoja."""
    out = []
    for name, frames, fps, loop, directional in ANIMATIONS:
        for direction, _yaw in (DIRECTIONS if directional else [("down", -90.0)]):
            out.append((name, direction, frames, fps, loop))
    return out


def pose(d, anim, frame, frames, yaw):
    """Poses pensadas para verse desde arriba: el cuerpo se inclina hacia donde va y las piernas
    y los brazos se cruzan al andar. Los bucles cierran (el fotograma 0 sigue al último)."""
    t = frame / frames
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    d.root.location = (0, 0, 0)
    d.root.rotation_euler = Euler((0, 0, math.radians(yaw)))
    d.root.scale = (1, 1, 1)
    d.body.rotation_euler = Euler((0, 0, 0))
    d.head.rotation_euler = Euler((0, 0, 0))
    for p in (d.arm_l, d.arm_r, d.leg_l, d.leg_r):
        p.rotation_euler = Euler((0, 0, 0))
    d.arm_l.rotation_euler = Euler((math.radians(-22), 0, 0))
    d.arm_r.rotation_euler = Euler((math.radians(22), 0, 0))
    if anim == "idle":
        # Respira: sube y baja un poco, la cabeza se balancea y los brazos se mecen.
        breathe = 0.5 - 0.5 * c
        d.root.scale = (1.0 + 0.02 * breathe, 1.0 + 0.02 * breathe, 1.0 - 0.03 * breathe)
        d.head.rotation_euler = Euler((math.radians(4 * s), 0, math.radians(5 * math.sin(t * math.tau + 1.0))))
        d.arm_l.rotation_euler = Euler((math.radians(-22 - 6 * breathe), math.radians(4 * s), 0))
        d.arm_r.rotation_euler = Euler((math.radians(22 + 6 * breathe), math.radians(-4 * s), 0))
    elif anim == "walk":
        # Dos pasos por ciclo: un saltito en cada paso, piernas y brazos opuestos, cuerpo hacia delante.
        step = math.sin(t * math.tau)
        hop = abs(math.sin(t * math.tau))
        d.root.location = (0, 0, 0.1 * hop)
        d.root.scale = (1.0 + 0.03 * (1 - hop), 1.0 + 0.03 * (1 - hop), 1.0 - 0.06 * (1 - hop))
        d.body.rotation_euler = Euler((math.radians(5 * step), math.radians(10), math.radians(6 * step)))
        d.head.rotation_euler = Euler((math.radians(-3 * step), math.radians(-4), 0))
        d.leg_l.rotation_euler = Euler((0, math.radians(38 * step), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(-38 * step), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-16), math.radians(-34 * step), 0))
        d.arm_r.rotation_euler = Euler((math.radians(16), math.radians(34 * step), 0))
    elif anim == "dash":
        d.root.location = (0, 0, 0.06 + 0.02 * s)
        d.root.scale = (1.14, 0.96, 0.88)
        d.body.rotation_euler = Euler((0, math.radians(28 + 3 * s), 0))
        d.head.rotation_euler = Euler((0, math.radians(-12), 0))
        d.leg_l.rotation_euler = Euler((0, math.radians(-55), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(-35), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-35), math.radians(-75), 0))
        d.arm_r.rotation_euler = Euler((math.radians(35), math.radians(-75), 0))
    elif anim == "hurt":
        k = 1.0 - frame / max(1, frames - 1) * 0.6
        d.root.scale = (0.92, 1.06, 1.0 - 0.14 * k)
        d.body.rotation_euler = Euler((math.radians(10 * k), math.radians(-20 * k), 0))
        d.head.rotation_euler = Euler((math.radians(-16 * k), math.radians(-12 * k), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-75), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(75), 0, 0))
    elif anim == "win":
        jump = max(0.0, math.sin(t * math.tau))
        d.root.location = (0, 0, d.win_jump * 0.8 * jump)
        d.root.scale = (1.0, 1.0, 1.0 + 0.05 * jump - 0.06 * (1 - jump))
        d.root.rotation_euler = Euler((0, 0, math.radians(yaw + 14 * s)))
        d.arm_l.rotation_euler = Euler((math.radians(-150 - 15 * c), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(150 + 15 * c), 0, 0))
        d.head.rotation_euler = Euler((math.radians(-8), 0, 0))
    elif anim == "cast":
        # 0-0,3 prepara (brazo atrás), 0,3-0,5 golpe (brazo y cuerpo adelante), luego vuelve.
        u = frame / max(1, frames - 1)
        if u < 0.3:
            k = u / 0.3
            arm, lean, squash = 75 * k, -10 * k, 0.04 * k
        elif u < 0.5:
            k = (u - 0.3) / 0.2
            arm, lean, squash = 75 - 180 * k, -10 + 34 * k, 0.04 - 0.1 * k
        else:
            k = (u - 0.5) / 0.5
            arm, lean, squash = -105 * (1 - k), 24 * (1 - k), -0.06 * (1 - k)
        d.root.scale = (1.0 - squash * 0.5, 1.0 - squash * 0.5, 1.0 + squash)
        d.body.rotation_euler = Euler((0, math.radians(lean), math.radians(-0.25 * lean)))
        d.head.rotation_euler = Euler((0, math.radians(-0.4 * lean), 0))
        d.arm_r.rotation_euler = Euler((math.radians(30), math.radians(arm), 0))
        d.arm_l.rotation_euler = Euler((math.radians(-30), math.radians(-0.3 * arm), 0))
        d.leg_l.rotation_euler = Euler((0, math.radians(-0.25 * lean), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(0.4 * lean), 0))
    elif anim == "death":
        # Da un respingo, cae de espaldas, rebota un poco contra el suelo y se queda tendido.
        u = frame / max(1, frames - 1)
        fall = min(1.0, u / 0.6)
        fall = fall * fall * (3 - 2 * fall)
        bounce = math.sin(max(0.0, (u - 0.6) / 0.4) * math.pi) * 0.08 if u > 0.6 else 0.0
        d.root.rotation_euler = Euler((0, math.radians(-86 * fall + 8 * bounce * 10), math.radians(yaw)))
        d.root.location = (0, 0, 0.12 * math.sin(min(1.0, u / 0.25) * math.pi) * (1 - fall) + bounce)
        d.root.scale = (1.0, 1.0, 1.0 - 0.08 * fall)
        d.arm_l.rotation_euler = Euler((math.radians(-60 - 70 * fall), 0, 0))
        d.arm_r.rotation_euler = Euler((math.radians(60 + 70 * fall), 0, 0))
        d.head.rotation_euler = Euler((0, math.radians(-15 * fall), 0))
        d.leg_l.rotation_euler = Euler((0, math.radians(25 * fall), 0))
        d.leg_r.rotation_euler = Euler((0, math.radians(-10 * fall), 0))
    k = d.size
    if k != 1.0:
        sx, sy, sz = d.root.scale
        d.root.scale = (sx * k, sy * k, sz * k)


def build(character, color_key):
    scene = P.reset_scene()
    P.setup_studio()
    P.setup_camera(scene, ortho=ORTHO, target_z=TARGET_Z, elevation=ELEVATION)
    return scene, P.BUILDERS[character](P.COLORS[color_key])


def render_sheet(character, color_key, out_dir, tmp_dir):
    from PIL import Image
    scene, doll = build(character, color_key)
    layout = rows()
    columns = max(r[2] for r in layout)
    sheet = Image.new("RGBA", (FRAME_W * columns, FRAME_H * len(layout)), (0, 0, 0, 0))
    yaws = dict(DIRECTIONS)
    for row, (anim, direction, frames, _fps, _loop) in enumerate(layout):
        for frame in range(frames):
            pose(doll, anim, frame, frames, yaws[direction])
            bpy.context.view_layer.update()
            path = os.path.join(tmp_dir, f"{character}_{color_key}_{anim}_{direction}_{frame}.png")
            P.render_to(path)
            P.downscale(path, (FRAME_W, FRAME_H))
            sheet.alpha_composite(Image.open(path), (frame * FRAME_W, row * FRAME_H))
        print(f"  {character} {color_key}: {anim} {direction}", flush=True)
    sheet.save(os.path.join(out_dir, f"{character}_{color_key}.png"))


# Colores: cada muñeco se renderiza UNA vez con la tela neutra, más una máscara de la tela; los 4 colores
# se sacan después multiplicando (en luz lineal), que es lo que haría el render. Cuatro veces más rápido.
NEUTRAL = (0.6, 0.6, 0.6)
FULL_MATERIALS = {"tunica", "piel", "ropa", "ribete"}  # llevan el color del jugador
DARK_MATERIALS = {"capucha"}                           # llevan el color oscurecido (nigromante)


def _emission(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    em.inputs["Strength"].default_value = 1.0
    mat.node_tree.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def _to_mask_materials():
    red, green, black = _emission("m_rojo", (1, 0, 0)), _emission("m_verde", (0, 1, 0)), _emission("m_negro", (0, 0, 0))
    for obj in bpy.data.objects:
        if not hasattr(obj, "material_slots"):
            continue
        for slot in obj.material_slots:
            base = slot.material.name.split(".")[0] if slot.material else ""
            slot.material = red if base in FULL_MATERIALS else (green if base in DARK_MATERIALS else black)
    scene = bpy.context.scene
    scene.cycles.samples = 1
    scene.cycles.use_denoising = False


def render_base_and_mask(character, out_dir, tmp_dir):
    from PIL import Image
    scene, doll = build_neutral(character)
    layout = rows()
    columns = max(r[2] for r in layout)
    yaws = dict(DIRECTIONS)
    for kind in ("base", "mask"):
        if kind == "mask":
            _to_mask_materials()
        sheet = Image.new("RGBA", (FRAME_W * columns, FRAME_H * len(layout)), (0, 0, 0, 0))
        for row, (anim, direction, frames, _fps, _loop) in enumerate(layout):
            for frame in range(frames):
                pose(doll, anim, frame, frames, yaws[direction])
                bpy.context.view_layer.update()
                path = os.path.join(tmp_dir, f"{character}_{kind}_{anim}_{direction}_{frame}.png")
                P.render_to(path)
                P.downscale(path, (FRAME_W, FRAME_H))
                sheet.alpha_composite(Image.open(path), (frame * FRAME_W, row * FRAME_H))
            print(f"  {character} {kind}: {anim} {direction}", flush=True)
        sheet.save(os.path.join(out_dir, f"{character}_{kind}.png"))


def append_rows(character, out_dir, tmp_dir, anims):
    """Fase 19: renderiza solo algunas animaciones nuevas y las pega debajo de las hojas _base y _mask que
    ya existen (así no hay que volver a renderizar las 13 filas de antes)."""
    from PIL import Image
    scene, doll = build_neutral(character)
    layout = rows()
    yaws = dict(DIRECTIONS)
    targets = [(i, r) for i, r in enumerate(layout) if r[0] in anims]
    columns = max(r[2] for r in layout)
    for kind in ("base", "mask"):
        if kind == "mask":
            _to_mask_materials()
        path_sheet = os.path.join(out_dir, f"{character}_{kind}.png")
        old_sheet = Image.open(path_sheet).convert("RGBA")
        sheet = Image.new("RGBA", (max(old_sheet.width, FRAME_W * columns), FRAME_H * len(layout)), (0, 0, 0, 0))
        sheet.alpha_composite(old_sheet.crop((0, 0, old_sheet.width, min(old_sheet.height, FRAME_H * len(layout)))), (0, 0))
        for row, (anim, direction, frames, _fps, _loop) in targets:
            sheet.paste((0, 0, 0, 0), (0, row * FRAME_H, sheet.width, (row + 1) * FRAME_H))
            for frame in range(frames):
                pose(doll, anim, frame, frames, yaws[direction])
                bpy.context.view_layer.update()
                path = os.path.join(tmp_dir, f"{character}_{kind}_{anim}_{direction}_{frame}.png")
                P.render_to(path)
                P.downscale(path, (FRAME_W, FRAME_H))
                sheet.alpha_composite(Image.open(path), (frame * FRAME_W, row * FRAME_H))
            print(f"  {character} {kind}: {anim} {direction}", flush=True)
        sheet.save(path_sheet)


def build_neutral(character):
    scene = P.reset_scene()
    P.setup_studio()
    P.setup_camera(scene, ortho=ORTHO, target_z=TARGET_Z, elevation=ELEVATION)
    return scene, P.BUILDERS[character](NEUTRAL)


def _lin(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def recolor(out_dir):
    """De {personaje}_base.png + {personaje}_mask.png saca {personaje}_{color}.png para los 4 colores."""
    import numpy as np
    from PIL import Image
    for character in P.BUILDERS:
        base_path = os.path.join(out_dir, f"{character}_base.png")
        mask_path = os.path.join(out_dir, f"{character}_mask.png")
        if not (os.path.exists(base_path) and os.path.exists(mask_path)):
            continue
        base = np.asarray(Image.open(base_path).convert("RGBA")).astype(np.float32) / 255.0
        mask = np.asarray(Image.open(mask_path).convert("RGBA")).astype(np.float32) / 255.0
        rgb = base[..., :3]
        lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
        full_w = mask[..., 0:1] * mask[..., 3:4]
        dark_w = mask[..., 1:2] * mask[..., 3:4]
        for color_key, color in P.COLORS.items():
            full_ratio = np.array([_lin(c) / _lin(n) for c, n in zip(color, NEUTRAL)], dtype=np.float32)
            dark = [0.22 * c + 0.06 for c in color]
            dark_n = [0.22 * n + 0.06 for n in NEUTRAL]
            dark_ratio = np.array([_lin(c) / _lin(n) for c, n in zip(dark, dark_n)], dtype=np.float32)
            out_lin = lin * (1.0 - full_w - dark_w) + lin * full_ratio * full_w + lin * dark_ratio * dark_w
            out_lin = np.clip(out_lin, 0.0, 1.0)
            out_rgb = np.where(out_lin <= 0.0031308, out_lin * 12.92, 1.055 * np.power(out_lin, 1 / 2.4) - 0.055)
            out = np.concatenate([out_rgb, base[..., 3:4]], axis=-1)
            Image.fromarray((np.clip(out, 0, 1) * 255.0 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(out_dir, f"{character}_{color_key}.png"))
        print(f"  {character}: 4 colores", flush=True)


def test(out_dir, tmp_dir):
    """Un fotograma por dirección y animación de dos muñecos, para ajustar el encuadre."""
    from PIL import Image
    tiles = []
    for character, color_key in (("mago", "coral"), ("trol", "azul"), ("gnomo", "lima"), ("nigro", "hueso")):
        scene, doll = build(character, color_key)
        for anim, frame, frames in (("idle", 0, 8), ("walk", 3, 12)):
            for direction, yaw in DIRECTIONS:
                pose(doll, anim, frame, frames, yaw)
                bpy.context.view_layer.update()
                path = os.path.join(tmp_dir, f"t_{character}_{anim}_{direction}.png")
                P.render_to(path)
                P.downscale(path, (FRAME_W, FRAME_H))
                tiles.append(Image.open(path))
    sheet = Image.new("RGBA", (FRAME_W * 6, FRAME_H * 4), (38, 32, 44, 255))
    for index, tile in enumerate(tiles):
        sheet.alpha_composite(tile, ((index % 6) * FRAME_W, (index // 6) * FRAME_H))
    sheet.save(os.path.join(out_dir, "prueba_cenital.png"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sheets", default="tools/arte/out/cenital")
    parser.add_argument("--only", default="")
    parser.add_argument("--samples", type=int, default=24)
    parser.add_argument("--skip-existing", action="store_true")
    parser.add_argument("--test", action="store_true")
    parser.add_argument("--recolor", action="store_true", help="solo saca los 4 colores de las hojas base y máscara")
    parser.add_argument("--append", default="", help="solo estas animaciones (p. ej. cast,death), pegadas a las hojas que ya hay")
    parser.add_argument("--elevation", type=float, default=None, help="grados de la cámara sobre el suelo")
    parser.add_argument("--ortho", type=float, default=None)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    P.SAMPLES = args.samples
    if args.elevation is not None: globals()["ELEVATION"] = args.elevation
    if args.ortho is not None: globals()["ORTHO"] = args.ortho
    os.makedirs(args.sheets, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp_dir:
        if args.test:
            test(args.sheets, tmp_dir)
            return
        if args.append:
            for character in [c for c in P.BUILDERS if not args.only or c in args.only.split(",")]:
                append_rows(character, args.sheets, tmp_dir, args.append.split(","))
            recolor(args.sheets)
            return
        if not args.recolor:
            characters = [c for c in P.BUILDERS if not args.only or c in args.only.split(",")]
            for character in characters:
                done = os.path.join(args.sheets, f"{character}_mask.png")
                if args.skip_existing and os.path.exists(done):
                    continue
                render_base_and_mask(character, args.sheets, tmp_dir)
        recolor(args.sheets)


if __name__ == "__main__":
    main()
