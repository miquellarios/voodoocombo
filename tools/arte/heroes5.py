"""Personajes v5: "Efigies de ritual" (ver la guía visual del proyecto).

Cambios respecto a los muñecos anteriores:
- 2,5 cabezas de alto (cabeza del 40 %), no 55-60 %;
- cada personaje con su propia pieza alta y su propia cara (vela, colmillos, llave de cuerda, velo);
- el color del jugador solo en una prenda (bufanda, vendas, franja, cintas), el resto en paleta de tierra;
- contorno marrón tinta, más grueso en la sombra, y materiales distintos (arpillera, cera, hueso, hojalata, encaje).
Mismo encuadre que heroes.py: centro en (0, 0) y pies en y ≈ 0.98 r.
"""
import cairo, math, random
from gfx import hexc, wa, shade
import heroes4 as H
from heroes4 import ink_fill, metal_fill, stitches, curve_pts, glow, limb, smooth_path, P

H.INK = hexc('#120B10')
INK = H.INK
SACK = hexc('#8C7A5B')
SACK_DARK = hexc('#5E4E38')
WAX = hexc('#E8D9B5')
RUST = hexc('#8A3B1F')
BOG = hexc('#3F5A3A')
BONE = hexc('#E2D6BC')
EMBER = hexc('#FF6A2B')
TIN = hexc('#8E929C')
LACE = hexc('#2A2230')
NAMES = {'mago': 'EMBER', 'trol': 'TUSK', 'gnomo': 'SPROCKET', 'nigro': 'HEX'}
ROLES = {'mago': 'Efigie chamuscada', 'trol': 'Saco de pantano', 'gnomo': 'Muñeco de cuerda', 'nigro': 'Efigie de encaje'}
POSE = {'lift': (0.0, 0.0)}   # lo cambia sprites5.py en cada frame (pasos al andar)


def ellipse_path(ctx, x, y, rx, ry, a0=0, a1=2 * math.pi):
    ctx.new_path(); ctx.save(); ctx.translate(x, y); ctx.scale(rx, ry); ctx.arc(0, 0, 1, a0, a1); ctx.restore()


def legs(ctx, r, col, wide=1.0, lift=None):
    lift = POSE['lift'] if lift is None else lift
    for s, l in ((-1, lift[0]), (1, lift[1])):
        ink_fill(ctx, lambda s=s, l=l: limb(ctx, s * r * 0.2 * wide, r * 0.5, s * r * 0.24 * wide, r * (0.88 - l), r * 0.13, r * 0.12), col, r * 0.3, hatch=False)
        ink_fill(ctx, lambda s=s, l=l: ellipse_path(ctx, s * r * 0.26 * wide, r * (0.93 - l), r * 0.15, r * 0.08), shade(col, -0.35), r * 0.25, hatch=False, texture=False)


def neck_cord(ctx, r, y=-0.3, w=0.26):
    for k in range(2):
        yy = (y + k * 0.05) * r
        ellipse_path(ctx, 0, yy, r * w, r * w * 0.3, 0, math.pi)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.07); ctx.stroke()
        ellipse_path(ctx, 0, yy, r * w, r * w * 0.3, 0, math.pi)
        ctx.set_source_rgba(*hexc('#A08458')); ctx.set_line_width(r * 0.035); ctx.stroke()


def name_tag(ctx, r, x, y, ang=0.25):
    """Etiqueta de tela cosida (en el juego lleva el nick)."""
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    ink_fill(ctx, lambda: (ctx.new_path(), ctx.rectangle(-r * 0.14, -r * 0.07, r * 0.28, r * 0.14)), WAX, r * 0.3, hatch=False, rim=False, texture=False)
    ctx.set_dash([r * 0.03, r * 0.02]); ctx.rectangle(-r * 0.12, -r * 0.05, r * 0.24, r * 0.1)
    ctx.set_source_rgba(*wa(INK, 0.7)); ctx.set_line_width(r * 0.012); ctx.stroke(); ctx.set_dash([])
    ctx.restore()


def trophy_pins(ctx, r, x, y):
    H.pin(ctx, x, y, -0.9, r * 0.34, hexc('#B0202A'), r)
    H.pin(ctx, x + r * 0.08, y + r * 0.12, -0.4, r * 0.3, WAX, r)


