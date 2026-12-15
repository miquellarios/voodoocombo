"""Fase 22 (propuesta): muñecos 2D más detallados y menos infantiles, por piezas para el títere (core/puppet.gd).

Joel veía los 2D de la fase 21 "muy simples y muy infantiles" y prefería los muñecos vudú de las primeras
versiones; Miquel quería "2D más detallado". Aquí hay dos estilos para elegir:

    vudu   · muñecos vudú de trapo, como los primeros, pero más altos y con más detalle: tela con trama,
             costuras, ojo de botón y ojo cosido, alfileres, parches; la tela es del color del jugador.
    heroe  · héroes de fantasía oscura ilustrados (sin muñeco): proporciones más altas, sombras en dos tonos,
             luz de brasa en el borde; el color del jugador va en la ropa (capa, bufanda, pintura de guerra).

Mismo formato que personajes2d.py (lienzo de 320 px, pies en 160,284, mismas piezas y pivotes, head_blink),
así que el juego no cambia: basta con copiar la carpeta de salida a assets/characters/piezas2d/.

Uso:
    python3 tools/arte/personajes2d_detalle.py --style vudu --out out/piezas_vudu
    python3 tools/arte/personajes2d_detalle.py --style heroe --sheet /tmp/heroe.png
"""
import argparse
import json
import math
import os
import sys

import cairo

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import personajes2d as base  # noqa: E402
from personajes2d import COLORS, CHARACTERS, FEET, OUTLINE, PARTS, darker, ellipse, hexc, lighter, mix, rounded_poly  # noqa: E402

LINE = 3.0          # contorno más fino que el de la fase 21 (5)
EMBER = hexc("#ff7a33")
INK = OUTLINE


# ------------------------------------------------------------------ pincel con más tonos

class Brush(base.Pen):
    """Relleno en tres tonos (sombra, medio, luz), degradado de volumen, luz de brasa en el borde y trama opcional."""

    def shape(self, path_fn, color, shade=True, outline=True, light_dir=(-6.0, 5.0), highlight=False,
              texture=None, rim=True, volume=True):
        ctx = self.ctx
        if outline:
            ctx.save(); path_fn(ctx); ctx.set_source_rgb(*INK); ctx.set_line_width(LINE * 2)
            ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke(); ctx.restore()
        ctx.save()
        path_fn(ctx)
        x0, y0, x1, y1 = ctx.fill_extents()
        ctx.clip()
        if shade:
            ctx.set_source_rgb(*darker(color, 0.55)); ctx.paint()
            ctx.save(); ctx.translate(-light_dir[0] * 0.45, -light_dir[1] * 0.45); path_fn(ctx)
            ctx.set_source_rgb(*darker(color, 0.78)); ctx.fill(); ctx.restore()
            ctx.save(); ctx.translate(-light_dir[0], -light_dir[1]); path_fn(ctx)
            ctx.set_source_rgb(*color); ctx.fill(); ctx.restore()
            if volume:
                grad = cairo.LinearGradient(x0, y0, x1, y1)
                grad.add_color_stop_rgba(0.0, 1, 1, 1, 0.16)
                grad.add_color_stop_rgba(0.45, 1, 1, 1, 0.0)
                grad.add_color_stop_rgba(1.0, 0.05, 0.02, 0.1, 0.22)
                ctx.set_source(grad); ctx.paint()
        else:
            ctx.set_source_rgb(*color); ctx.paint()
        if texture:
            texture(ctx, (x0, y0, x1, y1), color)
        if highlight:
            ctx.save(); ctx.translate(-light_dir[0] * 1.7, -light_dir[1] * 1.7); ctx.new_path()
            ellipse(ctx, x0 + (x1 - x0) * 0.32, y0 + (y1 - y0) * 0.28, (x1 - x0) * 0.16, (y1 - y0) * 0.1)
            ctx.set_source_rgba(1, 1, 1, 0.35); ctx.fill(); ctx.restore()
        ctx.restore()
        if rim and shade:
            # Luz de brasa en el borde de delante-abajo (las arenas se alumbran con braseros).
            ctx.save()
            path_fn(ctx); ctx.clip()
            ctx.push_group()
            path_fn(ctx); ctx.set_source_rgba(*lighter(mix(color, EMBER, 0.55), 0.25), 1.0); ctx.fill()
            ctx.set_operator(cairo.OPERATOR_CLEAR)
            ctx.translate(-2.6, -2.0); path_fn(ctx); ctx.fill()
            ctx.pop_group_to_source(); ctx.paint_with_alpha(0.55)
            ctx.restore()

    def line(self, points, width, color, outline=True, shade=True):
        """Tubo (brazo, pierna, bastón) con contorno y una banda de sombra."""
        ctx = self.ctx

        def path(c):
            c.move_to(*points[0])
            for p in points[1:]:
                c.line_to(*p)
        if outline:
            ctx.save(); path(ctx); ctx.set_source_rgb(*INK); ctx.set_line_width(width + LINE * 2)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke(); ctx.restore()
        ctx.save(); path(ctx); ctx.set_source_rgb(*(darker(color, 0.72) if shade else color)); ctx.set_line_width(width)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke(); ctx.restore()
        if shade:
            ctx.save(); ctx.translate(-width * 0.18, -width * 0.12); path(ctx); ctx.set_source_rgb(*color)
            ctx.set_line_width(width * 0.62); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.set_line_join(cairo.LINE_JOIN_ROUND)
            ctx.stroke(); ctx.restore()


def fabric(ctx, box, color):
    """Trama de tela: líneas cruzadas muy suaves."""
    x0, y0, x1, y1 = box
    ctx.save()
    ctx.set_line_width(0.9)
    step = 3.2
    ctx.set_source_rgba(*darker(color, 0.5), 0.16)
    y = y0 - (x1 - x0)
    while y < y1:
        ctx.move_to(x0, y); ctx.line_to(x1, y + (x1 - x0)); y += step
    ctx.stroke()
    ctx.set_source_rgba(1, 1, 1, 0.07)
    y = y0
    while y < y1 + (x1 - x0):
        ctx.move_to(x0, y); ctx.line_to(x1, y - (x1 - x0)); y += step
    ctx.stroke()
    ctx.restore()


