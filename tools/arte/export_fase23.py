#!/usr/bin/env python3
"""Fase 23: iconos de las 16 habilidades de los personajes nuevos, en el mismo estilo que los de la fase 17
(plano con contorno oscuro). Escribe assets/ui/habilidades.png con las 8 de antes y las 16 nuevas, en el orden de
SkillRules.KITS (el mismo que SKILL_ORDER en scenes/main/main.gd).

Uso: python3 tools/arte/export_fase23.py
"""
import math
import os
import sys

import cairo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import export_fase17 as F  # noqa: E402
from export_fase17 import EMBER, EMBER_HI, EMBER_DK, BONE, SOUL, SOUL_DK, STEEL, STEEL_DK, poly, flame, fireball, bomb  # noqa: E402
from gfx import OUTL, hexc, wa, fill_stroke, ellipse, star_path  # noqa: E402

ORDER = ["ember", "blink", "cleave", "roar", "wrench", "mine", "skull", "pit",
         "icicle", "blizzard", "hook", "barrel", "crows", "pumpkin", "bite", "smoke",
         "thrust", "charge", "spores", "shroom", "fang", "bats", "trident", "firetrail"]
OUT = os.path.join(HERE, "..", "..", "assets", "ui", "habilidades.png")
ICE = hexc("#9FE8FF"); ICE_DK = hexc("#3F9FC8"); WOOD = hexc("#9A6236"); IRON = hexc("#4A4F5A")
RED = hexc("#D8484F"); GREEN = hexc("#7DD35A"); PURPLE = hexc("#5A3F80"); PUMP = hexc("#FF8A2B")


def shard(ctx, x, y, s, ang):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    poly(ctx, [(s, 0), (-s * 0.15, -s * 0.32), (-s * 0.85, -s * 0.1), (-s * 0.75, s * 0.14), (-s * 0.1, s * 0.32)])
    fill_stroke(ctx, ICE, OUTL, 4.5)
    ctx.move_to(-s * 0.4, -s * 0.06); ctx.line_to(s * 0.5, -s * 0.02); ctx.set_source_rgba(1, 1, 1, 0.85); ctx.set_line_width(2.5); ctx.stroke()
    ctx.restore()


def crow_shape(ctx, x, y, s, ang=0.0):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang); ctx.scale(s / 20.0, s / 20.0)
    ctx.new_path(); ctx.move_to(-14, 0); ctx.curve_to(-20, -18, -2, -16, 2, -2); ctx.curve_to(10, -6, 16, -6, 20, -2)
    ctx.line_to(26, 0); ctx.line_to(20, 3); ctx.curve_to(12, 8, -6, 8, -14, 0); ctx.close_path()
    fill_stroke(ctx, hexc("#5A4A80"), OUTL, 3)
    ctx.arc(14, -3, 2.2, 0, 2 * math.pi); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
    ctx.restore()


def bat(ctx, x, y, s):
    ctx.save(); ctx.translate(x, y); ctx.scale(s / 20.0, s / 20.0)
    ctx.new_path(); ctx.move_to(0, -4)
    ctx.curve_to(-8, -14, -18, -10, -24, -14); ctx.curve_to(-22, -4, -18, 2, -14, 4); ctx.curve_to(-10, 0, -6, 2, -4, 6)
    ctx.line_to(0, 4); ctx.line_to(4, 6); ctx.curve_to(6, 2, 10, 0, 14, 4); ctx.curve_to(18, 2, 22, -4, 24, -14)
    ctx.curve_to(18, -10, 8, -14, 0, -4); ctx.close_path()
    fill_stroke(ctx, PURPLE, OUTL, 3)
    for sx in (-2, 2):
        ctx.arc(sx, -2, 1.2, 0, 2 * math.pi); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
    ctx.restore()


def heart(ctx, x, y, s, col=RED):
    ctx.new_path(); ctx.move_to(x, y - s * 0.3)
    ctx.curve_to(x - s * 0.6, y - s * 0.95, x - s * 1.1, y - s * 0.1, x, y + s * 0.7)
    ctx.curve_to(x + s * 1.1, y - s * 0.1, x + s * 0.6, y - s * 0.95, x, y - s * 0.3); ctx.close_path()
    fill_stroke(ctx, col, OUTL, 3.5)


def puff(ctx, circles, col):
    ctx.new_path()
    for (x, y, r) in circles:
        ctx.new_sub_path(); ctx.arc(x, y, r, 0, 2 * math.pi)
    ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve()
    ctx.set_source_rgba(*col); ctx.fill()


def speed_lines(ctx, x, y, count=3, length=16, gap=8, col=BONE):
    for k in range(count):
        yy = y + (k - (count - 1) / 2) * gap
        ctx.move_to(x - length, yy); ctx.line_to(x, yy)
    ctx.set_source_rgba(*wa(col, 0.85)); ctx.set_line_width(3); ctx.stroke()