# ---------------------------------------------------------------- EMBER: efigie chamuscada con una vela por sombrero

def ember(ctx, r, pc, t):
    # Rama con incensario (detrás, a la izquierda).
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for (lw, c) in ((r * 0.15, INK), (r * 0.075, hexc('#4A3422'))):
        ctx.move_to(-r * 0.62, r * 0.9); ctx.curve_to(-r * 0.75, r * 0.2, -r * 0.6, -r * 0.4, -r * 0.82, -r * 0.95)
        ctx.line_to(-r * 1.0, -r * 1.05); ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
    ctx.move_to(-r * 0.98, -r * 1.02); ctx.line_to(-r * 1.0, -r * 0.7); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.025); ctx.stroke()
    glow(ctx, -r * 1.0, -r * 0.58, r * 0.4, EMBER, 0.55)
    ink_fill(ctx, lambda: ellipse_path(ctx, -r * 1.0, -r * 0.6, r * 0.11, r * 0.1), hexc('#5A4A3A'), r * 0.3, hatch=False, texture=False)
    ctx.rectangle(-r * 1.08, -r * 0.62, r * 0.16, r * 0.03); ctx.set_source_rgba(*EMBER); ctx.fill()
    H.embers(ctx, r, t, x=-1.0, y=-0.72, spread=0.05, rise=0.5, size=0.03)
    legs(ctx, r, hexc('#3A2A22'))
    # Túnica chamuscada: trapecio que se abre, bajo quemado en picos.
    def robe():
        ctx.new_path(); ctx.move_to(-r * 0.3, -r * 0.28); ctx.line_to(r * 0.3, -r * 0.28)
        ctx.line_to(r * 0.52, r * 0.62)
        for k in range(6):
            x = r * 0.52 - (k + 0.5) * r * 0.173
            ctx.line_to(x, r * (0.74 if k % 2 == 0 else 0.6)); ctx.line_to(x - r * 0.0865, r * 0.62)
        ctx.line_to(-r * 0.52, r * 0.62); ctx.close_path()
    ink_fill(ctx, robe, hexc('#4A3A2E'), r * 0.8)
    for k in range(5):     # brasas en los bordes quemados
        glow(ctx, r * (0.45 - k * 0.22), r * 0.66, r * 0.07, EMBER, 0.6)
    # Brazos.
    for s in (-1, 1):
        ink_fill(ctx, lambda s=s: limb(ctx, s * r * 0.3, -r * 0.18, s * r * 0.55, r * 0.22, r * 0.1, r * 0.09), hexc('#4A3A2E'), r * 0.3, hatch=False)
        ink_fill(ctx, lambda s=s: ellipse_path(ctx, s * r * 0.57, r * 0.27, r * 0.1, r * 0.1), SACK, r * 0.25, hatch=False)
    # Bufanda del color del jugador, con la cola ondeando a la derecha.
    wave = math.sin(t * 6) * r * 0.05
    def scarf():
        ctx.new_path(); ctx.move_to(-r * 0.36, -r * 0.34); ctx.curve_to(-r * 0.1, -r * 0.24, r * 0.1, -r * 0.24, r * 0.36, -r * 0.34)
        ctx.line_to(r * 0.38, -r * 0.2); ctx.curve_to(r * 0.6, -r * 0.1 + wave, r * 0.72, r * 0.0, r * 0.86, r * 0.12 + wave)
        ctx.line_to(r * 0.7, r * 0.2 + wave); ctx.curve_to(r * 0.55, r * 0.06, r * 0.4, -r * 0.02, r * 0.26, -r * 0.1)
        ctx.curve_to(r * 0.1, -r * 0.14, -r * 0.1, -r * 0.14, -r * 0.36, -r * 0.2); ctx.close_path()
    ink_fill(ctx, scarf, pc, r * 0.6)
    # Cabeza de arpillera, cuadrada y con el borde superior quemado.
    def head():
        ctx.new_path(); ctx.move_to(-r * 0.4, -r * 0.34); ctx.curve_to(-r * 0.56, -r * 0.6, -r * 0.52, -r * 1.0, -r * 0.42, -r * 1.12)
        for k in range(5):
            x = -r * 0.42 + (k + 1) * r * 0.168
            ctx.line_to(x - r * 0.084, -r * (1.2 if k % 2 == 0 else 1.1)); ctx.line_to(x, -r * 1.12)
        ctx.curve_to(r * 0.52, -r * 1.0, r * 0.56, -r * 0.6, r * 0.4, -r * 0.34); ctx.close_path()
    ink_fill(ctx, head, SACK, r * 0.9)
    stitches(ctx, curve_pts((r * 0.05, -r * 1.12), (r * 0.12, -r * 0.75), (r * 0.02, -r * 0.36), 6), r)
    # Ojos: agujeros quemados con brasa dentro.
    for (ex, rr) in ((-r * 0.2, 0.11), (r * 0.2, 0.09)):
        glow(ctx, ex, -r * 0.72, r * 0.2, EMBER, 0.5)
        ellipse_path(ctx, ex, -r * 0.72, r * rr, r * rr * 1.15)
        ctx.set_source_rgba(*INK); ctx.fill()
        ellipse_path(ctx, ex, -r * 0.7, r * rr * 0.55, r * rr * 0.5); ctx.set_source_rgba(*hexc('#FFB04A')); ctx.fill()
        ellipse_path(ctx, ex, -r * 0.72, r * rr * 1.3, r * rr * 1.45); ctx.set_source_rgba(*wa(hexc('#2A1A10'), 0.6)); ctx.set_line_width(r * 0.03); ctx.stroke()
    ctx.move_to(-r * 0.16, -r * 0.48); ctx.line_to(r * 0.16, -r * 0.47); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.04); ctx.stroke()
    neck_cord(ctx, r)
    # Vela derretida sobre la cabeza, con chorretones y llama.
    def candle():
        ctx.new_path(); ctx.move_to(-r * 0.17, -r * 1.12); ctx.line_to(-r * 0.15, -r * 1.62); ctx.curve_to(-r * 0.05, -r * 1.68, r * 0.08, -r * 1.66, r * 0.15, -r * 1.6)
        ctx.line_to(r * 0.17, -r * 1.12); ctx.close_path()
    ink_fill(ctx, candle, WAX, r * 0.5)
    for (dx, L) in ((-0.1, 0.32), (0.06, 0.22), (0.14, 0.4)):
        ctx.move_to(dx * r, -r * 1.6); ctx.line_to(dx * r, -r * (1.6 - L))
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.08); ctx.set_line_cap(cairo.LINE_CAP_ROUND); ctx.stroke()
        ctx.move_to(dx * r, -r * 1.6); ctx.line_to(dx * r, -r * (1.6 - L)); ctx.set_source_rgba(*WAX); ctx.set_line_width(r * 0.045); ctx.stroke()
    fl = 1 + 0.12 * math.sin(t * 11)
    glow(ctx, 0, -r * 1.85, r * 0.55 * fl, EMBER, 0.6)
    def flame():
        ctx.new_path(); ctx.move_to(0, -r * 1.66); ctx.curve_to(-r * 0.14, -r * 1.75, -r * 0.08, -r * 1.95, r * 0.02, -r * 2.12 * fl)
        ctx.curve_to(r * 0.12, -r * 1.92, r * 0.13, -r * 1.75, 0, -r * 1.66); ctx.close_path()
    flame(); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.05); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc('#FF8A2A')); ctx.fill()
    ellipse_path(ctx, 0, -r * 1.78, r * 0.04, r * 0.08); ctx.set_source_rgba(1, 0.92, 0.7, 1); ctx.fill()
    name_tag(ctx, r, -r * 0.3, r * 0.3, -0.2)
    trophy_pins(ctx, r, r * 0.38, -r * 0.95)


