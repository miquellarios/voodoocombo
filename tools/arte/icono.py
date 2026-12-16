"""Icono de VoodooCombo (ventana, barra de tareas y .exe). Dibujado con Cairo, sin imágenes de terceros.

Uso:
  python3 icono.py --propuestas      # out/icono/propuestas.png con las tres opciones a varios tamaños
  python3 icono.py --exportar A      # icon.png (1024), icon.ico (16-256) en la raíz del proyecto
"""
import math, os, sys
import cairo
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(RAIZ, "out", "icono")
INK = (0x0B / 255, 0x07 / 255, 0x10 / 255)
PLUM = (0x2A / 255, 0x14 / 255, 0x40 / 255)
BONE = (0xEF / 255, 0xE7 / 255, 0xDA / 255)
BONE_DARK = (0xC9 / 255, 0xBB / 255, 0xA8 / 255)
EMBER = (1.0, 0x6A / 255, 0x2B / 255)
EMBER_DARK = (0xB8 / 255, 0x3A / 255, 0x10 / 255)
STITCH = (0x2B / 255, 0x16 / 255, 0x24 / 255)

def rounded(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()

def fondo(ctx, s):
    """Cuadrado redondeado morado oscuro con un brillo de brasa detrás del dibujo."""
    m = s * 0.04
    rounded(ctx, m, m, s - 2 * m, s - 2 * m, s * 0.22)
    g = cairo.LinearGradient(0, 0, 0, s)
    g.add_color_stop_rgb(0, *PLUM); g.add_color_stop_rgb(1, *INK)
    ctx.set_source(g); ctx.fill_preserve()
    glow = cairo.RadialGradient(s / 2, s * 0.52, 0, s / 2, s * 0.52, s * 0.48)
    glow.add_color_stop_rgba(0, *EMBER, 0.55); glow.add_color_stop_rgba(1, *EMBER, 0.0)
    ctx.set_source(glow); ctx.fill_preserve()
    ctx.set_source_rgba(1, 1, 1, 0.08); ctx.set_line_width(s * 0.012); ctx.stroke()

def boton(ctx, x, y, r, color, agujeros=True):
    ctx.arc(x, y, r, 0, 2 * math.pi); ctx.set_source_rgb(*color); ctx.fill_preserve()
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(r * 0.18); ctx.stroke()
    if agujeros:
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            ctx.arc(x + dx * r * 0.32, y + dy * r * 0.32, r * 0.13, 0, 2 * math.pi)
            ctx.set_source_rgb(*STITCH); ctx.fill()

def cruz(ctx, x, y, r, w):
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(w); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(x - r, y - r); ctx.line_to(x + r, y + r)
    ctx.move_to(x + r, y - r); ctx.line_to(x - r, y + r); ctx.stroke()

def alfiler(ctx, x0, y0, x1, y1, r, s):
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.034); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
    ctx.set_source_rgb(0.86, 0.87, 0.92); ctx.set_line_width(s * 0.018); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
    ctx.arc(x1, y1, r, 0, 2 * math.pi); ctx.set_source_rgb(*STITCH); ctx.fill()
    g = cairo.RadialGradient(x1 - r * 0.35, y1 - r * 0.35, r * 0.1, x1, y1, r)
    g.add_color_stop_rgb(0, 1.0, 0.75, 0.5); g.add_color_stop_rgb(1, *EMBER)
    ctx.arc(x1, y1, r * 0.82, 0, 2 * math.pi); ctx.set_source(g); ctx.fill()

def opcion_a(ctx, s):
    """El muñeco vudú: cabeza de tela con un ojo de botón, un ojo cosido en cruz, boca cosida y un alfiler."""
    fondo(ctx, s)
    cx, cy, r = s * 0.5, s * 0.53, s * 0.30
    ctx.arc(cx + s * 0.012, cy + s * 0.02, r, 0, 2 * math.pi); ctx.set_source_rgba(0, 0, 0, 0.35); ctx.fill()
    g = cairo.RadialGradient(cx - r * 0.35, cy - r * 0.4, r * 0.1, cx, cy, r)
    g.add_color_stop_rgb(0, 1, 0.98, 0.94); g.add_color_stop_rgb(1, *BONE_DARK)
    ctx.arc(cx, cy, r, 0, 2 * math.pi); ctx.set_source(g); ctx.fill_preserve()
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.022); ctx.stroke()
    # costura que cruza la cabeza
    ctx.set_line_width(s * 0.012); ctx.set_dash([s * 0.03, s * 0.02])
    ctx.arc(cx, cy - r * 1.55, r * 1.25, math.radians(62), math.radians(118)); ctx.stroke(); ctx.set_dash([])
    boton(ctx, cx - r * 0.38, cy - r * 0.08, r * 0.24, EMBER)
    cruz(ctx, cx + r * 0.38, cy - r * 0.08, r * 0.16, s * 0.028)
    # boca cosida
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.016); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(cx - r * 0.42, cy + r * 0.42); ctx.curve_to(cx - r * 0.15, cy + r * 0.58, cx + r * 0.15, cy + r * 0.58, cx + r * 0.42, cy + r * 0.42); ctx.stroke()
    for k in range(5):
        t = -0.32 + k * 0.16
        x = cx + r * t * 1.25; y = cy + r * (0.47 + 0.08 * (1 - (t / 0.4) ** 2))
        ctx.move_to(x, y - r * 0.09); ctx.line_to(x, y + r * 0.09); ctx.stroke()
    alfiler(ctx, cx + r * 0.42, cy - r * 0.52, cx + r * 1.02, cy - r * 1.08, s * 0.065, s)

def opcion_b(ctx, s):
    """El doblón: moneda de brasa con la cara del muñeco grabada."""
    fondo(ctx, s)
    cx, cy, r = s * 0.5, s * 0.51, s * 0.31
    ctx.arc(cx + s * 0.012, cy + s * 0.022, r, 0, 2 * math.pi); ctx.set_source_rgba(0, 0, 0, 0.4); ctx.fill()
    g = cairo.RadialGradient(cx - r * 0.4, cy - r * 0.4, r * 0.1, cx, cy, r * 1.05)
    g.add_color_stop_rgb(0, 1.0, 0.72, 0.45); g.add_color_stop_rgb(0.6, *EMBER); g.add_color_stop_rgb(1, *EMBER_DARK)
    ctx.arc(cx, cy, r, 0, 2 * math.pi); ctx.set_source(g); ctx.fill_preserve()
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.022); ctx.stroke()
    ctx.set_source_rgba(*STITCH, 0.6); ctx.set_line_width(s * 0.012); ctx.set_dash([s * 0.025, s * 0.018])
    ctx.arc(cx, cy, r * 0.8, 0, 2 * math.pi); ctx.stroke(); ctx.set_dash([])
    boton(ctx, cx - r * 0.3, cy - r * 0.12, r * 0.17, BONE)
    cruz(ctx, cx + r * 0.3, cy - r * 0.12, r * 0.12, s * 0.024)
    ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.016)
    ctx.move_to(cx - r * 0.3, cy + r * 0.3); ctx.line_to(cx + r * 0.3, cy + r * 0.3); ctx.stroke()
    for k in range(4):
        x = cx - r * 0.22 + k * r * 0.147
        ctx.move_to(x, cy + r * 0.22); ctx.line_to(x, cy + r * 0.38); ctx.stroke()

def opcion_c(ctx, s):
    """Monograma VC en Cinzel con un alfiler, como el logo del menú."""
    fondo(ctx, s)
    ctx.select_font_face("Cinzel", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(s * 0.44)
    for txt, color, dx in (("V", BONE, -0.17), ("C", EMBER, 0.17)):
        ext = ctx.text_extents(txt)
        x = s * (0.5 + dx) - ext.width / 2 - ext.x_bearing; y = s * 0.66
        ctx.move_to(x, y); ctx.text_path(txt)
        ctx.set_source_rgb(*STITCH); ctx.set_line_width(s * 0.03); ctx.stroke_preserve()
        ctx.set_source_rgb(*color); ctx.fill()
    alfiler(ctx, s * 0.28, s * 0.74, s * 0.74, s * 0.24, s * 0.06, s)

OPCIONES = {"A": opcion_a, "B": opcion_b, "C": opcion_c}

def render(opcion, s):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s)
    ctx = cairo.Context(surf); ctx.set_antialias(cairo.ANTIALIAS_BEST)
    OPCIONES[opcion](ctx, s)
    path = os.path.join(OUT, f"icono_{opcion}_{s}.png"); surf.write_to_png(path)
    return Image.open(path).convert("RGBA")

def propuestas():
    os.makedirs(OUT, exist_ok=True)
    W = 3 * 420 + 40; H = 560
    hoja = Image.new("RGBA", (W, H), (30, 30, 36, 255))
    for k, op in enumerate("ABC"):
        big = render(op, 1024)
        x0 = 20 + k * 420
        hoja.alpha_composite(big.resize((320, 320), Image.LANCZOS), (x0 + 50, 20))
        x = x0 + 40
        for size in (64, 48, 32, 16):  # como se ve en la barra de tareas y en el explorador
            small = big.resize((size, size), Image.LANCZOS)
            hoja.alpha_composite(small, (x, 380 + (64 - size)))
            x += size + 30
    hoja.save(os.path.join(OUT, "propuestas.png"))

