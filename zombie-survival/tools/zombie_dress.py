"""Variações de zumbi (roupas, acessórios e tom de pele) pintadas sobre a arte
base dos zumbis. Usado por tools/build_character_sheets.py ("dress": <variante>).

Cada pixel da arte base é classificado (contorno, pele, cabelo, camisa, calça,
sapato) por cor e faixa de altura; a roupa nova recebe a cor da variante com o
sombreado original (luminância) em poucos tons, e os acessórios são desenhados
por cima (bonés, capacetes, gravata, listras...).
"""
from PIL import Image, ImageDraw


def lum(c):
    return c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11


def _skin(c, strict=False):
    """Pele de zumbi = verde-amarelada. Roupas da arte base são cinza/bege/marrom,
    às vezes esverdeadas: abaixo da cintura o critério é mais rígido."""
    r, g, b = c[:3]
    l = max(lum(c), 1.0)
    gr, gb = (g - r) / l, (g - b) / l
    if strict:
        return gr >= 0.14 and gb >= 0.15
    return gr >= 0.09 and gb >= 0.12


def _tone(base, l, ref=125.0, steps=5):
    k = max(0.4, min(1.5, l / ref))
    k = round(k * steps) / steps
    return tuple(min(255, int(v * k)) for v in base) + (255,)


def _h(x, y):
    return ((x * 73856093) ^ (y * 19349663)) & 0xFFFF


SKINS = {
    "green": None, "pale": (178, 186, 172), "blue": (132, 158, 168), "dark": (112, 132, 96), "sick": (176, 180, 120),
}

VARIANTS = {
    # roupa: shirt / pants (cores), padrão, acessórios, pele
    "police":    {"shirt": (52, 70, 120), "pants": (36, 44, 74), "acc": ["cap_police", "belt"], "skin": "pale"},
    "doctor":    {"shirt": (226, 228, 222), "pants": (120, 170, 190), "coat": True, "acc": ["stetho"], "skin": "blue"},
    "worker":    {"shirt": (236, 120, 34), "pants": (58, 66, 92), "acc": ["hardhat", "vest_stripes"], "skin": "green"},
    "farmer":    {"shirt": (176, 52, 44), "pants": (64, 92, 150), "pattern": "plaid", "acc": ["straw_hat", "overall"], "skin": "dark"},
    "soldier":   {"shirt": (110, 120, 70), "pants": (96, 104, 62), "pattern": "camo", "acc": ["helmet"], "skin": "dark"},
    "firefighter": {"shirt": (150, 120, 70), "pants": (120, 96, 56), "acc": ["fire_helmet", "reflect"], "skin": "sick"},
    "prisoner":  {"shirt": (232, 112, 30), "pants": (226, 106, 28), "acc": [], "skin": "pale"},
    "woman":     {"shirt": (128, 60, 120), "pants": None, "dress": True, "acc": ["long_hair"], "skin": "blue"},
    "jogger":    {"shirt": (50, 96, 200), "pants": (44, 84, 180), "acc": ["headband", "track_stripes"], "skin": "sick"},
    "exec":      {"shirt": (220, 220, 214), "pants": (44, 44, 52), "acc": ["tie"], "skin": "pale"},
}


