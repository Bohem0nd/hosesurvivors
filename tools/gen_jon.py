#!/usr/bin/env python3
"""Draws Jon Hose's sprite sheet: idle + walk cycle for every hose aim angle.

Sheet layout (assets/sprites/characters/jon_hose.png), 48x48 px frames:
  columns  0-3 idle, 4-11 walk
  rows     hose aim from straight up (row 0) to straight down (last row);
           the middle row is level. The game mirrors the sheet to aim left.

Legs and arms are posed with two-bone IK and rasterised straight at game
resolution (hard edges, fixed colour ramps), so nothing is ever rotated or
scaled as an image.

Also writes jon_hose_unarmed.png: one row of the same 12 frames, before he is given
the hose (no nozzle, no water tank, arms swinging). Run with:  python3 tools/gen_jon.py
"""
import math
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites", "characters")

SIZE = 48
CX = 24.0
GROUND = 42.0        # y of the ground line; boots end just above it
AIM_ROWS = 17        # -90..+90 degrees in 11.25 degree steps
IDLE, WALK = 4, 8

# Nozzle geometry. Keep in sync with resources/characters/jon_hose.tres
# (aim_pivot, aim_pivot_steep, muzzle_length), which places the water jet.
GRIP_LEVEL = (23.0, 28.0)    # rear end of the nozzle when aiming level
GRIP_STEEP = (34.0, 22.5)    # ... and when aiming straight up or down
NOZZLE_LEN = 18.0

OUTLINE = (14, 11, 16)
# Ramps run dark -> light. Colours are sampled from the reference painting.
SKIN = [(122, 56, 38), (178, 92, 58), (222, 138, 88), (244, 176, 122)]
TEE = [(18, 18, 24), (32, 32, 40), (47, 47, 58), (68, 69, 84)]
JEANS = [(18, 25, 38), (30, 43, 61), (43, 60, 83), (62, 83, 110)]
JEANS_FAR = [(14, 19, 29), (22, 31, 45), (30, 43, 60), (39, 54, 75)]
BOOT = [(16, 14, 18), (32, 29, 34), (54, 50, 56), (92, 88, 94)]
STEEL = [(52, 66, 84), (92, 112, 134), (142, 164, 184), (204, 220, 230)]
BRASS = [(104, 66, 24), (166, 112, 36), (214, 168, 64), (255, 226, 130)]
RUBBER = [(20, 20, 25), (38, 38, 46), (62, 63, 74), (98, 100, 114)]
LIGHT = (-0.55, -0.83)


class Canvas:
    def __init__(self):
        self.px = {}

    def part(self, pixels, edge=OUTLINE):
        """Composite a part, separated from what is behind it by a 1px edge."""
        for (x, y) in pixels:
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n not in pixels and n in self.px:
                    self.px[n] = edge
        self.px.update(pixels)

    def image(self):
        img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        for (x, y) in list(self.px):
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n not in self.px and 0 <= n[0] < SIZE and 0 <= n[1] < SIZE:
                    img.putpixel(n, OUTLINE + (255,))
        for (x, y), c in self.px.items():
            if 0 <= x < SIZE and 0 <= y < SIZE:
                img.putpixel((x, y), c + (255,))
        return img


def tone(ramp, light):
    return ramp[3 if light > 0.62 else 2 if light > -0.05 else 1 if light > -0.7 else 0]


def limb(points, radii, ramp):
    """Tapered capsule chain, shaded as a round form lit from the top left."""
    out = {}
    for y in range(SIZE):
        for x in range(SIZE):
            p = (x + 0.5, y + 0.5)
            best = None
            for (a, b), (ra, rb) in zip(zip(points, points[1:]), zip(radii, radii[1:])):
                dx, dy = b[0] - a[0], b[1] - a[1]
                t = ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / max(dx * dx + dy * dy, 1e-6)
                t = min(1.0, max(0.0, t))
                r = ra + (rb - ra) * t
                nx, ny = p[0] - a[0] - dx * t, p[1] - a[1] - dy * t
                d = math.hypot(nx, ny) / r
                if d <= 1.0 and (best is None or d < best[0]):
                    best = (d, (nx * LIGHT[0] + ny * LIGHT[1]) / r)
            if best:
                out[(x, y)] = tone(ramp, best[1])
    return out


def ascii_part(rows, pal, x0, y0):
    return {(x0 + x, y0 + y): pal[c] for y, row in enumerate(rows)
            for x, c in enumerate(row) if c not in ". "}


