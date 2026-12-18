"""Great Sand Wyrm (Desert boss, wave 50, docs/design-review/monster-variety/PLAN.md): the Sand Wyrm (the SerpentSand
variant in acts/desert.py: crimson coils, cream bands, a near-black base coil and crown) grown into a royal cobra.
Same coil, neck, head and bite as the serpent (serpent.py), with what makes it a boss at 19 studs: a great hood flared
behind its head (crimson with a cream rim and gold eye-spots), a gold diadem with a turquoise stone and a gold sun disc
standing over its brow, glowing gold eyes, long ivory fangs, a gold collar on its neck and gold rings round its coil.
The Great Lava Wyrm (serpent_lava_boss.py) is the horned one; this one is hooded.

Neon (m.neon): EYE (eyes), TURQ (the diadem's stone and the sun disc's centre)."""
import kits
from monsters import serpent as SP

kits.KITS.setdefault("serpent_sand_boss", dict(kits.KITS["serpent"], Height=kits.BOSS_HEIGHT, Glow="#ffd24a"))

# the Sand Wyrm's colours (acts/desert.py, SerpentSand)
DARK, CRIMSON, CREAM, BELLY = "#2e2026", "#b83a36", "#f0d49a", "#f6e6c4"
CRIMSON_D = "#8e2a2a"                            # the hood's back and its inner field
GOLD, GOLD_D = "#f2b632", "#c88a1a"
EYE, TURQ = "#ffd24a", "#3fe8d8"                 # Neon
FANG, FANG_D = "#f6ecd6", "#d8c8a4"
H = SP.H

# the hood's half-width at each height (y): narrow at the neck, widest at the head, rounded at the top
HOOD = {9: 2, 10: 3, 11: 4, 12: 5, 13: 6, 14: 7, 15: 7, 16: 8, 17: 8, 18: 8, 19: 8, 20: 8, 21: 8, 22: 7, 23: 7,
        24: 6, 25: 5, 26: 3}


def build():
    m = SP.build()
    m.name, m.boss, m.height = "SerpentSandBoss", True, kits.BOSS_HEIGHT
    m.notes = "Great Sand Wyrm: the Sand Wyrm as a royal cobra, hood, gold diadem and sun disc, fangs, gold rings."
    cmap = {SP.GREEN_D: DARK, SP.GREEN: CRIMSON, SP.GREEN_L: CREAM, SP.TOP: DARK, SP.BELLY: BELLY, SP.BROW: CREAM,
            SP.PUPIL: EYE}
    for k, (c, p) in list(m.v.items()):
        if p == "Head" and c == SP.GREEN_L:
            m.v[k] = (CRIMSON, p)                                    # a crimson snout: the face reads round the eyes
        else:
            m.v[k] = (cmap.get(c, c), p)
    # ---- gold rings on the ledges of the coil, a gold collar with a stone round the neck ----
    for k, (c, p) in list(m.v.items()):
        if p == "LowerTorso" and k[1] in (5, 11) and c == CRIMSON:
            m.v[k] = (GOLD, p)
    m.box(-3, H - 2, -6, 3, H - 1, 0, GOLD, "UpperTorso")
    m.box(-3, H - 3, -6, 3, H - 3, -6, GOLD_D, "UpperTorso")
    m.box(0, H - 2, -7, 0, H - 2, -7, TURQ, "UpperTorso")
    # ---- the hood flared behind the head: a crimson plate with a cream rim, a gold line and gold eye-spots ----
    for y, w in HOOD.items():
        top = y == max(HOOD)
        for x in range(-w, w + 1):
            rim = abs(x) == w or top or (y + 1 in HOOD and abs(x) > HOOD[y + 1])
            inner = not rim and (abs(x) == w - 1 or y == max(HOOD) - 1)
            m.box(x, y, 0, x, y, 0, CREAM if rim else (GOLD if inner else CRIMSON), "UpperTorso")
            m.box(x, y, 1, x, y, 1, CRIMSON_D, "UpperTorso")
    for s in (1, -1):
        m.box(5 * s, 13, -1, 6 * s, 14, -1, GOLD, "UpperTorso")       # eye-spots low on the hood, either side of the neck
        m.box(5 * s, 13, -1, 5 * s, 13, -1, DARK, "UpperTorso")
    # ---- big glowing eyes, long ivory fangs ----
    for s in (1, -1):
        m.face(4 * s, H + 4, 4 * s, H + 4, EYE)
        m.box(2 * s, H - 2, -12, 2 * s, H - 1, -12, FANG, "Head")
        m.box(2 * s, H - 3, -12, 2 * s, H - 3, -12, FANG_D, "Head")
    # ---- gold diadem round the brow with a turquoise stone, a gold sun disc standing over it ----
    m.box(-5, H + 6, -9, 5, H + 6, -9, GOLD, "Head")
    m.box(-5, H + 6, -9, -5, H + 6, -1, GOLD, "Head"); m.box(5, H + 6, -9, 5, H + 6, -1, GOLD, "Head")
    m.box(0, H + 6, -10, 0, H + 6, -10, TURQ, "Head")
    m.box(-1, H + 7, -10, 1, H + 7, -9, GOLD_D, "Head")              # the disc's stand
    for dy, w in ((8, 1), (9, 2), (10, 2), (11, 2), (12, 1)):
        m.box(-w, H + dy, -8, w, H + dy, -8, GOLD, "Head")
    m.box(-2, H + 8, -8, -2, H + 8, -8, GOLD_D, "Head"); m.box(2, H + 8, -8, 2, H + 8, -8, GOLD_D, "Head")
    m.box(0, H + 10, -9, 0, H + 10, -9, TURQ, "Head")
    m.neon = {EYE, TURQ}
    m._greedy_cache = None
    return m
