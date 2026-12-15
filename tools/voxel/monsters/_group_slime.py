"""Shared helpers for the slime family (slime-builder): slime_green, slime_blue, slime_pink, slime_magma,
slime_shadow. One base body (a squat round apple, 20 wide, 16 tall) and one face layout, so the five read as one
set.

The body is centred on the voxel CORNER x = 0, z = 0 (even width: columns -10..9, rows -10..9), so mirrored
details use x -> -1 - x (`sym`), not Monster.mirror_x (that one mirrors about the centre of column 0).

Each layer is a staircase disc given as `rows`: the half-widths of the rows from the centre row outward (row i
covers z = i and z = -1 - i, columns -w..w-1). Round discs are self-conjugate (the same list read as columns);
the face layers (4..9) keep a flat 12-wide front for the face and round sides. A disc with L distinct widths costs
2L - 1 boxes, equal layers stacked on each other merge, so the profile was fitted to the sheet silhouette within
the part budget (43 boxes for the bare body).

Face layout (same on every slime): eyes 3 x 5 on columns 3..5 / -6..-4, rows 5..9, one voxel proud; the shine sits
on the +X side of both eyes, as the sheets light it; mouth corners at row 5, cheeks at row 4."""

# staircase discs
R45 = (4, 4, 4, 3)
R55 = (5, 5, 5, 5, 4)
R65 = (6, 6, 6, 6, 4, 4)
R8 = (8, 8, 8, 8, 6, 6, 4, 4)
R85 = (8, 8, 8, 8, 7, 7, 6, 4)
R9 = (9, 9, 9, 9, 7, 7, 7, 4, 4)
R10 = (10, 10, 10, 9, 9, 9, 7, 6, 6, 3)
FACE = (10, 10, 10, 9, 9, 9, 8, 8, 7, 6)     # flat 12-wide front (columns -6..5 at z = -10), round sides

# the family body, one disc per layer from the ground up
BODY = [R55, R85, R85, R85, FACE, FACE, FACE, FACE, FACE, FACE, R10, R10, R9, R8, R65, R45]
TOP = len(BODY)          # first empty layer above the body (16)
EYE_Y = 5                # bottom row of the eyes


def conj(rows):
    return tuple(sum(1 for v in rows if v > j) for j in range(len(rows)))


def cells(rows):
    """(x, z) cells of a staircase disc centred on the corner (0, 0)."""
    out = []
    for i, w in enumerate(rows):
        for z in (i, -1 - i):
            for x in range(-w, w):
                out.append((x, z))
    return out


def disc(m, y, rows, c, part="UpperTorso", cx=0, cz=0):
    for (x, z) in cells(rows):
        m._set(x + cx, y, z + cz, c, part)
    return m


def body(m, colour_of, layers=BODY, part="UpperTorso"):
    """Stack the discs; colour_of(y) -> colour of that layer. Pivot at the ground centre."""
    for y, rows in enumerate(layers):
        disc(m, y, rows, colour_of(y), part)
    m.pivot(part, 0, 0, 0)
    return m


def front_z(m, x, y):
    zs = [k[2] for k in m.v if k[0] == x and k[1] == y]
    return min(zs) if zs else None


def sym(x):
    """Column mirrored across the centre plane (corner x = 0)."""
    return -1 - x


def px(m, x, y, c, mirror=True, out=0, part=None):
    """Face pixel on the front surface of column (x, y) (and its mirror). out=k stands it k voxels proud."""
    for xx in ((x, sym(x)) if mirror else (x,)):
        z = front_z(m, xx, y)
        if z is None:
            continue
        if out:
            p = part or m.v[(xx, y, z)][1]
            for k in range(1, out + 1):
                m._set(xx, y, z - k, c, p)
        else:
            m.face(xx, y, xx, y, c)
    return m


def eyes(m, x0, y0, w, h, c, shine=None, shine_h=2, out=0):
    """Pair of eyes: the +X eye covers columns x0..x0+w-1, the -X eye mirrors it. The shine sits at the top
    corner on the +X side of BOTH eyes (one light direction, as the sheets draw it): the +X eye's outer corner,
    the -X eye's inner corner. With out > 0 the shine stands one voxel further out than the eye."""
    for x in range(x0, x0 + w):
        for y in range(y0, y0 + h):
            px(m, x, y, c, out=out)
    if shine:
        top = y0 + h - 1
        for y in range(top - shine_h + 1, top + 1):
            px(m, x0 + w - 1, y, shine, mirror=False, out=1 if out else 0)
            px(m, sym(x0), y, shine, mirror=False, out=1 if out else 0)
    return m


def cute_face(m, eye, shine, mouth, cheek):
    """The green / blue / pink face: big glossy eyes standing one voxel proud with a raised shine, a tiny smile
    painted flush (as on the sheets; it costs ~5 boxes more than a raised one) and raised blush cheeks."""
    eyes(m, 3, EYE_Y, 3, 5, eye, shine, out=1)
    px(m, 1, EYE_Y, mouth)                   # smile corners
    px(m, 0, EYE_Y - 1, mouth)               # smile bottom
    if cheek:
        px(m, 6, EYE_Y - 1, cheek, out=1)    # cheeks, under the eyes' outer corners
        px(m, 7, EYE_Y - 1, cheek, out=1)
    return m


def surface(m, part=None):
    """Voxels with an empty neighbour (for painting crusts, frosting, cracks)."""
    out = []
    for (x, y, z), (c, p) in m.v.items():
        if part and p != part:
            continue
        for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            if (x + d[0], y + d[1], z + d[2]) not in m.v:
                out.append((x, y, z))
                break
    return out


def recolour(m, cells_, c):
    for k in cells_:
        if k in m.v:
            m.v[k] = (c, m.v[k][1])
    return m
