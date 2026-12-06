#!/usr/bin/env python3
"""Fase 17: arte "pintado" estilo ARPG/Hades para trampas, doblón y niebla de la zona.

Mismo formato y tamaño de frames que los sprites de antes (ver assets/arenas/arenas.json e items), así que
el juego los carga sin tocar el código. Todo se genera aquí: Cairo para las formas y numpy para el acabado.

Uso: python3 export_fase17.py [carpeta_raiz_del_proyecto]   (por defecto escribe en out/fase17/)
"""
import math, os, sys, random
import cairo
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter

INK = (0.07, 0.04, 0.09)


def hexc(h, a=1.0):
    h = h.lstrip('#'); return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)


def to_np(s):
    """Superficie Cairo (BGRA premultiplicado) a RGBA float sin premultiplicar."""
    a = np.ndarray((s.get_height(), s.get_width(), 4), np.uint8, s.get_data()).astype(np.float32) / 255
    rgba = a[..., [2, 1, 0, 3]].copy()
    al = rgba[..., 3:4]
    rgba[..., :3] = np.where(al > 0, rgba[..., :3] / np.maximum(al, 1e-4), 0)
    return rgba


def to_img(rgba):
    return Image.fromarray((np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA')


def grain(rgba, seed, amount=0.05, sigma=(0.6, 2.5)):
    """Pincelada sutil sobre el color (no toca el alfa)."""
    g = gaussian_filter(np.random.default_rng(seed).random(rgba.shape[:2]).astype(np.float32), sigma)
    g = (g - g.mean()) / (g.std() + 1e-6)
    rgba[..., :3] *= (1 + amount * g[..., None])
    return rgba


def add_glow(rgba, color, radius, strength, mask=None):
    """Halo aditivo alrededor de lo que brilla (se suma por fuera del sprite con alfa)."""
    m = rgba[..., 3] if mask is None else mask
    g = gaussian_filter(m, radius) * strength
    col = np.array(color[:3], np.float32)
    out = rgba.copy()
    a_new = np.clip(out[..., 3] + g * (1 - out[..., 3]), 0, 1)
    rgb = (out[..., :3] * out[..., 3:4] + col * (g * (1 - out[..., 3]))[..., None]) / np.maximum(a_new[..., None], 1e-4)
    out[..., :3] = rgb; out[..., 3] = a_new
    return out


# ------------------------------------------------------------------ pinchos (3 frames de 80x80)

def pinchos_frame(state):
    S = 4                                   # se dibuja a 4x y se reduce: bordes limpios
    W = 80 * S
    s, c = surf(W, W)
    c.scale(S, S)
    def rr(x, y, w, h, r):
        c.new_sub_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
        c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2); c.close_path()
    # Placa de hierro hundida en el suelo con bisel.
    rr(5, 5, 70, 70, 7)
    g = cairo.LinearGradient(5, 5, 75, 75)
    g.add_color_stop_rgba(0, *hexc('#4A4556')); g.add_color_stop_rgba(0.5, *hexc('#2E2A38')); g.add_color_stop_rgba(1, *hexc('#1B1822'))
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(*INK); c.set_line_width(3.2); c.stroke()
    rr(11, 11, 58, 58, 4)
    g = cairo.LinearGradient(11, 11, 69, 69)
    g.add_color_stop_rgba(0, *hexc('#24202C')); g.add_color_stop_rgba(1, *hexc('#3A3546'))
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(0, 0, 0, 0.55); c.set_line_width(1.4); c.stroke()
    # Remaches en las esquinas.
    for (rx, ry) in [(9, 9), (71, 9), (9, 71), (71, 71)]:
        c.arc(rx, ry, 2.4, 0, 2 * math.pi); c.set_source_rgba(*hexc('#6C6578')); c.fill_preserve()
        c.set_source_rgba(*INK); c.set_line_width(1); c.stroke()
        c.arc(rx - 0.7, ry - 0.7, 0.9, 0, 2 * math.pi); c.set_source_rgba(1, 1, 1, 0.35); c.fill()
    holes = [(22 + i * 18, 22 + j * 18) for j in range(3) for i in range(3)]
    if state == 'warn':
        for (hx, hy) in holes:
            g = cairo.RadialGradient(hx, hy, 0, hx, hy, 11)
            g.add_color_stop_rgba(0, *hexc('#FF5A4A', 0.85)); g.add_color_stop_rgba(1, *hexc('#FF2A40', 0.0))
            c.arc(hx, hy, 11, 0, 2 * math.pi); c.set_source(g); c.fill()
    for (hx, hy) in holes:
        c.arc(hx, hy, 4.4, 0, 2 * math.pi)
        c.set_source_rgba(*(hexc('#FFB08A') if state == 'warn' else hexc('#08060B'))); c.fill_preserve()
        c.set_source_rgba(*INK); c.set_line_width(1.2); c.stroke()
    if state == 'up':
        for (hx, hy) in holes:
            # Sombra de la púa sobre la placa.
            c.move_to(hx - 3, hy + 2); c.line_to(hx + 9, hy + 6); c.line_to(hx + 3, hy + 2); c.close_path()
            c.set_source_rgba(0, 0, 0, 0.45); c.fill()
            # Púa de acero: cara iluminada y cara en sombra, con tinta.
            tip = (hx, hy - 15)
            c.move_to(hx - 5.5, hy + 2.5); c.line_to(*tip); c.line_to(hx, hy + 3.5); c.close_path()
            g = cairo.LinearGradient(hx - 5, hy, hx, hy - 15); g.add_color_stop_rgba(0, *hexc('#9AA0B8')); g.add_color_stop_rgba(1, *hexc('#F2F4FF'))
            c.set_source(g); c.fill()
            c.move_to(hx + 5.5, hy + 2.5); c.line_to(*tip); c.line_to(hx, hy + 3.5); c.close_path()
            g = cairo.LinearGradient(hx, hy, hx + 5, hy - 10); g.add_color_stop_rgba(0, *hexc('#3E4258')); g.add_color_stop_rgba(1, *hexc('#6A6F88'))
            c.set_source(g); c.fill()
            c.move_to(hx - 5.5, hy + 2.5); c.line_to(*tip); c.line_to(hx + 5.5, hy + 2.5); c.line_to(hx, hy + 3.5); c.close_path()
            c.set_source_rgba(*INK); c.set_line_width(1.3); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke()
            # Punta manchada de rojo oscuro.
            c.move_to(hx - 1.6, hy - 10.5); c.line_to(*tip); c.line_to(hx + 1.6, hy - 10.5); c.close_path()
            c.set_source_rgba(*hexc('#B0203A', 0.9)); c.fill()
    rgba = to_np(s)
    rgba = grain(rgba, 7 + len(state), 0.06)
    img = to_img(rgba).resize((80, 80), Image.LANCZOS)
    rgba = np.asarray(img).astype(np.float32) / 255
    if state == 'warn':
        rgba = add_glow(rgba, hexc('#FF3A4A'), 3.0, 0.9)
    return to_img(rgba)


# ------------------------------------------------------------------ fantasma (8 frames de 200x200)

def fantasma_frame(i, n=8):
    S = 2; W = 200 * S
    s, c = surf(W, W); c.scale(S, S)
    t = i / n * 2 * math.pi
    sway = math.sin(t) * 6
    cx, cy = 100, 74 + math.sin(t * 2) * 2.5
    # Cuerpo: capucha y jirones que se deshacen hacia abajo.
    def body_path(scale=1.0):
        c.new_path()
        c.move_to(cx - 30 * scale, cy + 6)
        c.curve_to(cx - 34 * scale, cy - 30 * scale, cx + 34 * scale, cy - 30 * scale, cx + 30 * scale, cy + 6)
        c.curve_to(cx + 34 * scale, cy + 40, cx + 22 + sway, cy + 70, cx + 10 + sway * 1.6, cy + 104)
        c.curve_to(cx + 4 + sway, cy + 82, cx - 2 + sway, cy + 84, cx - 6 + sway * 1.3, cy + 96)
        c.curve_to(cx - 12 + sway, cy + 76, cx - 20, cy + 80, cx - 26 + sway * 0.8, cy + 90)
        c.curve_to(cx - 30, cy + 60, cx - 36 * scale, cy + 34, cx - 30 * scale, cy + 6)
        c.close_path()
    body_path()
    g = cairo.LinearGradient(cx, cy - 30, cx, cy + 104)
    g.add_color_stop_rgba(0, *hexc('#BFF6FF', 0.95)); g.add_color_stop_rgba(0.35, *hexc('#5FC8E0', 0.85))
    g.add_color_stop_rgba(0.6, *hexc('#2A6E90', 0.4)); g.add_color_stop_rgba(1, *hexc('#1A3C60', 0.0))
    c.set_source(g); c.fill_preserve()
    g = cairo.LinearGradient(cx, cy - 30, cx, cy + 60)
    g.add_color_stop_rgba(0, *hexc('#0E2638', 0.85)); g.add_color_stop_rgba(1, *hexc('#0E2638', 0.0))
    c.set_source(g); c.set_line_width(2.2); c.stroke()
    # Hueco de la capucha (oscuro) y ojos de brasa.
    c.new_path()
    c.move_to(cx - 18, cy + 6); c.curve_to(cx - 20, cy - 16, cx + 20, cy - 16, cx + 18, cy + 6)
    c.curve_to(cx + 14, cy + 20, cx - 14, cy + 20, cx - 18, cy + 6); c.close_path()
    g = cairo.RadialGradient(cx, cy + 2, 2, cx, cy + 2, 22)
    g.add_color_stop_rgba(0, *hexc('#04070C', 0.95)); g.add_color_stop_rgba(1, *hexc('#10324A', 0.9))
    c.set_source(g); c.fill()
    for ex in (-7, 7):
        c.save(); c.translate(cx + ex, cy + 2); c.scale(1.0, 0.45)
        c.arc(0, 0, 4.2, 0, 2 * math.pi); c.restore()
        c.set_source_rgba(*hexc('#FF7A4A')); c.fill()
        c.save(); c.translate(cx + ex, cy + 2); c.scale(1.0, 0.45)
        c.arc(0, 0, 1.8, 0, 2 * math.pi); c.restore()
        c.set_source_rgba(*hexc('#FFE6B8')); c.fill()
    # Brazos espectrales que se arrastran.
    for side in (-1, 1):
        c.new_path()
        c.move_to(cx + side * 26, cy + 16)
        c.curve_to(cx + side * 42, cy + 30 + sway * side * 0.5, cx + side * 40, cy + 48, cx + side * 30 + sway, cy + 60)
        c.set_source_rgba(*hexc('#7EDDF0', 0.55)); c.set_line_width(5); c.set_line_cap(cairo.LINE_CAP_ROUND); c.stroke()
    rgba = to_np(s)
    rgba = grain(rgba, 30 + i, 0.05, (1.0, 3.0))
    img = to_img(rgba).resize((200, 200), Image.LANCZOS)
    rgba = np.asarray(img).astype(np.float32) / 255
    rgba = add_glow(rgba, hexc('#5FD8FF'), 9.0, 0.55)
    # Ojos con halo propio.
    eye = np.zeros(rgba.shape[:2], np.float32)
    for ex in (-7, 7):
        eye[int(cy + 2) - 2:int(cy + 2) + 3, int(cx + ex) - 4:int(cx + ex) + 5] = 1
    rgba = add_glow(rgba, hexc('#FF6A3A'), 3.5, 1.2, eye)
    return to_img(rgba)


# ------------------------------------------------------------------ doblón (8 frames de 64x64, girando)

def doblon_frame(i, n=8):
    S = 4; W = 64 * S
    s, c = surf(W, W); c.scale(S, S)
    a = i / n * 2 * math.pi
    sx = max(0.12, abs(math.cos(a)))
    cx, cy, r = 32, 32, 24.0
    c.save(); c.translate(cx, cy); c.scale(sx, 1)
    # Canto (se ve al girar).
    edge_w = (1 - sx) * 5.5
    c.arc(edge_w / max(sx, 0.2), 0, r, 0, 2 * math.pi); c.set_source_rgba(*hexc('#8A5A12')); c.fill()
    c.arc(0, 0, r, 0, 2 * math.pi)
    g = cairo.RadialGradient(-5, -6, 1, 0, 0, r + 2)
    g.add_color_stop_rgba(0, *hexc('#FFF4C2')); g.add_color_stop_rgba(0.35, *hexc('#FFC93A'))
    g.add_color_stop_rgba(0.8, *hexc('#D68A14')); g.add_color_stop_rgba(1, *hexc('#8E5410'))
    c.set_source(g); c.fill_preserve()
    c.set_source_rgba(*INK); c.set_line_width(2.6 / max(sx, 0.35)); c.stroke()
    # Reborde y calavera vudú sencilla acuñada (motivo propio).
    c.arc(0, 0, r - 5.0, 0, 2 * math.pi); c.set_source_rgba(*hexc('#9A5E12', 0.8)); c.set_line_width(1.8); c.stroke()
    if sx > 0.4:
        c.arc(0, -2.0, 8.2, 0, 2 * math.pi); c.set_source_rgba(*hexc('#A8661A', 0.85)); c.fill()
        c.rectangle(-4.6, 4.2, 9.2, 5.2); c.fill()
        for ex in (-3.2, 3.2):
            c.arc(ex, -2.4, 2.2, 0, 2 * math.pi); c.set_source_rgba(*hexc('#FFE9A0')); c.fill()
        for tx in (-2.4, 0, 2.4):
            c.rectangle(tx - 0.5, 4.6, 1.0, 4.4); c.set_source_rgba(*hexc('#7A4610', 0.9)); c.fill()
    c.restore()
    # Brillo que cruza la moneda.
    if i in (0, 1) and sx > 0.5:
        c.save(); c.translate(cx, cy); c.scale(sx, 1); c.arc(0, 0, r - 1, 0, 2 * math.pi); c.clip()
        c.translate(-5 + i * 5, -2); c.rotate(-0.6)
        c.rectangle(-2.2, -30, 4.4, 60); c.set_source_rgba(1, 1, 1, 0.6); c.fill(); c.restore()
    rgba = to_np(s)
    img = to_img(rgba).resize((64, 64), Image.LANCZOS)
    rgba = np.asarray(img).astype(np.float32) / 255
    rgba = add_glow(rgba, hexc('#FFC24A'), 2.5, 0.35)
    return to_img(rgba)


# ------------------------------------------------------------------ niebla de la zona (256x256, se repite)

def niebla():
    W = 256
    rng = np.random.default_rng(4)
    def tile_noise(cell, seed):
        g = np.random.default_rng(seed).random((W // cell, W // cell)).astype(np.float32)
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((W, W), Image.BICUBIC)
        a = np.asarray(img).astype(np.float32) / 255
        return gaussian_filter(a, cell / 3, mode='wrap')
    n = 0.55 * tile_noise(32, 1) + 0.3 * tile_noise(16, 2) + 0.15 * tile_noise(8, 3)
    n = (n - n.min()) / (n.max() - n.min())
    smoke = np.clip((n - 0.25) / 0.6, 0, 1)
    col = np.zeros((W, W, 4), np.float32)
    dark = np.array([0.035, 0.02, 0.05]); ember = np.array([0.32, 0.05, 0.10])
    col[..., :3] = dark + (ember - dark) * (smoke ** 2.2)[..., None]
    col[..., 3] = 0.78 + 0.22 * smoke
    return to_img(col)


# ------------------------------------------------------------------ interfaz: placa del marcador y hueco del hechizo

def panel_hud():
    """Placa del marcador (nine-patch 120x84, márgenes 24): hierro oscuro con esquinas cortadas, sin dorados."""
    S = 4; W, H = 120 * S, 84 * S
    s, c = surf(W, H); c.scale(S, S)
    def plate(x0, y0, x1, y1, k):
        c.new_path(); c.move_to(x0 + k, y0); c.line_to(x1 - k, y0); c.line_to(x1, y0 + k); c.line_to(x1, y1 - k)
        c.line_to(x1 - k, y1); c.line_to(x0 + k, y1); c.line_to(x0, y1 - k); c.line_to(x0, y0 + k); c.close_path()
    plate(3, 3, 117, 81, 9)
    g = cairo.LinearGradient(0, 3, 0, 81)
    g.add_color_stop_rgba(0, *hexc('#221827', 0.94)); g.add_color_stop_rgba(1, *hexc('#0C080F', 0.94))
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(*INK); c.set_line_width(3.0); c.stroke()
    plate(7.5, 7.5, 112.5, 76.5, 6)
    c.set_source_rgba(*hexc('#4C4058', 0.85)); c.set_line_width(1.2); c.stroke()
    c.move_to(12, 5.2); c.line_to(108, 5.2); c.set_source_rgba(*hexc('#7A6A86', 0.45)); c.set_line_width(1.0); c.stroke()
    rgba = grain(to_np(s), 51, 0.05, (1.0, 4.0))
    return to_img(rgba).resize((120, 84), Image.LANCZOS)


def ranura():
    """Hueco del hechizo (192x192): engaste de hierro con remaches y un pozo oscuro."""
    S = 2; W = 192 * S
    s, c = surf(W, W); c.scale(S, S)
    cx = cy = 96
    c.arc(cx, cy, 82, 0, 2 * math.pi)
    g = cairo.LinearGradient(20, 20, 172, 172)
    g.add_color_stop_rgba(0, *hexc('#5A4E64')); g.add_color_stop_rgba(0.5, *hexc('#2E2636')); g.add_color_stop_rgba(1, *hexc('#17121C'))
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(*INK); c.set_line_width(5); c.stroke()
    c.arc(cx, cy, 66, 0, 2 * math.pi)
    g = cairo.RadialGradient(cx, cy - 10, 10, cx, cy, 68)
    g.add_color_stop_rgba(0, *hexc('#1A1220')); g.add_color_stop_rgba(0.85, *hexc('#0B080E')); g.add_color_stop_rgba(1, *hexc('#000000'))
    c.set_source(g); c.fill_preserve(); c.set_source_rgba(*INK); c.set_line_width(3); c.stroke()
    c.arc(cx, cy, 62, math.pi * 0.15, math.pi * 0.85); c.set_source_rgba(*hexc('#FF6A2B', 0.35)); c.set_line_width(2.2); c.stroke()
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        rx, ry = cx + math.cos(a) * 74, cy + math.sin(a) * 74
        c.arc(rx, ry, 3.6, 0, 2 * math.pi); c.set_source_rgba(*hexc('#7A6E86')); c.fill_preserve()
        c.set_source_rgba(*INK); c.set_line_width(1.4); c.stroke()
    rgba = grain(to_np(s), 61, 0.05)
    return to_img(rgba).resize((192, 192), Image.LANCZOS)


# ------------------------------------------------------------------ personajes: sombreado pintado

def pintar_personaje(img):
    """Sombreado en dos tonos y luz de borde sobre los muñecos (sin tocar la tinta ni la silueta).

    Se calcula una "cúpula" a partir de la silueta, se ilumina desde arriba a la izquierda y se pinta:
    sombra violeta en bloque abajo a la derecha, brillo cálido en el canto iluminado y oscuro en los pies.
    """
    from scipy.ndimage import distance_transform_edt
    rgba = np.asarray(img.convert('RGBA')).astype(np.float32) / 255
    a = rgba[..., 3]
    inside = a > 0.5
    d = distance_transform_edt(inside).astype(np.float32)
    R = 26.0
    hmap = np.sqrt(np.clip(d / R, 0, 1)) * R
    hmap = gaussian_filter(hmap, 3.0)
    gy, gx = np.gradient(hmap)
    n = np.stack([-gx, -gy, np.ones_like(gx) * 0.9], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    L = np.array([-0.55, -0.7, 0.45]); L /= np.linalg.norm(L)
    nd = (n * L).sum(-1)
    rgb = rgba[..., :3]
    lum = (rgb * np.array([0.3, 0.55, 0.15])).sum(-1)
    paint = inside & (lum > 0.12)                     # no se toca la tinta
    shadow = smoothstep_np(0.46, 0.38, nd) * paint
    rim = smoothstep_np(0.78, 0.9, nd) * smoothstep_np(9.0, 3.0, d) * paint
    shade_col = np.array([0.52, 0.46, 0.78])
    rgb = rgb * (1 - shadow[..., None] * (1 - shade_col))
    rgb = rgb + rim[..., None] * np.array([1.0, 0.8, 0.55]) * 0.42
    ys = np.arange(rgb.shape[0], dtype=np.float32)[:, None] % 256
    feet = smoothstep_np(170, 228, ys) * paint
    rgb = rgb * (1 - 0.22 * feet[..., None])
    # Más contraste de color (los muñecos destacan sobre el suelo oscuro).
    l2 = (rgb * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
    rgb = l2 + (rgb - l2) * 1.12
    out = rgba.copy(); out[..., :3] = np.clip(rgb, 0, 1)
    return to_img(out)


def smoothstep_np(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)



# ------------------------------------------------------------------ cofre relicario y tinaja (guía "Efigies de ritual")

def objetos_ritual(root):
    """Cofre relicario (6 frames de 224x256) y tinaja de barro con mecha (barril y barril_mecha)."""
    import cairo, math
    from heroes5 import INK, BONE, EMBER, ellipse_path
    from heroes4 import ink_fill, glow, P, stitches, curve_pts
    from gfx import hexc, shade
    # Cofre relicario: 6 frames de 224x256 (la tapa se abre).
    strip = Image.new('RGBA', (224 * 6, 256))
    for f in range(6):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 224, 256); c = cairo.Context(s); c.translate(112, 150)
        r = 60; open_a = f / 5 * 1.1
        if f > 0:
            glow(c, 0, -r * 0.3, r * (0.6 + f * 0.12), hexc('#FFC24A'), 0.25 + f * 0.08)
        def box():
            c.new_path(); c.rectangle(-r * 0.75, -r * 0.35, r * 1.5, r * 0.85)
        ink_fill(c, box, hexc('#5A3A26'), r)
        for x in (-0.5, 0.5):
            c.rectangle(x * r - r * 0.07, -r * 0.35, r * 0.14, r * 0.85); c.set_source_rgba(*INK); c.fill()
        # Cordel cruzado y sello de cera roja.
        c.move_to(-r * 0.75, -r * 0.1); c.line_to(r * 0.75, r * 0.35); c.move_to(-r * 0.75, r * 0.35); c.line_to(r * 0.75, -r * 0.1)
        c.set_source_rgba(*INK); c.set_line_width(r * 0.08); c.stroke()
        c.move_to(-r * 0.75, -r * 0.1); c.line_to(r * 0.75, r * 0.35); c.move_to(-r * 0.75, r * 0.35); c.line_to(r * 0.75, -r * 0.1)
        c.set_source_rgba(*hexc('#A08458')); c.set_line_width(r * 0.04); c.stroke()
        if f < 2:
            ink_fill(c, lambda: ellipse_path(c, 0, r * 0.12, r * 0.17, r * 0.15), hexc('#8A1E24'), r * 0.3, hatch=False, texture=False)
            P(c, [(0, r * 0.03), (r * 0.06, r * 0.12), (0, r * 0.21), (-r * 0.06, r * 0.12)]); c.set_source_rgba(*shade(hexc('#8A1E24'), -0.35)); c.fill()
        # Tapa: trapecio que gira hacia arriba.
        c.save(); c.translate(0, -r * 0.35); c.scale(1, max(0.15, math.cos(open_a)))
        def lid():
            c.new_path(); c.move_to(-r * 0.8, 0); c.line_to(-r * 0.62, -r * 0.42); c.line_to(r * 0.62, -r * 0.42); c.line_to(r * 0.8, 0); c.close_path()
        ink_fill(c, lid, hexc('#6A4630'), r)
        ink_fill(c, lambda: ellipse_path(c, 0, -r * 0.22, r * 0.12, r * 0.1), BONE, r * 0.2, hatch=False, texture=False)
        c.restore()
        if f > 0:
            for k in range(f):
                ink_fill(c, lambda k=k: ellipse_path(c, (k - f / 2) * r * 0.22, -r * (0.45 + 0.05 * k), r * 0.1, r * 0.1), hexc('#FFC93A'), r * 0.2, hatch=False, texture=False)
        s.write_to_png('/tmp/c.png'); strip.paste(Image.open('/tmp/c.png'), (f * 224, 0))
    strip.save(os.path.join(root, 'assets/items/cofre.png'))
    # Tinaja de barro sellada con cera (barril) y su mecha encendida (4 frames).
    def jar(c, lit, f):
        r = 70
        def body():
            c.new_path(); c.move_to(-r * 0.3, -r * 0.62); c.curve_to(-r * 0.95, -r * 0.4, -r * 0.85, r * 0.6, -r * 0.3, r * 0.7)
            c.line_to(r * 0.3, r * 0.7); c.curve_to(r * 0.85, r * 0.6, r * 0.95, -r * 0.4, r * 0.3, -r * 0.62); c.close_path()
        ink_fill(c, body, hexc('#8A4A2A'), r)
        stitches(c, curve_pts((-r * 0.75, r * 0.0), (0, r * 0.2), (r * 0.75, r * 0.0), 8), r, col=(0.1, 0.06, 0.05, 0.6))
        c.move_to(-r * 0.6, -r * 0.25); c.curve_to(-r * 0.2, -r * 0.1, r * 0.2, -r * 0.1, r * 0.6, -r * 0.25)
        c.set_source_rgba(*INK); c.set_line_width(r * 0.08); c.stroke()
        ink_fill(c, lambda: ellipse_path(c, 0, -r * 0.66, r * 0.34, r * 0.12), hexc('#8A1E24'), r * 0.4, hatch=False, texture=False)
        # Calavera pintada con ceniza: avisa de que explota.
        ink_fill(c, lambda: ellipse_path(c, 0, r * 0.25, r * 0.2, r * 0.18), hexc('#D8CCB0'), r * 0.3, hatch=False, texture=False)
        for x in (-0.07, 0.07):
            c.arc(x * r, r * 0.24, r * 0.045, 0, 2 * math.pi); c.set_source_rgba(*INK); c.fill()
        c.move_to(0, -r * 0.7); c.curve_to(r * 0.15, -r * 0.9, r * 0.05, -r * 1.0, r * 0.2, -r * 1.1)
        c.set_source_rgba(*INK); c.set_line_width(r * 0.06); c.stroke()
        c.move_to(0, -r * 0.7); c.curve_to(r * 0.15, -r * 0.9, r * 0.05, -r * 1.0, r * 0.2, -r * 1.1)
        c.set_source_rgba(*hexc('#A08458')); c.set_line_width(r * 0.03); c.stroke()
        if lit:
            glow(c, r * 0.2, -r * 1.12, r * (0.35 + 0.06 * (f % 2)), EMBER, 0.8)
            c.arc(r * 0.2, -r * 1.12, r * 0.06, 0, 2 * math.pi); c.set_source_rgba(1, 0.9, 0.6, 1); c.fill()
    for name, n, lit in (('barril', 1, False), ('barril_mecha', 4, True)):
        strip = Image.new('RGBA', (240 * n, 240))
        for f in range(n):
            s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 240, 240); c = cairo.Context(s); c.translate(120, 135)
            jar(c, lit, f); s.write_to_png('/tmp/j.png'); strip.paste(Image.open('/tmp/j.png'), (f * 240, 0))
        strip.save(os.path.join(root, f'assets/arenas/trampas/{name}.png'))


# ------------------------------------------------------------------ retratos del marcador y fondo del menú con las efigies

def _effigy_adapter(ctx, d, t=0.0, *args, **kwargs):
    """Dibuja una efigie donde el código viejo dibujaba un muñeco (mismo centro y radio que Doll)."""
    from heroes5 import draw_effigy
    ctx.save(); ctx.translate(d.x, d.y)
    if getattr(d, 'face', 1) == -1:
        ctx.scale(-1, 1)
    draw_effigy(ctx, d.kind, d.col, d.r, t)
    ctx.restore()


def retratos_y_menu(root):
    import math, cairo
    import export_ui
    from heroes import KINDS, PCOL3
    from world import Doll
    from gfx import shade
    ui = os.path.join(root, 'assets', 'ui'); os.makedirs(ui, exist_ok=True)
    for ki, kind in enumerate(KINDS):
        for ci, cname in enumerate(['coral', 'azul', 'lima', 'hueso']):
            surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, 112, 112); c = cairo.Context(surf); c.scale(2, 2)
            c.arc(28, 28, 26, 0, 2 * math.pi); c.save(); c.clip()
            g = cairo.RadialGradient(28, 22, 4, 28, 28, 32)
            g.add_color_stop_rgba(0, *shade(PCOL3[ci], -0.45)); g.add_color_stop_rgba(1, *shade(PCOL3[ci], -0.78)); c.set_source(g); c.paint()
            d = Doll(ki); d.kind = kind; d.col = PCOL3[ci]; d.r = 32; d.x, d.y = 28, 28 + 0.74 * 32
            _effigy_adapter(c, d, 0.3); c.restore()
            c.arc(28, 28, 26, 0, 2 * math.pi); c.set_source_rgba(*PCOL3[ci]); c.set_line_width(3); c.stroke()
            surf.write_to_png(os.path.join(ui, f'retrato_{kind}_{cname}.png'))
    for ki, kind in enumerate(KINDS):     # Doll(i) del menú usa el personaje i
        pass
    old = export_ui.draw_hero
    export_ui.draw_hero = lambda ctx, d, t, *a, **k: _effigy_adapter(ctx, _with_kind(d), t)
    try:
        export_ui.menu_background(os.path.join(ui, 'menu_fondo.png'))
    finally:
        export_ui.draw_hero = old


def _with_kind(d):
    from heroes import KINDS, PCOL3
    if not getattr(d, 'kind', None) or d.kind not in KINDS:
        d.kind = KINDS[getattr(d, 'pid', 0) % 4]
    if not hasattr(d, 'col') or d.col is None:
        d.col = PCOL3[KINDS.index(d.kind)]
    return d



def minis(root, fondos_dir):
    """Miniaturas de arena (votación y pantalla de carga) sacadas de los fondos en relieve."""
    from PIL import ImageDraw
    ui = os.path.join(root, 'assets', 'ui')
    for a in ('cripta', 'biblioteca', 'cienaga', 'taller'):
        src = os.path.join(fondos_dir, f'relieve_{a}.png')
        if not os.path.exists(src):
            continue
        old = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'ui', f'arena_{a}_mini.png')
        size = Image.open(old).size if os.path.exists(old) else (480, 256)
        im = Image.open(src).convert('RGBA')
        im = im.crop((40, 40, im.width - 40, im.height - 40)).resize(size, Image.LANCZOS)
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, size[0] - 1, size[1] - 1), outline=(18, 11, 16, 255), width=4)
        im.save(os.path.join(ui, f'arena_{a}_mini.png'))