def icon(ctx, kind):
    if kind in ("ember", "blink", "cleave", "roar", "wrench", "mine", "skull", "pit"):
        F.skill_icon(ctx, kind)
    elif kind == "icicle":
        speed_lines(ctx, -10, 10, 3, 18, 7, ICE)
        shard(ctx, 4, -2, 26, -0.6)
        star_path(ctx, -20, -18, 5, n=4, inner=0.35); ctx.set_source_rgba(1, 1, 1, 1); ctx.fill()
    elif kind == "blizzard":
        for k in range(6):
            a = k * math.pi / 3
            ctx.move_to(0, 0); ctx.line_to(math.cos(a) * 24, math.sin(a) * 24)
        ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve()
        ctx.set_source_rgba(*ICE); ctx.set_line_width(4.5); ctx.stroke()
        for k in range(6):
            a = k * math.pi / 3
            for side in (-1, 1):
                ctx.move_to(math.cos(a) * 14, math.sin(a) * 14)
                ctx.line_to(math.cos(a) * 14 + math.cos(a + side * 0.9) * 8, math.sin(a) * 14 + math.sin(a + side * 0.9) * 8)
        ctx.set_source_rgba(*ICE); ctx.set_line_width(3); ctx.stroke()
        ctx.arc(0, 0, 5, 0, 2 * math.pi); fill_stroke(ctx, ICE, OUTL, 3)
    elif kind == "hook":
        ctx.new_path(); ctx.move_to(-24, 20)
        for k in range(3):
            ellipse(ctx, -22 + k * 9, 18 - k * 9, 5, 3.5)
        ctx.set_source_rgba(*OUTL); ctx.set_line_width(7); ctx.stroke_preserve(); ctx.set_source_rgba(*STEEL_DK); ctx.set_line_width(3); ctx.stroke()
        ctx.new_path(); ctx.move_to(-2, -2); ctx.line_to(8, -12)
        ctx.curve_to(22, -26, 34, -8, 20, 4); ctx.line_to(14, 0)
        ctx.set_source_rgba(*OUTL); ctx.set_line_width(12); ctx.stroke_preserve()
        ctx.set_source_rgba(*STEEL); ctx.set_line_width(6); ctx.stroke()
        poly(ctx, [(10, -2), (22, 8), (12, 10)]); fill_stroke(ctx, STEEL, OUTL, 3)
    elif kind == "barrel":
        ctx.new_path(); ctx.move_to(-16, -18); ctx.curve_to(-24, -4, -24, 10, -16, 24); ctx.line_to(16, 24)
        ctx.curve_to(24, 10, 24, -4, 16, -18); ctx.close_path(); fill_stroke(ctx, WOOD, OUTL, 5)
        for yy in (-8, 14):
            ctx.move_to(-21, yy); ctx.line_to(21, yy)
        ctx.set_source_rgba(*IRON); ctx.set_line_width(4); ctx.stroke()
        ctx.move_to(6, -18); ctx.curve_to(10, -26, 16, -28, 20, -26); ctx.set_source_rgba(*hexc("#C9B79A")); ctx.set_line_width(3); ctx.stroke()
        star_path(ctx, 21, -27, 7, n=6, inner=0.4); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
    elif kind == "crows":
        for k, ang in enumerate((-0.35, 0.0, 0.35)):
            crow_shape(ctx, -4 + math.cos(ang) * 10, math.sin(ang) * 22, 14 if k != 1 else 17, ang)
    elif kind == "pumpkin":
        ctx.new_path()
        for (x, rx) in ((-9, 12), (9, 12), (0, 14)):
            ctx.new_sub_path(); ellipse(ctx, x, 4, rx, 18)
        ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve(); ctx.set_source_rgba(*PUMP); ctx.fill()
        poly(ctx, [(-2, -22), (4, -24), (5, -12), (-1, -12)]); fill_stroke(ctx, hexc("#4A7A2A"), OUTL, 3)
        for x in (-8, 8):
            poly(ctx, [(x - 5, 0), (x, -7), (x + 5, 0)]); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
        poly(ctx, [(-10, 8), (-4, 12), (0, 8), (4, 12), (10, 8), (8, 15), (-8, 15)]); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
    elif kind == "bite":
        for side in (-1, 1):
            ctx.new_path(); ctx.arc(-4, 0, 22, math.pi * (0.15 if side > 0 else 1.15), math.pi * (0.85 if side > 0 else 1.85))
            ctx.set_source_rgba(*OUTL); ctx.set_line_width(10); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc("#C9B7A6")); ctx.set_line_width(5); ctx.stroke()
        for (x, y, d) in ((-12, -18, 1), (4, -20, 1), (-12, 18, -1), (4, 20, -1)):
            poly(ctx, [(x - 4, y), (x + 4, y), (x, y + 9 * d)]); fill_stroke(ctx, BONE, OUTL, 2.5)
        ctx.arc(20, 0, 9, 0, 2 * math.pi); fill_stroke(ctx, F.GOLD if hasattr(F, "GOLD") else hexc("#FFD23F"), OUTL, 3.5)
    elif kind == "smoke":
        puff(ctx, [(-12, 6, 13), (6, 2, 15), (16, 12, 10), (-2, 16, 12), (-6, -8, 10)], hexc("#8C7F96"))
        ctx.arc(-6, -6, 4, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.5); ctx.fill()
    elif kind == "thrust":
        speed_lines(ctx, -16, 10, 3, 14, 7)
        ctx.new_path(); ctx.move_to(-20, 12); ctx.line_to(-8, 12); ctx.set_source_rgba(*OUTL); ctx.set_line_width(10); ctx.stroke()
        poly(ctx, [(-8, 6), (24, -16), (28, -12), (-4, 16)]); fill_stroke(ctx, STEEL, OUTL, 4)
        ctx.move_to(-12, 2); ctx.line_to(2, 20); ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc("#B98A3A")); ctx.set_line_width(4); ctx.stroke()
    elif kind == "charge":
        speed_lines(ctx, -14, 4, 4, 14, 8)
        ctx.new_path(); ctx.move_to(-6, -20); ctx.line_to(20, -20); ctx.curve_to(22, 6, 14, 18, 7, 24); ctx.curve_to(0, 18, -8, 6, -6, -20); ctx.close_path()
        fill_stroke(ctx, hexc("#9AA6B4"), OUTL, 5)
        ctx.move_to(-2, -6); ctx.line_to(7, 4); ctx.line_to(16, -6)
        ctx.set_source_rgba(*EMBER); ctx.set_line_width(4.5); ctx.stroke()
        for (x, y) in ((-1, -15), (15, -15)):
            ctx.arc(x, y, 2, 0, 2 * math.pi); ctx.set_source_rgba(*OUTL); ctx.fill()
    elif kind == "spores":
        puff(ctx, [(-8, 4, 14), (8, -2, 13), (10, 14, 10), (-6, -12, 9)], GREEN)
        for (x, y) in ((-10, 2), (6, -4), (10, 12), (-4, -12), (0, 8)):
            ctx.arc(x, y, 2.6, 0, 2 * math.pi); ctx.set_source_rgba(*hexc("#2E6A1E")); ctx.fill()
    elif kind == "shroom":
        poly(ctx, [(-7, 2), (7, 2), (9, 24), (-9, 24)]); fill_stroke(ctx, BONE, OUTL, 4)
        ctx.new_path(); ctx.move_to(-24, 4); ctx.curve_to(-22, -24, 22, -24, 24, 4); ctx.close_path(); fill_stroke(ctx, hexc("#E0413F"), OUTL, 5)
        for (x, y, r) in ((-11, -6, 4), (2, -14, 4.5), (12, -4, 3.5)):
            ctx.arc(x, y, r, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 1); ctx.fill()
        heart(ctx, 18, -22, 9)
    elif kind == "fang":
        heart(ctx, 0, 10, 14)
        for x in (-8, 8):
            poly(ctx, [(x - 6, -22), (x + 6, -22), (x, -4)]); fill_stroke(ctx, BONE, OUTL, 3.5)
        ctx.arc(10, 2, 3, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.6); ctx.fill()
    elif kind == "bats":
        bat(ctx, -6, 8, 18)
        bat(ctx, 12, -12, 13)
    elif kind == "trident":
        speed_lines(ctx, -14, 12, 2, 12, 8, EMBER)
        ctx.move_to(-22, 20); ctx.line_to(10, -12); ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve(); ctx.set_source_rgba(*IRON); ctx.set_line_width(4); ctx.stroke()
        ctx.save(); ctx.translate(10, -12); ctx.rotate(-math.pi / 4)
        ctx.move_to(0, -11); ctx.line_to(0, 11); ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve(); ctx.set_source_rgba(*RED); ctx.set_line_width(4.5); ctx.stroke()
        for dy, length in ((-10, 12), (0, 16), (10, 12)):
            poly(ctx, [(0, dy - 3), (length, dy), (0, dy + 3)]); fill_stroke(ctx, RED, OUTL, 3)
        ctx.restore()
    elif kind == "firetrail":
        for k in range(3):
            flame(ctx, -18 + k * 16, 22, 7 + k * 1.5, 18 + k * 7, lw=4)
        speed_lines(ctx, 28, -14, 3, 14, 6, EMBER_HI)


def main():
    fw = 64
    scale = 2
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, fw * len(ORDER) * scale, fw * scale)
    for index, kind in enumerate(ORDER):
        ctx = cairo.Context(surface); ctx.scale(scale, scale)
        ctx.rectangle(index * fw, 0, fw, fw); ctx.clip(); ctx.translate(index * fw + fw / 2, fw / 2)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        icon(ctx, kind)
    surface.write_to_png(OUT)
    print("iconos", len(ORDER), OUT)


if __name__ == "__main__":
    main()
