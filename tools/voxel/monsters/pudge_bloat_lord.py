"""Bloat Lord (Swamp boss, wave 20, Size 3.2; splits into 4 Bloaters): the Bloater's swollen body (pudge_bloater.py)
made a swamp king, so its split reads: a gold crown set with glowing toxic gems instead of the gas vent, two dark
horns sweeping up beside the crown, glowing lime eyes, a royal plum cape down its back held by a gold clasp, a gold
fork for a sceptre in its right hand, and bigger boils. Boss height with a toxic glow. (A verdigris copper crown read
as leaves on the old yellow body, a pineapple; curled bone ram horns read as ear muffs.)
"""
import kits
from monsters import pudge_bloater as B
from vox import Monster

kits.KITS.setdefault("pudge_bloat_lord", dict(kits.BOSS_BIPED, Height=kits.BOSS_HEIGHT, Glow="#b8ff4a",
                                              Joints=kits.merge(kits.arms(kits.WEAPON, 1.2),
                                                                {"Root": dict(Roll=0.12)})))

GOLD, GOLD_D = "#e0b03a", "#b0802a"                       # gold crown, clasp and sceptre
HORN, HORN_D = "#4a3e34", "#2a221c"                       # dark horns, darker tips
CAPE, CAPE_D = "#5a2e5e", "#3e1e44"                       # royal plum cape
EYE_GLOW = "#c8ff4a"                                      # Neon (the pustules' lime)
SHAFT = "#4a3420"


def build():
    m = Monster("PudgeBloatLord", rig="Walk", height=kits.BOSS_HEIGHT, boss=True,
                notes="Bloat Lord: the Bloater with a gold crown, dark horns, glowing eyes, a plum cape and a sceptre.")
    B.body(m, vent=False)
    # ---- glowing eyes ----
    for s in (1, -1):
        m.face(2 * s, 12, 3 * s, 13, EYE_GLOW)
    # ---- bigger boils: each pustule grows a second glowing voxel ----
    for (x, y, z, ax) in B.PUSTULES:
        part = "Head" if y >= 12 else "UpperTorso"
        if ax == "z":
            m.box(x, y + 1, z, x + 1, y + 1, z, B.PUS, part)
        else:
            m.box(x, y + 1, z, x, y + 1, z + 1, B.PUS, part)
    # ---- two dark horns from the sides of the head, sweeping out and up beside the crown ----
    for s in (1, -1):
        m.box(6 * s, 15, -2, 8 * s, 17, 1, HORN, "Head")
        m.box(9 * s, 16, -2, 10 * s, 18, 0, HORN, "Head")
        m.box(10 * s, 19, -1, 11 * s, 21, 0, HORN, "Head")
        m.box(11 * s, 22, -1, 11 * s, 24, -1, HORN_D, "Head")
    # ---- a gold crown on top, points set with glowing toxic gems ----
    m.box(-4, 18, -4, 4, 19, 4, GOLD_D, "Head")
    m.box(-4, 19, -4, 4, 19, 4, GOLD, "Head")
    m.carve(-3, 19, -3, 3, 19, 3)
    for (x0, x1, z0, z1, h) in ((-1, 1, -4, -4, 4), (3, 4, -4, -4, 3), (-4, -3, -4, -4, 3), (4, 4, -1, 0, 3),
                                (-4, -4, -1, 0, 3), (3, 4, 4, 4, 2), (-4, -3, 4, 4, 2), (-1, 1, 4, 4, 3)):
        m.box(x0, 20, z0, x1, 19 + h, z1, GOLD, "Head")
    m.box(0, 20, -5, 0, 21, -5, EYE_GLOW, "Head")                    # the front gem
    for x in (-3, 3):
        m.box(x, 20, -5, x, 20, -5, EYE_GLOW, "Head")
    # ---- a royal plum cape hanging from the back of the head down to the ground ----
    for x in range(-7, 8):
        for y in range(2, 16):
            z = 9 if y <= 10 else 8 if y == 11 else 7
            if abs(x) == 7 and y > 13:
                continue
            m.v[(x, y, z)] = (CAPE_D if (x + 7) % 4 == 0 else CAPE, "UpperTorso" if y <= 11 else "Head")
    m.box(-3, 15, 7, 3, 16, 7, GOLD, "Head")                         # the clasp's chain behind the head
    # ---- a gold fork for a sceptre in the right hand ----
    m.box(12, 0, -3, 12, 22, -3, SHAFT, "RightUpperArm")
    m.box(9, 6, -4, 12, 8, -2, B.SKIN_D, "RightUpperArm")            # the hand round the shaft
    m.box(10, 23, -3, 14, 23, -3, GOLD, "RightUpperArm")
    for x in (10, 12, 14):
        m.box(x, 24, -3, x, 26, -3, GOLD, "RightUpperArm")
    m.box(12, 23, -4, 12, 23, -4, EYE_GLOW, "RightUpperArm")
    m.neon = {B.PUS, EYE_GLOW}
    return m
