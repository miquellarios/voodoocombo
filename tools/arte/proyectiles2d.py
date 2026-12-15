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
ORDER = ["ember", "skull", "wrench", "bomb", "mine", "mine_armed",
         # fase 23: personajes nuevos
         "icicle", "hook", "crow", "trident", "barrel", "pumpkin", "pumpkin_armed", "shroom"]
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


# ------------------------------------------------------------------ fase 23

ICE = hexc("#9fe8ff")
ICE_DK = hexc("#3f9fc8")
IRON2 = hexc("#4a4f5a")
WOOD = hexc("#9a6236")
PUMPKIN = hexc("#ff8a2b")


def icicle(pen, ctx):
    cx, cy = 100, 96
    pen.glow(cx, cy, 60, ICE, 0.35)
    shard = lambda c: (c.move_to(cx + 70, cy), c.line_to(cx - 10, cy - 22), c.line_to(cx - 60, cy - 6), c.line_to(cx - 52, cy + 10), c.line_to(cx - 8, cy + 22), c.close_path())
    pen.shape(shard, ICE, light_dir=(-4, 5))
    ctx.save(); ctx.set_source_rgba(1, 1, 1, 0.8); ctx.set_line_width(4); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(cx - 30, cy - 6); ctx.line_to(cx + 40, cy - 2); ctx.stroke(); ctx.restore()
    for (x, y, r) in ((cx - 70, cy - 26, 7), (cx - 80, cy + 18, 5)):
        star(ctx, x, y, r, (1, 1, 1))


def hook(pen, ctx):
    cx, cy = 96, 96
    def curve(c):
        c.move_to(cx - 40, cy - 8); c.line_to(cx + 20, cy - 8)
        c.curve_to(cx + 64, cy - 8, cx + 64, cy + 48, cx + 26, cy + 44)
        c.line_to(cx + 30, cy + 30); c.curve_to(cx + 48, cy + 30, cx + 48, cy + 8, cx + 20, cy + 8)
        c.line_to(cx - 40, cy + 8); c.close_path()
    pen.shape(curve, STEEL, light_dir=(-3, 4))
    pen.shape(lambda c: (c.move_to(cx + 22, cy + 46), c.line_to(cx + 8, cy + 30), c.line_to(cx + 30, cy + 26), c.close_path()), STEEL, light_dir=(-2, 3))
    for k in range(2):
        pen.blob(cx - 52 - k * 22, cy, 12, 8, IRON2, light_dir=(-2, 3))
        pen.blob(cx - 52 - k * 22, cy, 5, 3, darker(IRON2, 0.5), outline=False, shade=False)


def crow(pen, ctx):
    cx, cy = 96, 100
    body = hexc("#2c2440")
    pen.shape(lambda c: (c.move_to(cx - 30, cy - 4), c.curve_to(cx - 60, cy - 60, cx - 4, cy - 50, cx + 6, cy - 6), c.close_path()), lighter(body, 0.15), light_dir=(-2, 3))
    pen.blob(cx, cy, 40, 20, body, light_dir=(-3, 4))
    pen.shape(lambda c: (c.move_to(cx - 36, cy - 2), c.line_to(cx - 70, cy - 14), c.line_to(cx - 62, cy + 4), c.line_to(cx - 72, cy + 16), c.line_to(cx - 34, cy + 8), c.close_path()), body)
    pen.blob(cx + 38, cy - 10, 16, 15, body, light_dir=(-2, 3))
    pen.shape(lambda c: (c.move_to(cx + 50, cy - 14), c.line_to(cx + 72, cy - 6), c.line_to(cx + 50, cy - 2), c.close_path()), hexc("#ffb347"), light_dir=(-1, 2))
    pen.dot(cx + 42, cy - 14, 4.5, hexc("#ff6a2b"))
    pen.shape(lambda c: (c.move_to(cx - 20, cy + 2), c.curve_to(cx - 40, cy + 50, cx + 10, cy + 40, cx + 14, cy + 6), c.close_path()), darker(body, 0.8), light_dir=(-2, 3))


def trident(pen, ctx):
    cx, cy = 90, 96
    red = hexc("#c23a30")
    pen.line([(cx - 70, cy), (cx + 30, cy)], 9, IRON2)
    pen.shape(lambda c: (c.move_to(cx + 20, cy - 28), c.line_to(cx + 28, cy - 28), c.line_to(cx + 28, cy + 28), c.line_to(cx + 20, cy + 28), c.close_path()), red)
    for dy in (-24, 0, 24):
        length = 52 if dy == 0 else 40
        pen.shape(lambda c, dy=dy, length=length: (c.move_to(cx + 24, cy + dy - 5), c.line_to(cx + 24 + length, cy + dy), c.line_to(cx + 24, cy + dy + 5), c.close_path()), red, light_dir=(-1, 2))


