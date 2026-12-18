"""Magma Crab (Volcano boss, wave 50; shielded, it slams): the Crab (crab.py) carrying a volcano. A crust of cooled
magma (dark red-brown) with molten lava glowing at the shell's rim, a volcano of grey basalt on its back with a
glowing crater and lava running down its sides, crusted pincers with molten jaws and ashy tops, glowing eyes and a
burning grin. Same body, legs and pincers as the crab, at boss height with a lava glow, and nothing like the Ocean
world's pink Coral Colossus (the same crab).

The volcano is grey on a red-brown crab so it reads as a volcano on its back (all grey, the crab and the volcano ran
together into a pile of rocks and its eyes vanished against it).

Neon (m.neon): LAVA (rim, lava runs, jaws, grin), HOT (crater, eyes)."""
import kits
from monsters import crab as C
from monsters._group_D import octo

kits.KITS.setdefault("crab_magma", dict(kits.KITS["crab"], Height=kits.BOSS_HEIGHT, Glow="#ff6a1e"))

CRUST, CRUST_D, CRUST_L = "#6a3a32", "#4e2a26", "#82483c"     # shell, lower shell, pincers
LEG = "#4a2824"
ASH = "#9a7a6e"                                                  # the pincers' tops
ROCK, ROCK_L = "#4e4448", "#665a5e"                              # the volcano
LAVA, HOT = "#ff6a1e", "#ffd36a"
PUPIL = "#1c1a22"

CONE_Z = 2        # the volcano sits towards the back of the shell, behind the eyestalks


def build():
    m = C.build()
    m.name, m.height, m.boss = "CrabMagma", kits.BOSS_HEIGHT, True
    m.notes = "Magma Crab: the crab with a basalt shell, a volcano on its back and molten pincers."
    cmap = {C.SHELL: CRUST, C.SHELL_D: CRUST_D, C.LEG: LEG, C.TIP: ASH, C.WHITE: HOT, C.MOUTH: LAVA}
    for k, (c, p) in list(m.v.items()):
        nc = cmap.get(c, c)
        if p in ("RightUpperArm", "LeftUpperArm") and c == C.SHELL:
            nc = CRUST_L                                         # pincers a shade lighter than the shell
        m.v[k] = (nc, p)
    # molten rim: the bottom layer of the upper shell glows all round
    for k, (c, p) in list(m.v.items()):
        if k[1] == 4 and p == "UpperTorso":
            m.v[k] = (LAVA, p)
    # molten jaws: the hinge line of each pincer glows
    for k, (c, p) in list(m.v.items()):
        if p in ("RightUpperArm", "LeftUpperArm") and k[1] == 5 and abs(k[0]) >= 9:
            m.v[k] = (LAVA, p)
    # the volcano on its back: a broad stepped cone of basalt, a lighter rim, a glowing crater with lava bubbling up
    for (y0, y1, r, rz, c) in ((9, 9, 6, 4, ROCK), (10, 11, 5, 3, ROCK), (12, 13, 3, 2, ROCK), (14, 14, 2, 1, ROCK_L)):
        octo(m, 0, CONE_Z, y0, y1, r, c, "UpperTorso", rz=rz)
    m.box(-1, 14, CONE_Z - 1, 1, 14, CONE_Z + 1, HOT, "UpperTorso")
    m.box(0, 15, CONE_Z, 0, 15, CONE_Z, HOT, "UpperTorso")
    # lava running down its right, left and back slopes (the front stays clear behind the eyes): in each layer the
    # outermost voxel of the cone in that direction
    for (dx, dz) in ((1, 0.15), (-1, 0.35), (0.1, 1)):
        for y in range(14, 8, -1):
            run = [k for k in ((round(dx * t), y, CONE_Z + round(dz * t)) for t in range(12))
                   if k in m.v and m.v[k][1] == "UpperTorso"]
            if run:
                m.v[run[-1]] = (LAVA, "UpperTorso")
    # glowing eyes keep their dark pupils
    m.face(-3, 11, -2, 12, PUPIL); m.face(2, 11, 3, 12, PUPIL)
    m.neon = {LAVA, HOT}
    return m
