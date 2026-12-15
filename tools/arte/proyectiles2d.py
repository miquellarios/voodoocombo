"""Fase 21: proyectiles en 2D plano, con el mismo estilo de dibujo que los muñecos (personajes2d.py).

Sustituye la hoja 3D de proyectiles3d.py. Misma hoja y mismo orden (6 fotogramas de 192 px en fila):

    ember · skull · wrench · bomb · mine · mine_armed

Todos miran a la derecha (el juego los gira hacia donde van). Relleno plano, sombra recortada y contorno oscuro.

Uso:
    python3 tools/arte/proyectiles2d.py            # escribe assets/items/proyectiles.png
    python3 tools/arte/proyectiles2d.py --out /tmp/p.png
"""
import argparse
import math
import os
import sys

import cairo

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from personajes2d import OUTLINE, Pen, darker, ellipse, hexc, lighter, rounded_poly  # noqa: E402

FRAME = 192
ORDER = ["ember", "skull", "wrench", "bomb", "mine", "mine_armed"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "items", "proyectiles.png")

EMBER = hexc("#FF6A2B")
EMBER_HOT = hexc("#FFD36B")
SOUL = hexc("#8FE3C8")
BONE = hexc("#EFE7DA")
STEEL = hexc("#9FB3C8")
IRON = hexc("#3A3446")


def flame_path(cx, cy, length, radius):
    """Gota de fuego con la cola hacia la izquierda."""
    def path(c):
        c.move_to(cx - length, cy)
        c.curve_to(cx - length * 0.55, cy - radius * 0.35, cx - radius * 0.6, cy - radius * 1.05, cx, cy - radius)
        c.arc(cx, cy, radius, -math.pi / 2, math.pi / 2)
        c.curve_to(cx - radius * 0.6, cy + radius * 1.05, cx - length * 0.55, cy + radius * 0.35, cx - length, cy)
        c.close_path()
    return path


def ember(pen, ctx):
    cx, cy = 116, 96
    pen.glow(cx, cy, 80, EMBER, 0.35)
    pen.shape(flame_path(cx, cy, 98, 40), EMBER, light_dir=(-5, 7))
    pen.shape(flame_path(cx + 6, cy + 2, 62, 25), hexc("#FFA24A"), outline=False, shade=False)
    pen.shape(flame_path(cx + 10, cy + 2, 34, 14), EMBER_HOT, outline=False, shade=False)
    pen.dot(cx + 14, cy - 12, 6, (1, 1, 1), 0.85)


def skull(pen, ctx):
    cx, cy = 112, 92
    pen.glow(cx, cy, 78, SOUL, 0.3)
    # cola de alma
    pen.shape(flame_path(cx - 2, cy + 6, 96, 30), SOUL, light_dir=(-4, 6))
    pen.shape(flame_path(cx - 4, cy + 6, 70, 18), lighter(SOUL, 0.5), outline=False, shade=False)

    def head(c):
        c.move_to(cx - 30, cy + 8)
        c.curve_to(cx - 38, cy - 34, cx + 26, cy - 48, cx + 38, cy - 10)
        c.curve_to(cx + 44, cy + 8, cx + 38, cy + 20, cx + 30, cy + 24)
        c.line_to(cx + 30, cy + 38)
        c.curve_to(cx + 18, cy + 44, cx - 6, cy + 44, cx - 12, cy + 36)
        c.line_to(cx - 14, cy + 24)
        c.curve_to(cx - 26, cy + 22, cx - 30, cy + 16, cx - 30, cy + 8)
        c.close_path()
    pen.shape(head, BONE, light_dir=(-6, 7))
    # cuencas
    pen.blob(cx + 18, cy - 2, 10, 12, IRON, outline=False, shade=False)
    pen.blob(cx - 4, cy - 4, 9, 11, IRON, outline=False, shade=False)
    pen.dot(cx + 20, cy - 3, 4, SOUL)
    pen.dot(cx - 3, cy - 5, 3.5, SOUL)
    # nariz y dientes
    ctx.save(); ctx.move_to(cx + 8, cy + 10); ctx.line_to(cx + 13, cy + 18); ctx.line_to(cx + 3, cy + 18); ctx.close_path()
    ctx.set_source_rgb(*IRON); ctx.fill(); ctx.restore()
    for i in range(4):
        x = cx - 6 + i * 9
        ctx.save(); ctx.set_source_rgb(*OUTLINE); ctx.set_line_width(3); ctx.move_to(x, cy + 26); ctx.line_to(x, cy + 38); ctx.stroke(); ctx.restore()