def burlap(ctx, box, color):
    """Arpillera: trama más gruesa, en cuadrícula."""
    x0, y0, x1, y1 = box
    ctx.save()
    ctx.set_line_width(1.3)
    ctx.set_source_rgba(*darker(color, 0.45), 0.2)
    x = x0
    while x < x1:
        ctx.move_to(x, y0); ctx.line_to(x + 1.5, y1); x += 4.5
    y = y0
    while y < y1:
        ctx.move_to(x0, y); ctx.line_to(x1, y + 1.0); y += 4.5
    ctx.stroke()
    ctx.restore()


def stitches(pen, points, color=None, length=5.0, gap=4.0, width=2.0):
    ctx = pen.ctx
    ctx.save()
    ctx.move_to(*points[0])
    for p in points[1:]:
        ctx.line_to(*p)
    ctx.set_dash([length, gap])
    ctx.set_line_width(width)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgba(*(color or lighter(INK, 0.15)), 0.85)
    ctx.stroke()
    ctx.restore()


def cross_seam(pen, a, b, count, size=4.0, color=None):
    """Costura de puntos en cruz entre a y b."""
    ctx = pen.ctx
    ctx.save()
    ctx.set_line_width(1.8)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgba(*(color or INK), 0.9)
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy) or 1
    nx, ny = -dy / length, dx / length
    for i in range(count):
        t = (i + 0.5) / count
        x, y = a[0] + dx * t, a[1] + dy * t
        ctx.move_to(x - nx * size, y - ny * size); ctx.line_to(x + nx * size, y + ny * size)
    ctx.stroke()
    ctx.move_to(*a); ctx.line_to(*b)
    ctx.set_line_width(1.2)
    ctx.stroke()
    ctx.restore()


def button_eye(pen, x, y, r, color, closed=False):
    if closed:
        pen.ctx.save(); pen.ctx.set_source_rgb(*INK); pen.ctx.set_line_width(3)
        pen.ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        pen.ctx.move_to(x - r, y); pen.ctx.curve_to(x - r * 0.4, y + r * 0.6, x + r * 0.4, y + r * 0.6, x + r, y)
        pen.ctx.stroke(); pen.ctx.restore()
        return
    pen.shape(lambda c: ellipse(c, x, y, r, r), color, rim=False, volume=False, light_dir=(-2, 2))
    pen.ctx.save(); pen.ctx.set_source_rgba(*lighter(color, 0.3), 0.9); pen.ctx.set_line_width(1.5)
    pen.ctx.arc(x, y, r * 0.72, 0, math.tau); pen.ctx.stroke(); pen.ctx.restore()
    for hx, hy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        pen.dot(x + hx * r * 0.28, y + hy * r * 0.28, r * 0.13, INK)
    pen.ctx.save(); pen.ctx.set_source_rgba(*lighter(INK, 0.6), 1); pen.ctx.set_line_width(1.4)
    pen.ctx.move_to(x - r * 0.28, y - r * 0.28); pen.ctx.line_to(x + r * 0.28, y + r * 0.28)
    pen.ctx.move_to(x + r * 0.28, y - r * 0.28); pen.ctx.line_to(x - r * 0.28, y + r * 0.28); pen.ctx.stroke(); pen.ctx.restore()
    pen.dot(x - r * 0.45, y - r * 0.5, r * 0.16, (1, 1, 1), 0.8)


def x_eye(pen, x, y, r):
    ctx = pen.ctx
    ctx.save(); ctx.set_source_rgb(*INK); ctx.set_line_width(3.2); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(x - r, y - r); ctx.line_to(x + r, y + r); ctx.move_to(x + r, y - r); ctx.line_to(x - r, y + r)
    ctx.stroke(); ctx.restore()


def pin(pen, x0, y0, x1, y1, ball):
    pen.ctx.save(); pen.ctx.set_source_rgb(*hexc("#c9d2dc")); pen.ctx.set_line_width(2.2)
    pen.ctx.set_line_cap(cairo.LINE_CAP_ROUND); pen.ctx.move_to(x0, y0); pen.ctx.line_to(x1, y1); pen.ctx.stroke(); pen.ctx.restore()
    pen.shape(lambda c: ellipse(c, x1, y1, 5.5, 5.5), ball, rim=False, highlight=True, volume=False, light_dir=(-1.5, 1.5))


def sewn_mouth(pen, x0, x1, y, count=4, curve=2.0):
    ctx = pen.ctx
    ctx.save(); ctx.set_source_rgb(*INK); ctx.set_line_width(2.0); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(x0, y); ctx.curve_to(x0 + (x1 - x0) * 0.3, y + curve, x0 + (x1 - x0) * 0.7, y + curve, x1, y); ctx.stroke()
    for i in range(count):
        t = (i + 0.5) / count
        x = x0 + (x1 - x0) * t
        yy = y + curve * 0.75 * math.sin(math.pi * t)
        ctx.move_to(x - 1.0, yy - 3.2); ctx.line_to(x + 1.0, yy + 3.2)
    ctx.stroke(); ctx.restore()


def eye_hero(pen, x, y, r, closed=False, iris=(0.2, 0.15, 0.1), brow=None, glow=None):
    """Ojo de ilustración: almendra, iris de color, brillo, párpado y ceja."""
    ctx = pen.ctx
    if closed:
        ctx.save(); ctx.set_source_rgb(*INK); ctx.set_line_width(2.4); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.move_to(x - r, y + 1); ctx.curve_to(x - r * 0.3, y + r * 0.5, x + r * 0.4, y + r * 0.5, x + r * 1.05, y)
        ctx.stroke(); ctx.restore()
    else:
        def almond(c):
            c.move_to(x - r, y + 1)
            c.curve_to(x - r * 0.5, y - r * 0.9, x + r * 0.6, y - r * 0.9, x + r * 1.05, y - 0.5)
            c.curve_to(x + r * 0.5, y + r * 0.75, x - r * 0.5, y + r * 0.75, x - r, y + 1)
            c.close_path()
        ctx.save(); almond(ctx); ctx.set_source_rgb(*INK); ctx.set_line_width(2.4); ctx.stroke_preserve()
        ctx.set_source_rgb(*(glow or (0.97, 0.95, 0.9))); ctx.fill(); ctx.restore()
        ctx.save(); almond(ctx); ctx.clip()
        if glow:
            pen.glow(x + r * 0.25, y, r * 2.2, glow, 0.9)
            pen.dot(x + r * 0.25, y, r * 0.38, (1, 1, 1))
        else:
            pen.dot(x + r * 0.28, y - 0.2, r * 0.62, iris)
            pen.dot(x + r * 0.32, y - 0.2, r * 0.32, INK)
            pen.dot(x + r * 0.08, y - r * 0.3, r * 0.17, (1, 1, 1))
        ctx.restore()
        # párpado de arriba, más grueso
        ctx.save(); ctx.set_source_rgb(*INK); ctx.set_line_width(3.2); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.move_to(x - r * 1.05, y + 1); ctx.curve_to(x - r * 0.5, y - r * 0.95, x + r * 0.6, y - r * 0.95, x + r * 1.1, y - 0.5)
        ctx.stroke(); ctx.restore()
    if brow:
        ctx.save(); ctx.set_source_rgb(*brow[2]); ctx.set_line_width(brow[3] if len(brow) > 3 else 4)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.move_to(*brow[0]); ctx.line_to(*brow[1]); ctx.stroke(); ctx.restore()


