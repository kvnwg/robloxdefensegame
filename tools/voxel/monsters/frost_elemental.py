from monsters._group_C import CMonster as Monster

PALE, PALE_L = "#a9c6e4", "#d8e6f2"
CHEST = "#8db8e6"
BLUE, BLUE_D, BLUE_DD = "#5f9ee2", "#3f7ccc", "#2c5fa8"
ICE, ICE_W = "#7fe6ff", "#e8f6ff"
EYE = "#8ff0ff"


def build():
    m = Monster("FrostElemental", rig="Walk", height=5.5,
                notes="Neon: chest gem, eyes and ice crystals (#7fe6ff/#c4ecff).")
    # stubby legs with chunky dark feet
    m.box(1, 0, -3, 3, 1, 1, BLUE_D, "RightUpperLeg")
    m.box(1, 2, -2, 3, 5, 1, BLUE, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2.5, 6, -0.5)
    # hips + chest block
    m.box(0, 6, -2, 3, 7, 2, BLUE, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 7, 0.5)
    m.box(0, 8, -2, 4, 14, 2, CHEST, "UpperTorso")
    m.box(0, 14, -2, 3, 14, 2, PALE, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 8, 0.5)
    # blocky head
    m.box(0, 15, -3, 3, 20, 2, PALE, "Head")
    m.box(0, 20, -3, 2, 20, 2, PALE_L, "Head")
    m.pivot("Head", 0.5, 15, 0.5)
    # crystal crown (Head)
    m.box(2, 21, -1, 2, 23, 0, ICE, "Head")
    m.box(3, 21, 0, 3, 22, 1, PALE, "Head")
    m.box(0, 21, -1, 0, 26, -1, ICE_W, "Head")
    m.box(0, 21, 1, 0, 23, 1, ICE, "Head")
    m.box(1, 21, 0, 1, 24, 0, ICE, "Head")
    # long arms with heavy ice fists
    m.box(5, 11, -2, 7, 14, 1, BLUE, "RightUpperArm")
    m.box(5, 6, -2, 7, 10, 1, BLUE, "RightUpperArm")
    m.box(5, 2, -3, 8, 5, 1, BLUE_D, "RightUpperArm")
    m.box(5, 2, -3, 8, 2, 1, BLUE_DD, "RightUpperArm")
    # ice shards rising from the back of each shoulder
    m.box(6, 15, 0, 8, 16, 1, PALE_L, "RightUpperArm")
    m.box(7, 17, 0, 9, 18, 1, ICE, "RightUpperArm")
    m.box(8, 19, 0, 10, 20, 0, ICE, "RightUpperArm")
    m.box(9, 21, 0, 10, 22, 0, ICE_W, "RightUpperArm")
    m.pivot("RightUpperArm", 6.5, 14, -0.5)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -1.5, 6, -0.5)
    m.pivot("LeftUpperArm", -5.5, 14, -0.5)
    # face: glowing visor eyes under dark brows, small mouth, chest diamond
    m.face(-3, 17, -1, 18, EYE); m.face(1, 17, 3, 18, EYE)
    m.face(-3, 19, -1, 19, BLUE_DD); m.face(1, 19, 3, 19, BLUE_DD)
    m.face(-1, 17, -1, 17, BLUE_DD); m.face(1, 17, 1, 17, BLUE_DD)
    m.face(-1, 16, 1, 16, BLUE_DD)
    m.face(-1, 10, 1, 12, ICE); m.face(0, 9, 0, 13, ICE); m.face(-2, 11, 2, 11, ICE)
    m.neon = {"#7fe6ff", "#8ff0ff"}  # glowing details (Roblox Neon)
    return m
