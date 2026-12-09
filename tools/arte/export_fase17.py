#!/usr/bin/env python3
"""Fase 17: iconos de las habilidades de cada personaje, dos hechizos nuevos de cofre (bomba y lluvia de oro)
y los proyectiles que se ven en la arena. Mismo estilo plano con contorno oscuro que los hechizos de la fase 9.

Uso: python3 export_fase17.py [carpeta_salida]   (por defecto out/fase17; copiar su assets/ a la raíz del proyecto)
"""
import cairo, json, math, os, sys
from gfx import *

OUT = sys.argv[1] if len(sys.argv) > 1 else 'out/fase17'
ITEMS_DIR = os.path.join(OUT, 'assets', 'items'); UI_DIR = os.path.join(OUT, 'assets', 'ui')
for d in (ITEMS_DIR, UI_DIR):
    os.makedirs(d, exist_ok=True)
S = 2
SKILLS = ['ember', 'blink', 'cleave', 'roar', 'wrench', 'mine', 'skull', 'pit']
EMBER = hexc('#FF6A2B'); EMBER_HI = hexc('#FFC15E'); EMBER_DK = hexc('#B8381A')
BONE = hexc('#EFE7DA'); SOUL = hexc('#9BFFB8'); SOUL_DK = hexc('#3E9E68'); STEEL = hexc('#C9CED9'); STEEL_DK = hexc('#7E8598')


def strip(path, fw, fh, n, draw, scale=S):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, int(fw * n * scale), int(fh * scale))
    for i in range(n):
        ctx = cairo.Context(surf); ctx.scale(scale, scale)
        ctx.rectangle(i * fw, 0, fw, fh); ctx.clip(); ctx.translate(i * fw + fw / 2, fh / 2)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        draw(ctx, i)
    surf.write_to_png(path)
    return {"file": os.path.basename(path), "frame_w": int(fw * scale), "frame_h": int(fh * scale), "frames": n, "scale": 1 / scale}


def poly(ctx, pts):
    ctx.new_path()
    for i, (x, y) in enumerate(pts):
        (ctx.move_to if i == 0 else ctx.line_to)(x, y)
    ctx.close_path()


def flame(ctx, x, y, w, h, outer=EMBER, inner=EMBER_HI, lw=5):
    """Llama vertical con la punta hacia arriba, base en (x, y)."""
    ctx.new_path(); ctx.move_to(x, y - h)
    ctx.curve_to(x + w * 0.9, y - h * 0.45, x + w, y - h * 0.05, x, y)
    ctx.curve_to(x - w, y - h * 0.05, x - w * 0.9, y - h * 0.45, x, y - h)
    fill_stroke(ctx, outer, OUTL, lw)
    ctx.new_path(); ctx.move_to(x, y - h * 0.62)
    ctx.curve_to(x + w * 0.45, y - h * 0.3, x + w * 0.5, y - h * 0.05, x, y - h * 0.04)
    ctx.curve_to(x - w * 0.5, y - h * 0.05, x - w * 0.45, y - h * 0.3, x, y - h * 0.62)
    ctx.set_source_rgba(*inner); ctx.fill()


def fireball(ctx, x, y, r, ang=0.0, tail=1.0):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    # cola de llama hacia atrás (eje -x)
    ctx.new_path(); ctx.move_to(-r * 3.1 * tail, 0)
    ctx.curve_to(-r * 1.6, -r * 1.05, -r * 0.4, -r * 1.05, 0, -r)
    ctx.arc(0, 0, r, -math.pi / 2, math.pi / 2)
    ctx.curve_to(-r * 0.4, r * 1.05, -r * 1.6, r * 1.05, -r * 3.1 * tail, 0)
    ctx.close_path(); fill_stroke(ctx, EMBER, OUTL, max(3, r * 0.34))
    ctx.new_path(); ctx.move_to(-r * 1.9 * tail, 0)
    ctx.curve_to(-r * 0.9, -r * 0.62, -r * 0.2, -r * 0.62, r * 0.15, -r * 0.55)
    ctx.arc(r * 0.15, 0, r * 0.55, -math.pi / 2, math.pi / 2)
    ctx.curve_to(-r * 0.2, r * 0.62, -r * 0.9, r * 0.62, -r * 1.9 * tail, 0)
    ctx.close_path(); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
    ctx.arc(r * 0.3, -r * 0.2, r * 0.22, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 0.92, 0.95); ctx.fill()
    ctx.restore()


