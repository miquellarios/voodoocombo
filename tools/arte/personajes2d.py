"""Fase 21: muñecos en 2D plano, tipo dibujo animado, dibujados con Cairo POR PIEZAS para el títere del juego.

Miquel eligió "2D plano tipo dibujo". Cada personaje se dibuja de 3/4 mirando a la derecha, en un lienzo de
320 px con los pies en (160, 284), pieza a pieza (las mismas que usa core/puppet.gd):

    leg_back · leg_front · arm_back · body · head · arm_front

y cada pieza con su pivote (cadera, hombro, cuello; el del cuerpo son los pies). Saca, como
personajes_piezas.py, una hoja por personaje y color en assets/characters/piezas2d/ y un piezas.json.
La cabeza va en dos versiones (ojos abiertos y cerrados) para que el muñeco parpadee.

Estilo: relleno plano con una sombra recortada (cel), brillo pequeño y contorno oscuro grueso.

Uso:
    python3 tools/arte/personajes2d.py                 # todo
    python3 tools/arte/personajes2d.py --sheet /tmp/hoja.png [--style plano]   # hoja de muestra
"""
import argparse
import json
import math
import os

import cairo

CANVAS = 320
FEET = (160.0, 284.0)
SCALE = 2  # se dibuja al doble y se reduce
OUTLINE = (0.11, 0.07, 0.15)
PARTS = ["leg_back", "leg_front", "arm_back", "body", "head", "arm_front"]
COLORS = {
    "coral": (0.86, 0.29, 0.32),
    "azul": (0.25, 0.52, 0.86),
    "lima": (0.42, 0.70, 0.25),
    "hueso": (0.87, 0.84, 0.76),
}
CHARACTERS = ["mago", "trol", "gnomo", "nigro"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters", "piezas2d")

STYLE = {"outline": 5.0, "shade": True}


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def darker(c, k=0.72):
    return tuple(max(0.0, x * k) for x in c)


def lighter(c, k=0.35):
    return tuple(x + (1 - x) * k for x in c)


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


# ------------------------------------------------------------------ dibujo

class Pen:
    """Rellena una forma con sombra recortada y contorno, en el orden correcto."""

    def __init__(self, ctx):
        self.ctx = ctx

    def shape(self, path_fn, color, shade=True, outline=True, light_dir=(-7.0, 6.0), highlight=False):
        ctx = self.ctx
        if outline and STYLE["outline"] > 0:
            ctx.save()
            path_fn(ctx)
            ctx.set_source_rgb(*OUTLINE)
            ctx.set_line_width(STYLE["outline"] * 2)
            ctx.set_line_join(cairo.LINE_JOIN_ROUND)
            ctx.stroke()
            ctx.restore()
        ctx.save()
        path_fn(ctx)
        ctx.clip()
        if shade and STYLE["shade"]:
            ctx.set_source_rgb(*darker(color, 0.74))
            ctx.paint()
            ctx.save()
            ctx.translate(-light_dir[0], -light_dir[1])
            path_fn(ctx)
            ctx.set_source_rgb(*color)
            ctx.fill()
            ctx.restore()
        else:
            ctx.set_source_rgb(*color)
            ctx.paint()
        if highlight:
            ctx.save()
            ctx.translate(-light_dir[0] * 1.6, -light_dir[1] * 1.6)
            ctx.scale(1.0, 1.0)
            path_fn(ctx)
            ctx.restore()
        ctx.restore()

    def blob(self, cx, cy, rx, ry, color, **kw):
        self.shape(lambda c: ellipse(c, cx, cy, rx, ry), color, **kw)

    def line(self, points, width, color, outline=True):
        ctx = self.ctx
        def path(c):
            c.move_to(*points[0])
            for p in points[1:]:
                c.line_to(*p)
        if outline and STYLE["outline"] > 0:
            ctx.save(); path(ctx); ctx.set_source_rgb(*OUTLINE); ctx.set_line_width(width + STYLE["outline"] * 2)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke(); ctx.restore()
        ctx.save(); path(ctx); ctx.set_source_rgb(*color); ctx.set_line_width(width)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke(); ctx.restore()

    def dot(self, x, y, r, color, alpha=1.0):
        self.ctx.save(); self.ctx.arc(x, y, r, 0, math.tau); self.ctx.set_source_rgba(*color, alpha); self.ctx.fill(); self.ctx.restore()

    def glow(self, x, y, r, color, alpha=0.55):
        grad = cairo.RadialGradient(x, y, 0, x, y, r)
        grad.add_color_stop_rgba(0, *color, alpha)
        grad.add_color_stop_rgba(1, *color, 0)
        self.ctx.save(); self.ctx.arc(x, y, r, 0, math.tau); self.ctx.set_source(grad); self.ctx.fill(); self.ctx.restore()


def ellipse(ctx, cx, cy, rx, ry):
    ctx.save()
    ctx.translate(cx, cy)
    ctx.scale(rx, ry)
    ctx.arc(0, 0, 1, 0, math.tau)
    ctx.restore()
    ctx.close_path()


def rounded_poly(ctx, points, radius=8.0):
    """Polígono con esquinas redondeadas."""
    n = len(points)
    for i in range(n):
        p0 = points[i - 1]
        p1 = points[i]
        p2 = points[(i + 1) % n]
        v1 = (p0[0] - p1[0], p0[1] - p1[1])
        v2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1 = math.hypot(*v1) or 1
        l2 = math.hypot(*v2) or 1
        r = min(radius, l1 / 2, l2 / 2)
        a = (p1[0] + v1[0] / l1 * r, p1[1] + v1[1] / l1 * r)
        b = (p1[0] + v2[0] / l2 * r, p1[1] + v2[1] / l2 * r)
        if i == 0:
            ctx.move_to(*a)
        else:
            ctx.line_to(*a)
        ctx.curve_to(p1[0], p1[1], p1[0], p1[1], *b)
    ctx.close_path()


def eye(pen, x, y, r, closed=False, look=(1.5, 0.5), glow_color=None):
    if closed:
        pen.line([(x - r, y + 1), (x, y + r * 0.55), (x + r, y + 1)], 3.2, OUTLINE, outline=False)
        return
    if glow_color:
        pen.glow(x, y, r * 2.6, glow_color, 0.6)
        pen.blob(x, y, r, r * 1.1, glow_color, shade=False, outline=False)
        pen.dot(x + look[0] * 0.5, y + look[1] * 0.5, r * 0.45, (1, 1, 1))
        return
    pen.blob(x, y, r, r * 1.15, (1, 1, 1), shade=False)
    pen.dot(x + look[0], y + look[1], r * 0.55, OUTLINE)
    pen.dot(x + look[0] + 1.6, y + look[1] - 2.0, r * 0.2, (1, 1, 1))


# ------------------------------------------------------------------ personajes
# Cada función devuelve {pieza: (dibujar(pen, blink), pivote)}.

SKIN = hexc("#f2c39b")
PLUM = hexc("#3b2440")


def mago(color):
    hat = hexc("#40307a")
    beard = hexc("#f4efe6")
    staff = hexc("#5b3a52")

    def leg(hx, shoe_x):
        def draw(pen, blink):
            pen.line([(hx, 238), (hx + 1, 268)], 13, darker(color, 0.55))
            pen.blob(shoe_x, 277, 15, 8.5, PLUM)
        return draw

    def body(pen, blink):
        robe = lambda c: rounded_poly(c, [(134, 150), (188, 150), (210, 262), (112, 262)], 16)
        pen.shape(robe, color)
        pen.shape(lambda c: rounded_poly(c, [(126, 206), (198, 206), (200, 220), (124, 220)], 5), hexc("#4a2b3f"), shade=False)
        pen.blob(176, 213, 6, 6, hexc("#ffb347"), shade=False)
        for sx, sy in ((150, 238), (186, 182), (138, 182)):
            star(pen.ctx, sx, sy, 5.5, lighter(color, 0.55))

    def head(pen, blink):
        pen.blob(164, 128, 40, 38, SKIN)
        # barba en nube
        beard_path = lambda c: (ellipse(c, 168, 154, 30, 22), )
        pen.shape(lambda c: _cloud(c, [(150, 150, 16), (168, 162, 20), (188, 152, 16), (176, 140, 14), (158, 140, 12)]), beard)
        pen.blob(197, 130, 9, 8, hexc("#f09a8a"))
        eye(pen, 183, 121, 7.5, closed=blink)
        pen.line([(175, 109), (191, 107)], 4, beard, outline=False)
        # sombrero: ala y cono doblado hacia atrás
        pen.shape(lambda c: ellipse(c, 160, 94, 58, 13), hat)
        cone = lambda c: (c.move_to(124, 92), c.curve_to(130, 58, 148, 26, 132, 8), c.curve_to(164, 22, 190, 56, 198, 90), c.close_path())
        pen.shape(cone, hat)
        star(pen.ctx, 160, 62, 6, hexc("#ffd27a"))
        star(pen.ctx, 148, 36, 4.5, hexc("#ffd27a"))
        pen.shape(lambda c: rounded_poly(c, [(125, 82), (198, 80), (199, 91), (124, 93)], 4), hexc("#e8553f"), shade=False)

    def arm_back(pen, blink):
        pen.line([(122, 262), (104, 66)], 7, staff)
        pen.glow(103, 58, 28, hexc("#ff8a3b"), 0.7)
        pen.blob(103, 58, 11, 11, hexc("#ffb347"), shade=False)
        pen.dot(100, 55, 3.8, (1, 1, 0.9))
        pen.line([(140, 170), (120, 204)], 17, color)
        pen.blob(116, 211, 9.5, 9.5, SKIN)

    def arm_front(pen, blink):
        pen.line([(184, 172), (196, 208)], 17, color)
        pen.blob(198, 216, 9.5, 9.5, SKIN)

    return {"leg_back": (leg(150, 154), (150, 238)), "leg_front": (leg(171, 176), (171, 238)),
            "arm_back": (arm_back, (138, 170)), "body": (body, FEET), "head": (head, (162, 158)), "arm_front": (arm_front, (184, 172))}


def trol(color):
    skin = color
    belly = lighter(color, 0.3)
    cloth = hexc("#4a2b3f")

    def leg(hx, shoe_x):
        def draw(pen, blink):
            pen.line([(hx, 236), (hx + 2, 266)], 22, darker(skin, 0.85))
            pen.blob(shoe_x, 276, 19, 10, darker(skin, 0.85))
            for t in range(3):
                pen.dot(shoe_x + 8 + t * 4, 280 - t * 2, 3, lighter(skin, 0.5))
        return draw

    def body(pen, blink):
        pen.blob(160, 206, 56, 50, skin)
        pen.shape(lambda c: ellipse(c, 172, 214, 30, 30), belly, shade=False, outline=False)
        pen.shape(lambda c: rounded_poly(c, [(108, 232), (212, 232), (206, 252), (114, 252)], 8), cloth)
        pen.shape(lambda c: rounded_poly(c, [(150, 248), (176, 248), (172, 266), (154, 266)], 5), cloth)

    def head(pen, blink):
        # orejas
        pen.shape(lambda c: (c.move_to(130, 128), c.line_to(104, 112), c.line_to(132, 144), c.close_path()), skin)
        pen.blob(166, 132, 40, 34, skin)
        # mandíbula grande con colmillos
        pen.shape(lambda c: ellipse(c, 178, 148, 30, 18), lighter(skin, 0.12))
        for tx in (170, 192):
            pen.shape(lambda c, tx=tx: (c.move_to(tx - 5, 146), c.line_to(tx, 126), c.line_to(tx + 5, 146), c.close_path()), (0.97, 0.95, 0.88), shade=False)
        eye(pen, 182, 118, 6.5, closed=blink)
        pen.line([(172, 106), (192, 110)], 5, darker(skin, 0.5), outline=False)
        # cresta
        pen.shape(lambda c: (c.move_to(140, 104), c.curve_to(146, 80, 168, 76, 176, 98), c.curve_to(164, 92, 152, 96, 140, 104), c.close_path()), hexc("#ff6a2b"))

    def arm_back(pen, blink):
        pen.line([(126, 176), (118, 220)], 22, darker(skin, 0.9))
        pen.blob(118, 228, 14, 13, darker(skin, 0.9))

    def arm_front(pen, blink):
        pen.line([(194, 178), (204, 222)], 22, skin)
        pen.blob(206, 230, 14, 13, skin)

    return {"leg_back": (leg(146, 150), (146, 236)), "leg_front": (leg(176, 182), (176, 236)),
            "arm_back": (arm_back, (126, 176)), "body": (body, FEET), "head": (head, (164, 164)), "arm_front": (arm_front, (194, 178))}


def gnomo(color):
    apron = hexc("#4a2b3f")
    beard = hexc("#f4efe6")
    brass = hexc("#d9a648")
    metal = hexc("#b9c3d3")

    def leg(hx, shoe_x):
        def draw(pen, blink):
            pen.line([(hx, 244), (hx, 268)], 11, darker(color, 0.5))
            pen.blob(shoe_x, 277, 14, 8, PLUM)
        return draw

    def body(pen, blink):
        pen.shape(lambda c: rounded_poly(c, [(130, 180), (190, 180), (198, 254), (122, 254)], 14), color)
        pen.shape(lambda c: rounded_poly(c, [(150, 196), (196, 196), (198, 250), (152, 250)], 8), apron)
        pen.shape(lambda c: rounded_poly(c, [(160, 220), (186, 220), (186, 236), (160, 236)], 3), darker(apron, 0.8), shade=False)

    def head(pen, blink):
        pen.blob(164, 136, 46, 44, SKIN)
        pen.shape(lambda c: _cloud(c, [(150, 168, 16), (170, 178, 20), (192, 166, 16), (180, 154, 13), (158, 156, 12)]), beard)
        pen.blob(200, 142, 12, 11, hexc("#ef6b5f"))
        eye(pen, 184, 128, 7, closed=blink)
        # gafas en la frente
        pen.line([(118, 106), (206, 100)], 8, hexc("#4a2b3f"))
        for gx in (166, 192):
            pen.blob(gx, 101, 13, 12, brass)
            pen.blob(gx, 101, 8, 7, hexc("#7fe3f0"), shade=False, outline=False)
            pen.dot(gx - 3, 98, 2.5, (1, 1, 1))
        # pelo de punta
        pen.shape(lambda c: _cloud(c, [(130, 106, 13), (142, 92, 12), (122, 122, 11)]), beard)

    def arm_back(pen, blink):
        pen.line([(136, 192), (128, 228)], 14, darker(color, 0.85))
        pen.blob(127, 235, 8.5, 8.5, SKIN)

    def arm_front(pen, blink):
        pen.line([(186, 194), (196, 226)], 14, color)
        # llave inglesa
        pen.line([(198, 234), (226, 204)], 7, metal)
        pen.shape(lambda c: (c.arc(230, 200, 10, 0, math.tau), c.close_path()), metal, shade=False)
        pen.dot(234, 196, 5, OUTLINE)
        pen.blob(197, 234, 9, 9, SKIN)

    return {"leg_back": (leg(148, 152), (148, 244)), "leg_front": (leg(172, 177), (172, 244)),
            "arm_back": (arm_back, (136, 192)), "body": (body, FEET), "head": (head, (162, 178)), "arm_front": (arm_front, (186, 194))}


def nigro(color):
    cloak = mix(color, hexc("#2a1f3a"), 0.55)
    bone = hexc("#ece4d2")
    soul = hexc("#7dffb0")

    def leg(hx, shoe_x):
        def draw(pen, blink):
            pen.line([(hx, 246), (hx, 268)], 10, hexc("#2a1f3a"))
            pen.blob(shoe_x, 277, 13, 7.5, hexc("#2a1f3a"))
        return draw

    def body(pen, blink):
        def robe(c):
            c.move_to(134, 146)
            c.line_to(188, 146)
            c.curve_to(200, 190, 208, 230, 212, 262)
            for i in range(6):
                x = 212 - (i + 0.5) * 16
                c.line_to(x, 254 if i % 2 == 0 else 264)
            c.line_to(110, 262)
            c.curve_to(116, 220, 124, 180, 134, 146)
            c.close_path()
        pen.shape(robe, cloak)
        pen.line([(130, 206), (196, 202)], 5, hexc("#8a6a7a"), outline=False)
        pen.blob(176, 214, 7, 8, bone)
        pen.glow(112, 176, 22, soul, 0.45)

    def head(pen, blink):
        # capucha
        hood = lambda c: (c.move_to(118, 150), c.curve_to(110, 96, 140, 62, 178, 70), c.curve_to(214, 80, 216, 128, 208, 156), c.close_path())
        pen.shape(hood, cloak)
        pen.shape(lambda c: (c.move_to(130, 72), c.curve_to(120, 58, 104, 64, 98, 50), c.curve_to(118, 54, 136, 60, 150, 66), c.close_path()), cloak)
        # cara de calavera dentro
        pen.blob(178, 120, 26, 28, bone)
        pen.blob(168, 116, 7, 8, OUTLINE, shade=False, outline=False)
        pen.blob(188, 116, 7, 8, OUTLINE, shade=False, outline=False)
        if not blink:
            pen.glow(168, 116, 10, soul, 0.8)
            pen.glow(188, 116, 10, soul, 0.8)
            pen.dot(169, 116, 3, soul)
            pen.dot(189, 116, 3, soul)
        for tx in range(4):
            pen.line([(170 + tx * 5, 136), (170 + tx * 5, 142)], 2.2, OUTLINE, outline=False)

    def arm_back(pen, blink):
        pen.line([(138, 164), (130, 210)], 18, darker(cloak, 0.85))
        pen.blob(129, 218, 7, 8, bone)

    def arm_front(pen, blink):
        pen.line([(186, 166), (196, 208)], 18, cloak)
        pen.blob(198, 216, 7, 8, bone)
        pen.glow(206, 210, 16, soul, 0.5)

    return {"leg_back": (leg(150, 154), (150, 246)), "leg_front": (leg(170, 175), (170, 246)),
            "arm_back": (arm_back, (138, 164)), "body": (body, FEET), "head": (head, (164, 150)), "arm_front": (arm_front, (186, 166))}


def star(ctx, x, y, r, color):
    ctx.save()
    ctx.move_to(x, y - r)
    for i in range(1, 10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        ctx.line_to(x + math.cos(a) * rr, y + math.sin(a) * rr)
    ctx.close_path()
    ctx.set_source_rgb(*color)
    ctx.fill()
    ctx.restore()


def _cloud(ctx, circles):
    """Contorno de varias bolas unidas (barbas, pelo)."""
    for i, (x, y, r) in enumerate(circles):
        ctx.new_sub_path()
        ctx.arc(x, y, r, 0, math.tau)


BUILDERS = {"mago": mago, "trol": trol, "gnomo": gnomo, "nigro": nigro}


# ------------------------------------------------------------------ salida

def render_part(draw, blink=False):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, CANVAS * SCALE, CANVAS * SCALE)
    ctx = cairo.Context(surface)
    ctx.scale(SCALE, SCALE)
    draw(Pen(ctx), blink)
    from PIL import Image
    data = surface.get_data()
    image = Image.frombuffer("RGBA", (surface.get_width(), surface.get_height()), bytes(data), "raw", "BGRa", 0, 1)
    return image.resize((CANVAS, CANVAS), Image.LANCZOS)


def crop(image):
    box = image.getchannel("A").point(lambda v: 255 if v > 4 else 0).getbbox() or (0, 0, 1, 1)
    pad = 2
    box = (max(0, box[0] - pad), max(0, box[1] - pad), min(CANVAS, box[2] + pad), min(CANVAS, box[3] + pad))
    return image.crop(box), (box[0], box[1])


def build(character, color_key):
    from PIL import Image
    parts = BUILDERS[character](COLORS[color_key])
    images = {}
    info = {}
    for part in PARTS + ["head_blink"]:
        name = "head" if part == "head_blink" else part
        draw, pivot = parts[name]
        image, corner = crop(render_part(draw, blink=(part == "head_blink")))
        images[part] = image
        info[part] = {"corner": [corner[0], corner[1]], "size": [image.width, image.height], "pivot": [pivot[0], pivot[1]]}
    order = PARTS + ["head_blink"]
    width = sum(images[p].width for p in order) + 2 * len(order)
    height = max(images[p].height for p in order)
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = 0
    for part in order:
        sheet.alpha_composite(images[part], (x, 0))
        info[part]["region"] = [x, 0, images[part].width, images[part].height]
        x += images[part].width + 2
    return sheet, {"parts": info, "feet": [FEET[0], FEET[1]]}


def assemble(character, color_key, blink=False):
    from PIL import Image
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    parts = BUILDERS[character](COLORS[color_key])
    for part in PARTS:
        image = render_part(parts[part][0], blink=blink and part == "head")
        canvas.alpha_composite(image)
    return canvas


def portraits(ui_dir, characters_dir):
    """Retratos del marcador (assets/ui/retrato_<personaje>_<color>.png, 112 px) y de la votación
    (assets/characters/portrait_<personaje>.png, 512×640) con los muñecos 2D."""
    from PIL import Image
    sys_path = os.path.dirname(os.path.abspath(__file__))
    import sys
    if sys_path not in sys.path:
        sys.path.insert(0, sys_path)
    import retratos3d
    for character in CHARACTERS:
        for color_key in COLORS:
            parts = BUILDERS[character](COLORS[color_key])
            head = render_part(parts["head"][0])
            box = head.getchannel("A").point(lambda v: 255 if v > 4 else 0).getbbox()
            cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
            side = max(box[2] - box[0], box[3] - box[1]) * 1.08
            # Un poco más abajo del centro: se ve la cara entera aunque el sombrero o la capucha suban mucho.
            square = head.crop((int(cx - side / 2), int(cy - side / 2 + side * 0.06), int(cx + side / 2), int(cy + side / 2 + side * 0.06)))
            rgb = tuple(int(c * 255) for c in COLORS[color_key])
            retratos3d.portrait(square, rgb).save(os.path.join(ui_dir, f"retrato_{character}_{color_key}.png"))
        # Retrato grande de la votación: el muñeco entero (coral), centrado en 512×640.
        full = assemble(character, "coral")
        box = full.getchannel("A").getbbox()
        body = full.crop(box)
        k = min(440 / body.width, 600 / body.height)
        body = body.resize((int(body.width * k), int(body.height * k)), Image.LANCZOS)
        big = Image.new("RGBA", (512, 640), (0, 0, 0, 0))
        big.alpha_composite(body, ((512 - body.width) // 2, 620 - body.height))
        big.save(os.path.join(characters_dir, f"portrait_{character}.png"))
    print("retratos hechos")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sheet", default="")
    parser.add_argument("--portraits", action="store_true", help="solo los retratos (marcador y votación)")
    parser.add_argument("--style", default="contorno", choices=["contorno", "plano"])
    args = parser.parse_args()
    if args.style == "plano":
        STYLE["outline"] = 0.0
    if args.sheet:
        from PIL import Image
        sheet = Image.new("RGBA", (CANVAS * 4, CANVAS * 2), (38, 28, 52, 255))
        for i, character in enumerate(CHARACTERS):
            sheet.alpha_composite(assemble(character, ["coral", "azul", "lima", "hueso"][i]), (i * CANVAS, 0))
            sheet.alpha_composite(assemble(character, "coral"), (i * CANVAS, CANVAS))
        sheet.save(args.sheet)
        return
    if args.portraits:
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets")
        portraits(os.path.join(root, "ui"), os.path.join(root, "characters"))
        return
    os.makedirs(OUT, exist_ok=True)
    meta = {"canvas": CANVAS, "order": PARTS, "characters": {}}
    for character in CHARACTERS:
        for color_key in COLORS:
            sheet, info = build(character, color_key)
            sheet.save(os.path.join(OUT, f"{character}_{color_key}.png"))
            meta["characters"].setdefault(character, {})[color_key] = info
    with open(os.path.join(OUT, "piezas.json"), "w") as handle:
        json.dump(meta, handle, indent=1)
    print("hecho")


if __name__ == "__main__":
    main()
