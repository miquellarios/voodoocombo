"""Fase 22: los muñecos vudú de las primeras versiones (heroes.py, los de sprites3.py), POR PIEZAS para el títere.

Joel prefería los personajes de las primeras versiones y Miquel valora sobre todo que se muevan bien. Aquí se
dibujan con el mismo código que entonces (heroes.py: tela con trama, costuras, ojos de botón, alfileres), pero
pieza a pieza, para que core/puppet.gd los anime en código (sin los saltos de las hojas de 6-8 fotogramas):

    head_back · leg_back · leg_front · arm_back · arm_front · body · head

Son muñecos de frente: los brazos van detrás del cuerpo y lo que cuelga detrás de la cabeza (orejas y rastas del
trol, capucha del nigromante) va en head_back, que se mueve con la cabeza. El bastón del mago va en su mano.

Mismo formato que personajes2d.py (lienzo de 320 px, pies en 160,284, head_blink para parpadear) más dos claves en
piezas.json: "order" (orden de dibujo) y "view": "front" (core/puppet.gd anda de frente: piernas que suben y
cuerpo que se balancea, en vez de piernas que giran de lado).

Uso:
    python3 tools/arte/personajes_vudu.py                    # escribe assets/characters/piezas2d/
    python3 tools/arte/personajes_vudu.py --out out/piezas_orig
    python3 tools/arte/personajes_vudu.py --sheet /tmp/vudu.png
    python3 tools/arte/personajes_vudu.py --portraits        # retratos del marcador y de la votación
"""
import argparse
import json
import math
import os
import sys

import cairo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gfx import ellipse, rrect, shade, wa, fill_stroke, hexc  # noqa: E402
from chars import OUT2, THREAD, BONE, TWINE, blob, bez, stitched, fabric_fill  # noqa: E402
import heroes as H  # noqa: E402

CANVAS = 320
SCALE = 2
FEET = (160.0, 284.0)
R = 75.0
CX, CY = FEET[0], FEET[1] - 1.03 * R
ORDER = ["body_back", "head_back", "leg_back", "leg_front", "arm_back", "arm_front", "body", "head"]
COLORS = {"coral": H.PCOL3[0], "azul": H.PCOL3[1], "lima": H.PCOL3[2], "hueso": H.PCOL3[3]}
CHARACTERS = ["mago", "trol", "gnomo", "nigro", "bruja", "pirata", "calabaza", "rata", "caballero", "seta", "vampiro", "diablo"]
PID = {kind: index for index, kind in enumerate(CHARACTERS)}
# Fase 23: los 8 nuevos son los de la propuesta de modular.py (mismo muñeco vudú, piezas mezclables).
import modular as M  # noqa: E402
NEW_CFG = {
    "bruja": M.NUEVOS[0][2], "pirata": M.NUEVOS[1][2], "calabaza": M.NUEVOS[2][2], "rata": M.NUEVOS[3][2],
    "caballero": M.NUEVOS[4][2], "seta": M.NUEVOS[5][2], "vampiro": M.NUEVOS[6][2], "diablo": M.NUEVOS[7][2],
}
LOOK = (0.3, 0.25)
OUT = os.path.join(HERE, "..", "..", "assets", "characters", "piezas2d")

LEGS = [(-0.3, 0.84), (0.3, 0.84)]
ARMS = [(-0.66, 0.36, 0.55), (0.66, 0.36, -0.55)]
PIVOTS = {
    "leg_back": (-0.3, 0.66), "leg_front": (0.3, 0.66),
    "arm_back": (-0.5, 0.14), "arm_front": (0.5, 0.14),
    "head": (0.0, 0.1), "head_back": (0.0, 0.1), "body_back": (0.0, 0.84),
}


def _r(kind):
    # El gnomo es algo más pequeño, como en draw_hero.
    return R * (0.9 if kind == "gnomo" else 1.0)


def _y0(kind):
    # draw_hero baja al gnomo para que apoye los pies igual que los demás.
    return (R - _r(kind)) * 0.9