def skull(ctx, x, y, r, glow=SOUL):
    ctx.save(); ctx.translate(x, y)
    # cráneo
    ctx.new_path(); ctx.arc(0, -r * 0.12, r, math.pi * 0.86, math.pi * 2.14)
    ctx.line_to(r * 0.62, r * 0.55); ctx.line_to(r * 0.5, r * 0.95); ctx.line_to(-r * 0.5, r * 0.95); ctx.line_to(-r * 0.62, r * 0.55)
    ctx.close_path(); fill_stroke(ctx, BONE, OUTL, max(3, r * 0.26))
    for sx in (-1, 1):
        ellipse(ctx, sx * r * 0.4, r * 0.02, r * 0.27, r * 0.31); ctx.set_source_rgba(*OUTL); ctx.fill()
        ctx.arc(sx * r * 0.4, r * 0.05, r * 0.11, 0, 2 * math.pi); ctx.set_source_rgba(*glow); ctx.fill()
    poly(ctx, [(0, r * 0.32), (r * 0.12, r * 0.52), (-r * 0.12, r * 0.52)]); ctx.set_source_rgba(*OUTL); ctx.fill()
    for k in (-1, 0, 1):
        ctx.move_to(k * r * 0.2, r * 0.66); ctx.line_to(k * r * 0.2, r * 0.92)
    ctx.set_source_rgba(*OUTL); ctx.set_line_width(max(1.5, r * 0.09)); ctx.stroke()
    ctx.restore()


def wrench(ctx, x, y, s, ang=0.0):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang); ctx.scale(s / 40.0, s / 40.0)
    for pass_ in (0, 1):
        ctx.new_path()
        ctx.move_to(-20, 20); ctx.line_to(10, -10)
        ctx.set_source_rgba(*(OUTL if pass_ == 0 else STEEL)); ctx.set_line_width(16 if pass_ == 0 else 8); ctx.stroke()
    # boca de la llave
    ctx.new_path(); ctx.arc(16, -16, 13, 0, 2 * math.pi); fill_stroke(ctx, STEEL, OUTL, 5)
    poly(ctx, [(12, -32), (31, -13), (21, -3), (6, -18)]); ctx.set_operator(cairo.OPERATOR_CLEAR); ctx.fill(); ctx.set_operator(cairo.OPERATOR_OVER)
    ctx.new_path(); ctx.arc(16, -16, 13, -math.pi * 0.25, math.pi * 0.75)
    ctx.set_source_rgba(*OUTL); ctx.set_line_width(5); ctx.stroke()
    ctx.arc(-20, 20, 5, 0, 2 * math.pi); ctx.set_source_rgba(*STEEL_DK); ctx.fill()
    ctx.restore()


def bomb(ctx, x, y, r, spark=True):
    ctx.save(); ctx.translate(x, y)
    ctx.arc(0, r * 0.1, r, 0, 2 * math.pi)
    g = cairo.RadialGradient(-r * 0.35, -r * 0.25, r * 0.1, 0, r * 0.1, r)
    g.add_color_stop_rgba(0, *hexc('#6A5C84')); g.add_color_stop_rgba(1, *hexc('#241838'))
    fill_stroke(ctx, g, OUTL, max(3, r * 0.22))
    ctx.rectangle(-r * 0.3, -r * 1.05, r * 0.6, r * 0.32); fill_stroke(ctx, hexc('#4A3D60'), OUTL, max(2, r * 0.14))
    ctx.new_path(); ctx.move_to(0, -r * 1.05); ctx.curve_to(r * 0.2, -r * 1.5, r * 0.6, -r * 1.45, r * 0.75, -r * 1.25)
    ctx.set_source_rgba(*hexc('#C9A36B')); ctx.set_line_width(max(2, r * 0.14)); ctx.stroke()
    if spark:
        star_path(ctx, r * 0.8, -r * 1.3, r * 0.42, n=6, inner=0.4); ctx.set_source_rgba(*EMBER_HI); ctx.fill()
        ctx.arc(r * 0.8, -r * 1.3, r * 0.13, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 1); ctx.fill()
    ellipse(ctx, -r * 0.38, -r * 0.2, r * 0.18, r * 0.28); ctx.set_source_rgba(1, 1, 1, 0.35); ctx.fill()
    ctx.restore()


