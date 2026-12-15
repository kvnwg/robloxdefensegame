import math
from vox import Monster
from monsters._group_S import stack, chain

# sheet palette (base colours; the renderer shades the sides darker)
MANTLE, MANTLE_T, MANTLE_TT = "#7c5478", "#8e5f86", "#a46c90"     # mantle, lighter towards the crown
SPOT = "#a3698f"
BAND, NECK = "#2a1a2c", "#86587a"
TENT, TENT_D = "#6a486c", "#5a3c5c"
PINK = "#e8a8c6"
RING, IRIS, PUPIL, GLINT = "#b8862c", "#f2c040", "#211c2c", "#fff4dc"

MY = 26              # mantle rows are relative to this row (y = row + MY); row -3 is the dark band
MANTLE_ROWS = [(-3, -3, 10.75), (-2, 7, 11.75), (8, 12, 10.75), (13, 15, 9.75), (16, 17, 8.75), (18, 19, 7.75),
               (20, 20, 6.75), (21, 21, 5.75), (22, 22, 4.75), (23, 23, 3.5)]
MN = 2.4             # superellipse exponent: a little flatter than a circle (cheaper outlines, still round)
SPOTS = []


def pink_under(m, vox, ymax=1):
    """Pink suckers: tentacle voxels low on the ground with nothing under them."""
    for k in vox:
        if k[1] <= ymax and (k[0], k[1] - 1, k[2]) not in m.v:
            m.v[k] = (PINK, m.v[k][1])


def mantle_col(y):
    o = y - MY
    return BAND if o == -3 else MANTLE if o < 13 else MANTLE_T if o < 18 else MANTLE_TT


# tentacles: (part, control points (voxel centres), widths, heights or None)
ARCH_R = ([(6, 8, 0), (9, 5, 0), (13, 3, 0), (16, 3, 0), (19, 5, 0), (21, 10, 0), (21.5, 18, 0), (21, 27, 0),
           (20, 34, 0), (18, 39, 0), (15.5, 41, 0), (14.5, 38.5, 0), (14.5, 34, 0)],
          [7, 7, 7, 7, 7, 7, 5, 5, 5, 5, 3, 3, 3])
ARCH_L = ([(-6, 8, 1), (-9, 5, 1), (-13, 3, 1), (-16, 3, 1), (-18.5, 5, 1), (-20, 10, 1), (-20.5, 18, 1),
           (-20, 26, 1), (-18.5, 32, 1), (-16, 35, 1), (-14, 34, 1), (-14, 30.5, 1)],
          [7, 7, 7, 7, 7, 7, 5, 5, 5, 3, 3, 3])
LEG_R = ([(3, 7, -5), (6, 5, -9), (8, 3, -12), (8, 3, -16), (8, 4, -19.5), (8, 7, -22), (8, 11, -22), (8, 13, -19.5),
          (8, 12, -17)],
         [7, 7, 7, 5, 5, 5, 5, 3, 3])
LEG_L = ([(-3, 7, -5), (-5, 5, -9), (-6, 3, -12), (-6, 3, -15), (-7, 4, -18.5), (-9.5, 6, -20), (-12, 9, -19.5),
          (-13, 11, -17), (-12.5, 10, -14.5)],
         [7, 7, 7, 5, 5, 5, 5, 3, 3])
TAIL_R = ([(3, 7, 5), (6, 5, 9), (8, 3, 12), (8, 3, 15), (8, 4, 18.5), (8, 7, 21), (8, 10.5, 20.5), (8, 11, 18)],
          [7, 7, 7, 5, 5, 5, 3, 3])
TAIL_L = ([(-3, 7, 5), (-6, 5, 8), (-9, 3, 11), (-10, 3, 14), (-10, 4, 17.5), (-10, 7, 20), (-10, 10.5, 19.5),
           (-10, 11, 17)],
          [7, 7, 7, 5, 5, 5, 3, 3])


def build():
    m = Monster("Kraken", rig="Float", height=14, boss=True,
                notes="Boss. Head = mantle (nods), UpperTorso = neck + gold eyes, arms = the two arches beside the "
                      "mantle (rock, slam forward on a hit), legs = front ground tentacles, Tail = back ones. "
                      "Neon: iris gold (#f2c040).")
    # ---- hub (LowerTorso): the core the tentacles grow from ----
    stack(m, [(5, 11, 6.75)], TENT_D, "LowerTorso", n=4.0)
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    # ---- neck (UpperTorso) under the mantle ----
    stack(m, [(12, 22, 9.25)], NECK, "UpperTorso", n=4.0)
    m.pivot("UpperTorso", 0.5, 12, 0.5)
    # ---- mantle (Head): dark band, tall egg, lighter crown, pale spots ----
    stack(m, [(a + MY, b + MY, r) for (a, b, r) in MANTLE_ROWS], mantle_col, "Head", n=MN)
    for (sx, sy, sz, sr) in SPOTS:
        for k, (c, p) in list(m.v.items()):
            if p == "Head" and c == MANTLE and math.dist(k, (sx, sy, sz)) <= sr:
                m.v[k] = (SPOT, p)
    m.pivot("Head", 0.5, MY - 3, 0.5)
    # ---- eyes: octagonal gold rings, bulging bright iris, black slit, glint ----
    E = 13   # eye bottom row
    for y in range(E, E + 9):
        a, b = {0: (3, 8), 1: (2, 9), 7: (2, 9), 8: (3, 8)}.get(y - E, (1, 10))
        m.box(a, y, -11, b, y, -5, RING, "UpperTorso")
    for y in range(E + 1, E + 8):
        a, b = (3, 8) if y in (E + 1, E + 7) else (2, 9)
        m.box(a, y, -12, b, y, -12, IRIS, "UpperTorso")
    m.box(3, E + 3, -12, 8, E + 4, -12, PUPIL, "UpperTorso")
    m._set(7, E + 6, -12, GLINT, "UpperTorso")
    m.mirror_x()
    # ---- tentacles: drawn one by one (not mirrored) so each side curls its own way ----
    tents = []
    for part, (pts, ws) in (("RightUpperArm", ARCH_R), ("LeftUpperArm", ARCH_L), ("RightUpperLeg", LEG_R),
                            ("LeftUpperLeg", LEG_L), ("Tail", TAIL_R), ("Tail", TAIL_L)):
        tents.append(chain(m, pts, ws, TENT, part))
    m.pivot("RightUpperArm", 6.5, 8, 0.5)
    m.pivot("LeftUpperArm", -5.5, 8, 1.5)
    m.pivot("RightUpperLeg", 3.5, 7, -4.5)
    m.pivot("LeftUpperLeg", -2.5, 7, -4.5)
    m.pivot("Tail", 0.5, 7, 5.5)
    for vox in tents:
        pink_under(m, vox)
    m.neon = {IRIS}
    return m
