"""Personajes v4 (fase 17): muñecos vudú de tela con tinta de cómic.

Mismo encuadre que heroes.py (r = radio de dibujo, centro del cuerpo en 0,0 y pies en y ≈ 0.98 r), pero:
- cabeza de saco atada al cuello con cordel, cuerpo relleno y extremidades de tela con costuras;
- tinta de grosor variable (más gruesa en el lado de la sombra) y sombra en bloque con tramado;
- luz de borde cálida, textura de arpillera, remiendos, botones y alfileres;
- cada clase con su silueta propia (sombrero, colmillos, gafas, capucha) y su arma.
Todo original: ni nombres, ni formas, ni logos de otros juegos.
"""
import cairo, math, random
from gfx import hexc, wa, shade
from chars import weave

INK = hexc('#140A12')
BONE = hexc('#E8DCC4')
TWINE = hexc('#9A7A4E')
LIGHT_DIR = (-0.55, -0.75)
NAMES = {'mago': 'EMBER', 'trol': 'TUSK', 'gnomo': 'SPROCKET', 'nigro': 'HEX'}
ROLES = {'mago': 'Mago de las brasas', 'trol': 'Trol del pantano', 'gnomo': 'Gnomo chatarrero', 'nigro': 'Nigromante'}


# ---------------------------------------------------------------- tinta y sombreado

PAINTED = True    # True: acabado pintado (degradados y brillos); False: tramado de cómic
STYLE = 'wow'     # 'wow' (pintado, botones), 'anime' o 'oscuro' (tela gastada, costuras y clavos)


def ink_fill(ctx, path, fill, r, ink=1.0, shadow=0.42, hatch=True, texture=True, rim=True, lit_shift=0.11, lit_scale=0.93):
    """Rellena una forma al estilo cómic: contorno de tinta (más grueso abajo a la derecha), sombra en bloque
    con tramado, luz de borde y textura de tela."""
    w = r * 0.065 * ink
    if STYLE == 'anime':
        w = r * 0.042 * ink
        path(); ctx.set_source_rgba(*INK); ctx.set_line_width(w * 2.0); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()
        path(); ctx.set_source_rgba(*shade(fill, -0.3)); ctx.fill()
        ctx.save(); path(); ctx.clip()
        x0, y0, x1, y1 = ctx.clip_extents(); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; size = max(x1 - x0, y1 - y0)
        ctx.save(); ctx.translate(cx + LIGHT_DIR[0] * size * 0.09, cy + LIGHT_DIR[1] * size * 0.09); ctx.scale(0.95, 0.95); ctx.translate(-cx, -cy); path(); ctx.restore()
        ctx.set_source_rgba(*fill); ctx.fill()
        if texture:
            ctx.set_source(weave(r)); ctx.paint_with_alpha(0.12)
        # Brillo duro en forma de media luna (típico del anime).
        ctx.save(); ctx.translate(cx + LIGHT_DIR[0] * size * 0.26, cy + LIGHT_DIR[1] * size * 0.3); ctx.rotate(-0.6); ctx.scale(1, 0.35)
        ctx.arc(0, 0, size * 0.13, 0, 2 * math.pi); ctx.restore(); ctx.set_source_rgba(1, 1, 1, 0.35); ctx.fill()
        ctx.restore()
        return
    # Tinta: un trazo desplazado hacia la sombra y otro centrado.
    ctx.save(); ctx.translate(w * 0.55, w * 0.75); path(); ctx.restore()
    ctx.set_source_rgba(*INK); ctx.set_line_width(w * 2.0); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()
    path(); ctx.set_line_width(w * 1.6); ctx.stroke()
    # Base en tono de sombra.
    dark = shade(fill, -shadow)
    path(); ctx.set_source_rgba(*dark); ctx.fill()
    ctx.save(); path(); ctx.clip()
    x0, y0, x1, y1 = ctx.clip_extents()
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    size = max(x1 - x0, y1 - y0)
    if hatch and not PAINTED:
        ctx.set_source_rgba(*wa(INK, 0.32)); ctx.set_line_width(r * 0.014)
        step = r * 0.07
        k = x0 - (y1 - y0)
        while k < x1 + (y1 - y0):
            ctx.move_to(k, y1); ctx.line_to(k + (y1 - y0), y0); k += step
        ctx.stroke()
    # Zona iluminada: la misma forma, algo menor y movida hacia la luz.
    ctx.save()
    ctx.translate(cx + LIGHT_DIR[0] * size * lit_shift, cy + LIGHT_DIR[1] * size * lit_shift)
    ctx.scale(lit_scale, lit_scale); ctx.translate(-cx, -cy)
    path(); ctx.restore()
    if PAINTED:
        g = cairo.RadialGradient(cx + LIGHT_DIR[0] * size * 0.3, cy + LIGHT_DIR[1] * size * 0.3, size * 0.05, cx, cy, size * 0.75)
        g.add_color_stop_rgba(0, *shade(fill, 0.2)); g.add_color_stop_rgba(0.55, *fill); g.add_color_stop_rgba(1, *shade(fill, -0.18))
        ctx.set_source(g); ctx.fill()
    else:
        ctx.set_source_rgba(*fill); ctx.fill()
    if texture:
        ctx.set_source(weave(r)); ctx.paint_with_alpha(0.4 if PAINTED else 0.55)
    if PAINTED:
        # Oclusión suave abajo (pintado) y brillo de tela arriba a la izquierda.
        g = cairo.LinearGradient(cx, y0, cx, y1)
        g.add_color_stop_rgba(0.6, 0, 0, 0, 0); g.add_color_stop_rgba(1, 0.05, 0.0, 0.08, 0.35)
        ctx.set_source(g); ctx.paint()
        ctx.save(); ctx.translate(cx + LIGHT_DIR[0] * size * 0.22, cy + LIGHT_DIR[1] * size * 0.25); ctx.scale(1, 0.6)
        g = cairo.RadialGradient(0, 0, 0, 0, 0, size * 0.22)
        g.add_color_stop_rgba(0, 1, 0.97, 0.9, 0.22); g.add_color_stop_rgba(1, 1, 0.97, 0.9, 0)
        ctx.set_source(g); ctx.arc(0, 0, size * 0.22, 0, 2 * math.pi); ctx.fill(); ctx.restore()
    if rim:
        g = cairo.LinearGradient(x0, y0, cx, cy)
        g.add_color_stop_rgba(0, 1.0, 0.86, 0.62, 0.55); g.add_color_stop_rgba(0.45, 1.0, 0.86, 0.62, 0.0)
        path(); ctx.set_source(g); ctx.set_line_width(w * 1.8); ctx.stroke()
    ctx.restore()


def stitches(ctx, pts, r, col=None, tick=0.05, width=0.02):
    """Costura: línea discontinua con puntadas cruzadas."""
    col = col or wa(INK, 0.85)
    ctx.set_source_rgba(*col); ctx.set_line_width(r * width); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(len(pts) - 1):
        (xa, ya), (xb, yb) = pts[i], pts[i + 1]
        dx, dy = xb - xa, yb - ya; L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * r * tick, dx / L * r * tick
        mx, my = (xa + xb) / 2, (ya + yb) / 2
        ctx.move_to(mx - nx, my - ny); ctx.line_to(mx + nx, my + ny)
    ctx.stroke()