def draw_part(ctx, part, kind, col, blink=False):
    """Una pieza del muñeco, con el mismo dibujo que heroes.hero_body (sin animar: t=0)."""
    if kind in NEW_CFG:
        return draw_new_part(ctx, part, kind, col, blink)
    r = _r(kind)
    pid = PID[kind]
    ow = r * 0.14
    t = 0.0
    ctx.save()
    ctx.translate(CX, CY + _y0(kind))

    def outline(path_fn):
        path_fn(); ctx.set_source_rgba(*OUT2); ctx.set_line_width(ow * 2); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()

    def leg(i):
        def f():
            ctx.new_path(); ellipse(ctx, LEGS[i][0] * r, LEGS[i][1] * r, r * 0.2, r * 0.19)
        return f

    def arm(i):
        def f():
            ctx.new_path(); ctx.save(); ctx.translate(ARMS[i][0] * r, ARMS[i][1] * r); ctx.rotate(ARMS[i][2])
            ellipse(ctx, 0, 0, r * 0.17, r * 0.29); ctx.restore()
        return f

    def body():
        ctx.new_path(); blob(ctx, 0, r * 0.4, r * 0.62, r * 0.5, 10 + pid, 0.04)

    def head():
        ctx.new_path(); blob(ctx, 0, -r * 0.42, r * 0.84, r * 0.75, 20 + pid, 0.05)

    if part in ("leg_back", "leg_front"):
        i = 0 if part == "leg_back" else 1
        outline(leg(i))
        fabric_fill(ctx, leg(i), shade(col, -0.32), r * 0.3, cx=LEGS[i][0] * r, cy=LEGS[i][1] * r)
    elif part in ("arm_back", "arm_front"):
        i = 0 if part == "arm_back" else 1
        if kind == "mago" and part == "arm_front":
            H.back_parts(ctx, kind, r, t, col)   # el bastón, en la mano de delante
        outline(arm(i))
        fabric_fill(ctx, arm(i), shade(col, -0.15), r * 0.35, cx=ARMS[i][0] * r, cy=ARMS[i][1] * r)
    elif part == "body_back":
        pass
    elif part == "head_back":
        if kind in ("trol", "nigro"):
            H.back_parts(ctx, kind, r, t, col)
    elif part == "body":
        outline(body)
        _body_details(ctx, kind, col, r, ow, body)
    elif part == "head":
        outline(head)
        fabric_fill(ctx, head, col, r * 0.85, cx=0, cy=-r * 0.42)
        pts = bez((-r * 0.05, -r * 1.14), (r * 0.62, -r * 1.0), (r * 0.8, -r * 0.4), 9)
        stitched(ctx, pts, r * 0.05, r * 0.03, wa(THREAD, 0.85))
        H.face_front(ctx, kind, r, t, col, LOOK, blink, orbit=False)
    ctx.restore()