# ---------------------------------------------------------------- TUSK: saco de pantano con mandíbula de hueso

def tusk(ctx, r, pc, t):
    # Garrote de madera de deriva con clavos y venda del color del jugador.
    ctx.save(); ctx.translate(r * 0.78, r * 0.1); ctx.rotate(0.4)
    def club():
        ctx.new_path(); ctx.move_to(-r * 0.06, r * 0.75); ctx.line_to(-r * 0.12, -r * 0.35)
        ctx.curve_to(-r * 0.24, -r * 0.85, r * 0.24, -r * 0.85, r * 0.12, -r * 0.35); ctx.line_to(r * 0.06, r * 0.75); ctx.close_path()
    ink_fill(ctx, club, hexc('#6A5A44'), r * 0.8)
    for (sx, sy) in ((-0.15, -0.55), (0.15, -0.45), (-0.12, -0.25)):
        P(ctx, [(sx * r, sy * r - r * 0.035), (sx * r + math.copysign(r * 0.12, sx), sy * r), (sx * r, sy * r + r * 0.035)])
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.03); ctx.stroke_preserve(); ctx.set_source_rgba(*hexc('#7A6A66')); ctx.fill()
    for k in range(3):
        ink_fill(ctx, lambda k=k: (ctx.new_path(), ctx.rectangle(-r * 0.1, r * (0.2 + k * 0.09), r * 0.2, r * 0.07)), pc, r * 0.2, hatch=False, rim=False)
    ctx.restore()
    legs(ctx, r, SACK_DARK, wide=1.35)
    # Cuerpo ancho de saco relleno de musgo.
    def body():
        smooth_path(ctx, [(0, -r * 0.34), (r * 0.5, -r * 0.3), (r * 0.66, r * 0.1), (r * 0.56, r * 0.58), (0, r * 0.66),
                          (-r * 0.56, r * 0.58), (-r * 0.66, r * 0.1), (-r * 0.5, -r * 0.3)])
    ink_fill(ctx, body, SACK, r * 0.9)
    ctx.save(); body(); ctx.clip()
    for (mx, my, mr) in ((-0.3, 0.3, 0.2), (0.25, 0.45, 0.16), (0.4, -0.1, 0.12)):
        ellipse_path(ctx, mx * r, my * r, mr * r, mr * r * 0.7); ctx.set_source_rgba(*wa(BOG, 0.85)); ctx.fill()
    ctx.restore()
    stitches(ctx, curve_pts((0, -r * 0.3), (r * 0.05, r * 0.15), (0, r * 0.62), 6), r)
    # Brazos largos (el izquierdo más largo), con vendas.
    for s, L in ((-1, 0.62), (1, 0.42)):
        ink_fill(ctx, lambda s=s, L=L: limb(ctx, s * r * 0.5, -r * 0.15, s * r * 0.72, r * L, r * 0.14, r * 0.13), SACK, r * 0.35, hatch=False)
        ink_fill(ctx, lambda s=s, L=L: ellipse_path(ctx, s * r * 0.74, r * (L + 0.06), r * 0.14, r * 0.13), SACK_DARK, r * 0.3, hatch=False)
    ink_fill(ctx, lambda: (ctx.new_path(), ctx.save(), ctx.translate(-r * 0.66, r * 0.28), ctx.rotate(0.3), ctx.rectangle(-r * 0.15, -r * 0.05, r * 0.3, r * 0.1), ctx.restore()), pc, r * 0.2, hatch=False, rim=False)
    # Raíces como cuernos (detrás de la cabeza).
    for s in (-1, 1):
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for (lw, c) in ((r * 0.13, INK), (r * 0.07, hexc('#4A3A2A'))):
            ctx.move_to(s * r * 0.3, -r * 0.95); ctx.curve_to(s * r * 0.5, -r * 1.25, s * r * 0.8, -r * 1.2, s * r * 0.95, -r * 1.45)
            ctx.move_to(s * r * 0.62, -r * 1.2); ctx.curve_to(s * r * 0.62, -r * 1.4, s * r * 0.55, -r * 1.5, s * r * 0.6, -r * 1.62)
            ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
    # Cabeza ancha y baja.
    ink_fill(ctx, lambda: smooth_path(ctx, [(0, -r * 1.08), (r * 0.5, -r * 1.02), (r * 0.66, -r * 0.7), (r * 0.5, -r * 0.4), (0, -r * 0.34),
                                             (-r * 0.5, -r * 0.4), (-r * 0.66, -r * 0.7), (-r * 0.5, -r * 1.02)]), SACK, r * 0.9)
    ctx.save(); smooth_path(ctx, [(0, -r * 1.08), (r * 0.5, -r * 1.02), (r * 0.66, -r * 0.7), (r * 0.5, -r * 0.4), (0, -r * 0.34), (-r * 0.5, -r * 0.4), (-r * 0.66, -r * 0.7), (-r * 0.5, -r * 1.02)]); ctx.clip()
    ellipse_path(ctx, r * 0.1, -r * 1.05, r * 0.45, r * 0.12); ctx.set_source_rgba(*wa(BOG, 0.9)); ctx.fill()
    ctx.restore()
    # Ojos pequeños y hundidos, con un brillo verde.
    for s in (-1, 1):
        ellipse_path(ctx, s * r * 0.22, -r * 0.78, r * 0.08, r * 0.05); ctx.set_source_rgba(*INK); ctx.fill()
        ellipse_path(ctx, s * r * 0.22, -r * 0.78, r * 0.03, r * 0.025); ctx.set_source_rgba(*hexc('#B8F06A')); ctx.fill()
    ctx.move_to(-r * 0.34, -r * 0.9); ctx.line_to(-r * 0.1, -r * 0.84); ctx.move_to(r * 0.34, -r * 0.9); ctx.line_to(r * 0.1, -r * 0.84)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke()
    # Mandíbula de hueso cosida con dos colmillos curvos.
    def jaw():
        ctx.new_path(); ctx.move_to(-r * 0.46, -r * 0.62); ctx.curve_to(-r * 0.3, -r * 0.56, r * 0.3, -r * 0.56, r * 0.46, -r * 0.62)
        ctx.curve_to(r * 0.42, -r * 0.4, r * 0.2, -r * 0.3, 0, -r * 0.3); ctx.curve_to(-r * 0.2, -r * 0.3, -r * 0.42, -r * 0.4, -r * 0.46, -r * 0.62); ctx.close_path()
    ink_fill(ctx, jaw, BONE, r * 0.5, texture=False)
    for k in range(5):
        x = -r * 0.24 + k * r * 0.12
        P(ctx, [(x - r * 0.04, -r * 0.57), (x + r * 0.04, -r * 0.57), (x, -r * 0.5)]); ctx.set_source_rgba(*INK); ctx.fill()
    for s in (-1, 1):
        def tk(s=s):
            ctx.new_path(); ctx.move_to(s * r * 0.36, -r * 0.5); ctx.curve_to(s * r * 0.52, -r * 0.62, s * r * 0.6, -r * 0.86, s * r * 0.5, -r * 1.02)
            ctx.curve_to(s * r * 0.48, -r * 0.84, s * r * 0.4, -r * 0.66, s * r * 0.26, -r * 0.56); ctx.close_path()
        ink_fill(ctx, tk, BONE, r * 0.45, texture=False)
    name_tag(ctx, r, r * 0.3, r * 0.3, 0.3)
    trophy_pins(ctx, r, -r * 0.3, -r * 0.98)