def two_bone(a, b, l1, l2, side):
    """Middle joint of a two-bone chain from a to b, bending towards `side`."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = max(0.01, math.hypot(dx, dy))
    dc = min(d, l1 + l2 - 0.01)
    along = (l1 * l1 - l2 * l2 + dc * dc) / (2 * dc)
    h = math.sqrt(max(0.0, l1 * l1 - along * along)) * side
    return a[0] + dx / d * along - dy / d * h, a[1] + dy / d * along + dx / d * h


# --- legs -----------------------------------------------------------------
# One stride of one leg: ankle x from the hip, ankle height, foot pitch
# (+1 toe up, 0 flat, -1 / -2 heel up).
STRIDE = [
    (7.0, 0.0, 1),     # contact: heel strikes
    (4.0, 0.0, 0),     # down: takes the weight
    (0.5, 0.0, 0),     # passing, planted
    (-3.5, 0.0, 0),    # push
    (-7.0, 1.0, -1),   # toe off
    (-5.5, 3.0, -2),   # knee drives forward
    (0.0, 3.2, -1),    # passing, lifted
    (5.0, 1.8, 1),     # reach
]
WALK_BOB = [0, 1, 0, -1]      # contact, down, passing, up


def boot(c, ankle, pitch, ramp):
    x, y = round(ankle[0]), round(ankle[1])
    shapes = {
        0: ["1222...", "122232.", "1112232", "0000000"],
        1: ["1222.2.", "1222232", "111222.", "0000..."],
        -1: ["1222...", "122232.", "0112232", "..00000"],
        -2: ["12222.", "112232", "011222", ".01122", "...010"],
    }
    pal = {str(i): ramp[i] for i in range(4)}
    c.part(ascii_part(shapes[pitch], pal, x - 3, y))


def leg(c, hip, ankle, pitch, ramp, boot_ramp):
    knee = two_bone(hip, ankle, 6.9, 6.9, -1)
    cuff = (ankle[0], ankle[1] - 0.8)
    c.part(limb([hip, knee, cuff], [3.4, 2.7, 2.0], ramp), ramp[0])
    boot(c, ankle, pitch, boot_ramp)


# --- upper body -------------------------------------------------------------
HEAD = [
    "...hHHHHHh..",
    "..hHHGHHGHHh",
    ".hhHHHHHHHHh",
    ".hhhH333Hhh.",
    ".hhh3333332.",
    ".hhKK333KK2.",
    ".12hWKK2KW2.",
    ".1222331322.",
    "..122322122.",
    "..122000012.",
    "...1222221..",
    "....11111...",
]
HEAD_PAL = {"h": (34, 23, 22), "H": (58, 38, 30), "G": (88, 60, 44), "K": (24, 16, 20),
            "W": (250, 240, 226), **{str(i): SKIN[i] for i in range(4)}}

TORSO = [
    ".....1111.......",
    "...2221122222...",
    ".2333sS2223sS32.",
    "22333sS2233sS322",
    "22333sS2223sS221",
    "12233sS2122sS221",
    ".1222sS1112sS11.",
    ".1122sS2212sS21.",
    "..112sS2212sS1..",
    "..011211211100..",
    "...011111110....",
    "...bbbbYYbbb....",
    "...jjjjjjjjj....",
]
TORSO_PAL = {"s": (84, 54, 34), "S": (134, 90, 52), "b": (48, 32, 26), "Y": BRASS[2],
             "j": JEANS[1], **{str(i): TEE[i] for i in range(4)}}

TANK = [
    "...yYy...",
    "..12332..",
    ".1233321.",
    "yYZZYYyyx",
    "012332110",
    "01wWc2110",
    "01wWc2110",
    "01wBc2110",
    "01wBc2110",
    "01wBc2110",
    "012332110",
    "yYZZYYyyx",
    ".0122110.",
    "..01110..",
]
TANK_PAL = {"x": BRASS[0], "y": BRASS[1], "Y": BRASS[2], "Z": BRASS[3], "w": (30, 44, 66),
            "W": (200, 234, 255), "B": (84, 172, 255), "c": (40, 96, 168),
            **{str(i): STEEL[i] for i in range(4)}}


def nozzle(c, grip, ang):
    """Brass-ringed black nozzle, evaluated per pixel in its own (u, v) axes."""
    ca, sa = math.cos(ang), math.sin(ang)
    out = {}
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x + 0.5 - grip[0], y + 0.5 - grip[1]
            u, v = dx * ca + dy * sa, -dx * sa + dy * ca
            if not 0.0 <= u <= NOZZLE_LEN:
                continue
            r = 1.9
            ramp = RUBBER
            if u < 1.5 or 5 <= u < 7 or 8 <= u < 9 or 12 <= u < 14:
                r, ramp = 2.6, BRASS
            elif u >= 14:
                r = 2.2 + (u - 14) * 0.26
            if abs(v) > r:
                continue
            nx, ny = -sa * v / r, ca * v / r
            col = tone(ramp, (nx * LIGHT[0] + ny * LIGHT[1]) * 1.15)
            if u > NOZZLE_LEN - 1.1:
                col = RUBBER[3] if abs(v) > r - 1.2 else RUBBER[0]
            out[(x, y)] = col
    c.part(out)


def hose_curve(a, b, c1, c2, n=14):
    pts = []
    for i in range(n + 1):
        t = i / n
        k = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
        pts.append(tuple(sum(w * p[j] for w, p in zip(k, (a, c1, c2, b))) for j in (0, 1)))
    return pts


def draw(ang, legs, bob, tank_bob):
    """legs: ((near ankle dx, lift, pitch), (far ...)); bob: upper body offset."""
    c = Canvas()
    near, far = legs
    hip_y = GROUND - 17.0 + bob
    ankle_y = GROUND - 4.0
    steep = abs(math.sin(ang))
    grip = tuple(l + (s - l) * steep for l, s in zip(GRIP_LEVEL, GRIP_STEEP))
    grip = (grip[0], grip[1] + bob)
    d = (math.cos(ang), math.sin(ang))
    at = lambda u: (grip[0] + d[0] * u, grip[1] + d[1] * u)

    c.part(ascii_part(TANK, TANK_PAL, 7, 13 + tank_bob))
    leg(c, (CX + 1.5, hip_y), (CX + 2.0 + far[0], ankle_y - far[1]), far[2], JEANS_FAR, BOOT)
    leg(c, (CX - 1.5, hip_y), (CX - 1.0 + near[0], ankle_y - near[1]), near[2], JEANS, BOOT)
    c.part(ascii_part(TORSO, TORSO_PAL, 16, 14 + bob))
    c.part(ascii_part(HEAD, HEAD_PAL, 19, 4 + bob))

    # far arm: the hand cups the barrel from below, so the nozzle covers it
    under = lambda u, v: (at(u)[0] - d[1] * v, at(u)[1] + d[0] * v)
    sh, hand = (30.0, 18.5 + bob), under(10.5, 1.6)
    el = two_bone(sh, hand, 6.8, 6.8, -1 if ang > -0.1 else 1)
    c.part(limb([sh, el, hand], [2.7, 2.4, 1.8], SKIN), SKIN[0])
    c.part(limb([sh, tuple(s + (e - s) * 0.25 for s, e in zip(sh, el))], [3.0, 2.8], TEE), TEE[0])

    # short hose: out of the tank's base, round the hip, into the nozzle
    start = (12.5, 27.0 + tank_bob)
    c.part(limb(hose_curve(start, at(0.5), (13.0, 35.0 + tank_bob),
                           (grip[0] - d[0] * 6 - 2, grip[1] - d[1] * 5 + 5)), [1.35] * 15, RUBBER))
    nozzle(c, grip, ang)
    c.part(limb([under(10.0, 2.2), under(11.2, 2.2)], [1.3, 1.3], SKIN), SKIN[0])

    # near arm holds the grip
    sh, hand = (18.0, 19.0 + bob), at(3.0)
    el = two_bone(sh, hand, 7.6, 7.6, 1)
    c.part(limb([sh, el, hand], [3.2, 3.1, 1.9], SKIN), SKIN[0])
    c.part(limb([sh, tuple(s + (e - s) * 0.28 for s, e in zip(sh, el))], [3.5, 3.5], TEE), TEE[0])
    c.part(limb([hand, at(3.6)], [1.9, 1.9], SKIN), SKIN[0])
    return c.image()


# Hand x from the shoulder for the arm on the same side as each STRIDE entry's leg:
# arms swing against the legs.
SWING = [-5.5, -4.0, -0.5, 3.5, 6.0, 4.5, 0.5, -3.5]


# No tank, so no straps either: plain cloth instead.
TORSO_BARE_PAL = {**TORSO_PAL, "s": TEE[1], "S": TEE[2]}


def draw_unarmed(legs, bob, swing):
    """swing: (near hand dx, far hand dx) from the shoulder."""
    c = Canvas()
    near, far = legs
    hip_y = GROUND - 17.0 + bob
    ankle_y = GROUND - 4.0

    def arm(sh, dx, r):
        hand = (sh[0] + dx, sh[1] + 13.2 - abs(dx) * 0.35)
        el = two_bone(sh, hand, 7.0, 7.0, 1)     # elbows bend backwards
        c.part(limb([sh, el, hand], [r, r - 0.4, 1.9], SKIN), SKIN[0])
        c.part(limb([sh, tuple(s + (e - s) * 0.4 for s, e in zip(sh, el))], [r + 0.3, r + 0.2], TEE), TEE[0])
        c.part(limb([hand, (hand[0] + 0.3, hand[1] + 0.8)], [2.0, 1.9], SKIN), SKIN[0])

    arm((30.0, 18.5 + bob), swing[1], 2.9)
    leg(c, (CX + 1.5, hip_y), (CX + 2.0 + far[0], ankle_y - far[1]), far[2], JEANS_FAR, BOOT)
    leg(c, (CX - 1.5, hip_y), (CX - 1.0 + near[0], ankle_y - near[1]), near[2], JEANS, BOOT)
    c.part(ascii_part(TORSO, TORSO_BARE_PAL, 16, 14 + bob))
    c.part(ascii_part(HEAD, HEAD_PAL, 19, 4 + bob))
    arm((18.0, 19.0 + bob), swing[0], 3.2)
    return c.image()


def build_unarmed():
    stand = ((-4.0, 0, 0), (4.0, 0, 0))
    out = [draw_unarmed(stand, b, (-1.5, 2.0)) for b in (0, 0, 1, 1)]
    for k in range(WALK):
        far = (k + 4) % 8
        out.append(draw_unarmed((STRIDE[k], STRIDE[far]), WALK_BOB[k % 4], (SWING[k], SWING[far])))
    img = Image.new("RGBA", (SIZE * len(out), SIZE), (0, 0, 0, 0))
    for col, f in enumerate(out):
        img.paste(f, (col * SIZE, 0))
    return img


def silhouette():
    """Generic hero outline for locked roster slots: no hose, arms at the sides."""
    c = Canvas()
    for s in (-1, 1):
        leg(c, (CX + 1.5 * s, GROUND - 17.0), (CX + 4.0 * s, GROUND - 4.0), 0, JEANS, BOOT)
    c.part(ascii_part(TORSO, TORSO_PAL, 16, 14))
    c.part(ascii_part(HEAD, HEAD_PAL, 19, 4))
    for s in (-1, 1):
        c.part(limb([(CX + 7.0 * s, 18.5), (CX + 9.5 * s, 24.0), (CX + 9.0 * s, 29.5)], [3.4, 2.8, 2.1], TEE))
    img = c.image()
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste((14, 12, 20, 255), mask=img.getchannel("A"))
    return out


def frames(ang):
    stand = ((-4.0, 0, 0), (4.0, 0, 0))
    out = [draw(ang, stand, b, t) for b, t in ((0, 0), (0, 0), (1, 0), (1, 1))]
    for k in range(WALK):
        out.append(draw(ang, (STRIDE[k], STRIDE[(k + 4) % 8]), WALK_BOB[k % 4], WALK_BOB[(k - 1) % 4]))
    return out


def build():
    cols = IDLE + WALK
    img = Image.new("RGBA", (SIZE * cols, SIZE * AIM_ROWS), (0, 0, 0, 0))
    for row in range(AIM_ROWS):
        ang = math.radians(-90 + 180 * row / (AIM_ROWS - 1))
        for col, f in enumerate(frames(ang)):
            img.paste(f, (col * SIZE, row * SIZE))
    return img


def main():
    img = build()
    img.save(os.path.join(OUT, "jon_hose.png"), optimize=True)
    build_unarmed().save(os.path.join(OUT, "jon_hose_unarmed.png"), optimize=True)
    silhouette().save(os.path.join(OUT, "locked_silhouette.png"), optimize=True)
    print("wrote characters/jon_hose.png", img.size)


if __name__ == "__main__":
    main()
