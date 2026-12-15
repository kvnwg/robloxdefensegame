from vox import Monster
from monsters._group_C import octo

RED, RED_D = "#c23a26", "#9a2a1c"
ROCK, ROCK_L, RIM = "#55565a", "#6e6f72", "#26222c"
LAVA, LAVA_Y = "#ffa526", "#ffd23f"
EYE = "#1e1a24"


def build():
    m = Monster("SlimeMagma", rig="Hop", height=3.6,
                notes="Neon: lava cracks + flame (#ffa526/#ffd23f) and eye glints.")
    # red jelly body (bulging middle), dark base
    octo(m, 0, 0, 5, 3, RED_D)
    octo(m, 1, 6, 6, 3, RED)
    # black rim + grey stepped rock crust
    octo(m, 7, 7, 6, 3, RIM)
    octo(m, 8, 8, 5, 3, ROCK)
    octo(m, 9, 9, 4, 2, ROCK)
    octo(m, 10, 10, 2, 1, ROCK_L)
    # lava cracks: short glowing streaks lying on the crust steps, dripping over the rim
    for (a0, b0) in [((-5, 8, -1), (-4, 8, -1)), ((-3, 9, -2), (-2, 9, -2)), ((4, 8, 1), (5, 8, 1)),
                     ((1, 9, -4), (1, 9, -3)), ((-2, 10, 2), (-2, 10, 3)), ((2, 10, 2), (3, 10, 2)),
                     ((0, 11, -2), (1, 11, -2))]:
        m.box(*a0, *b0, LAVA, "UpperTorso")
    m.box(1, 7, -6, 1, 8, -6, LAVA, "UpperTorso")     # crack spilling over the front rim
    m.box(-4, 6, -5, -4, 7, -5, LAVA, "UpperTorso")
    m.box(5, 2, -4, 5, 2, -2, LAVA, "UpperTorso")     # glowing seam on the side
    # face: dark eyes with lava glints, wide dark mouth
    m.face(1, 3, 2, 5, EYE); m.face(-2, 3, -1, 5, EYE)
    m.face(2, 5, 2, 5, LAVA_Y); m.face(-2, 5, -2, 5, LAVA_Y)
    m.face(-3, 2, 3, 2, EYE)
    # flame on top (Head so it bobs)
    m.box(-1, 11, -1, 0, 12, 0, LAVA, "Head")
    m.box(0, 13, -1, 0, 14, 0, LAVA, "Head")
    m.box(-1, 13, 0, -1, 13, 0, LAVA_Y, "Head")
    m.box(0, 12, -1, 0, 12, -1, LAVA_Y, "Head")
    m.pivot("Head", 0.5, 11, 0.5)
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    return m
