"""Grizzly Alpha (Grasslands boss, wave 50; docs/design-review/monster-variety/PLAN.md): the Grizzly Brute (cave_bear.py)
as the old leader of the wood, armoured for war. Same body and walk as the bear, with what makes it the alpha at
boss size: near-black fur (the Brute is mid brown) with a silver-grey hump and mane down its back, a scar by one
eye, glowing amber eyes, an iron war plate with a spike on its forehead, big spiked iron pauldrons on its shoulders,
iron bands on its forearms and big white claws.
"""
import kits
from vox import Monster
from monsters import cave_bear as B

kits.KITS.setdefault("bear_alpha", dict(kits.KITS["cave_bear"], Height=kits.BOSS_HEIGHT, Glow="#ff8a2a"))

FUR, FUR_D = "#4e3629", "#3a271e"                   # near-black brown
SILVER, SILVER_D = "#c2bbb0", "#9c958a"             # silverback hump and mane
MUZZLE = "#c9b08a"
SCAR = "#e2a0a0"
EYE = "#ffb02a"                                     # Neon
IRON, IRON_D, IRON_L = "#6a7180", "#4c525e", "#8f97a6"
SPIKE, CLAW = "#d8dde4", "#f4efe2"
L = B.L


def build():
    m = B.build()
    m.name, m.boss, m.height = "BearAlpha", True, kits.BOSS_HEIGHT
    m.notes = "Grizzly Alpha: near-black bear, silver hump, scar, iron war plate, spiked pauldrons, white claws."
    for k, (c, p) in list(m.v.items()):
        if c == B.FUR:
            m.v[k] = (FUR, p)
        elif c == B.FUR_D:
            m.v[k] = (FUR_D, p)
        elif c == B.FUR_L:
            m.v[k] = (SILVER, p)
        elif c == B.TAN:
            m.v[k] = (MUZZLE, p)
        elif c in (B.EYE, "#ffffff"):
            m.v[k] = (EYE, p)
    # ---- silverback: the hump and a mane down the back to the rump ----
    m.box(-4, L + 10, -7, 4, L + 10, 3, SILVER_D, "UpperTorso")
    m.box(-3, L + 11, -6, 3, L + 11, 0, SILVER, "UpperTorso")
    m.box(-2, L + 10, 4, 2, L + 10, 7, SILVER_D, "LowerTorso")
    m.box(-1, L + 12, -5, 1, L + 12, -2, SILVER, "UpperTorso")
    # ---- scar down over the left eye (-X), and the right ear torn ----
    m.face(-5, L + 12, -5, L + 12, SCAR)
    m.face(-2, L + 10, -2, L + 11, SCAR)
    m.face(-3, L + 9, -3, L + 9, SCAR)
    m.carve(5, L + 17, -12, 5, L + 17, -11)
    # ---- iron war plate on the brow above the eyes, a spike rising from it, rivets ----
    m.box(-3, L + 14, -15, 3, L + 15, -15, IRON, "Head")
    m.box(-2, L + 16, -14, 2, L + 16, -11, IRON, "Head")
    m.box(0, L + 16, -15, 0, L + 18, -15, SPIKE, "Head")
    m.box(0, L + 19, -14, 0, L + 19, -14, SPIKE, "Head")
    for x in (-2, 2):
        m.box(x, L + 14, -16, x, L + 14, -16, IRON_L, "Head")
    # ---- big spiked iron pauldrons over the shoulders, iron bands round the forearms ----
    for s in (1, -1):
        m.box(6 * s, L + 3, -8, 6 * s, L + 9, -1, IRON, "UpperTorso")
        m.box(5 * s, L + 10, -8, 6 * s, L + 10, -1, IRON, "UpperTorso")
        m.box(4 * s, L + 11, -7, 5 * s, L + 11, -2, IRON, "UpperTorso")
        m.box(6 * s, L + 3, -8, 6 * s, L + 3, -1, IRON_D, "UpperTorso")
        m.box(7 * s, L + 5, -7, 7 * s, L + 5, -7, IRON_L, "UpperTorso")
        m.box(7 * s, L + 5, -2, 7 * s, L + 5, -2, IRON_L, "UpperTorso")
        for (y, z) in ((L + 8, -6), (L + 8, -3)):
            m.box(7 * s, y, z, 8 * s, y, z, SPIKE, "UpperTorso")
        for z in (-6, -3):
            m.box(6 * s, L + 11, z, 6 * s, L + 12, z, SPIKE, "UpperTorso")
            m.box(7 * s, L + 13, z, 7 * s, L + 13, z, SPIKE, "UpperTorso")
        part = "RightUpperArm" if s > 0 else "LeftUpperArm"
        m.box(1 * s, 3, -8, 6 * s, 4, -3, IRON, part)
        m.box(1 * s, 3, -8, 6 * s, 3, -3, IRON_D, part)
    # ---- big white claws on every paw ----
    for k, (c, p) in list(m.v.items()):
        if c == B.CLAW:
            m.v[k] = (CLAW, p)
            m._set(k[0], k[1], k[2] - 1, CLAW, p)
    m.neon = {EYE}
    m._greedy_cache = None
    return m