def barrel(pen, ctx):
    cx, cy = 92, 108
    def shape(c):
        c.move_to(cx - 40, cy - 50); c.curve_to(cx - 56, cy - 10, cx - 56, cy + 10, cx - 40, cy + 50)
        c.line_to(cx + 40, cy + 50); c.curve_to(cx + 56, cy + 10, cx + 56, cy - 10, cx + 40, cy - 50); c.close_path()
    pen.shape(shape, WOOD, light_dir=(-6, 6))
    for dy in (-30, 30):
        pen.line([(cx - 50, cy + dy), (cx + 50, cy + dy)], 7, IRON2)
    pen.line([(cx + 14, cy - 50), (cx + 26, cy - 70), (cx + 42, cy - 74)], 5, hexc("#c9b79a"))
    pen.glow(cx + 44, cy - 76, 22, EMBER_HOT, 0.8)
    star(ctx, cx + 44, cy - 76, 12, EMBER_HOT)
    pen.blob(cx, cy, 14, 14, darker(WOOD, 0.6), outline=False, shade=False)
    ctx.save(); ctx.set_source_rgb(*EMBER); ctx.set_line_width(3)
    ctx.move_to(cx - 8, cy - 8); ctx.line_to(cx + 8, cy + 8); ctx.move_to(cx + 8, cy - 8); ctx.line_to(cx - 8, cy + 8); ctx.stroke(); ctx.restore()


def pumpkin(pen, ctx, lit=False):
    cx, cy = 96, 112
    for (x, rx) in ((-26, 30), (26, 30), (0, 34)):
        pen.blob(cx + x, cy, rx, 44, PUMPKIN, light_dir=(-4, 5))
    pen.shape(lambda c: rounded_poly(c, [(cx - 6, cy - 60), (cx + 8, cy - 64), (cx + 10, cy - 40), (cx - 4, cy - 40)], 3), hexc("#4a7a2a"))
    face = hexc("#ffe08a") if lit else hexc("#5a2a10")
    if lit:
        pen.glow(cx, cy, 70, EMBER_HOT, 0.5)
    for x in (-22, 22):
        pen.shape(lambda c, x=x: (c.move_to(cx + x - 12, cy - 4), c.line_to(cx + x, cy - 22), c.line_to(cx + x + 12, cy - 4), c.close_path()), face, outline=False, shade=False)
    pen.shape(lambda c: (c.move_to(cx - 26, cy + 14), c.line_to(cx - 12, cy + 22), c.line_to(cx, cy + 14), c.line_to(cx + 12, cy + 22), c.line_to(cx + 26, cy + 14), c.line_to(cx + 20, cy + 30), c.line_to(cx - 20, cy + 30), c.close_path()), face, outline=False, shade=False)


def shroom(pen, ctx):
    cx, cy = 96, 110
    pen.glow(cx, cy - 10, 70, hexc("#ff5a6a"), 0.25)
    pen.shape(lambda c: rounded_poly(c, [(cx - 18, cy - 4), (cx + 18, cy - 4), (cx + 22, cy + 46), (cx - 22, cy + 46)], 10), hexc("#efe7da"), light_dir=(-4, 4))
    pen.shape(lambda c: (c.move_to(cx - 64, cy + 4), c.curve_to(cx - 60, cy - 64, cx + 60, cy - 64, cx + 64, cy + 4), c.close_path()), hexc("#e0413f"), light_dir=(-5, 6))
    for (x, y, r) in ((-30, -20, 9), (0, -38, 10), (30, -18, 8), (-8, -10, 6)):
        pen.blob(cx + x, cy + y, r, r * 0.9, (1, 1, 1), outline=False, shade=False)
    # corazón pequeño encima
    heart = lambda c: (c.move_to(cx, cy - 58), c.curve_to(cx - 20, cy - 80, cx - 34, cy - 54, cx, cy - 34), c.curve_to(cx + 34, cy - 54, cx + 20, cy - 80, cx, cy - 58), c.close_path())
    pen.shape(heart, hexc("#ff5a6a"), light_dir=(-2, 3))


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
               "mine": lambda p, c: mine(p, c, False), "mine_armed": lambda p, c: mine(p, c, True),
               "icicle": icicle, "hook": hook, "crow": crow, "trident": trident, "barrel": barrel,
               "pumpkin": lambda p, c: pumpkin(p, c, False), "pumpkin_armed": lambda p, c: pumpkin(p, c, True), "shroom": shroom}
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