# ------------------------------------------------------------------ corona de alfileres, cintas y rejillas de vapor

def corona(root):
    """Corona del que va primero: un aro de cordel con alfileres de cabeza roja (más alfileres = más vudú)."""
    import cairo, math
    from heroes5 import INK
    from heroes4 import glow
    from gfx import hexc
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 96, 72); c = cairo.Context(s)
    glow(c, 48, 30, 40, hexc('#FF3A4A'), 0.35)
    for k in range(5):
        a = math.pi * (1.15 + k * 0.175)
        x0, y0 = 48 + math.cos(a) * 30, 58 + math.sin(a) * 14
        x1, y1 = 48 + math.cos(a) * 36, 58 + math.sin(a) * 40
        c.move_to(x0, y0); c.line_to(x1, y1); c.set_source_rgba(*INK); c.set_line_width(5); c.set_line_cap(cairo.LINE_CAP_ROUND); c.stroke()
        c.move_to(x0, y0); c.line_to(x1, y1); c.set_source_rgba(*hexc('#D8DCE6')); c.set_line_width(2.2); c.stroke()
        c.arc(x1, y1, 6.5, 0, 2 * math.pi); c.set_source_rgba(*INK); c.fill()
        c.arc(x1, y1, 5, 0, 2 * math.pi); c.set_source_rgba(*hexc('#E0283A')); c.fill()
        c.arc(x1 - 1.6, y1 - 1.8, 1.6, 0, 2 * math.pi); c.set_source_rgba(1, 1, 1, 0.85); c.fill()
    for (lw, col) in ((9, INK), (5, hexc('#A08458'))):
        c.save(); c.translate(48, 58); c.scale(1, 0.42); c.arc(0, 0, 32, math.pi * 1.05, math.pi * 1.95); c.restore()
        c.set_source_rgba(*col); c.set_line_width(lw); c.stroke()
    s.write_to_png(os.path.join(root, 'assets', 'characters', 'crown.png'))


