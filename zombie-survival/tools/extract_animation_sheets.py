#!/usr/bin/env python3
"""Recorta os quadros das folhas de animação enviadas pelo usuário
(assets/reference/anim_<personagem>.jpg) para assets/sprites/frames/<personagem>/<anim>_<n>.png.

Linhas usadas: parado, andar, correr, queda (morte) e ataque. A linha "agachar"
é ignorada (o jogo não tem essa ação). Uso: python3 -I tools/extract_animation_sheets.py
"""
from PIL import Image
from collections import deque
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCALE = 0.5
COLORS = 40
# faixa vertical (px na folha 765x1024) de cada linha de animação
BANDS = {"idle": (92, 228), "walk": (252, 388), "run": (412, 548), "fall": (722, 832), "attack": (862, 1014)}
EXPECTED = {"idle": 3, "walk": 5, "run": 5, "fall": 5, "attack": 4}
CHARS = ["marcos", "clara", "toro"]


def is_bg(c):
    r, g, b = c[:3]
    return abs(r - g) < 12 and abs(g - b) < 12 and 44 <= (r + g + b) / 3 <= 100


def is_arrow(c):
    """Laranja das setas (mais claro que roupas/pele: verde alto em relação ao vermelho)."""
    r, g, b = c[:3]
    return r > 175 and 120 <= g <= 180 and 55 <= b <= 130 and g > r * 0.62 and r - b > 70


def lum(c):
    return c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11


def remove_arrow_islands(img):
    """Apaga manchas laranja que só encostam no fundo (setas); manchas que
    encostam no contorno escuro fazem parte do personagem e ficam."""
    px = img.load()
    w, h = img.size
    seen = set()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or px[x, y][3] == 0 or not is_arrow(px[x, y]):
                continue
            comp = []
            touches_dark = False
            q = deque([(x, y)])
            seen.add((x, y))
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                    n = (cx + dx, cy + dy)
                    if not (0 <= n[0] < w and 0 <= n[1] < h):
                        continue
                    c = px[n]
                    if c[3] == 0:
                        continue
                    if is_arrow(c):
                        if n not in seen:
                            seen.add(n)
                            q.append(n)
                    elif lum(c) < 48 or not is_bg(c):
                        touches_dark = True
            if not touches_dark:
                for p in comp:
                    px[p] = (0, 0, 0, 0)


def is_text(c):
    r, g, b = c[:3]
    return r > 225 and g > 225 and b > 225


def components(img, y0, y1, expected):
    """Separa os quadros pela projeção das colunas (vãos verticais); se faltar
    quadro, divide o trecho mais largo na coluna com menos pixels."""
    px = img.load()
    w = img.width
    col = [0] * w
    for x in range(w):
        for y in range(y0, y1):
            c = px[x, y]
            if not (is_bg(c) or is_arrow(c) or is_text(c)):
                col[x] += 1
    runs = []
    x = 0
    while x < w:
        if col[x] > 1:
            s0 = x
            while x < w and col[x] > 1:
                x += 1
            runs.append([s0, x - 1])
        else:
            x += 1
    # descarta trechos que não são personagem: setas, fumacinha (baixos demais)
    def height(r):
        ys = [y for y in range(y0, y1) for x in range(r[0], r[1] + 1) if not (is_bg(px[x, y]) or is_arrow(px[x, y]) or is_text(px[x, y]))]
        return (max(ys) - min(ys)) if ys else 0
    runs = [r for r in runs if sum(col[r[0]:r[1] + 1]) > 300 and height(r) > 45]
    while len(runs) < expected:
        i = max(range(len(runs)), key=lambda k: runs[k][1] - runs[k][0])
        a0, a1 = runs[i]
        lo, hi = a0 + (a1 - a0) // 4, a1 - (a1 - a0) // 4
        cut_x = min(range(lo, hi), key=lambda k: col[k])
        runs[i:i + 1] = [[a0, cut_x - 1], [cut_x + 1, a1]]
    while len(runs) > expected:
        i = min(range(len(runs) - 1), key=lambda k: runs[k + 1][0] - runs[k][1])
        runs[i:i + 2] = [[runs[i][0], runs[i + 1][1]]]
    boxes = []
    for a0, a1 in runs:
        ys = [y for y in range(y0, y1) for x in range(a0, a1 + 1) if not (is_bg(px[x, y]) or is_arrow(px[x, y]) or is_text(px[x, y]))]
        boxes.append((a0, min(ys), a1, max(ys), 0))
    return boxes


def cut(img, box):
    x0, y0, x1, y1, _ = box
    crop = img.crop((x0 - 2, y0 - 2, x1 + 3, y1 + 3)).convert("RGBA")
    px = crop.load()
    w, h = crop.size
    # remove o fundo (cinza e grade) a partir das bordas, e setas/brilhos
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    seen = set(q)
    while q:
        x, y = q.popleft()
        c = px[x, y]
        if not (is_bg(c) or is_arrow(c) or c[3] == 0):
            continue
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if 0 <= n[0] < w and 0 <= n[1] < h and n not in seen:
                seen.add(n)
                q.append(n)
    remove_arrow_islands(crop)
    small = crop.resize((max(1, int(w * SCALE)), max(1, int(h * SCALE))), Image.BOX)
    alpha = small.getchannel("A").point(lambda a: 255 if a > 140 else 0)
    rgb = small.convert("RGB").quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT).convert("RGB")
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return keep_main(out)


def keep_main(img, min_fraction=0.12):
    px = img.load()
    w, h = img.size
    label = {}
    comps = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and (x, y) not in label:
                cid = len(comps)
                pts = []
                q = deque([(x, y)])
                label[(x, y)] = cid
                while q:
                    cx, cy = q.popleft()
                    pts.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            n = (cx + dx, cy + dy)
                            if 0 <= n[0] < w and 0 <= n[1] < h and px[n][3] and n not in label:
                                label[n] = cid
                                q.append(n)
                comps.append(pts)
    biggest = max(len(c) for c in comps)
    for c in comps:
        if len(c) < biggest * min_fraction:
            for p in c:
                px[p] = (0, 0, 0, 0)
    return img.crop(img.getbbox())


## Ajustes manuais: (personagem, animação, quadro) -> largura máxima (remove setas da folha
## que encostam no desenho e não podem ser separadas pela cor).
MANUAL_CLIP = {("toro", "run", 2): 49}


def main():
    for ch in CHARS:
        src = Image.open(os.path.join(ROOT, "assets/reference/anim_%s.jpg" % ch)).convert("RGB")
        out_dir = os.path.join(ROOT, "assets/sprites/frames", ch)
        os.makedirs(out_dir, exist_ok=True)
        for anim, (y0, y1) in BANDS.items():
            comps = components(src, y0, y1, EXPECTED[anim])
            for i, box in enumerate(comps):
                frame = cut(src, box)
                clip = MANUAL_CLIP.get((ch, anim, i))
                if clip:
                    frame = keep_main(frame.crop((0, 0, clip, frame.height)))
                frame.save(os.path.join(out_dir, "%s_%d.png" % (anim, i)))
        print(ch, "ok")


if __name__ == "__main__":
    main()