def curve_pts(p0, p1, p2, n):
    out = []
    for i in range(n + 1):
        u = i / n
        out.append(((1 - u) ** 2 * p0[0] + 2 * (1 - u) * u * p1[0] + u * u * p2[0],
                    (1 - u) ** 2 * p0[1] + 2 * (1 - u) * u * p1[1] + u * u * p2[1]))
    return out


def button(ctx, x, y, rr, r, col, look=(0, 0), shine=True):
    ctx.arc(x, y, rr, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.arc(x, y, rr * 0.82, 0, 2 * math.pi)
    g = cairo.RadialGradient(x - rr * 0.3, y - rr * 0.35, rr * 0.1, x, y, rr)
    g.add_color_stop_rgba(0, *shade(col, 0.35)); g.add_color_stop_rgba(1, *shade(col, -0.35))
    ctx.set_source(g); ctx.fill()
    for (ox, oy) in ((-0.28, -0.28), (0.28, -0.28), (-0.28, 0.28), (0.28, 0.28)):
        ctx.arc(x + ox * rr + look[0] * rr * 0.15, y + oy * rr + look[1] * rr * 0.15, rr * 0.11, 0, 2 * math.pi)
        ctx.set_source_rgba(*INK); ctx.fill()
    ctx.move_to(x - rr * 0.28, y - rr * 0.28); ctx.line_to(x + rr * 0.28, y + rr * 0.28)
    ctx.move_to(x + rr * 0.28, y - rr * 0.28); ctx.line_to(x - rr * 0.28, y + rr * 0.28)
    ctx.set_source_rgba(*BONE); ctx.set_line_width(rr * 0.1); ctx.stroke()
    if shine:
        ctx.arc(x - rr * 0.38, y - rr * 0.42, rr * 0.16, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.75); ctx.fill()


def x_stitch_eye(ctx, x, y, rr, r):
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for (lw, c) in ((rr * 0.55, INK), (rr * 0.28, BONE)):
        ctx.move_to(x - rr, y - rr); ctx.line_to(x + rr, y + rr)
        ctx.move_to(x + rr, y - rr); ctx.line_to(x - rr, y + rr)
        ctx.set_source_rgba(*c); ctx.set_line_width(lw); ctx.stroke()


def glow(ctx, x, y, rad, col, a):
    g = cairo.RadialGradient(x, y, 0, x, y, rad)
    g.add_color_stop_rgba(0, *wa(col, a)); g.add_color_stop_rgba(0.4, *wa(col, a * 0.45)); g.add_color_stop_rgba(1, *wa(col, 0))
    ctx.set_source(g); ctx.arc(x, y, rad, 0, 2 * math.pi); ctx.fill()


def pin(ctx, x, y, ang, L, head, r):
    ex, ey = x + math.cos(ang) * L, y + math.sin(ang) * L
    ctx.move_to(x, y); ctx.line_to(ex, ey)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.05); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.stroke()
    ctx.move_to(x, y); ctx.line_to(ex, ey); ctx.set_source_rgba(*hexc('#C8CCD8')); ctx.set_line_width(r * 0.022); ctx.stroke()
    ctx.arc(ex, ey, r * 0.075, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.arc(ex, ey, r * 0.055, 0, 2 * math.pi); ctx.set_source_rgba(*head); ctx.fill()
    ctx.arc(ex - r * 0.02, ey - r * 0.02, r * 0.018, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.8); ctx.fill()


def P(ctx, pts):
    ctx.new_path(); ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.close_path()


def smooth_path(ctx, pts):
    """Curva cerrada suave por puntos (Catmull-Rom)."""
    ctx.new_path(); n = len(pts)
    ctx.move_to(*pts[0])
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        ctx.curve_to(*c1, *c2, *p2)
    ctx.close_path()


# ---------------------------------------------------------------- partes comunes

def sack_head(r, squash=1.0, wide=1.0, top=1.0):
    """Cabeza de saco: ancha arriba, fruncida en el cuello."""
    s = squash
    wide *= 1.06
    pts = [(0, -r * 1.28 * top / s), (r * 0.62 * wide, -r * 1.18 * top / s), (r * 0.86 * wide, -r * 0.82 / s),
           (r * 0.8 * wide, -r * 0.42), (r * 0.5, -r * 0.16), (r * 0.2, -r * 0.08), (-r * 0.2, -r * 0.08),
           (-r * 0.5, -r * 0.16), (-r * 0.8 * wide, -r * 0.42), (-r * 0.86 * wide, -r * 0.82 / s), (-r * 0.62 * wide, -r * 1.18 * top / s)]
    return pts


def body_pts(r, w=1.0):
    return [(0, -r * 0.12), (r * 0.46 * w, -r * 0.06), (r * 0.58 * w, r * 0.3), (r * 0.52 * w, r * 0.7), (0, r * 0.8),
            (-r * 0.52 * w, r * 0.7), (-r * 0.58 * w, r * 0.3), (-r * 0.46 * w, -r * 0.06)]


def limb(ctx, x0, y0, x1, y1, w0, w1):
    a = math.atan2(y1 - y0, x1 - x0); nx, ny = -math.sin(a), math.cos(a)
    ctx.new_path()
    ctx.move_to(x0 + nx * w0, y0 + ny * w0); ctx.line_to(x1 + nx * w1, y1 + ny * w1)
    ctx.arc(x1, y1, w1, a + math.pi / 2, a - math.pi / 2 + 2 * math.pi)
    ctx.line_to(x0 - nx * w0, y0 - ny * w0)
    ctx.arc(x0, y0, w0, a - math.pi / 2, a + math.pi / 2)
    ctx.close_path()


def neck_twine(ctx, r):
    for k in range(3):
        y = -r * 0.1 + k * r * 0.055
        ctx.new_path(); ctx.save(); ctx.translate(0, y); ctx.scale(1, 0.32)
        ctx.arc(0, 0, r * 0.3, 0, math.pi); ctx.restore()
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.075); ctx.stroke()
        ctx.new_path(); ctx.save(); ctx.translate(0, y); ctx.scale(1, 0.32)
        ctx.arc(0, 0, r * 0.3, 0, math.pi); ctx.restore()
        ctx.set_source_rgba(*TWINE); ctx.set_line_width(r * 0.04); ctx.stroke()
    # Lazo con cabos sueltos.
    for s in (-1, 1):
        ctx.move_to(r * 0.05, r * 0.0); ctx.curve_to(r * 0.05 + s * r * 0.12, r * 0.1, r * 0.1 + s * r * 0.18, r * 0.16, r * 0.08 + s * r * 0.22, r * 0.24)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke()
        ctx.move_to(r * 0.05, r * 0.0); ctx.curve_to(r * 0.05 + s * r * 0.12, r * 0.1, r * 0.1 + s * r * 0.18, r * 0.16, r * 0.08 + s * r * 0.22, r * 0.24)
        ctx.set_source_rgba(*TWINE); ctx.set_line_width(r * 0.03); ctx.stroke()