def cintas_y_vapor(root):
    import cairo, math
    from heroes5 import INK
    from heroes4 import glow, metal_fill
    from gfx import hexc
    tr = os.path.join(root, 'assets', 'arenas', 'trampas'); os.makedirs(tr, exist_ok=True)
    # Cinta: cuero oscuro con remaches y galones cosidos que avanzan 20 px por frame.
    out = Image.new('RGBA', (320, 80))
    for f in range(4):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 80, 80); c = cairo.Context(s)
        g = cairo.LinearGradient(0, 4, 0, 76); g.add_color_stop_rgba(0, *hexc('#3A2C26')); g.add_color_stop_rgba(0.5, *hexc('#2A201C')); g.add_color_stop_rgba(1, *hexc('#1A1412'))
        c.rectangle(0, 4, 80, 72); c.set_source(g); c.fill()
        for k in range(-1, 3):
            x = k * 40 + f * 10
            c.move_to(x + 8, 18); c.line_to(x + 26, 40); c.line_to(x + 8, 62)
            c.set_source_rgba(*INK); c.set_line_width(9); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke()
            c.move_to(x + 8, 18); c.line_to(x + 26, 40); c.line_to(x + 8, 62)
            c.set_dash([5, 3]); c.set_source_rgba(*hexc('#C8A86A')); c.set_line_width(3.5); c.stroke(); c.set_dash([])
        for y in (9, 71):
            c.rectangle(0, y - 3, 80, 6); c.set_source_rgba(*hexc('#4A4048')); c.fill()
            for k in range(4):
                c.arc((k * 20 + f * 5) % 80 + 4, y, 2.2, 0, 2 * math.pi); c.set_source_rgba(*hexc('#9A9098')); c.fill()
        s.write_to_png('/tmp/cinta.png'); out.paste(Image.open('/tmp/cinta.png'), (f * 80, 0))
    out.save(os.path.join(tr, 'cinta.png'))
    # Rodillo de hierro que gira.
    out = Image.new('RGBA', (320, 80))
    for f in range(4):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 80, 80); c = cairo.Context(s)
        metal_fill(c, lambda: (c.new_path(), c.arc(40, 40, 30, 0, 2 * math.pi)), hexc('#6A6470'), 40)
        for k in range(4):
            a = f * math.pi / 8 + k * math.pi / 2
            c.move_to(40, 40); c.line_to(40 + math.cos(a) * 26, 40 + math.sin(a) * 26)
        c.set_source_rgba(*INK); c.set_line_width(4); c.stroke()
        c.arc(40, 40, 7, 0, 2 * math.pi); c.set_source_rgba(*hexc('#B8863A')); c.fill_preserve(); c.set_source_rgba(*INK); c.set_line_width(2); c.stroke()
        s.write_to_png('/tmp/rod.png'); out.paste(Image.open('/tmp/rod.png'), (f * 80, 0))
    out.save(os.path.join(tr, 'cinta_rodillo.png'))
    # Rejilla de vapor (y su aviso: las ranuras se ponen al rojo).
    def rejilla(c, heat):
        metal_fill(c, lambda: (c.new_path(), c.arc(160, 160, 122, 0, 2 * math.pi)), hexc('#4A4652'), 160)
        c.arc(160, 160, 100, 0, 2 * math.pi); c.set_source_rgba(*hexc('#141016')); c.fill()
        if heat > 0:
            glow(c, 160, 160, 150, hexc('#FF4A2A'), 0.35 * heat)
        for k in range(-3, 4):
            c.rectangle(160 + k * 26 - 7, 160 - math.sqrt(max(0, 92 ** 2 - (k * 26) ** 2)) + 8, 14, 2 * math.sqrt(max(0, 92 ** 2 - (k * 26) ** 2)) - 16)
        c.set_source_rgba(*(hexc('#FF7A3A') if heat > 0 else hexc('#060406'))); c.fill()
        for k in range(8):
            a = k * math.pi / 4 + math.pi / 8
            c.arc(160 + math.cos(a) * 111, 160 + math.sin(a) * 111, 6, 0, 2 * math.pi); c.set_source_rgba(*hexc('#8A8492')); c.fill_preserve()
            c.set_source_rgba(*INK); c.set_line_width(2.5); c.stroke()
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 320, 320); rejilla(cairo.Context(s), 0); s.write_to_png(os.path.join(tr, 'vapor_rejilla.png'))
    out = Image.new('RGBA', (1280, 320))
    for f in range(4):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 320, 320); rejilla(cairo.Context(s), 0.35 + 0.65 * (0.5 + 0.5 * math.sin(f * math.pi / 2)))
        s.write_to_png('/tmp/av.png'); out.paste(Image.open('/tmp/av.png'), (f * 320, 0))
    out.save(os.path.join(tr, 'vapor_aviso.png'))


