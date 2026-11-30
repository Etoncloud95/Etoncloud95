#!/usr/bin/env python3
"""Gera a arte provisória do cenário em estilo pixel art 2.5D (não "blocos"):

- texturas 64x64 repetíveis, pintadas com rampas de cor + pontilhado ordenado
  (assets/textures/<id>.png)
- vegetação em sprites com contorno (assets/sprites/environment/<id>.png)

Determinístico (sementes fixas). Substitua os PNGs por arte final quando houver.
    python3 -I tools/generate_environment_art.py
"""
from PIL import Image
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_art_v2 as v2

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(ROOT, "assets/textures")
ENV = os.path.join(ROOT, "assets/sprites/environment")
N = 64
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*cols):
    return [hexc(c) for c in cols]


class Noise:
    """Ruído de valor periódico (repetível nas bordas)."""
    def __init__(self, seed, period):
        r = random.Random(seed)
        self.p = period
        self.g = [[r.random() for _ in range(period)] for _ in range(period)]

    def at(self, x, y):
        p = self.p
        x0, y0 = int(math.floor(x)) % p, int(math.floor(y)) % p
        x1, y1 = (x0 + 1) % p, (y0 + 1) % p
        fx, fy = x - math.floor(x), y - math.floor(y)
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a = self.g[y0][x0] + (self.g[y0][x1] - self.g[y0][x0]) * fx
        b = self.g[y1][x0] + (self.g[y1][x1] - self.g[y1][x0]) * fx
        return a + (b - a) * fy


def fbm(seed, size=N, octaves=((4, 0.6), (8, 0.3), (16, 0.1))):
    layers = [(Noise(seed + i * 17, f), f / size, w) for i, (f, w) in enumerate(octaves)]
    return [[sum(n.at(x * s, y * s) * w for n, s, w in layers) for x in range(size)] for y in range(size)]


def shade(pal, v, x, y):
    """Valor 0..1 -> cor da rampa com pontilhado ordenado (Bayer 4x4)."""
    v = max(0.0, min(0.999, v))
    pos = v * (len(pal) - 1)
    i = int(pos)
    frac = pos - i
    if frac > (BAYER[y % 4][x % 4] + 0.5) / 16 and i + 1 < len(pal):
        i += 1
    return pal[i]


def tex_from(seed, pal, contrast=1.0, bias=0.0, size=N):
    nz = fbm(seed, size)
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            v = (nz[y][x] - 0.5) * contrast + 0.5 + bias
            px[x, y] = shade(pal, v, x, y)
    return img


def strokes(img, seed, count, pal_light, pal_dark, length=(2, 4), vertical=True):
    r = random.Random(seed)
    px = img.load()
    w, h = img.size
    for _ in range(count):
        x, y = r.randrange(w), r.randrange(h)
        L = r.randint(*length)
        col = r.choice(pal_light) if r.random() < 0.55 else r.choice(pal_dark)
        for i in range(L):
            xx, yy = (x, (y - i) % h) if vertical else ((x + i) % w, y)
            px[xx, yy] = col


# ------------------------------------------------------------------ texturas

def grass(seed=1, pal=None):
    pal = pal or ramp("#2f5a2a", "#3d7033", "#4c853b", "#5d9a44", "#73ad4f")
    img = tex_from(seed, pal, 1.4)
    strokes(img, seed + 1, 220, [pal[4], hexc("#86bd5c")], [pal[0], pal[1]], (2, 4))
    r = random.Random(seed + 2)
    px = img.load()
    for _ in range(6):  # florzinhas
        x, y = r.randrange(N), r.randrange(N)
        px[x, y] = r.choice([hexc("#e8d86a"), hexc("#f2f0e6"), hexc("#d98ab0")])
    return img


def dirt(seed=3):
    pal = ramp("#5a4331", "#6d523b", "#7f6146", "#917152", "#a58460")
    img = tex_from(seed, pal, 1.5)
    r = random.Random(seed)
    px = img.load()
    for _ in range(40):  # pedrinhas
        x, y = r.randrange(N), r.randrange(N)
        px[x, y] = hexc("#b9a184")
        px[(x + 1) % N, (y + 1) % N] = pal[0]
    return img


def sand(seed=5):
    pal = ramp("#b59e6c", "#c6ae79", "#d4bd86", "#e0cb95")
    img = tex_from(seed, pal, 1.2)
    px = img.load()
    for y in range(0, N, 8):  # ondulações
        for x in range(N):
            yy = (y + int(2 * math.sin(x / 6.0))) % N
            px[x, yy] = pal[0]
    return img