def mine(ctx, x, y, r, armed):
    ctx.save(); ctx.translate(x, y)
    # muelle
    ctx.new_path()
    for k in range(5):
        yy = r * 0.15 + k * r * 0.14
        ctx.move_to(-r * 0.45, yy); ctx.line_to(r * 0.45, yy + r * 0.07)
    ctx.set_source_rgba(*OUTL); ctx.set_line_width(r * 0.2); ctx.stroke_preserve()
    ctx.set_source_rgba(*STEEL); ctx.set_line_width(r * 0.09); ctx.stroke()
    ellipse(ctx, 0, r * 0.9, r * 0.85, r * 0.26); fill_stroke(ctx, hexc('#4A3D60'), OUTL, r * 0.14)
    # tapa
    ctx.new_path(); ctx.arc(0, 0, r * 0.8, math.pi, 2 * math.pi); ctx.close_path()
    fill_stroke(ctx, hexc('#8C6A3C'), OUTL, r * 0.16)
    ellipse(ctx, 0, 0, r * 0.82, r * 0.2); fill_stroke(ctx, hexc('#6A4E2C'), OUTL, r * 0.12)
    for k in range(-2, 3):
        ctx.arc(k * r * 0.3, -r * 0.32 - abs(k) * -r * 0.05, r * 0.06, 0, 2 * math.pi); ctx.set_source_rgba(*hexc('#C9A36B')); ctx.fill()
    ctx.arc(0, -r * 0.72, r * 0.2, 0, 2 * math.pi)
    fill_stroke(ctx, hexc('#FF3B3B') if armed else hexc('#5A2A2A'), OUTL, r * 0.1)
    if armed:
        ctx.arc(-r * 0.05, -r * 0.78, r * 0.07, 0, 2 * math.pi); ctx.set_source_rgba(1, 0.85, 0.85, 1); ctx.fill()
    ctx.restore()


def arc_arrow(ctx, cx, cy, r, a0, a1, col, lw=5):
    ctx.new_path(); ctx.arc(cx, cy, r, a0, a1)
    ctx.set_source_rgba(*OUTL); ctx.set_line_width(lw + 5); ctx.stroke()
    ctx.new_path(); ctx.arc(cx, cy, r, a0, a1)
    ctx.set_source_rgba(*col); ctx.set_line_width(lw); ctx.stroke()
    ex, ey = cx + r * math.cos(a1), cy + r * math.sin(a1)
    tang = a1 + math.pi / 2
    tip = (ex + 9 * math.cos(tang), ey + 9 * math.sin(tang))
    side = (math.cos(a1) * 8, math.sin(a1) * 8)
    poly(ctx, [tip, (ex + side[0] - 3 * math.cos(tang), ey + side[1] - 3 * math.sin(tang)), (ex - side[0] - 3 * math.cos(tang), ey - side[1] - 3 * math.sin(tang))])
    fill_stroke(ctx, col, OUTL, 3.5)