def patch(ctx, x, y, w, h, ang, col, r, pattern='cuadros'):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    def path():
        ctx.new_path(); ctx.rectangle(-w / 2, -h / 2, w, h)
    ink_fill(ctx, path, col, r * 0.5, ink=0.9, hatch=False, rim=False, lit_shift=0.06)
    ctx.save(); path(); ctx.clip()
    if pattern == 'cuadros':
        ctx.set_source_rgba(*wa(INK, 0.35)); ctx.set_line_width(r * 0.02)
        for k in range(-3, 4):
            ctx.move_to(-w, k * h / 5); ctx.line_to(w, k * h / 5); ctx.move_to(k * w / 5, -h); ctx.line_to(k * w / 5, h)
        ctx.stroke()
    else:
        for k in range(6):
            ctx.arc(-w / 2 + (k % 3 + 0.5) * w / 3, -h / 2 + (k // 3 + 0.5) * h / 2, r * 0.02, 0, 2 * math.pi)
            ctx.set_source_rgba(*wa(BONE, 0.8)); ctx.fill()
    ctx.restore()
    ctx.set_dash([r * 0.035, r * 0.025]); ctx.rectangle(-w / 2 + r * 0.025, -h / 2 + r * 0.025, w - r * 0.05, h - r * 0.05)
    ctx.set_source_rgba(*BONE); ctx.set_line_width(r * 0.018); ctx.stroke(); ctx.set_dash([])
    ctx.restore()



def metal_fill(ctx, path, base, r, ink=0.9):
    """Metal pintado: bandas de brillo fuertes, como en las armaduras de los juegos de fantasía."""
    w = r * 0.06 * ink
    path(); ctx.set_source_rgba(*INK); ctx.set_line_width(w * 2); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()
    ctx.save(); path(); ctx.clip()
    x0, y0, x1, y1 = ctx.clip_extents()
    g = cairo.LinearGradient(x0, y0, x1 * 0.3 + x0 * 0.7, y1)
    g.add_color_stop_rgba(0, *shade(base, 0.55)); g.add_color_stop_rgba(0.28, *shade(base, 0.1)); g.add_color_stop_rgba(0.42, *shade(base, 0.45))
    g.add_color_stop_rgba(0.6, *shade(base, -0.2)); g.add_color_stop_rgba(1, *shade(base, -0.45))
    ctx.set_source(g); ctx.paint(); ctx.restore()


def gem(ctx, x, y, rr, col, r):
    P(ctx, [(x, y - rr), (x + rr * 0.85, y), (x, y + rr), (x - rr * 0.85, y)])
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.045); ctx.stroke_preserve()
    g = cairo.LinearGradient(x - rr, y - rr, x + rr, y + rr)
    g.add_color_stop_rgba(0, *shade(col, 0.6)); g.add_color_stop_rgba(0.5, *col); g.add_color_stop_rgba(1, *shade(col, -0.4))
    ctx.set_source(g); ctx.fill()
    P(ctx, [(x - rr * 0.15, y - rr * 0.7), (x + rr * 0.25, y - rr * 0.2), (x - rr * 0.35, y - rr * 0.1)])
    ctx.set_source_rgba(1, 1, 1, 0.85); ctx.fill()
    glow(ctx, x, y, rr * 2.2, col, 0.35)


SHOULDER = {'mago': ('#4A2A6A', '#C8963A'), 'trol': ('#D8CCB0', '#6A4A2E'), 'gnomo': ('#B8863A', '#5A5E6A'), 'nigro': ('#D8D0BC', '#2C2438')}


def shoulders(ctx, kind, r, t):
    """Hombreras grandes: dan la silueta de héroe de fantasía."""
    main, trim = (hexc(c) for c in SHOULDER[kind])
    for s in (-1, 1):
        cx, cy = s * r * 0.62, -r * 0.06
        if kind == 'trol':      # cráneo de bestia como hombrera
            def pad(cx=cx, cy=cy, s=s):
                ctx.new_path(); ctx.save(); ctx.translate(cx, cy); ctx.scale(1.0, 0.75); ctx.arc(0, 0, r * 0.26, 0, 2 * math.pi); ctx.restore()
            ink_fill(ctx, pad, main, r * 0.5, texture=False)
            for k in (-1, 1):
                ctx.arc(cx + k * r * 0.08, cy - r * 0.02, r * 0.05, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
            P(ctx, [(cx + s * r * 0.18, cy - r * 0.12), (cx + s * r * 0.42, cy - r * 0.36), (cx + s * r * 0.26, cy - r * 0.04)])
            ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.04); ctx.stroke_preserve(); ctx.set_source_rgba(*BONE); ctx.fill()
        elif kind == 'nigro':   # hombreras de hueso con púas
            for k in range(3):
                px = cx + s * (k * r * 0.1 - r * 0.05)
                P(ctx, [(px - r * 0.06, cy + r * 0.04), (px + s * r * 0.06, cy - r * 0.3 + k * r * 0.06), (px + r * 0.06, cy + r * 0.04)])
                ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.045); ctx.stroke_preserve(); ctx.set_source_rgba(*BONE); ctx.fill()
            def pad(cx=cx, cy=cy):
                ctx.new_path(); ctx.save(); ctx.translate(cx, cy); ctx.scale(1.0, 0.62); ctx.arc(0, 0, r * 0.24, 0, 2 * math.pi); ctx.restore()
            ink_fill(ctx, pad, trim, r * 0.5)
        else:
            def pad(cx=cx, cy=cy):
                ctx.new_path(); ctx.save(); ctx.translate(cx, cy); ctx.scale(1.0, 0.68); ctx.arc(0, 0, r * 0.27, math.pi, 2 * math.pi)
                ctx.arc(0, -r * 0.02, r * 0.27, 0, math.pi * 0.0001); ctx.restore(); ctx.close_path()
            if kind == 'gnomo':
                metal_fill(ctx, pad, main, r)
                for k in range(6):        # engranaje
                    a = math.pi + k * math.pi / 5
                    ctx.arc(cx + math.cos(a) * r * 0.27, cy + math.sin(a) * r * 0.18, r * 0.04, 0, 2 * math.pi)
                    ctx.set_source_rgba(*INK); ctx.fill()
                ctx.arc(cx, cy - r * 0.06, r * 0.06, 0, 2 * math.pi); ctx.set_source_rgba(*shade(trim, 0.2)); ctx.fill()
            else:
                ink_fill(ctx, pad, main, r * 0.5)
                ctx.new_path(); ctx.save(); ctx.translate(cx, cy); ctx.scale(1.0, 0.68); ctx.arc(0, 0, r * 0.27, math.pi, 2 * math.pi); ctx.restore()
                ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.09); ctx.stroke()
                ctx.new_path(); ctx.save(); ctx.translate(cx, cy); ctx.scale(1.0, 0.68); ctx.arc(0, 0, r * 0.27, math.pi, 2 * math.pi); ctx.restore()
                ctx.set_source_rgba(*trim); ctx.set_line_width(r * 0.05); ctx.stroke()
                gem(ctx, cx, cy - r * 0.08, r * 0.065, hexc('#FF6A2B'), r)