def exportar(op):
    big = render(op, 1024)
    big.save(os.path.join(RAIZ, "icon.png"))
    big.save(os.path.join(RAIZ, "icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

if __name__ == "__main__":
    if "--exportar" in sys.argv: exportar(sys.argv[sys.argv.index("--exportar") + 1])
    else: propuestas()
    print("ok")


# --------------------------------------------------------------------------------------------
# Segunda ronda: los muñecos de verdad del juego (personajes_vudu.py) dibujados en grande.
# --------------------------------------------------------------------------------------------
def muneco(kind, color, partes, escala=5):
    """Dibuja el muñeco del juego a alta resolución y lo recorta al contenido."""
    import personajes_vudu as PV
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, PV.CANVAS * escala, PV.CANVAS * escala)
    ctx = cairo.Context(surf); ctx.scale(escala, escala)
    for parte in partes:
        PV.draw_part(ctx, parte, kind, PV.COLORS[color])
    img = Image.frombuffer("RGBA", (surf.get_width(), surf.get_height()), bytes(surf.get_data()), "raw", "BGRa", 0, 1)
    return img.crop(img.getchannel("A").getbbox())

def icono_muneco(nombre, kind, color, cabeza, s=1024):
    import personajes_vudu as PV
    from PIL import ImageFilter
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s)
    fondo(cairo.Context(surf), s)
    base = Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()
    partes = ("head_back", "head") if cabeza else PV.ORDER
    img = muneco(kind, color, partes)
    caja = s * (0.74 if cabeza else 0.78)
    k = min(caja / img.width, caja / img.height)
    img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS)
    x = (s - img.width) // 2; y = (s - img.height) // 2 + (int(s * 0.02) if cabeza else int(s * 0.03))
    sombra = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    negro = Image.new("RGBA", img.size, (0, 0, 0, 150)); negro.putalpha(img.getchannel("A").point(lambda v: int(v * 0.55)))
    sombra.alpha_composite(negro, (x + int(s * 0.015), y + int(s * 0.03)))
    base.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(s * 0.02)))
    base.alpha_composite(img, (x, y))
    # el fondo va dentro del cuadrado redondeado: recorta lo que se salga
    mascara = Image.new("L", (s, s), 0)
    ms = cairo.ImageSurface(cairo.FORMAT_A8, s, s); mc = cairo.Context(ms)
    m = s * 0.04; rounded(mc, m, m, s - 2 * m, s - 2 * m, s * 0.22); mc.set_source_rgba(0, 0, 0, 1); mc.fill()
    mascara = Image.frombuffer("L", (ms.get_stride(), s), bytes(ms.get_data()), "raw", "L", 0, 1).crop((0, 0, s, s))
    base.putalpha(Image.fromarray(__import__("numpy").minimum(__import__("numpy").array(base.getchannel("A")), __import__("numpy").array(mascara))))
    path = os.path.join(OUT, f"icono_{nombre}_{s}.png"); base.save(path)
    return base

RONDA2 = {"D": ("mago", "coral", False), "E": ("mago", "coral", True), "F": ("nigro", "hueso", True), "G": ("diablo", "coral", True)}

def propuestas2():
    os.makedirs(OUT, exist_ok=True)
    W = 4 * 330 + 40; H = 470
    hoja = Image.new("RGBA", (W, H), (30, 30, 36, 255))
    for k, (nombre, (kind, color, cabeza)) in enumerate(RONDA2.items()):
        big = icono_muneco(nombre, kind, color, cabeza)
        x0 = 20 + k * 330
        hoja.alpha_composite(big.resize((280, 280), Image.LANCZOS), (x0 + 25, 20))
        x = x0 + 20
        for size in (64, 48, 32, 16):
            hoja.alpha_composite(big.resize((size, size), Image.LANCZOS), (x, 340 + (64 - size)))
            x += size + 22
    hoja.save(os.path.join(OUT, "propuestas2.png"))
    print("ok2")

if "--ronda2" in sys.argv:
    propuestas2()


# --------------------------------------------------------------------------------------------
# Tercera ronda (Joel: "algo nuevo, mágico, que llame a entrar"): portal, puerta y bola de cristal.
# --------------------------------------------------------------------------------------------
import numpy as np
from PIL import ImageFilter, ImageChops

def _np_rgba(a):
    return Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8), "RGBA")

def _mascara_redonda(s):
    ms = cairo.ImageSurface(cairo.FORMAT_A8, s, s); mc = cairo.Context(ms)
    m = s * 0.04; rounded(mc, m, m, s - 2 * m, s - 2 * m, s * 0.22); mc.set_source_rgba(0, 0, 0, 1); mc.fill()
    return Image.frombuffer("L", (ms.get_stride(), s), bytes(ms.get_data()), "raw", "L", 0, 1).crop((0, 0, s, s))

def _fondo_noche(s, centro=(0.5, 0.5)):
    yy, xx = np.mgrid[0:s, 0:s] / s
    d = np.sqrt((xx - centro[0]) ** 2 + (yy - centro[1]) ** 2)
    top = np.array([0x2a, 0x12, 0x46]) / 255; bot = np.array([0x0b, 0x07, 0x14]) / 255
    col = top[None, None, :] * (1 - yy[..., None]) + bot[None, None, :] * yy[..., None]
    col += np.array([0.55, 0.18, 0.6])[None, None, :] * np.exp(-(d / 0.34) ** 2)[..., None] * 0.35
    a = np.ones((s, s, 1))
    return _np_rgba(np.concatenate([col, a], 2))

def _brillo(img, radio, fuerza=1.0):
    g = img.filter(ImageFilter.GaussianBlur(radio))
    if fuerza != 1.0:
        g.putalpha(g.getchannel("A").point(lambda v: min(255, int(v * fuerza))))
    return g

def _estrellas(s, n, semilla, zona=(0.1, 0.9), tam=(0.006, 0.018), color=(1.0, 0.85, 0.6)):
    rng = np.random.default_rng(semilla)
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); ctx = cairo.Context(surf)
    for _ in range(n):
        x = rng.uniform(*zona) * s; y = rng.uniform(*zona) * s; r = rng.uniform(*tam) * s
        a = rng.uniform(0.5, 1.0)
        ctx.set_source_rgba(*color, a)
        ctx.move_to(x, y - r * 2); ctx.curve_to(x, y, x, y, x + r * 2, y); ctx.curve_to(x, y, x, y, x, y + r * 2)
        ctx.curve_to(x, y, x, y, x - r * 2, y); ctx.curve_to(x, y, x, y, x, y - r * 2); ctx.fill()
    return Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()

def _remolino(s, radio, giro=6.0, brazos=3, centro=(0.5, 0.5)):
    """Remolino de brasa y violeta con el centro blanco, para el portal y la bola."""
    yy, xx = np.mgrid[0:s, 0:s] / s
    dx, dy = xx - centro[0], yy - centro[1]
    r = np.sqrt(dx ** 2 + dy ** 2) / radio
    th = np.arctan2(dy, dx)
    espiral = 0.5 + 0.5 * np.sin(brazos * th + giro * np.log(r + 0.05))
    espiral2 = 0.5 + 0.5 * np.sin(brazos * 2 * th + giro * 1.6 * np.log(r + 0.05) + 1.3)
    v = np.clip(espiral * 0.7 + espiral2 * 0.3, 0, 1)
    nucleo = np.exp(-(r / 0.28) ** 2)
    violeta = np.array([0.55, 0.25, 0.95]); brasa = np.array([1.0, 0.42, 0.17]); blanco = np.array([1.0, 0.95, 0.85])
    t = np.clip(1 - r, 0, 1)[..., None]
    col = violeta[None, None] * (1 - v[..., None]) + brasa[None, None] * v[..., None]
    col = col * (0.35 + 0.65 * t) + blanco[None, None] * nucleo[..., None]
    alfa = np.clip(1.15 - r, 0, 1) ** 0.8 * (0.55 + 0.45 * v) + nucleo
    alfa = np.clip(alfa, 0, 1) * (r < 1.05)
    return _np_rgba(np.concatenate([np.clip(col, 0, 1), alfa[..., None]], 2))

def portal(s=1024):
    base = _fondo_noche(s, (0.5, 0.48))
    rem = _remolino(s, 0.33, giro=5.0, brazos=3, centro=(0.5, 0.48))
    base.alpha_composite(_brillo(rem, s * 0.05, 1.4))
    base.alpha_composite(rem)
    # anillo de piedra con runas que brillan
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); ctx = cairo.Context(surf)
    cx, cy, R = s * 0.5, s * 0.48, s * 0.355
    ctx.set_line_width(s * 0.055); ctx.set_source_rgb(0.12, 0.08, 0.17); ctx.arc(cx, cy, R, 0, 2 * math.pi); ctx.stroke()
    ctx.set_line_width(s * 0.008); ctx.set_source_rgba(1, 1, 1, 0.12); ctx.arc(cx, cy, R + s * 0.022, 0, 2 * math.pi); ctx.stroke()
    runas = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); rc = cairo.Context(runas)
    rc.set_source_rgb(1.0, 0.55, 0.25); rc.set_line_width(s * 0.007); rc.set_line_cap(cairo.LINE_CAP_ROUND)
    for k in range(12):
        a = k * math.pi / 6 + 0.13
        px, py = cx + math.cos(a) * R, cy + math.sin(a) * R
        rc.save(); rc.translate(px, py); rc.rotate(a + math.pi / 2)
        u = s * 0.012
        forma = k % 4
        if forma == 0: rc.move_to(0, -u); rc.line_to(0, u); rc.move_to(-u, -u * 0.3); rc.line_to(u, u * 0.3)
        elif forma == 1: rc.move_to(-u, u); rc.line_to(0, -u); rc.line_to(u, u)
        elif forma == 2: rc.arc(0, 0, u * 0.8, 0, 2 * math.pi)
        else: rc.move_to(-u, -u); rc.line_to(u, u); rc.move_to(0, -u); rc.line_to(0, u)
        rc.stroke(); rc.restore()
    anillo = Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()
    run = Image.frombuffer("RGBA", (s, s), bytes(runas.get_data()), "raw", "BGRa", 0, 1).copy()
    base.alpha_composite(anillo)
    base.alpha_composite(_brillo(run, s * 0.012, 2.0)); base.alpha_composite(run)
    est = _estrellas(s, 26, 4, zona=(0.12, 0.88))
    base.alpha_composite(_brillo(est, s * 0.01, 1.5)); base.alpha_composite(est)
    return base

