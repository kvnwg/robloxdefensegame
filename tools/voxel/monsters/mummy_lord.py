"""Mummy Lord (Desert boss, wave 90, docs/design-review/monster-variety/PLAN.md): the oldest king of the deep tombs,
who raises the Tomb Behemoths (MummyTomb, grey wrappings). Same body, shuffle and grasping arm as the mummy (mummy.py),
with what makes him a god-king at 25 studs: dark resin-stained wrappings, a gold death mask with kohl-lined eyes that
burn, a tall white crown flanked by gold-and-lapis plumes with a gold sun disc on its tip, a winged turquoise scarab on
his chest, a gold belt and gold arm bands, and a dark lapis cloak on gold clasps. The Pharaoh Lich (lich_pharaoh.py)
wears the striped headdress and holds the crook; the Tomb King (skeleton_king.py) wears the spiked war crown.

Neon (m.neon): EYE (eyes), SUN (the scarab's body and the disc's stone)."""
import kits
from monsters import mummy as MU
from monsters._group_C import octo

kits.KITS.setdefault("mummy_lord", dict(kits.KITS["mummy"], Height=kits.BOSS_HEIGHT, Glow="#ff8a2a"))

WRAPS = {MU.WRAP_A: "#9a7854", MU.WRAP_B: "#7e5e40", MU.WRAP_C: "#b8956a"}   # resin-stained wrappings
GOLD, GOLD_D, GOLD_L = "#f2b632", "#c88a1a", "#ffd86a"
LAPIS, LAPIS_D = "#2c4f9e", "#1e3a6e"
IVORY, IVORY_D = "#f2ead6", "#d6c8a8"         # the white crown
CLOAK, CLOAK_D = "#22407e", "#182e5c"         # dark lapis cloak and its folds
EYE = "#ff8a2a"                               # Neon
SUN = "#3fe8d8"                               # Neon


def build(wraps=WRAPS):
    m = MU.build()
    m.name, m.boss, m.height = "MummyLord", True, kits.BOSS_HEIGHT
    m.notes = "Mummy Lord: dark wrappings, gold death mask, white crown with plumes and a sun disc, winged scarab."
    # ---- the top tuft and the old amulet go; recolour the wrappings ----
    for k, (c, p) in list(m.v.items()):
        if p == "Head" and k[1] >= 20:
            del m.v[k]
        elif c in (MU.GOLD, MU.GEM):
            m.v[k] = (wraps[MU.WRAP_A], p)
        elif c in wraps:
            m.v[k] = (wraps[c], p)
        elif c == MU.BAND:
            m.v[k] = (GOLD_D, p)                      # the blindfold band becomes the mask's gold strap
    # ---- gold death mask over the face: kohl-lined burning eyes, brows, nose and mouth ----
    m.face(-3, 13, 3, 18, GOLD)
    m.face(-2, 12, 2, 12, GOLD)                       # the chin narrows
    m.face(-3, 18, 3, 18, GOLD_D)                     # brow edge under the crown
    for s in (1, -1):
        m.face(1 * s, 15, 2 * s, 15, EYE)
        m.face(3 * s, 15, 3 * s, 15, LAPIS)           # kohl line running out
        m.face(1 * s, 16, 3 * s, 16, LAPIS)           # brows
        m.face(3 * s, 14, 3 * s, 14, LAPIS)
    m.box(0, 14, -5, 0, 14, -5, GOLD_D, "Head")       # nose
    m.face(-1, 13, 1, 13, GOLD_D)                     # mouth
    # ---- the crown: a tall white crown, gold-and-lapis plumes either side, a sun disc on its tip ----
    octo(m, 20, 21, 3, 1, IVORY_D, "Head")
    octo(m, 22, 24, 2, 1, IVORY, "Head")
    octo(m, 25, 26, 2, 2, IVORY, "Head")
    m.box(-1, 27, -1, 1, 28, 1, IVORY, "Head")         # the bulb at the top
    m.box(0, 29, 0, 0, 29, 0, GOLD_D, "Head")          # gold sun disc on the tip, a stone in it
    m.box(-1, 29, -1, 1, 31, -1, GOLD, "Head")
    m.box(0, 30, -2, 0, 30, -2, SUN, "Head")
    for s in (1, -1):
        for y in range(21, 30):                       # plumes, leaning out a little at the top
            x = 3 * s if y < 26 else 4 * s
            m.box(x, y, -1, x, y, 1, GOLD if (y // 2) % 2 == 0 else LAPIS, "Head")
        m.box(4 * s, 30, 0, 4 * s, 30, 1, GOLD, "Head")
    m.box(-4, 19, -5, 4, 19, -5, GOLD, "Head")         # gold band where the crown meets the mask
    # ---- a winged scarab on the chest, gold belt, gold arm bands ----
    m.face(-1, 7, 1, 9, SUN)
    m.face(0, 9, 0, 9, GOLD)
    m.face(-3, 8, -2, 9, GOLD); m.face(2, 8, 3, 9, GOLD)
    m.face(-3, 7, -3, 7, GOLD_D); m.face(3, 7, 3, 7, GOLD_D)
    m.face(0, 10, 0, 10, GOLD_L)
    m.box(-3, 5, -2, 3, 5, 2, GOLD, "LowerTorso")
    for k, (c, p) in list(m.v.items()):
        if p.endswith("UpperArm") and k[1] == 9 and abs(k[0]) >= 4:
            m.v[k] = (GOLD, p)
    # ---- a dark lapis cloak hanging from gold clasps at the shoulders, gold hem ----
    m.box(-6, 1, 3, 6, 10, 3, CLOAK, "UpperTorso")
    m.box(-6, 1, 3, 6, 1, 3, GOLD, "UpperTorso")
    for x in (-4, 0, 4):
        m.box(x, 2, 4, x, 9, 4, CLOAK_D, "UpperTorso")
    m.carve(-6, 1, 3, -6, 2, 3); m.carve(6, 1, 3, 6, 3, 3); m.carve(-2, 1, 3, -2, 1, 3)
    for s in (1, -1):
        m.box(4 * s, 10, 2, 5 * s, 11, 3, GOLD, "UpperTorso")
    m.neon = {EYE, SUN}
    m._greedy_cache = None
    return m