def asphalt(seed=7):
    pal = ramp("#36363b", "#3f3f45", "#48484e", "#525258")
    img = tex_from(seed, pal, 1.3)
    r = random.Random(seed)
    px = img.load()
    for _ in range(3):  # rachaduras
        x, y = r.randrange(N), r.randrange(N)
        for i in range(r.randint(10, 22)):
            px[x % N, y % N] = hexc("#232327")
            x += r.choice([-1, 0, 1])
            y += 1
    for _ in range(50):
        px[r.randrange(N), r.randrange(N)] = hexc("#5f5f66")
    return img


def road(seed=8):
    """Asfalto com faixa central tracejada (u = largura, v = comprimento)."""
    img = asphalt(seed)
    px = img.load()
    for y in range(N):
        if (y // 8) % 2 == 0:
            for x in (31, 32):
                px[x, y] = hexc("#d8c25a")
    for y in range(N):
        px[1, y] = hexc("#8a8a8a")
        px[N - 2, y] = hexc("#8a8a8a")
    return img


def planks(seed=11, pal=None, board=8):
    pal = pal or ramp("#5b3a22", "#6e4729", "#815532", "#94643b", "#a87547")
    img = Image.new("RGB", (N, N))
    px = img.load()
    nz = fbm(seed)
    r = random.Random(seed)
    offs = [r.uniform(-0.15, 0.15) for _ in range(N // board)]
    for y in range(N):
        b = y // board
        for x in range(N):
            grain = 0.12 * math.sin((x + b * 13) / 3.0 + nz[y][x] * 6)
            v = 0.5 + offs[b] + grain + (nz[y][x] - 0.5) * 0.6
            if y % board == board - 1:
                v = -1
            px[x, y] = shade(pal, v, x, y) if v >= 0 else hexc("#2f1d12")
    for b in range(N // board):  # pregos e juntas
        jx = r.randrange(N)
        for y in range(b * board, b * board + board - 1):
            px[jx, y] = hexc("#3b2516")
        px[(jx + 3) % N, b * board + 2] = hexc("#bdb7ad")
    return img


def brick(seed=13):
    pal = ramp("#6e2f22", "#83392a", "#984433", "#ab5340")
    mortar = hexc("#b7ab98")
    img = Image.new("RGB", (N, N))
    px = img.load()
    nz = fbm(seed)
    r = random.Random(seed)
    tones = {}
    for y in range(N):
        row = y // 8
        off = 8 if row % 2 else 0
        for x in range(N):
            col = ((x + off) // 16)
            if y % 8 == 7 or (x + off) % 16 == 15:
                px[x, y] = mortar if (x + y) % 5 else hexc("#9c907e")
                continue
            t = tones.setdefault((row, col % (N // 16 + 1)), r.uniform(-0.2, 0.2))
            px[x, y] = shade(pal, 0.5 + t + (nz[y][x] - 0.5) * 0.7, x, y)
    return img


def shingles(seed=17, pal=None):
    pal = pal or ramp("#5a2320", "#702b26", "#87352d", "#9c4235")
    img = Image.new("RGB", (N, N))
    px = img.load()
    nz = fbm(seed)
    for y in range(N):
        row = y // 8
        off = 4 if row % 2 else 0
        for x in range(N):
            ty = y % 8
            tx = (x + off) % 8
            edge = ty == 7 or (ty > 4 and (tx == 0 or tx == 7))
            v = 0.75 - ty / 12.0 + (nz[y][x] - 0.5) * 0.6
            px[x, y] = pal[0] if edge else shade(pal, v, x, y)
    return img


def concrete(seed=19):
    pal = ramp("#7c7a74", "#8a8881", "#97958e", "#a5a39b")
    img = tex_from(seed, pal, 1.2)
    px = img.load()
    for x in range(N):
        px[x, 0] = hexc("#6b6964")
    for y in range(N):
        px[0, y] = hexc("#6b6964")
    return img


def metal(seed=23, pal=None):
    pal = pal or ramp("#4d565e", "#5c666f", "#6c7780", "#7e8a93", "#93a0a8")
    img = Image.new("RGB", (N, N))
    px = img.load()
    nz = fbm(seed)
    for y in range(N):
        for x in range(N):
            v = 0.5 + 0.35 * math.sin(x / 8.0 * math.tau) + (nz[y][x] - 0.5) * 0.5
            px[x, y] = shade(pal, v, x, y)
    return img


def rust(seed=29):
    img = metal(seed, ramp("#5a2c18", "#723a20", "#8a4a28", "#a15c32", "#b87342"))
    return img


def palisade(seed=31):
    pal = ramp("#4a3020", "#5e3d28", "#734c31", "#88603d", "#9b7149")
    img = Image.new("RGB", (N, N))
    px = img.load()
    nz = fbm(seed)
    for y in range(N):
        for x in range(N):
            lx = x % 16
            v = 0.85 - abs(lx - 7.5) / 9.0 + (nz[y][x] - 0.5) * 0.5
            px[x, y] = hexc("#2c1c12") if lx == 15 else shade(pal, v, x, y)
    return img


def stone(seed=37):
    pal = ramp("#56565a", "#66666a", "#77777a", "#88888a", "#9b9b9b")
    return tex_from(seed, pal, 1.6)


def hay(seed=41):
    pal = ramp("#8a6d2e", "#a6853a", "#bf9c48", "#d4b25a")
    img = tex_from(seed, pal, 1.2)
    strokes(img, seed, 260, [hexc("#e3c66d")], [hexc("#7a5d26")], (3, 6), vertical=False)
    return img


def water(seed=43):
    pal = ramp("#1f4f6e", "#25607f", "#2c7191", "#3483a3")
    img = tex_from(seed, pal, 1.0)
    px = img.load()
    r = random.Random(seed)
    for _ in range(14):
        x, y = r.randrange(N), r.randrange(N)
        for i in range(r.randint(3, 7)):
            px[(x + i) % N, y] = hexc("#7fc0d8")
    return img


def leaves(seed=47):
    pal = ramp("#1f3d22", "#2a5130", "#36663b", "#447b46")
    return tex_from(seed, pal, 1.5)


TEXTURES = {
    "grass": lambda: v2.grass_tex(fbm, N, 1, v2.ramp("#2c5528", "#3a6a31", "#4a7f3a", "#5a9343", "#6ea64e", "#86bb5e")),
    "grass_dark": lambda: v2.grass_tex(fbm, N, 2, v2.ramp("#1f3d22", "#2a4f2c", "#355f35", "#41713f", "#4f844a", "#63995a")),
    "dirt": lambda: v2.dirt_tex(fbm, N, 3, v2.ramp("#4e3a2a", "#5e4633", "#6d523b", "#7f6146", "#917152", "#a58460")), "sand": sand, "asphalt": asphalt, "road": road,
    "wood": planks,
    "wood_white": lambda: planks(12, ramp("#9a9488", "#b0aa9c", "#c4bfb1", "#d6d2c5", "#e6e3d8")),
    "wood_red": lambda: planks(14, ramp("#5e1d18", "#74251e", "#8a2f25", "#9e3a2d", "#b0473a"), board=16),
    "brick": brick,
    "roof_red": shingles,
    "roof_gray": lambda: shingles(18, ramp("#33363c", "#3f434a", "#4c5058", "#5a5f68")),
    "roof_green": lambda: shingles(20, ramp("#23402c", "#2c5136", "#376343", "#437652")),
    "concrete": concrete, "metal": metal, "rust": rust, "palisade": palisade, "rock": lambda: v2.rock_tex(N),
    "hay": hay, "water": water, "leaves": leaves,
    "car_paint": lambda: tex_from(57, ramp("#a9a9a9", "#bdbdbd", "#cfcfcf", "#dedede"), 0.8),
    "canvas": lambda: tex_from(53, ramp("#5b5a3c", "#6b6a47", "#7a7953", "#8a885e"), 1.0),
}


# ------------------------------------------------------------------ sprites de vegetação

OUTLINE = (24, 30, 22, 255)


def outline(img):
    px = img.load()
    w, h = img.size
    src = img.copy().load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] and src[nx, ny] != OUTLINE:
                    px[x, y] = OUTLINE
                    break
    return img


def pine(seed, w=64, h=128, snow=False):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#173322", "#1f4229", "#2a5432", "#36683c", "#457c47")
    trunk = ramp("#3b2618", "#523522", "#6a462c")
    cx = w // 2
    for y in range(h - 18, h - 2):
        for x in range(cx - 3, cx + 3):
            px[x, y] = (trunk[1] if cx - 2 <= x <= cx else trunk[2 if x > cx else 0]) + (255,)
    needles = Noise(seed + 99, 32)
    tiers = 5
    top = 6
    bottom = h - 16
    for t in range(tiers):
        ty0 = top + int((bottom - top) * t / tiers * 0.85)
        ty1 = ty0 + int((bottom - top) / tiers * 1.5)
        half = int(6 + (w / 2 - 6) * (t + 1) / tiers)
        for y in range(ty0, min(ty1, bottom)):
            k = (y - ty0) / max(ty1 - ty0, 1)
            hw = int(half * k) + 1
            jag = (y - ty0) > (ty1 - ty0) * 0.75
            for x in range(cx - hw, cx + hw + 1):
                if jag and (x // 3 + y) % 3 == 0 and abs(x - cx) > hw - 3:
                    continue
                light = 0.8 - (x - (cx - hw)) / max(2 * hw, 1) * 0.65 - k * 0.2 + (needles.at(x / 3.0, y / 2.0) - 0.5) * 0.5
                c = shade(pal, light, x, y)
                if snow and k < 0.35 and light > 0.45:
                    c = hexc("#e8eef2")
                px[x, y] = c + (255,)
    return outline(img)


def _canopy(px, w, h, blobs, pal, seed):
    nz = Noise(seed, 16)
    for y in range(h):
        for x in range(w):
            best = None
            for bx, by, br in blobs:
                d = math.hypot(x - bx, (y - by) * 1.1)
                if d < br and (best is None or by < best[1]):
                    best = (bx, by, br)
            if best:
                bx, by, br = best
                n = nz.at(x / 5.0, y / 5.0)
                light = 0.95 - ((x - bx) * 0.8 + (y - by)) / (2.0 * br) - y / h * 0.25 + (n - 0.5) * 0.55
                px[x, y] = shade(pal, light, x, y) + (255,)


def round_tree(seed, w=96, h=112, pal=None, dead=False):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = pal or ramp("#18361d", "#224a28", "#2f6034", "#3e7741", "#51904f", "#69a85f")
    trunk = ramp("#33241a", "#4a3324", "#634530", "#7a573d")
    cx = w // 2
    t0 = int(h * (0.35 if dead else 0.62))
    for y in range(t0, h - 1):
        tw = 3.5 + (y - t0) / max(h - t0, 1) * 2.5
        for x in range(int(cx - tw), int(cx + tw) + 1):
            v = 0.9 - (x - (cx - tw)) / (2 * tw) * 0.8
            px[x, y] = shade(trunk, v, x, y) + (255,)
    for i in range(3):  # raízes
        px[cx - 6 + i, h - 2] = trunk[0] + (255,)
        px[cx + 4 + i, h - 2] = trunk[0] + (255,)
    if dead:
        for _ in range(8):
            x, y = float(cx), float(t0 + 4)
            ang = r.uniform(-2.7, -0.45)
            for i in range(r.randint(14, 30)):
                x += math.cos(ang)
                y += math.sin(ang)
                ang += r.uniform(-0.3, 0.3)
                if 0 <= int(x) < w - 1 and 0 <= int(y) < h:
                    px[int(x), int(y)] = trunk[2] + (255,)
                    if i < 12:
                        px[int(x) + 1, int(y)] = trunk[0] + (255,)
        return outline(img)
    blobs = [(cx + r.randint(-26, 26), r.randint(20, 56), r.randint(13, 20)) for _ in range(9)]
    blobs.append((cx, 30, 24))
    blobs.append((cx, t0 - 10, 18))  # copa sempre encostada no tronco
    _canopy(px, w, h, blobs, pal, seed)
    return outline(img)


def bush(seed, w=56, h=34):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#1c3b20", "#27502b", "#346636", "#437d43", "#579552")
    blobs = [(r.randint(12, w - 12), r.randint(12, h - 10), r.randint(9, 13)) for _ in range(6)]
    _canopy(px, w, h - 1, blobs, pal, seed)
    return outline(img)


def tuft(seed, w=20, h=14, flowers=False):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#2f5a2a", "#3f7535", "#548f43", "#6aa650", "#84bd5f")
    for i in range(14):
        x = r.randint(2, w - 3)
        L = r.randint(5, h - 1)
        lean = r.choice([-1, 0, 1])
        for k in range(L):
            xx = x + (lean if k > L * 0.6 else 0)
            yy = h - 1 - k
            px[xx, yy] = pal[min(4, 1 + k * 4 // L)] + (255,)
        if flowers and r.random() < 0.3:
            px[x + lean, h - L] = r.choice([hexc("#f0e070"), hexc("#f2f0f0"), hexc("#d77fb2")]) + (255,)
    return img


def crop_plant(seed, w=16, h=30):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    stalk = hexc("#8a8a3a")
    for y in range(4, h):
        px[w // 2, y] = stalk + (255,)
    for i in range(6):
        y = r.randint(8, h - 4)
        d = r.choice([-1, 1])
        for k in range(r.randint(3, 6)):
            x = w // 2 + d * k
            if 0 <= x < w:
                px[x, y - k // 2] = hexc("#7d8f3a" if k % 2 else "#9aa54a") + (255,)
    for y in range(2, 8):
        px[w // 2, y] = hexc("#d9b85a") + (255,)
    return outline(img)


LEAVES = v2.ramp("#10281a", "#18361d", "#224a28", "#2f6034", "#3e7741", "#51904f", "#69a85f", "#86bf72")
AUTUMN = v2.ramp("#3e2412", "#5a3a1a", "#7a4f22", "#9a6a2c", "#b88a3a", "#cfa64a", "#e2c066")
OAK = v2.ramp("#0e2416", "#14301c", "#1d4224", "#28552c", "#356b37", "#468045", "#5c9a56")
BIRCH = v2.ramp("#2a4a1e", "#3a6426", "#4f7f30", "#66993c", "#80b14c", "#9cc864")
BARK = v2.ramp("#2a1c12", "#3d2a1c", "#553b27", "#6e4e34", "#866243")

SPRITES = {
    "pine_a": lambda: v2.pine2(1), "pine_b": lambda: v2.pine2(2, 56, 116), "pine_snow": lambda: v2.pine2(3, snow=True),
    "tree_round": lambda: v2.leafy_tree(4, 100, 120, LEAVES, BARK, n=14),
    "tree_autumn": lambda: v2.leafy_tree(5, 96, 116, AUTUMN, BARK, n=14),
    "tree_dead": lambda: round_tree(6, 72, 112, dead=True),
    "tree_oak": lambda: v2.leafy_tree(12, 124, 128, OAK, BARK, n=15, crown=(0.06, 0.6), spread=0.46, rmin=12, rmax=19),
    "tree_birch": lambda: v2.leafy_tree(13, 70, 124, BIRCH, BARK, n=13, crown=(0.05, 0.6), spread=0.34, rmin=9, rmax=13, birch=True, leaf=2),
    "bush": lambda: v2.bush2(7), "bush_berry": lambda: v2.bush2(14, 50, 32, berries="#c23a3a"),
    "tuft_a": lambda: v2.tuft2(8), "tuft_b": lambda: v2.tuft2(9, 26, 18),
    "tuft_flowers": lambda: v2.tuft2(10, flowers=["#f2e27a", "#f4f2ea"]),
    "flowers_purple": lambda: v2.tuft2(15, 24, 16, flowers=["#a77ad8", "#e49ac0"]),
    "fern": lambda: v2.fern(16), "rock_a": lambda: v2.rock(17), "rock_b": lambda: v2.rock(18, 24, 16, moss=False),
    "stump": lambda: v2.stump(19), "log": lambda: v2.log(20),
    "crop": lambda: crop_plant(11),
}
# nuvens (céu): não entram no atlas de vegetação
CLOUDS = {"cloud_a": lambda: v2.cloud(21), "cloud_b": lambda: v2.cloud(22, 128, 48), "cloud_c": lambda: v2.cloud(23, 180, 60)}


def main():
    os.makedirs(TEX, exist_ok=True)
    os.makedirs(ENV, exist_ok=True)
    for k, f in TEXTURES.items():
        f().save(os.path.join(TEX, k + ".png"))
    for k, f in SPRITES.items():
        img = f()
        img = img.crop(img.getbbox())
        img.save(os.path.join(ENV, k + ".png"))
    for k, f in CLOUDS.items():
        img = f()
        img.crop(img.getbbox()).save(os.path.join(ENV, k + ".png"))
    print("texturas:", len(TEXTURES), "sprites:", len(SPRITES), "nuvens:", len(CLOUDS))


if __name__ == "__main__":
    main()
