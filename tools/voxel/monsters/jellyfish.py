import math
from vox import Monster
from monsters._group_S import stack, front

PINK, PINK_M, PINK_L, PINK_T = "#f4a6c6", "#f8b2cf", "#fbc2da", "#ffd0e2"   # bell, lighter towards the glossy top
SKIRT = "#e0679a"
TENT, TENT_D = "#d95f93", "#a3588a"
SPOT = "#7eeefa"
EYE, SHINE, MOUTH = "#211a2a", "#fff4ec", "#5e2236"

B = 13  # bell rim (bottom of the dome)
FRILL = (8.0, 0.8, 8)  # skirt radius, lobe depth, lobes


def build():
    m = Monster("Jellyfish", rig="Float", height=4.0,
                notes="Neon: cyan spots (#7eeefa). Front tentacles = legs (gentle swing), the rest = Tail (sway).")
    # ---- bell (UpperTorso): tall round dome, glossy top ----
    stack(m, [(B, B + 2, 7.5), (B + 3, B + 4, 6.81), (B + 5, B + 6, 5.69), (B + 7, B + 7, 4.3), (B + 8, B + 8, 2.71)],
          lambda y: PINK if y < B + 5 else PINK_M if y < B + 7 else PINK_L if y == B + 7 else PINK_T, "UpperTorso")
    # ---- frilly skirt (LowerTorso): a scalloped ring (8 lobes) flaring out past the bell rim ----
    for y in (B - 2, B - 1):
        for x in range(-10, 11):
            for z in range(-10, 11):
                if math.hypot(x, z) <= FRILL[0] + FRILL[1] * math.cos(FRILL[2] * math.atan2(z, x)):
                    m._set(x, y, z, SKIRT, "LowerTorso")
    m.pivot("LowerTorso", 0.5, B - 1, 0.5)
    m.pivot("UpperTorso", 0.5, B, 0.5)
    # ---- spots: flush cyan patches on the dome ----
    for (x, z, w, d) in ((-3, -3, 2, 2), (3, -1, 2, 3), (-1, 2, 2, 1), (-6, 2, 1, 2)):
        for xx in range(x, x + w):
            for zz in range(z, z + d):
                y = max(k[1] for k in m.v if k[0] == xx and k[2] == zz)
                m.v[(xx, y, zz)] = (SPOT, "UpperTorso")
    # ---- face: the bell's front is flattened by one voxel so the eyes and mouth sit flush ----
    m.carve(-2, B, -7, 2, B + 2, -7)
    made = {}
    for (x, y) in [(x, y) for x in (2, 3, -3, -2) for y in range(B + 1, B + 5)] + [(-1, B), (0, B), (1, B)]:
        made[(x, y)] = front(m, x, y)
    for s in (1, -1):
        for x in ((2, 3) if s > 0 else (-3, -2)):
            for y in range(B + 1, B + 5):
                m._set(x, y, made[(x, y)], EYE, "UpperTorso")
        xo = 3 if s > 0 else -3
        m._set(xo, B + 4, made[(xo, B + 4)], SHINE, "UpperTorso")
    for x in (-1, 0, 1):
        m._set(x, B, made[(x, B)], MOUTH, "UpperTorso")

    # ---- tentacles: 2x2, zig-zag segments ----
    def tent(part, x, z, segs, d, cols):
        y = B - 2
        for i, h in enumerate(segs):
            xx = x + (d if i % 2 else 0)
            m.box(xx, y - h, z, xx + 1, y - 1, z + 1, cols[min(i, len(cols) - 1)], part)
            y -= h
    tent("RightUpperLeg", 2, -5, (4, 3, 3), 1, (TENT, TENT, TENT_D))
    tent("LeftUpperLeg", -3, -5, (4, 3, 3), -1, (TENT, TENT, TENT_D))
    tent("Tail", 0, -3, (3, 4, 2), -1, (TENT, TENT_D))
    tent("Tail", 5, -1, (5, 3), 1, (TENT_D,))
    tent("Tail", -6, -1, (4, 4), -1, (TENT_D,))
    tent("Tail", 2, 3, (5, 2), 1, (TENT_D,))
    tent("Tail", -4, 3, (3, 4), -1, (TENT_D,))
    m.pivot("RightUpperLeg", 3, B - 2, -4)
    m.pivot("LeftUpperLeg", -2, B - 2, -4)
    m.pivot("Tail", 0.5, B - 2, 0.5)
    m.neon = {SPOT}
    m.extra = {"Swing": 0.22}
    return m
