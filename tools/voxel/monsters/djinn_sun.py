"""Sun Djinn (Desert boss, wave 40, docs/design-review/monster-variety/PLAN.md): a fire spirit of the sun temple that
throws volleys of fireballs. Same flame body, floating tail and raised flaming hands as the fire elemental
(fire_elemental.py), so it sways and throws the same way, with what makes it a djinn and a boss at 19 studs: sun-orange
flame skin with white-hot fire, a teal turban with a gold band and a ruby, a plume of fire rising from the turban,
glowing eyes under dark brows, a pointed flame beard, gold hoop earrings, gold bracers and a gold sash with turquoise
stones, and a gold sun disc with rays behind its head (the Ward it casts), its rays glowing.

Neon (m.neon): FLAME, HOT (fire, eyes, beard, sun disc rays), RUBY."""
import math

import kits
from monsters import fire_elemental as FE
from monsters._group_C import octo

kits.KITS.setdefault("djinn_sun", dict(kits.KITS["fire_elemental"], Height=kits.BOSS_HEIGHT, Glow="#ffb43a"))

BODY, BODY_D = "#e2662a", "#b84a1e"           # sun-orange flame skin and its shade
FLAME, HOT = "#ffb43a", "#fff0a0"             # Neon: fire, white-hot fire
TEAL, TEAL_D, TEAL_L = "#2e8b8b", "#22706e", "#3fa6a2"
GOLD, GOLD_D = "#f2b632", "#c88a1a"
RUBY = "#ff3b4e"                              # Neon
TURQ = "#3fe8d8"
DARK = "#1e1a24"


def build():
    m = FE.build()
    m.name, m.boss, m.height = "DjinnSun", True, kits.BOSS_HEIGHT
    m.notes = "Sun Djinn: orange flame body, teal turban with a ruby, fire plume, flame beard, gold bracers, sun disc."
    # ---- the flame crest goes (the turban and its plume replace it); recolour the fire ----
    for k, (c, p) in list(m.v.items()):
        if p == "Head" and k[1] >= 23:
            del m.v[k]
    cmap = {FE.RED: BODY, FE.RED_D: BODY_D, FE.ORANGE: FLAME, FE.YELLOW: HOT}
    for k, (c, p) in list(m.v.items()):
        if c in cmap:
            m.v[k] = (cmap[c], p)
    # ---- face: glowing eyes under flat dark brows, the grin stays ----
    for s in (1, -1):
        m.face(2 * s, 19, 3 * s, 20, HOT)
        m.face(2 * s, 21, 3 * s, 21, DARK)
        m.face(4 * s, 21, 4 * s, 21, DARK)          # the brow runs out to the temple
    # ---- teal turban wrapped over the head, gold band and a ruby in front, a plume of fire on top ----
    octo(m, 22, 23, 5, 2, TEAL, "Head", hz=5)
    octo(m, 24, 25, 5, 3, TEAL_L, "Head", hz=5)
    octo(m, 26, 26, 4, 3, TEAL, "Head", hz=4)
    octo(m, 27, 27, 2, 1, TEAL_D, "Head", hz=2)
    for y in (23, 25):                              # wrap lines
        m.paint(-6, y, -6, 6, y, 6, TEAL_D, only=TEAL if y == 23 else TEAL_L)
    m.face(-2, 22, 2, 22, GOLD)                     # gold band at the front of the turban
    m.box(-1, 23, -6, 1, 25, -6, GOLD, "Head")      # the ruby's setting
    m.box(0, 24, -7, 0, 24, -7, RUBY, "Head")
    m.box(0, 26, -5, 0, 27, -5, GOLD_D, "Head")     # a gold pin above it
    m.box(0, 28, -1, 1, 30, 0, FLAME, "Head")       # the plume of fire rising from the turban
    m.box(0, 31, 0, 1, 33, 1, HOT, "Head")
    m.box(1, 34, 1, 1, 35, 1, HOT, "Head")
    m.box(-1, 29, 0, -1, 31, 1, FLAME, "Head")
    # ---- pointed flame beard under the chin, gold hoop earrings ----
    m.box(-2, 17, -5, 2, 17, -5, FLAME, "Head")
    m.box(-1, 15, -5, 1, 16, -5, FLAME, "Head")
    m.box(0, 13, -5, 0, 14, -5, HOT, "Head")
    m.box(-1, 16, -6, 1, 16, -6, HOT, "Head")
    for s in (1, -1):
        m.box(5 * s, 17, 0, 5 * s, 19, 0, GOLD, "Head")
        m.box(5 * s, 16, -1, 5 * s, 16, 1, GOLD, "Head")
    # ---- gold bracers with turquoise stones, a gold sash ----
    for s, part in ((1, "RightUpperArm"), (-1, "LeftUpperArm")):
        m.box(8 * s, 15, -1, 10 * s, 16, 1, GOLD, part)
        m.box(9 * s, 15, -2, 9 * s, 16, -2, TURQ, part)
        m.box(6 * s, 12, -2, 6 * s, 14, 2, GOLD_D, part)    # armlet where the arm leaves the shoulder
    octo(m, 9, 9, 5, 2, GOLD, "UpperTorso", hz=4)
    m.box(-1, 8, -5, 1, 9, -5, GOLD, "UpperTorso")          # the sash knot and its stone
    m.box(0, 9, -6, 0, 9, -6, TURQ, "UpperTorso")
    m.box(-1, 5, -4, 0, 7, -4, GOLD_D, "LowerTorso")         # sash tails
    # ---- the sun disc behind the head: a gold ring with rays of fire ----
    cx, cy, z = 0, 23, 6
    for x in range(-12, 13):
        for y in range(10, 37):
            r = math.hypot(x - cx, y - cy)
            a = math.degrees(math.atan2(y - cy, x - cx)) % 360
            if r <= 8.2:
                m.box(x, y, z, x, y, z, GOLD_D if r > 7.2 else GOLD, "Head")
            elif r <= 11.6 and min(a % 45, 45 - a % 45) <= 6.5 - 0.35 * r:
                m.box(x, y, z, x, y, z, FLAME, "Head")
    m.neon = {FLAME, HOT, RUBY}
    m._greedy_cache = None
    return m
