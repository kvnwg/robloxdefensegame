"""Pharaoh Lich (Desert boss, wave 70, docs/design-review/monster-variety/PLAN.md): a dead pharaoh who rules the deep
tombs by sorcery, healing his Tomb Behemoths. Same robe, skull, float and staff pose as the lich (lich.py), with what
makes him a pharaoh at 23 studs: a teal robe trimmed in gold, a striped gold-and-lapis nemes headdress (its flaps
flaring beside the skull and falling over the chest) with a gold cobra at the brow in place of the crown, a broad
collar of gold, turquoise, lapis and carnelian bands, a braided gold beard, gold pauldrons, a striped crook with a
glowing turquoise stone in place of the staff, and a flail in the other hand over glowing healing magic.
The Tomb King (skeleton_king.py) is the armoured warrior; this is the robed sorcerer.

Neon (m.neon): GLOW (eyes, the crook's stone, the healing magic)."""
import kits
from monsters import lich as LI

kits.KITS.setdefault("lich_pharaoh", dict(kits.KITS["lich"], Height=kits.BOSS_HEIGHT, Glow="#3fe8d8"))

TEAL, TEAL_D, TEAL_L = "#2f8a88", "#1f6664", "#44aaa6"
GOLD, GOLD_D = "#f2b632", "#c88a1a"
LAPIS, LAPIS_D = "#2c4f9e", "#1e3a6e"
TURQ_S = "#35b8aa"                     # turquoise beads (not glowing)
CARNELIAN = "#c84a2a"
RUBY = "#ff3b4e"
GLOW = "#3fe8d8"                       # Neon


def stripe(y):
    return GOLD if y % 2 == 0 else LAPIS


def build():
    m = LI.build()
    m.name, m.boss, m.height = "LichPharaoh", True, kits.BOSS_HEIGHT
    m.notes = "Pharaoh Lich: teal robe, striped nemes with a cobra, broad collar, gold beard, crook and flail."
    # ---- the crown goes (the nemes replaces it); the staff's orb goes (the crook's hook replaces it) ----
    for k, (c, p) in list(m.v.items()):
        if p == "Head" and k[1] >= 34:
            del m.v[k]
        elif c == LI.GLOW and k[1] >= 34:
            del m.v[k]
    cmap = {LI.ROBE: TEAL, LI.ROBE_D: TEAL_D, LI.ROBE_L: TEAL_L, LI.METAL: GOLD, LI.GLOW: GLOW}
    for k, (c, p) in list(m.v.items()):
        if c in cmap:
            m.v[k] = (cmap[c], p)
        if c == LI.ROBE_D and p == "UpperTorso" and k[2] == 3 and k[1] >= 24:
            m.v[k] = (stripe(k[1]), p)                               # the high collar becomes the nemes' back
    # gold pauldrons with a lapis band
    for k, (c, p) in list(m.v.items()):
        if c == GOLD and p.endswith("UpperArm") and k[1] == 25:
            m.v[k] = (LAPIS, p)
    # ---- the nemes: a striped cap over the skull, a gold brow band, flaps flaring beside the face and falling over
    # the chest, a gold cobra at the brow ----
    for x in range(-4, 5):
        m.box(x, 34, -4, x, 34, 3, GOLD if x % 2 == 0 else LAPIS, "Head")
    for x in range(-3, 4):
        m.box(x, 35, -3, x, 35, 2, GOLD if x % 2 == 0 else LAPIS, "Head")
    m.box(-4, 33, -5, 4, 34, -5, GOLD, "Head")                       # brow band
    m.box(-4, 32, -5, -4, 32, -5, GOLD_D, "Head"); m.box(4, 32, -5, 4, 32, -5, GOLD_D, "Head")
    for s in (1, -1):
        for y in range(26, 34):                                      # side flaps, flaring outward going down
            w = 4 if y >= 31 else 5
            m.box(4 * s, y, -4, w * s, y, 2, stripe(y), "Head")
        for y in range(19, 26):                                      # lappets falling over the chest
            m.box(4 * s, y, -4, 5 * s, y, -4, stripe(y), "UpperTorso")
        m.box(4 * s, 18, -4, 5 * s, 18, -4, GOLD_D, "UpperTorso")
    m.box(0, 35, -6, 0, 36, -6, GOLD, "Head")                        # cobra: body rising from the band
    m.box(-1, 37, -6, 1, 38, -6, GOLD, "Head")                       # hood
    m.box(0, 39, -7, 0, 39, -6, GOLD, "Head")                        # head
    m.box(0, 37, -7, 0, 37, -7, RUBY, "Head")
    # ---- broad collar on the chest: bands of gold, turquoise, lapis, gold, carnelian; a braided gold beard ----
    for y, w, c in ((25, 3, GOLD), (24, 3, TURQ_S), (23, 3, LAPIS), (22, 3, GOLD), (21, 2, CARNELIAN), (20, 2, GOLD)):
        m.face(-w, y, w, y, c)
    for y in range(22, 26):
        m.box(0, y, -5, 0, y, -5, GOLD if y % 2 == 0 else LAPIS_D, "Head")
    m.box(0, 21, -6, 0, 21, -6, GOLD, "Head")
    # ---- the open ribcage under the collar is robed over, with a gold-and-turquoise pectoral ----
    m.face(-1, 15, 1, 19, TEAL_D)
    m.face(-2, 18, 2, 18, GOLD)
    m.face(-1, 17, 1, 17, TURQ_S)
    m.face(0, 16, 0, 16, GOLD)
    # ---- the crook: the staff striped gold and lapis, its hook curling forward with a glowing stone ----
    for k, (c, p) in list(m.v.items()):
        if c in (LI.WOOD, LI.WOOD_D) and p == "RightUpperArm":
            m.v[k] = (GOLD if (k[1] // 4) % 2 == 0 else LAPIS, p)
    sx = max(x for (x, y, z), (c, p) in m.v.items() if p == "RightUpperArm" and y == 20)
    for y, z in ((34, -3), (35, -3), (36, -3), (37, -4), (38, -5), (38, -6), (37, -7), (36, -7)):
        m.box(sx, y, z, sx, y, z, GOLD if y < 37 or z == -7 else LAPIS, "RightUpperArm")
    m.box(sx, 35, -5, sx, 36, -5, GLOW, "RightUpperArm")
    # ---- the flail in the left hand, rising over the healing magic: a gold handle and three beaded strands ----
    lx = min(x for (x, y, z), (c, p) in m.v.items() if p == "LeftUpperArm" and y == 20) + 1
    m.box(lx, 12, -4, lx, 18, -4, GOLD, "LeftUpperArm")
    m.box(lx, 19, -4, lx, 19, -4, LAPIS, "LeftUpperArm")
    for dx, c in ((-1, LAPIS), (0, TURQ_S), (1, LAPIS)):
        m.box(lx + dx, 15, -5, lx + dx, 18, -5, c, "LeftUpperArm")
        m.box(lx + dx, 14, -5, lx + dx, 14, -5, GOLD, "LeftUpperArm")
    m.neon = {GLOW}
    m._greedy_cache = None
    return m