def puerta(s=1024):
    base = _fondo_noche(s, (0.5, 0.55))
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); ctx = cairo.Context(surf)
    cx = s * 0.5; top = s * 0.18; bot = s * 0.80; w = s * 0.40
    def arco(c, x0, x1, y0, y1):
        r = (x1 - x0) / 2
        c.move_to(x0, y1); c.line_to(x0, y0 + r); c.arc(x0 + r, y0 + r, r, math.pi, 2 * math.pi); c.line_to(x1, y1); c.close_path()
    # luz que sale por el suelo
    ctx.move_to(cx - w * 0.42, bot); ctx.line_to(cx + w * 0.5, bot); ctx.line_to(cx + w * 1.25, s * 0.95); ctx.line_to(cx - w * 0.95, s * 0.95); ctx.close_path()
    g = cairo.LinearGradient(0, bot, 0, s * 0.95); g.add_color_stop_rgba(0, 1.0, 0.65, 0.3, 0.75); g.add_color_stop_rgba(1, 1.0, 0.42, 0.17, 0.0)
    ctx.set_source(g); ctx.fill()
    # interior luminoso
    arco(ctx, cx - w / 2, cx + w / 2, top, bot)
    g = cairo.RadialGradient(cx, s * 0.52, s * 0.02, cx, s * 0.52, s * 0.32)
    g.add_color_stop_rgb(0, 1.0, 0.97, 0.88); g.add_color_stop_rgb(0.45, 1.0, 0.68, 0.32); g.add_color_stop_rgb(1, 0.85, 0.3, 0.2)
    ctx.set_source(g); ctx.fill()
    luz = Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()
    base.alpha_composite(_brillo(luz, s * 0.06, 1.6)); base.alpha_composite(luz)
    # marco de piedra y hoja de la puerta entreabierta
    surf2 = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); c2 = cairo.Context(surf2)
    c2.set_line_width(s * 0.05); c2.set_source_rgb(0.13, 0.08, 0.19); arco(c2, cx - w / 2, cx + w / 2, top, bot); c2.stroke()
    c2.set_line_width(s * 0.008); c2.set_source_rgba(1, 1, 1, 0.14); arco(c2, cx - w / 2 - s * 0.03, cx + w / 2 + s * 0.03, top - s * 0.03, bot); c2.stroke()
    # hoja abierta hacia nosotros (trapecio a la izquierda)
    hx0 = cx - w / 2; hx1 = cx - w * 0.05
    c2.move_to(hx0, bot); c2.line_to(hx0, top + w * 0.42); c2.curve_to(hx0, top + w * 0.1, hx1 - w * 0.05, top + w * 0.05, hx1, top + w * 0.2)
    c2.line_to(hx1, bot + s * 0.035); c2.close_path()
    g = cairo.LinearGradient(hx0, 0, hx1, 0); g.add_color_stop_rgb(0, 0.2, 0.11, 0.28); g.add_color_stop_rgb(1, 0.33, 0.17, 0.42)
    c2.set_source(g); c2.fill_preserve(); c2.set_source_rgb(0.07, 0.04, 0.1); c2.set_line_width(s * 0.01); c2.stroke()
    for k in range(3):  # tablas
        x = hx0 + (hx1 - hx0) * (k + 1) / 4
        c2.move_to(x, top + w * 0.25); c2.line_to(x, bot); c2.set_source_rgba(0, 0, 0, 0.35); c2.set_line_width(s * 0.006); c2.stroke()
    c2.arc(hx1 - w * 0.08, s * 0.53, s * 0.016, 0, 2 * math.pi); c2.set_source_rgb(1.0, 0.6, 0.3); c2.fill()
    hoja = Image.frombuffer("RGBA", (s, s), bytes(surf2.get_data()), "raw", "BGRa", 0, 1).copy()
    base.alpha_composite(hoja)
    est = _estrellas(s, 18, 9, zona=(0.42, 0.78), color=(1.0, 0.9, 0.65))
    base.alpha_composite(_brillo(est, s * 0.01, 1.6)); base.alpha_composite(est)
    return base

def bola(s=1024):
    base = _fondo_noche(s, (0.5, 0.45))
    cx, cy, R = s * 0.5, s * 0.44, s * 0.29
    rem = _remolino(s, 0.26, giro=4.0, brazos=2, centro=(0.5, 0.44))
    mascara = Image.new("L", (s, s), 0)
    ms = cairo.ImageSurface(cairo.FORMAT_A8, s, s); mc = cairo.Context(ms); mc.arc(cx, cy, R, 0, 2 * math.pi); mc.fill()
    circ = Image.frombuffer("L", (ms.get_stride(), s), bytes(ms.get_data()), "raw", "L", 0, 1).crop((0, 0, s, s))
    glow = _brillo(Image.merge("RGBA", (*Image.new("RGB", (s, s), (255, 120, 60)).split(), circ)), s * 0.07, 0.9)
    base.alpha_composite(glow)
    # cristal oscuro con el remolino dentro
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); ctx = cairo.Context(surf)
    g = cairo.RadialGradient(cx, cy, R * 0.2, cx, cy, R); g.add_color_stop_rgb(0, 0.16, 0.08, 0.25); g.add_color_stop_rgb(1, 0.06, 0.03, 0.1)
    ctx.arc(cx, cy, R, 0, 2 * math.pi); ctx.set_source(g); ctx.fill()
    vidrio = Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()
    base.alpha_composite(vidrio)
    rem.putalpha(ImageChops.multiply(rem.getchannel("A"), circ))
    base.alpha_composite(rem)
    # peana, reflejos y borde
    s3 = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); c3 = cairo.Context(s3)
    c3.move_to(cx - R * 0.62, cy + R * 0.92); c3.line_to(cx + R * 0.62, cy + R * 0.92); c3.line_to(cx + R * 0.82, cy + R * 1.32)
    c3.line_to(cx - R * 0.82, cy + R * 1.32); c3.close_path()
    g = cairo.LinearGradient(0, cy + R * 0.92, 0, cy + R * 1.32); g.add_color_stop_rgb(0, 0.3, 0.17, 0.38); g.add_color_stop_rgb(1, 0.1, 0.05, 0.14)
    c3.set_source(g); c3.fill()
    c3.rectangle(cx - R * 0.9, cy + R * 1.3, R * 1.8, R * 0.12); c3.set_source_rgb(0.08, 0.04, 0.11); c3.fill()
    c3.arc(cx, cy, R, 0, 2 * math.pi); c3.set_source_rgba(1, 0.8, 0.6, 0.35); c3.set_line_width(s * 0.008); c3.stroke()
    c3.save(); c3.translate(cx - R * 0.38, cy - R * 0.42); c3.rotate(-0.6); c3.scale(1, 0.55)
    c3.arc(0, 0, R * 0.3, 0, 2 * math.pi); c3.restore()
    g = cairo.RadialGradient(cx - R * 0.38, cy - R * 0.42, 0, cx - R * 0.38, cy - R * 0.42, R * 0.32)
    g.add_color_stop_rgba(0, 1, 1, 1, 0.75); g.add_color_stop_rgba(1, 1, 1, 1, 0.0); c3.set_source(g); c3.fill()
    extra = Image.frombuffer("RGBA", (s, s), bytes(s3.get_data()), "raw", "BGRa", 0, 1).copy()
    base.alpha_composite(extra)
    est = _estrellas(s, 20, 7, zona=(0.14, 0.86))
    base.alpha_composite(_brillo(est, s * 0.01, 1.5)); base.alpha_composite(est)
    return base

RONDA3 = {"H": portal, "I": puerta, "J": bola}

def recortar_icono(img):
    s = img.width
    img.putalpha(ImageChops.multiply(img.getchannel("A"), _mascara_redonda(s)))
    return img

def propuestas3():
    os.makedirs(OUT, exist_ok=True)
    W = 3 * 400 + 40; H = 520
    hoja = Image.new("RGBA", (W, H), (30, 30, 36, 255))
    for k, (nombre, fn) in enumerate(RONDA3.items()):
        big = recortar_icono(fn())
        big.save(os.path.join(OUT, f"icono_{nombre}_1024.png"))
        x0 = 20 + k * 400
        hoja.alpha_composite(big.resize((330, 330), Image.LANCZOS), (x0 + 35, 20))
        x = x0 + 40
        for size in (64, 48, 32, 16):
            hoja.alpha_composite(big.resize((size, size), Image.LANCZOS), (x, 390 + (64 - size)))
            x += size + 26
    hoja.save(os.path.join(OUT, "propuestas3.png"))
    print("ok3")

if "--ronda3" in sys.argv:
    propuestas3()


# --------------------------------------------------------------------------------------------
# Cuarta ronda (Miquel y Joel: "mágico, que sea de vudú, con los doblones").
# Muñeco de tela genérico (no es ningún personaje del juego), alfileres y doblones que brillan.
# --------------------------------------------------------------------------------------------
GOLD_HI = (1.0, 0.93, 0.62); GOLD = (0.98, 0.74, 0.25); GOLD_DK = (0.62, 0.38, 0.08)
TELA = (0.91, 0.86, 0.77); TELA_DK = (0.72, 0.64, 0.53)
PIN_HEADS = [(1.0, 0.42, 0.17), (0.62, 0.36, 0.98), (0.98, 0.78, 0.3)]

def _surf(s):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s); return surf, cairo.Context(surf)

def _img(surf):
    s = surf.get_width()
    return Image.frombuffer("RGBA", (s, s), bytes(surf.get_data()), "raw", "BGRa", 0, 1).copy()

