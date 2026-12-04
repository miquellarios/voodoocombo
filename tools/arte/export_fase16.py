#!/usr/bin/env python3
"""Fase 16: la ranura del hechizo pasa de dorado a hueso apagado ("Brasa minimal": sin dorado en la interfaz).
Recolorea assets/ui/hechizo_ranura.png conservando la luz de cada píxel.
Uso: python3 export_fase16.py [ranura_original.png] [salida.png]"""
import colorsys, sys
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else '../../assets/ui/hechizo_ranura.png'
OUT = sys.argv[2] if len(sys.argv) > 2 else 'out/hechizo_ranura_fase16.png'
# Del oscuro al claro: violeta apagado → hueso.
DARK = (0x3A, 0x2C, 0x52)
LIGHT = (0xEF, 0xE7, 0xDA)

im = Image.open(SRC).convert('RGBA')
px = im.load()
for y in range(im.height):
    for x in range(im.width):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        # Solo los dorados y naranjas (el aro y los remaches); el interior violeta se queda igual.
        if 0.06 <= h <= 0.2 and s > 0.35:
            t = min(1.0, max(0.0, (v - 0.25) / 0.75)) ** 1.3
            px[x, y] = tuple(round(DARK[i] + (LIGHT[i] - DARK[i]) * t) for i in range(3)) + (a,)
im.save(OUT)
print('ok', OUT)