def draw_new_part(ctx, part, kind, col, blink=False):
    """Una pieza de los muñecos nuevos, con el mismo dibujo que modular.draw_doll (t fijo)."""
    cfg = NEW_CFG[kind]
    r = R
    pid = PID[kind]
    ow = r * 0.14
    t = 0.3
    ctx.save()
    ctx.translate(CX, CY)

    def outline(path_fn):
        path_fn(); ctx.set_source_rgba(*OUT2); ctx.set_line_width(ow * 2); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()

    def leg(i):
        def f():
            ctx.new_path(); ellipse(ctx, LEGS[i][0] * r, LEGS[i][1] * r, r * 0.2, r * 0.19)
        return f

    def arm(i):
        def f():
            ctx.new_path(); ctx.save(); ctx.translate(ARMS[i][0] * r, ARMS[i][1] * r); ctx.rotate(ARMS[i][2])
            ellipse(ctx, 0, 0, r * 0.17, r * 0.29); ctx.restore()
        return f

    def body():
        ctx.new_path(); blob(ctx, 0, r * 0.4, r * 0.62, r * 0.5, 10 + pid, 0.04)

    def head():
        ctx.new_path()
        if cfg.get("cabeza") == "calabaza":
            ellipse(ctx, 0, -r * 0.42, r * 0.5, r * 0.5)
        else:
            blob(ctx, 0, -r * 0.42, r * 0.84, r * 0.75, 20 + pid, 0.05)

    espalda = cfg.get("espalda", "nada")
    if part == "body_back":
        if espalda in ("capa", "cola", "alas"):
            M.BACK[espalda](ctx, r, t)
    elif part == "head_back":
        if espalda == "orejas_trol":
            M.back_orejas_trol(ctx, r, t, col)
        if cfg.get("cabeza") == "capucha":
            M.back_capucha(ctx, r, t)
    elif part in ("leg_back", "leg_front"):
        i = 0 if part == "leg_back" else 1
        outline(leg(i))
        fabric_fill(ctx, leg(i), shade(col, -0.32), r * 0.3, cx=LEGS[i][0] * r, cy=LEGS[i][1] * r)
    elif part in ("arm_back", "arm_front"):
        i = 0 if part == "arm_back" else 1
        if part == "arm_front":
            M.HAND[cfg.get("mano", "nada")](ctx, r, t)
        outline(arm(i))
        fabric_fill(ctx, arm(i), shade(col, -0.15), r * 0.35, cx=ARMS[i][0] * r, cy=ARMS[i][1] * r)
    elif part == "body":
        outline(body)
        robe = M.ROBE.get(cfg.get("ropa", "nada"))
        fabric_fill(ctx, body, robe or col, r * 0.7, cx=0, cy=r * 0.4)
        ctx.save(); body(); ctx.clip()
        if cfg.get("ropa") == "armadura":
            for k in range(3):
                ctx.move_to(-r, r * (0.1 + k * 0.25)); ctx.line_to(r, r * (0.1 + k * 0.25))
            ctx.set_source_rgba(*OUT2); ctx.set_line_width(r * 0.04); ctx.stroke()
        if cfg.get("ropa") == "chaleco_pirata":
            ctx.rectangle(-r * 0.15, -r, r * 0.3, 2 * r); ctx.set_source_rgba(*hexc("#E8DCC4")); ctx.fill()
            ctx.rectangle(-r, r * 0.55, 2 * r, r * 0.1); ctx.set_source_rgba(*hexc("#8E1F2B")); ctx.fill()
        if robe is not None:
            # Fase 23: una faja del color del jugador, para que se le reconozca aunque lleve ropa.
            ctx.rectangle(-r, r * 0.3, 2 * r, r * 0.13); ctx.set_source_rgba(*col[:3], 1); ctx.fill()
        ctx.restore()
        k = r * 0.12; cy_ = r * 0.56
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for (lw, c) in ((r * 0.12, OUT2), (r * 0.065, BONE)):
            ctx.move_to(-k + r * 0.06, cy_ - k); ctx.line_to(k + r * 0.06, cy_ + k)
            ctx.move_to(-k + r * 0.06, cy_ + k); ctx.line_to(k + r * 0.06, cy_ - k)
            ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
        if espalda == "capa":
            M.collar_vampiro(ctx, r)
    elif part == "head":
        outline(head)
        if cfg.get("cabeza") != "calabaza":
            fabric_fill(ctx, head, col, r * 0.85, cx=0, cy=-r * 0.42)
            pts = bez((-r * 0.05, -r * 1.14), (r * 0.62, -r * 1.0), (r * 0.8, -r * 0.4), 9)
            stitched(ctx, pts, r * 0.05, r * 0.03, wa(THREAD, 0.85))
            if cfg.get("cabeza") == "capucha":
                M.head_capucha_frente(ctx, r, t)
            if blink:
                H._blink(ctx, r, -r * 0.32, r * 0.3, -r * 0.55)
            else:
                M.EYES[cfg.get("ojos", "boton")](ctx, r, t)
            M.FACE[cfg.get("cara", "boca")](ctx, r, t)
            if cfg.get("cabeza") not in ("capucha",):
                M.HEAD[cfg.get("cabeza", "nada")](ctx, r, t)
        else:
            M.HEAD["calabaza"](ctx, r, 0.0 if blink else t)
    ctx.restore()


