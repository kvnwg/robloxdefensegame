"""Yeti King (Snow boss, wave 20, and with the Frostmaw Alpha at wave 80): the Snow Yeti (cave_bear_yeti.py) with what
makes it a king at 17 studs: a crown of glowing ice crystals between its horns, glowing ice eyes, longer fangs, a
royal navy cape with an ermine collar and hem over its back, frosted cuffs on its forearms and a ridge of ice
crystals down its spine. Same rig and walk as the yeti (front legs are the arms), at boss height with an ice glow.
"""
import kits
from vox import Monster
from monsters import cave_bear_yeti as Y

kits.KITS.setdefault("cave_bear_yeti_king", dict(kits.KITS["cave_bear"], Height=kits.BOSS_HEIGHT, Glow="#7fe6ff",
                                                 Swing=0.4, ArmSwing=0.4))

ICE, ICE_D, CRYSTAL = "#8fd0f4", "#4f8fd0", "#bff4ff"        # crown band, its shade, glowing crystals (Neon)
EYE_GLOW = "#7fe6ff"                                         # Neon
CAPE = "#2a3c78"                                              # royal navy cape
ERMINE, SPOT = "#f6f9ff", "#1a1e2c"                          # white trim with black tails
DRAPE = {0: 24, 1: 23, 2: 22, 3: 21, 4: 20, 5: 19, 6: 18, 7: 17, 8: 16, 9: 16}   # the cape's top behind the hump


def build():
    m = Monster("CaveBearYetiKing", rig="Walk", height=kits.BOSS_HEIGHT, boss=True,
                notes="Yeti King: the Snow Yeti with an ice crown, glowing eyes, a navy cape and ice spines.")
    Y.body(m)
    Y.head(m)
    f = Y.HZ - 1
    # ---- glowing ice eyes (no pupils) and longer fangs ----
    for s in (1, -1):
        m.box(1 * s, 17, f, 3 * s, 18, f, EYE_GLOW, "Head")
        m.box(2 * s, 11, f - 2, 2 * s, 12, f - 2, Y.FANG, "Head")
    # ---- crown of ice crystals on the head, between the horns: a frosted band, tall crystals at the front ----
    m.box(-4, 23, -16, 4, 23, -11, ICE_D, "Head")
    m.box(-4, 24, -16, 4, 24, -11, ICE, "Head")
    m.carve(-3, 24, -15, 3, 24, -12)
    for (x0, x1, z, h) in ((-4, -4, -16, 2), (-3, -2, -16, 4), (-1, 1, -16, 6), (2, 3, -16, 4), (4, 4, -16, 2),
                           (-4, -4, -14, 3), (4, 4, -14, 3), (-4, -4, -12, 2), (4, 4, -12, 2), (-2, 2, -11, 2)):
        m.box(x0, 25, z, x1, 24 + h, z, CRYSTAL, "Head")
    m.box(0, 31, -16, 0, 32, -16, CRYSTAL, "Head")                       # the centre crystal's point
    # ---- royal cape over the back: ermine collar behind the head, navy over the hump and the rump, ermine hem ----
    for k in [k for k in m.v if (k[1] >= 24 and -8 <= k[2] <= -1 and m.v[k][1] == "UpperTorso") or m.v[k][1] == "Tail"]:
        del m.v[k]                                                        # the mane and the tail go under the cape
    m.pivots.pop("Tail", None)
    m.box(-6, 22, -9, 6, 24, -9, ERMINE, "UpperTorso")                    # collar
    for x in (-4, 0, 4):
        m.box(x, 23, -9, x, 23, -9, SPOT, "UpperTorso")
    m.box(-5, 24, -8, 5, 24, -1, CAPE, "UpperTorso")                      # over the hump
    for z, top in DRAPE.items():                                          # one cloth sloping down over the rump,
        m.box(-6, top - 1, z, 6, top, z, CAPE, "UpperTorso")
        if z >= 1:
            for s in (1, -1):
                m.box(7 * s, 12, z, 7 * s, top - 1, z, CAPE, "UpperTorso")  # hanging down both sides
    m.box(-6, 12, 10, 6, 16, 10, CAPE, "UpperTorso")                      # and over its back
    m.box(-7, 11, 10, 7, 11, 10, ERMINE, "UpperTorso")                    # ermine hem all round
    for s in (1, -1):
        m.box(8 * s, 11, 1, 8 * s, 11, 10, ERMINE, "UpperTorso")
        m.box(8 * s, 11, 4, 8 * s, 11, 4, SPOT, "UpperTorso")
        m.box(8 * s, 11, 8, 8 * s, 11, 8, SPOT, "UpperTorso")
    for x in (-4, 0, 4):
        m.box(x, 11, 10, x, 11, 10, SPOT, "UpperTorso")
    # ---- ice crystals standing out of the cape along the spine ----
    for (z, h) in ((-6, 3), (-3, 4), (3, 3), (7, 2)):
        y0 = 25 if z < 0 else DRAPE[z] + 1
        m.box(0, y0, z, 0, y0 + h - 1, z, CRYSTAL, "UpperTorso")
        m.box(-1, y0, z, 1, y0, z, ICE, "UpperTorso")
    # ---- frosted cuffs on the forearms ----
    for x0, x1, part in ((8, 11, "RightUpperArm"), (-11, -8, "LeftUpperArm")):
        m.paint(x0, 7, -8, x1, 8, -4, ICE)
        m.box(x0 + 1, 7, -9, x1 - 1, 8, -9, ICE, part)
    m.neon = {CRYSTAL, EYE_GLOW}
    return m