def skill_icon(ctx, kind):
    if kind == 'ember':
        fireball(ctx, 6, 4, 14, ang=-0.65)
    elif kind == 'blink':
        for k, a in enumerate((0.25, 0.5, 0.8)):
            ctx.arc(-18 + k * 6, 14 - k * 6, 6 - k, 0, 2 * math.pi); ctx.set_source_rgba(*wa(EMBER, a)); ctx.fill()
        arc_arrow(ctx, -2, 10, 20, math.pi * 1.05, math.pi * 1.85, EMBER_HI, 5)
        flame(ctx, 16, 22, 12, 34)
    elif kind == 'cleave':
        # estela del golpe: tres líneas curvas detrás del hacha
        for k, rr in enumerate((30, 24, 18)):
            ctx.new_path(); ctx.arc(-4, 10, rr, math.pi * 1.0, math.pi * 1.45)
            ctx.set_source_rgba(*wa(BONE, 0.85 - k * 0.22)); ctx.set_line_width(4 - k); ctx.stroke()
        ctx.set_line_width(13); ctx.set_source_rgba(*OUTL); ctx.move_to(-22, 26); ctx.line_to(14, -10); ctx.stroke()
        ctx.set_line_width(6.5); ctx.set_source_rgba(*hexc('#9A6236')); ctx.move_to(-22, 26); ctx.line_to(14, -10); ctx.stroke()
        # hoja en media luna
        ctx.new_path(); ctx.move_to(4, -18); ctx.curve_to(14, -34, 34, -24, 30, -2); ctx.curve_to(24, 4, 18, 4, 14, 0)
        ctx.line_to(20, -8); ctx.line_to(10, -18); ctx.close_path(); fill_stroke(ctx, STEEL, OUTL, 5)
        ctx.new_path(); ctx.move_to(12, -26); ctx.curve_to(22, -30, 31, -20, 28, -6)
        ctx.set_source_rgba(1, 1, 1, 0.85); ctx.set_line_width(2.5); ctx.stroke()
    elif kind == 'roar':
        for k, rr in enumerate((14, 22, 30)):
            ctx.new_path(); ctx.arc(-6, 2, rr, -0.75, 0.75)
            ctx.set_source_rgba(*OUTL); ctx.set_line_width(8); ctx.stroke()
            ctx.new_path(); ctx.arc(-6, 2, rr, -0.75, 0.75)
            ctx.set_source_rgba(*(EMBER_HI if k == 0 else (EMBER if k == 1 else EMBER_DK))); ctx.set_line_width(4); ctx.stroke()
        # boca abierta con colmillos
        ctx.new_path(); ctx.move_to(-28, -14); ctx.curve_to(-10, -18, -6, -4, -8, 2); ctx.curve_to(-6, 8, -10, 20, -28, 18); ctx.close_path()
        fill_stroke(ctx, hexc('#5A2238'), OUTL, 5)
        for ty, d in ((-12, 1), (16, -1)):
            poly(ctx, [(-22, ty), (-18, ty), (-20, ty + 8 * d)]); ctx.set_source_rgba(*BONE); ctx.fill()
    elif kind == 'wrench':
        arc_arrow(ctx, 2, 2, 27, math.pi * 0.2, math.pi * 0.9, EMBER_HI, 4)
        wrench(ctx, -2, 2, 32, ang=0.1)
    elif kind == 'mine':
        mine(ctx, 0, 0, 24, True)
    elif kind == 'skull':
        for k in range(3):
            flame(ctx, -10 + k * 10, 4, 7, 22 + (k % 2) * 6, outer=SOUL_DK, inner=SOUL, lw=4)
        skull(ctx, 0, 6, 17)
    elif kind == 'pit':
        ellipse(ctx, 0, 14, 28, 12); fill_stroke(ctx, hexc('#0B0713'), OUTL, 5)
        ellipse(ctx, 0, 14, 20, 7); ctx.set_source_rgba(*wa(SOUL_DK, 0.6)); ctx.fill()
        for k, (x0, h) in enumerate(((-14, 26), (0, 34), (14, 24))):
            ctx.new_path(); ctx.move_to(x0, 12)
            ctx.curve_to(x0 - 7, 12 - h * 0.4, x0 + 7, 12 - h * 0.7, x0, 12 - h)
            ctx.set_source_rgba(*OUTL); ctx.set_line_width(9); ctx.stroke_preserve()
            ctx.set_source_rgba(*SOUL); ctx.set_line_width(4.5); ctx.stroke()
            ctx.arc(x0, 12 - h, 4.5, 0, 2 * math.pi); fill_stroke(ctx, SOUL, OUTL, 2.5)


