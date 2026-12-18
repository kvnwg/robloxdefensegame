"""Brood Mother (Grasslands boss, wave 40; docs/design-review/monster-variety/PLAN.md): the spider (spider.py) as the
queen of the nest. Same body, legs and skitter, with what makes her the brood mother at boss size: a deep wine body
(the navy Shield Beetle and the old spiders are blue-purple), an orange hourglass and chevrons on the abdomen, a
clutch of pale silk egg sacs on her back, orange knee bands, a gold crown with a red stone on her head, eight glowing
red eyes and big ivory fangs.

Her Spiderlings use the plain SpiderBroodling colour variant (tools/voxel/acts/grasslands.py): the boss's egg sacs and
crest would sit on every little one if they used this kit at Size 0.45.
"""
import kits
from vox import Monster
from monsters import spider as S

kits.KITS.setdefault("spider_brood", dict(kits.KITS["spider"], Height=kits.BOSS_HEIGHT, Glow="#ff4a5a"))

BODY, BUMP = "#7a2f45", "#8e3a52"                   # wine, lighter bump
MARK, MARK_D = "#f29a2e", "#c8701e"                 # orange hourglass / chevrons / knee bands
EYE = "#ff3b4e"                                     # Neon
SHINE, FANG = "#f6ecd2", "#efe2c0"
SILK, SILK_D = "#f1ead8", "#d4c8ac"                 # egg sacs
GOLD, GOLD_D = "#f2b632", "#c88a1a"                 # crown


def build():
    m = S.build()
    m.name, m.boss, m.height = "SpiderBrood", True, kits.BOSS_HEIGHT
    m.notes = "Brood Mother: wine spider with egg sacs on her back, orange marks, a gold crown, eight red eyes."
    # ---- colours: wine body; the red disc and stripe go (redrawn as the hourglass and the egg sacs) ----
    for k, (c, p) in list(m.v.items()):
        if c == S.RED:
            m.v[k] = (BODY, p)
        elif c == S.BODY:
            m.v[k] = (BODY, p)
        elif c == S.BUMP:
            m.v[k] = (BUMP, p)
        elif c in (S.EYE, S.SHINE, S.FANG) and p == "Head":
            del m.v[k]
    # ---- orange knee bands on every leg (the high joint of each chain) ----
    for k, (c, p) in list(m.v.items()):
        if p in ("RightUpperArm", "LeftUpperArm", "RightUpperLeg", "LeftUpperLeg") and k[1] in (12, 13) \
                and abs(k[0]) >= 11:
            m.v[k] = (MARK, p)
    # ---- orange hourglass down the back of the abdomen, chevrons over its top ----
    m.box(-2, 15, 16, 2, 15, 16, MARK, "LowerTorso")
    m.box(-1, 14, 16, 1, 14, 16, MARK, "LowerTorso")
    m.box(0, 12, 16, 0, 13, 16, MARK, "LowerTorso")
    m.box(-1, 11, 16, 1, 11, 16, MARK, "LowerTorso")
    m.box(-2, 10, 16, 2, 10, 16, MARK, "LowerTorso")
    for (z, w) in ((1, 3), (4, 4)):
        m.box(-w, 18, z, w, 18, z, MARK_D, "LowerTorso")
    # ---- clutch of egg sacs on her back: three separate silk balls with a wrap of thread, the biggest at the back ----
    for (cx, cy, cz, r) in ((0, 21, 11, 2.9), (-4, 20, 4, 2.4), (4, 20, 4, 2.4)):
        m.ell(cx, cy, cz, r, r, r, SILK, "LowerTorso")
        m.box(round(cx) - 2, round(cy), round(cz) - 2, round(cx) + 2, round(cy), round(cz) + 2, SILK_D, "LowerTorso")
        m.ell(cx, cy, cz, r, r, r, SILK, "LowerTorso", y_min=round(cy) + 1)
    # ---- gold crown with a red stone on the head bump ----
    m.box(-3, 12, -11, 3, 12, -7, GOLD_D, "Head")
    m.box(-3, 13, -11, 3, 13, -7, GOLD, "Head")
    m.carve(-2, 13, -10, 2, 13, -8)
    for (x, h) in ((-3, 2), (0, 3), (3, 2)):
        m.box(x, 14, -11, x, 13 + h, -11, GOLD, "Head")
    for x in (-3, 3):
        m.box(x, 14, -7, x, 14, -7, GOLD, "Head")
    m.box(0, 13, -12, 0, 13, -12, EYE, "Head")
    # ---- eight glowing red eyes: two big ones with shines, a row of four small ones over them, one at each side ----
    for s in (1, -1):
        m.box(1 * s, 6, -13, 3 * s, 8, -13, EYE, "Head")
        m.box(3 * s, 8, -14, 3 * s, 8, -14, SHINE, "Head")
        m.box(1 * s, 10, -12, 1 * s, 10, -12, EYE, "Head")
        m.box(3 * s, 10, -12, 3 * s, 10, -12, EYE, "Head")
        m.box(4 * s, 7, -12, 4 * s, 7, -12, EYE, "Head")
    # ---- big ivory fangs, curving in at the tips ----
    for s in (1, -1):
        m.box(1 * s, 2, -13, 2 * s, 5, -12, FANG, "Head")
        m.box(1 * s, 0, -14, 1 * s, 1, -13, FANG, "Head")
    m.neon = {EYE}
    m._greedy_cache = None
    return m
