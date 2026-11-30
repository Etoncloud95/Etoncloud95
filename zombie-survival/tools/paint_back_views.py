#!/usr/bin/env python3
"""Pinta as vistas de COSTAS de Clara e Toro (a arte de referência só tem a frente).
Marcos já tem costas desenhadas (characters/marcos_back.png).

Método: espelha a frente e repinta regiões preservando o sombreado (luminância):
- Clara: rosto -> cabelo + rabo de cavalo; abertura da jaqueta -> jaqueta;
  mochila (a do Marcos, recolorida) nas costas.
- Toro: máscara de solda -> nuca (pele) com a tira da máscara; peito -> regata
  branca; suspensórios em X.
Saída: assets/sprites/characters/<id>_backview.png
    python3 -I tools/paint_back_views.py
"""
from PIL import Image, ImageOps, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CH = os.path.join(ROOT, "assets/sprites/characters")


def lum(c):
    return c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11


def is_skin(c):
    r, g, b = c[:3]
    return r > 120 and r > g + 12 and g > b - 5 and r - b > 35 and g > 60


def shade(base, k):
    k = max(0.45, min(1.45, k))
    k = round(k * 5) / 5  # poucos tons (pixel art)
    return tuple(min(255, int(v * k)) for v in base) + (255,)


def outline_px(px, w, h, x, y):
    return any(not (0 <= x + dx < w and 0 <= y + dy < h) or px[x + dx, y + dy][3] == 0
               for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


def _ellipse_shaded(img, box, base, outline=(28, 20, 16, 255), light=(0.35, 0.25)):
    """Elipse com sombreado em poucos tons (luz vindo do alto à esquerda) e contorno."""
    x0, y0, x1, y1 = box
    px = img.load()
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
    lx, ly = cx - rx * light[0] * 2, cy - ry * light[1] * 2
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            d = dx * dx + dy * dy
            if d > 1.0:
                continue
            if d > 0.8:
                px[x, y] = outline
                continue
            dl = ((x - lx) / rx) ** 2 + ((y - ly) / ry) ** 2
            k = 1.25 if dl < 0.35 else (1.0 if dl < 1.1 else 0.78)
            if (x + y) % 2 == 0 and 0.9 < dl < 1.3:
                k = 0.9  # pontilhado na transição
            px[x, y] = shade(base, k)


def clara():
    img = ImageOps.mirror(Image.open(os.path.join(CH, "clara_front.png")).convert("RGBA"))
    w, h = img.size
    src = img.copy().load()
    px = img.load()
    hair = (98, 66, 44)
    jacket = (74, 98, 56)
    cap = (92, 104, 70)
    # apaga aba do boné e rosto (abaixo da copa), sem tocar na aljava (x < 16)
    for y in range(10, 28):
        for x in range(16, 48):
            px[x, y] = (0, 0, 0, 0)
    # nuca com cabelo
    _ellipse_shaded(img, (23, 5, 44, 28), hair)
    # recoloca a copa do boné (linhas 0-10 originais) e a faixa de trás
    for y in range(0, 11):
        for x in range(16, 48):
            if src[x, y][3]:
                px[x, y] = src[x, y]
    d = ImageDraw.Draw(img)
    d.rectangle([23, 10, 44, 11], fill=shade(cap, 0.8))
    d.line([(23, 12), (44, 12)], fill=(30, 26, 20, 255))
    # rabo de cavalo saindo da abertura do boné
    for i, y in enumerate(range(11, 36)):
        half = 3 if i < 6 else (2 if i < 18 else 1)
        cx = 34 + i // 8
        for x in range(cx - half - 1, cx + half + 2):
            edge = x in (cx - half - 1, cx + half + 1)
            px[x, y] = (30, 22, 18, 255) if edge else shade(hair, 1.15 if x < cx else 0.85)
    # jaqueta fechada nas costas (peito/camiseta que aparecia na frente)
    for y in range(28, int(h * 0.52)):
        for x in range(int(w * 0.28), int(w * 0.76)):
            c = src[x, y]
            if c[3] and not outline_px(src, w, h, x, y) and (is_skin(c) or lum(c) > 150):
                px[x, y] = shade(jacket, lum(c) / 140.0)
    # mochila (do Marcos), menor e mais escura
    mb = Image.open(os.path.join(CH, "marcos_back.png")).convert("RGBA")
    bag = mb.crop((int(mb.width * 0.22), int(mb.height * 0.24), int(mb.width * 0.8), int(mb.height * 0.52)))
    bag = _keep_bag(bag)
    bw = int(w * 0.46)
    bag = bag.resize((bw, int(bag.height * bw / bag.width)), Image.NEAREST)
    bag = _tint(bag, (0.8, 0.74, 0.62))
    img.alpha_composite(bag, (int(w * 0.29), int(h * 0.31)))
    return img


def _keep_bag(bag):
    """Só os pixels marrons/oliva da mochila (tira a jaqueta vermelha ao redor)."""
    px = bag.load()
    for y in range(bag.height):
        for x in range(bag.width):
            r, g, b, a = px[x, y]
            if a and r > g * 1.35 and r > 70:  # vermelho da jaqueta/capuz
                px[x, y] = (0, 0, 0, 0)
    return bag


def _tint(img, f):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r * f[0]), int(g * f[1]), int(b * f[2]), a)
    return out


