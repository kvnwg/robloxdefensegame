from vox import Monster
from templates import biped
from monsters._group_F import bat_wing

SKIN, SKIN_D, BELLY, BELLY_D = "#d9542c", "#b03a22", "#e8c08a", "#c8975f"
NAVY, NAVY_L, BONE, BONE_D = "#2a2440", "#3c3558", "#e6dcb6", "#c4b88e"
GOLD, GOLD_D, EYE, PUPIL, MOUTH, TOOTH = "#c99a2a", "#a87a1c", "#ffd23a", "#1e1626", "#3a1620", "#ffffff"
STEEL, STEEL_D, FLAME_Y, FLAME_O, FLAME_R = "#aab2c8", "#8a92aa", "#ffd84a", "#ff9a2a", "#e8502a"
WING, WING_D = "#a8301e", "#7a2016"


def build():
    m = Monster("DemonLord", rig="Walk", height=16, boss=True,
                notes="Neon: eyes, head flame, trident flame tips, tail fireball")
    k = biped(m, torso_w=14, torso_h=11, torso_d=8, leg_h=6, leg_w=5, leg_d=6, leg_gap=1, arm_w=4, arm_d=5, arm_h=11,
              head_w=12, head_h=11, head_d=10, skin=SKIN, shirt=SKIN, pants=NAVY, boots=NAVY, hands=SKIN_D,
              head_c=SKIN, hip_h=3)
    ty0, ty1, hy, hy1, hf, tf = k["torso_y0"], k["torso_y1"], k["head_y0"], k["head_y1"], k["head_front"], k["torso_front"]
    lh = k["leg_h"]
    m.paint(-9, 2, -9, 9, lh - 1, 9, SKIN)                       # red legs, navy feet
    m.paint(-9, 0, -9, 9, 1, 9, NAVY)
    # belly with abs
    m.face(-4, ty0 + 1, 4, ty1 - 2, BELLY)
    m.face(0, ty0 + 2, 0, ty1 - 3, BELLY_D)
    m.face(-3, ty0 + 4, 3, ty0 + 4, BELLY_D); m.face(-3, ty0 + 7, 3, ty0 + 7, BELLY_D)
    m.face(-4, ty1 - 2, -4, ty1 - 2, SKIN); m.face(4, ty1 - 2, 4, ty1 - 2, SKIN)
    # gold belt + bone buckle, navy loincloth hanging over the thighs
    m.box(-8, ty0, tf - 1, 8, ty0, 4, GOLD, "UpperTorso")
    m.box(-1, ty0 - 1, tf - 2, 1, ty0, tf - 2, BONE, "UpperTorso")
    m.box(-8, lh - 2, tf - 1, 8, lh + 2, 4, NAVY, "LowerTorso")
    m.carve(-1, lh - 2, tf - 1, 1, lh - 2, 4)
    # shoulder pads + spikes, clawed hands
    m.box(6, ty1 - 2, -3, 12, ty1 + 1, 3, NAVY, "RightUpperArm")
    m.box(6, ty1 + 1, -3, 12, ty1 + 1, 3, NAVY_L, "RightUpperArm")
    m.box(10, ty1 + 2, -1, 10, ty1 + 3, -1, BONE, "RightUpperArm")
    hand = ty1 - 11 + 1
    m.box(8, hand - 1, -2, 8, hand - 1, -2, BONE, "RightUpperArm")
    m.box(10, hand - 1, -2, 10, hand - 1, -2, BONE, "RightUpperArm")
    # face
    m.face(2, hy + 5, 4, hy + 6, EYE); m.face(2, hy + 5, 2, hy + 6, PUPIL)
    m.face(1, hy + 7, 2, hy + 7, PUPIL); m.face(3, hy + 8, 5, hy + 8, PUPIL)
    m.face(-4, hy + 2, 4, hy + 3, MOUTH)
    m.face(-3, hy + 3, -3, hy + 3, TOOTH); m.face(3, hy + 3, 3, hy + 3, TOOTH); m.face(1, hy + 2, 1, hy + 2, TOOTH)
    m.paint(-6, hy, -9, 6, hy, 9, SKIN_D)
    # navy ears/crown points + bone horns
    m.box(4, hy1 + 1, -2, 6, hy1 + 2, 1, NAVY, "Head")
    m.box(5, hy1 + 3, -1, 6, hy1 + 3, 0, NAVY, "Head")
    m.box(7, hy + 7, -1, 8, hy + 10, 1, NAVY, "Head")
    m.box(8, hy1, -1, 9, hy1 + 2, 0, BONE_D, "Head")
    m.box(9, hy1 + 3, -1, 10, hy1 + 5, 0, BONE, "Head")
    m.box(9, hy1 + 6, -1, 9, hy1 + 7, 0, BONE, "Head")
    m.mirror_x(parts={"Head", "RightUpperArm", "UpperTorso", "LowerTorso"})
    # head flame (Antenna, flickers)
    m.box(-2, hy1 + 1, -2, 2, hy1 + 2, 1, FLAME_R, "Antenna")
    m.box(-1, hy1 + 3, -2, 1, hy1 + 5, 0, FLAME_O, "Antenna")
    m.box(-1, hy1 + 1, -3, 1, hy1 + 7, -2, FLAME_Y, "Antenna")
    m.box(0, hy1 + 8, -3, 1, hy1 + 9, -2, FLAME_Y, "Antenna")
    m.box(-2, hy1 + 3, -1, -2, hy1 + 4, 0, FLAME_R, "Antenna")
    m.box(1, hy1 + 5, -1, 1, hy1 + 6, -1, FLAME_O, "Antenna")
    m.pivot("Antenna", 0.5, hy1 + 1, -0.5)
    # wings on the back
    bat_wing(m, "RightWing", 3, 21, ty1 - 3, 5, rise=1.1, peak=14, drop=6, scallop=5, membrane=WING, bone=WING_D)
    m.box(2, ty1 - 3, 4, 4, ty1, 4, WING_D, "RightWing")
    m.pivot("RightWing", 3, ty1 - 1, 4.5)
    m.mirror_x(parts={"RightWing"})
    m.pivot("LeftWing", -2, ty1 - 1, 4.5)
    # tail curling round the left side to a fireball by the left foot
    m.box(-1, lh, 4, 1, lh + 1, 7, SKIN, "Tail")
    m.box(-6, lh - 1, 6, -1, lh, 8, SKIN, "Tail")
    m.box(-9, 5, 4, -7, lh - 1, 7, SKIN, "Tail")
    m.box(-11, 4, 1, -9, 5, 4, SKIN_D, "Tail")
    m.box(-8, lh + 1, 7, -8, lh + 2, 7, SKIN_D, "Tail")
    m.box(-13, 1, -4, -9, 5, 0, FLAME_O, "Tail")
    m.box(-14, 2, -3, -8, 4, -1, FLAME_O, "Tail")
    m.box(-12, 0, -3, -10, 6, -1, FLAME_O, "Tail")
    m.box(-12, 2, -5, -10, 4, -5, FLAME_Y, "Tail")
    m.box(-12, 5, -3, -10, 5, -1, FLAME_Y, "Tail")
    m.box(-12, 6, -3, -10, 8, -1, FLAME_Y, "Tail")
    m.box(-11, 9, -2, -11, 10, -2, FLAME_O, "Tail")
    m.pivot("Tail", 0.5, lh + 1, 4)
    # trident in the right hand (+X)
    m.box(8, hand, -4, 11, hand + 1, -3, SKIN_D, "RightUpperArm")
    m.box(9, 0, -5, 10, hy1 + 4, -4, GOLD, "RightUpperArm")
    m.box(9, 0, -5, 10, 1, -4, GOLD_D, "RightUpperArm")
    cb = hy1 + 5
    m.box(6, cb, -5, 13, cb + 1, -4, STEEL_D, "RightUpperArm")
    for px in (6, 9, 12):
        m.box(px, cb + 2, -5, px + 1, cb + 6, -4, STEEL, "RightUpperArm")
        m.box(px, cb + 7, -5, px + 1, cb + 8, -4, FLAME_Y, "RightUpperArm")
        m.box(px, cb + 6, -5, px + 1, cb + 6, -4, FLAME_O, "RightUpperArm")
    m.neon = {"#ffd84a", "#ff9a2a", "#ffd23a"}  # glowing details (Roblox Neon)
    return m
