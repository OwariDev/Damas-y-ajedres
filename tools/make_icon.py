#!/usr/bin/env python3
"""Icono 96x96 1bpp: tablero 4x4 con ficha de damas y caballo de ajedrez."""
from PIL import Image, ImageDraw

S, CELL, BORDER = 96, 22, 4
img = Image.new("L", (S, S), 255)
d = ImageDraw.Draw(img)
for r in range(4):
    for c in range(4):
        x, y = BORDER + c * CELL, BORDER + r * CELL
        if (r + c) % 2 == 1:
            d.rectangle([x, y, x + CELL - 1, y + CELL - 1], fill=0)
d.rectangle([1, 1, S - 2, S - 2], outline=0, width=4)

# Ficha oscura de damas (arriba a la izquierda)
cx, cy, r = 30, 30, 15
d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=0, outline=0, width=3)
r2 = 8
d.ellipse([cx - r2, cy - r2, cx + r2, cy + r2], outline=255, width=3)

# Caballo claro de ajedrez (abajo a la derecha), misma silueta que en Lua
kx, ky, k = 66, 64, 1.15
pts = [(-13, 13), (-12, 3), (-17, -5), (-9, -9), (-11, -19), (-3, -14),
       (3, -19), (11, -10), (13, 13)]
poly = [(kx + x * k, ky + y * k) for x, y in pts]
d.polygon(poly, fill=255, outline=0, width=4)
d.rectangle([kx - 16, ky + 15, kx + 16, ky + 22], fill=255, outline=0, width=3)
d.ellipse([kx - 7, ky - 13, kx - 2, ky - 8], fill=0)  # ojo

img.save("app/icon.png")
img.resize((288, 288), Image.NEAREST).save("shots/icon.png")
print("app/icon.png 96x96")