def doblon(ctx, x, y, r, inclin=1.0, simbolo=True):
    """Doblón dorado (inclin < 1 lo aplasta, como visto de lado)."""
    ctx.save(); ctx.translate(x, y); ctx.scale(1, inclin)
    ctx.arc(0, r * 0.12, r, 0, 2 * math.pi); ctx.set_source_rgb(*GOLD_DK); ctx.fill()  # canto
    g = cairo.RadialGradient(-r * 0.35, -r * 0.4, r * 0.05, 0, 0, r * 1.05)
    g.add_color_stop_rgb(0, *GOLD_HI); g.add_color_stop_rgb(0.55, *GOLD); g.add_color_stop_rgb(1, *GOLD_DK)
    ctx.arc(0, 0, r, 0, 2 * math.pi); ctx.set_source(g); ctx.fill()
    ctx.arc(0, 0, r * 0.8, 0, 2 * math.pi); ctx.set_source_rgba(*GOLD_DK, 0.7); ctx.set_line_width(r * 0.07); ctx.stroke()
    if simbolo:  # muñequito vudú grabado
        ctx.set_source_rgba(*GOLD_DK, 0.85)
        ctx.arc(0, -r * 0.3, r * 0.17, 0, 2 * math.pi); ctx.fill()
        ctx.set_line_width(r * 0.13); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.move_to(0, -r * 0.15); ctx.line_to(0, r * 0.25)
        ctx.move_to(-r * 0.3, -r * 0.05); ctx.line_to(r * 0.3, -r * 0.05)
        ctx.move_to(0, r * 0.22); ctx.line_to(-r * 0.2, r * 0.5); ctx.move_to(0, r * 0.22); ctx.line_to(r * 0.2, r * 0.5); ctx.stroke()
    ctx.restore()

def alfiler2(ctx, x0, y0, x1, y1, r, color, s):
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgba(0.05, 0.02, 0.08, 0.8); ctx.set_line_width(s * 0.022); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
    ctx.set_source_rgb(0.88, 0.9, 0.95); ctx.set_line_width(s * 0.011); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
    ctx.arc(x1, y1, r * 1.12, 0, 2 * math.pi); ctx.set_source_rgba(0.05, 0.02, 0.08, 0.85); ctx.fill()
    g = cairo.RadialGradient(x1 - r * 0.35, y1 - r * 0.4, r * 0.05, x1, y1, r)
    g.add_color_stop_rgb(0, min(1, color[0] + 0.4), min(1, color[1] + 0.4), min(1, color[2] + 0.4)); g.add_color_stop_rgb(1, *color)
    ctx.arc(x1, y1, r, 0, 2 * math.pi); ctx.set_source(g); ctx.fill()

def montón(ctx, cx, cy, s, semilla=2, n=14, ancho=0.34):
    rng = np.random.default_rng(semilla)
    pos = sorted([(rng.uniform(-ancho, ancho) * s, rng.uniform(-0.03, 0.05) * s - abs(rng.normal(0, 0.03)) * s) for _ in range(n)], key=lambda p: p[1])
    for dx, dy in pos:
        doblon(ctx, cx + dx, cy + dy, s * rng.uniform(0.07, 0.085), inclin=rng.uniform(0.35, 0.5), simbolo=False)

def muneco_tela(ctx, cx, cy, h, s):
    """Muñeco vudú de tela genérico: cabeza redonda, brazos abiertos, costuras, ojos en cruz y de botón."""
    r = h * 0.2
    def silueta():
        ctx.new_path()
        ctx.arc(cx, cy - h * 0.3, r, 0, 2 * math.pi)
        ctx.new_sub_path()
        # cuerpo de galleta de jengibre: brazos y piernas
        bw = h * 0.2
        ctx.move_to(cx - bw, cy - h * 0.15)
        ctx.curve_to(cx - h * 0.45, cy - h * 0.18, cx - h * 0.48, cy - h * 0.02, cx - h * 0.4, cy + h * 0.02)
        ctx.line_to(cx - bw * 0.95, cy + h * 0.02)
        ctx.line_to(cx - bw * 1.15, cy + h * 0.38)
        ctx.curve_to(cx - bw * 1.1, cy + h * 0.48, cx - bw * 0.25, cy + h * 0.48, cx - bw * 0.15, cy + h * 0.3)
        ctx.line_to(cx + bw * 0.15, cy + h * 0.3)
        ctx.curve_to(cx + bw * 0.25, cy + h * 0.48, cx + bw * 1.1, cy + h * 0.48, cx + bw * 1.15, cy + h * 0.38)
        ctx.line_to(cx + bw * 0.95, cy + h * 0.02)
        ctx.line_to(cx + h * 0.4, cy + h * 0.02)
        ctx.curve_to(cx + h * 0.48, cy - h * 0.02, cx + h * 0.45, cy - h * 0.18, cx + bw, cy - h * 0.15)
        ctx.close_path()
    silueta(); ctx.set_source_rgb(0.08, 0.04, 0.1); ctx.set_line_width(s * 0.03); ctx.stroke_preserve()
    g = cairo.LinearGradient(cx - h * 0.4, cy - h * 0.5, cx + h * 0.4, cy + h * 0.5)
    g.add_color_stop_rgb(0, 0.98, 0.95, 0.88); g.add_color_stop_rgb(1, *TELA_DK)
    ctx.set_source(g); ctx.fill()
    # trama de la tela
    ctx.save(); silueta(); ctx.clip()
    ctx.set_source_rgba(0.45, 0.35, 0.3, 0.12); ctx.set_line_width(s * 0.003)
    k = cx - h; step = s * 0.014
    while k < cx + h:
        ctx.move_to(k, cy - h); ctx.line_to(k + h * 0.6, cy + h); k += step
    ctx.stroke(); ctx.restore()
    # costura del contorno
    ctx.save(); ctx.set_source_rgba(0.35, 0.2, 0.25, 0.55); ctx.set_line_width(s * 0.006); ctx.set_dash([s * 0.016, s * 0.012])
    ctx.arc(cx, cy - h * 0.3, r * 0.86, 0, 2 * math.pi); ctx.stroke(); ctx.restore()
    # cara: ojo de botón, ojo en cruz, boca cosida
    boton(ctx, cx - r * 0.38, cy - h * 0.32, r * 0.26, (1.0, 0.42, 0.17))
    ctx.set_source_rgb(0.12, 0.05, 0.1); ctx.set_line_width(s * 0.014); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ex, ey, er = cx + r * 0.4, cy - h * 0.32, r * 0.17
    ctx.move_to(ex - er, ey - er); ctx.line_to(ex + er, ey + er); ctx.move_to(ex + er, ey - er); ctx.line_to(ex - er, ey + er); ctx.stroke()
    ctx.set_line_width(s * 0.009)
    ctx.move_to(cx - r * 0.36, cy - h * 0.205); ctx.line_to(cx + r * 0.36, cy - h * 0.205); ctx.stroke()
    for k in range(4):
        x = cx - r * 0.27 + k * r * 0.18
        ctx.move_to(x, cy - h * 0.228); ctx.line_to(x, cy - h * 0.182); ctx.stroke()
    # corazón de tela rojo con costura
    hx, hy, hr = cx - h * 0.05, cy + h * 0.07, h * 0.075
    ctx.move_to(hx, hy + hr); ctx.curve_to(hx - hr * 2, hy - hr * 0.3, hx - hr * 0.6, hy - hr * 1.6, hx, hy - hr * 0.5)
    ctx.curve_to(hx + hr * 0.6, hy - hr * 1.6, hx + hr * 2, hy - hr * 0.3, hx, hy + hr)
    ctx.set_source_rgb(0.85, 0.16, 0.22); ctx.fill_preserve(); ctx.set_source_rgb(0.12, 0.05, 0.1); ctx.set_line_width(s * 0.008); ctx.stroke()

def _aura(base, s, centro, radio, color=(0.62, 0.3, 1.0), fuerza=0.7):
    yy, xx = np.mgrid[0:s, 0:s] / s
    d = np.sqrt((xx - centro[0]) ** 2 + (yy - centro[1]) ** 2)
    a = np.exp(-(d / radio) ** 2) * fuerza
    col = np.ones((s, s, 3)) * np.array(color)
    base.alpha_composite(_np_rgba(np.concatenate([col, a[..., None]], 2)))

def k_doblon(s=1024):
    base = _fondo_noche(s, (0.5, 0.48))
    _aura(base, s, (0.5, 0.48), 0.33, (1.0, 0.55, 0.2), 0.55)
    surf, ctx = _surf(s)
    doblon(ctx, s * 0.5, s * 0.47, s * 0.3)
    alfiler2(ctx, s * 0.42, s * 0.52, s * 0.22, s * 0.2, s * 0.05, PIN_HEADS[1], s)
    alfiler2(ctx, s * 0.6, s * 0.5, s * 0.8, s * 0.22, s * 0.05, PIN_HEADS[0], s)
    capa = _img(surf)
    base.alpha_composite(_brillo(capa, s * 0.03, 0.8)); base.alpha_composite(capa)
    est = _estrellas(s, 22, 11, zona=(0.1, 0.9), color=(1.0, 0.9, 0.6))
    base.alpha_composite(_brillo(est, s * 0.01, 1.6)); base.alpha_composite(est)
    return base