# ------------------------------------------------------------------ estilo A: muñecos vudú de trapo

THREAD = hexc("#efe3c8")


def doll_fabric(color):
    # Tela del color del jugador, algo desaturada para que no parezca plástico.
    return mix(color, hexc("#b9a38a"), 0.22)


def vudu_mago(color):
    cloth = doll_fabric(color)
    hat = hexc("#3a2c66")
    robe = hexc("#2b2442")
    staff = hexc("#6b4a3a")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 226), (hx + 1, 266)], 15, cloth)
            pen.shape(lambda c: rounded_poly(c, [(foot_x - 15, 268), (foot_x + 16, 268), (foot_x + 18, 284), (foot_x - 15, 284)], 6), hexc("#3b2a35"))
            stitches(pen, [(hx - 7, 258), (hx + 8, 258)], THREAD, 2.5, 2.5, 1.6)
        return draw

    def body(pen, blink):
        def gown(c):
            c.move_to(136, 146); c.line_to(190, 146)
            c.curve_to(200, 180, 210, 228, 216, 258)
            for i in range(5):
                c.line_to(216 - (i + 0.5) * 21, 252 if i % 2 == 0 else 262)
            c.line_to(108, 258)
            c.curve_to(114, 222, 124, 178, 136, 146)
            c.close_path()
        pen.shape(gown, robe, texture=fabric)
        # pechera de tela del muñeco con costura en cruz
        pen.shape(lambda c: (c.move_to(150, 148), c.line_to(178, 148), c.line_to(170, 206), c.line_to(158, 206), c.close_path()), cloth, texture=fabric)
        cross_seam(pen, (164, 152), (164, 202), 6, 3.0)
        # cinturón de cuerda con nudo y botón de brasa
        pen.line([(122, 214), (206, 210)], 5, hexc("#b08a5a"))
        pen.shape(lambda c: ellipse(c, 186, 215, 7, 7), EMBER, rim=False, highlight=True)
        # parche
        pen.shape(lambda c: rounded_poly(c, [(126, 232), (148, 230), (150, 250), (124, 252)], 3), mix(robe, EMBER, 0.35), rim=False)
        stitches(pen, [(126, 232), (148, 230), (150, 250), (124, 252), (126, 232)], THREAD, 2.4, 2.4, 1.4)

    def head(pen, blink):
        pen.shape(lambda c: ellipse(c, 166, 110, 40, 37), cloth, texture=fabric)
        cross_seam(pen, (142, 84), (136, 132), 5, 3.2)
        if blink:
            button_eye(pen, 186, 106, 9, hexc("#2a2238"), closed=True)
        else:
            button_eye(pen, 186, 106, 9, hexc("#2a2238"))
        x_eye(pen, 162, 107, 5.5)
        sewn_mouth(pen, 160, 194, 128, 5, 2.5)
        pin(pen, 146, 118, 122, 110, hexc("#7dd35a"))
        # sombrero alto doblado, con parche y estrellas
        pen.shape(lambda c: ellipse(c, 162, 80, 60, 13), hat, texture=fabric)
        cone = lambda c: (c.move_to(124, 78), c.curve_to(128, 40, 150, 16, 136, -2 + 8),
                          c.curve_to(176, 10, 198, 44, 200, 76), c.close_path())
        pen.shape(cone, hat, texture=fabric)
        pen.shape(lambda c: rounded_poly(c, [(158, 38), (176, 36), (178, 52), (160, 54)], 2), mix(hat, EMBER, 0.45), rim=False)
        stitches(pen, [(158, 38), (176, 36), (178, 52), (160, 54), (158, 38)], THREAD, 2, 2, 1.2)
        base.star(pen.ctx, 146, 54, 5, hexc("#ffd27a"))
        pen.shape(lambda c: rounded_poly(c, [(126, 66), (198, 64), (199, 76), (125, 78)], 3), EMBER, rim=False)

    def arm_back(pen, blink):
        pen.line([(118, 262), (102, 60)], 7, staff)
        for k in range(3):
            pen.ctx.save(); pen.ctx.set_source_rgb(*THREAD); pen.ctx.set_line_width(1.6)
            pen.ctx.move_to(96, 72 + k * 4); pen.ctx.line_to(110, 70 + k * 4); pen.ctx.stroke(); pen.ctx.restore()
        pen.glow(101, 50, 30, EMBER, 0.75)
        pen.shape(lambda c: (c.move_to(101, 30), c.curve_to(114, 42, 112, 58, 101, 62), c.curve_to(90, 58, 88, 42, 101, 30), c.close_path()), hexc("#ffb347"), rim=False)
        pen.dot(101, 50, 4, (1, 1, 0.85))
        pen.line([(140, 164), (124, 206)], 16, cloth)
        pen.shape(lambda c: ellipse(c, 120, 214, 10, 10), cloth, texture=fabric)

    def arm_front(pen, blink):
        pen.line([(188, 166), (200, 206)], 16, cloth)
        stitches(pen, [(192, 186), (203, 183)], THREAD, 2.4, 2, 1.6)
        pen.shape(lambda c: ellipse(c, 202, 214, 10, 10), cloth, texture=fabric)

    return {"leg_back": (leg(150, 152), (150, 226)), "leg_front": (leg(172, 176), (172, 226)),
            "arm_back": (arm_back, (140, 164)), "body": (body, FEET), "head": (head, (164, 146)), "arm_front": (arm_front, (188, 166))}


