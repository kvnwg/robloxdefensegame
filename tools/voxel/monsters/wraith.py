from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

HOOD, HOOD_D = "#4b3765", "#33284a"
ROBE, ROBE_D = "#3b3352", "#2b2540"
VOID, GLOW, TATTER = "#110d18", "#7cf0a8", "#5a3292"
BONE = "#d9d0b0"


def build():
    m = Monster("Wraith", rig="Float", height=6.0,
                notes="Neon: eyes, robe hem and lantern (#7cf0a8).")
    # wispy purple tatters below a glowing hem (LowerTorso)
    m.box(1, 0, -2, 1, 1, -2, TATTER, "LowerTorso")
    m.box(3, 1, -1, 3, 2, 1, TATTER, "LowerTorso")
    m.box(0, 1, 1, 2, 2, 2, TATTER, "LowerTorso")
    m.box(0, 2, -2, 2, 2, 0, TATTER, "LowerTorso")
    m.box(0, 3, -3, 4, 3, 2, GLOW, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 4, 0)
    # long dark robe, flaring at the bottom, broad shoulders
    m.box(0, 4, -4, 5, 6, 4, ROBE, "UpperTorso")
    m.box(0, 7, -4, 4, 13, 3, ROBE, "UpperTorso")
    m.box(0, 12, -4, 5, 15, 3, ROBE, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 4, 0)
    # big hanging sleeves with bony clawed hands
    m.box(6, 8, -3, 8, 15, 2, ROBE_D, "RightUpperArm")
    m.box(6, 6, -2, 8, 7, 1, BONE, "RightUpperArm")
    m.box(6, 5, -2, 6, 5, -2, BONE, "RightUpperArm"); m.box(8, 5, -2, 8, 5, -2, BONE, "RightUpperArm")
    m.pivot("RightUpperArm", 7.5, 15, -0.5)
    m.mirror_x()
    m.pivot("LeftUpperArm", -6.5, 15, -0.5)
    m.face(0, 4, 0, 13, ROBE_D)                                     # robe front seam
    # deep rounded hood draping onto the shoulders
    octo(m, 16, 16, 6, 3, HOOD_D, "Head", hz=4)
    octo(m, 17, 21, 5, 2, HOOD, "Head", hz=5, cz=-1)
    octo(m, 22, 23, 4, 2, HOOD, "Head", hz=4, cz=0)
    m.pivot("Head", 0.5, 16, 0)
    # void face inside the hood with green eyes
    m.carve(-2, 16, -6, 2, 21, -4)
    m.box(-2, 16, -3, 2, 21, -3, VOID, "Head")
    m.box(-2, 19, -4, -2, 20, -4, GLOW, "Head"); m.box(2, 19, -4, 2, 20, -4, GLOW, "Head")
    # hood point flopping back
    m.box(-1, 24, 1, 1, 24, 3, HOOD, "Head")
    m.box(-1, 25, 3, 0, 25, 5, HOOD_D, "Head")
    # green lantern hanging from the right hand
    m.box(7, 4, -2, 7, 4, -2, HOOD_D, "RightUpperArm")
    m.box(6, 0, -3, 8, 2, -1, GLOW, "RightUpperArm")
    m.box(6, 3, -3, 8, 3, -1, HOOD_D, "RightUpperArm")
    m.neon = {"#7cf0a8"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