def l_muneco(s=1024):
    base = _fondo_noche(s, (0.5, 0.55))
    _aura(base, s, (0.5, 0.5), 0.36, (0.62, 0.3, 1.0), 0.6)
    _aura(base, s, (0.5, 0.82), 0.25, (1.0, 0.6, 0.2), 0.7)
    surf, ctx = _surf(s)
    muneco_tela(ctx, s * 0.5, s * 0.47, s * 0.62, s)
    alfiler2(ctx, s * 0.44, s * 0.25, s * 0.3, s * 0.11, s * 0.034, PIN_HEADS[0], s)
    alfiler2(ctx, s * 0.6, s * 0.48, s * 0.8, s * 0.38, s * 0.034, PIN_HEADS[1], s)
    alfiler2(ctx, s * 0.43, s * 0.56, s * 0.24, s * 0.6, s * 0.034, PIN_HEADS[2], s)
    montón(ctx, s * 0.5, s * 0.83, s, semilla=3, n=16, ancho=0.3)
    capa = _img(surf)
    base.alpha_composite(_brillo(capa, s * 0.025, 0.6)); base.alpha_composite(capa)
    est = _estrellas(s, 20, 5, zona=(0.1, 0.9), color=(1.0, 0.9, 0.6))
    base.alpha_composite(_brillo(est, s * 0.01, 1.6)); base.alpha_composite(est)
    return base

def n_cofre(s=1024):
    base = _fondo_noche(s, (0.5, 0.5))
    cx, cy = s * 0.5, s * 0.62
    w, h = s * 0.62, s * 0.26
    # luz que sale del cofre
    surf0, c0 = _surf(s)
    c0.move_to(cx - w * 0.42, cy - h * 0.48); c0.line_to(cx + w * 0.42, cy - h * 0.48); c0.line_to(cx + w * 0.75, s * 0.08); c0.line_to(cx - w * 0.75, s * 0.08); c0.close_path()
    g = cairo.LinearGradient(0, cy - h * 0.5, 0, s * 0.08); g.add_color_stop_rgba(0, 1.0, 0.8, 0.45, 0.85); g.add_color_stop_rgba(1, 1.0, 0.5, 0.2, 0.0)
    c0.set_source(g); c0.fill()
    luz = _img(surf0); base.alpha_composite(_brillo(luz, s * 0.04, 1.2)); base.alpha_composite(luz)
    surf, ctx = _surf(s)
    # tapa abierta (detrás)
    ctx.move_to(cx - w / 2, cy - h * 0.5); ctx.line_to(cx - w * 0.46, cy - h * 1.35)
    ctx.curve_to(cx - w * 0.3, cy - h * 1.75, cx + w * 0.3, cy - h * 1.75, cx + w * 0.46, cy - h * 1.35); ctx.line_to(cx + w / 2, cy - h * 0.5); ctx.close_path()
    g = cairo.LinearGradient(0, cy - h * 1.7, 0, cy - h * 0.5); g.add_color_stop_rgb(0, 0.35, 0.18, 0.45); g.add_color_stop_rgb(1, 0.16, 0.08, 0.22)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.06, 0.03, 0.09); ctx.set_line_width(s * 0.014); ctx.stroke()
    # doblones dentro, asomando
    montón(ctx, cx, cy - h * 0.52, s, semilla=8, n=14, ancho=0.24)
    doblon(ctx, cx + w * 0.05, cy - h * 0.95, s * 0.1, inclin=0.9)
    # alfiler vudú clavado en un doblón
    alfiler2(ctx, cx + w * 0.05, cy - h * 0.95, cx + w * 0.34, cy - h * 1.75, s * 0.04, PIN_HEADS[1], s)
    # caja delante
    ctx.rectangle(cx - w / 2, cy - h * 0.5, w, h * 1.3)
    g = cairo.LinearGradient(0, cy - h * 0.5, 0, cy + h * 0.8); g.add_color_stop_rgb(0, 0.36, 0.18, 0.46); g.add_color_stop_rgb(1, 0.14, 0.07, 0.2)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.06, 0.03, 0.09); ctx.set_line_width(s * 0.014); ctx.stroke()
    for fx in (-0.42, 0.42):  # herrajes dorados
        ctx.rectangle(cx + w * fx - s * 0.02, cy - h * 0.5, s * 0.04, h * 1.3); ctx.set_source_rgb(*GOLD); ctx.fill()
    ctx.rectangle(cx - w / 2, cy - h * 0.1, w, s * 0.028); ctx.set_source_rgb(*GOLD_DK); ctx.fill()
    # cerradura con forma de calavera de botón (vudú)
    ctx.arc(cx, cy + h * 0.15, s * 0.052, 0, 2 * math.pi); ctx.set_source_rgb(*GOLD); ctx.fill_preserve(); ctx.set_source_rgb(*GOLD_DK); ctx.set_line_width(s * 0.008); ctx.stroke()
    ctx.set_source_rgb(0.1, 0.05, 0.12); cruz_r = s * 0.012
    ctx.set_line_width(s * 0.007)
    ctx.move_to(cx - s * 0.03 - cruz_r, cy + h * 0.12 - cruz_r); ctx.line_to(cx - s * 0.03 + cruz_r, cy + h * 0.12 + cruz_r)
    ctx.move_to(cx - s * 0.03 + cruz_r, cy + h * 0.12 - cruz_r); ctx.line_to(cx - s * 0.03 - cruz_r, cy + h * 0.12 + cruz_r); ctx.stroke()
    ctx.arc(cx + s * 0.022, cy + h * 0.12, s * 0.011, 0, 2 * math.pi); ctx.fill()
    ctx.move_to(cx - s * 0.025, cy + h * 0.24); ctx.line_to(cx + s * 0.025, cy + h * 0.24); ctx.stroke()
    capa = _img(surf)
    base.alpha_composite(_brillo(capa, s * 0.02, 0.5)); base.alpha_composite(capa)
    est = _estrellas(s, 24, 13, zona=(0.12, 0.7), color=(1.0, 0.9, 0.6))
    base.alpha_composite(_brillo(est, s * 0.01, 1.6)); base.alpha_composite(est)
    return base

RONDA4 = {"K": k_doblon, "L": l_muneco, "N": n_cofre}

def propuestas4():
    os.makedirs(OUT, exist_ok=True)
    W = 3 * 400 + 40; H = 520
    hoja = Image.new("RGBA", (W, H), (30, 30, 36, 255))
    for k, (nombre, fn) in enumerate(RONDA4.items()):
        big = recortar_icono(fn())
        big.save(os.path.join(OUT, f"icono_{nombre}_1024.png"))
        x0 = 20 + k * 400
        hoja.alpha_composite(big.resize((330, 330), Image.LANCZOS), (x0 + 35, 20))
        x = x0 + 40
        for size in (64, 48, 32, 16):
            hoja.alpha_composite(big.resize((size, size), Image.LANCZOS), (x, 390 + (64 - size)))
            x += size + 26
    hoja.save(os.path.join(OUT, "propuestas4.png"))
    print("ok4")

if "--ronda4" in sys.argv:
    propuestas4()


# --------------------------------------------------------------------------------------------
# Quinta ronda (Miquel): un brujo vudú encapuchado que deja caer cuatro muñecos del juego desde
# sus manos, con hilos mágicos. Se le ven la cara bajo la capucha y las manos.
# --------------------------------------------------------------------------------------------
PIEL = (0.62, 0.66, 0.78); PIEL_DK = (0.36, 0.38, 0.52)

def _capucha(ctx, s):
    cx = s * 0.5
    # capa y hombros
    ctx.move_to(s * 0.08, s * 0.40); ctx.curve_to(s * 0.16, s * 0.22, s * 0.32, s * 0.2, cx, s * 0.2)
    ctx.curve_to(s * 0.68, s * 0.2, s * 0.84, s * 0.22, s * 0.92, s * 0.40)
    ctx.line_to(s * 0.92, s * 0.0); ctx.line_to(s * 0.08, s * 0.0); ctx.close_path()
    g = cairo.LinearGradient(0, 0, 0, s * 0.4); g.add_color_stop_rgb(0, 0.10, 0.05, 0.16); g.add_color_stop_rgb(1, 0.22, 0.11, 0.33)
    ctx.set_source(g); ctx.fill()
    # capucha puntiaguda
    ctx.move_to(cx - s * 0.2, s * 0.33)
    ctx.curve_to(cx - s * 0.24, s * 0.14, cx - s * 0.12, s * 0.03, cx + s * 0.02, -s * 0.02)
    ctx.curve_to(cx + s * 0.1, s * 0.04, cx + s * 0.24, s * 0.12, cx + s * 0.2, s * 0.33)
    ctx.curve_to(cx + s * 0.1, s * 0.37, cx - s * 0.1, s * 0.37, cx - s * 0.2, s * 0.33); ctx.close_path()
    g = cairo.LinearGradient(cx - s * 0.2, 0, cx + s * 0.2, 0)
    g.add_color_stop_rgb(0, 0.18, 0.09, 0.27); g.add_color_stop_rgb(0.5, 0.33, 0.17, 0.45); g.add_color_stop_rgb(1, 0.15, 0.07, 0.22)
    ctx.set_source(g); ctx.fill_preserve()
    ctx.set_source_rgb(0.05, 0.02, 0.08); ctx.set_line_width(s * 0.012); ctx.stroke()
    # borde cosido en brasa
    ctx.save(); ctx.set_source_rgba(1.0, 0.5, 0.2, 0.9); ctx.set_line_width(s * 0.006); ctx.set_dash([s * 0.016, s * 0.012])
    ctx.move_to(cx - s * 0.155, s * 0.315); ctx.curve_to(cx - s * 0.18, s * 0.16, cx - s * 0.06, s * 0.08, cx, s * 0.075)
    ctx.curve_to(cx + s * 0.06, s * 0.08, cx + s * 0.18, s * 0.16, cx + s * 0.155, s * 0.315); ctx.stroke(); ctx.restore()
    # hueco de la capucha (sombra)
    ctx.move_to(cx - s * 0.14, s * 0.32); ctx.curve_to(cx - s * 0.16, s * 0.16, cx - s * 0.05, s * 0.1, cx, s * 0.1)
    ctx.curve_to(cx + s * 0.05, s * 0.1, cx + s * 0.16, s * 0.16, cx + s * 0.14, s * 0.32)
    ctx.curve_to(cx + s * 0.07, s * 0.345, cx - s * 0.07, s * 0.345, cx - s * 0.14, s * 0.32); ctx.close_path()
    g = cairo.RadialGradient(cx, s * 0.24, s * 0.02, cx, s * 0.22, s * 0.15)
    g.add_color_stop_rgb(0, 0.10, 0.06, 0.14); g.add_color_stop_rgb(1, 0.02, 0.01, 0.04)
    ctx.set_source(g); ctx.fill()