# ---------------------------------------------------------------- SPROCKET: muñeco de cuerda de chatarra

def sprocket(ctx, r, pc, t):
    # Llave de cuerda en la espalda (gira).
    a = t * 4
    ctx.save(); ctx.translate(0, -r * 0.05)
    for s in (-1, 1):
        w = abs(math.cos(a)) * 0.9 + 0.1
        def wing(s=s, w=w):
            ellipse_path(ctx, s * r * 0.62 * w, -r * 0.05, r * 0.2 * w + 0.01, r * 0.16)
        metal_fill(ctx, wing, hexc('#B8863A'), r * 0.5)
        ellipse_path(ctx, s * r * 0.62 * w, -r * 0.05, r * 0.07 * w + 0.01, r * 0.06); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.rectangle(-r * 0.45, -r * 0.09, r * 0.9, r * 0.08); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.restore()
    # Llave inglesa en la mano izquierda (detrás).
    ctx.save(); ctx.translate(-r * 0.7, r * 0.1); ctx.rotate(-0.35)
    def wrench():
        ctx.new_path(); ctx.rectangle(-r * 0.06, -r * 0.4, r * 0.12, r * 0.8); ctx.arc(0, -r * 0.5, r * 0.18, 0, 2 * math.pi)
    metal_fill(ctx, wrench, TIN, r * 0.6)
    ctx.rectangle(-r * 0.05, -r * 0.74, r * 0.1, r * 0.2); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.restore()
    legs(ctx, r, hexc('#4A4038'), lift=(0, 0))
    # Cuerpo de trapo engrasado con placas remachadas.
    def body():
        smooth_path(ctx, [(0, -r * 0.3), (r * 0.42, -r * 0.24), (r * 0.5, r * 0.2), (r * 0.42, r * 0.58), (0, r * 0.64), (-r * 0.42, r * 0.58), (-r * 0.5, r * 0.2), (-r * 0.42, -r * 0.24)])
    ink_fill(ctx, body, hexc('#6A5A48'), r * 0.8)
    def plate():
        ctx.new_path(); ctx.rectangle(-r * 0.28, -r * 0.08, r * 0.56, r * 0.42)
    metal_fill(ctx, plate, TIN, r * 0.6)
    for (px, py) in ((-0.22, -0.02), (0.22, -0.02), (-0.22, 0.28), (0.22, 0.28)):
        ctx.arc(px * r, py * r, r * 0.03, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    # Pañuelo del color del jugador.
    ink_fill(ctx, lambda: P(ctx, [(-r * 0.36, -r * 0.3), (r * 0.36, -r * 0.3), (r * 0.05, -r * 0.02), (-r * 0.05, -r * 0.02)]), pc, r * 0.4, hatch=False)
    for s in (-1, 1):
        ink_fill(ctx, lambda s=s: limb(ctx, s * r * 0.42, -r * 0.15, s * r * 0.6, r * 0.25, r * 0.09, r * 0.08), hexc('#6A5A48'), r * 0.3, hatch=False)
        ink_fill(ctx, lambda s=s: ellipse_path(ctx, s * r * 0.62, r * 0.3, r * 0.1, r * 0.09), SACK, r * 0.25, hatch=False)
    # Cabeza de lata remachada, con franja del color del jugador.
    def can():
        ctx.new_path(); ctx.move_to(-r * 0.42, -r * 0.38); ctx.line_to(-r * 0.44, -r * 1.0); ctx.curve_to(-r * 0.3, -r * 1.12, r * 0.3, -r * 1.12, r * 0.44, -r * 1.0)
        ctx.line_to(r * 0.42, -r * 0.38); ctx.curve_to(r * 0.3, -r * 0.32, -r * 0.3, -r * 0.32, -r * 0.42, -r * 0.38); ctx.close_path()
    metal_fill(ctx, can, TIN, r * 0.9)
    ctx.save(); can(); ctx.clip()
    ctx.rectangle(-r, -r * 0.96, 2 * r, r * 0.1); ctx.set_source_rgba(*pc); ctx.fill()
    ctx.set_source_rgba(*wa(RUST, 0.55))
    for (rx, ry, rr) in ((0.3, -0.5, 0.1), (-0.32, -0.9, 0.07)):
        ellipse_path(ctx, rx * r, ry * r, rr * r, rr * r * 0.7); ctx.fill()
    ctx.restore()
    for k in range(6):
        ctx.arc(-r * 0.36 + k * r * 0.144, -r * 0.42, r * 0.025, 0, 2 * math.pi); ctx.set_source_rgba(*INK); ctx.fill()
    # Ojo de lupa enorme y ojo de remache.
    glow(ctx, -r * 0.13, -r * 0.68, r * 0.3, hexc('#8AE8FF'), 0.25)
    ink_fill(ctx, lambda: ellipse_path(ctx, -r * 0.13, -r * 0.68, r * 0.2, r * 0.2), hexc('#B8863A'), r * 0.4, hatch=False, texture=False)
    ellipse_path(ctx, -r * 0.13, -r * 0.68, r * 0.14, r * 0.14)
    g = cairo.RadialGradient(-r * 0.18, -r * 0.74, r * 0.02, -r * 0.13, -r * 0.68, r * 0.15)
    g.add_color_stop_rgba(0, *hexc('#E8FBFF')); g.add_color_stop_rgba(1, *hexc('#2E6A80')); ctx.set_source(g); ctx.fill()
    ellipse_path(ctx, -r * 0.13, -r * 0.66, r * 0.06, r * 0.06); ctx.set_source_rgba(*INK); ctx.fill()
    ellipse_path(ctx, -r * 0.19, -r * 0.74, r * 0.035, r * 0.035); ctx.set_source_rgba(1, 1, 1, 0.9); ctx.fill()
    ellipse_path(ctx, r * 0.22, -r * 0.66, r * 0.05, r * 0.05); ctx.set_source_rgba(*INK); ctx.fill()
    ctx.move_to(-r * 0.12, -r * 0.46); ctx.line_to(r * 0.22, -r * 0.48); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.045); ctx.stroke()
    # Antena de muelle con bombilla.
    ctx.new_path()
    for k in range(9):
        y = -r * 1.08 - k * r * 0.06
        ctx.line_to(r * 0.15 + (r * 0.06 if k % 2 else -r * 0.06), y)
    ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.05); ctx.stroke()
    glow(ctx, r * 0.15, -r * 1.68, r * 0.25, hexc('#FFD27A'), 0.6)
    ink_fill(ctx, lambda: ellipse_path(ctx, r * 0.15, -r * 1.66, r * 0.09, r * 0.09), hexc('#FFE2A0'), r * 0.2, hatch=False, texture=False)
    name_tag(ctx, r, r * 0.28, r * 0.46, 0.2)
    trophy_pins(ctx, r, r * 0.3, -r * 0.98)


