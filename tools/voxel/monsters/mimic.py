from vox import Monster

WOOD, WOOD_D, METAL, METAL_D = "#b5733a", "#8a5428", "#7d8590", "#5d646e"
GOLD, GOLD_D, MAW, MAW_D = "#f2b632", "#c88a1a", "#8a1f2a", "#5a1018"
TOOTH, TONGUE, TONGUE_D = "#f3e3b0", "#f07a9a", "#d0507a"


def build():
    m = Monster("Mimic", rig="Hop", height=3.6)
    # chest base (UpperTorso) with metal corner bands and rim
    m.box(0, 0, -6, 7, 7, 6, WOOD, "UpperTorso")
    m.box(0, 3, -6, 6, 3, -6, WOOD_D, "UpperTorso")                 # plank line
    m.box(7, 0, -6, 7, 7, -6, METAL, "UpperTorso")                   # front corner band
    m.box(7, 0, 6, 7, 7, 6, METAL, "UpperTorso")                     # back corner band
    m.box(0, 7, -6, 7, 7, 6, METAL, "UpperTorso")                    # top rim
    m.box(0, 0, -6, 7, 0, 6, METAL_D, "UpperTorso")                  # bottom band
    m.carve(0, 5, -5, 6, 7, 5)                                       # hollow mouth
    m.box(0, 4, -5, 6, 4, 5, MAW, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    # lid (Head) flung open and leaning back in two steps; hinge at the back of the rim
    m.box(0, 8, 3, 7, 11, 7, WOOD, "Head")
    m.box(0, 12, 5, 7, 15, 9, WOOD, "Head")
    m.box(0, 16, 6, 7, 16, 9, WOOD, "Head")                           # top edge
    m.box(0, 16, 7, 7, 16, 7, WOOD_D, "Head")
    m.box(7, 16, 6, 7, 16, 9, METAL, "Head")
    m.carve(0, 8, 7, 7, 8, 7); m.carve(0, 15, 9, 7, 15, 9)           # rounded barrel back
    m.box(0, 9, 3, 5, 11, 3, MAW_D, "Head")                           # inside of the lid
    m.box(0, 12, 4, 5, 15, 5, MAW_D, "Head")
    m.box(7, 8, 6, 7, 15, 6, METAL, "Head")                           # side band
    # pointed teeth hanging from the lid's top edge
    for x, y in ((1, 12), (4, 13)):
        m.box(x, y, 3, x + 1, 15, 3, TOOTH, "Head")
    m.pivot("Head", 0.5, 8, 7.5)
    m.mirror_x()
    # gold latch on the lid top
    m.box(-1, 15, 5, 1, 17, 6, GOLD, "Head")
    m.box(0, 15, 5, 0, 15, 5, GOLD_D, "Head")
    # small lower teeth on the front rim
    m.box(-5, 8, -6, -5, 8, -6, TOOTH, "UpperTorso"); m.box(4, 8, -6, 4, 8, -6, TOOTH, "UpperTorso")
    # tongue lolling out over the front edge
    m.box(-3, 5, -4, 0, 6, 1, TONGUE, "UpperTorso")
    m.box(-3, 7, -7, 0, 7, -4, TONGUE, "UpperTorso")
    m.box(-3, 2, -7, 0, 6, -7, TONGUE, "UpperTorso")
    m.box(-2, 3, -7, -1, 5, -7, TONGUE_D, "UpperTorso")
    return m