def _cara(ctx, s):
    """Cara en la sombra de la capucha: piel gris azulada, cicatriz cosida y boca cosida (fantasía, no una persona real)."""
    cx = s * 0.5
    ctx.save()
    ctx.move_to(cx - s * 0.085, s * 0.2); ctx.curve_to(cx - s * 0.09, s * 0.29, cx - s * 0.04, s * 0.335, cx, s * 0.335)
    ctx.curve_to(cx + s * 0.04, s * 0.335, cx + s * 0.09, s * 0.29, cx + s * 0.085, s * 0.2)
    ctx.curve_to(cx + s * 0.06, s * 0.155, cx - s * 0.06, s * 0.155, cx - s * 0.085, s * 0.2); ctx.close_path()
    g = cairo.LinearGradient(0, s * 0.16, 0, s * 0.335); g.add_color_stop_rgba(0, *PIEL_DK, 0.2); g.add_color_stop_rgba(0.45, *PIEL_DK, 0.9); g.add_color_stop_rgb(1, *PIEL)
    ctx.set_source(g); ctx.fill()
    # boca cosida
    ctx.set_source_rgb(0.08, 0.03, 0.1); ctx.set_line_width(s * 0.006); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(cx - s * 0.035, s * 0.3); ctx.curve_to(cx - s * 0.01, s * 0.308, cx + s * 0.01, s * 0.308, cx + s * 0.035, s * 0.3); ctx.stroke()
    for k in range(4):
        x = cx - s * 0.024 + k * s * 0.016
        ctx.move_to(x, s * 0.294); ctx.line_to(x, s * 0.312); ctx.stroke()
    # cicatriz cosida en la mejilla
    ctx.set_line_width(s * 0.004)
    ctx.move_to(cx + s * 0.035, s * 0.255); ctx.line_to(cx + s * 0.07, s * 0.29); ctx.stroke()
    for k in range(3):
        t = 0.2 + k * 0.3
        x = cx + s * (0.035 + 0.035 * t); y = s * (0.255 + 0.035 * t)
        ctx.move_to(x - s * 0.008, y + s * 0.006); ctx.line_to(x + s * 0.008, y - s * 0.006); ctx.stroke()
    ctx.restore()

def _ojos(s):
    surf, ctx = _surf(s)
    for dx in (-0.035, 0.035):
        x, y = s * (0.5 + dx), s * 0.235
        ctx.save(); ctx.translate(x, y); ctx.scale(1, 0.55)
        g = cairo.RadialGradient(0, 0, 0, 0, 0, s * 0.022); g.add_color_stop_rgb(0, 1.0, 0.95, 0.75); g.add_color_stop_rgb(0.5, 1.0, 0.55, 0.2); g.add_color_stop_rgba(1, 1.0, 0.42, 0.17, 0)
        ctx.arc(0, 0, s * 0.022, 0, 2 * math.pi); ctx.set_source(g); ctx.fill(); ctx.restore()
    return _img(surf)

def _mano(ctx, s, x, y, lado):
    """Mano abierta hacia abajo, saliendo de la manga. lado = -1 izquierda, 1 derecha. Devuelve las puntas de los dedos."""
    # manga acampanada que sale del hombro
    hx, hy = x - lado * s * 0.15, y - s * 0.24
    ctx.move_to(hx - lado * s * 0.05, hy - s * 0.02)
    ctx.curve_to(hx + lado * s * 0.02, hy + s * 0.06, x - lado * s * 0.09, y - s * 0.07, x - lado * s * 0.06, y - s * 0.005)
    ctx.line_to(x + lado * s * 0.065, y - s * 0.035)
    ctx.curve_to(x + lado * s * 0.02, y - s * 0.1, hx + lado * s * 0.12, hy + s * 0.0, hx + lado * s * 0.07, hy - s * 0.05)
    ctx.close_path()
    g = cairo.LinearGradient(hx, hy, x, y); g.add_color_stop_rgb(0, 0.16, 0.08, 0.24); g.add_color_stop_rgb(1, 0.3, 0.15, 0.42)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.05, 0.02, 0.08); ctx.set_line_width(s * 0.01); ctx.stroke()
    ctx.move_to(x - lado * s * 0.06, y - s * 0.005); ctx.line_to(x + lado * s * 0.065, y - s * 0.035)
    ctx.set_source_rgba(1.0, 0.5, 0.2, 0.95); ctx.set_line_width(s * 0.012); ctx.stroke()
    # palma
    px, py = x + lado * s * 0.005, y + s * 0.01
    ctx.save(); ctx.translate(px, py); ctx.rotate(-lado * 0.5)
    ctx.arc(0, 0, s * 0.04, 0, 2 * math.pi)
    g = cairo.RadialGradient(-s * 0.01, -s * 0.01, 0, 0, 0, s * 0.05); g.add_color_stop_rgb(0, *PIEL); g.add_color_stop_rgb(1, *PIEL_DK)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.08, 0.04, 0.12); ctx.set_line_width(s * 0.008); ctx.stroke()
    puntas = []
    for k, ang in enumerate((-0.75, -0.3, 0.1, 0.5)):
        largo = s * (0.065 if k in (1, 2) else 0.055)
        a = math.pi / 2 + ang * 0.9
        x0, y0 = math.cos(a) * s * 0.03, math.sin(a) * s * 0.03
        x1, y1 = x0 + math.cos(a) * largo, y0 + math.sin(a) * largo
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_source_rgb(0.08, 0.04, 0.12); ctx.set_line_width(s * 0.028); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
        ctx.set_source_rgb(*PIEL); ctx.set_line_width(s * 0.018); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
        m = ctx.get_matrix(); puntas.append(ctx.user_to_device(x1, y1))
    # pulgar
    ctx.set_source_rgb(0.08, 0.04, 0.12); ctx.set_line_width(s * 0.026); ctx.move_to(0, 0); ctx.line_to(-lado * s * 0.05, -s * 0.005); ctx.stroke()
    ctx.set_source_rgb(*PIEL); ctx.set_line_width(s * 0.016); ctx.move_to(0, 0); ctx.line_to(-lado * s * 0.05, -s * 0.005); ctx.stroke()
    ctx.restore()
    return puntas

def brujo(s=1024, munecos=(("mago", "coral"), ("trol", "azul"), ("pirata", "lima"), ("nigro", "hueso"))):
    import personajes_vudu as PV
    base = _fondo_noche(s, (0.5, 0.62))
    _aura(base, s, (0.5, 0.72), 0.36, (1.0, 0.45, 0.18), 0.45)
    _aura(base, s, (0.5, 0.25), 0.22, (0.6, 0.25, 1.0), 0.5)
    surf, ctx = _surf(s)
    _capucha(ctx, s); _cara(ctx, s)
    puntas_i = _mano(ctx, s, s * 0.2, s * 0.42, -1)
    puntas_d = _mano(ctx, s, s * 0.8, s * 0.42, 1)
    capa = _img(surf)
    # los cuatro muñecos cayendo, colgados de hilos
    sitios = [(0.19, 0.69, -10), (0.4, 0.77, 6), (0.61, 0.73, -5), (0.81, 0.67, 9)]
    puntas = [puntas_i[1], puntas_i[3], puntas_d[3], puntas_d[1]]
    hilos_s, hc = _surf(s)
    figuras = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    for (kind, color), (fx, fy, rot), punta in zip(munecos, sitios, puntas):
        img = muneco(kind, color, PV.ORDER, escala=4)
        k = (s * 0.225) / img.height
        img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS).rotate(rot, resample=Image.BICUBIC, expand=True)
        x = int(s * fx - img.width / 2); y = int(s * fy - img.height / 2)
        figuras.alpha_composite(img, (x, y))
        top = (s * fx + math.sin(math.radians(rot)) * img.height * 0.4, y + img.height * 0.12)
        hc.move_to(*punta); hc.curve_to(punta[0], punta[1] + s * 0.08, top[0], top[1] - s * 0.1, *top)
        hc.set_source_rgba(1.0, 0.75, 0.45, 0.95); hc.set_line_width(s * 0.004); hc.stroke()
    hilos = _img(hilos_s)
    base.alpha_composite(_brillo(hilos, s * 0.008, 2.2)); base.alpha_composite(hilos)
    sombra = figuras.filter(ImageFilter.GaussianBlur(s * 0.012)); sombra = Image.merge("RGBA", (*Image.new("RGB", (s, s), (0, 0, 0)).split(), sombra.getchannel("A").point(lambda v: int(v * 0.6))))
    base.alpha_composite(sombra, (int(s * 0.008), int(s * 0.015)))
    base.alpha_composite(figuras)
    base.alpha_composite(capa)
    ojos = _ojos(s)
    base.alpha_composite(_brillo(ojos, s * 0.02, 2.5)); base.alpha_composite(ojos)
    est = _estrellas(s, 26, 21, zona=(0.08, 0.92), color=(1.0, 0.85, 0.6))
    base.alpha_composite(_brillo(est, s * 0.01, 1.5)); base.alpha_composite(est)
    return recortar_icono(base)

