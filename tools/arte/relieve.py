#!/usr/bin/env python3
"""Fondos de arena "en relieve", estilo ARPG oscuro (fase 17).

En vez de formas planas con contorno (cartoon), cada arena se construye como un mapa de alturas
(suelo, muros y obstáculos) con su color de material, y luego se ilumina: luz de luna fría con sombras
proyectadas, braseros y antorchas cálidas con su propia sombra, oclusión en juntas y grietas y brillo
propio (brasas, velas, runas). Todo sale de este script: sin imágenes de terceros.

Uso: python3 relieve.py <arena|todas> [carpeta_salida]
"""
import math, os, random, sys, json
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
import arenas as AR

S = 2                                   # exportación al doble
PAD = AR.PAD                            # banda de muro alrededor de la arena (40 px)
AW, AH = AR.AW, AR.AH
WW, WH = (AW + 2 * PAD) * S, (AH + 2 * PAD) * S       # 2560 x 1360
yy, xx = np.mgrid[0:WH, 0:WW].astype(np.float32)
wx, wy = xx / S - PAD, yy / S - PAD                    # coordenadas del mundo (arena: 0..1200 x 0..600)
T = AR.TILE


# ---------------------------------------------------------------- utilidades

def hexrgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


_noise_cache = {}
def value_noise(cell, seed):
    """Ruido suave (cell en px de imagen): rejilla aleatoria con interpolación bicúbica."""
    key = (cell, seed)
    if key not in _noise_cache:
        g = np.random.default_rng(seed).random((int(WH / cell) + 4, int(WW / cell) + 4)).astype(np.float32)
        _noise_cache[key] = map_coordinates(g, np.array([yy / cell, xx / cell]), order=3, mode='wrap').astype(np.float32)
    return _noise_cache[key]


def fbm(base_cell, octaves, seed, gain=0.5):
    total = np.zeros((WH, WW), np.float32); amp = 1.0; norm = 0.0; cell = base_cell
    for o in range(octaves):
        total += amp * value_noise(cell, seed + o * 31); norm += amp; amp *= gain; cell = max(2.0, cell / 2)
    return total / norm


def ridged(cell, seed, octaves=3):
    """Líneas finas y serpenteantes (grietas, venas): 1 - |2n - 1| del fbm."""
    n = fbm(cell, octaves, seed)
    return 1 - np.abs(2 * n - 1)


def win(cx, cy, r):
    """Ventana de píxeles alrededor de un punto del mundo (para estampar cosas pequeñas sin tocar toda la imagen)."""
    x0 = max(0, int((cx - r + PAD) * S)); x1 = min(WW, int((cx + r + PAD) * S) + 1)
    y0 = max(0, int((cy - r + PAD) * S)); y1 = min(WH, int((cy + r + PAD) * S) + 1)
    return slice(y0, y1), slice(x0, x1)


def rbox(cx, cy, hw, hh, rad, sl=None):
    """Distancia con signo a una caja de esquinas redondeadas (negativa dentro)."""
    X = wx if sl is None else wx[sl]; Y = wy if sl is None else wy[sl]
    qx = np.abs(X - cx) - (hw - rad); qy = np.abs(Y - cy) - (hh - rad)
    return np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - rad


def disc(cx, cy, r, sl=None):
    X = wx if sl is None else wx[sl]; Y = wy if sl is None else wy[sl]
    return np.sqrt((X - cx) ** 2 + (Y - cy) ** 2) - r


# ---------------------------------------------------------------- escena

class Scene:
    """Mapa de alturas (px de mundo), color, brillo propio y luces."""

    def __init__(self):
        self.h = np.zeros((WH, WW), np.float32)
        self.alb = np.zeros((WH, WW, 3), np.float32)
        self.emit = np.zeros((WH, WW, 3), np.float32)
        self.ao_extra = np.zeros((WH, WW), np.float32)
        self.lights = []          # (x, y, z, color, intensidad, radio)
        self.gloss = np.zeros((WH, WW), np.float32)
        self.ink = np.zeros((WH, WW), np.float32)       # trazos de tinta (estilo pintado a mano)

    def put(self, sl, height, color, mask, mode='max'):
        """Pone un objeto: donde su altura gana, manda su color."""
        cur = self.h[sl]
        new = np.maximum(cur, height) if mode == 'max' else cur + height
        win_mask = np.clip(mask, 0, 1)
        if color is not None:
            col = color if color.ndim == 3 else np.broadcast_to(color, cur.shape + (3,))
            self.alb[sl] = self.alb[sl] * (1 - win_mask[..., None]) + col * win_mask[..., None]
        self.h[sl] = np.where(win_mask > 0.001, cur * (1 - win_mask) + new * win_mask, cur)

    def light(self, x, y, z, color, power, radius):
        self.lights.append((x, y, z, hexrgb(color) if isinstance(color, str) else np.array(color, np.float32), power, radius))


def ashlar(seed, row_min, row_max, w_min, w_max, warp=1.6, broken=0.22, missing=0.0):
    """Losas talladas en hileras (aparejo irregular): distancia al borde, id de losa y máscara de huecos."""
    r = random.Random(seed)
    qx = wx + (value_noise(26, seed + 1) - 0.5) * warp * 2
    qy = wy + (value_noise(26, seed + 2) - 0.5) * warp * 2
    edge = np.full((WH, WW), 50.0, np.float32)
    sid = np.zeros((WH, WW), np.int32)
    gone = np.zeros((WH, WW), np.float32)
    y = -PAD - r.uniform(0, row_max); n = 0
    while y < AH + PAD:
        rh = r.uniform(row_min, row_max)
        rows = (qy >= y) & (qy < y + rh)
        bounds = [-PAD - r.uniform(0, w_max)]
        while bounds[-1] < AW + PAD:
            bounds.append(bounds[-1] + r.uniform(w_min, w_max))
        b = np.array(bounds, np.float32)
        xs = qx[rows]; ys = qy[rows]
        k = np.clip(np.searchsorted(b, xs) - 1, 0, len(b) - 2)
        dx = np.minimum(xs - b[k], b[k + 1] - xs); dy = np.minimum(ys - y, y + rh - ys)
        rc = 3.0
        corner = (dx < rc) & (dy < rc)
        e = np.where(corner, rc - np.sqrt((rc - dx) ** 2 + (rc - dy) ** 2), np.minimum(dx, dy))
        ids = n + k
        # Algunas losas están partidas en dos por una grieta recta y mordida.
        e_final = e.copy(); ids_final = ids.copy()
        for j in range(len(b) - 1):
            rr = random.Random(seed * 1000 + n + j)
            if rr.random() < broken:
                m = k == j
                cxs = (b[j] + b[j + 1]) / 2 + rr.uniform(-0.25, 0.25) * (b[j + 1] - b[j]); cys = y + rh / 2
                ang = rr.uniform(0, math.pi)
                nx, ny = math.cos(ang), math.sin(ang)
                d = (xs[m] - cxs) * nx + (ys[m] - cys) * ny
                d = np.abs(d)
                e_final[m] = np.minimum(e[m], d * 1.5)
                side = ((xs[m] - cxs) * nx + (ys[m] - cys) * ny) > 0
                ids_final[m] = np.where(side, ids[m] + 50000, ids[m])
            if missing and rr.random() < missing:
                gm = np.zeros(rows.sum(), bool); gm[k == j] = True
                tmp = gone[rows]; tmp[gm] = 1.0; gone[rows] = tmp
        edge[rows] = e_final; sid[rows] = ids_final
        n += len(b) + 1
        y += rh
    return edge, sid, gone


def pebbles(scene, rng, count, region, rmin, rmax, color, avoid=None, hscale=0.55):
    """Piedrecitas y cascotes sueltos (pequeños, con su sombra)."""
    x0, y0, x1, y1 = region
    for _ in range(count):
        cx, cy = rng.uniform(x0, x1), rng.uniform(y0, y1)
        if avoid is not None and avoid(cx, cy):
            continue
        rad = rng.uniform(rmin, rmax)
        sl = win(cx, cy, rad + 2)
        ang = rng.uniform(0, math.pi)
        X = wx[sl] - cx; Y = wy[sl] - cy
        u = X * math.cos(ang) + Y * math.sin(ang); v = -X * math.sin(ang) + Y * math.cos(ang)
        d = np.sqrt((u / 1.0) ** 2 + (v / rng.uniform(0.55, 0.9)) ** 2) / rad
        bump = np.sqrt(np.clip(1 - d ** 2, 0, 1)) * rad * hscale
        mask = smoothstep(1.0, 0.8, d)
        tint = color * rng.uniform(0.75, 1.15)
        scene.put(sl, scene.h[sl] + bump, tint, mask)


