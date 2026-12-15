from vox import Monster
from monsters._group_B import round_blob, eye

PINK, PINK_D, PINK_L = "#e77fb0", "#c9609a", "#f4a6cb"
EYE, MOUTH, FANG = "#1e1e2a", "#7a1830", "#ffffff"
GOLD, GOLD_D, RUBY, GEM = "#f2c23a", "#d09a1e", "#d02a2a", "#6fe0f0"


def build():
    m = Monster("SlimeKing", rig="Hop", height=10, boss=True)
    # onion-shaped body: wide middle, rounded top, flattened base
    round_blob(m, [(0, 1, 9, 9), (2, 3, 11, 11), (4, 6, 12, 12), (7, 12, 13, 13), (13, 15, 12, 12),
                   (16, 17, 11, 11), (18, 18, 10, 10), (19, 19, 9, 9), (20, 20, 7, 7), (21, 21, 5, 5)], PINK, "UpperTorso")
    m.box(-8, 3, -12, 8, 16, -11, PINK, "UpperTorso")             # flatter face front
    m.paint(-20, 0, -20, 20, 2, 20, PINK_D)
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    # crown (Head): gold band with tall spikes, gems on the front
    m.box(-5, 21, -5, 5, 24, 5, GOLD, "Head")
    m.carve(-4, 22, -4, 4, 24, 4)
    m.box(-5, 21, -5, 5, 21, 5, GOLD_D, "Head")
    for (x0, z0, x1, z1, h) in [(-5, -5, -4, -5, 4), (-1, -5, 1, -5, 6), (4, -5, 5, -5, 4), (-2, -5, -2, -5, 2),
                                (2, -5, 2, -5, 2), (-5, -1, -5, 1, 5), (5, -1, 5, 1, 5), (-5, 3, -5, 4, 3),
                                (5, 3, 5, 4, 3), (-3, 5, -1, 5, 5), (2, 5, 3, 5, 4)]:
        m.box(x0, 25, z0, x1, 24 + h, z1, GOLD, "Head")
    m.box(-3, 22, -6, -2, 23, -6, RUBY, "Head")
    m.box(2, 22, -6, 3, 23, -6, GEM, "Head")
    m.pivot("Head", 0.5, 21, 0.5)
    # angry face: big eyes with shine, thick brows slanting down to the middle, grimace with fangs
    eye(m, -7, 9, 4, 5, EYE, "#ffffff", shine_right=True)
    eye(m, 4, 9, 4, 5, EYE, "#ffffff")
    m.face(-5, 13, -5, 13, EYE); m.face(5, 13, 5, 13, EYE)
    for (x, y) in [(-8, 16), (-7, 16), (-6, 15), (-5, 15), (-4, 14), (-3, 14), (-2, 13)]:
        m.face(x, y, x, y, EYE); m.face(-x, y, -x, y, EYE)
    m.face(-6, 4, 6, 6, MOUTH)
    m.face(-7, 6, -7, 7, MOUTH); m.face(7, 6, 7, 7, MOUTH)
    m.face(-4, 4, -3, 5, FANG); m.face(3, 4, 4, 5, FANG)
    m.face(-5, 3, 5, 3, PINK_D)
    m.paint(-20, 18, -20, 20, 19, 20, PINK_L)
    m.neon = {"#6fe0f0"}  # glowing details (Roblox Neon)
    return m