def brujo_pequeno(s=1024):
    """Para 16-48 px: solo la capucha con los ojos, que es lo que se reconoce en la barra de tareas."""
    base = _fondo_noche(s, (0.5, 0.5))
    _aura(base, s, (0.5, 0.55), 0.38, (0.6, 0.25, 1.0), 0.55)
    surf, ctx = _surf(s)
    ctx.translate(-s * 0.55, -s * 0.004); ctx.scale(2.1, 2.1)
    _capucha(ctx, s); _cara(ctx, s)
    capa = _img(surf)
    base.alpha_composite(capa)
    ojos = _ojos(s).transform((s, s), Image.AFFINE, (1 / 2.1, 0, s * 0.55 / 2.1, 0, 1 / 2.1, s * 0.004 / 2.1), resample=Image.BICUBIC)
    base.alpha_composite(_brillo(ojos, s * 0.03, 2.5)); base.alpha_composite(ojos)
    return recortar_icono(base)

def propuestas5():
    os.makedirs(OUT, exist_ok=True)
    big = brujo(); big.save(os.path.join(OUT, "icono_brujo_1024.png"))
    small = brujo_pequeno(); small.save(os.path.join(OUT, "icono_brujo_pequeno_1024.png"))
    hoja = Image.new("RGBA", (980, 560), (30, 30, 36, 255))
    hoja.alpha_composite(big.resize((520, 520), Image.LANCZOS), (20, 20))
    x = 570
    for size, img in ((256, big), (64, big), (48, small), (32, small), (16, small)):
        im = img.resize((size, size), Image.LANCZOS)
        if size == 256: hoja.alpha_composite(im, (580, 20)); continue
        hoja.alpha_composite(im, (x, 330 + (64 - size))); x += size + 30
    hoja.save(os.path.join(OUT, "propuestas5.png"))
    print("ok5")

if "--ronda5" in sys.argv:
    propuestas5()


# --------------------------------------------------------------------------------------------
# Sexta ronda (Miquel): visto desde abajo, como si fueras la arena. El brujo, arriba y lejos, abre
# una sola mano y los cuatro muñecos caen hacia ti: los más cercanos, más grandes.
# --------------------------------------------------------------------------------------------
def _mano_desde_abajo(ctx, s, cx, cy, tam):
    """Mano abierta vista desde abajo (la palma hacia nosotros), con la manga detrás."""
    # dedos (abiertos, hacia abajo y hacia fuera)
    dedos = [(-1.05, 0.62), (-0.45, 0.82), (0.08, 0.86), (0.55, 0.76)]
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for ang, largo in dedos:
        a = math.pi / 2 + ang * 0.55
        x0, y0 = cx + math.cos(a) * tam * 0.18, cy + math.sin(a) * tam * 0.18
        x1, y1 = cx + math.cos(a) * tam * (0.18 + largo * 0.5), cy + math.sin(a) * tam * (0.18 + largo * 0.5)
        ctx.set_source_rgb(0.06, 0.03, 0.1); ctx.set_line_width(tam * 0.17); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
        g = cairo.LinearGradient(x0, y0, x1, y1); g.add_color_stop_rgb(0, *PIEL_DK); g.add_color_stop_rgb(1, *PIEL)
        ctx.set_source(g); ctx.set_line_width(tam * 0.125); ctx.move_to(x0, y0); ctx.line_to(x1, y1); ctx.stroke()
        # pliegue del nudillo
        mx, my = x0 + (x1 - x0) * 0.55, y0 + (y1 - y0) * 0.55
        ctx.set_source_rgba(0.1, 0.05, 0.15, 0.5); ctx.set_line_width(tam * 0.012)
        ctx.move_to(mx - math.sin(a) * tam * 0.04, my + math.cos(a) * tam * 0.04); ctx.line_to(mx + math.sin(a) * tam * 0.04, my - math.cos(a) * tam * 0.04); ctx.stroke()
    # pulgar hacia la izquierda
    tx0, ty0 = cx - tam * 0.12, cy - tam * 0.05; tx1, ty1 = cx - tam * 0.48, cy - tam * 0.12
    ctx.set_source_rgb(0.06, 0.03, 0.1); ctx.set_line_width(tam * 0.18); ctx.move_to(tx0, ty0); ctx.line_to(tx1, ty1); ctx.stroke()
    ctx.set_source_rgb(*PIEL); ctx.set_line_width(tam * 0.135); ctx.move_to(tx0, ty0); ctx.line_to(tx1, ty1); ctx.stroke()
    # palma
    ctx.save(); ctx.translate(cx, cy); ctx.scale(1, 0.85)
    ctx.arc(0, 0, tam * 0.27, 0, 2 * math.pi); ctx.restore()
    g = cairo.RadialGradient(cx - tam * 0.05, cy - tam * 0.05, tam * 0.02, cx, cy, tam * 0.3)
    g.add_color_stop_rgb(0, 0.8, 0.82, 0.92); g.add_color_stop_rgb(1, *PIEL_DK)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.06, 0.03, 0.1); ctx.set_line_width(s * 0.01); ctx.stroke()
    # runa que brilla en la palma
    ctx.set_source_rgba(1.0, 0.55, 0.25, 0.95); ctx.set_line_width(s * 0.007)
    ctx.arc(cx, cy, tam * 0.11, 0, 2 * math.pi); ctx.stroke()
    ctx.move_to(cx, cy - tam * 0.09); ctx.line_to(cx, cy + tam * 0.09); ctx.move_to(cx - tam * 0.08, cy + tam * 0.03); ctx.line_to(cx + tam * 0.08, cy - tam * 0.03); ctx.stroke()

def _brazo(ctx, s, hombro, muneca, w0, w1):
    """Manga en perspectiva: estrecha en el hombro (lejos) y ancha en la muñeca (cerca)."""
    hx, hy = hombro; mx, my = muneca
    ang = math.atan2(my - hy, mx - hx); nx, ny = -math.sin(ang), math.cos(ang)
    ctx.move_to(hx + nx * w0, hy + ny * w0)
    ctx.curve_to(hx + nx * w0 * 1.6, hy + ny * w0 * 1.6 + s * 0.02, mx + nx * w1 * 1.15, my + ny * w1 * 1.15 - s * 0.03, mx + nx * w1, my + ny * w1)
    ctx.line_to(mx - nx * w1, my - ny * w1)
    ctx.curve_to(mx - nx * w1 * 1.1, my - ny * w1 * 1.1 - s * 0.04, hx - nx * w0 * 1.3, hy - ny * w0 * 1.3, hx - nx * w0, hy - ny * w0)
    ctx.close_path()
    g = cairo.LinearGradient(hx, hy, mx, my); g.add_color_stop_rgb(0, 0.14, 0.07, 0.21); g.add_color_stop_rgb(1, 0.36, 0.18, 0.5)
    ctx.set_source(g); ctx.fill_preserve(); ctx.set_source_rgb(0.04, 0.02, 0.07); ctx.set_line_width(s * 0.011); ctx.stroke()
    # puño: elipse de la manga abierta, vista desde abajo
    ctx.save(); ctx.translate(mx, my); ctx.rotate(ang + math.pi / 2); ctx.scale(1, 0.45)
    ctx.arc(0, 0, w1, 0, 2 * math.pi); ctx.restore()
    ctx.set_source_rgb(0.06, 0.03, 0.09); ctx.fill_preserve()
    ctx.set_source_rgb(1.0, 0.5, 0.2); ctx.set_line_width(s * 0.014); ctx.stroke()

def _estela(img, dx, dy, pasos=7):
    """Estela de movimiento: copias cada vez más tenues hacia de donde viene el muñeco."""
    out = Image.new("RGBA", (img.width + abs(dx) * 2, img.height + abs(dy) * 2), (0, 0, 0, 0))
    ox, oy = abs(dx), abs(dy)
    for k in range(pasos, 0, -1):
        t = k / pasos
        c = img.copy(); c.putalpha(c.getchannel("A").point(lambda v, t=t: int(v * 0.22 * (1 - t))))
        out.alpha_composite(c, (int(ox + dx * t), int(oy + dy * t)))
    out.alpha_composite(img, (ox, oy))
    return out, ox, oy

