from vox import Monster
from monsters._group_D import octo

SHELL, SHELL_D = "#e2593a", "#b83b2c"
LEG, TIP, WHITE, PUPIL, MOUTH = "#a52f2a", "#efe3c4", "#f4f0e6", "#1c1a22", "#5a1a1e"


def build():
    m = Monster("Crab", rig="Walk", height=3.5)
    # wide flat shell
    octo(m, 0, 0, 2, 3, 6, SHELL_D, "LowerTorso", rz=4)
    octo(m, 0, 0, 4, 7, 7, SHELL, "UpperTorso", rz=5)
    octo(m, 0, 0, 8, 8, 5, SHELL, "UpperTorso", rz=3)
    m.pivot("LowerTorso", 0.5, 3, 0.5)
    m.pivot("UpperTorso", 0.5, 4, 0.5)
    # tall eyestalks with big eyes
    m.box(2, 9, -2, 2, 10, -2, SHELL_D, "Head")
    m.box(1, 11, -3, 3, 13, -2, WHITE, "Head")
    m.pivot("Head", 0.5, 9, -1.5)
    # chunky dark legs, three per side, bent out and down toward the back
    for z in (-2, 1, 4):
        m.box(7, 3, z, 9, 5, z + 1, LEG, "RightUpperLeg")
        m.box(10, 0, z, 11, 4, z + 1, LEG, "RightUpperLeg")
    m.pivot("RightUpperLeg", 7, 4, 1.5)
    # arm (dark) out to the side, big orange pincer with a cream top
    m.box(7, 5, -5, 9, 6, -3, LEG, "RightUpperArm")
    m.box(9, 3, -10, 14, 4, -3, SHELL, "RightUpperArm")      # lower jaw
    m.box(9, 5, -5, 14, 5, -3, SHELL, "RightUpperArm")       # hinge
    m.box(9, 6, -10, 14, 7, -3, SHELL, "RightUpperArm")      # upper jaw
    m.box(9, 8, -9, 14, 8, -5, TIP, "RightUpperArm")
    m.pivot("RightUpperArm", 7.5, 6, -3)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -6, 4, 1.5)
    m.pivot("LeftUpperArm", -6.5, 6, -3)
    # pupils and a smile
    m.face(-3, 11, -2, 12, PUPIL); m.face(2, 11, 3, 12, PUPIL)
    m.face(-2, 5, 2, 5, MOUTH); m.face(-3, 6, -3, 6, MOUTH); m.face(3, 6, 3, 6, MOUTH)
    return m
