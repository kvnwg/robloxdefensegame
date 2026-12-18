"""Fen Queen (Swamp boss, wave 30, Size 3.3; summons Fen Spiderlings, the Fen Spider kit at Size 0.45): the spider
(spider.py) as the queen of the fen spiders. Their pale bleached-reed body, mossy head and dark fangs, and what makes
her their queen at boss size: a thick cap of dark moss over her abdomen with a ring of orange toadstools growing out
of it and moss hanging off its sides, glowing lime chevrons down her back, two branching antlers of black bog oak
with glowing tips on her head, eight glowing orange eyes and big dark fangs. The Grasslands Brood Mother
(spider_brood.py) is wine and orange with egg sacs and a gold crown; the Fen Queen has no crown or eggs, her "crown"
is the toadstool ring and the antlers.
"""
import kits
from monsters import spider as S

kits.KITS.setdefault("spider_fen_queen", dict(kits.KITS["spider"], Height=kits.BOSS_HEIGHT, Glow="#ff8a2a"))

BODY, BUMP = "#b0a482", "#5c7a3a"                    # the Fen Spider's pale reed body and moss
MOSS, MOSS_D = "#5c7a3a", "#3e5a2a"                  # the moss cap and the strands hanging off it
LIME = "#c8ff4a"                                     # glowing chevrons and antler tips (Neon)
EYE = "#ff8a2a"                                      # Neon (the Fen Spider's orange eyes)
SHINE, FANG = "#f6ecd2", "#3a2a1a"                   # eye shines, the Fen Spider's dark fangs
CAP, SPOT, STEM = "#e0662a", "#f6e4c6", "#e8dcc0"    # toadstools: orange caps, cream spots, pale stems
OAK = "#5a4a34"                                      # black bog-oak antlers (pale driftwood vanished on her body)


def build():
    m = S.build()
    m.name, m.boss, m.height = "SpiderFenQueen", True, kits.BOSS_HEIGHT
    m.notes = "Fen Queen: pale spider with a mossy back of toadstools, lime chevrons, bog-oak antlers, orange eyes."
    for k, (c, p) in list(m.v.items()):
        if c in (S.BODY, S.RED):
            m.v[k] = (BODY, p)
        elif c == S.BUMP:
            m.v[k] = (BUMP, p)
        elif c in (S.EYE, S.SHINE, S.FANG) and p == "Head":
            del m.v[k]
    # ---- a thick cap of moss over the abdomen, running down its sides in drips ----
    for k, (c, p) in list(m.v.items()):
        if p == "LowerTorso" and k[1] >= 16:
            m.v[k] = (MOSS, p)
    for (z, y0) in ((4, 11), (6, 9), (8, 12), (10, 10), (12, 13)):
        for s in (1, -1):
            for y in range(y0, 16):
                side = [k for k, (c, p) in m.v.items() if p == "LowerTorso" and k[1] == y and k[2] == z]
                if side:
                    m.v[max(side, key=lambda k: s * k[0])] = (MOSS_D, "LowerTorso")
    # ---- a ring of orange toadstools growing out of the moss, the biggest on top ----
    for (x, z, h, r) in ((0, 7, 3, 1), (-4, 4, 1, 1), (4, 5, 2, 1), (3, 10, 1, 1), (-3, 10, 2, 1), (0, 12, 1, 0),
                         (-5, 8, 1, 0), (5, 9, 1, 0)):
        top = 1 + max(k[1] for k, (c, p) in m.v.items() if p == "LowerTorso" and k[0] == x and k[2] == z)
        m.box(x, top, z, x, top + h - 1, z, STEM, "LowerTorso")
        cy = top + h
        m.box(x - r, cy, z - r, x + r, cy, z + r, CAP, "LowerTorso")
        if r:
            m.box(x, cy + 1, z, x, cy + 1, z, CAP, "LowerTorso")
            m.box(x - 1, cy, z - 1, x - 1, cy, z - 1, SPOT, "LowerTorso")
            m.box(x + 1, cy, z + 1, x + 1, cy, z + 1, SPOT, "LowerTorso")
    # ---- glowing lime chevrons down the back of the abdomen ----
    for y_top in (15, 11):
        m.box(-2, y_top, 16, -2, y_top, 16, LIME, "LowerTorso")
        m.box(2, y_top, 16, 2, y_top, 16, LIME, "LowerTorso")
        m.box(-1, y_top - 1, 16, 1, y_top - 1, 16, LIME, "LowerTorso")
        m.box(0, y_top - 2, 16, 0, y_top - 2, 16, LIME, "LowerTorso")
    # ---- branching bog-oak antlers on the head, tipped with glowing lime ----
    for s in (1, -1):
        m.box(2 * s, 12, -9, 2 * s, 14, -9, OAK, "Head")
        m.box(3 * s, 15, -9, 4 * s, 15, -9, OAK, "Head")
        m.box(4 * s, 16, -9, 4 * s, 18, -9, OAK, "Head")
        m.box(5 * s, 19, -9, 5 * s, 19, -9, LIME, "Head")
        m.box(2 * s, 15, -10, 2 * s, 17, -10, OAK, "Head")             # the front tine
        m.box(2 * s, 18, -11, 2 * s, 18, -11, LIME, "Head")
        m.box(5 * s, 14, -8, 6 * s, 14, -8, OAK, "Head")               # a short side tine
        m.box(7 * s, 15, -8, 7 * s, 15, -8, LIME, "Head")
    # ---- eight glowing orange eyes: two big ones with shines, four small over them, one at each side ----
    for s in (1, -1):
        m.box(1 * s, 6, -13, 3 * s, 8, -13, EYE, "Head")
        m.box(3 * s, 8, -14, 3 * s, 8, -14, SHINE, "Head")
        m.box(1 * s, 11, -12, 1 * s, 11, -12, EYE, "Head")
        m.box(3 * s, 10, -12, 3 * s, 10, -12, EYE, "Head")
        m.box(4 * s, 7, -12, 4 * s, 7, -12, EYE, "Head")
    # ---- big dark fangs, curving in at the tips ----
    for s in (1, -1):
        m.box(1 * s, 2, -13, 2 * s, 5, -12, FANG, "Head")
        m.box(1 * s, 0, -14, 1 * s, 1, -13, FANG, "Head")
    m.neon = {EYE, LIME}
    m._greedy_cache = None
    return m
