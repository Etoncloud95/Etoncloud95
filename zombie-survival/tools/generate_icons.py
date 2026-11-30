#!/usr/bin/env python3
"""Ícones pixel art 24x24 (botões, armas e itens) desenhados por código.
Cada ícone: formas com cores chapadas + realce + contorno escuro automático.
Saída: assets/ui/icons/<id>.png
    python3 -I tools/generate_icons.py
"""
from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/ui/icons")
S = 24
OUTLINE = (24, 18, 14, 255)

C = {
    "steel": (176, 182, 190), "steel_d": (110, 116, 126), "wood": (150, 100, 58), "wood_d": (102, 66, 38),
    "black": (52, 52, 58), "red": (200, 52, 44), "red_d": (140, 32, 28), "white": (236, 234, 226),
    "brass": (214, 170, 72), "brass_d": (150, 112, 40), "blue": (74, 140, 210), "blue_d": (44, 90, 150),
    "green": (96, 150, 70), "green_d": (60, 100, 44), "skin": (226, 176, 130), "yellow": (250, 210, 70),
    "purple": (150, 92, 190), "cloth": (210, 186, 140), "cloth_d": (160, 136, 96), "orange": (230, 130, 50),
    "gray": (140, 140, 140), "leather": (120, 84, 52), "leather_d": (84, 56, 34),
}


def new():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def col(name, a=255):
    return C[name] + (a,)


def outline(img):
    src = img.copy().load()
    px = img.load()
    for y in range(S):
        for x in range(S):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < S and 0 <= ny < S and src[nx, ny][3] and src[nx, ny][:3] != OUTLINE[:3]:
                    px[x, y] = OUTLINE
                    break
    return img


def line(d, pts, c, w=1):
    d.line(pts, fill=col(c), width=w)


# ---------------------------------------------------------------- armas
def pistol():
    img, d = new()
    d.rectangle([4, 7, 19, 10], fill=col("black"))
    d.rectangle([4, 7, 19, 7], fill=col("steel_d"))
    d.polygon([(11, 10), (16, 10), (14, 18), (9, 18)], fill=col("wood"))
    d.line([(10, 17), (14, 17)], fill=col("wood_d"))
    d.rectangle([12, 11, 13, 13], fill=col("black"))
    return img


def shotgun():
    img, d = new()
    d.rectangle([1, 9, 15, 11], fill=col("steel_d"))
    d.rectangle([1, 9, 15, 9], fill=col("steel"))
    d.rectangle([7, 12, 13, 13], fill=col("wood_d"))
    d.polygon([(15, 9), (22, 11), (22, 16), (18, 16), (15, 12)], fill=col("wood"))
    return img


def rifle():
    img, d = new()
    d.rectangle([0, 10, 14, 11], fill=col("black"))
    d.rectangle([6, 7, 12, 8], fill=col("steel_d"))
    d.rectangle([8, 6, 10, 6], fill=col("steel"))
    d.polygon([(10, 10), (23, 11), (23, 15), (19, 15), (14, 12), (10, 12)], fill=col("wood"))
    d.rectangle([12, 12, 13, 15], fill=col("black"))
    return img


def knife():
    img, d = new()
    d.polygon([(4, 19), (14, 9), (17, 6), (18, 7), (16, 11), (6, 20)], fill=col("steel"))
    d.line([(6, 18), (15, 9)], fill=col("white"))
    d.polygon([(16, 12), (20, 16), (19, 18), (15, 14)], fill=col("black"))
    d.line([(14, 10), (18, 14)], fill=col("brass"))
    return img


def axe():
    img, d = new()
    d.line([(5, 21), (17, 5)], fill=col("wood"), width=2)
    d.polygon([(13, 3), (21, 5), (22, 12), (17, 10), (14, 7)], fill=col("steel"))
    d.line([(21, 5), (22, 11)], fill=col("white"))
    return img


def bat():
    img, d = new()
    d.line([(4, 20), (19, 5)], fill=col("wood"), width=3)
    d.line([(15, 9), (20, 4)], fill=col("wood"), width=4)
    d.line([(5, 19), (8, 16)], fill=col("black"), width=3)
    d.line([(13, 9), (19, 3)], fill=(190, 140, 90, 255))
    return img


def wrench():
    img, d = new()
    d.line([(5, 19), (16, 8)], fill=col("steel"), width=3)
    d.ellipse([13, 2, 22, 11], fill=col("steel"))
    d.rectangle([17, 4, 22, 7], fill=(0, 0, 0, 0))
    d.ellipse([2, 16, 8, 22], fill=col("steel"))
    d.line([(6, 17), (15, 8)], fill=col("white"))
    return img


def machete():
    img, d = new()
    d.polygon([(7, 15), (19, 3), (22, 4), (21, 8), (10, 18)], fill=col("steel"))
    d.line([(8, 15), (19, 4)], fill=col("white"))
    d.line([(3, 21), (8, 16)], fill=col("black"), width=3)
    return img


