"""Tusk Matriarch (Grasslands boss, wave 10, docs/design-review/monster-variety/PLAN.md): the mother of the Wild Boars
(boar.py) grown old and crowned. Same body and walk as the boar, with what makes her a queen at 16 studs: a grizzled
grey hide (the Wild Boars she calls are orange-brown), a crest of silver bristles standing up along her spine, huge
ivory crescent tusks sweeping up past her snout in gold bands, glowing amber eyes, a royal red caparison with a gold
hem and a gold medallion with a red stone on each flank, a tufted tail and a gold crown with a red stone between her
ears.
"""
import kits
from vox import Monster
from monsters import boar as B

kits.KITS.setdefault("boar_matriarch", dict(kits.KITS["boar"], Height=kits.BOSS_HEIGHT, Glow="#ffb03a"))

HIDE, HIDE_D, BRISTLE = "#76685e", "#5c5049", "#3e3532"     # grizzled grey-brown, its shade, dark bristles
SILVER, SILVER_D = "#e2dccd", "#b9b1a0"                     # the old silver crest and tail tuft
SNOUT, NOSTRIL = "#d07890", "#9a4a64"
TUSK, TUSK_D = "#f4eedc", "#d8ceb2"
EYE = "#ffb03a"                                             # Neon
CLOTH, CLOTH_D = "#b8322e", "#8c2424"                       # royal caparison and its folds
GOLD, GOLD_D, GEM = "#f2b632", "#c88a1a", "#ff3b3b"        # GEM is Neon
L = B.L


def recolor(m, mapping):
    for k, (c, p) in list(m.v.items()):
        if c in mapping:
            m.v[k] = (mapping[c], p)


