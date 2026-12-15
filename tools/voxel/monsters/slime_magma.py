from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

RED, RED_D = "#c23a26", "#9a2a1c"
ROCK, ROCK_L, RIM = "#55565a", "#6e6f72", "#26222c"
LAVA, LAVA_Y, FLAME = "#ffa526", "#ffd23f", "#ffbb3d"
EYE = "#1e1a24"


def build():
    m = Monster("SlimeMagma", rig="Hop", height=3.6,
                notes="Neon: lava cracks + flame (#ffa526/#ffd23f) and eye glints.")
    # red jelly body (wide, bulging), dark base
    octo(m, 0, 1, 6, 3, RED_D)
    octo(m, 2, 6, 7, 4, RED)
    # black rim + grey stepped rock dome
    octo(m, 7, 7, 7, 4, RIM)
    octo(m, 8, 8, 6, 3, ROCK)
    octo(m, 9, 9, 5, 2, ROCK)
    octo(m, 10, 10, 3, 2, ROCK)
    # lava cracks painted into the crust steps and spilling over the rim
    for (a0, b0) in [((-6, 8, -1), (-4, 8, -1)), ((4, 8, 1), (6, 8, 1)), ((-1, 9, -5), (1, 9, -5)),
                     ((-2, 10, -3), (-2, 10, 2))]:
        m.box(*a0, *b0, LAVA, "UpperTorso")
    m.box(1, 6, -7, 1, 7, -7, LAVA, "UpperTorso")     # crack spilling over the front rim
    m.box(-5, 6, -5, -5, 7, -5, LAVA, "UpperTorso")
    # face: dark eye sockets with a lava glow, wide dark mouth
    m.face(2, 3, 3, 5, EYE); m.face(-3, 3, -2, 5, EYE)
    m.face(2, 4, 2, 4, LAVA_Y); m.face(-2, 4, -2, 4, LAVA_Y)
    m.face(-1, 2, 1, 2, EYE)
    # flame on top (Head so it bobs)
    m.box(-1, 11, -1, 1, 12, 1, FLAME, "Head")
    m.box(-1, 13, -1, 0, 14, 0, FLAME, "Head")
    m.box(0, 15, -1, 0, 16, -1, LAVA_Y, "Head")
    m.pivot("Head", 0.5, 11, 0.5)
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    return m