def belt(ctx, kind, r):
    col = {'mago': '#3A2214', 'trol': '#4A3420', 'gnomo': '#3A2A1A', 'nigro': '#1A1420'}[kind]
    def band():
        ctx.new_path(); ctx.move_to(-r * 0.56, r * 0.4); ctx.curve_to(-r * 0.2, r * 0.48, r * 0.2, r * 0.48, r * 0.56, r * 0.4)
        ctx.line_to(r * 0.56, r * 0.52); ctx.curve_to(r * 0.2, r * 0.6, -r * 0.2, r * 0.6, -r * 0.56, r * 0.52); ctx.close_path()
    ink_fill(ctx, band, hexc(col), r * 0.6, ink=0.8, texture=False)
    if kind == 'nigro':     # hebilla de calavera
        ctx.arc(0, r * 0.5, r * 0.09, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
        ctx.arc(0, r * 0.49, r * 0.07, 0, 2 * math.pi); ctx.set_source_rgba(*BONE); ctx.fill()
        for k in (-1, 1):
            ctx.arc(k * r * 0.03, r * 0.48, r * 0.018, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    else:
        def buckle():
            ctx.new_path(); ctx.rectangle(-r * 0.1, r * 0.41, r * 0.2, r * 0.17)
        metal_fill(ctx, buckle, hexc('#C8963A') if kind != 'gnomo' else hexc('#9AA0AE'), r * 0.6)
        ctx.rectangle(-r * 0.05, r * 0.45, r * 0.1, r * 0.09); ctx.set_source_rgba(*shade(hexc(col), -0.3)); ctx.fill()
    # Bolsa colgando a un lado.
    def pouch():
        ctx.new_path(); ctx.save(); ctx.translate(r * 0.36, r * 0.62); ctx.rotate(0.15)
        ctx.move_to(-r * 0.1, -r * 0.06); ctx.line_to(r * 0.1, -r * 0.06); ctx.curve_to(r * 0.13, r * 0.12, -r * 0.13, r * 0.12, -r * 0.1, -r * 0.06)
        ctx.restore(); ctx.close_path()
    ink_fill(ctx, pouch, hexc('#6A4A2E'), r * 0.3, ink=0.8)


def war_paint(ctx, r):
    for k in range(3):
        y = -r * 0.98 + k * r * 0.07
        ctx.move_to(-r * 0.5, y); ctx.line_to(-r * 0.15, y + r * 0.03)
    ctx.set_source_rgba(*wa(hexc('#E8DCC4'), 0.75)); ctx.set_line_width(r * 0.035); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.stroke()


def embers(ctx, r, t, col='#FF8A3A', n=5, x=0.0, y=-1.0, spread=0.6, rise=0.9, size=0.04):
    rnd = random.Random(7)
    for k in range(n):
        u = (t * 0.8 + k / n) % 1.0
        px = x * r + (rnd.uniform(-1, 1) * spread * r) + math.sin(u * 6 + k) * r * 0.06
        py = y * r - u * rise * r
        glow(ctx, px, py, r * size * 3, hexc(col), 0.5 * (1 - u))
        ctx.arc(px, py, r * size * (1 - u * 0.6), 0, 2 * math.pi); ctx.set_source_rgba(*wa(hexc('#FFE2B0'), 1 - u)); ctx.fill()


# ---------------------------------------------------------------- clases

def draw_back(ctx, kind, r, t, col):
    if kind == 'mago':      # bastón retorcido con una brasa viva en la punta
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for (lw, c) in ((r * 0.16, INK), (r * 0.085, hexc('#5A3A22'))):
            ctx.move_to(r * 0.78, r * 0.95); ctx.curve_to(r * 0.95, r * 0.3, r * 0.82, -r * 0.3, r * 1.02, -r * 0.78)
            ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
        fl = 0.85 + 0.15 * math.sin(t * 13)
        glow(ctx, r * 1.03, -r * 0.95, r * 0.7, hexc('#FF6A20'), 0.75 * fl)
        P(ctx, [(r * 1.03, -r * 1.28), (r * 1.17, -r * 0.98), (r * 1.03, -r * 0.82), (r * 0.89, -r * 0.98)])
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc('#FFB347')); ctx.fill()
        P(ctx, [(r * 1.03, -r * 1.16), (r * 1.09, -r * 0.98), (r * 1.03, -r * 0.9), (r * 0.97, -r * 0.98)])
        ctx.set_source_rgba(1, 0.95, 0.8, 1); ctx.fill()
    elif kind == 'trol':    # garrote con clavos
        ctx.save(); ctx.translate(r * 0.86, r * 0.2); ctx.rotate(0.35)
        def club():
            ctx.new_path(); ctx.move_to(-r * 0.07, r * 0.75); ctx.line_to(-r * 0.12, -r * 0.4)
            ctx.curve_to(-r * 0.22, -r * 0.9, r * 0.22, -r * 0.9, r * 0.12, -r * 0.4); ctx.line_to(r * 0.07, r * 0.75); ctx.close_path()
        ink_fill(ctx, club, hexc('#6A4A2E'), r * 0.8, hatch=True)
        for (sx, sy) in ((-0.13, -0.55), (0.13, -0.5), (-0.1, -0.25), (0.11, -0.2)):
            P(ctx, [(sx * r, sy * r - r * 0.04), (sx * r + math.copysign(r * 0.12, sx), sy * r), (sx * r, sy * r + r * 0.04)])
            ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.03); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc('#B8BCC8')); ctx.fill()
        ctx.restore()
    elif kind == 'gnomo':   # llave inglesa enorme a la espalda
        ctx.save(); ctx.translate(-r * 0.8, -r * 0.1); ctx.rotate(-0.45)
        def wrench():
            ctx.new_path(); ctx.rectangle(-r * 0.07, -r * 0.5, r * 0.14, r * 1.1)
            ctx.arc(0, -r * 0.62, r * 0.22, 0, 2 * math.pi)
        ink_fill(ctx, wrench, hexc('#8A8C98'), r * 0.7, hatch=False)
        ctx.rectangle(-r * 0.06, -r * 0.9, r * 0.12, r * 0.24); ctx.set_source_rgba(*INK); ctx.fill()
        ctx.restore()
    elif kind == 'nigro':   # farol con un alma azul dentro
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for (lw, c) in ((r * 0.14, INK), (r * 0.07, hexc('#3A3446'))):
            ctx.move_to(r * 0.8, r * 0.95); ctx.line_to(r * 0.92, -r * 0.7); ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
        glow(ctx, r * 1.05, -r * 0.6, r * 0.6, hexc('#6AE8FF'), 0.6)
        def lamp():
            ctx.new_path(); ctx.rectangle(r * 0.9, -r * 0.78, r * 0.3, r * 0.36)
        ink_fill(ctx, lamp, hexc('#3A3446'), r * 0.5, hatch=False, texture=False)
        ctx.rectangle(r * 0.95, -r * 0.72, r * 0.2, r * 0.24); ctx.set_source_rgba(*hexc('#9AF4FF')); ctx.fill()
        ctx.arc(r * 1.05, -r * 0.6, r * 0.06, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.95); ctx.fill()


