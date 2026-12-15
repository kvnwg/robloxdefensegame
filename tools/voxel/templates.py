"""Reusable body templates. Every function draws into a Monster and sets sensible pivots.
Coordinates: x centred on 0 (mirror with m.mirror_x()), feet at y = 0, front = -Z."""


def biped(m, *, torso_w=8, torso_h=7, torso_d=5, leg_h=5, leg_w=3, leg_d=4, leg_gap=1, arm_w=2, arm_d=3, arm_h=6,
          head_w=8, head_h=7, head_d=7, skin="#7cbf4a", shirt="#7a5232", pants="#5a3d22", boots="#4a3020",
          hands=None, head_c=None, neck=0, hip_h=1):
    """Chunky humanoid, mirrored. Returns a dict of key heights for decorating."""
    hands = hands or skin
    head_c = head_c or skin
    # legs (right side, mirrored later)
    xr0 = leg_gap // 2 + leg_gap % 2 if leg_gap else 1
    z0 = -(leg_d // 2)
    m.box(xr0, 0, z0, xr0 + leg_w - 1, leg_h - 1, z0 + leg_d - 1, pants, "RightUpperLeg")
    m.box(xr0, 0, z0 - 1, xr0 + leg_w - 1, 1, z0 + leg_d - 1, boots, "RightUpperLeg")
    m.pivot("RightUpperLeg", xr0 + leg_w / 2, leg_h, z0 + leg_d / 2)
    m.pivot("LeftUpperLeg", -xr0 - leg_w / 2 + 1, leg_h, z0 + leg_d / 2)
    # hips
    hw = torso_w // 2
    y = leg_h
    m.box(0, y, -(torso_d // 2), hw, y + hip_h - 1, torso_d - torso_d // 2 - 1, pants, "LowerTorso")
    m.pivot("LowerTorso", 0.5, y + hip_h / 2, 0.5)
    y += hip_h
    # torso
    m.box(0, y, -(torso_d // 2), hw, y + torso_h - 1, torso_d - torso_d // 2 - 1, shirt, "UpperTorso")
    m.pivot("UpperTorso", 0.5, y, 0.5)
    ty0, ty1 = y, y + torso_h - 1
    # arm (right)
    ax = hw + 1
    az = -(arm_d // 2)
    m.box(ax, ty1 - arm_h + 1, az, ax + arm_w - 1, ty1, az + arm_d - 1, shirt, "RightUpperArm")
    m.box(ax, ty1 - arm_h + 1, az, ax + arm_w - 1, ty1 - arm_h + 2, az + arm_d - 1, hands, "RightUpperArm")
    m.pivot("RightUpperArm", ax + arm_w / 2, ty1, az + arm_d / 2)
    m.pivot("LeftUpperArm", -ax - arm_w / 2 + 1, ty1, az + arm_d / 2)
    # neck + head
    y = ty1 + 1
    if neck:
        m.box(0, y, -1, 1, y + neck - 1, 0, skin, "Head")
        y += neck
    hh = head_w // 2
    m.box(0, y, -(head_d // 2), hh, y + head_h - 1, head_d - head_d // 2 - 1, head_c, "Head")
    m.pivot("Head", 0.5, ty1 + 1, 0.5)
    m.mirror_x()
    return dict(leg_h=leg_h, torso_y0=ty0, torso_y1=ty1, head_y0=y, head_y1=y + head_h - 1,
                head_front=-(head_d // 2), torso_front=-(torso_d // 2), arm_x=ax, hw=hw, hh=hh)


def quadruped(m, *, body_l=14, body_w=7, body_h=6, leg_h=5, leg_w=2, head_w=6, head_h=6, head_l=6,
              body="#8a8f99", belly=None, legs_c=None, head_c=None, head_y_off=2, head_forward=2):
    """Four-legged animal facing -Z. Front legs = arms (so walk clips swing them), back legs = legs."""
    legs_c = legs_c or body
    head_c = head_c or body
    hw = body_w // 2
    z_front, z_back = -(body_l // 2), body_l - body_l // 2 - 1
    y0 = leg_h
    m.box(0, y0, z_front, hw, y0 + body_h - 1, z_back, body, "UpperTorso")
    if belly:
        m.box(0, y0, z_front + 1, hw - 1, y0, z_back - 1, belly, "UpperTorso")
    m.pivot("UpperTorso", 0.5, y0, 0.5)
    # rear hip block as LowerTorso so the back legs hang from it
    m.set_part(0, y0, z_back - 3, hw, y0 + body_h - 1, z_back, "LowerTorso")
    m.pivot("LowerTorso", 0.5, y0 + body_h / 2, z_back - 1.5)
    lx = hw - leg_w + 1
    # front legs (arms) and back legs
    m.box(lx, 0, z_front + 1, lx + leg_w - 1, y0 - 1, z_front + leg_w, legs_c, "RightUpperArm")
    m.pivot("RightUpperArm", lx + leg_w / 2, y0, z_front + 1 + leg_w / 2)
    m.pivot("LeftUpperArm", -lx - leg_w / 2 + 1, y0, z_front + 1 + leg_w / 2)
    m.box(lx, 0, z_back - leg_w, lx + leg_w - 1, y0 - 1, z_back - 1, legs_c, "RightUpperLeg")
    m.pivot("RightUpperLeg", lx + leg_w / 2, y0, z_back - leg_w / 2)
    m.pivot("LeftUpperLeg", -lx - leg_w / 2 + 1, y0, z_back - leg_w / 2)
    # head
    hh = head_w // 2
    hy = y0 + head_y_off
    hz1 = z_front + head_forward
    m.box(0, hy, hz1 - head_l + 1, hh, hy + head_h - 1, hz1, head_c, "Head")
    m.pivot("Head", 0.5, hy + head_h / 2, hz1)
    m.mirror_x()
    return dict(y0=y0, y1=y0 + body_h - 1, z_front=z_front, z_back=z_back, head_y0=hy, head_y1=hy + head_h - 1,
                head_front=hz1 - head_l + 1, hw=hw, hh=hh)


def slime(m, *, r=6, h=None, body="#7cc94a", base=None, eye="#1e1e2a", shine="#ffffff", mouth="#3a2a2a",
          eye_y=None, eye_x=2, eye_w=2, eye_h=3):
    """Round blob sitting on the ground. Everything is UpperTorso; top decorations go on 'Head' (bobs)."""
    h = h or r
    m.ell(0, h, 0, r + 0.5, h + 0.5, r + 0.5, body, "UpperTorso", y_min=0)
    if base:
        m.paint(-r - 2, 0, -r - 2, r + 2, 1, r + 2, base)
    ey = eye_y if eye_y is not None else max(2, h - 2)
    m.face(eye_x, ey, eye_x + eye_w - 1, ey + eye_h - 1, eye)
    m.face(-eye_x - eye_w + 1, ey, -eye_x, ey + eye_h - 1, eye)
    if shine:
        m.face(eye_x, ey + eye_h - 1, eye_x, ey + eye_h - 1, shine)
        m.face(-eye_x - eye_w + 1, ey + eye_h - 1, -eye_x - eye_w + 1, ey + eye_h - 1, shine)
    if mouth:
        m.face(-1, ey - 2, 1, ey - 2, mouth)
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    return dict(top=2 * h + 1, eye_y=ey)