def bow():
    img, d = new()
    d.arc([3, 2, 19, 22], 270, 90, fill=col("wood"), width=2)
    d.line([(11, 3), (11, 21)], fill=col("white"))
    d.line([(3, 12), (20, 12)], fill=col("wood_d"))
    d.polygon([(20, 10), (23, 12), (20, 14)], fill=col("steel"))
    d.line([(3, 10), (5, 12), (3, 14)], fill=col("red"))
    return img


def crossbow():
    img, d = new()
    d.rectangle([3, 11, 20, 13], fill=col("wood"))
    d.arc([12, 3, 22, 21], 270, 90, fill=col("steel_d"), width=2)
    d.line([(17, 4), (8, 12), (17, 20)], fill=col("white"))
    d.polygon([(21, 10), (23, 12), (21, 14)], fill=col("steel"))
    d.rectangle([6, 14, 8, 17], fill=col("wood_d"))
    return img


def slingshot():
    img, d = new()
    d.line([(12, 21), (12, 12)], fill=col("wood"), width=3)
    d.line([(12, 13), (6, 4)], fill=col("wood"), width=2)
    d.line([(12, 13), (18, 4)], fill=col("wood"), width=2)
    d.line([(6, 5), (12, 10), (18, 5)], fill=col("red"))
    d.ellipse([10, 8, 14, 12], fill=col("gray"))
    return img


# ---------------------------------------------------------------- itens
def ammo_pistol():
    img, d = new()
    for x in (5, 10, 15):
        d.rectangle([x, 10, x + 3, 19], fill=col("brass"))
        d.rectangle([x, 10, x, 19], fill=col("brass_d"))
        d.ellipse([x, 6, x + 3, 12], fill=col("steel_d"))
    return img


def ammo_shells():
    img, d = new()
    for x in (4, 10, 16):
        d.rectangle([x, 6, x + 4, 16], fill=col("red"))
        d.rectangle([x, 6, x + 1, 16], fill=col("red_d"))
        d.rectangle([x, 16, x + 4, 19], fill=col("brass"))
    return img


def ammo_rifle():
    img, d = new()
    for x in (6, 12):
        d.rectangle([x, 9, x + 3, 21], fill=col("brass"))
        d.polygon([(x, 9), (x + 1, 3), (x + 2, 3), (x + 3, 9)], fill=col("steel_d"))
        d.rectangle([x, 9, x, 21], fill=col("brass_d"))
    return img


def bandage():
    img, d = new()
    d.ellipse([3, 6, 15, 18], fill=col("white"))
    d.ellipse([7, 10, 11, 14], fill=col("cloth_d"))
    d.rectangle([13, 10, 21, 16], fill=col("white"))
    d.line([(13, 16), (21, 16)], fill=col("cloth_d"))
    return img


def medkit():
    img, d = new()
    d.rectangle([3, 7, 20, 19], fill=col("white"))
    d.rectangle([9, 4, 14, 7], fill=col("steel_d"))
    d.rectangle([10, 9, 13, 17], fill=col("red"))
    d.rectangle([7, 12, 16, 14], fill=col("red"))
    d.line([(3, 19), (20, 19)], fill=col("cloth_d"))
    return img


def food_can():
    img, d = new()
    d.rectangle([6, 5, 17, 20], fill=col("steel"))
    d.rectangle([6, 9, 17, 16], fill=col("orange"))
    d.ellipse([6, 3, 17, 7], fill=col("white"))
    d.line([(8, 12), (15, 12)], fill=col("yellow"))
    return img


def water_bottle():
    img, d = new()
    d.rectangle([9, 2, 13, 4], fill=col("blue_d"))
    d.polygon([(8, 5), (14, 5), (16, 8), (16, 21), (6, 21), (6, 8)], fill=col("blue"))
    d.line([(8, 9), (8, 19)], fill=(180, 220, 255, 255))
    d.rectangle([6, 12, 16, 15], fill=col("white"))
    return img


def scrap():
    img, d = new()
    d.ellipse([3, 8, 15, 20], fill=col("steel_d"))
    d.ellipse([7, 12, 11, 16], fill=(0, 0, 0, 0))
    for x, y in ((9, 6), (2, 13), (16, 13), (9, 20)):
        d.rectangle([x, y, x + 2, y + 2], fill=col("steel_d"))
    d.polygon([(14, 4), (22, 6), (20, 11), (13, 9)], fill=col("steel"))
    return img


def cloth():
    img, d = new()
    d.rectangle([3, 8, 20, 18], fill=col("cloth"))
    d.line([(3, 12), (20, 12)], fill=col("cloth_d"))
    d.line([(3, 15), (20, 15)], fill=col("cloth_d"))
    d.polygon([(15, 18), (20, 18), (20, 22)], fill=col("cloth"))
    return img


def gunpowder():
    img, d = new()
    d.ellipse([4, 8, 19, 21], fill=col("black"))
    d.rectangle([9, 4, 14, 9], fill=col("leather"))
    d.line([(8, 8), (15, 8)], fill=col("leather_d"))
    d.rectangle([7, 13, 10, 15], fill=col("gray"))
    return img