def spell_icon(ctx, kind):
    if kind == 'bomb':
        bomb(ctx, -2, 6, 19)
    elif kind == 'gold_rain':
        for (x, y, r) in ((-14, -14, 9), (12, -4, 10), (-4, 14, 11)):
            ctx.move_to(x, y - r - 10); ctx.line_to(x, y - r - 2)
            ctx.set_source_rgba(*wa(GOLD_HI, 0.8)); ctx.set_line_width(3); ctx.stroke()
            ctx.arc(x, y, r, 0, 2 * math.pi); fill_stroke(ctx, GOLD, OUTL, 4.5)
            ctx.arc(x, y, r * 0.55, 0, 2 * math.pi); ctx.set_source_rgba(*GOLD_DK); ctx.set_line_width(2); ctx.stroke()
        for (x, y) in ((20, -24), (-24, 6), (22, 20)):
            star_path(ctx, x, y, 5, n=4, inner=0.35); ctx.set_source_rgba(*GOLD_HI); ctx.fill()


def export():
    meta = {}
    meta['habilidades'] = strip(os.path.join(UI_DIR, 'habilidades.png'), 64, 64, len(SKILLS), lambda ctx, i: skill_icon(ctx, SKILLS[i]))
    meta['habilidades'].update(order=SKILLS, note="Iconos de las habilidades de personaje en el orden de SkillRules.KITS: "
                                                  "mago (ember, blink), trol (cleave, roar), gnomo (wrench, mine), nigro (skull, pit).")
    # hechizos.png: los 7 de antes (copiados tal cual del proyecto) + bomba + lluvia de oro
    base_path = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'items', 'hechizos.png')
    base = cairo.ImageSurface.create_from_png(base_path)
    order = ITEMS + ['bomb', 'gold_rain']
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, 128 * len(order), 128)
    ctx = cairo.Context(surf)
    ctx.set_source_surface(base, 0, 0); ctx.rectangle(0, 0, 128 * 7, 128); ctx.fill()
    for i, kind in enumerate(order[7:]):
        c2 = cairo.Context(surf); c2.scale(S, S); c2.translate(64 * (7 + i) + 32, 32)
        c2.set_line_join(cairo.LINE_JOIN_ROUND); c2.set_line_cap(cairo.LINE_CAP_ROUND)
        spell_icon(c2, kind)
    surf.write_to_png(os.path.join(ITEMS_DIR, 'hechizos.png'))
    meta['hechizos'] = {"file": "hechizos.png", "frame_w": 128, "frame_h": 128, "frames": len(order), "scale": 0.5, "order": order}

    def projectile(ctx, i):
        if i == 0: fireball(ctx, 6, 0, 9)
        elif i == 1:
            for k in range(3): flame(ctx, -12 + k * 3, 6 - k * 2, 5, 12, outer=SOUL_DK, inner=SOUL, lw=3)
            skull(ctx, 4, 2, 11)
        elif i == 2: wrench(ctx, 2, 2, 26)
        elif i == 3: bomb(ctx, 0, 4, 11)
        elif i == 4: mine(ctx, 0, -2, 13, False)
        elif i == 5: mine(ctx, 0, -2, 13, True)
    meta['proyectiles'] = strip(os.path.join(ITEMS_DIR, 'proyectiles.png'), 48, 48, 6, projectile)
    meta['proyectiles'].update(order=['ember', 'skull', 'wrench', 'bomb', 'mine', 'mine_armed'],
                               note="Centro del frame = posición del proyectil. ember y skull miran a la derecha (+x): rotar con la dirección.")
    with open(os.path.join(OUT, 'fase17.json'), 'w') as f:
        json.dump(meta, f, indent=2, ensure_ascii=False)

    # Vista previa para el equipo
    prev = cairo.ImageSurface(cairo.FORMAT_ARGB32, 1180, 440)
    ctx = cairo.Context(prev); ctx.set_source_rgba(*hexc('#160E22')); ctx.paint()
    for row, (name, w) in enumerate((('habilidades.png', 128), ('hechizos.png', 128), ('proyectiles.png', 96))):
        img = cairo.ImageSurface.create_from_png(os.path.join(UI_DIR if row == 0 else ITEMS_DIR, name))
        ctx.save(); ctx.translate(20, 20 + row * 140); sc = min(1.0, 1140 / img.get_width()); ctx.scale(sc, sc)
        ctx.set_source_surface(img, 0, 0); ctx.paint(); ctx.restore()
    prev.write_to_png(os.path.join(OUT, 'preview_fase17.png'))


if __name__ == '__main__':
    export()
    print('ok', OUT)