def build():
    m = B.build()
    m.name, m.boss, m.height = "BoarMatriarch", True, kits.BOSS_HEIGHT
    m.notes = "Tusk Matriarch: the boar crowned, grey hide, silver crest, big gold-banded tusks, red caparison."
    recolor(m, {B.HIDE: HIDE, B.HIDE_D: HIDE_D, B.MANE: BRISTLE, B.SNOUT: SNOUT, B.NOSTRIL: NOSTRIL})
    # ---- the boar's tusks, mane and tail go (redrawn below), its flank speckles turn to hide ----
    for k, (c, p) in list(m.v.items()):
        if c == B.TUSK or p == "Tail" or (c == BRISTLE and p in ("UpperTorso", "LowerTorso") and k[1] >= L + 9):
            del m.v[k]
        elif c == BRISTLE and p in ("UpperTorso", "LowerTorso"):
            m.v[k] = (HIDE, p)
    # ---- glowing amber eyes under heavy dark brows ----
    recolor(m, {"#f4f0e6": EYE, "#1e1a24": EYE})
    # ---- huge ivory tusks: out of the jaw beside the snout, sweeping out, up and back in round the face (a crescent
    # seen from the front), reaching forward, two gold bands ----
    TUSK_ROWS = ((L - 1, 4, 6, -15, -14), (L, 5, 7, -15, -14), (L + 1, 7, 8, -16, -15), (L + 2, 8, 9, -16, -15),
                 (L + 3, 8, 9, -16, -15), (L + 4, 8, 9, -16, -15), (L + 5, 8, 8, -17, -16), (L + 6, 7, 8, -17, -16),
                 (L + 7, 7, 7, -17, -17))
    for s in (1, -1):
        for (y, x0, x1, z0, z1) in TUSK_ROWS:
            m.box(x0 * s, y, z0, x1 * s, y, z1, TUSK_D if y == L + 7 else TUSK, "Head")
        m.paint(7 * s, L + 1, -16, 8 * s, L + 1, -15, GOLD)
        m.paint(8 * s, L + 4, -16, 9 * s, L + 4, -15, GOLD)
    # ---- ears set a voxel further out, so the crown fits between them ----
    for k, (c, p) in list(m.v.items()):
        if p in ("RightEar", "LeftEar"):
            del m.v[k]
    for s, part in ((1, "RightEar"), (-1, "LeftEar")):
        m.box(4 * s, L + 9, -10, 5 * s, L + 10, -9, BRISTLE, part)
        m.box(5 * s, L + 11, -10, 6 * s, L + 11, -10, BRISTLE, part)
    m.pivot("RightEar", 4.5, L + 9, -9.5)
    m.pivot("LeftEar", -3.5, L + 9, -9.5)
    # ---- royal caparison over the back: top, shoulders and sides, gold hem, gold medallion on each flank ----
    for (part, z0, z1) in (("UpperTorso", -5, 2), ("LowerTorso", 3, 5)):
        m.box(-4, L + 9, z0, 4, L + 9, z1, CLOTH, part)                     # over the back
        for s in (1, -1):
            m.box(5 * s, L + 8, z0, 5 * s, L + 8, z1, CLOTH, part)          # over the shoulder step
            m.box(6 * s, L + 2, z0, 6 * s, L + 7, z1, CLOTH, part)          # down the flank
            m.box(6 * s, L + 1, z0, 6 * s, L + 1, z1, GOLD, part)           # gold hem
    for s in (1, -1):
        m.box(6 * s, L + 2, -3, 6 * s, L + 7, -3, CLOTH_D, "UpperTorso")    # folds either side of the emblem
        m.box(6 * s, L + 2, 3, 6 * s, L + 7, 3, CLOTH_D, "LowerTorso")
        m.box(7 * s, L + 3, 0, 7 * s, L + 7, 0, GOLD, "UpperTorso")         # emblem: a gold diamond medallion
        m.box(7 * s, L + 4, -1, 7 * s, L + 6, 1, GOLD, "UpperTorso")
        m.box(7 * s, L + 5, -2, 7 * s, L + 5, 2, GOLD, "UpperTorso")
        m.box(8 * s, L + 5, 0, 8 * s, L + 5, 0, GEM, "UpperTorso")
    m.box(-4, L + 2, -6, 4, L + 9, -6, CLOTH, "UpperTorso")                 # front edge (over the chest top)
    m.carve(-4, L + 2, -6, 4, L + 7, -6)
    m.box(-4, L + 8, -6, 4, L + 8, -6, GOLD, "UpperTorso")                  # gold collar line at the front
    m.box(-4, L + 2, 6, 4, L + 8, 6, CLOTH, "LowerTorso")                   # back edge over the rump
    m.box(-4, L + 1, 6, 4, L + 1, 6, GOLD, "LowerTorso")
    # ---- silver bristle crest standing up through the cloth along the spine, behind the crown ----
    for (z, h, part) in ((-2, 3, "UpperTorso"), (0, 3, "UpperTorso"), (2, 2, "UpperTorso"), (4, 2, "LowerTorso")):
        m.box(0, L + 10, z, 0, L + 9 + h, z, SILVER, part)
        m.box(-1, L + 10, z, 1, L + 10, z, SILVER_D, part)
    # ---- tufted tail ----
    m.box(0, L + 5, 7, 0, L + 7, 8, BRISTLE, "Tail")
    m.box(0, L + 3, 8, 0, L + 5, 9, SILVER, "Tail")
    m.pivot("Tail", 0.5, L + 6, 7)
    # ---- gold crown with a red stone between the ears ----
    m.box(-3, L + 9, -11, 3, L + 9, -8, GOLD_D, "Head")
    m.box(-3, L + 10, -11, 3, L + 10, -8, GOLD, "Head")
    m.carve(-2, L + 10, -10, 2, L + 10, -9)
    for (x, h) in ((-3, 3), (0, 4), (3, 3)):
        m.box(x, L + 11, -11, x, L + 10 + h, -11, GOLD, "Head")
    for x in (-3, 3):
        m.box(x, L + 11, -8, x, L + 11, -8, GOLD, "Head")
    m.box(0, L + 10, -12, 0, L + 10, -12, GEM, "Head")
    m.neon = {EYE, GEM}
    m._greedy_cache = None
    return m
