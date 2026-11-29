#!/usr/bin/env python3
"""Gera as folhas de animação (sprite sheets) dos personagens e zumbis a partir dos
sprites recortados por tools/extract_sprites.py.

Para cada personagem: vistas front/back/side × animações (idle, walk, run, attack,
hurt, death, climb, swim). As animações são deformações em pixel art do sprite
estático (pernas alternando, balanço, avanço, queda). Vistas ausentes na
referência são DERIVADAS (provisório) — substitua por arte final quando existir.

Saída: assets/sprites/sheets/<id>.png + <id>.json
    python3 -I tools/build_character_sheets.py
"""
from PIL import Image, ImageOps
import colorsys, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SP = os.path.join(ROOT, "assets/sprites")
OUT = os.path.join(SP, "sheets")

VIEWS = ["front", "back", "side"]
# anim -> (fps, loop, nº de quadros)
ANIMS = {
    "idle": (3, True, 2), "walk": (8, True, 4), "run": (12, True, 4), "attack": (12, False, 3),
    "hurt": (10, False, 2), "death": (6, False, 4), "climb": (6, True, 2), "swim": (4, True, 2),
}

# id -> fontes das vistas + opções
CHARACTERS = {
    "marcos": {"front": "characters/marcos_front", "back": "characters/marcos_back", "side": "characters/marcos_front",
               "hair": (92, 56, 38), "height_m": 1.8},
    "clara": {"front": "characters/clara_front", "side": "characters/clara_back", "back": None,
              "hair": (96, 66, 44), "height_m": 1.72, "head_box": (0.15, 0.85, 0.2)},
    "toro": {"front": "characters/toro_front", "back": None, "side": "characters/toro_front",
             "hair": (96, 96, 100), "height_m": 1.85, "head_box": (0.3, 0.7, 0.24)},
    "zombie_common": {"front": "zombies/common_front", "side": "zombies/common_reach", "back": None,
                      "hair": None, "height_m": 1.8},
    "zombie_fast": {"front": "zombies/fast_side", "side": "zombies/fast_side", "back": None,
                    "hair": None, "height_m": 1.65},
    "zombie_robust": {"front": "zombies/common_front", "side": "zombies/common_reach", "back": None,
                      "hair": None, "height_m": 1.8, "tint": {"hue": -0.04, "sat": 0.9, "val": 0.78}, "widen": 1.25},
    "zombie_screamer": {"front": "zombies/common_front", "side": "zombies/common_reach", "back": None,
                        "hair": None, "height_m": 1.8, "tint": {"hue": 0.42, "sat": 0.55, "val": 1.05}},
    "boss_brute": {"front": "zombies/brute_front", "side": "zombies/brute_front", "back": None,
                   "hair": None, "height_m": 1.8, "head_box": (0.36, 0.64, 0.3)},
}


def load(name):
    return Image.open(os.path.join(SP, name + ".png")).convert("RGBA")


def tint(img, t):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s > 0.12:  # mantém contornos/cinzas
                h = (h + t.get("hue", 0)) % 1.0
                s = min(1.0, s * t.get("sat", 1))
            v = min(1.0, v * t.get("val", 1))
            r, g, b = colorsys.hsv_to_rgb(h, s, v)
            px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
    return out


def widen(img, f):
    return img.resize((int(img.width * f), img.height), Image.NEAREST)


