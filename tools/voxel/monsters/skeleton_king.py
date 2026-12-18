"""Tomb King (Desert boss, waves 30 and 80, docs/design-review/monster-variety/PLAN.md): the warrior king the Tomb
Guards (SkeletonWarriorTomb, lapis helmets and gold shields) rise to serve. Same skeleton, walk and sword chop as the
skeleton warrior (skeleton_warrior.py), with what makes him a king at 18 studs: a tall gold war crown with a rearing
gold cobra over a turquoise stone in place of the iron helmet, glowing turquoise eyes, gold pauldrons trimmed in
lapis, a crimson cape with a gold hem, a gold-belted kilt with a lapis front panel, a sickle sword with a gold
hilt in place of the straight sword, and a crimson round shield with a gold sun.

Neon (m.neon): EYE (eyes, the cobra's eye and the crown's stone)."""
import math

import kits
from monsters import skeleton_warrior as SW

kits.KITS.setdefault("skeleton_king", dict(kits.KITS["skeleton_warrior"], Height=kits.BOSS_HEIGHT, Glow="#3fe8d8"))

GOLD, GOLD_D, GOLD_L = "#f2b632", "#c88a1a", "#ffd86a"
LAPIS, LAPIS_D = "#2c4f9e", "#1e3a6e"
CAPE, CAPE_D = "#a8282e", "#7e1c22"
VELVET = "#8c1f2c"
BRONZE_D = "#9a5e26"                              # the sword's bar
BLADE, BLADE_D, EDGE = "#c3ccd8", "#939eb0", "#f4f7fb"   # its crescent blade, spine and edge
EYE = "#3fe8d8"                                   # Neon