def draw_outfit(ctx, kind, r, col):
    body = lambda: smooth_path(ctx, body_pts(r))
    if kind == 'mago':
        ink_fill(ctx, body, hexc('#6A1E2A'), r * 0.8)
        ctx.save(); body(); ctx.clip()
        ctx.rectangle(-r, r * 0.38, 2 * r, r * 0.1); ctx.set_source_rgba(*hexc('#2A1208')); ctx.fill()
        ctx.rectangle(-r * 0.08, r * 0.36, r * 0.16, r * 0.14); ctx.set_source_rgba(*hexc('#E07A2A')); ctx.fill()
        for k in range(5):     # bajo de la túnica con llamas cosidas
            x = -r * 0.5 + k * r * 0.25
            P(ctx, [(x - r * 0.1, r * 0.82), (x, r * 0.58), (x + r * 0.1, r * 0.82)])
            ctx.set_source_rgba(*hexc('#E0602A')); ctx.fill()
        ctx.restore()
    elif kind == 'trol':
        ink_fill(ctx, body, col, r * 0.8)
        def vest():
            ctx.new_path(); ctx.move_to(-r * 0.5, -r * 0.04); ctx.line_to(-r * 0.12, r * 0.05); ctx.line_to(-r * 0.22, r * 0.76)
            ctx.line_to(-r * 0.52, r * 0.68); ctx.close_path()
            ctx.move_to(r * 0.5, -r * 0.04); ctx.line_to(r * 0.12, r * 0.05); ctx.line_to(r * 0.22, r * 0.76)
            ctx.line_to(r * 0.52, r * 0.68); ctx.close_path()
        ink_fill(ctx, vest, hexc('#5A3E26'), r * 0.6, ink=0.8)
        ctx.new_path(); ctx.move_to(-r * 0.56, r * 0.42); ctx.line_to(r * 0.56, r * 0.48)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.1); ctx.stroke()
        ctx.move_to(-r * 0.56, r * 0.42); ctx.line_to(r * 0.56, r * 0.48); ctx.set_source_rgba(*TWINE); ctx.set_line_width(r * 0.05); ctx.stroke()
    elif kind == 'gnomo':
        ink_fill(ctx, body, col, r * 0.8)
        def apron():
            ctx.new_path(); ctx.move_to(-r * 0.32, r * 0.02); ctx.line_to(r * 0.32, r * 0.02); ctx.line_to(r * 0.4, r * 0.76)
            ctx.line_to(-r * 0.4, r * 0.76); ctx.close_path()
        ink_fill(ctx, apron, hexc('#7A5A36'), r * 0.6, ink=0.8)
        ctx.rectangle(-r * 0.2, r * 0.36, r * 0.4, r * 0.2); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.03); ctx.stroke()
        for (gx, gy) in ((-0.1, 0.3), (0.12, 0.28)):     # destornillador y lápiz en el bolsillo
            ctx.move_to(gx * r, gy * r + r * 0.1); ctx.line_to(gx * r, gy * r - r * 0.06)
            ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke()
            ctx.move_to(gx * r, gy * r + r * 0.1); ctx.line_to(gx * r, gy * r - r * 0.06)
            ctx.set_source_rgba(*(hexc('#D8B040') if gx < 0 else hexc('#C83A3A'))); ctx.set_line_width(r * 0.03); ctx.stroke()
    elif kind == 'nigro':
        ink_fill(ctx, body, hexc('#2C2438'), r * 0.8)
        ctx.save(); body(); ctx.clip()
        for k in range(4):     # costillas cosidas en hilo de hueso
            y = r * 0.1 + k * r * 0.13
            ctx.move_to(-r * 0.3, y); ctx.curve_to(-r * 0.1, y - r * 0.06, r * 0.1, y - r * 0.06, r * 0.3, y)
        ctx.set_source_rgba(*wa(BONE, 0.85)); ctx.set_line_width(r * 0.035); ctx.stroke()
        ctx.move_to(0, r * 0.02); ctx.line_to(0, r * 0.62); ctx.stroke()
        ctx.restore()
        for k in range(5):     # bajo deshilachado
            x = -r * 0.45 + k * r * 0.22
            P(ctx, [(x - r * 0.08, r * 0.7), (x + r * 0.02, r * 0.9), (x + r * 0.1, r * 0.7)])
            ctx.set_source_rgba(*INK); ctx.fill()


