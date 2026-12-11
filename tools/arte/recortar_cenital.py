#!/usr/bin/env python3
"""Recorta las hojas de la partida (vista desde arriba) al tamaño justo del muñeco.

Las hojas salen de personajes3d_cenital.py con fotogramas de 224x256, pero el muñeco solo ocupa el centro.
Con 12 columnas y 13 filas, cada hoja pesaría unos 36 MB en la tarjeta gráfica; recortadas, menos de la mitad.
Busca el rectángulo que cubre al muñeco en todos los fotogramas de todos los personajes (así todas las hojas
tienen el mismo tamaño de fotograma), deja un margen y escribe las hojas en assets/characters/cenital/.
Dice el frame_w, frame_h y el origen (los pies) que hay que poner en characters.json.

Uso: python3 recortar_cenital.py <carpeta_hojas> <carpeta_destino> [elevación] [ortho] [target_z]
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

FRAME_W, FRAME_H = 224, 256
CHARACTERS = ["mago", "trol", "gnomo", "nigro"]
COLORS = ["coral", "azul", "lima", "hueso"]
MARGIN = 6


def main():
    src, dst = sys.argv[1], sys.argv[2]
    elevation = float(sys.argv[3]) if len(sys.argv) > 3 else 38.0
    ortho = float(sys.argv[4]) if len(sys.argv) > 4 else 2.9
    target_z = float(sys.argv[5]) if len(sys.argv) > 5 else 0.62
    feet = (FRAME_W / 2, FRAME_H / 2 + target_z * math.cos(math.radians(elevation)) * FRAME_H / ortho)
    left, top, right, bottom = FRAME_W, FRAME_H, 0, 0
    sheets = {}
    for character in CHARACTERS:
        for color in COLORS:
            image = Image.open(os.path.join(src, f"{character}_{color}.png")).convert("RGBA")
            sheets[(character, color)] = image
        alpha = np.asarray(sheets[(character, "coral")])[..., 3]
        rows, cols = alpha.shape[0] // FRAME_H, alpha.shape[1] // FRAME_W
        cells = alpha.reshape(rows, FRAME_H, cols, FRAME_W).max(axis=(0, 2))
        ys, xs = np.where(cells > 8)
        if len(ys):
            left, top = min(left, xs.min()), min(top, ys.min())
            right, bottom = max(right, xs.max() + 1), max(bottom, ys.max() + 1)
    # Margen y simetría horizontal respecto a los pies (el lado se dibuja en espejo).
    half = max(feet[0] - (left - MARGIN), (right + MARGIN) - feet[0])
    left, right = int(math.floor(feet[0] - half)), int(math.ceil(feet[0] + half))
    top, bottom = max(0, int(top) - MARGIN), min(FRAME_H, int(bottom) + MARGIN)
    left, right = max(0, left), min(FRAME_W, right)
    if (right - left) % 2: right += 1
    if (bottom - top) % 2: bottom += 1
    new_w, new_h = right - left, bottom - top
    os.makedirs(dst, exist_ok=True)
    for (character, color), image in sheets.items():
        rows, cols = image.height // FRAME_H, image.width // FRAME_W
        out = Image.new("RGBA", (cols * new_w, rows * new_h), (0, 0, 0, 0))
        for row in range(rows):
            for col in range(cols):
                cell = image.crop((col * FRAME_W + left, row * FRAME_H + top, col * FRAME_W + right, row * FRAME_H + bottom))
                out.paste(cell, (col * new_w, row * new_h))
        out.save(os.path.join(dst, f"{character}_{color}.png"))
    info = {"frame_w": new_w, "frame_h": new_h, "origin": {"x": round(feet[0] - left, 1), "y": round(feet[1] - top, 1)}, "crop": [left, top, right, bottom]}
    print(json.dumps(info))


if __name__ == "__main__":
    main()