def chemicals():
    img, d = new()
    d.rectangle([9, 2, 14, 8], fill=col("white"))
    d.polygon([(9, 8), (14, 8), (20, 20), (3, 20)], fill=col("white"))
    d.polygon([(7, 13), (16, 13), (20, 20), (3, 20)], fill=col("purple"))
    d.rectangle([10, 16, 11, 17], fill=(220, 190, 250, 255))
    return img


# ---------------------------------------------------------------- botões
def attack():
    img, d = new()
    d.line([(4, 20), (17, 7)], fill=col("steel"), width=3)
    d.line([(5, 19), (16, 8)], fill=col("white"))
    d.line([(14, 4), (20, 10)], fill=col("brass"), width=2)
    d.line([(18, 9), (21, 12)], fill=col("wood"), width=2)
    for (x, y) in ((19, 2), (22, 5), (21, 1)):
        d.point((x, y), fill=col("yellow"))
    return img


def dodge():
    img, d = new()
    for x0 in (3, 10):
        d.polygon([(x0, 5), (x0 + 6, 12), (x0, 19), (x0 + 3, 12)], fill=col("white"))
    d.line([(17, 8), (22, 8)], fill=col("steel"))
    d.line([(17, 16), (22, 16)], fill=col("steel"))
    return img


def switch():
    img, d = new()
    d.arc([3, 3, 20, 20], 200, 340, fill=col("white"), width=3)
    d.arc([3, 3, 20, 20], 20, 160, fill=col("white"), width=3)
    d.polygon([(17, 2), (22, 7), (15, 8)], fill=col("white"))
    d.polygon([(6, 21), (1, 16), (8, 15)], fill=col("white"))
    return img


def interact():
    img, d = new()
    d.rectangle([7, 9, 17, 19], fill=col("skin"))
    for i, x in enumerate((7, 10, 13)):
        d.rectangle([x, 4 + (i % 2), x + 2, 10], fill=col("skin"))
    d.rectangle([16, 6, 18, 11], fill=col("skin"))
    d.polygon([(4, 12), (7, 11), (9, 15), (7, 17)], fill=col("skin"))
    d.rectangle([7, 19, 17, 21], fill=col("cloth_d"))
    return img


def skill():
    img, d = new()
    d.polygon([(13, 1), (5, 13), (11, 13), (8, 23), (19, 9), (13, 9), (17, 1)], fill=col("yellow"))
    d.line([(12, 3), (7, 12)], fill=col("white"))
    return img


def map_icon():
    img, d = new()
    d.polygon([(2, 5), (8, 3), (15, 5), (22, 3), (22, 19), (15, 21), (8, 19), (2, 21)], fill=col("cloth"))
    d.line([(8, 3), (8, 19)], fill=col("cloth_d"))
    d.line([(15, 5), (15, 21)], fill=col("cloth_d"))
    d.line([(4, 15), (10, 10), (13, 13), (19, 8)], fill=col("red"))
    d.rectangle([18, 7, 20, 9], fill=col("red_d"))
    return img


def inventory():
    img, d = new()
    d.rounded_rectangle([4, 6, 19, 21], radius=3, fill=col("leather"))
    d.rectangle([7, 12, 16, 17], fill=col("leather_d"))
    d.arc([7, 1, 16, 10], 180, 360, fill=col("leather_d"), width=2)
    d.rectangle([11, 13, 12, 14], fill=col("brass"))
    return img


def run_icon():
    img, d = new()
    # tênis com linhas de velocidade
    d.polygon([(7, 10), (12, 10), (14, 14), (21, 15), (21, 19), (6, 19)], fill=col("red"))
    d.rectangle([6, 18, 21, 20], fill=col("white"))
    d.line([(8, 11), (11, 11)], fill=col("white"))
    d.line([(12, 15), (15, 15)], fill=col("red_d"))
    for y, x0 in ((8, 1), (12, 0), (16, 1)):
        d.line([(x0, y), (x0 + 4, y)], fill=col("steel"))
    return img


def pause():
    img, d = new()
    d.rectangle([6, 4, 9, 19], fill=col("white"))
    d.rectangle([14, 4, 17, 19], fill=col("white"))
    return img


ICONS = {
    "pistol": pistol, "shotgun": shotgun, "rifle": rifle, "knife": knife, "axe": axe, "bat": bat,
    "wrench": wrench, "machete": machete, "bow": bow, "crossbow": crossbow, "slingshot": slingshot,
    "ammo_pistol": ammo_pistol, "ammo_shells": ammo_shells, "ammo_rifle": ammo_rifle, "bandage": bandage,
    "medkit": medkit, "food_can": food_can, "water_bottle": water_bottle, "scrap": scrap, "cloth": cloth,
    "gunpowder": gunpowder, "chemicals": chemicals,
    "btn_attack": attack, "btn_dodge": dodge, "btn_switch": switch, "btn_interact": interact,
    "btn_skill": skill, "btn_run": run_icon, "btn_map": map_icon, "btn_inventory": inventory, "btn_pause": pause,
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in ICONS.items():
        outline(fn()).save(os.path.join(OUT, name + ".png"))
    print("ícones:", len(ICONS))