def vudu_trol(color):
    cloth = doll_fabric(color)
    rope = hexc("#b08a5a")
    hide = hexc("#4b3a3e")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 230), (hx + 2, 264)], 24, cloth)
            pen.shape(lambda c: ellipse(c, foot_x, 274, 21, 11), cloth, texture=fabric)
            cross_seam(pen, (foot_x - 10, 268), (foot_x + 12, 268), 4, 2.5)
        return draw

    def body(pen, blink):
        pen.shape(lambda c: ellipse(c, 160, 196, 60, 54), cloth, texture=fabric)
        cross_seam(pen, (168, 146), (176, 244), 8, 3.4)
        # taparrabos de cuero con cuerda
        pen.shape(lambda c: rounded_poly(c, [(108, 226), (214, 226), (204, 254), (116, 254)], 8), hide, texture=burlap)
        pen.line([(106, 226), (214, 226)], 6, rope)
        pen.shape(lambda c: (c.move_to(152, 250), c.line_to(178, 250), c.line_to(170, 272), c.line_to(158, 272), c.close_path()), hide)
        # parche en la barriga
        pen.shape(lambda c: rounded_poly(c, [(130, 178), (154, 176), (156, 198), (128, 200)], 3), mix(cloth, hexc("#3b2a35"), 0.35), rim=False, texture=burlap)
        stitches(pen, [(130, 178), (154, 176), (156, 198), (128, 200), (130, 178)], THREAD, 2.4, 2.2, 1.4)

    def head(pen, blink):
        # orejas puntiagudas
        pen.shape(lambda c: (c.move_to(130, 120), c.line_to(96, 96), c.line_to(124, 140), c.close_path()), cloth, texture=fabric)
        pen.shape(lambda c: ellipse(c, 168, 124, 42, 36), cloth, texture=fabric)
        # pelo de lana
        pen.shape(lambda c: base._cloud(c, [(140, 92, 12), (156, 84, 13), (174, 84, 12), (190, 92, 10)]), hexc("#e2572d"), rim=False)
        # mandíbula con colmillos de hueso
        pen.shape(lambda c: ellipse(c, 182, 142, 30, 17), lighter(cloth, 0.1), texture=fabric)
        for tx in (172, 194):
            pen.shape(lambda c, tx=tx: (c.move_to(tx - 5, 142), c.curve_to(tx - 4, 134, tx + 1, 130, tx + 1, 126), c.curve_to(tx + 5, 132, tx + 6, 137, tx + 5, 142), c.close_path()), hexc("#efe6d0"), rim=False, volume=False)
        sewn_mouth(pen, 170, 200, 150, 4, 1.5)
        if blink:
            button_eye(pen, 190, 114, 7.5, hexc("#2a2238"), closed=True)
        else:
            button_eye(pen, 190, 114, 7.5, hexc("#2a2238"))
        x_eye(pen, 166, 116, 4.5)
        pen.line([(158, 102), (178, 108)], 5, darker(cloth, 0.5), outline=False, shade=False)
        pin(pen, 150, 112, 128, 92, hexc("#7dd35a"))
        pin(pen, 196, 100, 214, 82, hexc("#ffd27a"))

    def arm_back(pen, blink):
        pen.line([(124, 168), (112, 216)], 25, darker(cloth, 0.92))
        pen.shape(lambda c: ellipse(c, 112, 226, 16, 15), darker(cloth, 0.92), texture=fabric)

    def arm_front(pen, blink):
        pen.line([(196, 170), (208, 216)], 25, cloth)
        pen.line([(200, 196), (212, 194)], 4, rope, outline=False, shade=False)
        pen.shape(lambda c: ellipse(c, 210, 226, 16, 15), cloth, texture=fabric)
        cross_seam(pen, (200, 220), (218, 230), 3, 2.4)

    return {"leg_back": (leg(144, 146), (144, 230)), "leg_front": (leg(178, 182), (178, 230)),
            "arm_back": (arm_back, (124, 168)), "body": (body, FEET), "head": (head, (164, 156)), "arm_front": (arm_front, (196, 170))}


def vudu_gnomo(color):
    cloth = doll_fabric(color)
    leather = hexc("#5a3b33")
    brass = hexc("#d9a648")
    beard = hexc("#ece4d4")
    metal = hexc("#b9c3d3")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 240), (hx, 266)], 13, cloth)
            pen.shape(lambda c: rounded_poly(c, [(foot_x - 13, 268), (foot_x + 17, 268), (foot_x + 18, 284), (foot_x - 13, 284)], 6), leather)
        return draw

    def body(pen, blink):
        pen.shape(lambda c: rounded_poly(c, [(132, 178), (192, 178), (198, 250), (124, 250)], 14), cloth, texture=fabric)
        pen.shape(lambda c: rounded_poly(c, [(148, 194), (198, 194), (200, 250), (150, 250)], 8), leather, texture=burlap)
        stitches(pen, [(152, 198), (194, 198), (196, 246)], THREAD, 2.4, 2.2, 1.4)
        pen.shape(lambda c: rounded_poly(c, [(160, 214), (186, 214), (186, 232), (160, 232)], 3), darker(leather, 0.8), rim=False)
        # engranaje cosido
        gear(pen, 132, 222, 10, metal)

    def head(pen, blink):
        pen.shape(lambda c: ellipse(c, 166, 138, 42, 40), cloth, texture=fabric)
        cross_seam(pen, (140, 112), (134, 160), 5, 3)
        # barba de lana
        pen.shape(lambda c: base._cloud(c, [(150, 168, 15), (168, 180, 19), (190, 168, 15), (180, 156, 12), (158, 158, 12)]), beard, texture=fabric)
        pen.shape(lambda c: ellipse(c, 202, 142, 11, 10), mix(cloth, hexc("#ef6b5f"), 0.5), rim=False)
        if blink:
            button_eye(pen, 186, 130, 7.5, hexc("#2a2238"), closed=True)
        else:
            button_eye(pen, 186, 130, 7.5, hexc("#2a2238"))
        # gafas de latón en la frente
        pen.line([(122, 110), (208, 104)], 7, leather)
        for gx in (166, 192):
            pen.shape(lambda c, gx=gx: ellipse(c, gx, 104, 13, 12), brass, rim=False, highlight=True)
            pen.shape(lambda c, gx=gx: ellipse(c, gx, 104, 8, 7), hexc("#7fe3f0"), rim=False, outline=False, volume=False)
            pen.dot(gx - 3, 101, 2.4, (1, 1, 1))
        # gorro de cuero con remiendo
        pen.shape(lambda c: (c.move_to(124, 104), c.curve_to(126, 74, 156, 62, 180, 66), c.curve_to(204, 70, 212, 88, 208, 102), c.close_path()), leather, texture=burlap)
        stitches(pen, [(138, 80), (196, 78)], THREAD, 2.2, 2.2, 1.4)
        pin(pen, 146, 92, 128, 70, hexc("#4fb0ff"))

    def arm_back(pen, blink):
        pen.line([(138, 192), (130, 228)], 14, darker(cloth, 0.9))
        pen.shape(lambda c: ellipse(c, 129, 235, 9, 9), darker(cloth, 0.9), texture=fabric)

    def arm_front(pen, blink):
        pen.line([(188, 194), (198, 226)], 14, cloth)
        pen.line([(200, 234), (230, 202)], 7, metal)
        pen.shape(lambda c: (c.arc(234, 197, 10, 0, math.tau), c.close_path()), metal, rim=False)
        pen.dot(238, 193, 5, INK)
        pen.shape(lambda c: ellipse(c, 199, 234, 9, 9), cloth, texture=fabric)

    return {"leg_back": (leg(150, 152), (150, 240)), "leg_front": (leg(172, 177), (172, 240)),
            "arm_back": (arm_back, (138, 192)), "body": (body, FEET), "head": (head, (164, 178)), "arm_front": (arm_front, (188, 194))}


