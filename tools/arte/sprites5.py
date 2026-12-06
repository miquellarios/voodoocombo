"""Hojas de sprites de las efigies (fase 17) para Godot: mismo formato que sprites3.py.

Uso: python3 sprites5.py [carpeta_salida]   (por defecto out/godot_sprites5)
"""
import cairo, json, math, os, sys, random
from gfx import hexc
import heroes5 as E
from heroes import PCOL3

OUT = sys.argv[1] if len(sys.argv) > 1 else 'out/godot_sprites5'
CHAR_DIR = os.path.join(OUT, 'assets', 'characters'); os.makedirs(CHAR_DIR, exist_ok=True)
R = 60; FW, FH = 224, 256; CX, CY = 112, 168
KINDS = ['mago', 'trol', 'gnomo', 'nigro']; COLORS = ['coral', 'azul', 'lima', 'hueso']
ANIMS = [('idle', 6, 6, True), ('walk', 8, 12, True), ('dash', 2, 12, True), ('hurt', 2, 10, False), ('win', 6, 10, True)]
FEET = 0.98 * R


def stuffing(ctx, rnd, n, spread):
    """Bolitas de relleno que salen al recibir un golpe."""
    for _ in range(n):
        a = rnd.uniform(-math.pi * 0.9, -math.pi * 0.1); d = rnd.uniform(0.5, 1.0) * spread
        x, y, rr = math.cos(a) * d, -R * 0.6 + math.sin(a) * d, rnd.uniform(0.05, 0.09) * R
        ctx.arc(x, y, rr * 1.25, 0, 2 * math.pi); ctx.set_source_rgba(*E.INK); ctx.fill()
        ctx.arc(x, y, rr, 0, 2 * math.pi); ctx.set_source_rgba(0.93, 0.9, 0.84, 1); ctx.fill()


def frame(ctx, kind, col, anim, i, n):
    """Dibuja un frame: el cuerpo se mueve entero (rebote, aplastar y estirar, inclinación) y cada efigie
    tiene su movimiento secundario a través de t (llama, llave, cintas, bufanda)."""
    E.POSE['lift'] = (0.0, 0.0)
    t = i / max(n, 1)
    bob = 0.0; sx = sy = 1.0; tilt = 0.0; flash = False; streaks = False; stuff = 0
    heavy = 1.6 if kind == 'trol' else 1.0
    if anim == 'idle':
        ph = 2 * math.pi * i / n
        sy = 1 + 0.02 * math.sin(ph); sx = 1 - 0.012 * math.sin(ph); bob = (1.5 * math.sin(ph) if kind == 'nigro' else 0.0)
        t = i * 0.12
    elif anim == 'walk':
        ph = 2 * math.pi * i / n
        if kind == 'nigro':
            bob = -2.5 + 2.5 * math.sin(ph)          # flota: no levanta los pies
        else:
            E.POSE['lift'] = (max(0, math.sin(ph)) * 0.14, max(0, -math.sin(ph)) * 0.14)
            bob = -abs(math.sin(ph)) * 3.0
            contact = 1 - abs(math.sin(ph))
            sy = 1 - 0.035 * heavy * contact; sx = 1 + 0.03 * heavy * contact
        tilt = 0.07; t = i * 0.09
    elif anim == 'dash':
        tilt = 0.22; sx = 1.12; sy = 0.9; streaks = True; t = i * 0.09
    elif anim == 'hurt':
        flash = i == 0; tilt = -0.2 if i == 1 else -0.1; sy = 0.88 if i == 1 else 1.0; sx = 1.08 if i == 1 else 1.0; stuff = 5 if i == 0 else 3
        t = 0.3
    elif anim == 'win':
        u = i / n
        bob = -abs(math.sin(math.pi * u * 2)) * R * 0.32
        sy = 1 + 0.08 * math.cos(math.pi * u * 4); sx = 1 - 0.06 * math.cos(math.pi * u * 4); tilt = 0.1 * math.sin(math.pi * u * 2); t = u
    ctx.save()
    ctx.translate(CX, CY + FEET + bob)
    if streaks:
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for k, yy in enumerate((-1.2, -0.7, -0.2)):
            ctx.move_to(-R * (0.75 + 0.1 * k), yy * R); ctx.line_to(-R * (1.5 + 0.15 * k), yy * R)
            ctx.set_source_rgba(0.93, 0.88, 0.8, 0.55 - k * 0.12); ctx.set_line_width(R * 0.06); ctx.stroke()
    ctx.rotate(tilt); ctx.scale(sx, sy); ctx.translate(0, -FEET)
    ctx.push_group()
    E.draw_effigy(ctx, kind, col, R, t)
    pattern = ctx.pop_group()
    ctx.set_source(pattern); ctx.paint()
    if flash:
        ctx.set_source_rgba(1, 1, 1, 0.75); ctx.mask(pattern)
    if stuff:
        stuffing(ctx, random.Random(i + 7), stuff, R * (0.8 if i == 0 else 1.1))
    ctx.restore()


def render_sheet(kind, ci):
    cols = max(a[1] for a in ANIMS)
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, FW * cols, FH * len(ANIMS)); ctx = cairo.Context(surf)
    for row, (anim, n, fps, loop) in enumerate(ANIMS):
        for i in range(n):
            ctx.save(); ctx.rectangle(i * FW, row * FH, FW, FH); ctx.clip(); ctx.translate(i * FW, row * FH)
            frame(ctx, kind, PCOL3[ci], anim, i, n)
            ctx.restore()
    path = os.path.join(CHAR_DIR, f'{kind}_{COLORS[ci]}.png'); surf.write_to_png(path)
    return path


def render_portrait(ki):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 512, 640); ctx = cairo.Context(s); ctx.translate(256, 400)
    E.POSE['lift'] = (0, 0); E.draw_effigy(ctx, KINDS[ki], PCOL3[ki], 130, 0.3)
    s.write_to_png(os.path.join(CHAR_DIR, f'portrait_{KINDS[ki]}.png'))


def main():
    for k in KINDS:
        for c in range(4):
            render_sheet(k, c)
    for ki in range(4):
        render_portrait(ki)
    meta = {
        "frame_w": FW, "frame_h": FH,
        "origin": {"x": CX, "y": CY, "note": "punto del muñeco que corresponde a su posición en el juego (pies en y≈227)"},
        "draw_radius_px": R,
        "files": "assets/characters/<personaje>_<color>.png",
        "characters": {k: {"name": E.NAMES[k], "role": E.ROLES[k], "portrait": f"portrait_{k}.png"} for k in KINDS},
        "colors": {COLORS[i]: "#%02X%02X%02X" % tuple(int(v * 255) for v in PCOL3[i][:3]) for i in range(4)},
        "animations": {a[0]: {"row": i, "frames": a[1], "fps": a[2], "loop": a[3]} for i, a in enumerate(ANIMS)},
        "facing": "los sprites miran a la derecha; para la izquierda usar flip_h",
    }
    with open(os.path.join(CHAR_DIR, 'characters.json'), 'w', encoding='utf-8') as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=2)
    print('ok', CHAR_DIR)


if __name__ == '__main__':
    main()