# ---------------------------------------------------------------- iluminación

def brush(seed, sigma_long=7.0, angle_deg=20.0):
    """Textura de pincelada: ruido estirado en una dirección (se pinta a un cuarto y se amplía)."""
    q = 2
    g = np.random.default_rng(seed).random((WH // q + 40, WW // q + 40)).astype(np.float32)
    from scipy.ndimage import rotate
    g = rotate(g, angle_deg, reshape=False, mode='wrap', order=1)
    g = gaussian_filter(g, (0.8, sigma_long))
    g = rotate(g, -angle_deg, reshape=False, mode='wrap', order=1)[20:20 + WH // q, 20:20 + WW // q]
    g = (g - g.mean()) / (g.std() + 1e-6)
    return zoom(g, q, order=1)[:WH, :WW]


def shade(scene, ambient, key_dir, key_col, shadow_soft=0.3, fog=None, grade_sat=0.86, exposure=1.0,
          cel=0.0, ink_col='#120A18', ink_auto=0.0, shadow_tint=None):
    h = scene.h
    gy, gx = np.gradient(h)
    gx *= S; gy *= S
    n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # Luz de luna (direccional, fría) con sombra proyectada.
    L = np.array(key_dir, np.float32); L /= np.linalg.norm(L)
    diff = np.clip((n * L).sum(-1), 0, 1)
    lxy = np.linalg.norm(L[:2]); step = -L[:2] / lxy; rise = L[2] / lxy / S
    shadow = np.ones_like(h)
    for k in range(2, 220, 3):
        sx, sy = int(round(step[0] * k)), int(round(step[1] * k))
        shifted = np.roll(np.roll(h, sy, axis=0), sx, axis=1)
        occl = smoothstep(0.0, 2.0, shifted - (h + k * rise * 1.0))
        shadow = np.minimum(shadow, 1 - occl * (1 - shadow_soft))
    shadow = gaussian_filter(shadow, 1.6)
    # Oclusión ambiental: juntas, grietas y pie de muros y obstáculos.
    ao = np.clip(1 - np.clip((gaussian_filter(h, 6) - h) * 0.16, 0, 1) - np.clip((gaussian_filter(h, 22) - h) * 0.035, 0, 0.55), 0.2, 1)
    ao *= (1 - scene.ao_extra)
    light = np.array(ambient, np.float32)[None, None, :] * ao[..., None] + np.array(key_col, np.float32) * (diff * shadow)[..., None]
    # Luces puntuales (antorchas, braseros, velas) con sombras calculadas a un cuarto de resolución.
    q = 4
    hq = h[::q, ::q]
    qy_, qx_ = np.mgrid[0:hq.shape[0], 0:hq.shape[1]].astype(np.float32)
    pwx, pwy = qx_ * q / S - PAD, qy_ * q / S - PAD
    spec_total = np.zeros_like(light)
    for (lx, ly, lz, col, power, radius) in scene.lights:
        dxw, dyw, dz = lx - wx, ly - wy, lz - h
        dist = np.sqrt(dxw ** 2 + dyw ** 2 + dz ** 2) + 1e-3
        Lv = np.stack([dxw / dist, dyw / dist, dz / dist], -1)
        nd = np.clip((n * Lv).sum(-1), 0, 1)
        att = np.clip(1 - (dist / radius) ** 2, 0, 1) ** 2 + 0.12 * np.clip(1 - dist / (radius * 1.8), 0, 1)
        # Sombra: se recorre el rayo hacia la luz a baja resolución.
        sh = np.ones_like(hq)
        hp = hq
        for t in np.linspace(0.04, 0.92, 22):
            sxw = pwx + (lx - pwx) * t; syw = pwy + (ly - pwy) * t
            hs = map_coordinates(hq, [(syw + PAD) * S / q, (sxw + PAD) * S / q], order=1, mode='nearest')
            hray = hp + (lz - hp) * t
            sh = np.minimum(sh, 1 - smoothstep(0.5, 4.0, hs - hray) * 0.85)
        sh = zoom(gaussian_filter(sh, 1.0), q, order=1)[:WH, :WW]
        if sh.shape != h.shape:
            sh = np.pad(sh, ((0, WH - sh.shape[0]), (0, WW - sh.shape[1])), mode='edge')
        contrib = (nd * att * sh * power)[..., None] * col
        light += contrib
        # Brillo especular sobre lo húmedo o pulido.
        if scene.gloss.any():
            hv = Lv + np.array([0, 0.35, 0.94], np.float32)
            hv /= np.linalg.norm(hv, axis=-1, keepdims=True)
            spec = np.clip((n * hv).sum(-1), 0, 1) ** 40 * att * sh * power * scene.gloss
            spec_total += spec[..., None] * col
    if cel:
        # Luz en bandas suaves, como pintada a mano (cuatro tonos y transiciones cortas).
        lum = light.mean(-1) + 1e-4
        bands = 4.0
        f = lum * bands
        stepped = (np.floor(f) + smoothstep(0.42, 0.58, f - np.floor(f))) / bands
        light = light * ((1 - cel) + cel * (stepped / lum))[..., None]
    if shadow_tint is not None:
        # Las sombras no son grises: tiran a violeta.
        dark = np.clip(1 - light.mean(-1) * 1.6, 0, 1)
        light = light + (dark * 0.06)[..., None] * hexrgb(shadow_tint)
    col = scene.alb * light + spec_total + scene.emit
    if ink_auto:
        slope = np.sqrt(gx ** 2 + gy ** 2)
        scene.ink = np.maximum(scene.ink, smoothstep(2.5, 6.0, slope) * ink_auto)
    if scene.ink.any():
        ink = np.clip(scene.ink, 0, 1)
        col = col * (1 - ink[..., None]) + hexrgb(ink_col) * ink[..., None]
    if fog is not None:
        col = col * (1 - fog[0][..., None]) + fog[1] * fog[0][..., None]
    col = col * exposure
    col = col / (1 + 0.35 * col)                      # tono suave, sin quemar los blancos
    lum = (col * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
    col = lum + (col - lum) * grade_sat
    return np.clip(col, 0, 1)


def glow(scene, x, y, radius, color, power):
    """Halo de brillo propio (velas, brasas): se suma al final y no proyecta sombra."""
    sl = win(x, y, radius)
    d = np.sqrt((wx[sl] - x) ** 2 + (wy[sl] - y) ** 2) / radius
    scene.emit[sl] += (np.clip(1 - d, 0, 1) ** 2.2 * power)[..., None] * hexrgb(color)


# ---------------------------------------------------------------- muros (banda alrededor de la arena)

def walls(scene, seed, stone, top, height=58):
    """Muro de sillares alrededor: tapa la banda exterior y hace sombra sobre el suelo."""
    r = random.Random(seed)
    out = (wx < 0) | (wx >= AW) | (wy < 0) | (wy >= AH)
    edge_in = np.minimum(np.minimum(-wx, wx - AW), np.minimum(-wy, wy - AH))   # >0 dentro del muro
    edge_in = np.maximum(np.maximum(-wx, wx - AW), np.maximum(-wy, wy - AH))
    blocks_e, blocks_id, _ = ashlar(seed + 5, 18, 26, 34, 70, warp=0.8, broken=0.15)
    bev = smoothstep(0.4, 3.5, blocks_e)
    per = np.random.default_rng(seed).random(blocks_id.max() + 60000)[blocks_id % (blocks_id.max() + 1)]
    hwall = height + (per - 0.5) * 6 + bev * 3 + fbm(20, 3, seed + 9) * 3 - 6 * (1 - bev)
    lip = smoothstep(0, 3, edge_in)          # el borde interior cae en vertical
    m = out.astype(np.float32)
    col = stone * (0.78 + 0.35 * per[..., None]) * (0.85 + 0.3 * fbm(14, 3, seed + 3)[..., None])
    col = col * (0.6 + 0.4 * bev[..., None])
    scene.h = np.where(out, hwall * (0.35 + 0.65 * lip), scene.h)
    scene.alb = np.where(out[..., None], col, scene.alb)
    # Pie del muro: la suciedad y el musgo se acumulan donde se junta con el suelo.
    near = smoothstep(26, 0, np.minimum(np.minimum(wx, AW - wx), np.minimum(wy, AH - wy))) * (1 - m)
    scene.ao_extra = np.maximum(scene.ao_extra, near * 0.45)


# ---------------------------------------------------------------- obstáculos de la cripta

def ob_sarc(sc, X, Y, Wd, Hd, seed, stone):
    r = random.Random(seed)
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    chip = (value_noise(6, seed) [sl] - 0.5) * 1.6
    base = rbox(cx, cy, Wd / 2 - 1.5, Hd / 2 - 1.5, 3, sl) + chip
    lid = rbox(cx, cy, Wd / 2 - 4.5, Hd / 2 - 4.5, 4, sl) + chip * 0.6
    panel = rbox(cx, cy, Wd / 2 - 9, Hd / 2 - 8.5, 2.5, sl)
    hb = smoothstep(1.0, -1.2, base) * 16
    hl = smoothstep(0.8, -1.8, lid) * 5.0
    hp = smoothstep(0.4, -0.8, panel) * -1.6            # panel rehundido
    # Espada tallada en relieve sobre la tapa.
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    blade = smoothstep(1.6, 0.6, np.abs(Y_)) * smoothstep(0.5, -0.5, X_ - 22) * smoothstep(-0.5, 0.5, X_ + 12)
    guard = smoothstep(1.4, 0.5, np.abs(X_ + 12)) * smoothstep(1.0, 0.0, np.abs(Y_) - 7)
    pommel = smoothstep(0.5, -0.5, np.sqrt((X_ + 20) ** 2 + Y_ ** 2) - 2.6)
    hilt = smoothstep(1.2, 0.4, np.abs(Y_)) * smoothstep(-0.5, 0.5, X_ + 20) * smoothstep(0.5, -0.5, X_ + 12)
    relief = np.maximum.reduce([blade, guard, pommel, hilt]) * 1.6
    crack = smoothstep(0.985, 0.995, ridged(18, seed + 7, 2)[sl]) * (hl > 1)
    hh = hb + hl + (hp + relief) * (hl > 2) - crack * 1.2 + fbm(10, 2, seed + 4)[sl] * 0.8
    mask = smoothstep(0.8, -0.8, base)
    tint = stone * (0.92 + 0.2 * fbm(16, 3, seed + 2)[sl][..., None])
    moss = smoothstep(0.62, 0.8, fbm(30, 3, seed + 11)[sl]) * smoothstep(8, 0, hb + hl - 10)
    tint = tint * (1 - 0.6 * moss[..., None]) + hexrgb('#3B4A2C') * 0.6 * moss[..., None]
    sc.put(sl, sc.h[sl] + hh, tint, mask)


def ob_column(sc, X, Y, Wd, Hd, seed, stone):
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    chip = (value_noise(6, seed)[sl] - 0.5) * 1.4
    plinth = rbox(cx, cy, Wd / 2 - 1.5, Hd / 2 - 1.5, 2.5, sl) + chip
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    rr = np.sqrt(X_ ** 2 + Y_ ** 2); th = np.arctan2(Y_, X_)
    flutes = 0.55 * (0.5 + 0.5 * np.cos(th * 14)) * smoothstep(9, 13, rr)
    shaft = smoothstep(14.5, 13.2, rr + flutes)
    bowl = smoothstep(11.5, 10.5, rr) * smoothstep(7.5, 8.8, rr)       # cuenco de hierro
    coals = smoothstep(8.6, 7.2, rr)
    hh = smoothstep(0.8, -1.0, plinth) * 9 + shaft * 46 + bowl * 4 - coals * 2 + coals * (value_noise(3, seed + 3)[sl]) * 1.6
    mask = smoothstep(0.8, -0.8, plinth)
    tint = np.broadcast_to(stone, hh.shape + (3,)).copy() * (0.9 + 0.2 * fbm(12, 3, seed)[sl][..., None])
    iron = hexrgb('#2A2624')
    tint = np.where((bowl > 0.5)[..., None], iron, tint)
    ember = value_noise(3, seed + 3)[sl]
    tint = np.where((coals > 0.5)[..., None], hexrgb('#1A0E0A') * (0.6 + ember[..., None]), tint)
    sc.put(sl, sc.h[sl] * 0 + hh, tint, mask)
    sc.emit[sl] += (coals * smoothstep(0.35, 0.85, ember))[..., None] * hexrgb('#FF7A2A') * 1.5
    glow(sc, cx, cy, 34, '#FF6A20', 0.35)
    sc.light(cx, cy, 130, '#FF9A4A', 2.0, 300)


def ob_altar(sc, X, Y, Wd, Hd, seed, stone):
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    chip = (value_noise(6, seed)[sl] - 0.5) * 1.4
    body = rbox(cx, cy, Wd / 2 - 1.5, Hd / 2 - 1.5, 2.5, sl) + chip
    top = rbox(cx, cy, Wd / 2 - 4, Hd / 2 - 4, 2, sl) + chip * 0.5
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    # Paño granate caído por el centro, con pliegues.
    cloth = smoothstep(14.5, 12.5, np.abs(X_)) * smoothstep(0.5, -0.5, body)
    folds = np.sin(X_ * 0.9 + np.sin(Y_ * 0.25) * 1.5) * 0.6
    hh = smoothstep(0.8, -1.0, body) * 18 + smoothstep(0.6, -0.8, top) * 3 + cloth * (1.2 + folds)
    mask = smoothstep(0.8, -0.8, body)
    tint = np.broadcast_to(stone, hh.shape + (3,)).copy() * (0.9 + 0.2 * fbm(12, 3, seed)[sl][..., None])
    cloth_col = hexrgb('#5E1420') * (0.8 + 0.3 * (folds[..., None] + 0.6))
    trim = smoothstep(1.2, 0.4, np.abs(np.abs(X_) - 12.8)) * cloth
    tint = tint * (1 - cloth[..., None]) + cloth_col * cloth[..., None]
    tint = tint * (1 - trim[..., None]) + hexrgb('#8A6A3A') * 0.7 * trim[..., None]
    sc.put(sl, hh, tint, mask)
    # Cuenco con brasas en el centro y velas en las esquinas.
    bowl_d = np.sqrt(X_ ** 2 + Y_ ** 2)
    bowl = smoothstep(6.5, 5.5, bowl_d)
    sc.h[sl] += bowl * 2.5 - smoothstep(4.5, 3.5, bowl_d) * 2.0
    sc.alb[sl] = np.where((bowl > 0.5)[..., None], hexrgb('#2B2522'), sc.alb[sl])
    sc.emit[sl] += (smoothstep(4.2, 2.0, bowl_d) * 1.4)[..., None] * hexrgb('#FF5A1E')
    for (ox, oy) in [(-32, -12), (32, -12), (-32, 12), (32, 12), (-24, -13), (25, 13)]:
        ccx, ccy = cx + ox, cy + oy
        s2 = win(ccx, ccy, 6)
        d = np.sqrt((wx[s2] - ccx) ** 2 + (wy[s2] - ccy) ** 2)
        cand = smoothstep(2.6, 1.8, d)
        wax = smoothstep(4.2, 3.0, d + (value_noise(3, seed + 9)[s2] - 0.5) * 2)
        sc.h[s2] += cand * 9 + wax * 0.8
        sc.alb[s2] = np.where((wax > 0.4)[..., None], hexrgb('#D8CDB4') * 0.8, sc.alb[s2])
        sc.emit[s2] += (smoothstep(1.4, 0.0, d) * 2.5)[..., None] * hexrgb('#FFD08A')
        glow(sc, ccx, ccy, 18, '#FFB060', 0.25)
    glow(sc, cx, cy, 30, '#FF5A20', 0.25)
    sc.light(cx, cy - 4, 70, '#FFB070', 0.7, 200)


# ---------------------------------------------------------------- cripta

def ritual_circle(sc, cx, cy, seed):
    """Círculo ritual tallado alrededor del altar, con runas que brillan apenas."""
    sl = win(cx, cy, 130)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    rr = np.sqrt((X_ / 1.0) ** 2 + (Y_ / 1.0) ** 2); th = np.arctan2(Y_, X_)
    ring1 = smoothstep(1.6, 0.6, np.abs(rr - 118)); ring2 = smoothstep(1.4, 0.5, np.abs(rr - 98))
    groove = np.maximum(ring1, ring2)
    # Runas: trazos cortos entre los dos anillos, inventados (no son de ninguna saga).
    r = random.Random(seed)
    runes = np.zeros_like(rr)
    count = 18
    for i in range(count):
        a0 = i * 2 * math.pi / count + r.uniform(-0.03, 0.03)
        for _ in range(r.randint(2, 3)):
            ra = r.uniform(102, 114); rb = r.uniform(102, 114)
            da = r.uniform(-0.08, 0.08); db = r.uniform(-0.08, 0.08)
            p0 = np.array([math.cos(a0 + da) * ra, math.sin(a0 + da) * ra]); p1 = np.array([math.cos(a0 + db) * rb, math.sin(a0 + db) * rb])
            v = p1 - p0; L2 = max(1e-3, v @ v)
            t = np.clip(((X_ - p0[0]) * v[0] + (Y_ - p0[1]) * v[1]) / L2, 0, 1)
            d = np.sqrt((X_ - p0[0] - t * v[0]) ** 2 + (Y_ - p0[1] - t * v[1]) ** 2)
            runes = np.maximum(runes, smoothstep(1.3, 0.5, d))
    cut = np.maximum(groove, runes)
    sc.h[sl] -= cut * 1.6
    sc.alb[sl] *= (1 - 0.45 * cut)[..., None]
    pulse = 0.5 + 0.5 * value_noise(40, seed + 4)[sl]
    sc.emit[sl] += (runes * 0.55 * pulse + groove * 0.12)[..., None] * hexrgb('#FF3D5A')


def polyline_dist(U, V, pts):
    d = np.full(U.shape, 1e3, np.float32)
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        vx, vy = x1 - x0, y1 - y0; L2 = vx * vx + vy * vy
        t = np.clip(((U - x0) * vx + (V - y0) * vy) / L2, 0, 1)
        d = np.minimum(d, np.sqrt((U - x0 - t * vx) ** 2 + (V - y0 - t * vy) ** 2))
    return d


def meander_border(sc, inset=12, width=22, groove=1.1, glow_col=None):
    """Cenefa de greca tallada alrededor de la arena (motivo clásico, sin marcas)."""
    inside = (wx >= 0) & (wx < AW) & (wy >= 0) & (wy < AH)
    dist_edge = np.minimum(np.minimum(wx, AW - wx), np.minimum(wy, AH - wy))
    band = inside & (dist_edge >= inset) & (dist_edge < inset + width)
    v = dist_edge - inset                                   # 0..width a lo ancho de la cenefa
    # Coordenada a lo largo: por cada lado, la posición en ese lado.
    side_lr = np.minimum(wx, AW - wx) < np.minimum(wy, AH - wy)
    u = np.where(side_lr, wy, wx)
    cell = width * 1.1
    U = np.mod(u, cell) / cell * 24.0; V = v / width * 16.0
    key = [(2, 14), (2, 2), (14, 2), (14, 10), (8, 10), (8, 6)]
    d = np.minimum(polyline_dist(U, V, key), np.abs(V - 14.0) + np.where((U > 2) | (U < 0.5), 0, 0))
    d = np.minimum(d, polyline_dist(U, V, [(-1, 14), (25, 14)]))
    d_px = d * cell / 24.0
    cut = smoothstep(groove + 0.6, groove - 0.2, d_px) * band
    frame = (smoothstep(1.4, 0.4, np.abs(v - 0.5)) + smoothstep(1.4, 0.4, np.abs(v - width + 0.5))) * band
    border_stone = band.astype(np.float32)
    sc.alb = sc.alb * (1 - 0.18 * border_stone[..., None])
    sc.h = sc.h - cut * 1.4 + frame * 0.8
    sc.ink = np.maximum(sc.ink, (cut * 0.55 + frame * 0.7) * band)
    if glow_col is not None:
        sc.emit += (cut * 0.10)[..., None] * hexrgb(glow_col)


def surround(sc, seed, wall_stone, cliff, abyss_glow):
    """Fuera de la arena: muro al norte y, en los otros lados, el borde del suelo cae a un abismo con brillo rojo."""
    out = (wx < 0) | (wx >= AW) | (wy < 0) | (wy >= AH)
    outd = np.maximum(np.maximum(-wx, wx - AW), np.maximum(-wy, wy - AH))     # >0 fuera
    north = (wy < 0) & (wx > -PAD + 1) & (wx < AW + PAD - 1) & (wy < np.minimum(wx + 0, AW - wx) * 0 + 0)
    north = wy < np.minimum(0, np.minimum(-np.maximum(-wx, 0), -np.maximum(wx - AW, 0)))
    # Muro norte: sillares grandes, altos (hacen sombra sobre el suelo).
    blocks_e, blocks_id, _ = ashlar(seed + 5, 18, 22, 40, 80, warp=0.6, broken=0.1)
    bev = smoothstep(0.3, 3.0, blocks_e)
    per = (np.random.default_rng(seed).random(200000)[blocks_id % 200000]).astype(np.float32)
    wall_h = 60 + (per - 0.5) * 5 + bev * 3
    wall_col = wall_stone * (0.8 + 0.3 * per[..., None]) * (0.6 + 0.4 * bev[..., None])
    # Acantilado: el canto del suelo se ve caer; abajo, oscuridad con un resplandor rojo.
    face = smoothstep(0, 10, outd)                      # 0 en el borde, 1 a 10 px
    strata = 0.5 + 0.5 * np.sin(outd * 0.9 + value_noise(30, seed + 2) * 6)
    cliff_col = cliff * (0.55 + 0.3 * strata[..., None]) * (1 - 0.75 * smoothstep(2, 22, outd))[..., None]
    cliff_h = -6 - outd * 2.2
    h = np.where(north, wall_h, cliff_h)
    col = np.where(north[..., None], wall_col, cliff_col)
    sc.h = np.where(out, h, sc.h)
    sc.alb = np.where(out[..., None], col, sc.alb)
    glow = (smoothstep(8, 40, outd) * (0.55 + 0.45 * value_noise(60, seed + 7)) * (~north)) * out
    sc.emit += (glow * 0.5)[..., None] * hexrgb(abyss_glow)
    # Línea de tinta en el canto del suelo y sombra de contacto junto al muro.
    edge_ink = smoothstep(1.6, 0.4, np.abs(outd)) * (~north)
    sc.ink = np.maximum(sc.ink, edge_ink * 0.9)
    near_wall = smoothstep(30, 0, wy) * (wy >= 0)
    sc.ao_extra = np.maximum(sc.ao_extra, near_wall * 0.35)


def cripta():
    sc = Scene()
    seed = 3
    edge, sid, gone = ashlar(seed, 46, 78, 60, 150, broken=0.2, missing=0.0)
    nid = int(sid.max()) + 1
    rnd = np.random.default_rng(11).random((nid, 4)).astype(np.float32)
    per = rnd[sid % nid, 0]; hue = rnd[sid % nid, 1]; tiltx = rnd[sid % nid, 2] - 0.5; tilty = rnd[sid % nid, 3] - 0.5
    rough = fbm(120, 5, 21); fine = fbm(14, 3, 41); grit = fbm(4, 2, 61)
    chip = (fbm(10, 3, 13) - 0.5) * 2.4
    bevel = 2.0 + 1.6 * value_noise(22, 14)
    e = edge + chip
    top = smoothstep(0.4, bevel, e)
    h = top * (1.8 + 0.9 * per + tiltx * (wx % 97) * 0.012 + tilty * (wy % 61) * 0.02) + 0.7 * rough * top + 0.18 * fine
    cracks = smoothstep(0.986, 0.995, ridged(110, 91, 2)) * smoothstep(0.6, 0.7, fbm(160, 2, 92)) * top
    h -= cracks * 0.5
    h = h * (1 - gone) + gone * (-0.6 + 0.8 * rough)
    sc.h = h
    # Pizarra azul violácea (inframundo), losas con matices, juntas de tinta.
    tints = np.stack([hexrgb('#4F5274'), hexrgb('#585878'), hexrgb('#4A536E'), hexrgb('#5D5470'), hexrgb('#464A68')])
    t_idx = np.clip((hue * len(tints)).astype(int), 0, len(tints) - 1)
    alb = tints[t_idx] * (0.86 + 0.26 * per[..., None])
    stroke = np.where(hue > 0.5, brush(5, 10.0, 25.0), brush(6, 10.0, -40.0))
    alb *= (0.8 + 0.32 * rough[..., None]) * (1 + 0.035 * stroke[..., None]) * (0.95 + 0.1 * fine[..., None])
    stains = smoothstep(0.55, 0.82, fbm(90, 4, 33))
    alb = alb * (1 - 0.3 * stains[..., None]) + hexrgb('#3A1C34') * 0.3 * stains[..., None]
    dirt = hexrgb('#1E1626')
    alb = alb * top[..., None] + dirt * (1 - top[..., None])
    alb = alb * (1 - gone[..., None]) + hexrgb('#231A28')[None, None] * (0.7 + 0.6 * rough[..., None]) * gone[..., None]
    alb *= (1 - 0.25 * cracks[..., None])
    # Bordes de losa gastados y más claros (luz que pinta el canto).
    rim = smoothstep(bevel + 2.5, bevel, e) * top
    alb = alb * (1 + 0.22 * rim[..., None])
    sc.alb = alb
    sc.ink = smoothstep(1.3, 0.35, e) * 0.85
    sc.gloss = (1 - top) * 0.2 + stains * 0.12
    ritual_circle(sc, AW / 2, AH / 2, 77)
    meander_border(sc, glow_col='#FF3D5A')
    surround(sc, 8, hexrgb('#4A4864'), hexrgb('#3A3550'), '#C2263A')
    rng = random.Random(5)
    def keep_near_wall(x, y):
        return min(x, AW - x, y, AH - y) > 50 and rng.random() < 0.9
    pebbles(sc, rng, 160, (40, 40, AW - 40, AH - 40), 1.2, 3.0, hexrgb('#5E6080'), avoid=keep_near_wall)
    stone = hexrgb('#5E5C80')
    for i, (x, y, w, hh, kind) in enumerate(AR.ARENAS['cripta']['obstacles']):
        X, Y, Wd, Hd = x * T, y * T, w * T, hh * T
        {'sarc': ob_sarc, 'column': ob_column, 'altar': ob_altar}[kind](sc, X, Y, Wd, Hd, 100 + i, stone)
    for (tx, ty) in [(200, -12), (600, -12), (1000, -12)]:
        torch(sc, tx, ty)
    return shade(sc, ambient=(0.16, 0.13, 0.26), key_dir=(-0.45, -0.75, 0.5), key_col=(0.30, 0.34, 0.55),
                 grade_sat=1.12, exposure=1.12, cel=0.55, ink_auto=0.9, shadow_tint='#6A2A9A')


def torch(sc, x, y):
    """Antorcha en el muro: soporte de hierro, llama baked como brillo propio y luz cálida."""
    sl = win(x, y, 9)
    d = np.sqrt((wx[sl] - x) ** 2 + (wy[sl] - y) ** 2)
    cup = smoothstep(5.5, 4.5, d)
    sc.h[sl] = np.maximum(sc.h[sl], cup * 66)
    sc.alb[sl] = np.where((cup > 0.5)[..., None], hexrgb('#2A2420'), sc.alb[sl])
    sc.emit[sl] += (smoothstep(4.2, 0.0, d) * 2.2)[..., None] * hexrgb('#FFB050')
    glow(sc, x, y, 40, '#FF7A30', 0.45)
    sc.light(x, y, 78, '#FF8A3C', 2.6, 330)



# ================================================================ biblioteca

def ob_shelf(sc, X, Y, Wd, Hd, seed):
    """Estantería vista desde arriba: marco de madera oscura y lomos de libros de colores apagados."""
    r = random.Random(seed)
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    Xl, Yl = wx[sl], wy[sl]
    frame = rbox(cx, cy, Wd / 2 - 1.5, Hd / 2 - 1.5, 2, sl)
    inner = rbox(cx, cy, Wd / 2 - 5, Hd / 2 - 5, 1, sl)
    hh = smoothstep(0.8, -0.8, frame) * 52
    wood = hexrgb('#4A2A1C') * (0.85 + 0.25 * brush(seed, 14, 0)[sl][..., None])
    col = np.broadcast_to(wood, hh.shape + (3,)).copy()
    # Lomos: tiras verticales de anchos distintos dentro del marco.
    book_cols = [hexrgb(c) for c in ('#6A1E2A', '#1E3A52', '#2E4A2A', '#5A4A2A', '#3A2448', '#7A5A3A', '#22303E')]
    x = X + 5
    books = np.zeros_like(hh)
    while x < X + Wd - 5:
        bw = r.uniform(3, 7)
        m = (Xl >= x) & (Xl < x + bw - 0.6) & (inner < 0)
        c0 = book_cols[r.randrange(len(book_cols))] * r.uniform(0.75, 1.15)
        col = np.where(m[..., None], c0, col)
        books = np.where(m, r.uniform(-3, 0), books)
        band = m & (np.abs(Yl - cy + r.uniform(-6, 6)) < 1.0)
        col = np.where(band[..., None], hexrgb('#B09A6A') * 0.8, col)
        x += bw
    hh = hh + books * (inner < 0)
    sc.ink[sl] = np.maximum(sc.ink[sl], smoothstep(1.2, 0.3, np.abs(inner)) * 0.6)
    sc.put(sl, hh, col, smoothstep(0.8, -0.8, frame))


def ob_books(sc, X, Y, Wd, Hd, seed):
    """Montón de libros con una vela encima."""
    r = random.Random(seed)
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    hh = np.zeros(wx[sl].shape, np.float32); mask = np.zeros_like(hh)
    col = np.zeros(hh.shape + (3,), np.float32)
    level = 0.0
    for k in range(4):
        ang = r.uniform(-0.35, 0.35)
        bw, bh = r.uniform(26, 34) - k * 2, r.uniform(18, 24) - k * 1.5
        ox, oy = r.uniform(-2, 2), r.uniform(-2, 2)
        X_ = (wx[sl] - cx - ox) * math.cos(ang) + (wy[sl] - cy - oy) * math.sin(ang)
        Y_ = -(wx[sl] - cx - ox) * math.sin(ang) + (wy[sl] - cy - oy) * math.cos(ang)
        d = np.maximum(np.abs(X_) - bw / 2, np.abs(Y_) - bh / 2)
        m = smoothstep(0.6, -0.6, d)
        level += r.uniform(5, 7)
        c0 = hexrgb(r.choice(['#6A1E2A', '#1E3A52', '#2E4A2A', '#3A2448'])) * r.uniform(0.8, 1.1)
        pages = smoothstep(-1.5, -0.5, d) * m
        c1 = c0 * (1 - pages[..., None]) + hexrgb('#CFC2A0') * pages[..., None]
        col = np.where((m > 0.5)[..., None], c1, col)
        hh = np.where(m > 0.5, level, hh); mask = np.maximum(mask, m)
        sc.ink[sl] = np.maximum(sc.ink[sl], smoothstep(1.0, 0.2, np.abs(d)) * 0.8)
    sc.put(sl, hh, col, mask)
    d = np.sqrt((wx[sl] - cx) ** 2 + (wy[sl] - cy) ** 2)
    sc.h[sl] += smoothstep(2.6, 1.8, d) * 8
    sc.alb[sl] = np.where((d < 3.5)[..., None], hexrgb('#D8CDB4') * 0.8, sc.alb[sl])
    sc.emit[sl] += (smoothstep(1.4, 0.0, d) * 2.5)[..., None] * hexrgb('#FFD08A')
    glow(sc, cx, cy, 22, '#FFB060', 0.3)
    sc.light(cx, cy, level + 20, '#FFB46A', 1.1, 170)


def biblioteca():
    sc = Scene()
    # Tarima de madera oscura en tablas largas.
    edge, sid, _ = ashlar(21, 15, 17, 90, 240, warp=0.4, broken=0.03)
    nid = int(sid.max()) + 1
    rnd = np.random.default_rng(5).random((nid, 3)).astype(np.float32)
    per = rnd[sid % nid, 0]; hue = rnd[sid % nid, 1]
    grainl = brush(9, 30.0, 0.0)
    knots = smoothstep(0.82, 0.9, fbm(18, 2, 44))
    top = smoothstep(0.2, 1.4, edge)
    sc.h = top * (1.2 + 0.4 * per) + 0.08 * grainl
    woods = np.stack([hexrgb('#4E2E20'), hexrgb('#5A3624'), hexrgb('#46281C'), hexrgb('#55301F')])
    alb = woods[np.clip((hue * 4).astype(int), 0, 3)] * (0.82 + 0.3 * per[..., None])
    alb *= (1 + 0.09 * grainl[..., None]) * (1 - 0.35 * knots[..., None]) * (0.9 + 0.2 * fbm(140, 3, 7)[..., None])
    sc.alb = alb
    sc.ink = smoothstep(1.0, 0.25, edge) * 0.8
    sc.gloss = top * 0.55
    # Alfombra redonda granate bajo el orbe del centro, con cenefa de hueso.
    cx, cy = AW / 2, AH / 2
    rr = np.sqrt((wx - cx) ** 2 + ((wy - cy) * 1.25) ** 2)
    rug = smoothstep(171, 169, rr)
    th = np.arctan2((wy - cy) * 1.25, wx - cx)
    border = smoothstep(1.4, 0.4, np.abs(rr - 158)) + smoothstep(1.4, 0.4, np.abs(rr - 146))
    motif = smoothstep(0.55, 0.85, np.cos(th * 24) * 0.5 + 0.5) * ((rr > 148) & (rr < 156))
    rings = smoothstep(1.2, 0.4, np.abs(rr - 70)) + smoothstep(1.2, 0.4, np.abs(rr - 110)) * 0.7
    rug_col = hexrgb('#5A1220') * (0.85 + 0.3 * fbm(8, 2, 3)[..., None])
    rug_col = rug_col * (1 - np.clip(border + motif + rings, 0, 1)[..., None]) + hexrgb('#B8A47A') * 0.75 * np.clip(border + motif + rings, 0, 1)[..., None]
    sc.alb = sc.alb * (1 - rug[..., None]) + rug_col * rug[..., None]
    sc.h = sc.h * (1 - rug) + (1.6 + 0.15 * fbm(4, 2, 8)) * rug
    sc.gloss *= (1 - rug)
    sc.ink = np.maximum(sc.ink * (1 - rug), smoothstep(1.6, 0.4, np.abs(rr - 170)) * 0.9)
    # Bases rúnicas de los portales (cian y magenta).
    for h_ in AR.ARENAS['biblioteca']['hazards']:
        if h_['type'] != 'portal':
            continue
        for key in ('a', 'b'):
            px_, py_ = h_[key][0] * T, h_[key][1] * T
            sl = win(px_, py_, 44)
            d = np.sqrt((wx[sl] - px_) ** 2 + (wy[sl] - py_) ** 2)
            disc_m = smoothstep(37, 35, d)
            ring = smoothstep(1.4, 0.4, np.abs(d - 33)) + smoothstep(1.2, 0.4, np.abs(d - 27))
            sc.alb[sl] = sc.alb[sl] * (1 - disc_m[..., None]) + hexrgb('#2A2836') * disc_m[..., None]
            sc.h[sl] = sc.h[sl] * (1 - disc_m) + 2.2 * disc_m - ring * 0.8
            sc.ink[sl] = np.maximum(sc.ink[sl] * (1 - disc_m), ring * 0.5 + smoothstep(1.4, 0.4, np.abs(d - 36)) * 0.8)
            sc.emit[sl] += (ring * 0.35)[..., None] * hexrgb(h_['color'])
            glow(sc, px_, py_, 60, h_['color'], 0.12)
    surround(sc, 31, hexrgb('#3E2A30'), hexrgb('#2E2430'), '#7A2A6A')
    for i, (x, y, w, hh, kind) in enumerate(AR.ARENAS['biblioteca']['obstacles']):
        X, Y, Wd, Hd = x * T, y * T, w * T, hh * T
        (ob_shelf if kind == 'shelf' else ob_books)(sc, X, Y, Wd, Hd, 200 + i)
    for (tx, ty) in [(150, -12), (450, -12), (750, -12), (1050, -12)]:
        torch(sc, tx, ty)
    return shade(sc, ambient=(0.15, 0.12, 0.2), key_dir=(-0.45, -0.75, 0.5), key_col=(0.26, 0.32, 0.5),
                 grade_sat=1.1, exposure=1.15, cel=0.5, ink_auto=0.9, shadow_tint='#5A2A7A')


# ================================================================ ciénaga

def ob_rock(sc, X, Y, Wd, Hd, seed, big=False):
    r = random.Random(seed)
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    rx, ry = Wd / 2 - 2, Hd / 2 - 2
    th = np.arctan2(Y_, X_)
    wob = 1 + 0.08 * np.sin(th * 3 + r.uniform(0, 6)) + 0.05 * np.sin(th * 7 + r.uniform(0, 6))
    d = np.sqrt((X_ / rx) ** 2 + (Y_ / ry) ** 2) / wob
    facets = value_noise(10, seed)[sl]
    hh = np.sqrt(np.clip(1 - d ** 2, 0, 1)) * (26 if big else 20) + facets * 3
    mask = smoothstep(1.02, 0.95, d)
    col = hexrgb('#5A6258') * (0.8 + 0.35 * fbm(12, 3, seed)[sl][..., None])
    moss = smoothstep(0.35, 0.7, -Y_ / ry * 0.6 + fbm(20, 2, seed + 1)[sl])
    col = col * (1 - moss[..., None]) + hexrgb('#3E5A2A') * moss[..., None]
    if big:
        # Runas talladas que brillan en verde.
        rune = smoothstep(1.0, 0.3, np.abs(np.sin(X_ * 0.35) * 4 - Y_)) * (np.abs(X_) < rx * 0.55) * (d < 0.6)
        hh -= rune * 1.2
        sc.emit[sl] += (rune * 0.6)[..., None] * hexrgb('#6AFFB0')
    sc.put(sl, hh, col, mask)


def ob_log(sc, X, Y, Wd, Hd, seed):
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    rad = Hd / 2 - 3
    body = (np.abs(X_) < Wd / 2 - 4)
    hh = np.sqrt(np.clip(1 - (Y_ / rad) ** 2, 0, 1)) * 16 * body
    bark = brush(seed, 3.0, 0.0)[sl]
    col = hexrgb('#4A3424') * (0.8 + 0.25 * bark[..., None])
    ends = (np.abs(np.abs(X_) - (Wd / 2 - 4)) < 3.2) & (np.abs(Y_) < rad)
    ring = 0.5 + 0.5 * np.sin(np.sqrt((np.abs(X_) - Wd / 2 + 4) ** 2 + Y_ ** 2) * 2.2)
    col = np.where(ends[..., None], hexrgb('#8A6A4A') * (0.75 + 0.3 * ring[..., None]), col)
    hh = np.where(ends, 14 + ring, hh)
    moss = smoothstep(0.55, 0.75, fbm(14, 2, seed + 3)[sl]) * (Y_ < 0)
    col = col * (1 - moss[..., None]) + hexrgb('#3E5A2A') * moss[..., None]
    mask = (smoothstep(rad + 0.6, rad - 0.6, np.abs(Y_)) * (np.abs(X_) < Wd / 2 - 1)).astype(np.float32)
    sc.put(sl, hh, col, mask)


def ob_tree(sc, X, Y, Wd, Hd, seed):
    """Árbol muerto: tronco con raíces que se abren y ramas secas que proyectan sombra."""
    r = random.Random(seed)
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, 70)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    d = np.sqrt(X_ ** 2 + Y_ ** 2); th = np.arctan2(Y_, X_)
    trunk = smoothstep(15.5, 14, d * (1 + 0.1 * np.sin(th * 5)))
    roots = np.zeros_like(d)
    for k in range(7):
        a = k * 2 * math.pi / 7 + r.uniform(-0.3, 0.3)
        L = r.uniform(18, 26)
        along = X_ * math.cos(a) + Y_ * math.sin(a); across = -X_ * math.sin(a) + Y_ * math.cos(a)
        roots = np.maximum(roots, smoothstep(3.5 - along / L * 2.5, 0.5, np.abs(across)) * (along > 0) * (along < L))
    branches = np.zeros_like(d)
    for k in range(5):
        a = r.uniform(0, 2 * math.pi); L = r.uniform(40, 62)
        bend = r.uniform(-0.012, 0.012)
        along = X_ * math.cos(a) + Y_ * math.sin(a); across = -X_ * math.sin(a) + Y_ * math.cos(a) - bend * along ** 2
        branches = np.maximum(branches, smoothstep(2.6 - along / L * 2.0, 0.3, np.abs(across)) * (along > 8) * (along < L))
    hh = trunk * 38 + roots * 6 + branches * 26
    col = hexrgb('#3A2C22') * (0.8 + 0.3 * brush(seed, 4.0, 30.0)[sl][..., None])
    mask = np.clip(np.maximum.reduce([trunk, roots, branches]), 0, 1)
    sc.put(sl, np.maximum(sc.h[sl], hh), col, mask)
    sc.ink[sl] = np.maximum(sc.ink[sl], smoothstep(0.15, 0.5, branches) * (1 - smoothstep(0.6, 0.95, branches)) * 0.8)


def cienaga():
    sc = Scene()
    n1 = fbm(160, 5, 3); n2 = fbm(30, 3, 9); grit = fbm(4, 2, 12)
    # Suelo de barro y hierba, con charcos donde el terreno se hunde.
    h = n1 * 6 + n2 * 1.5 + grit * 0.3
    grass_m = smoothstep(0.45, 0.55, fbm(280, 3, 21))
    tufts = smoothstep(0.8, 0.9, ridged(6, 33, 2)) * grass_m * 0.6
    h += tufts * 1.2
    mud = hexrgb('#5A4A34') * (0.85 + 0.2 * n2[..., None])
    grass = hexrgb('#4E7038') * (0.85 + 0.25 * fbm(20, 2, 5)[..., None])
    alb = mud * (1 - grass_m[..., None]) + grass * grass_m[..., None]
    alb = alb * (1 + 0.2 * tufts[..., None])
    blades = np.where(fbm(60, 2, 8) > 0.5, brush(13, 3.5, 70.0), brush(14, 3.5, 110.0))
    alb = alb * (1 + 0.14 * blades[..., None] * grass_m[..., None])
    # Charcos.
    water_m = smoothstep(0.235, 0.215, n1 + 0.03 * n2)
    for h_ in AR.ARENAS['cienaga']['hazards']:
        if h_['type'] == 'lodo':
            ex, ey, rx, ry = h_['x'] * T, h_['y'] * T, h_['rx'] * T, h_['ry'] * T
            dd = np.sqrt(((wx - ex) / rx) ** 2 + ((wy - ey) / ry) ** 2) * (1 + 0.06 * (value_noise(20, 77) - 0.5))
            mudm = smoothstep(1.02, 0.94, dd)
            lip = smoothstep(0.85, 1.0, dd) * smoothstep(1.18, 1.0, dd)
            ripples = 0.5 + 0.5 * np.sin(dd * 38.0)
            bubbles = smoothstep(0.86, 0.92, value_noise(5, 78)) * mudm * (dd < 0.8)
            scum = smoothstep(0.6, 0.75, fbm(12, 2, 79)) * mudm * smoothstep(0.5, 0.9, dd)
            h = h * (1 - mudm) + (0.6 + 0.25 * ripples * (dd < 0.9) + bubbles * 1.4) * mudm + lip * 2.0
            mud_col = hexrgb('#3A2A1C') * (0.7 + 0.5 * dd[..., None]) * (0.9 + 0.15 * ripples[..., None])
            mud_col = mud_col * (1 - scum[..., None]) + hexrgb('#4A6A2A') * scum[..., None]
            alb = alb * (1 - mudm[..., None]) + mud_col * mudm[..., None]
            alb = alb * (1 - 0.4 * lip[..., None]) + hexrgb('#5A4630') * (0.4 * lip)[..., None]
            sc.gloss = np.maximum(sc.gloss, mudm * 0.8)
            sc.ink = np.maximum(sc.ink, smoothstep(0.08, 0.0, np.abs(dd - 1.0)) * 0.7)
    flat = 1.4
    h = np.where(water_m > 0.5, flat, h * (1 - water_m) + flat * water_m)
    alb = alb * (1 - water_m[..., None]) + hexrgb('#1E4038') * (0.9 + 0.2 * fbm(40, 2, 3)[..., None]) * water_m[..., None]
    sc.gloss = np.maximum(sc.gloss, water_m * 1.0)
    shore = smoothstep(0.29, 0.225, n1 + 0.03 * n2) * (1 - water_m)
    sc.alb = sc.alb * (1 - shore[..., None] * 0.5) + hexrgb('#6A5A40') * (shore * 0.5)[..., None]
    sc.ink = np.maximum(sc.ink, smoothstep(0.012, 0.0, np.abs(n1 + 0.03 * n2 - 0.225)) * 0.6)
    sc.emit += (water_m * smoothstep(0.75, 0.9, value_noise(40, 15)) * 0.08)[..., None] * hexrgb('#6AFFC0')
    sc.h = h; sc.alb = alb
    # Losas viejas medio hundidas por donde se pasa (camino).
    edge, sid, _ = ashlar(41, 34, 46, 40, 70, warp=2.5, broken=0.3)
    pits = np.zeros_like(water_m)
    for h_ in AR.ARENAS['cienaga']['hazards']:
        if h_['type'] == 'lodo':
            pits = np.maximum(pits, smoothstep(1.25, 1.1, np.sqrt(((wx - h_['x'] * T) / (h_['rx'] * T)) ** 2 + ((wy - h_['y'] * T) / (h_['ry'] * T)) ** 2)))
    path = smoothstep(0.62, 0.7, fbm(200, 2, 90)) * (1 - water_m) * (1 - pits)
    top = smoothstep(0.4, 2.2, edge) * path
    sc.h += top * 1.8
    sc.alb = sc.alb * (1 - top[..., None]) + hexrgb('#5A5E58') * (0.8 + 0.3 * fbm(12, 3, 4)[..., None]) * top[..., None]
    sc.ink = np.maximum(sc.ink, smoothstep(1.0, 0.3, edge) * path * 0.7)
    surround(sc, 52, hexrgb('#34402E'), hexrgb('#22302A'), '#1E8A66')
    for i, (x, y, w, hh, kind) in enumerate(AR.ARENAS['cienaga']['obstacles']):
        X, Y, Wd, Hd = x * T, y * T, w * T, hh * T
        if kind == 'stone': ob_rock(sc, X, Y, Wd, Hd, 300 + i)
        elif kind == 'bigstone': ob_rock(sc, X, Y, Wd, Hd, 300 + i, big=True)
        elif kind == 'log': ob_log(sc, X, Y, Wd, Hd, 300 + i)
        else: ob_tree(sc, X, Y, Wd, Hd, 300 + i)
    # Fuegos fatuos verdes en los bordes.
    for (fx, fy) in [(120, 40), (1080, 40), (120, 560), (1080, 560), (600, 30), (600, 570)]:
        glow(sc, fx, fy, 30, '#7AFFC8', 0.5)
        sl = win(fx, fy, 6); d = np.sqrt((wx[sl] - fx) ** 2 + (wy[sl] - fy) ** 2)
        sc.emit[sl] += (smoothstep(3.5, 0, d) * 2.0)[..., None] * hexrgb('#D8FFF0')
        sc.light(fx, fy, 40, '#6AFFC0', 1.3, 230)
    return shade(sc, ambient=(0.17, 0.22, 0.22), key_dir=(-0.45, -0.75, 0.5), key_col=(0.34, 0.44, 0.44),
                 grade_sat=1.05, exposure=1.35, cel=0.5, ink_auto=0.9, shadow_tint='#2A5A6A')


# ================================================================ taller

def ob_crate(sc, X, Y, Wd, Hd, seed):
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    box = rbox(cx, cy, Wd / 2 - 2, Hd / 2 - 2, 1.5, sl)
    boards = (np.mod(Y_ + 20, 9.0) < 0.8)
    bands = (np.abs(np.abs(X_) - 12) < 2.2)
    hh = smoothstep(0.8, -0.8, box) * 30 - boards * 0.8 + bands * 0.8
    col = hexrgb('#6A4A2E') * (0.8 + 0.3 * brush(seed, 8.0, 0.0)[sl][..., None])
    col = np.where(bands[..., None], hexrgb('#3A3438'), col)
    sc.ink[sl] = np.maximum(sc.ink[sl], boards * 0.5 * (box < -2))
    sc.put(sl, hh, col, smoothstep(0.8, -0.8, box))


def ob_anvil(sc, X, Y, Wd, Hd, seed):
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, Wd / 2 + 4)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    stump = smoothstep(17, 15.5, np.sqrt(X_ ** 2 + Y_ ** 2))
    rings = 0.5 + 0.5 * np.sin(np.sqrt(X_ ** 2 + Y_ ** 2) * 1.6)
    horn = smoothstep(0.6, -0.6, np.maximum(np.abs(Y_) - (5 - np.clip(X_ - 6, 0, 14) * 0.3), np.abs(X_ - 6) - 14))
    body = smoothstep(0.6, -0.6, np.maximum(np.abs(X_ + 2) - 11, np.abs(Y_) - 6.5))
    top = np.maximum(horn, body)
    hh = stump * 14 + top * 14
    col = hexrgb('#5A3E2A') * (0.75 + 0.3 * rings[..., None])
    col = np.where((top > 0.5)[..., None], hexrgb('#4A4A56') * (0.9 + 0.2 * value_noise(4, seed)[sl][..., None]), col)
    sc.gloss[sl] = np.maximum(sc.gloss[sl], top * 0.9)
    sc.put(sl, hh, col, np.maximum(stump, top))


def ob_boiler(sc, X, Y, Wd, Hd, seed):
    """Caldera grande de cobre con remaches, tubos y la boca del horno encendida."""
    cx, cy = X + Wd / 2, Y + Hd / 2
    sl = win(cx, cy, max(Wd, Hd) / 2 + 6)
    X_, Y_ = wx[sl] - cx, wy[sl] - cy
    base = rbox(cx, cy, Wd / 2 - 1.5, Hd / 2 - 1.5, 4, sl)
    d = np.sqrt(X_ ** 2 + ((Y_ + 6) * 0.85) ** 2)
    tank = smoothstep(35, 33.5, d)
    dome = np.sqrt(np.clip(1 - (d / 34) ** 2, 0, 1))
    rivets = (np.abs(d - 30) < 2.0) & (np.mod(np.arctan2(Y_ + 6, X_) * 8 / math.pi, 1.0) < 0.25)
    hh = smoothstep(0.8, -0.8, base) * 12 + tank * (20 + dome * 30) + rivets * 1.2
    col = np.broadcast_to(hexrgb('#3A3236'), hh.shape + (3,)).copy()
    copper = hexrgb('#9A5A30') * (0.75 + 0.35 * fbm(8, 2, seed)[sl][..., None])
    col = np.where((tank > 0.5)[..., None], copper, col)
    col = np.where(rivets[..., None], hexrgb('#D89A5A'), col)
    sc.gloss[sl] = np.maximum(sc.gloss[sl], tank * 0.9)
    # Boca del horno abajo: rejilla que brilla.
    mouth = smoothstep(0.6, -0.6, np.maximum(np.abs(X_) - 14, np.abs(Y_ - 44) - 8))
    slats = (np.mod(X_, 6.0) < 1.6)
    col = np.where((mouth > 0.5)[..., None], np.where(slats[..., None], hexrgb('#2A2224'), hexrgb('#FF7A2A')), col)
    sc.emit[sl] += (mouth * (~slats) * 1.6)[..., None] * hexrgb('#FF6A20')
    hh = np.where(mouth > 0.5, 10, hh)
    sc.put(sl, hh, col, smoothstep(0.8, -0.8, base))
    glow(sc, cx, cy + 50, 60, '#FF6A20', 0.4)
    sc.light(cx, cy + 56, 30, '#FF7A30', 2.6, 260)


def taller():
    sc = Scene()
    P = 60.0
    mx, my = np.mod(wx + 7, P), np.mod(wy + 13, P)
    e = np.minimum(np.minimum(mx, P - mx), np.minimum(my, P - my))
    pid = (np.floor((wx + 7) / P) * 31 + np.floor((wy + 13) / P) * 17).astype(np.int32)
    per = np.random.default_rng(3).random(4000).astype(np.float32)[pid % 4000]
    top = smoothstep(0.3, 1.6, e)
    rivet = np.zeros_like(e)
    for ox in (6, P - 6):
        for oy in (6, P - 6):
            rivet = np.maximum(rivet, smoothstep(2.2, 1.4, np.sqrt((mx - ox) ** 2 + (my - oy) ** 2)))
    tread = (smoothstep(0.6, 0.2, np.abs(np.mod((mx + my) * 0.7, 6.0) - 3.0)) * 0.5) * (per > 0.6)
    sc.h = top * (1.5 + 0.4 * per) + rivet * 1.4 + tread * 0.4
    metal = hexrgb('#5E5862') * (0.82 + 0.28 * per[..., None]) * (0.85 + 0.25 * fbm(60, 4, 2)[..., None])
    oil = smoothstep(0.7, 0.82, fbm(70, 3, 66))
    soot = smoothstep(0.62, 0.9, fbm(140, 3, 67))
    metal = metal * (1 - 0.5 * oil[..., None]) * (1 - 0.35 * soot[..., None])
    rust = smoothstep(0.66, 0.8, fbm(24, 3, 68)) * (1 - top * 0.6)
    metal = metal * (1 - rust[..., None]) + hexrgb('#6A3A22') * rust[..., None]
    sc.alb = metal * (1 + 0.15 * rivet[..., None])
    sc.gloss = top * 0.5 + oil * 0.6
    sc.ink = smoothstep(1.0, 0.25, e) * 0.85
    # Franjas de aviso amarillas y negras a los lados de las cintas.
    for row in (3, 11):
        for yb in (row * T - 7, (row + 1) * T + 1):
            band = (wy >= yb) & (wy < yb + 6) & (wx >= 9 * T - 6) & (wx < 21 * T + 6)
            stripe = np.mod(wx + wy, 14.0) < 7.0
            worn = smoothstep(0.62, 0.72, fbm(10, 2, 70 + row))
            c_band = np.where(stripe[..., None], hexrgb('#C89A2A'), hexrgb('#1A1618')) * (1 - 0.5 * worn[..., None]) + sc.alb * (0.5 * worn[..., None])
            sc.alb = np.where(band[..., None], c_band, sc.alb)
            sc.ink = np.maximum(sc.ink, band * 0 + ((np.abs(wy - yb) < 0.6) | (np.abs(wy - yb - 6) < 0.6)) * band.any() * ((wx >= 9 * T - 6) & (wx < 21 * T + 6)) * 0.7)
    surround(sc, 61, hexrgb('#3A3436'), hexrgb('#2E2626'), '#E0561E')
    for i, (x, y, w, hh, kind) in enumerate(AR.ARENAS['taller']['obstacles']):
        X, Y, Wd, Hd = x * T, y * T, w * T, hh * T
        {'crate': ob_crate, 'anvil': ob_anvil, 'boiler': ob_boiler}[kind](sc, X, Y, Wd, Hd, 400 + i)
    for (tx, ty) in [(200, -12), (600, -12), (1000, -12)]:
        torch(sc, tx, ty)
    for (lx, ly) in [(240, 300), (960, 300)]:
        glow(sc, lx, ly, 26, '#FFC070', 0.15)
        sc.light(lx, ly, 110, '#FFD0A0', 1.4, 320)
    return shade(sc, ambient=(0.2, 0.18, 0.2), key_dir=(-0.45, -0.75, 0.5), key_col=(0.34, 0.36, 0.46),
                 grade_sat=1.08, exposure=1.3, cel=0.5, ink_auto=0.9, shadow_tint='#6A3A2A')


ARENA_FUNCS = {'cripta': cripta, 'biblioteca': biblioteca, 'cienaga': cienaga, 'taller': taller}


def save(col, path):
    Image.fromarray((np.clip(col, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)


if __name__ == '__main__':
    arena = sys.argv[1] if len(sys.argv) > 1 else 'cripta'
    outdir = sys.argv[2] if len(sys.argv) > 2 else 'out'
    os.makedirs(outdir, exist_ok=True)
    names = list(ARENA_FUNCS) if arena == 'todas' else [arena]
    for name in names:
        _noise_cache.clear()
        col = ARENA_FUNCS[name]()
        path = os.path.join(outdir, f'relieve_{name}.png')
        save(col, path)
        print('ok', path)