def gear(pen, x, y, r, color):
    def path(c):
        teeth = 8
        for i in range(teeth * 2):
            a = i * math.pi / teeth
            rr = r if i % 2 == 0 else r * 0.74
            c.line_to(x + math.cos(a) * rr, y + math.sin(a) * rr)
        c.close_path()
    pen.shape(path, color, rim=False)
    pen.dot(x, y, r * 0.3, INK)


def vudu_nigro(color):
    sack = mix(doll_fabric(color), hexc("#8a7a62"), 0.35)
    cloak = mix(color, hexc("#221a30"), 0.72)
    bone = hexc("#ece4d2")
    soul = hexc("#7dffb0")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 240), (hx, 268)], 11, sack)
            pen.shape(lambda c: ellipse(c, foot_x, 277, 13, 7.5), hexc("#2a1f3a"))
        return draw

    def body(pen, blink):
        def robe(c):
            c.move_to(134, 140); c.line_to(190, 140)
            c.curve_to(202, 186, 210, 228, 214, 262)
            for i in range(6):
                c.line_to(214 - (i + 0.5) * 17, 252 if i % 2 == 0 else 264)
            c.line_to(108, 262)
            c.curve_to(114, 222, 122, 180, 134, 140)
            c.close_path()
        pen.shape(robe, cloak, texture=burlap)
        pen.line([(128, 204), (198, 198)], 5, hexc("#8a6a7a"), outline=False)
        cross_seam(pen, (160, 146), (156, 196), 5, 3, lighter(cloak, 0.4))
        pen.shape(lambda c: ellipse(c, 178, 212, 7, 8), bone, rim=False)
        pen.glow(112, 176, 22, soul, 0.45)

    def head(pen, blink):
        hood = lambda c: (c.move_to(116, 148), c.curve_to(106, 92, 138, 56, 180, 64), c.curve_to(218, 74, 220, 124, 210, 152), c.close_path())
        pen.shape(hood, cloak, texture=burlap)
        pen.shape(lambda c: (c.move_to(130, 66), c.curve_to(118, 52, 102, 58, 94, 44), c.curve_to(116, 48, 136, 54, 152, 60), c.close_path()), cloak)
        # cara de saco con ojos de botón verdes y boca cosida
        pen.shape(lambda c: ellipse(c, 178, 114, 27, 29), sack, texture=burlap)
        cross_seam(pen, (166, 90), (162, 138), 5, 2.6)
        if blink:
            button_eye(pen, 190, 110, 7, hexc("#2a2238"), closed=True)
            button_eye(pen, 170, 110, 6, hexc("#2a2238"), closed=True)
        else:
            pen.glow(190, 110, 14, soul, 0.75)
            button_eye(pen, 190, 110, 7, hexc("#3fae78"))
            button_eye(pen, 170, 110, 6, hexc("#3fae78"))
        sewn_mouth(pen, 168, 198, 130, 5, 1.0)
        pin(pen, 200, 96, 222, 82, hexc("#b264ff"))

    def arm_back(pen, blink):
        pen.line([(138, 160), (130, 206)], 18, darker(cloak, 0.85))
        pen.shape(lambda c: ellipse(c, 129, 214, 7, 8), bone, rim=False)

    def arm_front(pen, blink):
        pen.line([(186, 162), (196, 204)], 18, cloak)
        pen.shape(lambda c: ellipse(c, 198, 212, 7, 8), bone, rim=False)
        pen.glow(208, 204, 18, soul, 0.55)
        pen.dot(208, 204, 4, lighter(soul, 0.5))

    return {"leg_back": (leg(150, 154), (150, 240)), "leg_front": (leg(170, 175), (170, 240)),
            "arm_back": (arm_back, (138, 160)), "body": (body, FEET), "head": (head, (164, 146)), "arm_front": (arm_front, (186, 162))}


# ------------------------------------------------------------------ estilo B: héroes ilustrados

SKIN_H = hexc("#e9b58f")


