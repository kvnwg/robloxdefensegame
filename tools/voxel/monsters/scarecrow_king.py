"""Scarecrow King (Grasslands boss, wave 80; docs/design-review/monster-variety/PLAN.md): the scarecrow (scarecrow.py)
crowned lord of the fields. Same pole, cross-beam arms and hop, with what makes him the king at boss size: a gold
crown with a red velvet cap and a red stone in place of the old hat, stitched eyes that glow like a lantern, a royal
blue shirt with a gold patch and a red sash, a red cape with a gold trim and a straw collar behind his shoulders, a gold-tined
pitchfork sceptre upright in his right hand, and his crow still on his left arm. (The Haunted Forest's Blackwood
Scarecrow is the purple-and-green witch-hat one.)
"""
import kits
from vox import Monster
from monsters import scarecrow as S

kits.KITS.setdefault("scarecrow_king", dict(kits.KITS["scarecrow"], Height=kits.BOSS_HEIGHT, Glow="#ffa02a"))

SHIRT, SHIRT_D, PATCH = "#3554a8", "#2a4388", "#e8b234"
GOLD, GOLD_D, VELVET = "#f2b632", "#c88a1a", "#b8322e"
GLOW, GEM = "#ffa02a", "#ff3b3b"                    # Neon
CAPE, CAPE_D = "#b02e2a", "#84211f"
WOOD, WOOD_D = S.WOOD, S.WOOD_D


def build():
    m = S.build()
    m.name, m.boss, m.height = "ScarecrowKing", True, kits.BOSS_HEIGHT
    m.notes = "Scarecrow King: gold crown, lantern eyes, blue shirt, red cape, gold pitchfork sceptre, crow."
    # ---- the hat goes; royal colours ----
    for k, (c, p) in list(m.v.items()):
        if c in (S.HAT, S.HAT_D, S.BAND):
            del m.v[k]
        elif c == S.SHIRT:
            m.v[k] = (SHIRT, p)
        elif c == S.SHIRT_D:
            m.v[k] = (SHIRT_D, p)
        elif c == S.PATCH:
            m.v[k] = (PATCH, p)
        elif c == S.STITCH and p == "Head" and k[1] >= 21:
            m.v[k] = (GLOW, p)                                  # the stitched eyes glow like a lantern
    # ---- gold crown on the sack head: a band with a red velvet cap inside, seven points, a red stone ----
    m.box(-5, 26, -5, 5, 26, 4, GOLD_D, "Head")
    m.box(-5, 27, -5, 5, 27, 4, GOLD, "Head")
    m.carve(-4, 27, -4, 4, 27, 3)
    m.box(-4, 27, -4, 4, 28, 3, VELVET, "Head")
    m.box(-2, 29, -2, 2, 29, 1, VELVET, "Head")
    for (x, z, h) in ((-5, -5, 2), (5, -5, 2), (-5, 4, 2), (5, 4, 2), (0, -5, 4), (0, 4, 3), (-5, 0, 3), (5, 0, 3),
                      (-3, -5, 1), (3, -5, 1)):
        m.box(x, 28, z, x, 27 + h, z, GOLD, "Head")
    m.box(0, 30, -1, 0, 30, 0, GOLD, "Head")                      # a little orb on the velvet
    m.box(0, 31, -1, 0, 31, 0, GOLD_D, "Head")
    m.box(0, 27, -6, 0, 27, -6, GEM, "Head")
    # ---- red royal sash from the right shoulder to the left hip, gold-edged ----
    for (x0, x1, y) in ((2, 4, 16), (0, 2, 15), (-1, 1, 14), (-2, 0, 13), (-3, -1, 12), (-4, -2, 11)):
        m.face(x0, y, x1, y, CAPE)
    m.face(-4, 10, -3, 10, GOLD)
    # ---- red cape hanging from behind the shoulders to below the waist, gold trim, a straw collar ----
    m.box(-5, 9, 3, 5, 16, 3, CAPE, "UpperTorso")
    m.box(-4, 8, 3, 4, 8, 3, CAPE, "UpperTorso")
    for x in (-5, 5):
        m.box(x, 9, 3, x, 16, 3, GOLD, "UpperTorso")
    m.box(-3, 9, 4, -3, 15, 4, CAPE_D, "UpperTorso")                # folds
    m.box(2, 9, 4, 2, 15, 4, CAPE_D, "UpperTorso")
    m.box(-5, 17, 2, 5, 17, 4, S.STRAW, "UpperTorso")             # straw collar
    m.box(-4, 18, 3, 4, 18, 3, S.STRAW_D, "UpperTorso")
    for x in (-4, -1, 2):                                          # ragged hem
        m.box(x, 7, 3, x + 1, 7, 3, CAPE_D, "UpperTorso")
    # ---- pitchfork sceptre held upright in the right fist (+X): wooden shaft, gold crossbar and three gold tines ----
    m.box(14, 4, -3, 14, 26, -3, WOOD, "RightUpperArm")
    m.box(13, 14, -3, 15, 15, -3, S.STRAW, "RightUpperArm")       # straw fist round the shaft
    m.box(12, 27, -3, 16, 27, -3, GOLD_D, "RightUpperArm")
    for x in (12, 14, 16):
        m.box(x, 28, -3, x, 31 if x == 14 else 30, -3, GOLD, "RightUpperArm")
    m.box(14, 3, -3, 14, 3, -3, WOOD_D, "RightUpperArm")
    m.neon = {GLOW, GEM}
    m._greedy_cache = None
    return m
