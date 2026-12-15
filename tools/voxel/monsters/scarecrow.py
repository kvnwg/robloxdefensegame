from vox import Monster
from monsters._group_E import rsq

WOOD, WOOD_D = "#8a5a32", "#6b4524"
SHIRT, SHIRT_D, PATCH = "#4f86c6", "#3d6ea8", "#d6402e"
STRAW, STRAW_D = "#f2c23a", "#d9a52a"
SACK, SACK_D, STITCH, TEETH = "#ecdcb4", "#d6c294", "#1e1a24", "#ffffff"
HAT, HAT_D, BAND = "#8a4e2a", "#6e3c20", "#c0392b"
CROW, BEAK = "#24212e", "#f2b632"


def build():
    m = Monster("Scarecrow", rig="Hop", height=5.5, notes="Scarecrow on a pole: burlap head, witch hat, straw hands, crow on the right arm")
    # pole and cross foot (LowerTorso)
    m.box(-3, 0, 0, 3, 0, 0, WOOD_D, "LowerTorso")
    m.box(0, 0, -3, 0, 0, 3, WOOD_D, "LowerTorso")
    m.box(-1, 1, -1, 1, 9, 0, WOOD, "LowerTorso")
    # straw skirt + blue shirt (UpperTorso)
    m.box(-4, 9, -3, 4, 9, 2, STRAW, "UpperTorso")
    m.box(-3, 8, -3, -2, 8, 2, STRAW_D, "UpperTorso"); m.box(2, 8, -3, 3, 8, 2, STRAW_D, "UpperTorso")
    m.box(-4, 10, -3, 4, 17, 2, SHIRT, "UpperTorso")
    # arms straight out (T pose) with straw hands
    m.box(5, 14, -2, 12, 17, 1, SHIRT, "RightUpperArm")
    m.box(13, 13, -2, 14, 17, 1, STRAW, "RightUpperArm")
    m.box(15, 14, -2, 15, 16, 1, STRAW_D, "RightUpperArm")
    m.box(13, 18, -1, 13, 18, 0, STRAW_D, "RightUpperArm")
    # burlap head with stitched face
    m.box(-4, 18, -4, 4, 25, 3, SACK, "Head")
    m.face(-3, 22, -1, 24, STITCH); m.face(1, 22, 3, 24, STITCH)
    m.face(-3, 19, 3, 20, STITCH)
    m.face(-2, 19, -2, 20, TEETH); m.face(0, 19, 0, 20, TEETH); m.face(2, 19, 2, 20, TEETH)
    # witch-style hat: wide brim, red band, pointed crown bent back
    rsq(m, 26, 26, 7, HAT_D, "Head", ch=2, rz=6, cz=0)
    rsq(m, 27, 27, 5, BAND, "Head", ch=1, rz=4, cz=0)
    m.box(-4, 28, -3, 4, 29, 3, HAT, "Head")
    m.box(-3, 30, -2, 3, 31, 3, HAT, "Head")
    m.box(-2, 32, -1, 2, 33, 3, HAT, "Head")
    m.box(-1, 34, 0, 1, 35, 3, HAT, "Head")
    m.box(0, 36, 2, 0, 37, 4, HAT_D, "Head")
    m.mirror_x()
    m.face(-3, 11, -2, 13, PATCH)
    # crow perched on the right arm (not mirrored)
    m.box(9, 18, -1, 12, 20, 1, CROW, "RightUpperArm")
    m.box(8, 21, -2, 10, 23, 0, CROW, "RightUpperArm")
    m.box(8, 21, -3, 9, 21, -3, BEAK, "RightUpperArm")
    m.box(8, 22, -3, 8, 22, -3, TEETH, "RightUpperArm")
    m.box(13, 19, -1, 13, 20, 1, CROW, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 15.5, -0.5); m.pivot("LeftUpperArm", -4, 15.5, -0.5)
    m.pivot("Head", 0.5, 18, 0)
    m.pivot("UpperTorso", 0.5, 9, 0)
    m.pivot("LowerTorso", 0.5, 5, 0)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
