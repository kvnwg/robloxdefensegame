from vox import Monster
from monsters._group_E import rsq

DARK, DARK_D = "#3b3354", "#2a2440"
BLUE, BLUE_D = "#4f8fd6", "#3a6fb4"
EYE = "#f2b632"
HORN = "#4d4470"


def build():
    m = Monster("RhinoBeetle", rig="Walk", height=4.5,
                notes="Dark beetle with a blue shell and a front horn; front legs = arms, back legs = legs, middle legs on UpperTorso")
    # abdomen under the shell (LowerTorso) and the blue wing cases domed over it
    m.box(-5, 4, 0, 5, 6, 10, DARK_D, "LowerTorso")
    rsq(m, 7, 11, 7, BLUE, "LowerTorso", ch=2, rz=6, cz=5)
    rsq(m, 12, 13, 6, BLUE, "LowerTorso", ch=2, rz=5, cz=5)
    m.paint(0, 8, -2, 0, 14, 12, BLUE_D)            # seam between the wing cases
    # big dark pronotum (UpperTorso)
    rsq(m, 4, 11, 6, DARK, "UpperTorso", ch=1, rz=3, cz=-3)
    rsq(m, 12, 12, 4, DARK, "UpperTorso", ch=1, rz=2, cz=-3)
    # round head with the rhino horn (Head)
    rsq(m, 3, 9, 4, DARK, "Head", ch=1, rz=3, cz=-9)
    m.box(-1, 9, -13, 1, 11, -10, HORN, "Head")        # horn base, thrust forward
    m.box(-1, 12, -14, 0, 15, -13, HORN, "Head")       # horn rising
    m.box(-1, 16, -13, 0, 17, -12, HORN, "Head")       # horn tip curling back
    m.face(2, 6, 3, 7, EYE)                            # yellow eye
    m.face(-3, 6, -2, 7, EYE)
    # legs (right side, mirrored): out and up from the body, then down to the ground
    def leg(part, z, dz):
        m.box(6, 7, z, 9, 8, z + 1, DARK, part)                 # femur up and out
        m.box(10, 2, z + dz, 11, 8, z + 1 + dz, DARK, part)     # knee + tibia
        m.box(11, 0, z + 2 * dz, 12, 1, z + 1 + 2 * dz, DARK_D, part)  # foot
    leg("RightUpperArm", -7, -1)
    leg("UpperTorso", -1, 0)
    leg("RightUpperLeg", 5, 1)
    m.mirror_x()
    m.pivot("RightUpperArm", 6, 8, -6); m.pivot("LeftUpperArm", -5, 8, -6)
    m.pivot("RightUpperLeg", 6, 8, 6); m.pivot("LeftUpperLeg", -5, 8, 6)
    m.pivot("Head", 0.5, 6, -6)
    m.pivot("UpperTorso", 0.5, 4, 0)
    m.pivot("LowerTorso", 0.5, 6, 3)
    return m
