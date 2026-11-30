"""Vegetação e pisos pixel art mais elaborados (v2), usados por
tools/generate_environment_art.py.

- copas: tufos de folhas esféricos com luz do alto à esquerda, oclusão entre
  tufos, textura de folhinhas, silhueta irregular e contorno colorido;
- pinheiros: camadas de galhos caídos com pontas serrilhadas e neve opcional;
- troncos com casca, raízes e galhos aparecendo entre as folhas;
- novos: carvalho, bétula, samambaia, flores, pedras, toco e tronco caído;
- grama: touceiras com sombra, trevos e flores; terra com pedrinhas.
"""
from PIL import Image
import math, random

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*cols):
    return [hexc(c) for c in cols]


def pick(pal, v, x, y, dither=0.5):
    v = max(0.0, min(0.999, v))
    pos = v * (len(pal) - 1)
    i = int(pos)
    frac = pos - i
    if frac > (BAYER[y % 4][x % 4] + 0.5) / 16 * (1.0 / max(dither, 0.01)) * dither + (1 - dither) * 0.5 and i + 1 < len(pal):
        i += 1
    return pal[i]


def hsh(x, y, s=0):
    v = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    v = (v ^ (v >> 13)) * 1274126177 & 0xFFFFFFFF
    return (v ^ (v >> 16)) / 0xFFFFFFFF


LIGHT = (-0.55, -0.7, 0.45)
_l = math.sqrt(sum(c * c for c in LIGHT))
LIGHT = tuple(c / _l for c in LIGHT)


def darker(c, k=0.55):
    return tuple(int(v * k) for v in c[:3]) + (255,)


def color_outline(img, k=0.45):
    """Contorno com a cor vizinha escurecida (mais suave que preto)."""
    src = img.copy().load()
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3]:
                continue
            for dx, dy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3]:
                    px[x, y] = darker(src[nx, ny], k)
                    break
    return img


