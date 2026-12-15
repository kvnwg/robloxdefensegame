from vox import Monster
from monsters._group_E import rsq

GOLD, GOLD_D, TAN = "#f2b83a", "#d99a22", "#e6c27a"
WHITE, EYE, LID = "#ffffff", "#1e1a24", "#6a4320"
RED, PINK = "#d6402e", "#f08a9a"


def build():
    m = Monster("Octopus", rig="Walk", height=4.0, notes="Gold octopus, 8 tentacles sprawl on the ground (arms = front four, legs = back four)")
    # body skirt (LowerTorso) and round head/mantle (UpperTorso)
    rsq(m, 0, 2, 3, GOLD_D, "LowerTorso", ch=0)
    rsq(m, 3, 3, 4, GOLD, "UpperTorso", ch=1)
    rsq(m, 4, 5, 5, GOLD, "UpperTorso", ch=1)
    rsq(m, 6, 10, 6, GOLD, "UpperTorso", ch=2)
    rsq(m, 11, 12, 5, TAN, "UpperTorso", ch=2)
    rsq(m, 13, 13, 4, TAN, "UpperTorso", ch=1)
    rsq(m, 14, 14, 2, TAN, "UpperTorso", ch=0)
    # face: big sleepy eyes (white, black pupil, heavy brown lid), red dot, cheeks, mouth
    m.face(-4, 6, -1, 8, WHITE); m.face(1, 6, 4, 8, WHITE)
    m.face(-2, 6, -1, 7, EYE); m.face(1, 6, 2, 7, EYE)
    m.face(-4, 9, -1, 9, LID); m.face(1, 9, 4, 9, LID)
    m.face(0, 10, 0, 10, RED)
    m.face(-1, 4, 1, 4, RED)

    # tentacles (right half, mirrored): root 2x2 out from the body, curl sideways, tip lifts up
    def tent(part, root, curl, tip):
        m.box(*root, GOLD, part); m.box(*curl, GOLD_D, part); m.box(*tip, GOLD_D, part)
    tent("RightUpperArm", (1, 0, -10, 2, 1, -4), (3, 0, -12, 6, 1, -11), (6, 0, -13, 7, 2, -13))
    tent("RightUpperArm", (4, 0, -3, 10, 1, -2), (10, 0, -7, 11, 1, -4), (12, 0, -8, 12, 2, -7))
    tent("RightUpperLeg", (4, 0, 1, 10, 1, 2), (10, 0, 3, 11, 1, 6), (12, 0, 7, 12, 2, 8))
    tent("RightUpperLeg", (1, 0, 4, 2, 1, 10), (3, 0, 11, 6, 1, 12), (6, 0, 13, 7, 2, 13))
    m.mirror_x()
    m.pivot("RightUpperArm", 3.5, 2, -3.5); m.pivot("LeftUpperArm", -2.5, 2, -3.5)
    m.pivot("RightUpperLeg", 3.5, 2, 3.5); m.pivot("LeftUpperLeg", -2.5, 2, 3.5)
    m.pivot("LowerTorso", 0.5, 1.5, 0.5)
    m.pivot("UpperTorso", 0.5, 3, 0.5)
    return m