def dress(img, variant):
    v = VARIANTS[variant]
    img = img.copy()
    w, h = img.size
    src = img.copy().load()
    px = img.load()
    bbox = img.getbbox()
    top, bot = bbox[1], bbox[3]
    H = bot - top
    waist = top + int(H * 0.52)
    head_end = top + int(H * 0.2)
    skin_col = SKINS[v.get("skin", "green")]
    for y in range(h):
        for x in range(w):
            c = src[x, y]
            if not c[3] or lum(c) < 42:
                continue  # transparente ou contorno
            l = lum(c)
            if _skin(c, strict=y >= waist) or (y < head_end and _skin(c)):
                if skin_col:
                    px[x, y] = _tone(skin_col, l, 150.0)
                if v.get("dress") and y > top + int(H * 0.78):
                    pass
                continue
            if y < head_end:
                continue  # cabelo/olhos/boca
            if y < waist:
                col = v["shirt"]
            else:
                if y > top + int(H * 0.93):
                    continue  # sapatos
                if v.get("coat") and y < top + int(H * 0.7):
                    col = v["shirt"]
                elif v.get("dress"):
                    if y < top + int(H * 0.76):
                        col = v["shirt"]
                    else:
                        px[x, y] = _tone(skin_col or (140, 160, 120), l * 1.1, 150.0)
                        continue
                else:
                    col = v["pants"]
            pat = v.get("pattern")
            k = 1.0
            if pat == "plaid":
                if (x // 3) % 2 == 0 and (y // 3) % 2 == 0:
                    k = 0.65
                elif (x // 3) % 2 == 0 or (y // 3) % 2 == 0:
                    k = 0.82
            elif pat == "camo":
                k = (0.6, 1.0, 1.3, 0.8)[_h(x // 4, y // 4) % 4]
            px[x, y] = _tone(col, l * k)
    _accessories(img, v, top, H)
    return img


def _row_span(img, y):
    px = img.load()
    xs = [x for x in range(img.width) if px[x, y][3]]
    return (min(xs), max(xs)) if xs else None


def _head_span(img, top, H):
    """Largura da cabeça: linha mais larga entre o topo e 15% da altura."""
    best = None
    for y in range(top, top + int(H * 0.15)):
        s = _row_span(img, y)
        if s and (best is None or s[1] - s[0] > best[1] - best[0]):
            best = s
    return best or (img.width // 2 - 4, img.width // 2 + 4)


def _torso_span(img, top, H):
    """Largura do tronco medida logo acima da cintura (sem os braços esticados)."""
    best = None
    for f in (0.5, 0.48, 0.46):
        sp = _row_span(img, top + int(H * f))
        if sp and (best is None or sp[1] - sp[0] < best[1] - best[0]):
            best = sp
    return best


def _accessories(img, v, top, H):
    d = ImageDraw.Draw(img)
    hx0, hx1 = _head_span(img, top, H)
    hc = (hx0 + hx1) // 2
    tsp = _torso_span(img, top, H) or (hx0 - 4, hx1 + 4)

    def clip(sp):
        return (max(sp[0], tsp[0]), min(sp[1], tsp[1])) if sp else None
    O = (24, 20, 18, 255)
    for a in v.get("acc", []):
        if a == "cap_police":
            y0 = top - 1
            d.rectangle([hx0, y0, hx1, y0 + max(3, H // 22)], fill=(34, 44, 84, 255), outline=O)
            d.rectangle([hx0 - 1, y0 + max(3, H // 22), hx1 + 3, y0 + max(3, H // 22) + 1], fill=(20, 22, 30, 255))
            d.point((hc, y0 + 2), fill=(230, 200, 80, 255))
        elif a == "hardhat":
            d.chord([hx0 - 1, top - 3, hx1 + 1, top + H // 9], 180, 360, fill=(250, 206, 40, 255), outline=O)
            d.line([(hx0 - 3, top + H // 18), (hx1 + 3, top + H // 18)], fill=(220, 170, 30, 255), width=2)
        elif a == "helmet":
            d.chord([hx0 - 2, top - 3, hx1 + 2, top + H // 8], 180, 360, fill=(82, 96, 58, 255), outline=O)
        elif a == "fire_helmet":
            d.chord([hx0 - 2, top - 4, hx1 + 2, top + H // 8], 180, 360, fill=(196, 40, 32, 255), outline=O)
            d.line([(hx0 - 4, top + H // 16 + 1), (hx1 + 5, top + H // 16 + 1)], fill=(150, 28, 24, 255), width=2)
            d.point((hc, top), fill=(240, 210, 90, 255))
        elif a == "straw_hat":
            yb = top + H // 20
            d.rectangle([hx0 - 5, yb, hx1 + 5, yb + 1], fill=(222, 190, 110, 255), outline=O)
            d.rectangle([hx0 + 1, top - 3, hx1 - 1, yb], fill=(232, 202, 122, 255), outline=O)
            d.line([(hx0 + 1, yb - 1), (hx1 - 1, yb - 1)], fill=(150, 60, 40, 255))
        elif a == "headband":
            y = top + H // 14
            d.line([(hx0, y), (hx1, y)], fill=(220, 40, 40, 255), width=2)
        elif a == "long_hair":
            hair = (60, 40, 30, 255)
            for side in (hx0 - 1, hx1 - 1):
                d.rectangle([side, top + 1, side + 2, top + int(H * 0.3)], fill=hair)
            d.rectangle([hx0, top - 1, hx1, top + 2], fill=hair)
        elif a == "tie":
            y0 = top + int(H * 0.22)
            s = tsp
            cx = (s[0] + s[1]) // 2 if s else hc
            d.polygon([(cx, y0), (cx + 2, y0 + 3), (cx + 1, y0 + int(H * 0.2)), (cx - 1, y0 + int(H * 0.2)), (cx - 2, y0 + 3)], fill=(180, 30, 36, 255))
        elif a == "belt":
            y = top + int(H * 0.51)
            s = clip(_row_span(img, y))
            if s:
                d.line([(s[0] + 2, y), (s[1] - 2, y)], fill=(24, 24, 24, 255), width=2)
                d.point(((s[0] + s[1]) // 2, y), fill=(200, 180, 80, 255))
        elif a == "vest_stripes" or a == "reflect":
            for f in (0.33, 0.44):
                y = top + int(H * f)
                s = clip(_row_span(img, y))
                if s:
                    d.line([(s[0] + 3, y), (s[1] - 3, y)], fill=(246, 236, 90, 255), width=2)
        elif a == "track_stripes":
            for f in (0.62, 0.72, 0.82):
                y = top + int(H * f)
                s = _row_span(img, y)
                if s:
                    d.point((s[0] + 2, y), fill=(240, 240, 240, 255))
                    d.point((s[1] - 2, y), fill=(240, 240, 240, 255))
        elif a == "overall":
            y0, y1 = top + int(H * 0.28), top + int(H * 0.53)
            s = tsp
            if s:
                cx = (s[0] + s[1]) // 2
                for sx in (cx - max(3, (s[1] - s[0]) // 5), cx + max(3, (s[1] - s[0]) // 5)):
                    d.line([(sx, y0), (sx, y1)], fill=(64, 92, 150, 255), width=2)
                d.rectangle([cx - 4, top + int(H * 0.44), cx + 4, y1], fill=(64, 92, 150, 255))
        elif a == "stetho":
            y = top + int(H * 0.24)
            d.arc([hc - 5, y - 2, hc + 5, y + 8], 0, 180, fill=(30, 30, 34, 255))
            d.point((hc + 1, y + 9), fill=(190, 190, 200, 255))
