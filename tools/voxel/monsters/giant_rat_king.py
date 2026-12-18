"""Rat King (Swamp boss, wave 90, Size 4.5; calls Bog Rats, charges, enrages): the giant rat (giant_rat.py) in the Bog
Rat's wet near-black fur (GiantRatBog in acts/swamp.py), made the king of the swamp's scavengers: a crown of bones with
a little skull at its front between his ears, glowing lime eyes, a tattered crimson cape over his back (red reads on
the green moss), a necklace of bones and skulls under his chin, long yellowed buck teeth, a notched ear and a gold ring
on his tail. Same rig and charge as the rat, at boss height with a toxic glow.
"""
import kits
from monsters import giant_rat as R

kits.KITS.setdefault("giant_rat_king", dict(kits.KITS["giant_rat"], Height=kits.BOSS_HEIGHT, Glow="#b8ff4a"))

# the Bog Rat's colours (acts/swamp.py GiantRatBog)
BOG = {R.FUR: "#332c24", R.FUR_D: "#211c17", R.FUR_L: "#655748", R.PINK: "#e07a86", R.PINK_D: "#c05a66"}
FUR, FUR_D = "#332c24", "#211c17"
EYE = "#b8f05a"                                         # Neon
BONE, BONE_D, SOCKET = "#e8e0c8", "#bfb498", "#1c1820"
CAPE, CAPE_D = "#8a2a30", "#5e1a22"                     # tattered crimson cape
TOOTH, GOLD, STRING = "#e8d890", "#e0b03a", "#3a2a1e"
L = R.L


def build():
    m = R.build()
    m.name, m.height, m.boss = "GiantRatKing", kits.BOSS_HEIGHT, True
    m.notes = "Rat King: the Bog Rat with a bone crown, glowing eyes, a crimson cape, a bone necklace and a tail ring."
    m.v = {k: (BOG.get(c, c), p) for k, (c, p) in m.v.items()}
    # ---- glowing eyes; the red marks round them become dark fur ----
    for k, (c, p) in list(m.v.items()):
        if c == R.RED:
            m.v[k] = (FUR_D, p)
        elif c == "#f4f0e6":
            m.v[k] = (EYE, p)
    # ---- long yellowed buck teeth, a notch out of the left ear ----
    m.box(-1, L - 4, -12, 1, L - 2, -12, TOOTH, "Head")
    m.box(0, L - 4, -12, 0, L - 2, -12, FUR_D, "Head")
    m.carve(-6, L + 14, -10, -5, L + 15, -9)
    # ---- a crown of bones between the ears, a little skull at its front ----
    m.box(-2, L + 9, -10, 2, L + 9, -6, STRING, "Head")
    m.carve(-1, L + 9, -9, 1, L + 9, -7)
    for (x, z, h) in ((-2, -10, 3), (2, -10, 3), (-2, -6, 4), (2, -6, 4), (0, -6, 5), (-2, -8, 4), (2, -8, 4)):
        m.box(x, L + 10, z, x, L + 9 + h, z, BONE, "Head")
    m.box(-2, L + 9, -12, 2, L + 12, -11, BONE, "Head")                 # the skull
    m.box(-1, L + 13, -12, 1, L + 13, -11, BONE, "Head")
    for x in (-1, 1):
        m.box(x, L + 11, -12, x, L + 11, -12, SOCKET, "Head")            # its eye holes
    m.box(0, L + 10, -12, 0, L + 10, -12, SOCKET, "Head")               # and nose
    m.box(-2, L + 9, -12, 2, L + 9, -12, BONE_D, "Head")                 # its teeth
    # ---- a tattered crimson cape over his back, hanging down both sides ----
    for z in range(-5, 7):
        part = "UpperTorso" if z <= 0 else "LowerTorso"
        m.box(-4, L + 8, z, 4, L + 8, z, CAPE, part)
        low = L + 1 + (z * 5) % 3                                        # a ragged hem
        for s in (1, -1):
            m.box(5 * s, low, z, 5 * s, L + 8, z, CAPE, part)
    for x in (-4, -3, 3, 4):
        m.box(x, L + 3 + (x % 2), 7, x, L + 7, 7, CAPE_D, "LowerTorso")  # the hem behind, clear of the tail
    m.box(-5, L + 8, -6, 5, L + 8, -6, GOLD, "UpperTorso")               # a gold clasp-band at the collar
    # ---- a necklace of bones under his chin with a little skull in the middle ----
    m.box(-4, L - 2, -7, 4, L - 2, -7, STRING, "Head")
    for x in (-4, -2, 2, 4):
        m.box(x, L - 3, -7, x, L - 3, -7, BONE, "Head")
    m.box(-1, L - 5, -7, 1, L - 3, -7, BONE, "Head")
    for x in (-1, 1):
        m.box(x, L - 4, -7, x, L - 4, -7, SOCKET, "Head")
    # ---- a gold ring round the tail ----
    pink = BOG[R.PINK]
    m.box(-2, L + 4, 10, 2, L + 8, 10, GOLD, "Tail")
    m.box(-1, L + 5, 10, 1, L + 7, 10, pink, "Tail")
    m.neon = {EYE}
    m._greedy_cache = None
    return m