def build():
    m = SW.build()
    m.name, m.boss, m.height = "SkeletonKing", True, kits.BOSS_HEIGHT
    m.notes = "Tomb King: gold war crown with a cobra, turquoise eyes, gold pauldrons, crimson cape, steel khopesh."
    # ---- the helmet, the straight sword and the wooden shield go (redrawn below) ----
    for k, (c, p) in list(m.v.items()):
        if p == "Head" and c in (SW.HELM, SW.HELM_D, SW.CREST):
            del m.v[k]
        elif p == "RightUpperArm" and c in (SW.BLADE, SW.GOLD, SW.GRIP):
            del m.v[k]
        elif p == "LeftUpperArm" and c in (SW.IRON, SW.WOOD, SW.WOOD_D, SW.BLADE):
            del m.v[k]
    # ---- eyes: the whole inner half of each socket glows ----
    for k, (c, p) in list(m.v.items()):
        if c == SW.GLINT:
            m.v[k] = (EYE, p)
    for s in (1, -1):
        m.face(2 * s, 25, 2 * s, 26, EYE)
        m.face(3 * s, 26, 3 * s, 26, EYE)
    # ---- the war crown: a gold band low on the brow, a velvet cap, spikes, a cobra over a turquoise stone ----
    m.box(-7, 27, -7, 7, 29, 6, GOLD, "Head")
    m.box(-7, 27, -7, 7, 27, 6, GOLD_D, "Head")                         # lower rim
    m.box(-5, 30, -5, 5, 30, 4, VELVET, "Head")                         # velvet cap inside the band
    m.box(-3, 31, -3, 3, 31, 2, VELVET, "Head")
    for x, h in ((-6, 3), (-3, 4), (3, 4), (6, 3)):                     # front spikes
        m.box(x, 30, -7, x, 29 + h, -7, GOLD, "Head")
        m.box(x, 30, -6, x, 28 + h, -6, GOLD_D, "Head")
    for s in (1, -1):                                                   # side and back spikes
        for z, h in ((-3, 3), (1, 3), (5, 2)):
            m.box(7 * s, 30, z, 7 * s, 29 + h, z, GOLD, "Head")
    for x in (-4, 0, 4):
        m.box(x, 30, 6, x, 31, 6, GOLD, "Head")
    m.box(0, 28, -8, 0, 28, -8, EYE, "Head")                            # turquoise stone in the band
    m.box(-1, 27, -8, 1, 27, -8, GOLD_L, "Head"); m.box(-1, 29, -8, 1, 29, -8, GOLD_L, "Head")
    m.box(0, 30, -8, 0, 31, -8, GOLD, "Head")                           # the rearing cobra: body
    m.box(-1, 32, -8, 1, 34, -8, GOLD, "Head")                          # hood
    m.box(0, 35, -9, 0, 35, -8, GOLD, "Head")                           # head bent forward
    m.box(0, 33, -9, 0, 33, -9, EYE, "Head")                            # stone on the hood
    # ---- gold pauldrons trimmed in lapis ----
    for s, part in ((1, "RightUpperArm"), (-1, "LeftUpperArm")):
        m.box(4 * s, 18, -2, 7 * s, 19, 1, GOLD, part)
        m.box(4 * s, 17, -2, 7 * s, 17, 1, LAPIS, part)
        m.box(5 * s, 20, -1, 6 * s, 20, 0, GOLD_D, part)
    # ---- gold-belted kilt with a lapis front panel ----
    m.box(-4, 11, -3, 4, 11, 2, GOLD, "LowerTorso")                     # belt
    m.box(-4, 8, -3, 4, 10, 2, GOLD_D, "LowerTorso")                    # kilt
    m.carve(-1, 8, -3, 1, 8, 2)
    m.box(-1, 6, -4, 1, 10, -4, LAPIS, "LowerTorso")                    # front panel
    m.box(-1, 6, -4, 1, 6, -4, GOLD, "LowerTorso")
    m.box(0, 8, -4, 0, 9, -4, GOLD_L, "LowerTorso")
    # ---- crimson cape from the shoulders, gold hem ----
    m.box(-5, 6, 3, 5, 19, 3, CAPE, "UpperTorso")
    m.box(-5, 19, 2, 5, 20, 3, GOLD, "UpperTorso")                      # gold clasp bar over the shoulders
    m.box(-5, 6, 3, 5, 6, 3, GOLD, "UpperTorso")                        # hem
    for x in (-3, 0, 3):
        m.box(x, 7, 4, x, 17, 4, CAPE_D, "UpperTorso")                  # folds
    m.carve(-5, 6, 3, -5, 7, 3); m.carve(5, 6, 3, 5, 8, 3); m.carve(-2, 6, 3, -2, 6, 3); m.carve(2, 6, 3, 2, 6, 3)
    # ---- sickle sword (khopesh) in the right fist: gold hilt, a bronze bar, then a steel crescent blade curving
    # out and over to a point hooking down (drawn in the x/y plane so it shows from the front); held upright like the
    # warrior's sword, so the chop brings it over and down in front ----
    R = "RightUpperArm"
    m.box(7, 9, -2, 8, 10, -1, GOLD_D, R)                               # grip below the fist
    m.box(7, 8, -2, 8, 8, -1, GOLD, R)                                  # pommel
    m.box(6, 13, -3, 9, 13, 0, GOLD, R)                                 # guard
    m.box(7, 14, -2, 8, 22, -1, BRONZE_D, R)                            # straight bar
    cx, cy, r_in, r_out = 11, 24.5, 1.7, 5.3
    for x in range(5, 18):
        for y in range(18, 31):
            dx, dy = x - cx, y - cy
            r, a = math.hypot(dx, dy), math.degrees(math.atan2(dy, dx))
            if r_in <= r <= r_out and (-75 <= a <= 180 or a <= -165):
                c = EDGE if r >= 4.4 and -75 <= a <= 120 else (BLADE_D if r < 2.7 else BLADE)
                m.box(x, y, -2, x, y, -1, c, R)
    # ---- crimson round shield with a gold sun on the left arm ----
    L = "LeftUpperArm"
    cx, cy = -8, 11
    SW.cross(m, cx, cy, -3, 5, 2, GOLD_D, L)
    m.box(cx - 4, cy - 4, -3, cx + 4, cy + 4, -3, GOLD_D, L)
    SW.cross(m, cx, cy, -4, 4, 2, CAPE, L)
    SW.cross(m, cx, cy, -5, 2, 1, GOLD, L)                              # the sun disc
    for dx, dy in ((0, 4), (0, -4), (4, 0), (-4, 0), (3, 3), (-3, 3), (3, -3), (-3, -3)):
        m.box(cx + dx, cy + dy, -5, cx + dx, cy + dy, -5, GOLD, L)      # its rays
    m.box(cx, cy, -6, cx, cy, -6, EYE, L)
    m.neon = {EYE}
    m._greedy_cache = None
    return m
