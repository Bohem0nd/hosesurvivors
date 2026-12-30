#!/usr/bin/env python3
"""Generates PLACEHOLDER pixel art for Hosetown (assets/sprites/town/).

Each building is drawn once in its restored state; `ruin()` then wrecks a copy of it, so
the two always line up. Replace any file with final art of any size (see ASSET_GUIDE.md):
buildings are anchored at bottom-centre. Re-run with:  python3 tools/gen_town.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

import town_scenery

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "sprites", "town")
FONT = ImageFont.truetype(os.path.join(HERE, "..", "assets", "fonts", "Silkscreen-Regular.ttf"), 8)
INK = (20, 15, 22)
BRASS, BRASS_L, BRASS_D = (214, 168, 64), (255, 226, 130), (122, 90, 28)
WATER, WATER_L, WATER_D = (84, 172, 255), (200, 234, 255), (36, 92, 176)
STONE, WOOD = (108, 133, 174), (128, 84, 50)
GLOW = (255, 216, 120)


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3])


def save(img, rel):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("wrote", rel, img.size)


class Canvas:
    def __init__(self, w, h, seed):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.d.fontmode = "1"
        self.rng = random.Random(seed)
        self.w, self.h = w, h
        self.signs = []
        self.base = h - 4   # ground line; the rest is room for rubble and grass

    def box(self, x0, y0, x1, y1, c, line=INK):
        self.d.rectangle([x0, y0, x1, y1], fill=c, outline=line)

    def poly(self, pts, c, line=INK):
        self.d.polygon(pts, fill=c, outline=line)

    def textured(self, mask_draw, pattern):
        """Fill the shape drawn by `mask_draw(d)` with pattern(x, y), then ink its edge."""
        mask = Image.new("L", (self.w, self.h), 0)
        mask_draw(ImageDraw.Draw(mask))
        m, px = mask.load(), self.img.load()
        for y in range(self.h):
            for x in range(self.w):
                if not m[x, y]:
                    continue
                edge = any(not (0 <= x + a < self.w and 0 <= y + b < self.h and m[x + a, y + b])
                           for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                px[x, y] = (INK if edge else tuple(pattern(x, y))) + (255,)

    def bricks(self, x0, y0, x1, y1, c, bw=8, bh=4):
        tones = {}

        def pat(x, y):
            row = (y - y0) // bh
            col = (x - x0 + (row % 2) * bw // 2) // bw
            if (y - y0) % bh == bh - 1 or (x - x0 + (row % 2) * bw // 2) % bw == bw - 1:
                return shade(c, 0.72)
            tone = tones.setdefault((row, col), self.rng.choice([0.92, 1, 1, 1.06, 1.12]))
            side = 0.84 if x > x1 - (x1 - x0) * 0.14 else 1.0
            return shade(c, tone * side)
        self.textured(lambda d: d.rectangle([x0, y0, x1, y1], fill=255), pat)

    def planks(self, x0, y0, x1, y1, c, pw=6):
        def pat(x, y):
            i = (x - x0) // pw
            if (x - x0) % pw == 0:
                return shade(c, 0.65)
            return shade(c, 0.94 + 0.05 * ((i * 7) % 4) - (0.1 if (y * 3 + i * 5) % 17 == 0 else 0))
        self.textured(lambda d: d.rectangle([x0, y0, x1, y1], fill=255), pat)

    def roof(self, pts, c, rh=5):
        top = min(p[1] for p in pts)
        bottom = max(p[1] for p in pts)

        def pat(x, y):
            row = (y - top) // rh
            if (y - top) % rh == rh - 1:
                return shade(c, 0.62)
            if (x + row * 3) % 7 == 0:
                return shade(c, 0.8)
            return shade(c, 1.18 - 0.35 * (y - top) / max(1, bottom - top))
        self.textured(lambda d: d.polygon(pts, fill=255), pat)

    def metal(self, x0, y0, x1, y1, c, step=4):
        self.textured(lambda d: d.rectangle([x0, y0, x1, y1], fill=255),
                      lambda x, y: shade(c, (1.14, 1.0, 0.9, 0.74)[((x - x0) % step) * 4 // step]))

    def window(self, x, y, w, h, glass=GLOW, frame=WOOD):
        self.box(x - 1, y - 1, x + w, y + h, frame)
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=shade(glass, 0.86))
        self.d.polygon([(x, y), (x + w // 2, y), (x, y + h // 2)], fill=glass)
        self.d.line([x + w // 2, y, x + w // 2, y + h - 1], fill=INK)
        self.d.line([x, y + h // 2, x + w - 1, y + h // 2], fill=INK)
        self.d.line([x - 2, y + h + 1, x + w + 1, y + h + 1], fill=shade(frame, 1.3))

    def door(self, cx, w, h, c=WOOD, double=False):
        x0, x1, y0 = cx - w // 2, cx + w // 2, self.base - h
        self.planks(x0, y0, x1, self.base, c, 4)
        if double:
            self.d.line([cx, y0, cx, self.base], fill=INK)
            for x in (cx - 2, cx + 2):
                self.d.point((x, self.base - h // 2), fill=BRASS_L)
        else:
            self.d.point((x1 - 2, self.base - h // 2), fill=BRASS_L)
        self.box(x0 - 3, self.base - 1, x1 + 3, self.base + 1, shade(STONE, 1.1))

    def sign(self, cx, y, text, bg=(38, 32, 48), fg=BRASS_L, edge=BRASS):
        w = int(self.d.textlength(text, font=FONT))
        self.box(cx - w // 2 - 5, y - 1, cx + w // 2 + 4, y + 11, INK)
        self.box(cx - w // 2 - 4, y, cx + w // 2 + 3, y + 10, bg, edge)
        self.signs.append((cx - w // 2, y, w))
        self.d.text((cx - w // 2, y), text, font=FONT, fill=fg)

    def ring(self, cx, cy, r, c=BRASS, width=3):
        self.d.ellipse([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], outline=INK, width=width + 2)
        self.d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c, width=width)
        self.d.arc([cx - r, cy - r, cx + r, cy + r], 180, 290, fill=shade(c, 1.35), width=1)


# --------------------------------------------------------------------------
# Restored buildings
# --------------------------------------------------------------------------
def church():
    c = Canvas(156, 176, 1)
    b, wall, slate = c.base, (196, 186, 166), (66, 82, 128)
    for x in (22, 134):                                     # side aisles
        c.bricks(x - 14, b - 50, x + 14, b, shade(wall, 0.9))
        c.roof([(x - 18, b - 50), (x, b - 68), (x + 18, b - 50)], slate)
        c.window(x - 5, b - 38, 10, 20, WATER, STONE)
    c.bricks(34, b - 76, 122, b, wall)                      # nave
    c.roof([(28, b - 74), (78, b - 118), (128, b - 74)], slate)
    c.bricks(60, b - 132, 96, b, shade(wall, 1.06))         # steeple
    c.roof([(55, b - 130), (78, b - 162), (101, b - 130)], slate)
    c.ring(78, b - 163, 5, BRASS, 2)                        # the holy coil on the spire
    c.window(71, b - 122, 14, 18, GLOW, STONE)
    c.d.ellipse([64, b - 96, 92, b - 68], fill=INK)         # rose window: a coiled hose
    c.d.ellipse([66, b - 94, 90, b - 70], fill=WATER_D)
    for r, col in ((11, WATER), (7, WATER_L), (3, WATER)):
        c.d.ellipse([78 - r, b - 82 - r, 78 + r, b - 82 + r], outline=col, width=2)
    c.ring(78, b - 82, 13, BRASS, 2)
    for x in (42, 105):
        c.window(x, b - 54, 10, 26, WATER, STONE)
    c.door(78, 24, 36, shade(WOOD, 0.9), True)
    c.d.arc([64, b - 50, 92, b - 24], 180, 360, fill=BRASS, width=2)
    c.sign(78, b - 60, "HOLY HOSE")
    return c


def shop():
    c = Canvas(118, 104, 2)
    b = c.base
    c.bricks(10, b - 74, 108, b, (176, 124, 92))
    c.box(6, b - 80, 112, b - 73, (96, 62, 48))
    c.sign(59, b - 91, "BEGGO'S", (110, 30, 34))
    c.sign(59, b - 71, "TAX & TRADE", (38, 32, 48))
    for x in (16, 78):                                      # display windows
        c.box(x, b - 40, x + 24, b - 10, (60, 40, 30))
        c.d.rectangle([x + 2, b - 38, x + 22, b - 12], fill=(255, 224, 150))
        for i, col in enumerate((WATER, (226, 72, 60), BRASS)):
            c.box(x + 4 + i * 6, b - 20 - (i % 2) * 5, x + 8 + i * 6, b - 13, col)
        c.d.line([x + 2, b - 12, x + 22, b - 12], fill=(90, 58, 36))
    c.door(59, 20, 34, (60, 104, 72))
    for i in range(12):                                     # striped awning
        x = 11 + i * 8
        c.d.polygon([(x, b - 56), (x + 7, b - 56), (x + 7, b - 43), (x + 3, b - 40), (x, b - 43)],
                    fill=(206, 58, 54) if i % 2 == 0 else (240, 230, 210))
    c.d.rectangle([11, b - 57, 106, b - 56], fill=INK)
    c.d.line([11, b - 46, 106, b - 46], fill=(120, 60, 60))
    return c


def foundry():
    c = Canvas(128, 124, 3)
    b = c.base
    for x in (18, 36):                                      # smokestacks
        c.bricks(x, b - 112, x + 12, b - 58, (142, 72, 62))
        c.box(x - 2, b - 116, x + 14, b - 110, (80, 50, 54))
    c.bricks(8, b - 62, 120, b, (154, 88, 78))
    for i in range(3):                                      # sawtooth roof
        x = 56 + i * 21
        c.roof([(x, b - 61), (x, b - 82), (x + 21, b - 61)], (92, 96, 120), 4)
        c.d.line([x + 1, b - 78, x + 1, b - 63], fill=WATER_L)
    c.box(44, b - 52, 84, b - 26, (30, 30, 40))             # the screen
    c.d.rectangle([46, b - 50, 82, b - 28], fill=(26, 66, 44))
    for y in range(b - 50, b - 28, 2):
        c.d.line([46, y, 82, y], fill=(32, 82, 54))
    face = (120, 236, 130)
    c.d.rectangle([54, b - 45, 58, b - 42], fill=face)
    c.d.rectangle([69, b - 45, 73, b - 42], fill=face)
    c.d.arc([52, b - 48, 76, b - 31], 15, 165, fill=face, width=2)
    c.sign(64, b - 66, "MEME FOUNDRY")
    c.door(64, 22, 22, (88, 90, 104), True)
    for x in (16, 94):
        c.window(x, b - 44, 16, 14, (150, 240, 160), (70, 70, 84))
    c.metal(92, b - 16, 118, b, (104, 108, 126), 6)
    return c


def forge():
    c = Canvas(132, 122, 4)
    b, st = c.base, (92, 90, 104)
    c.bricks(96, b - 100, 114, b - 30, shade(st, 0.9))      # chimney
    c.box(93, b - 105, 117, b - 98, (58, 56, 68))
    c.bricks(10, b - 56, 122, b, st, 10, 6)
    c.roof([(4, b - 54), (24, b - 76), (108, b - 76), (128, b - 54)], (66, 58, 72))
    c.d.ellipse([34, b - 112, 74, b - 72], fill=INK)        # the black ball
    c.d.ellipse([36, b - 110, 72, b - 74], fill=(34, 32, 42))
    c.d.ellipse([41, b - 107, 58, b - 91], fill=(64, 62, 78))
    c.d.ellipse([42, b - 105, 47, b - 100], fill=(190, 190, 210))
    c.d.ellipse([48, b - 100, 62, b - 86], fill=(240, 236, 224))    # The Slayer's 8
    c.d.text((52, b - 99), "8", font=FONT, fill=INK)
    c.metal(38, b - 80, 70, b - 72, (122, 90, 50), 4)
    c.d.pieslice([40, b - 44, 92, b + 40], 180, 360, fill=INK)   # furnace mouth
    for r, col in ((23, (150, 44, 24)), (18, (232, 98, 34)), (12, (255, 176, 60)), (6, (255, 240, 170))):
        c.d.pieslice([66 - r, b - r - 10, 66 + r, b + r - 2], 180, 360, fill=col)
        c.d.rectangle([66 - r, b - 6, 66 + r, b - 1], fill=col)
    for x in range(48, 88, 6):
        c.d.line([x, b - 12, x, b - 1], fill=INK)
    c.sign(66, b - 58, "BLACK BALL FORGE")
    c.window(18, b - 36, 12, 14, (255, 150, 60), (60, 56, 66))
    c.window(102, b - 36, 12, 14, (255, 150, 60), (60, 56, 66))
    return c


def bolt(d, x, y, s, c):
    pts = [(5, 0), (1, 7), (4, 7), (2, 13), (9, 5), (5, 5), (8, 0)]
    d.polygon([(x + a * s, y + b_ * s) for a, b_ in pts], fill=c, outline=INK)


def grid():
    c = Canvas(126, 128, 5)
    b, con = c.base, (146, 152, 164)
    c.d.line([100, b - 118, 88, b - 50], fill=INK, width=3)  # pylon
    c.d.line([100, b - 118, 114, b - 50], fill=INK, width=3)
    for i in range(5):
        y = b - 62 - i * 12
        w = 12 - i * 2
        c.d.line([101 - w, y, 101 + w, y - 10], fill=(96, 100, 116))
        c.d.line([101 + w, y, 101 - w, y - 10], fill=(96, 100, 116))
    c.box(84, b - 106, 116, b - 103, (96, 100, 116))
    for x in (22, 44, 66):                                  # coils
        for i in range(5):
            c.box(x - 6, b - 70 - i * 5, x + 6, b - 66 - i * 5, (186, 96, 62) if i % 2 else (214, 130, 84))
        c.d.ellipse([x - 6, b - 102, x + 6, b - 90], fill=(190, 200, 220), outline=INK)
    c.d.line([28, b - 97, 33, b - 101, 36, b - 93, 40, b - 97], fill=WATER_L, width=1)
    c.d.line([50, b - 96, 54, b - 92, 57, b - 101, 62, b - 96], fill=WATER_L, width=1)
    c.bricks(8, b - 62, 118, b, con, 16, 10)
    c.box(4, b - 66, 122, b - 60, (92, 98, 114))
    c.sign(63, b - 56, "CRACKLEGRID", (24, 34, 66), WATER_L, WATER)
    c.d.ellipse([14, b - 42, 42, b - 12], fill=(28, 40, 78), outline=INK)
    bolt(c.d, 18, b - 40, 2, WATER)
    c.door(63, 20, 30, (74, 82, 104))
    c.box(84, b - 36, 112, b - 8, (70, 78, 96))
    for i in range(3):
        c.d.rectangle([88, b - 32 + i * 8, 100, b - 29 + i * 8], fill=(88, 214, 138) if i else BRASS)
        c.d.rectangle([104, b - 32 + i * 8, 107, b - 29 + i * 8], fill=WATER_L)
    return c


def gym():
    c = Canvas(130, 114, 6)
    b, blue, gold = c.base, (48, 82, 190), (226, 180, 66)
    c.metal(34, b - 92, 96, b - 87, (170, 174, 190), 62)    # rooftop dumbbell
    for x in (24, 32, 90, 98):
        h = 13 if x in (32, 90) else 9
        c.box(x, b - 89 - h, x + 7, b - 89 + h, (62, 62, 76))
        c.d.line([x + 2, b - 87 - h, x + 2, b - 92 + h], fill=(120, 122, 140))
    c.box(48, b - 86, 54, b - 74, (110, 110, 126))
    c.box(76, b - 86, 82, b - 74, (110, 110, 126))
    c.bricks(10, b - 66, 120, b, blue, 12, 6)
    c.box(4, b - 74, 126, b - 64, gold)
    c.d.line([5, b - 73, 125, b - 73], fill=(255, 226, 140))
    for x in (12, 40, 82, 110):                             # flexing columns
        c.metal(x, b - 63, x + 8, b, gold, 9)
        c.box(x - 2, b - 65, x + 10, b - 61, shade(gold, 1.15))
        c.box(x - 2, b - 4, x + 10, b, shade(gold, 1.15))
    c.sign(65, b - 60, "GLUTE FORCE", (24, 34, 90), (255, 226, 140), gold)
    c.door(65, 26, 36, (34, 48, 112), True)
    for x in (24, 94):
        c.window(x, b - 40, 12, 22, (170, 210, 255), (30, 44, 110))
    return c


def works():
    c = Canvas(136, 122, 7)
    b, yel = c.base, (228, 176, 48)
    c.box(104, b - 114, 110, b - 40, yel)                   # crane
    c.d.polygon([(38, b - 108), (112, b - 116), (112, b - 110)], fill=yel, outline=INK)
    for i in range(6):
        c.d.line([105, b - 106 + i * 10, 109, b - 98 + i * 10], fill=shade(yel, 0.6))
    c.d.line([44, b - 107, 44, b - 88], fill=INK)
    c.box(38, b - 88, 50, b - 78, (112, 108, 116))
    c.metal(10, b - 58, 122, b, (142, 128, 116), 6)
    c.roof([(4, b - 56), (12, b - 74), (120, b - 74), (128, b - 56)], (150, 92, 56), 4)
    c.box(20, b - 40, 74, b, (74, 72, 82))                  # shutter door
    for y in range(b - 36, b, 5):
        c.d.line([22, y, 72, y], fill=(110, 108, 120))
    for i in range(7):                                      # hazard stripes
        c.d.polygon([(20 + i * 8, b - 40), (24 + i * 8, b - 40), (28 + i * 8, b - 45), (24 + i * 8, b - 45)], fill=INK)
    for x in range(20, 75):
        for y in range(b - 45, b - 40):
            c.img.putpixel((x, y), (yel if (x + y) % 9 < 5 else INK) + (255,))
    c.d.polygon([(82, b - 1), (92, b - 1), (106, b - 1), (94, b - 28)], fill=(120, 116, 128), outline=INK)  # drill bit
    for i in range(4):
        c.d.line([91 - i * 2, b - 20 + i * 6, 98 + i * 2, b - 23 + i * 6], fill=(214, 214, 226))
    c.window(108, b - 38, 10, 14)
    c.sign(66, b - 60, "GROUNDBREAKERS", INK, yel, yel)
    return c


def farm():
    c = Canvas(168, 116, 8)
    b, red = c.base, (172, 58, 50)
    c.d.line([128, b - 70, 122, b - 10], fill=INK, width=3)  # water tower
    c.d.line([148, b - 70, 154, b - 10], fill=INK, width=3)
    c.d.line([124, b - 30, 152, b - 50], fill=(110, 80, 56), width=1)
    c.planks(122, b - 98, 154, b - 66, (142, 98, 62), 5)
    c.box(122, b - 90, 154, b - 87, (90, 92, 104))
    c.box(122, b - 76, 154, b - 73, (90, 92, 104))
    c.roof([(118, b - 97), (138, b - 110), (158, b - 97)], (108, 116, 136), 4)
    c.planks(10, b - 56, 84, b, red, 6)                     # barn
    c.roof([(4, b - 54), (16, b - 82), (47, b - 98), (78, b - 82), (90, b - 54)], (96, 74, 78))
    c.planks(32, b - 34, 62, b, shade(red, 0.8), 5)
    c.d.line([33, b - 33, 61, b - 1], fill=(240, 228, 206), width=2)
    c.d.line([61, b - 33, 33, b - 1], fill=(240, 228, 206), width=2)
    c.d.rectangle([32, b - 34, 62, b], outline=(240, 228, 206))
    c.ring(47, b - 74, 7, (74, 150, 80), 2)
    c.sign(47, b - 55, "HOSE FARMS")
    for row in range(3):                                    # crops
        y = b - 18 + row * 9
        c.d.rectangle([94, y, 164, y + 3], fill=(94, 60, 40))
        for x in range(96, 164, 6):
            c.d.line([x, y, x, y - 6], fill=(66, 150, 70))
            c.d.line([x - 2, y - 4, x, y - 2], fill=(120, 206, 96))
            c.d.line([x + 2, y - 5, x, y - 3], fill=(120, 206, 96))
            c.d.point((x, y - 7), fill=[(226, 72, 60), BRASS_L, WATER][row])
    return c


def house(seed, roof_c, wall_c, emblem):
    c = Canvas(82, 84, seed)
    b = c.base
    c.bricks(56, b - 74, 64, b - 40, (150, 96, 80))
    c.bricks(12, b - 40, 70, b, wall_c)
    c.roof([(6, b - 38), (24, b - 66), (58, b - 66), (76, b - 38)], roof_c)
    c.box(31, b - 60, 51, b - 40, shade(roof_c, 0.55), BRASS)   # emblem plaque
    emblem(c, 41, b - 50)
    c.door(41, 14, 26, shade(roof_c, 0.8))
    for x in (17, 55):
        c.window(x, b - 28, 10, 11)
    return c


def em_hose(c, x, y):
    c.ring(x, y, 5, (90, 170, 96), 2)


def em_flex(c, x, y):
    c.d.rectangle([x - 5, y - 1, x + 5, y + 1], fill=(200, 204, 220))
    for s in (-1, 1):
        c.d.rectangle([x + s * 6 - 1, y - 5, x + s * 6 + 1, y + 5], fill=BRASS_L)


def em_bolt(c, x, y):
    bolt(c.d, x - 5, y - 6, 1, WATER_L)


def em_boot(c, x, y):
    c.d.rectangle([x - 5, y - 6, x, y + 4], fill=(170, 116, 70))
    c.d.rectangle([x - 5, y + 1, x + 6, y + 4], fill=(170, 116, 70))
    c.d.line([x - 5, y + 6, x + 6, y + 6], fill=(230, 220, 200))


def em_smile(c, x, y):
    g = (120, 236, 130)
    c.d.rectangle([x - 4, y - 4, x - 3, y - 2], fill=g)
    c.d.rectangle([x + 3, y - 4, x + 4, y - 2], fill=g)
    c.d.arc([x - 6, y - 5, x + 6, y + 5], 15, 165, fill=g, width=2)


def em_coin(c, x, y):
    c.d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=BRASS, outline=INK)
    c.d.line([x - 2, y - 3, x - 2, y + 3], fill=BRASS_D)
    c.d.line([x + 2, y - 3, x + 2, y + 3], fill=BRASS_D)
    c.d.line([x - 2, y, x + 2, y], fill=BRASS_D)


def em_ball(c, x, y):
    c.d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(30, 28, 38), outline=(130, 130, 150))
    c.d.rectangle([x - 3, y - 4, x - 1, y - 2], fill=(210, 210, 230))


# --------------------------------------------------------------------------
# Moonlight and ruin filters
# --------------------------------------------------------------------------
def restored(c):
    """Cool the masonry and roofs, keeping the lit windows and signage warm."""
    out = c.img.copy()
    px = out.load()
    for y in range(c.h):
        for x in range(c.w):
            r, g, b, a = px[x, y]
            if not a or max(r, g, b) > 215:
                continue
            px[x, y] = (int(r * .59), int(g * .69), int(b * .78 + r * .15 + 10), a)
            if y and not px[x, y - 1][3]:
                px[x, y] = (148, 184, 218, a)
    return out


def ruin(c, seed, bite=0.42, vines=0.25):
    rng = random.Random(seed * 97 + 5)
    w, h = c.w, c.h
    src = c.img.copy()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    s, o = src.load(), out.load()
    tops = [next((y for y in range(h) if s[x, y][3]), h) for x in range(w)]
    # Jagged skyline: a coarse random walk decides how much of each column collapsed.
    cut, level = [], rng.uniform(0.1, 0.6)
    for x in range(w):
        if x % rng.choice([5, 7, 9]) == 0:
            level = min(1.0, max(0.0, level + rng.uniform(-0.55, 0.55)))
        cut.append(level)
    for x in range(w):
        height = c.base - tops[x]
        limit = tops[x] + int(height * bite * cut[x]) + rng.randint(0, 1)
        # Freestanding tall bits (spires, stacks, cranes) lose their tops.
        limit = max(limit, int(c.base - h * 0.74 + 9 * math.sin(x * 0.5)))
        for y in range(limit, h):
            r, g, b_, a = s[x, y]
            if not a:
                continue
            grey = (r * 3 + g * 5 + b_ * 2) // 10
            bright = max(r, g, b_) > 215          # lamps, glass and paint are long dead
            light = 34 if bright else grey
            o[x, y] = (int(light * .51), int(light * .60 + 4), int(light * .73 + 22), 255)
            if y == limit or (y > 0 and not s[x, y - 1][3]):
                o[x, y] = (143, 177, 206, 255)
            elif y == limit + 1:
                o[x, y] = (82, 99, 143, 255)
    # Let the old lettering catch the moon even when the windows are dark.
    for left, top, width in c.signs:
        for x in range(left, left + width):
            for y in range(top, top + 10):
                if o[x, y][3] and max(s[x, y][:3]) > 155:
                    o[x, y] = (145, 166, 193, 255)
    d = ImageDraw.Draw(out)
    solid = lambda x, y: 0 <= x < w and 0 <= y < h and o[x, y][3] > 0

    for _ in range(max(2, w // 34)):                       # holes blown in the walls
        cx, cy = rng.randint(w // 7, w * 6 // 7), rng.randint(int(h * 0.45), int(h * 0.8))
        r = rng.randint(5, 9)
        pts = [(cx + math.cos(a * 0.7) * r * rng.uniform(0.6, 1.2),
                cy + math.sin(a * 0.7) * r * rng.uniform(0.6, 1.1)) for a in range(9)]
        hole = Image.new("L", (w, h), 0)
        ImageDraw.Draw(hole).polygon(pts, fill=255)
        hp = hole.load()
        for y in range(h):
            for x in range(w):
                if hp[x, y] and solid(x, y):
                    edge = not (y + 1 < h and hp[x, y + 1])
                    o[x, y] = ((107, 132, 166) if edge else (10, 13, 33)) + (255,)
    for _ in range(w // 12):                               # cracks
        x, y = rng.randint(4, w - 5), rng.randint(h // 3, h - 12)
        for _ in range(rng.randint(8, 18)):
            if solid(x, y):
                o[x, y] = (14, 17, 37, 255)
            x += rng.choice([-1, 0, 1])
            y += rng.choice([0, 1, 1])
    for _ in range(max(2, w // 44)):                       # planks nailed across
        x, y = rng.randint(w // 6, w * 3 // 4), rng.randint(int(h * 0.6), h - 16)
        dy = rng.randint(-5, 5)
        if solid(x, y) and solid(min(w - 1, x + 18), y + dy):
            d.line([x, y, x + 18, y + dy], fill=INK, width=5)
            d.line([x + 1, y, x + 17, y + dy], fill=(140, 92, 81), width=3)
    for x in range(w):                                     # vines
        if rng.random() < vines and tops[x] < h:
            y = next((yy for yy in range(h) if solid(x, yy)), h)
            for i in range(rng.randint(4, int(10 + 60 * vines))):
                if solid(x, y + i):
                    o[x, y + i] = rng.choice([(40, 81, 93), (65, 118, 123), (33, 58, 72)]) + (255,)
    for _ in range(w // 5):                                # rubble along the foot
        x, r = rng.randint(5, w - 8), rng.randint(1, 4)
        y = c.base + rng.randint(-2, 3) - r
        t = rng.choice([(76, 89, 122), (53, 62, 89), (106, 124, 162)])
        d.ellipse([x - r, y - r // 2, x + r, y + r], fill=t, outline=INK)
    if vines > 0.4:                                        # waist-high weeds
        for _ in range(w):
            x, top = rng.randint(2, w - 3), rng.randint(5, 20)
            col = rng.choice([(36, 71, 84), (55, 101, 110), (26, 51, 73), (94, 128, 139)])
            d.line([x, h - 1, x + rng.randint(-2, 2), h - top], fill=col + (255,))
    return out


# --------------------------------------------------------------------------
# Portal, ground dressing, townsfolk
# --------------------------------------------------------------------------
def portal():
    frames, w, h = [], 72, 80
    for f in range(8):
        c = Canvas(w, h, 9)
        cx, cy, r = 36, 36, 26
        for y in range(h):
            for x in range(w):
                dx, dy = x - cx, y - cy
                dist = math.hypot(dx, dy)
                if dist < r:
                    a = math.atan2(dy, dx) + dist * 0.16 - f * math.tau / 24   # one arm of three per loop
                    v = math.sin(a * 3) * 0.5 + 0.5
                    v = v * 0.75 + (1 - dist / r) * 0.45
                    col = WATER_L if v > 0.92 else WATER if v > 0.6 else WATER_D if v > 0.28 else (22, 48, 112)
                    c.img.putpixel((x, y), col + (255,))
        for rr, col in ((r + 5, INK), (r + 4, BRASS_D), (r + 3, BRASS), (r + 1, BRASS_L), (r, INK)):
            c.d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=col, width=2 if col == BRASS else 1)
        for i in range(12):                                 # couplings on the hose ring
            a = i * math.tau / 12
            x, y = cx + math.cos(a) * (r + 2.5), cy + math.sin(a) * (r + 2.5)
            c.d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(40, 34, 44))
        for i, half in enumerate((24, 30, 35)):             # steps
            c.box(cx - half, 63 + i * 5, cx + half, 69 + i * 5, shade(STONE, 1.12 - i * 0.14))
        frames.append(c.img)
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        out.paste(fr, (i * w, 0))
    return out


def portal_awaken():
    """Dormant (frame 0: dead ring, dust on the steps) to fully open (last frame), one strip."""
    awake = portal().crop((0, 0, 72, 80))
    frames, cx, cy, r = 8, 36, 36, 26
    rng = random.Random(12)
    dust = [(x, 62 + i * 5 - rng.randint(0, 2), rng.choice([(98, 110, 140), (74, 86, 118), (132, 146, 176)]))
            for i, half in enumerate((24, 30, 35)) for x in range(cx - half + 1, cx + half) if rng.random() < 0.62]
    cracks = {(cx + int(math.cos(a) * rr), cy + int(math.sin(a) * rr))
              for a in (0.7, 2.3, 3.9, 5.2) for rr in (r + 1, r + 2, r + 3, r + 4)}
    out = Image.new("RGBA", (72 * frames, 80), (0, 0, 0, 0))
    for f in range(frames):
        t = f / (frames - 1)
        img = awake.copy()
        px = img.load()
        for y in range(80):
            for x in range(72):
                if not px[x, y][3]:
                    continue
                dist = math.hypot(x - cx, y - cy)
                if y < 63 and dist < r - 0.5:
                    edge = r * (t ** 0.8)
                    if f == 0 or dist > edge:            # an empty ring: a dark, dead pane
                        px[x, y] = shade((30, 26, 40), 0.75 + 0.5 * dist / r) + (255,)
                    elif dist > edge - 2.5:              # crackling rim of the opening
                        px[x, y] = rng.choice([WATER_L, WATER_L, WATER, (255, 255, 255)]) + (255,)
                elif y < 63:                             # the ring's brass wakes up from the bottom
                    if (cy + r + 5 - y) / (2.0 * r + 10) >= t:
                        g = sum(px[x, y][:3]) / 3
                        px[x, y] = shade((g * 0.86, g * 0.8, g * 0.72), 0.62) + (255,)
                        if (x, y) in cracks:
                            px[x, y] = INK + (255,)
        if f < 5:
            for x, y, col in dust:
                img.putpixel((x, y), col + (255,))
        out.paste(img, (f * 72, 0))
    return out


def quest_arrow():
    """Points down at whoever wants to talk."""
    img = Image.new("RGBA", (13, 13), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 1), (8, 1), (8, 5), (11, 5), (6, 10), (1, 5), (4, 5)], fill=BRASS)
    d.line([4, 1, 4, 5], fill=BRASS_L)
    d.line([4, 1, 8, 1], fill=BRASS_L)
    d.line([1, 5, 3, 5], fill=BRASS_L)
    d.line([8, 2, 8, 5], fill=BRASS_D)
    d.line([11, 5, 6, 10], fill=BRASS_D)
    return outlined(img)


def grass_patch():
    rng = random.Random(4)
    img = Image.new("RGBA", (96, 56), (0, 0, 0, 0))
    px = img.load()
    for y in range(56):
        for x in range(96):
            n = math.hypot((x - 48) / 47, (y - 28) / 27) + 0.09 * math.sin(x * 0.45) + 0.09 * math.sin(y * 0.6 + x * 0.2)
            if n < 0.86 or (n < 1.0 and rng.random() < 0.4):
                col = (29, 73, 79) if (x // 5 + y // 4) % 5 else (22, 58, 70)
                px[x, y] = shade(col, rng.choice([0.96, 1, 1, 1.05])) + (255,)
    for _ in range(46):
        x, y = rng.randint(12, 84), rng.randint(10, 46)
        if px[x, y][3]:
            px[x, y] = px[x, y - 1] = (70, 135, 128, 255)
            if rng.random() < 0.25:
                px[x, y - 2] = rng.choice([(255, 240, 200), (150, 210, 255), (255, 190, 90)]) + (255,)
    return img


def person(body, trim, legs, boots, hair, skin=(226, 164, 120), emblem=None, buzz=False, wide=1):
    """24x34 standing figure, facing the camera."""
    c = Canvas(28, 38, 0)
    d, cx = c.d, 14
    d.rectangle([cx - 6, 24, cx - 1, 33], fill=legs)
    d.rectangle([cx + 1, 24, cx + 6, 33], fill=legs)
    d.rectangle([cx - 7, 32, cx - 1, 35], fill=boots)
    d.rectangle([cx + 1, 32, cx + 7, 35], fill=boots)
    d.rounded_rectangle([cx - 7 - wide, 13, cx + 7 + wide, 25], 3, fill=body)
    for s in (-1, 1):
        x = cx + s * (8 + wide)
        d.rectangle([x - 2, 14, x + 1, 22], fill=shade(body, 0.82))
        d.rectangle([x - 2, 22, x + 1, 25], fill=trim if trim != body else skin)
    d.rectangle([cx - 6, 24, cx + 6, 25], fill=trim)
    d.rectangle([cx - 4, 4, cx + 4, 12], fill=skin)
    d.rectangle([cx - 3, 12, cx + 3, 13], fill=shade(skin, 0.8))
    d.rectangle([cx - 5, 2, cx + 5, 4 if buzz else 6], fill=hair)
    if not buzz:
        d.rectangle([cx - 3, 6, cx + 4, 7], fill=skin)
    d.point([(cx - 2, 8), (cx + 2, 8)], fill=INK)
    d.line([cx - 1, 11, cx + 1, 11], fill=shade(skin, 0.6))
    if emblem:
        emblem(c, cx, 18)
    return outlined(c.img)


def outlined(img):
    out = img.copy()
    p, o = img.load(), out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if not p[x, y][3] and any(0 <= x + a < w and 0 <= y + b < h and p[x + a, y + b][3]
                                      for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = INK + (255,)
    return out


def unknown():
    """Townsfolk without a canon look stay silhouettes until reference art exists."""
    img = person((1, 1, 1), (1, 1, 1), (1, 1, 1), (1, 1, 1), (1, 1, 1))
    px = img.load()
    for y in range(img.size[1]):
        for x in range(img.size[0]):
            if px[x, y][3]:
                lit = x > 0 and y > 0 and not px[x - 1, y - 1][3]
                px[x, y] = ((74, 70, 96) if lit else (24, 21, 34)) + (255,)
    return img


BUILDINGS = {
    "church": (church, 0.45, 0.22), "beggos": (shop, 0.45, 0.12), "meme_foundry": (foundry, 0.45, 0.2),
    "black_ball_forge": (forge, 0.4, 0.1), "cracklegrid": (grid, 0.45, 0.14), "glute_force": (gym, 0.45, 0.16),
    "groundbreakers": (works, 0.45, 0.12), "hose_farms": (farm, 0.4, 0.85),
}
HOUSES = {
    "jon_hose": ((52, 62, 84), (196, 176, 148), em_hose),
    "ass_man": ((44, 78, 190), (222, 196, 130), em_flex),
    "the_crackler": ((44, 44, 58), (150, 168, 196), em_bolt),
    "quakewalker": ((112, 76, 52), (158, 146, 132), em_boot),
    "the_memeweaver": ((94, 58, 136), (176, 164, 188), em_smile),
    "the_shopkeeper": ((150, 48, 46), (218, 196, 160), em_coin),
    "the_slayer": ((40, 38, 46), (126, 122, 130), em_ball),
}


def main():
    for i, (name, (fn, bite, vines)) in enumerate(BUILDINGS.items()):
        c = fn()
        save(restored(c), "buildings/%s.png" % name)
        save(ruin(c, i + 3, bite, vines), "buildings/%s_ruin.png" % name)
    for i, (name, (roof_c, wall_c, emblem)) in enumerate(HOUSES.items()):
        c = house(20 + i, roof_c, wall_c, emblem)
        save(restored(c), "buildings/house_%s.png" % name)
        save(ruin(c, 40 + i, 0.5, 0.2), "buildings/house_%s_ruin.png" % name)
    town_scenery.generate(save)
    save(portal(), "portal.png")
    save(portal_awaken(), "portal_awaken.png")
    save(quest_arrow(), "quest_arrow.png")
    save(grass_patch(), "grass_patch.png")
    gold, black = (226, 180, 66), (40, 38, 46)
    save(person((44, 80, 200), gold, (38, 68, 176), gold, (70, 46, 34), wide=2,
                emblem=lambda c, x, y: c.d.rectangle([x - 5, y - 2, x + 5, y + 1], fill=gold)), "npcs/ass_man.png")
    save(person(black, black, (44, 54, 84), (26, 24, 30), (52, 38, 32), buzz=True, wide=0,
                emblem=lambda c, x, y: bolt(c.d, x - 5, y - 6, 1, WATER)), "npcs/the_crackler.png")
    save(person((72, 70, 74), (92, 66, 46), (54, 50, 52), (96, 64, 40), (44, 34, 30), buzz=True, wide=2), "npcs/quakewalker.png")
    save(unknown(), "npcs/unknown.png")


if __name__ == "__main__":
    main()