def wrench(pen, ctx):
    cx, cy = 96, 96
    ctx.save()
    ctx.translate(cx, cy)
    ctx.rotate(-0.6)

    def body(c):
        # mango
        rounded_poly(c, [(-62, -11), (34, -11), (34, 11), (-62, 11)], 10)

    pen.shape(body, STEEL, light_dir=(-3, 5))

    def jaw(c):
        # cabeza abierta (llave fija)
        c.move_to(28, -24)
        c.curve_to(52, -40, 82, -28, 80, -10)
        c.line_to(60, -10)
        c.line_to(54, 0)
        c.line_to(60, 10)
        c.line_to(80, 10)
        c.curve_to(82, 28, 52, 40, 28, 24)
        c.close_path()

    pen.shape(jaw, STEEL, light_dir=(-3, 5))
    pen.blob(-60, 0, 22, 22, STEEL, light_dir=(-3, 5))
    pen.blob(-60, 0, 9, 9, IRON, outline=False, shade=False)
    # brillo
    ctx.set_source_rgba(1, 1, 1, 0.6)
    ctx.set_line_width(4)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(-34, -5); ctx.line_to(24, -5); ctx.stroke()
    ctx.restore()


def bomb(pen, ctx):
    cx, cy = 92, 108
    pen.blob(cx, cy, 52, 52, IRON, light_dir=(-8, 9))
    pen.blob(cx - 16, cy - 18, 12, 9, lighter(IRON, 0.45), outline=False, shade=False)
    # boca de la mecha
    pen.shape(lambda c: rounded_poly(c, [(cx + 14, cy - 62), (cx + 40, cy - 52), (cx + 32, cy - 36), (cx + 6, cy - 46)], 4),
              lighter(IRON, 0.25))
    pen.line([(cx + 26, cy - 54), (cx + 36, cy - 70), (cx + 52, cy - 76)], 6, hexc("#C9B79A"))
    pen.glow(cx + 54, cy - 78, 26, EMBER_HOT, 0.8)
    star(ctx, cx + 54, cy - 78, 14, EMBER_HOT)
    # banda de color vudú
    ctx.save(); ellipse(ctx, cx, cy, 52, 52); ctx.clip()
    ctx.set_source_rgb(*EMBER); ctx.rectangle(cx - 60, cy + 6, 120, 12); ctx.fill()
    ctx.restore()
    ctx.save(); ellipse(ctx, cx, cy, 52, 52); ctx.set_source_rgb(*OUTLINE); ctx.set_line_width(5); ctx.stroke(); ctx.restore()


def star(ctx, x, y, r, color):
    ctx.save()
    ctx.translate(x, y)
    ctx.move_to(0, -r)
    for i in range(1, 8):
        a = -math.pi / 2 + i * math.pi / 4
        rr = r if i % 2 == 0 else r * 0.42
        ctx.line_to(math.cos(a) * rr, math.sin(a) * rr)
    ctx.close_path()
    ctx.set_source_rgb(*color)
    ctx.fill()
    ctx.restore()


def mine(pen, ctx, armed=False):
    cx, cy = 96, 110
    for i in range(8):
        a = i * math.tau / 8
        x0, y0 = cx + math.cos(a) * 40, cy + math.sin(a) * 26
        x1, y1 = cx + math.cos(a) * 60, cy + math.sin(a) * 38
        pen.line([(x0, y0), (x1, y1)], 8, STEEL)
    pen.blob(cx, cy + 6, 54, 32, darker(IRON, 0.8))
    pen.blob(cx, cy, 50, 28, IRON, light_dir=(-5, 6))
    light = hexc("#FF3B3B") if armed else hexc("#5A2A30")
    if armed:
        pen.glow(cx, cy - 10, 46, light, 0.7)
    pen.blob(cx, cy - 10, 15, 11, light, light_dir=(-2, 3))
    pen.dot(cx - 4, cy - 14, 4, (1, 1, 1), 0.8 if armed else 0.3)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=OUT)
    args = parser.parse_args()
    scale = 2
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, FRAME * len(ORDER) * scale, FRAME * scale)
    ctx = cairo.Context(surface)
    ctx.scale(scale, scale)
    pen = Pen(ctx)
    drawers = {"ember": ember, "skull": skull, "wrench": wrench, "bomb": bomb,
               "mine": lambda p, c: mine(p, c, False), "mine_armed": lambda p, c: mine(p, c, True)}
    for index, kind in enumerate(ORDER):
        ctx.save()
        ctx.translate(index * FRAME, 0)
        ctx.rectangle(0, 0, FRAME, FRAME)
        ctx.clip()
        drawers[kind](pen, ctx)
        ctx.restore()
    # reducir a la mitad (antialias limpio)
    final = cairo.ImageSurface(cairo.FORMAT_ARGB32, FRAME * len(ORDER), FRAME)
    out_ctx = cairo.Context(final)
    out_ctx.scale(1 / scale, 1 / scale)
    out_ctx.set_source_surface(surface)
    out_ctx.get_source().set_filter(cairo.FILTER_GOOD)
    out_ctx.paint()
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    final.write_to_png(args.out)
    print("hecho", args.out)


if __name__ == "__main__":
    main()