# ------------------------------------------------------------------ troncos
def trunk(px, w, h, cx, top, base_w, top_w, pal, seed, flare=True, birch=False):
    r = random.Random(seed)
    for y in range(top, h):
        k = (y - top) / max(h - top - 1, 1)
        tw = top_w + (base_w - top_w) * k
        if flare and y > h - 5:
            tw += (y - (h - 5)) * 0.9
        bend = math.sin(y * 0.07 + seed) * 1.2
        x0, x1 = int(cx - tw + bend), int(cx + tw + bend)
        for x in range(max(0, x0), min(w - 1, x1) + 1):
            t = (x - x0) / max(x1 - x0, 1)
            v = 0.85 - t * 0.75
            if birch:
                c = pick(ramp("#8d8a84", "#c9c6bd", "#e6e3da", "#f3f1ea"), v + 0.1, x, y)
                if hsh(x // 2, y // 3, seed) > 0.86:
                    c = hexc("#2b2a28")
            else:
                if hsh(x, y // 4, seed) > 0.8:
                    v -= 0.25  # sulcos da casca
                c = pick(pal, v, x, y)
            px[x, y] = c + (255,)


def branch(px, w, h, x, y, ang, length, pal, thick=2):
    for i in range(length):
        x += math.cos(ang)
        y += math.sin(ang)
        for t in range(thick):
            xx, yy = int(x) + t, int(y)
            if 0 <= xx < w and 0 <= yy < h:
                px[xx, yy] = pal[1 + (t == 0)] + (255,)
        if i > length * 0.6:
            thick = 1


# ------------------------------------------------------------------ copas
def canopy(px, w, h, clusters, pal, seed, leaf=3):
    """clusters: [(x, y, raio, profundidade 0..1)]. Desenha do fundo para a frente."""
    rr = random.Random(seed)
    for (bx, by, br, dz) in sorted(clusters, key=lambda c: c[3]):
        phase = rr.random() * 6.28
        x0, x1 = int(bx - br - 3), int(bx + br + 3)
        y0, y1 = int(by - br - 3), int(by + br + 3)
        for y in range(max(0, y0), min(h, y1)):
            for x in range(max(0, x0), min(w, x1)):
                dx, dy = (x - bx), (y - by) * 1.08
                ang = math.atan2(dy, dx)
                rad = br * (0.88 + 0.12 * math.sin(ang * 5 + phase) + 0.08 * (hsh(int(ang * 9), 0, seed) - 0.5))
                d = math.hypot(dx, dy)
                if d > rad:
                    continue
                nx, ny = dx / rad, dy / rad
                nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
                diff = max(0.0, nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2])
                v = 0.15 + diff * 0.8 + (dz - 0.5) * 0.25 - (y / h) * 0.12
                # folhinhas: células com brilho no alto e sombra embaixo
                cx_, cy_ = (x + (y // leaf) % 2 * 2) // leaf, y // leaf
                lx, ly = (x + (y // leaf) % 2 * 2) % leaf, y % leaf
                if hsh(cx_, cy_, seed) > 0.35:
                    if ly == 0 and lx < leaf - 1:
                        v += 0.16
                    elif ly == leaf - 1:
                        v -= 0.12
                if d > rad - 1.5 and ny > 0.2:
                    v -= 0.15  # borda de baixo mais escura
                px[x, y] = pick(pal, v, x, y) + (255,)


def leafy_tree(seed, w, h, pal, bark, n=11, crown=(0.08, 0.62), spread=0.42, rmin=10, rmax=17, birch=False, leaf=3):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx = w // 2
    t0 = int(h * (crown[1] - 0.06))
    trunk(px, w, h, cx, t0, 5.5 if not birch else 3.5, 3.0 if not birch else 2.2, bark, seed, birch=birch)
    for k in range(4):  # galhos que aparecem entre as folhas
        branch(px, w, h, cx, t0 + 4, -math.pi / 2 + r.uniform(-1.0, 1.0), r.randint(10, 22), bark)
    clusters = []
    top, bottom = h * crown[0], h * crown[1]
    for i in range(n):
        t = r.random()
        y = top + (bottom - top) * (0.15 + 0.85 * r.random())
        width = w * spread * math.sin(math.pi * min(1.0, (y - top) / (bottom - top) * 0.9 + 0.1))
        x = cx + r.uniform(-1, 1) * width
        rad = r.randint(rmin, rmax)
        x = max(rad + 3, min(w - rad - 4, x))
        clusters.append((x, y, rad, r.random()))
    clusters.append((cx, top + rmax, rmax + 2, 0.9))
    clusters.append((cx, (top + bottom) / 2, rmax + 1, 0.3))  # miolo: sem buracos na copa
    clusters.append((cx, bottom - rmin, rmax, 0.6))
    canopy(px, w, h, clusters, pal, seed, leaf)
    return color_outline(img)


def pine2(seed, w=64, h=132, snow=False, pal=None):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = pal or ramp("#10261a", "#173322", "#1f4229", "#2a5432", "#36683c", "#4a8048", "#5e9455")
    bark = ramp("#2e1e14", "#45301f", "#5e432b", "#735437")
    cx = w // 2
    trunk(px, w, h, cx, h - 22, 3.5, 2.5, bark, seed, flare=True)
    tiers = 6
    top, bottom = 4, h - 16
    for t in range(tiers):
        ty0 = top + (bottom - top) * t / tiers * 0.86
        ty1 = ty0 + (bottom - top) / tiers * 1.55
        half = 5 + (w / 2 - 5) * ((t + 1) / tiers) ** 0.9
        for y in range(int(ty0), min(int(ty1), bottom + 2)):
            k = max(0.0, (y - ty0) / max(ty1 - ty0, 1))
            hw = half * (k ** 0.85)
            for x in range(int(cx - hw) - 1, int(cx + hw) + 2):
                if not (0 <= x < w):
                    continue
                edge = abs(x - cx) / max(hw, 1)
                # pontas serrilhadas na parte de baixo de cada camada
                if k > 0.7:
                    tooth = (x * 7 + t * 3) % 5
                    if k > 0.7 + tooth * 0.06 and edge > 0.2:
                        continue
                if edge > 1.0:
                    continue
                v = 0.78 - (x - (cx - hw)) / max(2 * hw, 1) * 0.55 - k * 0.32 + (t / tiers) * 0.05
                if (x + y * 2) % 4 == 0:
                    v += 0.1  # agulhas
                if k > 0.82:
                    v -= 0.18  # sombra embaixo da camada
                c = pick(pal, v, x, y)
                if snow and k < 0.3 and v > 0.45 and t < tiers - 1:
                    c = hexc("#e9eff3") if v > 0.6 else hexc("#c4d0d8")
                px[x, y] = c + (255,)
    return color_outline(img)


def bush2(seed, w=58, h=36, pal=None, berries=None):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = pal or ramp("#14301a", "#1c3b20", "#27502b", "#346636", "#437d43", "#579552", "#6ea962")
    cl = [(r.uniform(12, w - 12), r.uniform(14, h - 12), r.uniform(9, 13), r.random()) for _ in range(7)]
    canopy(px, w, h - 1, cl, pal, seed, 3)
    if berries:
        for _ in range(9):
            x, y = r.randint(6, w - 7), r.randint(6, h - 8)
            if px[x, y][3]:
                px[x, y] = hexc(berries) + (255,)
                px[x - 1, y] = darker(hexc(berries) + (255,), 0.6)
    return color_outline(img)


def tuft2(seed, w=22, h=16, flowers=None, pal=None):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = pal or ramp("#244a22", "#2f5a2a", "#3f7535", "#548f43", "#6aa650", "#84bd5f")
    for i in range(20):
        x = r.uniform(3, w - 4)
        L = r.randint(int(h * 0.4), h - 1)
        lean = r.uniform(-0.45, 0.45)
        for k in range(L):
            xx = int(round(x + lean * k * k / L))
            yy = h - 1 - k
            if 0 <= xx < w:
                px[xx, yy] = pal[min(5, k * 6 // L)] + (255,)
        if flowers and r.random() < 0.45:
            fx, fy = int(round(x + lean * L)), h - L
            col = hexc(r.choice(flowers))
            for ddx, ddy in ((0, 0), (1, 0), (0, -1), (-1, 0), (0, 1)):
                if 0 <= fx + ddx < w and 0 <= fy + ddy < h:
                    px[fx + ddx, fy + ddy] = (col if (ddx or ddy) else hexc("#f6d24a")) + (255,)
    return img


def fern(seed, w=34, h=22):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#1f3f1f", "#2d5a2a", "#3f7535", "#5a9346")
    for f in range(7):
        ang = -math.pi / 2 + (f - 3) * 0.38 + r.uniform(-0.1, 0.1)
        x, y = w / 2, h - 1.0
        L = r.randint(12, 18)
        for i in range(L):
            x += math.cos(ang)
            y += math.sin(ang)
            ang += 0.06 if f >= 3 else -0.06
            xi, yi = int(x), int(y)
            if 0 <= xi < w and 0 <= yi < h:
                px[xi, yi] = pal[1] + (255,)
                if i % 2 == 0 and i < L - 2:
                    for s in (-1, 1):
                        lx, ly = xi + s * (2 if abs(math.cos(ang)) < 0.5 else 0), yi + (0 if abs(math.cos(ang)) < 0.5 else s * 2)
                        if 0 <= lx < w and 0 <= ly < h:
                            px[lx, ly] = pal[2 + (s > 0)] + (255,)
    return color_outline(img, 0.5)


def rock(seed, w=34, h=24, moss=True):
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#3d3f44", "#55585e", "#6c7077", "#868a91", "#a3a7ad")
    pts = []
    n = 9
    for i in range(n):
        a = math.pi * 2 * i / n
        rx, ry = w * 0.46 * r.uniform(0.8, 1.0), h * 0.6 * r.uniform(0.75, 1.0)
        pts.append((w / 2 + math.cos(a) * rx, h * 0.62 + math.sin(a) * ry))
    def inside(x, y):
        c = False
        j = len(pts) - 1
        for i in range(len(pts)):
            xi, yi = pts[i]
            xj, yj = pts[j]
            if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
                c = not c
            j = i
        return c
    for y in range(h):
        for x in range(w):
            if y >= h - 1 or not inside(x + 0.5, y + 0.5):
                continue
            nx, ny = (x - w / 2) / (w / 2), (y - h * 0.62) / (h * 0.6)
            facet = int((math.atan2(ny, nx) + math.pi) / (math.pi / 3))
            v = 0.55 - nx * 0.25 - ny * 0.45 + (facet % 2) * 0.12
            c = pick(pal, v, x, y)
            if moss and ny < -0.35 and hsh(x // 2, y // 2, seed) > 0.45:
                c = pick(ramp("#2f5a2a", "#3f7535", "#548f43"), v, x, y)
            px[x, y] = c + (255,)
    return color_outline(img, 0.5)


def stump(seed, w=24, h=20):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    bark = ramp("#33241a", "#4a3324", "#634530", "#7a573d")
    trunk(px, w, h, w // 2, 6, 7.5, 7.0, bark, seed)
    for y in range(3, 9):
        for x in range(w):
            dx, dy = (x - w / 2) / 8.0, (y - 6) / 3.0
            d = dx * dx + dy * dy
            if d <= 1.0:
                ring = int(math.sqrt(d) * 4)
                px[x, y] = hexc(("#c9a46a", "#b08a54", "#c9a46a", "#9c7646", "#7a573d")[ring]) + (255,)
    return color_outline(img)


def log(seed, w=48, h=16):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    bark = ramp("#33241a", "#4a3324", "#634530", "#7a573d")
    for y in range(3, h - 1):
        for x in range(4, w - 6):
            v = 0.9 - (y - 3) / (h - 4) * 0.8
            if hsh(x // 4, y, 3) > 0.8:
                v -= 0.2
            px[x, y] = pick(bark, v, x, y) + (255,)
    for y in range(3, h - 1):
        for x in range(w - 9, w - 1):
            dx, dy = (x - (w - 5)) / 4.0, (y - (h / 2 + 1)) / 6.0
            d = dx * dx + dy * dy
            if d <= 1.0:
                px[x, y] = hexc(("#c9a46a", "#b08a54", "#9c7646")[min(2, int(math.sqrt(d) * 3))]) + (255,)
    return color_outline(img)


# ------------------------------------------------------------------ pisos (64x64, repetíveis)
def grass_tex(fbm, N, seed, pal):
    nz = fbm(seed, N, ((2, 0.55), (4, 0.3), (8, 0.15)))
    img = Image.new("RGB", (N, N))
    px = img.load()
    for y in range(N):
        for x in range(N):
            v = 0.35 + (nz[y][x] - 0.5) * 0.9
            px[x, y] = pick(pal, v, x, y)
    r = random.Random(seed)
    # touceiras: 3 folhinhas em "v" com sombra na base
    for _ in range(120):
        x, y = r.randrange(N), r.randrange(N)
        light = r.random() < 0.6
        top = pal[min(len(pal) - 1, 3 + light)]
        mid = pal[2 + light]
        for dx, L in ((-1, 2), (0, 3), (1, 2)):
            for k in range(L):
                px[(x + dx + (dx * k) // 2) % N, (y - k) % N] = top if k == L - 1 else mid
        px[x % N, (y + 1) % N] = pal[0]
    for _ in range(10):  # trevos
        x, y = r.randrange(N), r.randrange(N)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            px[(x + dx) % N, (y + dy) % N] = pal[3] if (dx + dy) % 2 else pal[4]
    for _ in range(5):  # florzinhas
        x, y = r.randrange(N), r.randrange(N)
        c = hexc(r.choice(["#f2e27a", "#f4f2ea", "#e49ac0", "#9fb8f2"]))
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            px[(x + dx) % N, (y + dy) % N] = c
        px[x, y] = hexc("#f6c84a")
    return img


def dirt_tex(fbm, N, seed, pal):
    nz = fbm(seed, N, ((3, 0.55), (6, 0.3), (12, 0.15)))
    img = Image.new("RGB", (N, N))
    px = img.load()
    for y in range(N):
        for x in range(N):
            px[x, y] = pick(pal, 0.4 + (nz[y][x] - 0.5) * 1.2, x, y)
    r = random.Random(seed)
    for _ in range(26):  # pedrinhas com luz e sombra
        x, y = r.randrange(N), r.randrange(N)
        s = r.choice([1, 2, 2, 3])
        for dy in range(s):
            for dx in range(s + 1):
                px[(x + dx) % N, (y + dy) % N] = hexc("#a8957a") if dy == 0 else hexc("#8a7660")
        for dx in range(s + 1):
            px[(x + dx) % N, (y + s) % N] = pal[0]
    for _ in range(4):  # rachaduras
        x, y = r.randrange(N), r.randrange(N)
        for k in range(r.randint(4, 9)):
            px[x % N, y % N] = pal[0]
            x += r.choice([1, 1, 0])
            y += r.choice([1, 0, -1])
    return img


def cloud(seed, w=160, h=56):
    """Nuvem pixel art: bolhas com topo claro, base sombreada e borda suave."""
    r = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pal = ramp("#a9b8cc", "#c3cfdd", "#dbe3ec", "#eef2f6", "#ffffff")
    blobs = [(r.uniform(28, w - 28), r.uniform(h * 0.45, h * 0.62), r.uniform(14, 24)) for _ in range(7)]
    blobs.append((w / 2, h * 0.42, 22))
    for y in range(h):
        for x in range(w):
            inside = None
            for bx, by, br in blobs:
                if math.hypot(x - bx, (y - by) * 1.5) < br:
                    if inside is None or by < inside[1]:
                        inside = (bx, by, br)
            if not inside or y > h * 0.8:
                continue
            bx, by, br = inside
            v = 0.95 - (y - (by - br / 1.5)) / (br * 1.5) * 0.7 - (y / h) * 0.25
            px[x, y] = pick(pal, v, x, y) + (255,)
    return img


def rock_tex(N, seed=37):
    """Pedra em facetas (células de Voronoi) com arestas claras/escuras e
    manchas de líquen — repetível."""
    r = random.Random(seed)
    pal = ramp("#3f4146", "#53565c", "#666a70", "#7b7f85", "#92969b", "#aaadb1")
    pts = [(r.uniform(0, N), r.uniform(0, N), r.uniform(0.3, 0.75)) for _ in range(14)]
    img = Image.new("RGB", (N, N))
    px = img.load()
    for y in range(N):
        for x in range(N):
            best, second, val = 1e9, 1e9, 0.5
            for (cx, cy, v) in pts:
                for ox in (-N, 0, N):
                    for oy in (-N, 0, N):
                        d = (x - cx - ox) ** 2 + (y - cy - oy) ** 2
                        if d < best:
                            second, best, val = best, d, v
                        elif d < second:
                            second = d
            edge = math.sqrt(second) - math.sqrt(best)
            v = val
            if edge < 1.2:
                v = 0.08  # fenda
            elif edge < 2.4:
                v += 0.22  # aresta iluminada
            if hsh(x // 2, y // 2, seed) > 0.93:
                v += 0.15
            px[x, y] = pick(pal, v, x, y)
    for _ in range(5):  # líquen
        cx, cy = r.randrange(N), r.randrange(N)
        for k in range(14):
            xx, yy = (cx + r.randint(-3, 3)) % N, (cy + r.randint(-2, 2)) % N
            px[xx, yy] = hexc(r.choice(["#6f8a4a", "#879e5a", "#9aa86a"]))
    return img