def _body_details(ctx, kind, col, r, ow, body):
    """Lo mismo que heroes.hero_body pinta en el cuerpo (túnica, parche, cruz cosida, cinturón o collar)."""
    robe = {"mago": hexc("#5A1E28"), "nigro": hexc("#2A2236")}.get(kind)
    fabric_fill(ctx, body, robe or col, r * 0.7, cx=0, cy=r * 0.4)
    ctx.save(); body(); ctx.clip()
    if kind == "mago":
        ctx.rectangle(-r, r * 0.5, 2 * r, r * 0.11); ctx.set_source_rgba(*hexc("#2A1408")); ctx.fill()
        rrect(ctx, -r * 0.1, r * 0.47, r * 0.2, r * 0.17, r * 0.03); fill_stroke(ctx, H.GOLD, OUT2, r * 0.03)
    if kind == "nigro":
        for k in range(4):
            ctx.move_to(-r * 0.4 + k * r * 0.27, r * 0.0); ctx.line_to(-r * 0.45 + k * r * 0.27, r * 0.9)
        ctx.set_source_rgba(*wa(hexc("#120E18"), 0.7)); ctx.set_line_width(r * 0.03); ctx.stroke()
    ctx.save(); ctx.translate(-r * 0.36, r * 0.66); ctx.rotate(-0.25)
    rrect(ctx, -r * 0.14, -r * 0.12, r * 0.28, r * 0.24, r * 0.04)
    pc = {"mago": hexc("#3A2A50"), "trol": hexc("#5A4632"), "gnomo": hexc("#7A5C2E"), "nigro": hexc("#4A3B52")}[kind]
    ctx.set_source_rgba(*pc); ctx.fill_preserve(); ctx.set_source_rgba(*OUT2); ctx.set_line_width(r * 0.035); ctx.stroke()
    rrect(ctx, -r * 0.1, -r * 0.08, r * 0.2, r * 0.16, r * 0.03); ctx.set_dash([r * 0.045, r * 0.03]); ctx.set_line_width(r * 0.022)
    ctx.set_source_rgba(*BONE); ctx.stroke(); ctx.set_dash([])
    ctx.restore(); ctx.restore()
    k = r * 0.12; cy_ = r * 0.56
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for (lw, c) in ((r * 0.12, OUT2), (r * 0.065, BONE)):
        ctx.move_to(-k + r * 0.06, cy_ - k); ctx.line_to(k + r * 0.06, cy_ + k)
        ctx.move_to(-k + r * 0.06, cy_ + k); ctx.line_to(k + r * 0.06, cy_ - k)
        ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
    if kind == "trol":
        ctx.new_path(); ctx.arc(0, -r * 0.2, r * 0.42, math.radians(25), math.radians(155))
        ctx.set_source_rgba(*OUT2); ctx.set_line_width(r * 0.06); ctx.stroke()
        for kk in range(5):
            a = math.radians(40 + kk * 25); x, y = math.cos(a) * r * 0.42, -r * 0.2 + math.sin(a) * r * 0.42
            ctx.save(); ctx.translate(x, y); ctx.rotate(a - math.pi / 2)
            H._p(ctx, [(-r * 0.045, 0), (r * 0.045, 0), (0, r * 0.15)]); fill_stroke(ctx, BONE, OUT2, r * 0.03); ctx.restore()
    elif kind != "nigro":
        ctx.save(); ctx.translate(0, -r * 0.02)
        rrect(ctx, -r * 0.34, -r * 0.08, r * 0.68, r * 0.16, r * 0.06); fill_stroke(ctx, TWINE, OUT2, ow * 1.3)
        for i in range(6):
            x = -r * 0.3 + i * r * 0.12
            ctx.move_to(x, -r * 0.07); ctx.line_to(x + r * 0.07, r * 0.07)
        ctx.set_source_rgba(*hexc("#5C4428")); ctx.set_line_width(r * 0.025); ctx.stroke()
        ctx.restore()


def render_part(part, kind, col, blink=False):
    from PIL import Image
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, CANVAS * SCALE, CANVAS * SCALE)
    ctx = cairo.Context(surface)
    ctx.scale(SCALE, SCALE)
    draw_part(ctx, part, kind, col, blink)
    data = surface.get_data()
    image = Image.frombuffer("RGBA", (surface.get_width(), surface.get_height()), bytes(data), "raw", "BGRa", 0, 1)
    return image.resize((CANVAS, CANVAS), Image.LANCZOS)


def crop(image):
    box = image.getchannel("A").point(lambda v: 255 if v > 4 else 0).getbbox() or (0, 0, 1, 1)
    pad = 2
    box = (max(0, box[0] - pad), max(0, box[1] - pad), min(CANVAS, box[2] + pad), min(CANVAS, box[3] + pad))
    return image.crop(box), (box[0], box[1])


def pivot(kind, part):
    if part == "body":
        return FEET
    px, py = PIVOTS[part]
    r = _r(kind)
    return (CX + px * r, CY + _y0(kind) + py * r)