# ---------------------------------------------------------------- HEX: efigie de encaje y hueso con velo alto

def hex_(ctx, r, pc, t):
    # Farol con un alma (detrás, a la derecha).
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for (lw, c) in ((r * 0.13, INK), (r * 0.065, hexc('#3A3040'))):
        ctx.move_to(r * 0.62, r * 0.9); ctx.line_to(r * 0.78, -r * 0.6); ctx.set_line_width(lw); ctx.set_source_rgba(*c); ctx.stroke()
    glow(ctx, r * 0.9, -r * 0.45, r * 0.5, hexc('#7AE8FF'), 0.55)
    ink_fill(ctx, lambda: (ctx.new_path(), ctx.rectangle(r * 0.76, -r * 0.62, r * 0.28, r * 0.34)), hexc('#2A2430'), r * 0.4, hatch=False, texture=False)
    ctx.rectangle(r * 0.8, -r * 0.57, r * 0.2, r * 0.24); ctx.set_source_rgba(*hexc('#BFF8FF')); ctx.fill()
    H.embers(ctx, r, t, col='#7AE8FF', x=0.9, y=-0.62, spread=0.06, rise=0.4, size=0.03)
    legs(ctx, r, hexc('#1E1824'))
    # Túnica estrecha que se arrastra.
    def robe():
        ctx.new_path(); ctx.move_to(-r * 0.26, -r * 0.3); ctx.line_to(r * 0.26, -r * 0.3); ctx.line_to(r * 0.42, r * 0.7)
        ctx.curve_to(r * 0.2, r * 0.78, -r * 0.2, r * 0.66, -r * 0.46, r * 0.76); ctx.close_path()
    ink_fill(ctx, robe, LACE, r * 0.8)
    ctx.save(); robe(); ctx.clip()
    for k in range(4):
        y = -r * 0.1 + k * r * 0.12
        ctx.move_to(-r * 0.2, y); ctx.curve_to(-r * 0.06, y - r * 0.05, r * 0.06, y - r * 0.05, r * 0.2, y)
    ctx.set_source_rgba(*wa(BONE, 0.75)); ctx.set_line_width(r * 0.03); ctx.stroke()
    ctx.restore()
    for s in (-1, 1):
        ink_fill(ctx, lambda s=s: limb(ctx, s * r * 0.28, -r * 0.18, s * r * 0.48, r * 0.2, r * 0.08, r * 0.07), LACE, r * 0.3, hatch=False)
        ink_fill(ctx, lambda s=s: ellipse_path(ctx, s * r * 0.5, r * 0.25, r * 0.08, r * 0.08), BONE, r * 0.2, hatch=False, texture=False)
    # Velo alto y estrecho de encaje, coronado de ramas secas.
    def veil():
        ctx.new_path(); ctx.move_to(-r * 0.5, -r * 0.2); ctx.curve_to(-r * 0.56, -r * 0.8, -r * 0.3, -r * 1.5, 0, -r * 1.7)
        ctx.curve_to(r * 0.3, -r * 1.5, r * 0.56, -r * 0.8, r * 0.5, -r * 0.2)
        ctx.curve_to(r * 0.3, -r * 0.34, -r * 0.3, -r * 0.34, -r * 0.5, -r * 0.2); ctx.close_path()
    for s in (-1, 1):
        ctx.move_to(0, -r * 1.6); ctx.curve_to(s * r * 0.15, -r * 1.75, s * r * 0.2, -r * 1.85, s * r * 0.3, -r * 1.92)
        ctx.move_to(s * r * 0.12, -r * 1.72); ctx.line_to(s * r * 0.05, -r * 1.88)
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.06); ctx.stroke()
        ctx.move_to(0, -r * 1.6); ctx.curve_to(s * r * 0.15, -r * 1.75, s * r * 0.2, -r * 1.85, s * r * 0.3, -r * 1.92)
        ctx.set_source_rgba(*hexc('#4A3A30')); ctx.set_line_width(r * 0.03); ctx.stroke()
    ink_fill(ctx, veil, LACE, r * 1.0)
    ctx.save(); veil(); ctx.clip()
    for k in range(40):     # puntos del encaje
        rnd = random.Random(k)
        ctx.arc(rnd.uniform(-0.5, 0.5) * r, rnd.uniform(-1.6, -0.25) * r, r * 0.018, 0, 2 * math.pi)
    ctx.set_source_rgba(*wa(BONE, 0.25)); ctx.fill()
    ctx.restore()
    # Máscara de porcelana partida por la mitad, con un ojo que brilla.
    def mask():
        ctx.new_path(); ctx.move_to(0, -r * 1.06); ctx.curve_to(r * 0.32, -r * 1.04, r * 0.36, -r * 0.6, r * 0.2, -r * 0.4)
        ctx.curve_to(r * 0.1, -r * 0.34, -r * 0.1, -r * 0.34, -r * 0.2, -r * 0.4)
        ctx.line_to(-r * 0.06, -r * 0.55); ctx.line_to(-r * 0.16, -r * 0.7); ctx.line_to(-r * 0.04, -r * 0.86); ctx.line_to(-r * 0.12, -r * 1.0); ctx.close_path()
    ink_fill(ctx, mask, hexc('#E8E2D6'), r * 0.6, texture=False)
    glow(ctx, r * 0.13, -r * 0.74, r * 0.22, hexc('#7AE8FF'), 0.6)
    ellipse_path(ctx, r * 0.13, -r * 0.74, r * 0.07, r * 0.05); ctx.set_source_rgba(*INK); ctx.fill()
    ellipse_path(ctx, r * 0.13, -r * 0.74, r * 0.035, r * 0.025); ctx.set_source_rgba(*hexc('#DFFFFF')); ctx.fill()
    ctx.move_to(r * 0.02, -r * 0.5); ctx.line_to(r * 0.18, -r * 0.52); ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.03); ctx.stroke()
    # Ojo oscuro en el lado roto.
    ellipse_path(ctx, -r * 0.2, -r * 0.74, r * 0.05, r * 0.04); ctx.set_source_rgba(*hexc('#B06AFF')); ctx.fill()
    # Cintas del color del jugador colgando del velo, con retraso.
    sway = math.sin(t * 3) * r * 0.06
    for k, x in enumerate((-0.42, -0.34)):
        ctx.move_to(x * r, -r * 0.4); ctx.curve_to(x * r - r * 0.05, -r * 0.1, x * r + sway, r * 0.1, x * r - r * 0.1 + sway, r * (0.35 + k * 0.1))
        ctx.set_source_rgba(*INK); ctx.set_line_width(r * 0.1); ctx.stroke()
        ctx.move_to(x * r, -r * 0.4); ctx.curve_to(x * r - r * 0.05, -r * 0.1, x * r + sway, r * 0.1, x * r - r * 0.1 + sway, r * (0.35 + k * 0.1))
        ctx.set_source_rgba(*pc); ctx.set_line_width(r * 0.055); ctx.stroke()
    name_tag(ctx, r, r * 0.25, r * 0.35, 0.25)
    trophy_pins(ctx, r, -r * 0.3, -r * 1.2)


DRAW = {'mago': ember, 'trol': tusk, 'gnomo': sprocket, 'nigro': hex_}


def draw_effigy(ctx, kind, pc, r, t=0.0):
    H.STYLE = 'wow'; H.PAINTED = True
    DRAW[kind](ctx, r, pc, t)