def draw_head_extras(ctx, kind, r, t, col, look):
    if kind == 'mago':      # sombrero de fieltro caído, con remiendos y una costura de brasa
        def hat():
            ctx.new_path(); ctx.move_to(-r * 0.95, -r * 0.98); ctx.curve_to(-r * 0.5, -r * 1.12, r * 0.5, -r * 1.12, r * 0.95, -r * 0.98)
            ctx.curve_to(r * 0.6, -r * 1.2, r * 0.45, -r * 1.3, r * 0.4, -r * 1.45)
            ctx.curve_to(r * 0.3, -r * 1.8, r * 0.2, -r * 2.0, r * 0.62, -r * 2.15)
            ctx.curve_to(r * 0.05, -r * 2.15, -r * 0.25, -r * 1.7, -r * 0.4, -r * 1.25)
            ctx.curve_to(-r * 0.55, -r * 1.2, -r * 0.8, -r * 1.12, -r * 0.95, -r * 0.98); ctx.close_path()
        ink_fill(ctx, hat, hexc('#3A2A5A'), r * 1.1)
        ctx.new_path(); ctx.move_to(-r * 0.6, -r * 1.12); ctx.curve_to(-r * 0.2, -r * 1.22, r * 0.2, -r * 1.22, r * 0.55, -r * 1.12)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.12); ctx.stroke()
        ctx.move_to(-r * 0.6, -r * 1.12); ctx.curve_to(-r * 0.2, -r * 1.22, r * 0.2, -r * 1.22, r * 0.55, -r * 1.12)
        ctx.set_source_rgba(*hexc('#C8501E')); ctx.set_line_width(r * 0.07); ctx.stroke()
        patch(ctx, -r * 0.12, -r * 1.55, r * 0.22, r * 0.2, 0.3, hexc('#4E6A3A'), r)
        stitches(ctx, curve_pts((r * 0.1, -r * 1.4), (r * 0.35, -r * 1.7), (r * 0.5, -r * 2.05), 6), r, col=wa(hexc('#FFB060'), 0.9))
    elif kind == 'trol':    # colmillos de hueso y rastas de musgo
        for s in (-1, 1):
            def tusk(s=s):
                ctx.new_path(); ctx.move_to(s * r * 0.3, -r * 0.3); ctx.curve_to(s * r * 0.36, -r * 0.4, s * r * 0.44, -r * 0.46, s * r * 0.46, -r * 0.56)
                ctx.curve_to(s * r * 0.36, -r * 0.48, s * r * 0.24, -r * 0.42, s * r * 0.2, -r * 0.32); ctx.close_path()
            ink_fill(ctx, tusk, BONE, r * 0.4, hatch=False, texture=False)
        for k in range(5):
            x = -r * 0.5 + k * r * 0.25
            def dread(x=x, k=k):
                ctx.new_path(); ctx.move_to(x - r * 0.07, -r * 1.2); ctx.curve_to(x - r * 0.15, -r * 1.45, x + r * 0.05, -r * 1.55, x + r * 0.02 * (k - 2), -r * 1.62)
                ctx.curve_to(x + r * 0.1, -r * 1.5, x + r * 0.08, -r * 1.35, x + r * 0.08, -r * 1.2); ctx.close_path()
            ink_fill(ctx, dread, hexc('#3E5A2A'), r * 0.4, hatch=False)
    elif kind == 'gnomo':   # gorro de aviador con gafas de latón
        def cap():
            ctx.new_path(); ctx.move_to(-r * 0.88, -r * 0.7); ctx.curve_to(-r * 0.9, -r * 1.45, r * 0.9, -r * 1.45, r * 0.88, -r * 0.7)
            ctx.line_to(r * 0.7, -r * 0.82); ctx.curve_to(r * 0.5, -r * 1.12, -r * 0.5, -r * 1.12, -r * 0.7, -r * 0.82); ctx.close_path()
        ink_fill(ctx, cap, hexc('#6A4A30'), r * 1.0)
        stitches(ctx, curve_pts((0, -r * 1.33), (r * 0.05, -r * 1.1), (0, -r * 0.95), 4), r)
        for s in (-1, 1):
            def lens(s=s):
                ctx.new_path(); ctx.arc(s * r * 0.3, -r * 1.12, r * 0.22, 0, 2 * math.pi)
            ink_fill(ctx, lens, hexc('#C8963A'), r * 0.45, hatch=False, texture=False)
            ctx.arc(s * r * 0.3, -r * 1.12, r * 0.14, 0, 2 * math.pi)
            g = cairo.RadialGradient(s * r * 0.3 - r * 0.05, -r * 1.17, r * 0.02, s * r * 0.3, -r * 1.12, r * 0.15)
            g.add_color_stop_rgba(0, *hexc('#CFF8FF')); g.add_color_stop_rgba(1, *hexc('#3A8AA0'))
            ctx.set_source(g); ctx.fill()
            ctx.arc(s * r * 0.3 - r * 0.06, -r * 1.18, r * 0.04, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.85); ctx.fill()
    elif kind == 'nigro':   # capucha raída por encima de la cabeza
        def hood():
            ctx.new_path(); ctx.move_to(-r * 1.0, -r * 0.2); ctx.curve_to(-r * 1.1, -r * 1.2, -r * 0.4, -r * 1.65, r * 0.15, -r * 1.55)
            ctx.curve_to(r * 0.8, -r * 1.45, r * 1.1, -r * 1.0, r * 1.0, -r * 0.2)
            ctx.curve_to(r * 0.85, -r * 0.5, r * 0.7, -r * 1.0, 0, -r * 1.12)
            ctx.curve_to(-r * 0.7, -r * 1.0, -r * 0.85, -r * 0.5, -r * 1.0, -r * 0.2); ctx.close_path()
        ink_fill(ctx, hood, hexc('#2C2438'), r * 1.0)


def draw_face(ctx, kind, r, t, col, look, blink):
    ey = -r * 0.66
    if kind == 'nigro':
        # Cara de hueso cosida, con cuencas que brillan.
        for s in (-1, 1):
            glow(ctx, s * r * 0.3, ey, r * 0.3, hexc('#6AE8FF'), 0.55)
            ctx.arc(s * r * 0.3, ey, r * 0.14, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
            ctx.arc(s * r * 0.3 + look[0] * r * 0.03, ey, r * 0.06, 0, 2 * math.pi); ctx.set_source_rgba(*hexc('#BFF8FF')); ctx.fill()
    elif kind == 'gnomo':
        button(ctx, -r * 0.3, ey, r * 0.17, r, hexc('#2A2A3A'), look)
        button(ctx, r * 0.3, ey, r * 0.17, r, hexc('#2A2A3A'), look)
    else:
        button(ctx, -r * 0.32, ey, r * 0.19, r, hexc('#1E1430') if kind == 'mago' else hexc('#3A2A14'), look)
        if blink:
            ctx.move_to(r * 0.18, ey); ctx.line_to(r * 0.46, ey); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke()
        else:
            x_stitch_eye(ctx, r * 0.32, ey, r * 0.12, r)
    if STYLE == 'oscuro':
        sewn_mouth(ctx, kind, r)
        return
    # Boca cosida en zigzag.
    my = -r * 0.36 if kind != 'trol' else -r * 0.34
    pts = [(-r * 0.24 + i * r * 0.08, my + (r * 0.035 if i % 2 else -r * 0.035)) for i in range(7)]
    ctx.new_path(); ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.stroke()
    ctx.new_path(); ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.set_source_rgba(*(BONE if kind != 'nigro' else hexc('#3A3446'))); ctx.set_line_width(r * 0.025); ctx.stroke()



EYE_COL = {'mago': '#FF9A2A', 'trol': '#7AE04A', 'gnomo': '#3ACFFF', 'nigro': '#B06AFF'}


def anime_eye(ctx, x, y, r, kind, look, side, blink=False):
    rx, ry = r * 0.17, r * 0.22
    if blink:
        ctx.move_to(x - rx, y); ctx.curve_to(x - rx * 0.4, y + ry * 0.4, x + rx * 0.4, y + ry * 0.4, x + rx, y)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke(); return
    ctx.save(); ctx.translate(x, y); ctx.scale(1, ry / rx); ctx.arc(0, 0, rx, 0, 2 * math.pi); ctx.restore()
    ctx.set_source_rgba(1, 1, 1, 1); ctx.fill_preserve(); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.035); ctx.stroke()
    ix, iy = x + look[0] * rx * 0.25, y + look[1] * ry * 0.15 + ry * 0.08
    col = hexc(EYE_COL[kind])
    ctx.save(); ctx.translate(ix, iy); ctx.scale(1, 1.25)
    g = cairo.LinearGradient(0, -rx * 0.75, 0, rx * 0.75)
    g.add_color_stop_rgba(0, *shade(col, -0.55)); g.add_color_stop_rgba(0.6, *col); g.add_color_stop_rgba(1, *shade(col, 0.45))
    ctx.arc(0, 0, rx * 0.72, 0, 2 * math.pi); ctx.set_source(g); ctx.fill()
    ctx.arc(0, 0, rx * 0.32, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.restore()
    ctx.arc(ix - rx * 0.28, iy - ry * 0.3, rx * 0.24, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.95); ctx.fill()
    ctx.arc(ix + rx * 0.25, iy + ry * 0.25, rx * 0.11, 0, 2 * math.pi); ctx.fill()
    # Párpado superior grueso y una pestaña hacia fuera.
    ctx.new_path(); ctx.save(); ctx.translate(x, y); ctx.scale(1, ry / rx); ctx.arc(0, 0, rx * 1.02, math.pi * 1.08, math.pi * 1.92); ctx.restore()
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.075); ctx.stroke()
    ctx.move_to(x + side * rx * 0.95, y - ry * 0.6); ctx.line_to(x + side * rx * 1.35, y - ry * 0.9)
    ctx.set_line_width(r * 0.045); ctx.stroke()
    if kind in ('nigro', 'mago'):
        glow(ctx, ix, iy, rx * 1.4, col, 0.3)