def derive_back(front, hair, head_box=(0.0, 1.0, 0.2)):
    """Costas provisórias: espelha a frente e troca o rosto pela nuca/cabelo,
    preservando o sombreado (luminância suavizada) para não virar uma mancha."""
    img = ImageOps.mirror(front)
    src = img.copy().load()
    px = img.load()
    w, h = img.size
    x0, x1, head_end = int(w * head_box[0]), int(w * head_box[1]), int(h * head_box[2])
    def lum(c):
        return (c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11)
    region = [(x, y) for y in range(head_end) for x in range(x0, x1) if src[x, y][3]]
    if not region:
        return img
    if hair is None:
        light = [src[x, y] for x, y in region if lum(src[x, y]) > 70]
        hair = tuple(int(sum(c[i] for c in light) / max(len(light), 1)) for i in range(3)) if light else (110, 130, 100)
        hair = tuple(int(c * 0.85) for c in hair)
    avg = sum(lum(src[x, y]) for x, y in region) / len(region)
    for x, y in region:
        border = any(not (0 <= x + dx < w and 0 <= y + dy < h) or src[x + dx, y + dy][3] == 0
                     for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if border:
            continue
        acc, n = 0.0, 0
        for dx in (-2, -1, 0, 1, 2):
            for dy in (-2, -1, 0, 1, 2):
                if 0 <= x + dx < w and 0 <= y + dy < h and src[x + dx, y + dy][3]:
                    acc += lum(src[x + dx, y + dy]); n += 1
        k = max(0.55, min(1.35, (acc / n) / max(avg, 1)))
        k = round(k * 4) / 4  # poucos tons (pixel art)
        px[x, y] = (min(255, int(hair[0] * k)), min(255, int(hair[1] * k)), min(255, int(hair[2] * k)), 255)
    return tint(img, {"val": 0.9})


def canvas_size(views):
    m = max(max(v.width, v.height) for v in views.values())
    return m + 10


def place(img, S, dx=0, dy=0):
    """Coloca o sprite com os pés na linha de base (S-3), centralizado."""
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    c.alpha_composite(img, ((S - img.width) // 2 + dx, S - 3 - img.height + dy))
    return c


def shift_region(img, box, dx, dy):
    """Move um retângulo da imagem (pernas, tronco) — deformação em pixel art."""
    x0, y0, x1, y1 = box
    part = img.crop(box)
    out = img.copy()
    blank = Image.new("RGBA", part.size, (0, 0, 0, 0))
    out.paste(blank, (x0, y0))
    out.alpha_composite(part, (x0 + dx, y0 + dy))
    return out


def legs_step(img, view, amount):
    """Passo: na frente/costas uma perna sobe; de lado as pernas se abrem."""
    w, h = img.size
    hip = int(h * 0.6)
    if view == "side":
        out = img.copy()
        legs = img.crop((0, hip, w, h))
        out.paste(Image.new("RGBA", legs.size, (0, 0, 0, 0)), (0, hip))
        lp = legs.load()
        res = Image.new("RGBA", legs.size, (0, 0, 0, 0))
        rp = res.load()
        for y in range(legs.height):
            k = int(round(amount * (y / max(legs.height - 1, 1))))
            for x in range(legs.width):
                c = lp[x, y]
                if c[3]:
                    nx = x + (k if x < w // 2 else -k)
                    if 0 <= nx < legs.width:
                        rp[nx, y] = c
        out.alpha_composite(res, (0, hip))
        return out
    half = w // 2
    if amount > 0:
        return shift_region(img, (0, hip, half, h), 0, -abs(amount))
    return shift_region(img, (half, hip, w, h), 0, -abs(amount))


def lean(img, px_amount):
    """Inclina o tronco (cisalhamento das linhas de cima)."""
    w, h = img.size
    src = img.load()
    out = Image.new("RGBA", (w + abs(px_amount) * 2, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        k = int(round(px_amount * max(0.0, 1.0 - y / (h * 0.6))))
        for x in range(w):
            c = src[x, y]
            if c[3]:
                op[x + abs(px_amount) + k, y] = c
    return out.crop(out.getbbox())


def flash(img, color, amount):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r + (color[0] - r) * amount), int(g + (color[1] - g) * amount), int(b + (color[2] - b) * amount), a)
    return out


def rotate(img, deg):
    return img.rotate(deg, resample=Image.NEAREST, expand=True)


def frames_for(anim, view, img, S):
    w, h = img.size
    f = []
    if anim == "idle":
        f = [place(img, S), place(shift_region(img, (0, 0, w, int(h * 0.55)), 0, 1), S)]
    elif anim in ("walk", "run"):
        a = 3 if anim == "walk" else 5
        base = lean(img, 3 if (anim == "run" and view == "side") else 0) if view == "side" else img
        f = [place(legs_step(base, view, a), S, 0, -1), place(base, S), place(legs_step(base, view, -a), S, 0, -1), place(base, S)]
    elif anim == "attack":
        up = int(h * 0.58)
        wind = shift_region(img, (0, 0, w, up), -2 if view == "side" else 0, 1)
        strike = shift_region(img, (0, 0, w, up), 4 if view == "side" else 0, 3 if view != "side" else 0)
        f = [place(wind, S), place(strike, S), place(img, S)]
    elif anim == "hurt":
        f = [place(flash(img, (255, 255, 255), 0.6), S, -2), place(flash(img, (255, 80, 80), 0.35), S, -1)]
    elif anim == "death":
        f = [place(flash(img, (255, 80, 80), 0.3), S), place(rotate(img, -25), S), place(rotate(img, -60), S),
             place(flash(rotate(img, -90), (40, 0, 0), 0.25), S)]
    elif anim == "climb":
        up = int(h * 0.55)
        half = w // 2
        a = shift_region(shift_region(img, (0, 0, half, up), 0, -3), (half, 0, w, up), 0, 1)
        b = shift_region(shift_region(img, (0, 0, half, up), 0, 1), (half, 0, w, up), 0, -3)
        f = [place(a, S), place(b, S)]
    elif anim == "swim":
        cut = int(h * 0.5)
        top = img.crop((0, 0, w, cut))
        f = [place(top, S, 0, h - cut), place(top, S, 0, h - cut - 2)]
    return f


def build(cid, spec):
    views = {}
    for v in VIEWS:
        src = spec.get(v)
        views[v] = load(src) if src else None
    if views["back"] is None:
        views["back"] = derive_back(views["front"], spec.get("hair"), spec.get("head_box", (0.0, 1.0, 0.2)))
    if spec.get("tint"):
        views = {k: tint(v, spec["tint"]) for k, v in views.items()}
    if spec.get("widen"):
        views = {k: widen(v, spec["widen"]) for k, v in views.items()}
    S = canvas_size(views)
    rows = []
    meta = {"cell": S, "baseline": S - 3, "sprite_height": max(v.height for v in views.values()),
            "height_m": spec["height_m"], "anims": {}, "derived_back": spec.get("back") is None}
    for anim, (fps, loop, _n) in ANIMS.items():
        for v in VIEWS:
            fr = frames_for(anim, v, views[v], S)
            meta["anims"]["%s_%s" % (anim, v)] = {"row": len(rows), "frames": len(fr), "fps": fps, "loop": loop}
            rows.append(fr)
    cols = max(len(r) for r in rows)
    sheet = Image.new("RGBA", (cols * S, len(rows) * S), (0, 0, 0, 0))
    for ri, r in enumerate(rows):
        for ci, fr in enumerate(r):
            sheet.alpha_composite(fr, (ci * S, ri * S))
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, cid + ".png"))
    with open(os.path.join(OUT, cid + ".json"), "w") as fh:
        json.dump(meta, fh, indent=1)
    # retrato (frente) para a tela de seleção
    views["front"].save(os.path.join(OUT, cid + "_portrait.png"))
    print(cid, sheet.size, "cell", S)


if __name__ == "__main__":
    for cid, spec in CHARACTERS.items():
        build(cid, spec)
