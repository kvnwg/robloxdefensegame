"""Great Mimic (Desert boss, wave 20, docs/design-review/monster-variety/PLAN.md): the treasure chest of a sun-temple
vault that woke up hungry. Same chest, lid and chomp as the mimic (mimic.py), with what makes it a boss at 17 studs:
red lacquer with thick gold corner caps, bands and rims (the Tomb Mimics it leads are sandstone and lapis), a gold
crown with a turquoise sun-stone along the lid's top edge, two glowing gold eyes under the crown, a dark maw with
long ivory fangs, gems set in the gold band across the front, gold lion-paw feet, and a spill of gold coins over the
front rim. Its Scarab Wasps (teal and gold) are drawn in the turquoise and gold of its stones.

Neon (m.neon): EYE (eyes), SUN (the crown's sun-stone and the front gems)."""
import kits
from monsters import mimic as MI

kits.KITS.setdefault("mimic_great", dict(kits.KITS["mimic"], Height=kits.BOSS_HEIGHT, Glow="#ffcf4a"))

LACQ, LACQ_D = "#a8282e", "#7e1c22"            # red lacquer, its shade (plank lines, the lid's back)
GOLD, GOLD_D, GOLD_L = "#f2b632", "#c88a1a", "#ffd86a"
MAW, MAW_D = "#3a0e1e", "#24081a"              # a dark maw, so the red chest doesn't swallow it
TOOTH, TOOTH_D = "#f6ead0", "#d8c8a4"
EYE = "#ffd24a"                                # Neon
SUN = "#3fe8d8"                                # Neon: turquoise stones
LAPIS = "#2c4f9e"
LIFT = 2                                       # the chest stands on paws this many voxels tall


def recolor(m, mapping):
    for k, (c, p) in list(m.v.items()):
        if c in mapping:
            m.v[k] = (mapping[c], p)


def build():
    m = MI.build()
    m.name, m.boss, m.height = "MimicGreat", True, kits.BOSS_HEIGHT
    m.notes = "Great Mimic: red lacquer treasure chest, gold caps and bands, gold crown with a sun-stone, glowing eyes."
    # ---- the old latch and the two little lower teeth go (redrawn below) ----
    for k in [k for k, (c, p) in m.v.items() if p == "Head" and c in (MI.GOLD, MI.GOLD_D)]:
        del m.v[k]
    m.carve(-5, 8, -6, -5, 8, -6); m.carve(4, 8, -6, 4, 8, -6)
    recolor(m, {MI.WOOD: LACQ, MI.WOOD_D: LACQ_D, MI.METAL: GOLD, MI.METAL_D: GOLD_D,
                MI.MAW: MAW, MI.MAW_D: MAW_D, MI.TOOTH: TOOTH})
    # ---- lift the whole chest onto paws (pivots move with it) ----
    L = LIFT
    m.v = {(x, y + L, z): cp for (x, y, z), cp in m.v.items()}
    m.pivots = {p: (x, y + L, z) for p, (x, y, z) in m.pivots.items()}
    # gold lion-paw feet under the four corners, three toes spread out at the front of each
    for sx in (1, -1):
        for sz in (1, -1):
            m.box(6 * sx, 0, 5 * sz, 7 * sx, L - 1, 6 * sz, GOLD_D, "UpperTorso")
            m.box(5 * sx, 0, 7 * sz, 7 * sx, 0, 7 * sz, GOLD, "UpperTorso")
    # ---- thick gold corner caps on the four vertical edges and a gold band with gems across the front ----
    for sx in (1, -1):
        for sz in (1, -1):
            m.box(7 * sx, L, 6 * sz, 7 * sx, L + 7, 6 * sz, GOLD_L if sz < 0 else GOLD, "UpperTorso")
            m.box(6 * sx, L, 6 * sz, 6 * sx, L + 1, 6 * sz, GOLD, "UpperTorso")
            m.box(7 * sx, L, 5 * sz, 7 * sx, L + 1, 5 * sz, GOLD, "UpperTorso")
    m.paint(-6, L + 3, -6, 6, L + 3, -6, GOLD)
    m.paint(-7, L + 3, -5, -7, L + 3, 5, GOLD); m.paint(7, L + 3, -5, 7, L + 3, 5, GOLD)
    for x, c in ((-5, SUN), (5, SUN), (3, LAPIS), (-6, LAPIS), (6, LAPIS)):
        m.box(x, L + 3, -7, x, L + 3, -7, c, "UpperTorso")
    # ---- long ivory fangs at the lid's corners and a row of lower teeth on the front rim ----
    for s in (1, -1):
        m.box(6 * s, L + 10, 3, 6 * s, L + 15, 3, TOOTH, "Head")
        m.box(6 * s, L + 9, 3, 6 * s, L + 9, 3, TOOTH_D, "Head")
        for x in (2, 5):
            m.box(x * s, L + 8, -6, x * s, L + 9, -6, TOOTH, "UpperTorso")
    # ---- glowing eyes in the dark of the lid, under its teeth ----
    for s in (1, -1):
        m.box(2 * s, L + 10, 3, 3 * s, L + 10, 3, EYE, "Head")
        m.box(3 * s, L + 11, 3, 4 * s, L + 11, 3, EYE, "Head")                        # slanted: an angry glare
    # ---- the crown along the lid's top edge: a gold band, points, a turquoise sun-stone in front ----
    yb = L + 16
    m.box(-7, yb, 5, 7, yb, 9, GOLD, "Head")
    m.box(-7, yb + 1, 5, 7, yb + 1, 5, GOLD, "Head")
    for x, h in ((-7, 2), (-4, 3), (0, 4), (4, 3), (7, 2)):
        m.box(x, yb + 1, 5, x, yb + h, 5, GOLD, "Head")
        m.box(x, yb + 1, 6, x, yb + h - 1, 6, GOLD_D, "Head")
    m.box(-1, yb + 1, 4, 1, yb + 3, 4, GOLD, "Head")
    m.box(0, yb + 2, 3, 0, yb + 2, 3, SUN, "Head")
    # ---- gold coins spilling over the front rim, down the front and into a pile at its foot ----
    for x, y in ((2, L + 7), (3, L + 7), (4, L + 7), (3, L + 6), (4, L + 5), (5, L + 4)):
        m.box(x, y, -7, x, y, -7, GOLD, "UpperTorso")
    m.box(1, 0, -9, 5, 0, -7, GOLD_D, "UpperTorso")
    m.box(2, 1, -8, 4, 1, -7, GOLD, "UpperTorso")
    m.box(3, 2, -7, 4, 2, -7, GOLD_L, "UpperTorso")
    # ---- a gold sun medallion with a turquoise stone on each side ----
    for s in (1, -1):
        m.box(8 * s, L + 4, -2, 8 * s, L + 6, 2, GOLD, "UpperTorso")
        m.box(8 * s, L + 5, -3, 8 * s, L + 5, 3, GOLD_D, "UpperTorso")
        m.box(8 * s, L + 3, 0, 8 * s, L + 7, 0, GOLD_D, "UpperTorso")
        m.box(9 * s, L + 5, 0, 9 * s, L + 5, 0, SUN, "UpperTorso")
    m.neon = {EYE, SUN}
    m._greedy_cache = None
    return m
