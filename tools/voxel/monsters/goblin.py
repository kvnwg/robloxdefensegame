from vox import Monster
from monsters._group_goblinoid import (GOB_SKIN_D, GOB_ARM, goblin_head, goblin_ear, mirror_pivots)

PANTS, TUNIC = "#613e22", "#915a37"
STRAP, GOLD = "#b8832a", "#f0b43c"
STEEL, HILT = "#b4bccb", "#4a2c17"
HAIR, HAIR_D = "#5e3a20", "#4a2c17"


def build():
    m = Monster("Goblin", rig="Walk", height=4.5)
    # legs: dark brown pants, green bare feet poking forward
    m.box(1, 1, -1, 3, 3, 1, PANTS, "RightUpperLeg")
    m.box(1, 0, -2, 3, 0, 1, GOB_SKIN_D, "RightUpperLeg")
    mirror_pivots(m, "RightUpperLeg", 2.5, 4, 0.5)
    # tunic: skirt (LowerTorso) a little wider than the chest
    m.box(-5, 4, -3, 5, 5, 2, TUNIC, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5, 0.5)
    m.box(-4, 6, -2, 4, 10, 2, TUNIC, "UpperTorso")
    m.box(-6, 10, -1, 6, 10, 1, TUNIC, "UpperTorso")               # shoulders under the head
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # arms hang clear of the head (x 7..8), darker green with darker hands
    m.box(7, 5, -1, 8, 10, 1, GOB_ARM, "RightUpperArm")
    m.box(7, 5, -1, 8, 6, 1, GOB_SKIN_D, "RightUpperArm")
    mirror_pivots(m, "RightUpperArm", 8, 11, 0.5)
    # head, ears, topknot (a bun with a tuft set back on top)
    goblin_head(m, 11)
    goblin_ear(m, 7, 16, -1)
    m.box(-2, 23, -2, 2, 24, 1, HAIR, "Head")
    m.box(-1, 25, -1, 1, 25, 1, HAIR_D, "Head")
    m.mirror_x(parts={"RightUpperLeg", "RightUpperArm", "RightEar"})
    # right arm: leather bracer, dagger pointing forward from the fist
    m.box(7, 7, -1, 8, 8, 1, STRAP, "RightUpperArm")
    m.box(7, 5, -2, 8, 6, -2, HILT, "RightUpperArm")
    m.box(8, 5, -6, 8, 6, -3, STEEL, "RightUpperArm")
    # strap from the right shoulder to the left hip (three steps) holding a gold pouch on the left hip
    for (x0, x1, y) in ((2, 4, 9), (-1, 1, 8), (-4, -2, 7)):
        m.face(x0, y, x1, y + 1, STRAP)
    m.box(-6, 3, -3, -4, 4, -2, GOLD, "LowerTorso")
    return m