def _muneco_cayendo(kind, color, s, fx, fy, h, rot, vp):
    import personajes_vudu as PV
    img = muneco(kind, color, PV.ORDER, escala=4)
    k = (s * h) / img.height
    img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS).rotate(rot, resample=Image.BICUBIC, expand=True)
    dx = (vp[0] - s * fx) * 0.22 * h / 0.38; dy = (vp[1] - s * fy) * 0.22 * h / 0.38
    con_estela, ox, oy = _estela(img, int(dx), int(dy))
    capa = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    x = int(s * fx - img.width / 2 - ox); y = int(s * fy - img.height / 2 - oy)
    sombra = Image.merge("RGBA", (*Image.new("RGB", con_estela.size, (0, 0, 0)).split(), con_estela.getchannel("A").point(lambda v: int(v * 0.45))))
    capa.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(s * 0.01)), (max(0, x + int(s * 0.01)), max(0, y + int(s * 0.02)))) if x >= 0 and y >= 0 else None
    tmp = Image.new("RGBA", (s * 2, s * 2), (0, 0, 0, 0)); tmp.alpha_composite(con_estela, (x + s // 2, y + s // 2))
    capa.alpha_composite(tmp.crop((s // 2, s // 2, s // 2 + s, s // 2 + s)))
    return capa

def brujo_abajo(s=1024, munecos=(("mago", "coral"), ("trol", "azul"), ("pirata", "lima"), ("nigro", "hueso"))):
    base = _fondo_noche(s, (0.5, 0.2))
    _aura(base, s, (0.52, 0.12), 0.3, (0.6, 0.25, 1.0), 0.65)
    _aura(base, s, (0.5, 0.78), 0.45, (1.0, 0.45, 0.18), 0.35)
    vp = (s * 0.62, s * 0.4)  # de donde caen: la mano
    ls, lc = _surf(s)
    rng = np.random.default_rng(5)
    for _ in range(50):
        a = rng.uniform(0, 2 * math.pi); r0 = rng.uniform(0.16, 0.32) * s; r1 = r0 + rng.uniform(0.15, 0.55) * s
        lc.move_to(vp[0] + math.cos(a) * r0, vp[1] + math.sin(a) * r0); lc.line_to(vp[0] + math.cos(a) * r1, vp[1] + math.sin(a) * r1)
        lc.set_source_rgba(0.85, 0.7, 1.0, rng.uniform(0.05, 0.16)); lc.set_line_width(s * rng.uniform(0.002, 0.006)); lc.stroke()
    base.alpha_composite(_img(ls))
    # el brujo, arriba y lejos
    bs, bc = _surf(s)
    bc.translate(s * 0.145, s * 0.018); bc.scale(0.55, 0.55)
    _capucha(bc, s); _cara(bc, s)
    base.alpha_composite(_img(bs))
    ojos = _ojos(s).transform((s, s), Image.AFFINE, (1 / 0.55, 0, -s * 0.145 / 0.55, 0, 1 / 0.55, -s * 0.018 / 0.55), resample=Image.BICUBIC)
    base.alpha_composite(_brillo(ojos, s * 0.012, 2.5)); base.alpha_composite(ojos)
    sitios = [(0.84, 0.56, 0.12, 30), (0.4, 0.55, 0.15, -26), (0.76, 0.78, 0.25, 14), (0.3, 0.8, 0.36, -12)]
    capas = [_muneco_cayendo(k, c, s, *pos, vp) for (k, c), pos in zip(munecos, sitios)]
    # los dos lejanos, detrás de la mano
    for c in capas[:2]: base.alpha_composite(c)
    _aura(base, s, (0.63, 0.47), 0.15, (1.0, 0.6, 0.3), 0.55)
    ms_, mc = _surf(s)
    _brazo(mc, s, (s * 0.55, s * 0.17), (s * 0.62, s * 0.33), s * 0.035, s * 0.1)
    _mano_desde_abajo(mc, s, s * 0.63, s * 0.43, s * 0.32)
    mano = _img(ms_)
    base.alpha_composite(_brillo(mano, s * 0.02, 0.4)); base.alpha_composite(mano)
    # los dos cercanos, delante
    for c in capas[2:]: base.alpha_composite(c)
    est = _estrellas(s, 24, 31, zona=(0.06, 0.94), color=(1.0, 0.85, 0.6))
    base.alpha_composite(_brillo(est, s * 0.01, 1.5)); base.alpha_composite(est)
    return recortar_icono(base)

def propuestas6():
    os.makedirs(OUT, exist_ok=True)
    big = brujo_abajo(); big.save(os.path.join(OUT, "icono_abajo_1024.png"))
    small = Image.open(os.path.join(OUT, "icono_brujo_pequeno_1024.png")).convert("RGBA")
    hoja = Image.new("RGBA", (980, 560), (30, 30, 36, 255))
    hoja.alpha_composite(big.resize((520, 520), Image.LANCZOS), (20, 20))
    hoja.alpha_composite(big.resize((256, 256), Image.LANCZOS), (580, 20))
    x = 570
    for size, img in ((64, big), (48, small), (32, small), (16, small)):
        hoja.alpha_composite(img.resize((size, size), Image.LANCZOS), (x, 330 + (64 - size))); x += size + 30
    hoja.save(os.path.join(OUT, "propuestas6.png"))
    print("ok6")

if "--ronda6" in sys.argv:
    propuestas6()


# --------------------------------------------------------------------------------------------
# Séptima ronda (Miquel y Joel: "algo misterioso, una mascota, sin complicarse"): el Brujo.
# Solo una capucha con dos ojos de brasa en la oscuridad (y, en la variante B, la sonrisa cosida).
# --------------------------------------------------------------------------------------------
def mascota(s=1024, sonrisa=False):
    base = _fondo_noche(s, (0.5, 0.55))
    _aura(base, s, (0.5, 0.6), 0.42, (0.62, 0.28, 1.0), 0.55)
    surf, ctx = _surf(s)
    cx = s * 0.5
    # capucha grande y simétrica
    ctx.move_to(cx - s * 0.34, s * 0.96)
    ctx.curve_to(cx - s * 0.36, s * 0.62, cx - s * 0.3, s * 0.32, cx - s * 0.12, s * 0.16)
    ctx.curve_to(cx - s * 0.06, s * 0.11, cx - s * 0.02, s * 0.08, cx, s * 0.05)
    ctx.curve_to(cx + s * 0.02, s * 0.08, cx + s * 0.06, s * 0.11, cx + s * 0.12, s * 0.16)
    ctx.curve_to(cx + s * 0.3, s * 0.32, cx + s * 0.36, s * 0.62, cx + s * 0.34, s * 0.96)
    ctx.close_path()
    g = cairo.LinearGradient(cx - s * 0.34, 0, cx + s * 0.34, 0)
    g.add_color_stop_rgb(0, 0.13, 0.06, 0.2); g.add_color_stop_rgb(0.42, 0.33, 0.17, 0.46); g.add_color_stop_rgb(1, 0.12, 0.06, 0.18)
    ctx.set_source(g); ctx.fill_preserve()
    ctx.set_source_rgb(0.04, 0.02, 0.07); ctx.set_line_width(s * 0.014); ctx.stroke()
    # hueco oscuro de la capucha
    def hueco():
        ctx.move_to(cx - s * 0.2, s * 0.78)
        ctx.curve_to(cx - s * 0.24, s * 0.5, cx - s * 0.14, s * 0.3, cx, s * 0.27)
        ctx.curve_to(cx + s * 0.14, s * 0.3, cx + s * 0.24, s * 0.5, cx + s * 0.2, s * 0.78)
        ctx.curve_to(cx + s * 0.1, s * 0.84, cx - s * 0.1, s * 0.84, cx - s * 0.2, s * 0.78); ctx.close_path()
    hueco()
    g = cairo.RadialGradient(cx, s * 0.5, s * 0.02, cx, s * 0.52, s * 0.3)
    g.add_color_stop_rgb(0, 0.07, 0.04, 0.1); g.add_color_stop_rgb(1, 0.015, 0.008, 0.025)
    ctx.set_source(g); ctx.fill()
    # costura de brasa alrededor del hueco
    ctx.save(); hueco(); ctx.set_source_rgba(1.0, 0.5, 0.2, 0.95); ctx.set_line_width(s * 0.012); ctx.set_dash([s * 0.03, s * 0.022]); ctx.stroke(); ctx.restore()
    capa = _img(surf)
    est = _estrellas(s, 16, 41, zona=(0.08, 0.92), color=(1.0, 0.85, 0.6))  # detrás de la capucha
    base.alpha_composite(_brillo(est, s * 0.01, 1.4)); base.alpha_composite(est)
    base.alpha_composite(capa)
    # ojos de brasa (y la sonrisa cosida, si toca)
    es, ec = _surf(s)
    for dx in (-0.075, 0.075):
        x, y = cx + s * dx, s * 0.5
        ec.save(); ec.translate(x, y); ec.rotate(-0.18 if dx < 0 else 0.18); ec.scale(1, 0.5)
        g = cairo.RadialGradient(0, 0, 0, 0, 0, s * 0.05)
        g.add_color_stop_rgb(0, 1.0, 0.97, 0.82); g.add_color_stop_rgb(0.45, 1.0, 0.6, 0.22); g.add_color_stop_rgba(1, 1.0, 0.42, 0.17, 0.0)
        ec.arc(0, 0, s * 0.05, 0, 2 * math.pi); ec.set_source(g); ec.fill(); ec.restore()
    if sonrisa:
        ec.set_source_rgba(1.0, 0.55, 0.22, 0.9); ec.set_line_width(s * 0.01); ec.set_line_cap(cairo.LINE_CAP_ROUND)
        ec.move_to(cx - s * 0.085, s * 0.62); ec.curve_to(cx - s * 0.03, s * 0.655, cx + s * 0.03, s * 0.655, cx + s * 0.085, s * 0.62); ec.stroke()
        for k in range(5):
            t = -0.06 + k * 0.03
            y = s * (0.635 + 0.012 * (1 - (t / 0.07) ** 2))
            ec.move_to(cx + s * t, y - s * 0.018); ec.line_to(cx + s * t, y + s * 0.018); ec.stroke()
    ojos = _img(es)
    base.alpha_composite(_brillo(ojos, s * 0.04, 2.4)); base.alpha_composite(_brillo(ojos, s * 0.012, 1.6)); base.alpha_composite(ojos)
    return recortar_icono(base)

def propuestas7():
    os.makedirs(OUT, exist_ok=True)
    W = 2 * 440 + 40; H = 540
    hoja = Image.new("RGBA", (W, H), (30, 30, 36, 255))
    for k, (nombre, sonrisa) in enumerate((("O", False), ("P", True))):
        big = mascota(sonrisa=sonrisa); big.save(os.path.join(OUT, f"icono_{nombre}_1024.png"))
        x0 = 20 + k * 440
        hoja.alpha_composite(big.resize((360, 360), Image.LANCZOS), (x0 + 40, 20))
        x = x0 + 50
        for size in (64, 48, 32, 16):
            hoja.alpha_composite(big.resize((size, size), Image.LANCZOS), (x, 420 + (64 - size))); x += size + 34
    hoja.save(os.path.join(OUT, "propuestas7.png"))
    print("ok7")

if "--ronda7" in sys.argv:
    propuestas7()
