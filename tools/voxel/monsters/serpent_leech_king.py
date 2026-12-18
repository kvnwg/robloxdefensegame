"""Leech King (Swamp boss, wave 40, Size 3.4; burrows and calls Mire Leeches): the serpent (serpent.py) in the Mire
Leech's mauve (SerpentLeech in variants.py), grown into their king. The snake's head is gone: the neck ends in a
leech's round sucking mouth, a pink lip round a dark maw ringed with pale teeth, under a crown of gold set with glowing
lime gems; rows of small glowing eye spots on the sides of the head, a gold collar round the neck, and glowing lime
spots all over the coils (the Mire Leech has lime brows). Same coil and slither, at boss height with a lime glow.
"""
import kits
from monsters import serpent as S

kits.KITS.setdefault("serpent_leech_king", dict(kits.KITS["serpent"], Height=kits.BOSS_HEIGHT, Glow="#b8ff4a"))

# the Mire Leech's colours (variants.py SerpentLeech)
LEECH = {S.GREEN: "#a0508a", S.GREEN_D: "#833f6c", S.GREEN_L: "#b963a4", S.TOP: "#7b3b63", S.BELLY: "#f2a8c4"}
BODY, BODY_D, BODY_L = "#a0508a", "#833f6c", "#b963a4"
LIP, LIP_D, MAW, TOOTH = "#f2a8c4", "#d0789a", "#2a0e1e", "#f6ecd2"
LIME = "#b8f05a"                                   # spots, eye spots, gems (Neon)
GOLD, GOLD_D = "#e0b03a", "#b0802a"
H = S.H


def build():
    m = S.build()
    m.name, m.height, m.boss = "SerpentLeechKing", kits.BOSS_HEIGHT, True
    m.notes = "Leech King: the Mire Leech's coil with a sucking maw, a gold crown and glowing lime spots."
    for k in [k for k, (c, p) in m.v.items() if p == "Head"]:
        del m.v[k]
    m.v = {k: (LEECH.get(c, c), p) for k, (c, p) in m.v.items()}
    # ---- the head: a thick tube rounding off at the top ----
    m.box(-5, H, -9, 5, H + 7, -1, BODY, "Head")
    m.box(-4, H + 8, -8, 4, H + 8, -2, BODY_D, "Head")
    for (x, y) in ((5, H), (5, H + 7), (-5, H), (-5, H + 7)):
        m.carve(x, y, -9, x, y, -1)
    m.box(-4, H - 1, -8, 4, H - 1, -2, LIP, "Head")                   # pale underside
    # ---- the sucking mouth on the front: a pink lip round a dark maw ringed with teeth ----
    cy = H + 4
    for (dx, dy) in ((5, 2), (4, 3), (3, 4)):
        m.box(-dx, cy - dy, -10, dx, cy + dy, -10, LIP, "Head")
    m.box(-5, cy - 2, -11, 5, cy + 2, -11, LIP_D, "Head")             # the lip's outer rim stands out
    m.box(-4, cy - 3, -11, 4, cy + 3, -11, LIP_D, "Head")
    m.box(-3, cy - 4, -11, 3, cy + 4, -11, LIP_D, "Head")
    m.carve(-3, cy - 2, -11, 3, cy + 2, -11)
    m.carve(-2, cy - 3, -11, 2, cy + 3, -11)
    m.box(-3, cy - 2, -10, 3, cy + 2, -10, MAW, "Head")
    m.box(-2, cy - 3, -10, 2, cy + 3, -10, MAW, "Head")
    for (x, y) in ((-2, cy + 3), (0, cy + 3), (2, cy + 3), (-3, cy + 1), (3, cy + 1), (-3, cy - 1), (3, cy - 1),
                   (-2, cy - 3), (0, cy - 3), (2, cy - 3)):
        m.box(x, y, -10, x, y, -10, TOOTH, "Head")
    # ---- rows of small glowing eye spots on the sides of the head ----
    for s in (1, -1):
        for z in (-8, -6, -4):
            m.box(6 * s, H + 6, z, 6 * s, H + 6, z, LIME, "Head")
    # ---- a gold crown with glowing lime gems ----
    m.box(-4, H + 9, -8, 4, H + 9, -2, GOLD_D, "Head")
    m.box(-4, H + 10, -8, 4, H + 10, -2, GOLD, "Head")
    m.carve(-3, H + 10, -7, 3, H + 10, -3)
    for (x0, x1, z0, z1, h) in ((-1, 1, -8, -8, 3), (3, 4, -8, -8, 2), (-4, -3, -8, -8, 2), (4, 4, -5, -5, 2),
                                (-4, -4, -5, -5, 2), (-1, 1, -2, -2, 2)):
        m.box(x0, H + 11, z0, x1, H + 10 + h, z1, GOLD, "Head")
    m.box(0, H + 10, -9, 0, H + 10, -9, LIME, "Head")
    for x in (-3, 3):
        m.box(x, H + 9, -9, x, H + 9, -9, LIME, "Head")
    m.pivot("Head", 0.5, H + 1, -3)
    # ---- a gold collar round the top of the neck ----
    m.box(-3, H - 2, -6, 3, H - 2, 0, GOLD, "UpperTorso")
    # ---- glowing lime spots scattered over the coils and the neck ----
    for k in sorted(m.exposed()):
        c, p = m.v[k]
        if p in ("LowerTorso", "Tail", "UpperTorso") and c in (BODY, BODY_D, BODY_L) \
                and (k[0] * 7 + k[2] * 13 + k[1] * 5) % 37 == 0:
            m.v[k] = (LIME, p)
    m.neon = {LIME}
    m._greedy_cache = None
    return m
