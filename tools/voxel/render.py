"""Preview renderer for voxel monsters, drawn the way Roblox shows them.

Roblox handedness: a monster facing -Z, seen from the front, shows its RIGHT side (+X) on the viewer's LEFT.
The concept sheets are drawn from the monster's front-left (its LEFT side, -X, is the side face on the image's
right), so that is the default view here: yaw > 0 turns the camera toward the monster's left.

    img = render_voxels(voxels, size=320)                    # sheet view
    img = render_voxels(voxels, yaw=0, pitch=0)              # straight front
    img = render_voxels(voxels, yaw=180)                     # from behind

`voxels` maps (x, y, z) -> colour ("#rrggbb" or (r, g, b)), or -> (colour, anything).
"""
import math
from PIL import Image, ImageDraw, ImageFilter

BG = (245, 228, 205)

# face brightness by normal (sheet-like: bright tops, lit front, darker sides), before ambient occlusion
LIGHT = {(0, 1, 0): 1.0, (0, 0, -1): 0.87, (1, 0, 0): 0.8, (-1, 0, 0): 0.72, (0, 0, 1): 0.66, (0, -1, 0): 0.52}
TANGENTS = {
    (0, 1, 0): ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)),
    (0, -1, 0): ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)),
    (1, 0, 0): ((0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)),
    (-1, 0, 0): ((0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)),
    (0, 0, 1): ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0)),
    (0, 0, -1): ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0)),
}


def _rgb(c):
    if isinstance(c, tuple) and len(c) == 2 and not isinstance(c[0], int):
        c = c[0]
    if isinstance(c, tuple):
        return c
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def _quad(x, y, z, n):
    if n == (0, 1, 0): return [(x, y + 1, z), (x + 1, y + 1, z), (x + 1, y + 1, z + 1), (x, y + 1, z + 1)]
    if n == (0, -1, 0): return [(x, y, z), (x + 1, y, z), (x + 1, y, z + 1), (x, y, z + 1)]
    if n == (0, 0, -1): return [(x, y, z), (x + 1, y, z), (x + 1, y + 1, z), (x, y + 1, z)]
    if n == (0, 0, 1): return [(x, y, z + 1), (x + 1, y, z + 1), (x + 1, y + 1, z + 1), (x, y + 1, z + 1)]
    if n == (1, 0, 0): return [(x + 1, y, z), (x + 1, y, z + 1), (x + 1, y + 1, z + 1), (x + 1, y + 1, z)]
    return [(x, y, z), (x, y, z + 1), (x, y + 1, z + 1), (x, y + 1, z)]


def camera(yaw=32, pitch=24):
    """Orthographic camera. yaw: degrees from straight-front toward the monster's LEFT (-X); pitch: degrees down."""
    a, p = math.radians(yaw), math.radians(pitch)
    fwd = (math.sin(a) * math.cos(p), -math.sin(p), math.cos(a) * math.cos(p))   # camera -> model
    r = (-fwd[2], 0.0, fwd[0])                                                     # fwd x up
    rl = math.hypot(r[0], r[2]) or 1.0
    right = (r[0] / rl, 0.0, r[2] / rl)
    up = (right[1] * fwd[2] - right[2] * fwd[1], right[2] * fwd[0] - right[0] * fwd[2],
          right[0] * fwd[1] - right[1] * fwd[0])                                    # right x fwd
    return fwd, right, up


def render_voxels(V, size=320, yaw=32, pitch=24, bg=BG, fit=None, ss=2, shadow=True, label=None,
                  bounds=None, glow=None, px_per_vox=None, tint=None):
    """Draw voxels. fit: fraction of the image the model's projected box fills (default 0.86).
    bounds: (x0,y0,z0,x1,y1,z1) to frame instead of the voxels' own (to compare poses at one scale).
    glow: set of colours (hex) drawn unshaded, like Neon.
    px_per_vox: fixed scale (output pixels per voxel) instead of fit, to draw several monsters at one scale.
    tint: (r, g, b) light colour multiplied into every face but glowing ones (a world's lighting mood)."""
    if not V:
        raise ValueError("empty")
    cols = {k: _rgb(v) for k, v in V.items()}
    glow = {(_rgb(g)) for g in (glow or ())}
    fwd, right, up = camera(yaw, pitch)
    dot = lambda u, w: u[0] * w[0] + u[1] * w[1] + u[2] * w[2]
    if bounds is None:
        xs = [k[0] for k in V]; ys = [k[1] for k in V]; zs = [k[2] for k in V]
        x0, y0, z0, x1, y1, z1 = min(xs), min(ys), min(zs), max(xs) + 1, max(ys) + 1, max(zs) + 1
    else:
        x0, y0, z0, x1, y1, z1 = bounds
    corners = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    sxs = [dot(c, right) for c in corners]; sys_ = [dot(c, up) for c in corners]
    W = size * ss
    span = max(max(sxs) - min(sxs), (max(sys_) - min(sys_)) * 1.0, 1)
    s = px_per_vox * ss if px_per_vox else W * (fit or 0.86) / span
    mx, my = (max(sxs) + min(sxs)) / 2, (max(sys_) + min(sys_)) / 2

    def P(x, y, z):
        q = (x, y, z)
        return (W / 2 + (dot(q, right) - mx) * s, W / 2 - (dot(q, up) - my) * s + W * 0.02)

    img = Image.new("RGB", (W, W), bg)
    if shadow:
        sh = Image.new("L", (W, W), 0)
        sd = ImageDraw.Draw(sh)
        gx0, gx1, gz0, gz1 = x0 - 1, x1 + 1, z0 - 1, z1 + 1
        pts = [P(x, y0, z) for x in (gx0, gx1) for z in (gz0, gz1)]
        cx = sum(p[0] for p in pts) / 4; cy = sum(p[1] for p in pts) / 4
        rx = (max(p[0] for p in pts) - min(p[0] for p in pts)) / 2 * 0.85
        ry = (max(p[1] for p in pts) - min(p[1] for p in pts)) / 2 * 0.7
        sd.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=90)
        sh = sh.filter(ImageFilter.GaussianBlur(radius=W * 0.02))
        dark = Image.new("RGB", (W, W), tuple(int(c * 0.72) for c in bg))
        img = Image.composite(dark, img, sh)
    d = ImageDraw.Draw(img)
    vis = [n for n in LIGHT if dot(n, fwd) < -1e-6]
    for k in sorted(V, key=lambda k: -dot((k[0] + .5, k[1] + .5, k[2] + .5), fwd)):
        x, y, z = k
        c = cols[k]
        for n in vis:
            if (x + n[0], y + n[1], z + n[2]) in V:
                continue
            if c in glow:
                f = 1.0 if n[1] == 1 else 0.95
            else:
                occ = sum(1 for t in TANGENTS[n] if (x + n[0] + t[0], y + n[1] + t[1], z + n[2] + t[2]) in V)
                f = LIGHT[n] * (1 - 0.07 * occ)
            if tint and c not in glow:
                col = tuple(max(0, min(255, int(v * f * t))) for v, t in zip(c, tint))
            else:
                col = tuple(max(0, min(255, int(v * f))) for v in c)
            d.polygon([P(*t) for t in _quad(x, y, z, n)], fill=col)
    if ss > 1:
        img = img.resize((size, size), Image.LANCZOS)
    if label:
        ImageDraw.Draw(img).text((6, 4), label, fill=(80, 40, 40))
    return img