def anime_face(ctx, kind, r, t, look, blink):
    ey = -r * 0.62
    for s in (-1, 1):
        anime_eye(ctx, s * r * 0.3, ey, r, kind, look, s, blink)
    # Cejas con carácter.
    brow = {'mago': 0.18, 'trol': 0.35, 'gnomo': -0.1, 'nigro': 0.28}[kind]
    for s in (-1, 1):
        ctx.move_to(s * r * 0.44, ey - r * 0.3 - brow * r * 0.08); ctx.line_to(s * r * 0.16, ey - r * 0.27 + brow * r * 0.08)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.stroke()
    # Coloretes rayados.
    for s in (-1, 1):
        ctx.save(); ctx.translate(s * r * 0.5, -r * 0.4); ctx.scale(1, 0.5); ctx.arc(0, 0, r * 0.1, 0, 2 * math.pi); ctx.restore()
        ctx.set_source_rgba(1, 0.45, 0.55, 0.45); ctx.fill()
        for k in range(3):
            ctx.move_to(s * r * 0.5 - r * 0.06 + k * r * 0.05, -r * 0.43); ctx.line_to(s * r * 0.5 - r * 0.08 + k * r * 0.05, -r * 0.37)
        ctx.set_source_rgba(0.85, 0.25, 0.35, 0.7); ctx.set_line_width(r * 0.015); ctx.stroke()
    # Boca pequeña: sonrisa de lado con un colmillo.
    ctx.move_to(-r * 0.1, -r * 0.33); ctx.curve_to(-r * 0.04, -r * 0.27, r * 0.06, -r * 0.27, r * 0.12, -r * 0.35)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.045); ctx.stroke()
    P(ctx, [(r * 0.02, -r * 0.3), (r * 0.06, -r * 0.3), (r * 0.04, -r * 0.25)]); ctx.set_source_rgba(1, 1, 1, 1); ctx.fill()



# ---------------------------------------------------------------- estilo oscuro: detalles extra y acabado de tela gastada

DARK_COLORS = [hexc('#8A2E2A'), hexc('#2E4A72'), hexc('#4E6A2E'), hexc('#B4A88E')]   # sangre seca, tinta, musgo, ceniza


def dark_details(ctx, kind, r, t):
    rnd = random.Random({'mago': 1, 'trol': 2, 'gnomo': 3, 'nigro': 4}[kind])
    # Cicatriz cosida en cruz que atraviesa la cabeza.
    pts = curve_pts((-r * 0.75, -r * 1.0), (-r * 0.35, -r * 0.82), (-r * 0.05, -r * 1.12), 7)
    ctx.new_path(); ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.set_source_rgba(*wa(INK, 0.6)); ctx.set_line_width(r * 0.03); ctx.stroke()
    for (x, y) in pts[1:-1]:
        for (dx, dy) in ((1, 1), (1, -1)):
            ctx.move_to(x - dx * r * 0.04, y - dy * r * 0.04); ctx.line_to(x + dx * r * 0.04, y + dy * r * 0.04)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.035); ctx.stroke()
    for (x, y) in pts[1:-1]:
        for (dx, dy) in ((1, 1), (1, -1)):
            ctx.move_to(x - dx * r * 0.035, y - dy * r * 0.035); ctx.line_to(x + dx * r * 0.035, y + dy * r * 0.035)
    ctx.set_source_rgba(*hexc('#C8B898')); ctx.set_line_width(r * 0.015); ctx.stroke()
    # Hilos sueltos que cuelgan.
    for k in range(3):
        x = rnd.uniform(-0.5, 0.5) * r; y = rnd.uniform(-0.3, -0.15) * r
        ctx.move_to(x, y); ctx.curve_to(x + r * 0.05, y + r * 0.08, x - r * 0.04, y + r * 0.14, x + r * 0.02, y + r * 0.2)
        ctx.set_source_rgba(*wa(hexc('#C8B898'), 0.8)); ctx.set_line_width(r * 0.012); ctx.stroke()
    # Mancha de óxido bajo un clavo y el clavo torcido.
    nx, ny = -r * 0.62, -r * 1.02
    glow(ctx, nx + r * 0.02, ny + r * 0.05, r * 0.14, hexc('#6A2A12'), 0.6)
    ctx.move_to(nx, ny); ctx.line_to(nx - r * 0.18, ny - r * 0.3); ctx.line_to(nx - r * 0.24, ny - r * 0.33)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.stroke()
    ctx.move_to(nx, ny); ctx.line_to(nx - r * 0.18, ny - r * 0.3); ctx.line_to(nx - r * 0.24, ny - r * 0.33)
    ctx.set_source_rgba(*hexc('#7A5A4A')); ctx.set_line_width(r * 0.03); ctx.stroke()
    ctx.save(); ctx.translate(nx - r * 0.24, ny - r * 0.33); ctx.rotate(-0.4); ctx.scale(1, 0.45)
    ctx.arc(0, 0, r * 0.07, 0, 2 * math.pi); ctx.restore()
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.03); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc('#5A4A44')); ctx.fill()


def sewn_mouth(ctx, kind, r):
    """Boca cosida: una raja con puntadas verticales."""
    my = -r * 0.36
    ctx.move_to(-r * 0.26, my); ctx.curve_to(-r * 0.1, my + r * 0.05, r * 0.1, my + r * 0.05, r * 0.26, my - r * 0.01)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.05); ctx.stroke()
    for k in range(6):
        x = -r * 0.21 + k * r * 0.085; y = my + r * 0.03 * math.sin((k + 0.5) / 6 * math.pi)
        ctx.move_to(x, y - r * 0.07); ctx.line_to(x + r * 0.01, y + r * 0.07)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.04); ctx.stroke()
    for k in range(6):
        x = -r * 0.21 + k * r * 0.085; y = my + r * 0.03 * math.sin((k + 0.5) / 6 * math.pi)
        ctx.move_to(x, y - r * 0.06); ctx.line_to(x + r * 0.01, y + r * 0.06)
    ctx.set_source_rgba(*hexc('#C8B898')); ctx.set_line_width(r * 0.018); ctx.stroke()