def strip(frames):
    w, h = frames[0].size
    out = Image.new('RGBA', (w * len(frames), h), (0, 0, 0, 0))
    for k, f in enumerate(frames):
        out.paste(f, (k * w, 0))
    return out


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), 'out', 'fase17')
    paths = {
        'pinchos': os.path.join(root, 'assets/arenas/trampas/pinchos.png'),
        'fantasma': os.path.join(root, 'assets/arenas/trampas/fantasma.png'),
        'doblon': os.path.join(root, 'assets/items/doblon.png'),
        'niebla': os.path.join(root, 'assets/ui/zona_niebla.png'),
        'panel': os.path.join(root, 'assets/ui/panel.png'),
        'ranura': os.path.join(root, 'assets/ui/hechizo_ranura.png'),
    }
    for p in paths.values():
        os.makedirs(os.path.dirname(p), exist_ok=True)
    strip([pinchos_frame(s) for s in ('down', 'warn', 'up')]).save(paths['pinchos'])
    strip([fantasma_frame(i) for i in range(8)]).save(paths['fantasma'])
    strip([doblon_frame(i) for i in range(8)]).save(paths['doblon'])
    niebla().save(paths['niebla'])
    panel_hud().save(paths['panel'])
    ranura().save(paths['ranura'])
    for k, p in paths.items():
        print('ok', k, p)
    os.makedirs(os.path.join(root, 'assets/items'), exist_ok=True)
    objetos_ritual(root)
    print('ok cofre y tinaja')
    retratos_y_menu(root)
    print('ok retratos y menú')
    minis(root, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'))
    print('ok miniaturas')
    os.makedirs(os.path.join(root, 'assets', 'characters'), exist_ok=True)
    corona(root); cintas_y_vapor(root)
    print('ok corona, cintas y vapor')
    # Opcional (ya no se usa con las efigies): sombreado pintado sobre hojas de sprites3.py.
    src = sys.argv[2] if len(sys.argv) > 2 else ''
    dst = os.path.join(root, 'assets', 'characters')
    if src and os.path.isdir(src):
        os.makedirs(dst, exist_ok=True)
        for f in sorted(os.listdir(src)):
            if f.endswith('.png') and '_' in f and not f.startswith('portrait'):
                pintar_personaje(Image.open(os.path.join(src, f))).save(os.path.join(dst, f))
        print('ok personajes', dst)


if __name__ == '__main__':
    main()
