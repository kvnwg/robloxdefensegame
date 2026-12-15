from vox import Monster
from templates import slime


def build():
    m = Monster("SlimeGreen", rig="Hop", height=3.5)
    t = slime(m, r=6, h=6, body="#7cc94a", base="#5fa83a", eye_x=2, eye_w=2, eye_h=3, eye_y=5)
    m.face(-4, 3, -4, 3, "#f08a9a"); m.face(4, 3, 4, 3, "#f08a9a")      # blush
    top = t["top"]
    m.box(0, top - 1, 0, 0, top + 1, 0, "#6b4524", "Antenna")              # stem
    m.box(1, top + 1, -1, 3, top + 1, 0, "#8ad455", "Antenna")             # leaf
    m.box(-2, top, 0, -1, top, 1, "#8ad455", "Antenna")
    m.pivot("Antenna", 0.5, top - 1, 0.5)
    # Antenna must hang off Head in the hierarchy: give the slime a tiny invisible-free head = top cap
    m.set_part(-3, top - 2, -3, 3, top - 2, 3, "Head")
    m.pivot("Head", 0.5, top - 2, 0.5)
    return m