# Nas folhas de animação enviadas o Toro usa regata LARANJA (a referência antiga era branca).
TANK = (222, 120, 44)


def _tank_orange(img):
    """Regata branca da referência -> laranja, como nas folhas de animação."""
    out = img.copy()
    px = out.load()
    w, h = out.size
    for y in range(int(h * 0.22), int(h * 0.62)):
        for x in range(int(w * 0.3), int(w * 0.7)):
            r, g, b, a = px[x, y]
            if a and min(r, g, b) > 120 and max(r, g, b) - min(r, g, b) < 40:
                px[x, y] = shade(TANK, lum((r, g, b)) / 190.0)
    return out


def toro_front():
    return _tank_orange(Image.open(os.path.join(CH, "toro_front.png")).convert("RGBA"))


def toro():
    img = ImageOps.mirror(Image.open(os.path.join(CH, "toro_front.png")).convert("RGBA"))
    w, h = img.size
    src = img.copy().load()
    px = img.load()
    skin = (198, 142, 104)
    tank = TANK
    # apaga a máscara (cabeça e queixo) e desenha a nuca careca
    for y in range(0, 31):
        for x in range(43, 79):
            if y < 30 or not is_skin(src[x, y]):
                px[x, y] = (0, 0, 0, 0)
    _ellipse_shaded(img, (46, 1, 74, 31), skin)
    d = ImageDraw.Draw(img)
    # pescoço grosso
    d.rectangle([52, 28, 68, 33], fill=shade(skin, 0.82))
    # orelhas
    for ex in (44, 74):
        d.rectangle([ex, 13, ex + 2, 19], fill=shade(skin, 0.9))
        d.rectangle([ex, 13, ex + 2, 13], fill=(40, 28, 22, 255))
    # bordas da máscara aparecendo dos lados e a tira com a catraca
    for ex in (46, 72):
        d.rectangle([ex, 6, ex + 2, 22], fill=(58, 58, 62, 255))
    d.rectangle([47, 12, 73, 15], fill=(44, 44, 48, 255))
    d.line([(47, 12), (73, 12)], fill=(78, 78, 84, 255))
    d.rectangle([56, 10, 64, 17], fill=(70, 70, 76, 255))
    d.rectangle([58, 12, 62, 15], fill=(120, 120, 128, 255))
    # regata branca nas costas
    for y in range(31, int(h * 0.56)):
        for x in range(int(w * 0.36), int(w * 0.65)):
            c = src[x, y]
            if c[3] and not outline_px(src, w, h, x, y) and is_skin(c):
                px[x, y] = shade(tank, lum(c) / 170.0)
    img = _tank_orange(img)
    px = img.load()
    d = ImageDraw.Draw(img)
    # suspensórios em X
    top_l, top_r = (int(w * 0.40), int(h * 0.27)), (int(w * 0.60), int(h * 0.27))
    bot_l, bot_r = (int(w * 0.43), int(h * 0.56)), (int(w * 0.57), int(h * 0.56))
    for a, b in ((top_l, bot_r), (top_r, bot_l)):
        d.line([a, b], fill=(70, 46, 30, 255), width=3)
    d.rectangle([int(w * 0.48), int(h * 0.40), int(w * 0.52), int(h * 0.43)], fill=(150, 120, 60, 255))
    return img


if __name__ == "__main__":
    clara().save(os.path.join(CH, "clara_backview.png"))
    toro().save(os.path.join(CH, "toro_backview.png"))
    toro_front().save(os.path.join(CH, "toro_frontview.png"))
    print("costas pintadas: clara_backview.png, toro_backview.png")