def heroe_mago(color):
    mantle = color
    robe = hexc("#2a2238")
    hair = hexc("#ff7a33")
    staff = hexc("#5b3a2e")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 214), (hx + 2, 266)], 12, hexc("#3a3048"))
            pen.shape(lambda c: rounded_poly(c, [(foot_x - 11, 266), (foot_x + 16, 268), (foot_x + 16, 283), (foot_x - 11, 283)], 5), hexc("#4a3428"))
        return draw

    def body(pen, blink):
        # túnica oscura larga
        pen.shape(lambda c: rounded_poly(c, [(144, 120), (184, 120), (200, 240), (128, 240)], 8), robe, texture=fabric)
        # capa con capucha caída, del color del jugador
        def cape(c):
            c.move_to(142, 118); c.curve_to(118, 150, 108, 210, 112, 250)
            c.curve_to(126, 244, 136, 252, 146, 246); c.curve_to(150, 200, 158, 150, 168, 122); c.close_path()
        pen.shape(cape, mantle, texture=fabric)
        pen.shape(lambda c: ellipse(c, 156, 120, 22, 9), darker(mantle, 0.85))
        # cinto con bolsa y broche de brasa
        pen.line([(142, 184), (192, 182)], 6, hexc("#6b4a3a"))
        pen.shape(lambda c: rounded_poly(c, [(176, 186), (192, 186), (192, 204), (176, 204)], 4), hexc("#6b4a3a"), rim=False)
        pen.shape(lambda c: (c.move_to(170, 122), c.line_to(178, 130), c.line_to(170, 138), c.line_to(162, 130), c.close_path()), EMBER, rim=False, highlight=True)
        # bordado de la túnica
        pen.ctx.save(); pen.ctx.set_source_rgba(*EMBER, 0.8); pen.ctx.set_line_width(2)
        pen.ctx.move_to(166, 140); pen.ctx.line_to(170, 236); pen.ctx.stroke(); pen.ctx.restore()

    def head(pen, blink):
        pen.shape(lambda c: rounded_poly(c, [(160, 104), (174, 104), (174, 122), (160, 122)], 4), darker(SKIN_H, 0.9), rim=False)
        def face(c):
            c.move_to(148, 70); c.curve_to(150, 50, 186, 46, 192, 68)
            c.curve_to(196, 80, 194, 90, 190, 98); c.curve_to(184, 110, 170, 114, 160, 108)
            c.curve_to(150, 102, 146, 86, 148, 70); c.close_path()
        pen.shape(face, SKIN_H)
        eye_hero(pen, 182, 80, 5.5, closed=blink, iris=hexc("#c4581e"), brow=((176, 70), (190, 68), hexc("#b8431c"), 3.2))
        pen.ctx.save(); pen.ctx.set_source_rgba(*darker(SKIN_H, 0.6), 1); pen.ctx.set_line_width(2)
        pen.ctx.move_to(190, 84); pen.ctx.line_to(194, 92); pen.ctx.line_to(190, 93); pen.ctx.stroke()
        pen.ctx.move_to(180, 100); pen.ctx.line_to(188, 99); pen.ctx.stroke(); pen.ctx.restore()
        # pelo de llama
        def flame_hair(c):
            c.move_to(146, 84); c.curve_to(132, 70, 138, 52, 130, 36)
            c.curve_to(144, 42, 146, 30, 152, 22); c.curve_to(158, 34, 166, 24, 174, 14)
            c.curve_to(176, 30, 186, 30, 196, 26); c.curve_to(194, 40, 200, 50, 194, 62)
            c.curve_to(184, 56, 168, 58, 158, 66); c.curve_to(156, 74, 152, 80, 146, 84); c.close_path()
        pen.glow(166, 44, 40, EMBER, 0.35)
        pen.shape(flame_hair, hair, light_dir=(-3, 4))
        pen.shape(lambda c: (c.move_to(152, 60), c.curve_to(150, 48, 156, 40, 160, 32), c.curve_to(164, 44, 172, 40, 176, 32), c.curve_to(176, 46, 168, 54, 152, 60), c.close_path()), hexc("#ffd27a"), outline=False, rim=False, volume=False)

    def arm_back(pen, blink):
        pen.line([(122, 262), (108, 54)], 6, staff)
        pen.glow(107, 44, 30, EMBER, 0.8)
        pen.shape(lambda c: (c.move_to(107, 24), c.line_to(117, 42), c.line_to(107, 60), c.line_to(97, 42), c.close_path()), hexc("#ffb347"), rim=False, highlight=True)
        pen.line([(146, 134), (124, 180)], 12, darker(mantle, 0.85))
        pen.shape(lambda c: ellipse(c, 120, 186, 7, 7), SKIN_H, rim=False)

    def arm_front(pen, blink):
        pen.line([(180, 134), (196, 176)], 12, robe)
        pen.line([(193, 168), (199, 182)], 13, darker(mantle, 0.9), outline=False)
        pen.shape(lambda c: ellipse(c, 199, 186, 7, 7), SKIN_H, rim=False)
        pen.glow(204, 188, 14, EMBER, 0.6)

    return {"leg_back": (leg(154, 156), (154, 214)), "leg_front": (leg(172, 176), (172, 214)),
            "arm_back": (arm_back, (146, 134)), "body": (body, FEET), "head": (head, (166, 116)), "arm_front": (arm_front, (180, 134))}


