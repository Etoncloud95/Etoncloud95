#!/usr/bin/env python3
"""Extrai os sprites da folha de referência (assets/reference/personagens.jpg).

Remove o fundo cinza, limpa artefatos de JPEG, reduz a paleta (visual pixel art
nítido) e salva PNGs com transparência em assets/sprites/. Reprodutível:
    python3 -I tools/extract_sprites.py
"""
from PIL import Image
import os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/reference/personagens.jpg")
BG = (80, 80, 80)
SCALE = 0.5        # reduz para a grade de pixels (≈120 px de altura por personagem)
COLORS = 40        # paleta por sprite

# nome -> (caixa na folha de referência, pasta)
SPRITES = {
    "marcos_front":  ((65, 118, 194, 363), "characters"),
    "marcos_back":   ((208, 109, 325, 355), "characters"),
    "clara_front":   ((446, 121, 571, 361), "characters"),
    "clara_back":    ((599, 120, 715, 357), "characters"),
    "toro_front":    ((41, 425, 263, 686), "characters"),
    "common_reach":  ((415, 423, 573, 672), "zombies"),
    "common_front":  ((582, 424, 721, 667), "zombies"),
    "fast_side":     ((61, 744, 254, 967), "zombies"),
    "brute_front":   ((428, 706, 714, 970), "zombies"),
}


def is_bg(c):
    r, g, b = c[:3]
    return abs(r - BG[0]) < 16 and abs(g - BG[1]) < 16 and abs(b - BG[2]) < 16


def is_arrow(c):
    r, g, b = c[:3]
    return r > 190 and 110 < g < 200 and b < 110 and r - b > 110


def extract(box):
    src = Image.open(SRC).convert("RGB")
    x0, y0, x1, y1 = box
    m = 3
    crop = src.crop((x0 - m, y0 - m, x1 + m + 1, y1 + m + 1)).convert("RGBA")
    px = crop.load()
    w, h = crop.size
    # fundo e setas -> transparente (preenchimento a partir das bordas para não furar o personagem)
    from collections import deque
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    seen = set(q)
    while q:
        x, y = q.popleft()
        c = px[x, y]
        if not (is_bg(c) or is_arrow(c) or c[3] == 0):
            continue
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen:
                seen.add((nx, ny))
                q.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if is_arrow(px[x, y]):
                px[x, y] = (0, 0, 0, 0)
    small = crop.resize((max(1, int(w * SCALE)), max(1, int(h * SCALE))), Image.BOX)
    # alfa binário (pixel art) e paleta reduzida
    alpha = small.getchannel("A").point(lambda a: 255 if a > 140 else 0)
    rgb = small.convert("RGB").quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT).convert("RGB")
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    out = keep_main_parts(out)
    bbox = out.getbbox()
    return out.crop(bbox)


def keep_main_parts(img, min_fraction=0.12):
    """Mantém o maior bloco opaco (o personagem) e partes grandes separadas
    (ex.: arma); remove restos de setas e ruído."""
    from collections import deque
    px = img.load()
    w, h = img.size
    label = [[-1] * w for _ in range(h)]
    comps = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and label[y][x] < 0:
                cid = len(comps)
                pts = []
                q = deque([(x, y)])
                label[y][x] = cid
                while q:
                    cx, cy = q.popleft()
                    pts.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] and label[ny][nx] < 0:
                                label[ny][nx] = cid
                                q.append((nx, ny))
                comps.append(pts)
    biggest = max(len(c) for c in comps)
    for c in comps:
        if len(c) < biggest * min_fraction:
            for x, y in c:
                px[x, y] = (0, 0, 0, 0)
    return img


def main():
    for name, (box, folder) in SPRITES.items():
        img = extract(box)
        path = os.path.join(ROOT, "assets/sprites", folder, name + ".png")
        img.save(path)
        print(f"{name}: {img.size} -> {os.path.relpath(path, ROOT)}")


if __name__ == "__main__":
    sys.exit(main())
