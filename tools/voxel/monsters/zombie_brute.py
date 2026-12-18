"""Zombie Brute (Swamp boss, wave 70, Size 4.2; Slam, Enrage): the Bog Lurker zombie (zombie.py) grown into a hunched
hulk. The Lurker's green skin, blue overalls and brown hair, its mismatched stitched face (eyes glowing lime now), but
the proportions turned round: a small cube head sunk forward between huge shoulders, a hunch on its back with bones
breaking through, short thick legs, a thin left arm and a monstrous right arm ending in a fist the size of its head
(the slam), iron shackles on both wrists with broken chains, torn overalls with a patch, a spiked plate of scrap
iron strapped to its left shoulder and a seam of glowing stitches down the big arm. Boss height with a toxic glow;
walks like a heavy biped, the big arm swinging down.
"""
import kits
from vox import Monster

kits.KITS.setdefault("zombie_brute", dict(kits.BOSS_BIPED, Height=kits.BOSS_HEIGHT, Glow="#b8ff4a", ArmSwing=0.2,
                                          Joints=kits.merge(kits.arms(1.4, 0.8),
                                                            {"Root": dict(Roll=0.1, Lean=0.08)})))

GREEN, GREEN_D = "#a4b08c", "#7e8a68"          # the Lurker's green gone pallid (it reads on the moss)
BLUE, BLUE_D = "#4f87c8", "#3c6aa8"            # its overalls
BROWN, PATCH = "#6b3c20", "#9a5a32"
WHITE, BLACK = "#f0eee4", "#1c1a26"
EYE = "#c8ff4a"                                # Neon
BONE = "#e8e2c8"
IRON, IRON_D = "#6a7078", "#454a52"            # shackles and chains
WEED = "#3e5a2a"                               # swamp weed hanging off it


