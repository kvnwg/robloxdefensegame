"""The Frost Watcher (Snow boss, wave 70, Size 4.2): the gazer (gazer.py) made a frozen sentinel. A crown of glowing
ice crystals replaces the bone horns, a heavy frosted brow scowls over the eye, the iris glows ice-cyan around a black
slit, icicles hang under the eyeball and from the wing tips, crystals tip the wings. Deep indigo cap and dark navy
wings, so it stands apart from the teal-capped Frost Eye (GazerSnow) it leads. Same rig as the gazer (Float).
"""
import kits
from monsters import gazer as G

kits.KITS.setdefault("gazer_watcher", dict(kits.KITS["gazer"], Height=kits.BOSS_HEIGHT, Glow="#7fe6ff"))

WHITE, VEIN = "#f2f6fc", "#4a86d0"                        # snow-white eye, frost veins
IRIS, IRIS_GLOW, SLIT = "#2f8fd8", "#9ff0ff", "#0c1222"   # ice-blue iris, its glowing core (Neon), black slit
CAP, CAP_D = "#2c3a80", "#1e2a60"                         # deep indigo cap
ICE, ICE_D, CRYSTAL = "#8fd0f4", "#4f8fd0", "#bff4ff"     # frost, its shade, glowing crystals (Neon)
ICICLE = "#a8e0ff"
SPAR, MEMB = "#1e2a60", "#9cc8f0"                         # dark navy wing spars, frosted membrane

RECOLOR = {G.WHITE: WHITE, G.WHITE_D: WHITE, G.VEIN: VEIN, G.CAP: CAP, G.CAP_D: CAP_D, G.WING_D: SPAR,
           G.MEMB: MEMB}


def build():
    m = G.build()
    m.name = "GazerWatcher"
    m.height = kits.BOSS_HEIGHT
    m.boss = True
    m.notes = "The Frost Watcher: the gazer with an ice crown, a frosted brow, a glowing slit eye and icicles."
    # no bone horns and no tentacle tail: the crown and the icicles take their place
    for k in [k for k, (c, p) in m.v.items() if c == G.HORN or p == "Tail"]:
        del m.v[k]
    m.pivots.pop("Tail", None)
    m.v = {k: (RECOLOR.get(c, c), p) for k, (c, p) in m.v.items()}
    # ---- the eye: an ice-blue iris, a glowing core, a black slit ----
    m.face(-5, 6, 5, 12, IRIS)
    for x in (-5, 5):
        m.face(x, 6, x, 6, WHITE)
        m.face(x, 12, x, 12, WHITE)
    m.face(-3, 7, 3, 11, IRIS_GLOW)
    for x in (-3, 3):
        m.face(x, 7, x, 7, IRIS)
        m.face(x, 11, x, 11, IRIS)
    m.face(0, 7, 0, 11, SLIT)
    # ---- a heavy frosted brow over the eye, slanting down to the middle (a scowl) ----
    for (x0, x1, y0) in ((6, 7, 14), (4, 5, 13), (2, 3, 12), (0, 1, 11)):
        for s in (1, -1):
            m.box(x0 * s, y0, -9, x1 * s, y0 + 1, -9, ICE, "Head")
    m.box(-1, 11, -9, 1, 11, -9, ICE_D, "Head")                      # the point of the scowl
    for s in (1, -1):
        m.box(7 * s, 14, -8, 8 * s, 15, -5, ICE, "Head")            # the brow wraps round the sides
    m.box(-1, 13, -9, 1, 16, -9, ICE, "Head")                        # a ridge up the front of the cap
    m.box(0, 17, -8, 0, 18, -6, ICE, "Head")
    # ---- crown: a frosted ring on the cap with crystals standing out of it, tallest at the front ----
    m.box(-5, 19, -2, 5, 19, 2, ICE_D, "Head")
    m.box(-4, 19, -4, 4, 19, 4, ICE_D, "Head")
    m.box(-2, 19, -5, 2, 19, 5, ICE_D, "Head")
    m.carve(-3, 19, -3, 3, 19, 3)
    crystals = [(-1, 1, -5, -5, 7), (2, 3, -4, -4, 5), (5, 5, -2, -1, 4), (5, 5, 1, 2, 3), (3, 4, 4, 4, 3),
                (-1, 1, 5, 5, 4)]
    for (x0, x1, z0, z1, h) in crystals:
        m.box(x0, 20, z0, x1, 19 + h, z1, CRYSTAL, "Head")
        if x0 > 0:
            m.box(-x1, 20, z0, -x0, 19 + h, z1, CRYSTAL, "Head")
    m.box(0, 27, -5, 0, 29, -5, CRYSTAL, "Head")                     # the front crystal's point
    for s in (1, -1):
        m.box(2 * s, 25, -4, 2 * s, 25, -4, CRYSTAL, "Head")
    # ---- icicles hanging under the eyeball, the longest in front ----
    for (x, z, n) in ((0, -5, 5), (2, -5, 3), (4, -4, 2), (5, -1, 3), (5, 2, 2), (2, 4, 3), (0, 5, 2)):
        for xx in {x, -x}:
            m.box(xx, 4 - n, z, xx, 3, z, ICICLE, "LowerTorso")
            m.box(xx, 4 - n, z, xx, 4 - n, z, CRYSTAL, "LowerTorso")
    m.box(-1, 3, -5, 1, 3, -5, ICICLE, "LowerTorso")                 # the front one is thicker at its root
    # ---- crystal wing tips and icicles under the wings ----
    right = [(x, y, z) for x in (17, 18) for y in range(21, 25) for z in (0, 1)]       # the main crystal
    right += [(17, 25, 0), (17, 25, 1), (17, 26, 0), (17, 27, 0)]                      # and its point
    right += [(19, y, z) for y in (20, 21, 22) for z in (0, 1)] + [(19, 23, 0)]         # a shard leaning out
    right += [(16, y, z) for y in (20, 21) for z in (0, 1)]                            # and one leaning in
    right += [(13, y, z) for y in (20, 21, 22) for z in (0, 1)] + [(13, 23, 0)]         # on the wing's knuckle
    for (x, y, z) in right:
        m.v[(x, y, z)] = (CRYSTAL, "RightWing")
        m.v[(-x, y, z)] = (CRYSTAL, "LeftWing")
    for (x, n) in ((16, 3), (13, 2)):
        for y in range(6 - n, 6):
            for xx, part in ((x, "RightWing"), (-x, "LeftWing")):
                m.v[(xx, y, 1)] = (CRYSTAL if y == 6 - n else ICICLE, part)
    m.neon = {IRIS_GLOW, CRYSTAL}
    m._greedy_cache = None
    return m
