#!/usr/bin/env python3
"""Generates PLACEHOLDER pixel art for Hose Survivors.

Every file written here is a clearly-labelled placeholder that can be replaced
by final art of the same dimensions/frame layout (see ASSET_GUIDE.md) without
touching gameplay code. Re-run with:  python3 tools/gen_art.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

import gen_jon as gen_jon_sheet

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
T = (0, 0, 0, 0)


def save(img, rel):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("wrote", rel, img.size)


def from_ascii(rows, pal):
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, len(rows)), T)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row.ljust(w, ".")):
            if ch != ".":
                img.putpixel((x, y), pal[ch] + (255,) if len(pal[ch]) == 3 else pal[ch])
    return img


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), T)
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def bob(img, keep_bottom=3):
    """Second animation frame: squash the body 1px down, keeping the feet planted."""
    w, h = img.size
    out = Image.new("RGBA", (w, h), T)
    top = img.crop((0, 0, w, h - keep_bottom - 1))
    out.paste(top, (0, 1))
    out.paste(img.crop((0, h - keep_bottom, w, h)), (0, h - keep_bottom))
    return out


def silhouette(img, color=(14, 12, 20, 255)):
    out = Image.new("RGBA", img.size, T)
    px, po = img.load(), out.load()
    for y in range(img.size[1]):
        for x in range(img.size[0]):
            if px[x, y][3] > 0:
                po[x, y] = color
    return out


# --------------------------------------------------------------------------
# Jon Hose
# --------------------------------------------------------------------------
def gen_jon():
    gen_jon_sheet.main()   # the hero himself is drawn by tools/gen_jon.py
    # Loose nozzle, for characters whose sheet has no hose aim rows.
    nozzle = from_ascii([
        "................",
        "...OOOOOOOOO....",
        "GGOkkkkkYYYYOO..",
        "GGOkkkkkYyyYYYO.",
        "GGOkkkkkYyyYYYO.",
        "GGOkkkkkYYYYOO..",
        "...OOOOOOOOO....",
        "................",
    ], {"O": (12, 10, 14), "G": (56, 104, 60), "k": (34, 34, 40), "Y": (214, 168, 64), "y": (255, 226, 130)})
    save(nozzle, "weapons/hose_nozzle.png")


# --------------------------------------------------------------------------
# Enemies
# --------------------------------------------------------------------------
def gen_enemies():
    # Wastelands enemy sheets are hand-authored. Only generate the reserve roster.
    hours = from_ascii([
        "..OOOOOOOOOO....",
        ".OWWWWWWWWWwO...",
        ".OWllllllWWwO...",
        ".OWWWWWWWWWwO...",
        ".OWRRWWWRRWwO...",
        ".OWWRRWRRWWwO...",
        ".OWWWWWWWWWwO...",
        ".OWlllWlllWwO...",
        ".OWWWWWWWWWwO...",
        ".OWWOOOOOWWwO...",
        ".OWWOWOWOWWwO...",
        ".OWWWWWWWWWwO...",
        ".OWllllllWWwO...",
        ".OWWWWWWWRRwO...",
        ".OwwwwwwwwwwO...",
        "..OOOOOOOOOO....",
    ], {"O": (60, 56, 70), "W": (238, 232, 214), "w": (198, 190, 170), "l": (120, 130, 165), "R": (214, 48, 48)})
    tilted = hours.rotate(-8, resample=Image.NEAREST)
    save(sheet([hours, tilted]), "enemies/unregistered_hours.png")

    bureaucrat = from_ascii([
        "......OOOOOOOO......",
        ".....OhhhhhhhhO.....",
        ".....OhFFFFFFhO.....",
        ".....OFGGFFGGFO.....",
        ".....OFGGFFGGFO.....",
        ".....OFFFFFFFFO.....",
        ".....OFFmmmmFFO.....",
        "......OFFFFFFO......",
        "...OOOOOWRRWOOOO....",
        "..OUUUUUWRRWUUUUO...",
        ".OUUUUUUURRUUUUUUO..",
        ".OUUuUUUURRUUUUuUO..",
        ".OUUuUUUURRUUUUuUO..",
        ".OUUuUUUURRUUUUuUO..",
        ".OUUuUUUUUUUUUUuUO..",
        ".OFFOUUUUUUUUUUOFFO.",
        "..OOOUUUUUUUUUUOBBBO",
        "....OUUUUUUUUUUOBbBO",
        "....OUUUUOOUUUUOBBBO",
        "....OUUUO..OUUUOOOO.",
        "....OUUUO..OUUUO....",
        "....OUUUO..OUUUO....",
        "....OuuuO..OuuuO....",
        "...OKKKKO..OKKKKO...",
        "...OOOOOO..OOOOOO...",
    ], {"O": (16, 16, 24), "h": (150, 150, 160), "F": (226, 196, 170), "G": (40, 60, 90),
        "m": (120, 60, 60), "W": (240, 240, 240), "R": (200, 40, 50), "U": (62, 70, 96),
        "u": (42, 48, 70), "B": (120, 80, 44), "b": (220, 190, 90), "K": (20, 18, 22)})
    save(sheet([bureaucrat, bob(bureaucrat, 2)]), "enemies/bureaucrat.png")

    meme = from_ascii([
        "..OOOOOOOOOOOO..",
        ".OCCCCCCCCCCCCO.",
        ".OCCKKKCCKKKCCO.",
        ".OCKWWKCCKWWKCO.",
        "OMMMKRKMMKRKMMMO",
        ".OCCKKKCCKKKCCO.",
        ".OCCCCCCCCCCCCO.",
        ".OCKKKKKKKKKKCO.",
        "..OOKWKWKWKWKOOO",
        "..OCKKWKWKWKKCCO",
        "OOOCCKKKKKKKCOO.",
        "OMMMMCCCCCCMMMO.",
        ".OOCCCCCCCCCCO..",
        "..OcccccccccccO.",
        "...OOcOOOOcOOO..",
        ".....O....O.....",
    ], {"O": (24, 14, 34), "C": (92, 214, 112), "c": (48, 142, 82), "K": (20, 26, 24),
        "W": (244, 250, 240), "R": (255, 40, 90), "M": (240, 70, 210)})
    # Glitch frame: a few scanlines slip sideways.
    glitch = meme.copy()
    for y, shift in ((3, 1), (4, 1), (8, -1), (9, -1), (12, 1)):
        row = meme.crop((0, y, 16, y + 1))
        glitch.paste(T, (0, y, 16, y + 1))
        glitch.paste(row, (shift, y))
    save(sheet([meme, glitch]), "enemies/corrupted_meme.png")

    demon = from_ascii([
        ".OO..............OO.",
        ".OHO............OHO.",
        ".OHHO..........OHHO.",
        "..OHHOOOOOOOOOOHHO..",
        "..OOBBBBBBBBBBBBOO..",
        ".OWOBBBBBBBBBBBBOWO.",
        ".OWWOBBBBBBBBBBOWWO.",
        ".OWWWOBBBBBBBBOWWWO.",
        ".OWOOOOBBBBBBOOOOWO.",
        ".OWOYYYOBBBBOYYYOWO.",
        ".OWOYRYYOBBOYYRYOWO.",
        ".OWWOOOOWOOWOOOOWWO.",
        ".OWWWWWWWWWWWWWWWwO.",
        ".OWWOOOOOOOOOOOOWwO.",
        ".OWWOTOTORROTOTOWwO.",
        ".OWWWOOOORROOOOWWwO.",
        ".OwwwwwwwRRwwwwwwwO.",
        "..OOOOOOOOOOOOOOOO..",
        "....OHHO....OHHO....",
        "...OHHHO....OHHHO...",
        "...OOOOO....OOOOO...",
    ], {"O": (18, 12, 28), "H": (206, 44, 44), "B": (30, 104, 204), "W": (214, 230, 250),
        "w": (150, 176, 216), "Y": (255, 214, 70), "R": (232, 40, 40), "T": (255, 255, 255)})
    save(sheet([demon, bob(demon)]), "enemies/outlook_demon.png")


# --------------------------------------------------------------------------
# Projectiles, pickups, effects
# --------------------------------------------------------------------------
def gen_small():
    water = {"b": (36, 104, 214), "B": (84, 172, 255), "W": (224, 246, 255)}
    save(from_ascii(["..bbBBBBWW..", ".bbBBBBBWWWW.", "bbBBBBBWWWWWW", ".bbBBBBBWWWW.", "..bbBBBBWW.."], water), "weapons/water_droplet.png")
    save(from_ascii([
        "..bbbBBBBBBWW...",
        ".bbBBBBBBBWWWWW.",
        "bbBBBBBBBBWWWWWW",
        "bbBBBBBBBBWWWWWW",
        ".bbBBBBBBBWWWWW.",
        "..bbbBBBBBBWW...",
    ], {"b": (240, 190, 60), "B": (150, 220, 255), "W": (255, 255, 255)}), "weapons/judgment_torrent.png")
    save(from_ascii(["..dDDd..", ".dDDDDd.", "dDDDDDDd", "dDDDDDDd", ".dDDDDd.", "..dDDd.."],
                    {"d": (120, 76, 40), "D": (232, 170, 96)}), "weapons/dust_orb.png")

    def gem(rows, c1, c2, c3, name):
        save(from_ascii(rows, {"O": (10, 20, 50), "a": c1, "b": c2, "W": c3}), "pickups/" + name)

    gem(["..OO..", ".OabO.", "OaWbbO", "OabbbO", ".OOOO."], (120, 200, 255), (50, 130, 240), (240, 250, 255), "xp_small.png")
    gem(["...OO...", "..OabO..", ".OaWbbO.", "OaWbbbbO", "OabbbbbO", "OabbbbbO", ".ObbbbO.", "..OOOO.."],
        (150, 255, 200), (40, 190, 130), (240, 255, 250), "xp_medium.png")
    gem(["....OO....", "...OabO...", "..OaWbbO..", ".OaWWbbbO.", "OaaWbbbbbO", "OabbbbbbbO", "OabbbbbbbO",
         "OabbbbbbbO", ".ObbbbbbO.", "..OOOOOO.."], (255, 230, 140), (240, 150, 40), (255, 255, 240), "xp_large.png")
    save(from_ascii(["..OOOO..", ".OYYYYO.", "OYyOOyYO", "OYyOOyYO", "OYyOOyYO", "OYyOOyYO", ".OYYYYO.", "..OOOO.."],
                    {"O": (90, 56, 10), "Y": (250, 200, 60), "y": (255, 240, 150)}), "pickups/coin.png")
    save(from_ascii([
        "..OOOO..", ".OssssO.", ".OGGGGO.", ".OGWWGO.", ".OGWGGO.", ".OGGGGO.", ".OWWWWO.", ".OGGGGO.",
        ".OGGGGO.", ".OGGgGO.", ".OssssO.", "..OOOO..",
    ], {"O": (20, 40, 30), "s": (200, 206, 214), "G": (60, 180, 110), "g": (40, 130, 80), "W": (240, 250, 245)}),
        "pickups/kristall.png")
    save(from_ascii([
        ".OOOOOOOOOOOOOO.",
        "OBBBBBBBBBBBBBBO",
        "ObBBBBBYYBBBBBbO",
        "ObBBBBYyyYBBBBbO",
        "OOOOOOYyyYOOOOOO",
        "OBBBBBBYYBBBBBBO",
        "OBbBBBBBBBBBBbBO",
        "OBbBBBBBBBBBBbBO",
        "OBbBBBBBBBBBBbBO",
        "OBBBBBBBBBBBBBBO",
        "ObbbbbbbbbbbbbbO",
        ".OOOOOOOOOOOOOO.",
    ], {"O": (40, 22, 10), "B": (150, 96, 50), "b": (110, 66, 34), "Y": (250, 200, 60), "y": (255, 240, 150)}),
        "pickups/supply_crate.png")
    save(from_ascii(["..OOOOOO..", ".OMMMMMMO.", "OMRMOOMBMO", "OMRMOOMBMO", "OMRMOOMBMO", "OWWO..OWWO", ".OO....OO."],
                    {"O": (20, 16, 30), "M": (150, 150, 165), "R": (220, 50, 50), "B": (60, 110, 230),
                     "W": (240, 240, 240)}), "pickups/magnet.png")

    # quest item: Beggo's toolbox, a hammer and a wrench sticking out
    save(from_ascii([
        "...OOO......OOO...",
        "..OGGGO....OG.GO..",
        "..OGGGGO...OGGGO..",
        "...OHOO.....OGO...",
        "...OHO.OOOO.OGO...",
        "...OHOOYYYYOOGO...",
        ".OOOHOYOOOOYOGOOO.",
        "ORRRRRRRRRRRRRRRRO",
        "ORrrrrrrrrrrrrrrRO",
        "OOOOOOOYYYYOOOOOOO",
        "ORRRRRRYyyYRRRRRRO",
        "OrRRRRRRYYRRRRRRrO",
        "OrRRRRRRRRRRRRRRrO",
        "OrrrrrrrrrrrrrrrrO",
        ".OOOOOOOOOOOOOOOO.",
    ], {"O": (34, 16, 18), "R": (196, 62, 48), "r": (134, 38, 36), "Y": (214, 168, 64), "y": (255, 226, 130),
        "G": (190, 200, 212), "H": (150, 96, 50)}), "pickups/beggos_tools.png")

    # soft shadow blob
    sh = Image.new("RGBA", (16, 6), T)
    ImageDraw.Draw(sh).ellipse([0, 0, 15, 5], fill=(0, 0, 0, 90))
    save(sh, "effects/shadow.png")
    # vignette overlay at internal resolution
    vg = Image.new("RGBA", (640, 360), T)
    px = vg.load()
    for y in range(360):
        for x in range(640):
            d = math.hypot((x - 320) / 320.0, (y - 180) / 180.0) / 1.414
            a = max(0.0, d - 0.55) / 0.45
            a = int(150 * a * a)
            a = (a // 12) * 12  # banded for a retro feel
            px[x, y] = (20, 8, 4, a)
    save(vg, "effects/vignette.png")


# --------------------------------------------------------------------------
# Environment: The Dry Wastelands
# --------------------------------------------------------------------------
def gen_environment():
    S = 128
    rnd = random.Random(42)
    grid = [[rnd.random() for _ in range(16)] for _ in range(16)]

    def noise(x, y, cells):
        fx, fy = x / S * cells, y / S * cells
        x0, y0 = int(fx) % cells, int(fy) % cells
        x1, y1 = (x0 + 1) % cells, (y0 + 1) % cells
        tx, ty = fx - int(fx), fy - int(fy)
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = grid[y0][x0] * (1 - tx) + grid[y0][x1] * tx
        b = grid[y1][x0] * (1 - tx) + grid[y1][x1] * tx
        return a * (1 - ty) + b * ty

    img = Image.new("RGBA", (S, S))
    px = img.load()
    for y in range(S):
        for x in range(S):
            n = 0.6 * noise(x, y, 4) + 0.4 * noise(x, y, 16)
            n = round(n * 5) / 5  # posterize
            px[x, y] = (int(138 + 34 * n), int(100 + 26 * n), int(64 + 18 * n), 255)
    # cracks, wrapping at the edges so the tile is seamless
    for _ in range(16):
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        a = rnd.uniform(0, math.tau)
        for _ in range(rnd.randint(14, 40)):
            px[int(x) % S, int(y) % S] = (96, 66, 42, 255)
            if rnd.random() < 0.3:
                px[int(x + 1) % S, int(y + 1) % S] = (176, 134, 88, 255)
            x += math.cos(a)
            y += math.sin(a)
            a += rnd.uniform(-0.5, 0.5)
            if rnd.random() < 0.05:
                a += rnd.choice((-1.2, 1.2))
    for _ in range(40):
        x, y = rnd.randrange(S), rnd.randrange(S)
        px[x, y] = (112, 80, 52, 255)
        px[(x + 1) % S, y] = (184, 142, 96, 255)
    save(img, "environment/wasteland_ground.png")

    # dead bush
    bush = Image.new("RGBA", (20, 18), T)
    d = ImageDraw.Draw(bush)
    r2 = random.Random(3)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.33
        ln = r2.uniform(9, 15)
        ex, ey = 10 + math.cos(a) * ln, 17 + math.sin(a) * ln
        d.line([10, 17, ex, ey], fill=(74, 50, 32, 255))
        d.line([ex, ey, ex + r2.uniform(-3, 3), ey - 2], fill=(98, 70, 44, 255))
    save(bush, "environment/dead_bush.png")

    # broken pipe
    pipe = Image.new("RGBA", (40, 14), T)
    d = ImageDraw.Draw(pipe)
    d.rectangle([0, 3, 30, 11], fill=(96, 104, 112, 255), outline=(36, 38, 46, 255))
    d.line([1, 5, 29, 5], fill=(150, 160, 168, 255))
    d.rectangle([8, 2, 11, 12], fill=(70, 76, 84, 255), outline=(36, 38, 46, 255))
    d.rectangle([22, 6, 26, 9], fill=(150, 84, 44, 255))
    d.polygon([(30, 3), (36, 5), (33, 7), (38, 10), (30, 11)], fill=(80, 86, 94, 255), outline=(36, 38, 46, 255))
    save(pipe, "environment/broken_pipe.png")

    # rusty barrel
    barrel = Image.new("RGBA", (14, 18), T)
    d = ImageDraw.Draw(barrel)
    d.rectangle([1, 1, 12, 16], fill=(140, 78, 44, 255), outline=(40, 22, 14, 255))
    d.line([2, 5, 11, 5], fill=(90, 48, 28, 255))
    d.line([2, 12, 11, 12], fill=(90, 48, 28, 255))
    d.line([3, 2, 3, 15], fill=(190, 120, 70, 255))
    save(barrel, "environment/barrel.png")

    # ruined Council of Hose monument: pedestal + snapped hose statue
    mon = Image.new("RGBA", (34, 44), T)
    d = ImageDraw.Draw(mon)
    st, sd, so = (150, 146, 138, 255), (108, 104, 98, 255), (46, 42, 40, 255)
    d.rectangle([2, 32, 31, 42], fill=st, outline=so)
    d.rectangle([6, 26, 27, 32], fill=sd, outline=so)
    d.line([4, 36, 29, 36], fill=sd)
    d.rectangle([13, 8, 20, 26], fill=st, outline=so)           # column / hose body
    d.arc([8, 0, 26, 18], 180, 320, fill=so, width=3)           # coiled hose arc (snapped)
    d.arc([9, 1, 25, 17], 180, 320, fill=st, width=1)
    d.polygon([(13, 8), (17, 4), (20, 9)], fill=sd, outline=so)  # broken top
    d.rectangle([9, 37, 24, 39], fill=(190, 150, 60, 255))       # brass plaque
    d.line([15, 12, 18, 20], fill=so)
    save(mon, "environment/monument.png")

    skull = from_ascii([".OOOO..", "OWWWWO.", "OWOWOWO", "OWWWWWO", ".OWOWO.", ".OOOOO."],
                       {"O": (60, 46, 36), "W": (226, 214, 190)})
    save(skull, "environment/skull.png")


# --------------------------------------------------------------------------
# Quest site in The Dry Wastelands: Beggo's red truck, the debris on it, a sign
# --------------------------------------------------------------------------
def gen_wreck():
    O = (38, 18, 18, 255)
    red, lit, dark = (186, 48, 42, 255), (226, 88, 66, 255), (122, 30, 34, 255)
    rust, rust_d = (150, 84, 44, 255), (104, 56, 34, 255)
    steel, steel_d = (128, 128, 134, 255), (74, 74, 84, 255)
    glass, crack = (72, 96, 112, 255), (176, 204, 212, 255)
    tyre, tyre_l = (30, 28, 34, 255), (64, 60, 66, 255)

    img = Image.new("RGBA", (92, 48), T)
    d = ImageDraw.Draw(img)
    d.rectangle([8, 32, 82, 39], fill=(44, 32, 34, 255))                      # underbody
    d.rectangle([3, 19, 44, 35], fill=red, outline=O)                         # bed
    d.rectangle([2, 17, 45, 20], fill=dark, outline=O)                        # bed rail
    d.line([4, 21, 43, 21], fill=lit)
    for x in (14, 24, 34):
        d.line([x, 23, x, 33], fill=dark)
    d.polygon([(44, 35), (44, 7), (47, 4), (61, 4), (69, 18), (69, 35)], fill=red, outline=O)      # cab
    d.line([48, 5, 60, 5], fill=lit)
    d.polygon([(48, 17), (48, 8), (59, 8), (64, 17)], fill=glass, outline=O)
    d.line([(50, 15), (54, 11), (53, 9)], fill=crack)
    d.line([(54, 11), (59, 13), (61, 16)], fill=crack)
    d.line([54, 20, 54, 33], fill=dark)                                       # door
    d.line([57, 22, 60, 22], fill=steel)
    d.polygon([(69, 35), (69, 18), (84, 21), (88, 25), (88, 35)], fill=red, outline=O)             # hood
    d.line([70, 19, 83, 22], fill=lit)
    d.polygon([(70, 17), (82, 11), (84, 13), (72, 19)], fill=dark, outline=O)                      # sprung hood lid
    d.rectangle([84, 26, 88, 29], fill=(208, 190, 130, 255), outline=O)       # headlight, broken
    d.point([(86, 27), (85, 28)], fill=O)
    d.rectangle([80, 33, 91, 36], fill=steel, outline=steel_d)                # bumper
    for box in ([6, 28, 12, 33], [28, 24, 32, 27], [63, 29, 68, 34], [74, 25, 79, 28]):
        d.rectangle(box, fill=rust)
        d.point([(box[0], box[1]), (box[2], box[3]), (box[0] + 2, box[3])], fill=rust_d)
        d.point([(box[2], box[1]), (box[0], box[3])], fill=red)
    d.ellipse([10, 30, 25, 45], fill=tyre, outline=O)                         # rear wheel
    d.ellipse([14, 34, 21, 41], fill=steel_d, outline=tyre_l)
    d.ellipse([67, 34, 84, 45], fill=tyre, outline=O)                         # front wheel, flat
    d.ellipse([72, 36, 79, 42], fill=steel_d, outline=tyre_l)
    r = random.Random(8)                                                      # sand it has sunk into
    for x in range(1, 91):
        top = 43 + int(round(1.5 * math.sin(x * 0.16))) - (1 if r.random() < 0.25 else 0)
        for y in range(top, 47):
            img.putpixel((x, y), (168, 124, 80, 255) if y == top else (146, 106, 68, 255))
    save(img, "environment/red_truck.png")

    # three heaps of sand, planks, pipes and rocks, side by side
    W, H = 40, 34
    piles = []
    for seed in (5, 11, 23):
        r = random.Random(seed)
        pile = Image.new("RGBA", (W, H), T)
        d = ImageDraw.Draw(pile)
        for _ in range(3):                                                    # sticking out of the top
            x, a = r.randint(10, 30), r.uniform(-0.7, 0.7)
            tip = (x + math.sin(a) * 20, 25 - math.cos(a) * 20)
            d.line([(x, 25), tip], fill=O, width=5)
            d.line([(x, 25), tip], fill=r.choice([(142, 98, 58, 255), (116, 78, 48, 255), steel]), width=3)
        heights = [int(17 * math.sin(math.pi * (x + 0.5) / W) ** 0.7 + 1.6 * math.sin(x * 0.7 + seed)) for x in range(W)]
        for x in range(W):
            for y in range(H - 1 - max(1, heights[x]), H - 1):
                depth = y - (H - 1 - heights[x])
                c = (92, 64, 44) if depth == 0 else (196, 150, 98) if depth < 3 else (164, 120, 78) if depth < 9 else (134, 96, 62)
                if depth > 2 and r.random() < 0.08:
                    c = (112, 80, 52)
                pile.putpixel((x, y), c + (255,))
        for _ in range(5):
            x, y, s = r.randint(5, 30), r.randint(21, 28), r.randint(3, 5)
            d.polygon([(x, y + s), (x + 1, y), (x + s, y - 1), (x + s + 2, y + s)], fill=(128, 118, 110, 255), outline=(62, 52, 50, 255))
            d.point([x + 2, y + 1], fill=(176, 166, 152, 255))
        piles.append(pile)
    save(sheet(piles), "environment/debris_piles.png")

    # hand-painted sign on a crooked post
    img = Image.new("RGBA", (30, 34), T)
    d = ImageDraw.Draw(img)
    wood, wood_l, wood_d = (150, 104, 62, 255), (186, 136, 84, 255), (96, 62, 38, 255)
    d.rectangle([13, 16, 17, 32], fill=wood_d, outline=O)
    d.polygon([(1, 5), (28, 2), (29, 18), (2, 20)], fill=wood, outline=O)
    d.line([3, 6, 27, 3], fill=wood_l)
    d.line([3, 13, 27, 11], fill=wood_d)
    for x0, x1, y in ((5, 9, 9), (11, 17, 8), (19, 25, 7), (5, 12, 12), (14, 22, 11), (21, 25, 15)):
        d.line([x0, y, x1, y], fill=(196, 40, 36, 255))
    d.point([(3, 7), (26, 5), (4, 18), (26, 16)], fill=steel)
    save(img, "environment/wreck_sign.png")


# --------------------------------------------------------------------------
# The trail to the truck: tyre tracks, the cargo dropped along them, and what the
# debris turns into once it has been hosed off
# --------------------------------------------------------------------------
def gen_trail():
    O = (38, 18, 18, 255)
    red, lit, dark = (186, 48, 42, 255), (226, 88, 66, 255), (122, 30, 34, 255)
    steel, steel_l, steel_d = (128, 128, 134, 255), (182, 184, 190, 255), (74, 74, 84, 255)
    tyre, tyre_l = (30, 28, 34, 255), (64, 60, 66, 255)
    wood, wood_l, wood_d = (150, 104, 62, 255), (186, 136, 84, 255), (96, 62, 38, 255)
    sand, sand_l, sand_d = (164, 120, 78, 255), (196, 150, 98, 255), (112, 80, 52, 255)
    paper = (232, 222, 190, 255)

    # one stamp of both wheel ruts, driving right; repeated along the trail
    img = Image.new("RGBA", (8, 22), T)
    for top in (0, 16):
        for y in range(6):
            for x in range(8):
                edge = y in (0, 5)
                tread = (x + (y if y < 3 else 5 - y)) % 4 < 2
                a = 70 if edge else 165 if tread else 95
                img.putpixel((x, top + y), (74, 42, 26, a))
    save(img, "environment/tyre_tracks.png")

    def drift(img, x0, x1, base):
        """A little sand blown up against whatever has been lying here."""
        for x in range(x0, x1):
            h = 2 + int(round(1.4 * math.sin(x * 0.45)))
            for y in range(base - h, base + 1):
                img.putpixel((x, y), sand_l if y == base - h else sand)

    def note(d, x, y):
        d.rectangle([x, y, x + 6, y + 8], fill=paper, outline=O)
        for i in (2, 4, 6):
            d.line([x + 2, y + i, x + 4, y + i], fill=(150, 60, 50, 255))

    # 1: the spare tyre
    img = Image.new("RGBA", (30, 28), T)
    d = ImageDraw.Draw(img)
    d.ellipse([3, 1, 26, 25], fill=tyre, outline=O)
    for i in range(12):
        a = i * math.tau / 12
        d.line([(14.5 + math.cos(a) * 9, 13 + math.sin(a) * 9.5), (14.5 + math.cos(a) * 11, 13 + math.sin(a) * 11.5)], fill=tyre_l)
    d.ellipse([8, 6, 21, 20], fill=steel_d, outline=tyre_l)
    d.ellipse([11, 9, 18, 17], fill=steel, outline=steel_d)
    d.point([(14, 11), (12, 13), (17, 13), (14, 16)], fill=steel_l)
    note(d, 17, 11)
    drift(img, 1, 29, 27)
    save(img, "environment/trail_tyre.png")

    # 2: shop stock, one crate burst open
    img = Image.new("RGBA", (48, 32), T)
    d = ImageDraw.Draw(img)
    for x, y in ((3, 13), (13, 0)):
        d.rectangle([x, y, x + 17, y + 14], fill=wood, outline=O)
        d.line([x + 1, y + 1, x + 16, y + 1], fill=wood_l)
        d.line([x + 1, y + 7, x + 16, y + 7], fill=wood_d)
        d.line([x + 2, y + 12, x + 15, y + 3], fill=wood_d)
    d.polygon([(26, 28), (29, 15), (43, 17), (41, 29)], fill=wood_d, outline=O)
    d.polygon([(28, 26), (30, 18), (40, 19), (39, 27)], fill=(44, 28, 24, 255))
    for x, y, c in ((29, 23, (72, 160, 206, 255)), (34, 21, (96, 176, 84, 255)), (38, 24, (222, 176, 62, 255))):   # cans
        d.rectangle([x, y, x + 3, y + 6], fill=c, outline=O)
        d.point([x + 1, y + 1], fill=(240, 240, 236, 255))
    note(d, 8, 16)
    drift(img, 1, 47, 31)
    save(img, "environment/trail_crates.png")

    # 3: the driver's door, planted in the sand
    img = Image.new("RGBA", (32, 36), T)
    d = ImageDraw.Draw(img)
    d.polygon([(6, 33), (3, 14), (11, 2), (24, 1), (28, 32)], fill=red, outline=O)
    d.polygon([(7, 14), (13, 5), (22, 4), (24, 13)], fill=(72, 96, 112, 255), outline=O)
    d.line([(12, 12), (16, 8), (15, 5)], fill=(176, 204, 212, 255))
    d.line([5, 17, 25, 16], fill=lit)
    d.line([6, 26, 26, 25], fill=dark)
    d.rectangle([21, 19, 25, 20], fill=steel_l, outline=steel_d)
    for x, y in ((8, 29), (10, 28), (22, 29), (24, 23)):
        d.point([(x, y), (x + 1, y)], fill=(150, 84, 44, 255))
    note(d, 10, 18)
    drift(img, 1, 31, 35)
    save(img, "environment/trail_door.png")

    # The Scrapheap: sand and wreckage on two tyres, headlights for eyes
    W, H = 56, 52
    frames = []
    for step in (0, 1):
        r = random.Random(4)
        img = Image.new("RGBA", (W, H), T)
        d = ImageDraw.Draw(img)
        up = step
        for x, a, c in ((17, -0.55, wood), (27, -0.1, steel), (36, 0.35, wood), (40, 0.6, steel)):   # sticking out of its back
            tip = (x + math.sin(a) * 23, 27 + up - math.cos(a) * 23)
            d.line([(x, 27 + up), tip], fill=O, width=6)
            d.line([(x, 27 + up), tip], fill=c, width=4)
            d.line([(x - 1, 27 + up), (tip[0] - 1, tip[1])], fill=wood_l if c == wood else steel_l)
        for x in (3, 38):                                                     # tyres it drags itself along on
            lift = up if x == 3 else 1 - up
            d.ellipse([x, 34 - lift, x + 14, 50 - lift], fill=tyre, outline=O)
            d.ellipse([x + 4, 38 - lift, x + 10, 46 - lift], fill=steel_d, outline=tyre_l)
        heights = [int(31 * math.sin(math.pi * (x - 4.5) / 47) ** 0.55 + 1.8 * math.sin(x * 0.8)) if 5 <= x <= 51 else 0 for x in range(W)]
        base = 47
        for x in range(5, 52):
            top = base - max(1, heights[x]) + up
            for y in range(top, base):
                depth = y - top
                c = (92, 64, 44, 255) if depth == 0 else sand_l if depth < 4 else sand if depth < 15 else (134, 96, 62, 255)
                if depth > 3 and r.random() < 0.09:
                    c = sand_d
                img.putpixel((x, y), c)
        d.polygon([(8, 33 + up), (12, 23 + up), (20, 24 + up), (18, 36 + up)], fill=red, outline=O)      # a piece of fender
        d.line([(12, 25 + up), (18, 26 + up)], fill=lit)
        d.rectangle([39, 29 + up, 47, 35 + up], fill=wood, outline=O)
        d.line([40, 32 + up, 46, 32 + up], fill=wood_d)
        for x in (20, 33):                                                    # headlights
            d.ellipse([x - 1, 23 + up, x + 7, 31 + up], fill=steel_d, outline=O)
            d.ellipse([x + 1, 25 + up, x + 5, 29 + up], fill=(255, 214, 92, 255))
            d.rectangle([x + 2, 26 + up, x + 3, 27 + up], fill=(255, 250, 214, 255))
        d.line([(19, 22 + up), (27, 24 + up)], fill=O, width=2)               # frown
        d.line([(41, 22 + up), (33, 24 + up)], fill=O, width=2)
        mouth = 35 + up
        d.rectangle([18, mouth, 42, mouth + 8], fill=(26, 18, 22, 255), outline=O)                       # grille
        for x in range(20, 42, 4):
            d.rectangle([x, mouth + 1, x + 1, mouth + 7], fill=steel_l if x % 8 else steel)
        frames.append(img)
    save(sheet(frames), "enemies/scrapheap.png")


# --------------------------------------------------------------------------
# Upgrade / weapon icons (16x16)
# --------------------------------------------------------------------------
def gen_icons():
    O = (14, 12, 20, 255)

    def icon(name, fn, bg=(34, 40, 64, 255)):
        img = Image.new("RGBA", (16, 16), T)
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, 15, 15], fill=bg, outline=O)
        fn(d, img)
        save(img, "ui/icons/%s.png" % name)

    def hose(d, img, brass=(214, 168, 64, 255), jet=(84, 172, 255, 255)):
        d.rectangle([2, 7, 7, 10], fill=(34, 34, 40, 255))
        d.rectangle([7, 6, 11, 11], fill=brass)
        d.line([12, 8, 14, 6], fill=jet)
        d.line([12, 9, 14, 9], fill=jet)
        d.line([12, 10, 14, 12], fill=jet)
        d.line([2, 11, 2, 13], fill=(56, 104, 60, 255))

    icon("holy_hose", hose)
    icon("hose_of_judgment", lambda d, i: hose(d, i, (255, 236, 140, 255), (255, 255, 255, 255)), bg=(120, 60, 20, 255))

    def gauge(d, img):
        d.ellipse([2, 2, 13, 13], fill=(230, 230, 230, 255), outline=O)
        d.line([8, 8, 11, 4], fill=(220, 40, 40, 255))
        d.point([8, 8], fill=O)
        d.arc([4, 4, 11, 11], 180, 270, fill=(60, 160, 60, 255))

    icon("industrial_pressure", gauge)

    def clock(d, img):
        d.ellipse([2, 2, 13, 13], fill=(250, 240, 200, 255), outline=O)
        d.line([8, 8, 8, 4], fill=O)
        d.line([8, 8, 11, 8], fill=O)

    icon("mandatory_overtime", clock)

    def shield(d, img):
        d.polygon([(3, 3), (12, 3), (12, 9), (8, 13), (7, 13), (3, 9)], fill=(90, 140, 220, 255), outline=O)
        d.line([7, 5, 7, 10], fill=(240, 240, 255, 255))
        d.line([5, 7, 10, 7], fill=(240, 240, 255, 255))

    icon("administrative_immunity", shield)

    def envelope(d, img):
        d.rectangle([2, 4, 13, 12], fill=(240, 240, 240, 255), outline=O)
        d.line([2, 4, 7, 9], fill=O)
        d.line([13, 4, 8, 9], fill=O)
        d.ellipse([10, 1, 14, 5], fill=(60, 180, 90, 255))

    icon("inbox_zero", envelope)

    def droplet_plus(d, img):
        d.polygon([(7, 2), (11, 8), (11, 11), (9, 13), (6, 13), (4, 11), (4, 8)], fill=(84, 172, 255, 255), outline=O)
        d.line([7, 7, 7, 11], fill=(255, 255, 255, 255))
        d.line([5, 9, 9, 9], fill=(255, 255, 255, 255))

    icon("hydration_nation", droplet_plus)

    def stamp(d, img):
        d.ellipse([2, 2, 13, 13], outline=(220, 50, 50, 255), width=2)
        d.line([5, 8, 7, 10], fill=(220, 50, 50, 255), width=1)
        d.line([7, 10, 11, 5], fill=(220, 50, 50, 255), width=1)

    icon("council_approval", stamp, bg=(236, 228, 204, 255))

    def arrow_up(d, img):
        d.polygon([(8, 2), (13, 8), (10, 8), (10, 13), (5, 13), (5, 8), (2, 8)], fill=(255, 220, 90, 255), outline=O)

    icon("unpaid_overtime", arrow_up)

    def rings(d, img):
        d.ellipse([1, 1, 14, 14], outline=(84, 172, 255, 255))
        d.ellipse([4, 4, 11, 11], outline=(150, 210, 255, 255))
        d.rectangle([7, 7, 8, 8], fill=(255, 255, 255, 255))

    icon("the_hose_must_flow", rings)

    def boot(d, img):
        d.polygon([(4, 2), (8, 2), (8, 9), (13, 10), (13, 13), (4, 13)], fill=(150, 96, 50, 255), outline=O)
        d.line([1, 5, 2, 5], fill=(255, 255, 255, 255))
        d.line([1, 8, 2, 8], fill=(255, 255, 255, 255))

    icon("sprint_planning", boot)

    def heart(d, img):
        d.polygon([(3, 5), (5, 3), (7, 5), (8, 5), (10, 3), (12, 5), (12, 8), (8, 13), (7, 13), (3, 8)],
                  fill=(230, 60, 80, 255), outline=O)
        d.point([5, 5], fill=(255, 200, 210, 255))

    icon("protein_shake", heart)

    def magnet(d, img):
        d.arc([3, 2, 12, 12], 180, 360, fill=(160, 160, 175, 255), width=3)
        d.rectangle([3, 7, 5, 12], fill=(220, 50, 50, 255))
        d.rectangle([10, 7, 12, 12], fill=(60, 110, 230, 255))

    icon("magnetic_personality", magnet)

    def mug(d, img):
        d.rectangle([3, 6, 10, 13], fill=(240, 240, 240, 255), outline=O)
        d.arc([9, 7, 13, 11], 270, 90, fill=O)
        d.line([5, 2, 5, 4], fill=(200, 200, 200, 255))
        d.line([8, 2, 8, 4], fill=(200, 200, 200, 255))
        d.rectangle([4, 7, 9, 8], fill=(110, 70, 40, 255))

    icon("coffee_break", mug)

    def coin(d, img):
        d.ellipse([3, 3, 12, 12], fill=(250, 200, 60, 255), outline=(90, 56, 10, 255))
        d.line([6, 6, 6, 10], fill=(90, 56, 10, 255))
        d.line([9, 6, 9, 10], fill=(90, 56, 10, 255))
        d.line([6, 8, 9, 8], fill=(90, 56, 10, 255))

    icon("petty_cash", coin)

    # game icon
    ic = Image.new("RGBA", (16, 16), (24, 60, 130, 255))
    d = ImageDraw.Draw(ic)
    hose(d, ic)
    save(ic.resize((128, 128), Image.NEAREST), "ui/icon.png")


if __name__ == "__main__":
    gen_jon()
    gen_enemies()
    gen_small()
    gen_environment()
    gen_wreck()
    gen_trail()
    gen_icons()