def heroe_trol(color):
    skin = hexc("#6f8f7f")
    paint = color
    hide = hexc("#4b3a3e")
    metal = hexc("#9aa6b4")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 222), (hx + 4, 264)], 24, skin)
            pen.shape(lambda c: ellipse(c, foot_x, 274, 21, 10), darker(skin, 0.9))
            pen.line([(hx - 10, 246), (hx + 12, 246)], 4, paint, outline=False, shade=False)
        return draw

    def body(pen, blink):
        # torso enorme encorvado
        def torso(c):
            c.move_to(124, 136); c.curve_to(150, 112, 200, 116, 212, 148)
            c.curve_to(222, 180, 212, 222, 196, 234); c.line_to(124, 234)
            c.curve_to(108, 210, 104, 166, 124, 136); c.close_path()
        pen.shape(torso, skin)
        # faja cruzada del color del jugador
        pen.line([(134, 140), (200, 216)], 14, paint)
        for k in range(3):
            pen.line([(176 + k * 8, 150 + k * 3), (182 + k * 8, 170 + k * 2)], 4, paint, outline=False, shade=False)
        # cinturón y taparrabos
        pen.shape(lambda c: rounded_poly(c, [(118, 218), (206, 218), (200, 244), (124, 244)], 8), hide, texture=burlap)
        pen.shape(lambda c: rounded_poly(c, [(150, 238), (180, 238), (174, 266), (156, 266)], 4), paint, texture=fabric)
        pen.shape(lambda c: ellipse(c, 162, 224, 9, 8), metal, rim=False, highlight=True)
        # hombrera de hueso
        pen.shape(lambda c: (c.move_to(118, 132), c.curve_to(124, 112, 156, 108, 162, 128), c.curve_to(148, 140, 128, 144, 118, 132), c.close_path()), hexc("#d8cdb6"))
        for sx in (128, 142):
            pen.shape(lambda c, sx=sx: (c.move_to(sx, 120), c.line_to(sx + 4, 104), c.line_to(sx + 8, 120), c.close_path()), hexc("#efe6d0"), rim=False)

    def head(pen, blink):
        # cabeza grande, baja y adelantada (encorvado)
        pen.shape(lambda c: (c.move_to(172, 98), c.line_to(142, 74), c.line_to(176, 88), c.close_path()), skin)
        pen.shape(lambda c: ellipse(c, 194, 100, 32, 28), skin)
        pen.shape(lambda c: ellipse(c, 204, 124, 24, 14), lighter(skin, 0.1))
        for tx in (192, 214):
            pen.shape(lambda c, tx=tx: (c.move_to(tx - 4, 126), c.curve_to(tx - 3, 116, tx + 1, 110, tx + 2, 104), c.curve_to(tx + 5, 112, tx + 5, 120, tx + 4, 126), c.close_path()), hexc("#efe6d0"), rim=False, volume=False)
        pen.ctx.save(); pen.ctx.set_source_rgb(*INK); pen.ctx.set_line_width(2.4); pen.ctx.move_to(196, 130); pen.ctx.line_to(216, 128); pen.ctx.stroke(); pen.ctx.restore()
        eye_hero(pen, 208, 96, 5.2, closed=blink, iris=hexc("#ffcc44"), brow=((196, 86), (218, 90), darker(skin, 0.45), 5.5))
        pen.line([(178, 100), (192, 104)], 4, paint, outline=False, shade=False)
        pen.line([(180, 110), (192, 112)], 4, paint, outline=False, shade=False)
        # cresta
        pen.shape(lambda c: (c.move_to(168, 88), c.curve_to(168, 64, 190, 56, 206, 72), c.curve_to(194, 72, 182, 78, 168, 88), c.close_path()), hexc("#e2572d"))

    def arm_back(pen, blink):
        pen.line([(130, 148), (114, 196), (112, 228)], 22, darker(skin, 0.9))
        pen.shape(lambda c: ellipse(c, 112, 238, 15, 14), darker(skin, 0.9))

    def arm_front(pen, blink):
        pen.line([(196, 150), (214, 196), (216, 226)], 24, skin)
        pen.line([(208, 186), (222, 184)], 9, metal, outline=True, shade=False)
        pen.shape(lambda c: ellipse(c, 218, 236, 16, 15), skin)

    return {"leg_back": (leg(144, 146), (144, 222)), "leg_front": (leg(180, 186), (180, 222)),
            "arm_back": (arm_back, (130, 148)), "body": (body, FEET), "head": (head, (176, 118)), "arm_front": (arm_front, (196, 150))}


def heroe_gnomo(color):
    coat = color
    leather = hexc("#5a3b33")
    brass = hexc("#d9a648")
    beard = hexc("#ece4d4")
    metal = hexc("#9fb0c2")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 238), (hx, 266)], 11, hexc("#3a3048"))
            pen.shape(lambda c: rounded_poly(c, [(foot_x - 12, 266), (foot_x + 16, 267), (foot_x + 17, 283), (foot_x - 12, 283)], 6), leather)
        return draw

    def body(pen, blink):
        # mochila de vapor detrás
        pen.shape(lambda c: rounded_poly(c, [(108, 166), (138, 166), (140, 236), (106, 236)], 8), brass, texture=None)
        pen.line([(116, 166), (114, 138)], 9, metal)
        pen.glow(114, 128, 16, hexc("#d6d0e0"), 0.5)
        gear(pen, 122, 204, 12, metal)
        # abrigo del color del jugador
        pen.shape(lambda c: rounded_poly(c, [(134, 172), (190, 172), (198, 248), (126, 248)], 12), coat, texture=fabric)
        pen.shape(lambda c: rounded_poly(c, [(156, 186), (194, 186), (196, 246), (158, 246)], 6), leather, texture=burlap)
        pen.line([(130, 222), (196, 220)], 5, darker(leather, 0.7))
        pen.shape(lambda c: rounded_poly(c, [(166, 212), (182, 212), (182, 228), (166, 228)], 3), brass, rim=False)

    def head(pen, blink):
        pen.shape(lambda c: ellipse(c, 168, 138, 34, 34), SKIN_H)
        pen.shape(lambda c: base._cloud(c, [(150, 162, 14), (166, 174, 17), (186, 164, 13), (178, 152, 11), (156, 152, 11)]), beard)
        pen.shape(lambda c: ellipse(c, 198, 140, 10, 9), hexc("#e8836a"), rim=False)
        eye_hero(pen, 184, 128, 5, closed=blink, iris=hexc("#3f8fd6"), brow=((176, 118), (192, 117), beard, 4))
        # gorro de aviador y gafas
        pen.shape(lambda c: (c.move_to(132, 126), c.curve_to(130, 96, 160, 88, 184, 92), c.curve_to(204, 96, 208, 112, 204, 120), c.line_to(140, 132), c.close_path()), leather, texture=burlap)
        pen.line([(132, 118), (206, 110)], 6, darker(leather, 0.7))
        for gx in (164, 190):
            pen.shape(lambda c, gx=gx: ellipse(c, gx, 108, 11, 10), brass, rim=False, highlight=True)
            pen.shape(lambda c, gx=gx: ellipse(c, gx, 108, 6.5, 6), hexc("#7fe3f0"), rim=False, outline=False, volume=False)
        pen.shape(lambda c: ellipse(c, 140, 134, 8, 12), leather)

    def arm_back(pen, blink):
        pen.line([(140, 186), (132, 222)], 12, darker(coat, 0.85))
        pen.shape(lambda c: ellipse(c, 131, 229, 7.5, 7.5), SKIN_H, rim=False)

    def arm_front(pen, blink):
        pen.line([(186, 188), (196, 220)], 12, coat)
        pen.line([(198, 228), (228, 196)], 7, metal)
        pen.shape(lambda c: (c.arc(232, 191, 10, 0, math.tau), c.close_path()), metal, rim=False)
        pen.dot(236, 187, 5, INK)
        pen.shape(lambda c: ellipse(c, 197, 228, 7.5, 7.5), SKIN_H, rim=False)

    return {"leg_back": (leg(152, 154), (152, 238)), "leg_front": (leg(172, 176), (172, 238)),
            "arm_back": (arm_back, (140, 186)), "body": (body, FEET), "head": (head, (166, 170)), "arm_front": (arm_front, (186, 188))}