def build():
    m = Monster("ZombieBrute", rig="Walk", height=kits.BOSS_HEIGHT, boss=True,
                notes="Zombie Brute: the Bog Lurker as a hunched hulk with a giant right fist and broken shackles.")
    # ---- short thick legs in torn blue trousers, big brown shoes ----
    m.box(2, 2, -3, 6, 8, 2, BLUE_D, "RightUpperLeg")
    m.box(2, 0, -5, 6, 1, 2, BROWN, "RightUpperLeg")
    m.box(-6, 2, -3, -2, 8, 2, BLUE_D, "LeftUpperLeg")
    m.box(-6, 0, -5, -2, 1, 2, BROWN, "LeftUpperLeg")
    m.box(-6, 2, -3, -5, 3, -3, GREEN, "LeftUpperLeg")            # a bare shin through a tear
    m.pivot("RightUpperLeg", 4.5, 9, -0.5)
    m.pivot("LeftUpperLeg", -3.5, 9, -0.5)
    # ---- hips ----
    m.box(-7, 9, -3, 7, 10, 3, BLUE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 9.5, 0.5)
    # ---- a massive chest in blue overalls, huge green shoulders, a hunch on the back ----
    m.box(-8, 11, -4, 8, 18, 4, BLUE, "UpperTorso")
    m.box(-10, 17, -4, 10, 22, 4, GREEN, "UpperTorso")            # shoulders
    m.box(-7, 19, 2, 7, 24, 6, GREEN, "UpperTorso")               # the hunch
    m.box(-5, 25, 3, 4, 25, 5, GREEN, "UpperTorso")
    m.box(-5, 17, -5, 5, 18, -5, BLUE, "UpperTorso")              # the bib's top edge
    for x in (-4, 4):
        m.box(x, 19, -5, x, 22, -5, BLUE_D, "UpperTorso")         # straps over the shoulders
        m.box(x, 22, -4, x, 22, 4, BLUE_D, "UpperTorso")
    m.box(-3, 13, -5, -1, 15, -5, PATCH, "UpperTorso")            # a patch on the bib
    m.box(2, 11, -5, 3, 11, -5, GREEN_D, "UpperTorso")            # a tear at the bottom
    for (x, y, z) in ((0, 26, 4), (-3, 26, 4), (3, 25, 3), (2, 24, 6), (-2, 23, 6)):
        m.box(x, y, z, x, y + 1, z, BONE, "UpperTorso")           # bones breaking through the hunch
    m.box(-5, 22, -5, 5, 23, 1, IRON, "UpperTorso")               # an iron collar round the neck,
    for (x, y) in ((1, 21), (1, 19), (2, 17), (2, 15)):
        m.box(x, y, -6, x, y + 1, -6, IRON_D, "UpperTorso")       # its broken chain down the chest
    for (x, z, y0) in ((11, -2, 16), (11, 1, 18), (-11, 2, 17), (-11, -3, 19)):
        m.box(x, y0, z, x, 22, z, WEED, "UpperTorso")             # swamp weed hanging off the shoulders
    for (x, z, y0) in ((6, -5, 15), (-7, 3, 18)):
        m.box(x, y0, z, x, 18, z, WEED, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 11, 0.5)
    # ---- a small cube head sunk forward between the shoulders ----
    m.box(-4, 19, -10, 4, 27, -3, GREEN, "Head")
    m.pivot("Head", 0.5, 21, -4)
    # face: mismatched glowing eyes, crooked mouth with teeth, forehead stitches, brown hair tufts
    m.face(-3, 23, -1, 24, EYE)
    m.face(2, 23, 2, 24, EYE)
    m.face(1, 25, 3, 25, GREEN_D)
    m.face(-3, 20, 3, 21, BLACK)
    for x in (-2, 0, 2):
        m.face(x, 21, x, 21, WHITE)
    m.face(1, 20, 1, 20, WHITE)
    for x in (-2, 0):
        m.face(x, 26, x, 27, BLACK)
    m.box(-3, 28, -8, -1, 28, -6, BROWN, "Head")
    m.box(1, 28, -6, 3, 29, -5, BROWN, "Head")
    # ---- the monstrous right arm hanging to the ground, a fist as big as the head ----
    m.box(11, 13, -3, 15, 22, 3, GREEN, "RightUpperArm")          # upper arm
    m.box(11, 7, -4, 16, 12, 3, GREEN_D, "RightUpperArm")         # forearm
    m.box(10, 0, -7, 17, 6, 3, GREEN, "RightUpperArm")            # fist
    for x in (12, 15):
        m.box(x, 1, -7, x, 5, -7, GREEN_D, "RightUpperArm")       # between the fingers
    m.box(10, 6, -7, 17, 6, -6, GREEN_D, "RightUpperArm")         # knuckles
    m.box(9, 2, -6, 9, 4, -3, GREEN_D, "RightUpperArm")           # thumb
    m.box(10, 7, -5, 17, 8, 4, IRON, "RightUpperArm")             # shackle
    m.box(18, 7, -1, 18, 8, 0, IRON_D, "RightUpperArm")
    for (x, y) in ((19, 6), (19, 4), (20, 3), (20, 1)):
        m.box(x, y, -1, x, y + 1, -1, IRON_D, "RightUpperArm")    # a broken chain hanging off it
    m.face(13, 14, 13, 20, EYE)                                   # a seam of glowing stitches down the big arm,
    for y in (15, 18):
        m.face(12, y, 12, y, GREEN_D)                             # crossed by dark stitches
        m.face(14, y, 14, y, GREEN_D)
    m.pivot("RightUpperArm", 13, 21, 0)
    # ---- the thin left arm, its own shackle and chain ----
    m.box(-12, 12, -2, -10, 21, 1, GREEN, "LeftUpperArm")
    m.box(-12, 6, -3, -10, 11, 1, GREEN_D, "LeftUpperArm")        # dangling hand
    m.box(-13, 9, -3, -9, 10, 2, IRON, "LeftUpperArm")
    for (x, y) in ((-14, 8), (-14, 6), (-15, 5)):
        m.box(x, y, 0, x, y + 1, 0, IRON_D, "LeftUpperArm")
    # a spiked plate of scrap iron strapped over the left shoulder
    m.box(-14, 22, -4, -9, 23, 3, IRON, "LeftUpperArm")
    m.box(-14, 21, -4, -14, 21, 3, IRON_D, "LeftUpperArm")         # its rolled edge
    m.box(-13, 22, -5, -10, 22, -5, IRON_D, "LeftUpperArm")
    for z in (-2, 1):
        m.box(-12, 24, z, -11, 25, z + 1, IRON_D, "LeftUpperArm")  # spikes
        m.box(-12, 26, z, -12, 27, z, BONE, "LeftUpperArm")        # tipped with bone
    m.box(-9, 19, -1, -9, 23, 0, BROWN, "LeftUpperArm")            # the strap
    m.pivot("LeftUpperArm", -11, 21, -0.5)
    m.neon = {EYE}
    return m
