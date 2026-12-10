#!/usr/bin/env python3
"""Retratos del marcador (assets/ui/retrato_<personaje>_<color>.png, 112x112) a partir de las hojas 3D.

Recorta la cabeza del primer frame de "idle" de cada hoja, la pone sobre un círculo oscuro teñido
con el color del jugador y le añade el aro de ese color, como los retratos de antes.

Uso: python3 retratos3d.py <carpeta_hojas> <carpeta_ui>
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CHARACTERS = ["mago", "trol", "gnomo", "nigro"]
COLORS = {"coral": (216, 72, 79), "azul": (60, 127, 208), "lima": (99, 168, 58), "hueso": (217, 208, 190)}
SIZE = 112
FRAME = (224, 256)


# Encuadre por personaje: (centro vertical, lado del cuadrado), en fracciones de la altura del muñeco.
CROPS = {"mago": (0.47, 0.62), "trol": (0.34, 0.66), "gnomo": (0.32, 0.72), "nigro": (0.5, 0.56)}


def head_crop(frame, character="mago"):
    alpha = np.asarray(frame)[..., 3]
    ys, xs = np.where(alpha > 40)
    top, bottom = ys.min(), ys.max()
    height = bottom - top
    # La cabeza ocupa más o menos el 55 % de arriba; se centra en la parte más ancha de esa franja.
    head_bottom = top + int(height * 0.58)
    band = alpha[top:head_bottom]
    cols = np.where(band.max(0) > 40)[0]
    cx = (cols.min() + cols.max()) / 2
    center, side_frac = CROPS.get(character, (0.47, 0.62))
    side = height * side_frac
    cy = top + height * center
    box = (int(cx - side / 2), int(cy - side / 2), int(cx + side / 2), int(cy + side / 2))
    return frame.crop(box)


def portrait(head, color):
    scale = 4
    big = SIZE * scale
    base = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    # Fondo: degradado radial oscuro con un poco del color del jugador.
    yy, xx = np.mgrid[0:big, 0:big].astype(np.float32)
    d = np.sqrt((xx - big / 2) ** 2 + (yy - big * 0.42) ** 2) / (big / 2)
    tint = np.array(color, np.float32) / 255
    inner, outer = tint * 0.42, tint * 0.14
    col = inner[None, None] * (1 - np.clip(d, 0, 1))[..., None] + outer[None, None] * np.clip(d, 0, 1)[..., None]
    bg = Image.fromarray(np.dstack([(col * 255).astype(np.uint8), np.full((big, big), 255, np.uint8)]), "RGBA")
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse((6 * scale, 6 * scale, big - 6 * scale, big - 6 * scale), fill=255)
    base.paste(bg, (0, 0), mask)
    head = head.resize((int(big * 0.94), int(big * 0.94)), Image.LANCZOS)
    layer = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    layer.alpha_composite(head, ((big - head.width) // 2, int(big * 0.06)))
    clipped = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    clipped.paste(layer, (0, 0), Image.fromarray(np.minimum(np.asarray(mask), np.asarray(layer)[..., 3])))
    base.alpha_composite(clipped)
    ring = ImageDraw.Draw(base)
    ring.ellipse((5 * scale, 5 * scale, big - 5 * scale, big - 5 * scale), outline=(18, 11, 22, 255), width=6 * scale)
    ring.ellipse((6 * scale, 6 * scale, big - 6 * scale, big - 6 * scale), outline=tuple(color) + (255,), width=3 * scale)
    return base.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    sheets, ui = sys.argv[1], sys.argv[2]
    os.makedirs(ui, exist_ok=True)
    for character in CHARACTERS:
        for name, color in COLORS.items():
            path = os.path.join(sheets, f"{character}_{name}.png")
            if not os.path.exists(path):
                print("falta", path)
                continue
            frame = Image.open(path).convert("RGBA").crop((0, 0) + FRAME)
            portrait(head_crop(frame, character), color).save(os.path.join(ui, f"retrato_{character}_{name}.png"))
    print("retratos en", ui)


if __name__ == "__main__":
    main()