def build(kind, color_key):
    from PIL import Image
    col = COLORS[color_key]
    images, info = {}, {}
    for part in ORDER + ["head_blink"]:
        name = "head" if part == "head_blink" else part
        image, corner = crop(render_part(name, kind, col, blink=(part == "head_blink")))
        if image.getchannel("A").getbbox() is None:
            continue   # pieza vacía (head_back del mago y del gnomo)
        images[part] = image
        pv = pivot(kind, name)
        info[part] = {"corner": [corner[0], corner[1]], "size": [image.width, image.height], "pivot": [pv[0], pv[1]]}
    names = list(images)
    sheet = Image.new("RGBA", (sum(images[p].width for p in names) + 2 * len(names), max(images[p].height for p in names)), (0, 0, 0, 0))
    x = 0
    for part in names:
        sheet.alpha_composite(images[part], (x, 0))
        info[part]["region"] = [x, 0, images[part].width, images[part].height]
        x += images[part].width + 2
    return sheet, {"parts": info, "feet": [FEET[0], FEET[1]]}


def assemble(kind, color_key, blink=False):
    from PIL import Image
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    for part in ORDER:
        canvas.alpha_composite(render_part(part, kind, COLORS[color_key], blink=blink and part == "head"))
    return canvas


def sheet(path):
    from PIL import Image
    tile = 240
    columns = 6
    rows = (len(CHARACTERS) + columns - 1) // columns
    out = Image.new("RGBA", (tile * columns, tile * rows), (46, 36, 58, 255))
    for i, kind in enumerate(CHARACTERS):
        color_key = list(COLORS)[i % len(COLORS)]
        out.alpha_composite(assemble(kind, color_key).resize((tile, tile), Image.LANCZOS), ((i % columns) * tile, (i // columns) * tile))
    out.save(path)


def portraits(ui_dir, characters_dir):
    """Retratos del marcador (assets/ui/retrato_*) y grandes de la votación (portrait_*)."""
    from PIL import Image
    import retratos3d
    for kind in CHARACTERS:
        for color_key in COLORS:
            full = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
            for part in ("head_back", "head"):
                full.alpha_composite(render_part(part, kind, COLORS[color_key]))
            r = _r(kind)
            cx, cy = CX, CY + _y0(kind) - r * 0.42
            side = r * 2.05
            square = full.crop((int(cx - side / 2), int(cy - side / 2 - r * 0.12), int(cx + side / 2), int(cy + side / 2 - r * 0.12)))
            rgb = tuple(int(c * 255) for c in COLORS[color_key][:3])
            retratos3d.portrait(square, rgb).save(os.path.join(ui_dir, f"retrato_{kind}_{color_key}.png"))
        body = assemble(kind, "coral")
        box = body.getchannel("A").getbbox()
        body = body.crop(box)
        k = min(440 / body.width, 600 / body.height)
        body = body.resize((int(body.width * k), int(body.height * k)), Image.LANCZOS)
        big = Image.new("RGBA", (512, 640), (0, 0, 0, 0))
        big.alpha_composite(body, ((512 - body.width) // 2, 620 - body.height))
        big.save(os.path.join(characters_dir, f"portrait_{kind}.png"))
    print("retratos hechos")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=OUT)
    parser.add_argument("--sheet", default="")
    parser.add_argument("--portraits", action="store_true")
    args = parser.parse_args()
    if args.sheet:
        sheet(args.sheet)
        print("hoja", args.sheet)
        return
    if args.portraits:
        root = os.path.join(HERE, "..", "..", "assets")
        portraits(os.path.join(root, "ui"), os.path.join(root, "characters"))
        return
    os.makedirs(args.out, exist_ok=True)
    meta = {"canvas": CANVAS, "order": ORDER, "view": "front", "characters": {}}
    for kind in CHARACTERS:
        for color_key in COLORS:
            image, info = build(kind, color_key)
            image.save(os.path.join(args.out, f"{kind}_{color_key}.png"))
            meta["characters"].setdefault(kind, {})[color_key] = info
    with open(os.path.join(args.out, "piezas.json"), "w") as handle:
        json.dump(meta, handle, indent=1)
    print("piezas", args.out)


if __name__ == "__main__":
    main()