def heroe_nigro(color):
    robe = mix(color, hexc("#1e1828"), 0.78)
    trim = color
    bone = hexc("#e8e0cc")
    soul = hexc("#7dffb0")

    def leg(hx, foot_x):
        def draw(pen, blink):
            pen.line([(hx, 230), (hx, 268)], 9, hexc("#2a1f3a"))
            pen.shape(lambda c: ellipse(c, foot_x, 277, 12, 6.5), hexc("#2a1f3a"))
        return draw

    def body(pen, blink):
        def gown(c):
            c.move_to(144, 112); c.line_to(184, 112)
            c.curve_to(198, 170, 208, 220, 214, 262)
            for i in range(7):
                c.line_to(214 - (i + 0.5) * 15, 252 if i % 2 == 0 else 266)
            c.line_to(110, 262)
            c.curve_to(118, 210, 130, 160, 144, 112)
            c.close_path()
        pen.shape(gown, robe, texture=fabric)
        pen.line([(160, 116), (152, 258)], 7, trim, outline=False)
        pen.line([(136, 186), (194, 182)], 5, trim, outline=False)
        for k in range(3):
            pen.shape(lambda c, k=k: ellipse(c, 186 - k * 6, 196 + k * 12, 4.5, 5), bone, rim=False, volume=False)

    def head(pen, blink):
        # capucha alta y afilada
        hood = lambda c: (c.move_to(130, 122), c.curve_to(124, 82, 140, 40, 172, 34), c.curve_to(200, 42, 210, 84, 206, 122), c.close_path())
        pen.shape(hood, robe, texture=fabric)
        pen.shape(lambda c: (c.move_to(150, 40), c.curve_to(144, 20, 130, 18, 122, 8), c.curve_to(146, 10, 162, 22, 168, 36), c.close_path()), robe)
        # máscara de hueso
        def mask(c):
            c.move_to(164, 66); c.curve_to(176, 56, 198, 60, 200, 78)
            c.curve_to(202, 94, 196, 108, 186, 112); c.curve_to(176, 114, 166, 104, 164, 92); c.close_path()
        pen.shape(mask, bone, light_dir=(-3, 3))
        pen.shape(lambda c: ellipse(c, 186, 82, 6.5, 5), INK, rim=False, outline=False, volume=False, shade=False)
        pen.shape(lambda c: ellipse(c, 171, 83, 5, 4.5), INK, rim=False, outline=False, volume=False, shade=False)
        if not blink:
            pen.glow(186, 82, 12, soul, 0.9)
            pen.dot(187, 82, 2.8, lighter(soul, 0.5))
            pen.glow(171, 83, 10, soul, 0.8)
            pen.dot(172, 83, 2.4, lighter(soul, 0.5))
        for k in range(4):
            pen.ctx.save(); pen.ctx.set_source_rgb(*INK); pen.ctx.set_line_width(1.6)
            pen.ctx.move_to(176 + k * 4.5, 100); pen.ctx.line_to(176 + k * 4.5, 107); pen.ctx.stroke(); pen.ctx.restore()

    def arm_back(pen, blink):
        pen.line([(146, 130), (132, 178)], 14, darker(robe, 0.85))
        pen.line([(132, 182), (124, 196)], 4, bone, outline=True, shade=False)

    def arm_front(pen, blink):
        pen.line([(182, 130), (200, 172)], 14, robe)
        pen.line([(198, 166), (202, 176)], 15, trim, outline=False)
        # mano huesuda con farol de almas
        pen.line([(202, 180), (206, 192)], 4, bone, outline=True, shade=False)
        pen.line([(206, 192), (206, 202)], 2, metal_dark(), outline=False, shade=False)
        pen.glow(206, 214, 22, soul, 0.6)
        pen.shape(lambda c: rounded_poly(c, [(198, 202), (214, 202), (216, 226), (196, 226)], 4), hexc("#2a3a34"), rim=False)
        pen.shape(lambda c: rounded_poly(c, [(201, 206), (211, 206), (212, 222), (200, 222)], 3), soul, rim=False, outline=False, volume=False)

    return {"leg_back": (leg(154, 156), (154, 230)), "leg_front": (leg(170, 174), (170, 230)),
            "arm_back": (arm_back, (146, 130)), "body": (body, FEET), "head": (head, (166, 116)), "arm_front": (arm_front, (182, 130))}


def metal_dark():
    return hexc("#4a4f5a")


STYLES = {
    "vudu": {"mago": vudu_mago, "trol": vudu_trol, "gnomo": vudu_gnomo, "nigro": vudu_nigro},
    "heroe": {"mago": heroe_mago, "trol": heroe_trol, "gnomo": heroe_gnomo, "nigro": heroe_nigro},
}


def use_style(name):
    """Pone los dibujantes de este estilo en personajes2d (render_part, build y assemble los usan)."""
    base.BUILDERS = STYLES[name]
    base.Pen = Brush


def sheet(path, background=(0.18, 0.14, 0.22)):
    """Hoja de muestra: los 4 personajes en coral y el mago en los 4 colores."""
    from PIL import Image
    tile = 300
    out = Image.new("RGBA", (tile * 4, tile * 2), tuple(int(c * 255) for c in background) + (255,))
    for i, character in enumerate(CHARACTERS):
        out.alpha_composite(base.assemble(character, "coral").resize((tile, tile), Image.LANCZOS), (i * tile, 0))
    for i, color_key in enumerate(COLORS):
        out.alpha_composite(base.assemble(CHARACTERS[i], color_key).resize((tile, tile), Image.LANCZOS), (i * tile, tile))
    out.save(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--style", choices=sorted(STYLES), required=True)
    parser.add_argument("--out", default="")
    parser.add_argument("--sheet", default="")
    args = parser.parse_args()
    use_style(args.style)
    if args.sheet:
        sheet(args.sheet)
        print("hoja", args.sheet)
    if args.out:
        os.makedirs(args.out, exist_ok=True)
        meta = {"canvas": base.CANVAS, "order": PARTS, "characters": {}}
        for character in CHARACTERS:
            for color_key in COLORS:
                image, info = base.build(character, color_key)
                image.save(os.path.join(args.out, f"{character}_{color_key}.png"))
                meta["characters"].setdefault(character, {})[color_key] = info
        with open(os.path.join(args.out, "piezas.json"), "w") as handle:
            json.dump(meta, handle, indent=1)
        print("piezas", args.out)


if __name__ == "__main__":
    main()