def grim_finish(img, seed=1, scale=1.0):
    """Acabado de tela gastada sobre el render: arpillera, mugre, desgaste en los bordes, luz de borde y color apagado."""
    import numpy as np
    from scipy.ndimage import gaussian_filter, distance_transform_edt
    from PIL import Image
    a = np.asarray(img.convert('RGBA')).astype(np.float32) / 255
    rgb, al = a[..., :3], a[..., 3]
    h, w = al.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rng = np.random.default_rng(seed)
    f = 2 * math.pi / (5.0 * scale)
    weave = (0.5 + 0.5 * np.sin(xx * f + gaussian_filter(rng.random((h, w)), 2) * 3)) * (0.5 + 0.5 * np.sin(yy * f))
    fibers = gaussian_filter(rng.random((h, w)).astype(np.float32), (0.6 * scale, 3 * scale))
    fibers = (fibers - fibers.mean()) / (fibers.std() + 1e-6)
    lum = (rgb * np.array([0.3, 0.55, 0.15])).sum(-1)
    cloth = (al > 0.5) & (lum > 0.08)
    tex = 0.84 + 0.22 * weave + 0.05 * fibers
    rgb = np.where(cloth[..., None], rgb * tex[..., None], rgb)
    # Mugre: manchas que se acumulan abajo y en los bordes.
    d = distance_transform_edt(al > 0.5).astype(np.float32)
    big = gaussian_filter(rng.random((h // 8 + 1, w // 8 + 1)).astype(np.float32), 1.5)
    big = np.kron(big, np.ones((8, 8), np.float32))[:h, :w]
    big = gaussian_filter(big, 4 * scale)
    big = (big - big.min()) / (big.max() - big.min() + 1e-6)
    bottom = np.clip((yy / h - 0.45) * 2.2, 0, 1)
    grime = np.clip(0.55 * np.clip((big - 0.45) * 2.5, 0, 1) + 0.35 * bottom + 0.4 * np.clip(1 - d / (10 * scale), 0, 1), 0, 0.75)
    rgb = np.where(cloth[..., None], rgb * (1 - grime[..., None] * 0.55) + np.array([0.12, 0.08, 0.06]) * (grime[..., None] * 0.25), rgb)
    # Luz de borde cálida arriba a la izquierda.
    hm = gaussian_filter(np.sqrt(np.clip(d / (24 * scale), 0, 1)), 2 * scale)
    gy, gx = np.gradient(hm)
    L = np.array([-0.55, -0.75]); facing = -(gx * L[0] + gy * L[1]) / (np.sqrt(gx ** 2 + gy ** 2) + 1e-6)
    rim = np.clip(facing, 0, 1) * np.clip(1 - d / (6 * scale), 0, 1) * cloth
    rgb = rgb + rim[..., None] * np.array([1.0, 0.7, 0.45]) * 0.35
    # Color apagado y más oscuro, con más contraste.
    l2 = (rgb * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
    rgb = l2 + (rgb - l2) * 0.78
    rgb = np.clip((rgb - 0.5) * 1.12 + 0.5 - 0.06, 0, 1)
    # Borde deshilachado: pelusa de fibras fuera de la silueta.
    fuzz = gaussian_filter((rng.random((h, w)) > 0.75).astype(np.float32), (0.4 * scale, 1.2 * scale))
    out_d = distance_transform_edt(al < 0.5).astype(np.float32)
    ring = (out_d > 0) & (out_d < 2.5 * scale)
    al2 = np.where(ring, np.maximum(al, np.clip(fuzz * 1.6, 0, 0.8) * (1 - out_d / (2.5 * scale))), al)
    rgb = np.where(ring[..., None] & (al < 0.5)[..., None], np.array([0.08, 0.05, 0.07]), rgb)
    out = np.concatenate([np.clip(rgb, 0, 1), al2[..., None]], -1)
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), 'RGBA')


def draw_hero4(ctx, kind, col, r, t=0.0, look=(0.2, 0.1), blink=False, lift=(0.0, 0.0), squash=1.0, pins=True, cheek_patch=True):
    """Dibuja el muñeco centrado en (0, 0). `col` = color de jugador (la tela del muñeco)."""
    draw_back(ctx, kind, r, t, col)
    # Piernas y brazos de tela.
    legcol = shade(col, -0.2) if kind not in ('mago', 'nigro') else hexc('#3A2230' if kind == 'mago' else '#221C2C')
    for s, l in ((-1, lift[0]), (1, lift[1])):
        ink_fill(ctx, lambda s=s, l=l: limb(ctx, s * r * 0.24, r * 0.6, s * r * 0.3, r * (0.9 - l), r * 0.15, r * 0.14), legcol, r * 0.35, hatch=False)
        ctx.new_path(); ctx.arc(s * r * 0.3, r * (0.95 - l), r * 0.12, 0.2, math.pi - 0.2)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.05); ctx.stroke()
    draw_outfit(ctx, kind, r, col)
    belt(ctx, kind, r)
    for s in (-1, 1):
        armcol = col if kind not in ('mago', 'nigro') else (hexc('#6A1E2A') if kind == 'mago' else hexc('#2C2438'))
        ink_fill(ctx, lambda s=s: limb(ctx, s * r * 0.45, r * 0.06, s * r * 0.72, r * 0.42, r * 0.13, r * 0.12), armcol, r * 0.35, hatch=False)
        ink_fill(ctx, lambda s=s: (ctx.new_path(), ctx.arc(s * r * 0.74, r * 0.48, r * 0.13, 0, 2 * math.pi)), col, r * 0.3, hatch=False)
    # Cabeza.
    head_col = col if kind != 'nigro' else BONE
    wide = {'trol': 1.12, 'gnomo': 1.05}.get(kind, 1.0)
    ink_fill(ctx, lambda: smooth_path(ctx, sack_head(r, squash, wide)), head_col, r * 1.1)
    # Costura central de la cabeza y remiendo en la mejilla.
    stitches(ctx, curve_pts((r * 0.05, -r * 1.25), (r * 0.12, -r * 0.8), (r * 0.02, -r * 0.2), 8), r)
    if cheek_patch and kind != 'nigro' and STYLE != 'anime':
        patch(ctx, -r * 0.5, -r * 0.42, r * 0.2, r * 0.17, -0.25, hexc('#C8B48A') if kind != 'mago' else hexc('#3A6A8A'), r, 'puntos')
    if kind == 'trol':
        war_paint(ctx, r)
    if STYLE == 'anime':
        anime_face(ctx, kind, r, t, look, blink)
    else:
        draw_face(ctx, kind, r, t, col, look, blink)
    if STYLE == 'oscuro':
        dark_details(ctx, kind, r, t)
    neck_twine(ctx, r)
    shoulders(ctx, kind, r, t)
    draw_head_extras(ctx, kind, r, t, col, look)
    if pins:
        heads = [hexc('#FF4A5A'), hexc('#FFD24A'), hexc('#6AE8FF')] if STYLE != 'oscuro' else [hexc('#8A1E24'), hexc('#C8B898'), hexc('#2A2430')]
        pin(ctx, r * 0.55, -r * 0.95, -0.7, r * 0.42, heads[0], r)
        pin(ctx, r * 0.68, -r * 0.62, -0.25, r * 0.38, heads[1], r)
    if kind == 'mago':
        embers(ctx, r, t, x=1.03, y=-1.15, spread=0.12, rise=0.7)
    elif kind == 'nigro':
        embers(ctx, r, t, col='#6AE8FF', x=1.05, y=-0.75, spread=0.15, rise=0.6, size=0.035)
