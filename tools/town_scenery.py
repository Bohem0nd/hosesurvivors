"""Hosetown's night sky, masonry and street furniture. Run via gen_town.py."""
import math
import random

from PIL import Image, ImageDraw

INK, DARK, STONE, LIT, EDGE = "#0c1024", "#222944", "#475479", "#778fb1", "#a2cbe4"
OAK, GRAIN, SPLIT = "#664153", "#a86b58", "#e5a575"
GOLD = "#dcb981"
SHADOW = (5, 8, 25, 145)


def canvas(w, h, floor=0):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    if floor:
        d.ellipse((1, h - floor, w - 2, h - 1), SHADOW)
    return img, d


def paving(road=False):
    """Offset rows wrap horizontally. Mortar and small chips soften the grid."""
    w, h, step = (128, 96, 8) if road else (320, 240, 10)
    rng = random.Random(717)
    img = Image.new("RGBA", (w, h), "#293552" if road else "#191f39")
    d = ImageDraw.Draw(img)
    for y in range(0, h, step):
        widths = [16] * (w // 16) if road else [12, 14, 16, 22] * (w // 64)
        rng.shuffle(widths)
        x = -(y // step % 2) * 8 if road else -rng.randrange(12)
        for width in widths:
            tone = rng.choice(["#47597c", "#506389", "#435575", "#495e83"] if road else
                              ["#242c49", "#202943", "#252e4d", "#222b48", "#1c233e"])
            chip = rng.randint(1, 3)
            for a in (x, x + w):
                b = a + width - 2
                d.rounded_rectangle((a, y, b, y + step - 2), 2, tone)
                d.line((a + chip, y, b - 2, y), "#7089a8" if road else "#303b5a")
                d.line((a + 1, y + 1, a + 1, y + 2), "#586e92" if road else "#293452")
                d.line((b - chip, y + 3, b, y + 2), "#364666" if road else "#1c243f")
            x += width
    if road:
        for x, y in [(19, 28), (69, 51), (91, 14), (34, 84), (104, 73)]:
            d.line((x - 7, y - 6, x, y - 2, x - 2, y, x + 7, y + 5), "#27324f")
            d.line((x - 2, y + 1, x + 2, y + 4), LIT)
            d.line((x, y - 2, x + 6, y - 4), "#283453")
        return img
    # Islands of dark moss, sprigs, loose chips and branching fractures.
    for _ in range(38):
        x, y = rng.randint(24, w - 25), rng.randint(16, h - 17)
        for _ in range(22):
            a, b = x + rng.randint(-17, 17), y + rng.randint(-6, 6)
            d.ellipse((a - 5, b - 2, a + 5, b + 2), rng.choice(["#162238", "#162338", "#192b3e"]))
        for _ in range(15):
            a, b = x + rng.randint(-17, 17), y + rng.randint(-7, 7)
            d.line((a, b, a + rng.randint(-2, 2), b - rng.randint(1, 4)), rng.choice(["#295264", "#203e50"]))
    for _ in range(10):
        x, y = rng.randint(30, w - 31), rng.randint(20, h - 26)
        d.line((x - 16, y - 9, x - 4, y - 3, x - 7, y - 1, x + 1, y + 1,
                x - 2, y + 6, x + 7, y + 13), "#111831")
        d.line((x, y + 1, x + 9, y, x + 11, y - 4, x + 19, y - 6), "#141931")
    for _ in range(220):
        x, y = rng.randrange(w - 4), rng.randrange(h - 2)
        d.line((x, y, x + rng.randrange(3), y), rng.choice(["#394564", "#11182d", "#303e60"]))
    return img


def plaza():
    img, d = canvas(184, 104)
    rng = random.Random(37)
    for r, tone in [(91, INK), (89, STONE), (87, INK), (85, LIT), (83, DARK),
                    (75, DARK), (74, INK), (72, GOLD), (70, DARK), (68, STONE)]:
        h = round(r * .56)
        d.ellipse((92 - r, 52 - h, 92 + r, 52 + h), tone)
    for n, inner, outer in [(40, 75, 85), (24, 42, 68), (16, 16, 41)]:
        for i in range(n):
            a = math.tau * (i + .5) / n
            pts = [(92 + math.cos(a + j * math.tau / n) * r,
                    52 + math.sin(a + j * math.tau / n) * r * .56)
                   for j, r in [(0, inner), (0, outer), (1, outer), (1, inner)]]
            d.polygon(pts, rng.choice(["#405175", "#50678e", "#576d91", "#42577e"]), DARK)
            d.line(pts[1:3], LIT)
    for i in range(8):
        a = math.tau * i / 8
        x, y = round(92 + 79 * math.cos(a)), round(52 + 44 * math.sin(a))
        d.polygon([(x - 6, y), (x, y - 4), (x + 6, y), (x, y + 4)], GOLD, INK)
        d.line((x - 2, y, x + 2, y), "#d1f6ff")
    # A silver crescent inlaid just below the portal steps.
    d.ellipse((78, 65, 106, 86), DARK, INK)
    d.ellipse((82, 68, 102, 83), "#b9e5ff")
    d.ellipse((87, 66, 103, 80), DARK)
    d.polygon([(96, 69), (97, 73), (101, 74), (97, 75), (96, 78), (95, 75), (91, 74), (95, 73)], GOLD)
    for x, y in [(26, 23), (122, 77), (41, 73), (150, 29)]:
        d.line((x, y, x + 4, y + 7, x, y + 7, x + 6, y + 14), DARK, 2)
    return img


def skyline():
    """Distant keep, moon and layers of roofs beyond the north parapet."""
    img, d = canvas(1248, 160)
    rng = random.Random(29)
    mx, my = 713, 51
    for y in range(160):
        v = y // 5
        d.line((0, y, 1247, y), (14 + 2 * v, 18 + 3 * v, 52 + 4 * v))
        for x in range(mx - 112, mx + 113):
            distance = math.hypot(x - mx, y - my)
            k = (max(0, 112 - distance) / 90) ** 2
            if k > 0:
                d.point((x, y), (14 + 2 * v + int(90 * k), 18 + 3 * v + int(147 * k), 52 + 4 * v + int(136 * k)))
    for _ in range(265):
        x, y = rng.randrange(1248), rng.randrange(110)
        d.point((x, y), rng.choice([LIT, EDGE, "#5e7ab0"]))
        if rng.randrange(10) == 0:
            d.line((x - 1, y, x + 1, y), EDGE)
            d.line((x, y - 2, x, y + 2), EDGE)
    d.ellipse((mx - 23, my - 23, mx + 23, my + 23), "#e8fcff")
    for _ in range(21):
        x, y = rng.randrange(-15, 16), rng.randrange(-15, 16)
        d.ellipse((mx + x - 2, my + y - 2, mx + x + 2, my + y + 2), "#d2f2fc")
    for _ in range(34):
        x, y = rng.randrange(1248), rng.randint(37, 113)
        for _ in range(6):
            a, b = x + rng.randint(-48, 48), y + rng.randint(-4, 4)
            d.line((a, b, a + rng.randrange(15, 62), b), "#516da0" if y > 66 else "#3a558b", 2)

    def tower(x, y, w, color, spire, flag=False):
        d.rectangle((x - w, y, x + w, 146), color)
        if spire:
            d.polygon([(x - w - 3, y), (x, y - w * 3), (x + w + 3, y)], color)
            if flag:
                d.line((x, y - w * 3 - 7, x, y), color)
                d.line((x, y - w * 3 - 6, x + 8, y - w * 3 - 5), color, 2)
        else:
            for i in range(x - w, x + w, 5):
                d.rectangle((i, y - 4, i + 2, y), color)
        for i in range(x - w + 3, x + w - 1, 5):
            d.line((i, y + 4, i, y + 9), "#465882")
    for layer, tone in enumerate(["#344575", "#25325c", "#151d3d"]):
        for x in range(0, 1250, 14):
            y = rng.randrange(94, 118) + layer * 10
            tower(x, y, rng.randint(7, 11), tone, rng.randrange(4) == 0)
        if layer == 0:
            for cx in (190, 534, 986):
                for i, y in enumerate([80, 68, 88, 53, 78, 62, 83]):
                    tower(cx + (i - 3) * 16, y, 11, "#1d2b55", i % 2, True)
    for x in range(0, 1248, 16):
        y = rng.choice([124, 125, 129, 134, 137]) if x % 32 else 135
        d.rectangle((x, y, x + 15, 159), DARK, INK)
        d.line((x, y, x + 14, y), LIT)
        d.line((x + 1, y + 2, x + 14, y + 2), STONE)
    for y in range(140, 160, 5):
        for x in range(-16 + (y % 2) * 8, 1248, 16):
            d.rectangle((x, y, x + 15, y + 4), rng.choice([DARK, "#2b3553", "#323d60"]), "#141b32")
    return img


def lamp():
    img, d = canvas(42, 62, 6)
    # Sheared iron post with the top still hanging by a thread.
    d.rectangle((6, 54, 19, 59), STONE, INK)
    d.line((7, 55, 17, 55), EDGE)
    d.polygon([(9, 54), (11, 45), (11, 31), (16, 35), (15, 45), (17, 54)], DARK, INK)
    d.line((11, 51, 12, 45, 12, 34), LIT)
    d.polygon([(12, 30), (19, 5), (24, 5), (15, 33)], DARK, INK)
    d.line((13, 29, 20, 6), EDGE)
    d.line((15, 19, 20, 11, 35, 15), INK, 4)
    d.line((21, 10, 35, 14), LIT)
    d.arc((18, 10, 30, 21), 10, 180, INK, 2)
    d.line((33, 15, 32, 20), INK, 2)
    for x, y in [(21, 6), (13, 42), (13, 37)]:
        d.rectangle((x - 4, y, x + 4, y + 3), "#90745f", INK)
        d.line((x - 3, y + 1, x, y + 1), GOLD)
    d.polygon([(21, 1), (18, 5), (24, 5)], GOLD, INK)
    d.polygon([(32, 18), (39, 25), (23, 23)], STONE, INK)
    d.line((26, 22, 31, 19), EDGE)
    d.polygon([(25, 24), (37, 25), (33, 36), (25, 34)], DARK, INK)
    d.polygon([(27, 25), (30, 25), (27, 30)], LIT)
    d.line((32, 25, 29, 29, 31, 30, 29, 35), INK)
    d.line((24, 34, 34, 36), INK, 3)
    d.line((25, 34, 29, 35), GOLD)
    d.polygon([(22, 57), (28, 55), (25, 58)], LIT)
    return img


def torch():
    img, d = canvas(22, 37, 5)
    for x, y in [(3, 30), (5, 26)]:
        d.rectangle((x, y, 21 - x, y + 4), STONE, INK)
        d.line((x + 1, y + 1, 17 - x, y + 1), LIT)
    d.rectangle((8, 9, 13, 26), OAK, INK)
    d.line((9, 13, 9, 25), GRAIN)
    d.polygon([(5, 4), (7, 1), (10, 4), (14, 0), (16, 4), (14, 10), (7, 10)], "#27243b", INK)
    d.line((6, 4, 7, 3, 9, 5, 14, 2), LIT)
    for y, x in [(6, 4), (10, 5), (14, 7), (23, 6)]:
        d.rectangle((x, y, 21 - x, y + 3), "#84625b", INK)
        d.line((x + 1, y + 1, 10, y + 1), GOLD)
    return img


def plank(d, a, b, width=5):
    x, y = a
    u, v = b
    d.line((x, y, u, v), INK, width + 2)
    d.line((x + 1, y, u - 1, v), OAK, width)
    d.line((x + 1, y - width // 2, u - 1, v - width // 2), GRAIN)
    d.line((x + 2, y - width // 2, x + 5, y - width // 2), SPLIT)


def crate():
    img, d = canvas(44, 32, 7)
    d.polygon([(4, 26), (4, 6), (21, 7), (29, 2), (29, 23), (23, 27)], DARK, INK)
    for y in (10, 16, 22):
        plank(d, (21, y), (30, y - 4))
        plank(d, (4, y), (12 + (y % 5), y))
    plank(d, (2, 5), (17, 5), 3)
    plank(d, (3, 26), (24, 26), 3)
    plank(d, (4, 24), (20, 9), 3)
    plank(d, (15, 17), (26, 29), 3)
    plank(d, (25, 13), (38, 26), 3)
    d.line((30, 29, 42, 27), GRAIN, 2)
    d.line((10, 4, 19, 1), GRAIN, 2)
    return img


def cart():
    img, d = canvas(76, 44, 8)
    plank(d, (39, 27), (73, 38), 3)
    plank(d, (42, 31), (64, 42), 3)
    for x, y in [(17, 26), (48, 32)]:
        d.ellipse((x - 10, y - 10, x + 10, y + 10), INK)
        d.ellipse((x - 9, y - 9, x + 9, y + 9), OAK, GRAIN, 2)
    d.polygon([(6, 6), (34, 10), (48, 16), (49, 33), (6, 26)], "#312337", INK)
    for y in (6, 13, 20):
        plank(d, (5, y), (25 + y, y + 5))
    plank(d, (3, 26), (53, 34))
    for x, y in [(8, 3), (31, 8), (46, 14)]:
        d.line((x, y, x - 3, y + 23), INK, 5)
        d.line((x, y, x - 3, y + 21), GRAIN, 3)
        d.point((x, y + 3), EDGE)
    plank(d, (34, 7), (48, 3), 3)
    plank(d, (41, 16), (55, 9), 3)
    d.ellipse((9, 15, 37, 43), INK)
    d.ellipse((10, 16, 36, 42), GRAIN, LIT)
    d.ellipse((13, 19, 33, 39), DARK, INK)
    for dx, dy in [(0, 10), (7, 7), (10, 0), (7, -7)]:
        d.line((23 - dx, 29 - dy, 23 + dx, 29 + dy), GRAIN, 2)
    d.ellipse((19, 25, 27, 33), OAK, INK)
    d.ellipse((21, 27, 25, 31), GOLD, INK)
    d.arc((40, 19, 62, 41), 20, 135, GRAIN, 3)
    d.line((53, 32, 58, 39), INK, 2)
    return img


def battlement(banner):
    img, d = canvas(80, 86 if banner else 46, 8)
    rng = random.Random(57)
    base = img.height - 5
    for i, height in enumerate([24, 32, 24, 16, 8, 16, 8]):
        x = i * 10 + 5
        for y in range(base - height, base, 8):
            d.rectangle((x, y, x + 10, y + 8), rng.choice([STONE, DARK, "#354364"]), INK)
            d.line((x + 1, y + 1, x + 9, y + 1), LIT if y == base - height else STONE)
    if banner:
        for y in range(14, base, 7):
            d.rectangle((19, y, 41, y + 7), STONE, INK)
            d.rectangle((34, y + 1, 40, y + 6), DARK)
            d.line((20, y + 1, 20, y + 6), LIT)
        for y in (10, 17, 69, 76):
            d.rectangle((16, y, 44, y + 5), STONE, INK)
            d.line((17, y + 1, 43, y + 1), LIT)
        for x in (17, 35):
            d.rectangle((x, 3, x + 8, 10), STONE, INK)
            d.line((x + 1, 4, x + 7, 4), EDGE)
        d.line((21, 25, 64, 25), INK, 4)
        d.line((21, 24, 64, 24), GOLD)
        d.polygon([(39, 26), (60, 26), (60, 58), (57, 51), (56, 64), (52, 60),
                   (50, 70), (46, 59), (44, 64), (43, 52), (39, 56)], "#682950", INK)
        d.line((41, 27, 41, 51), "#bb5771", 2)
        d.line((58, 27, 58, 50), "#411d44", 3)
        d.line((40, 29, 59, 29), GOLD)
        d.ellipse((43, 35, 55, 47), GOLD)
        d.ellipse((47, 34, 56, 44), "#682950")
        d.polygon([(46, 49), (52, 49), (49, 54)], GOLD)
    for _ in range(19):
        x = rng.randint(4, 73)
        y = base + rng.randint(-4, 3)
        d.polygon([(x - 3, y), (x - 1, y - 4), (x + 2, y - 3), (x + 4, y)], STONE, INK)
        d.line((x - 1, y - 3, x + 1, y - 3), LIT)
    return img


def generate(save):
    save(paving(), "flagstones.png")
    save(paving(True), "road.png")
    save(plaza(), "plaza.png")
    save(skyline(), "skyline.png")
    for name, draw in [("broken_lamp", lamp), ("unlit_torch", torch),
                       ("broken_crate", crate), ("broken_cart", cart)]:
        save(draw(), name + ".png")
    save(battlement(True), "banner_tower.png")
    save(battlement(False), "ruined_wall.png")
