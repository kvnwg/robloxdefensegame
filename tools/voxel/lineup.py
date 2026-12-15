"""Per-world line-ups of the voxel monsters at their in-game sizes, on the world's ground colour, to judge
readability and scale. Row 1: the 6 regular enemies (and a 5-stud player for scale); row 2: the 3 bosses (with the
same player, at a smaller scale).

    python3 tools/voxel/lineup.py [World ...] [--out DIR]     (default DIR: docs/design-review/voxel-monsters/worlds)
"""
import importlib, os, sys
from PIL import Image, ImageChops, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)

import kits  # noqa
import variants  # noqa
import vox  # noqa
from render import render_voxels  # noqa
from worlds import WORLDS  # noqa

PPS_REG = 26      # output pixels per stud, regular row
PPS_BOSS = 9      # boss row
PLAYER_H = 5.0


def load(kit):
    """vox.Monster for a monster key or a variant name, or None when it isn't built yet."""
    try:
        if kit in variants.VARIANTS:
            return variants.build(kit)
        return kits.apply(importlib.import_module("monsters." + kit).build(), kit)
    except (ImportError, KeyError, ModuleNotFoundError) as e:
        print("  missing:", kit, e)
        return None


def player():
    m = vox.Monster("Player", height=PLAYER_H)
    skin, shirt, pants = "#f2c79a", "#3f6fd0", "#2c3348"
    m.box(-3, 0, -1, -1, 7, 1, pants, "LeftUpperLeg").box(1, 0, -1, 3, 7, 1, pants, "RightUpperLeg")
    m.box(-4, 8, -2, 3, 15, 1, shirt, "UpperTorso")
    m.box(-7, 8, -1, -5, 15, 1, skin, "LeftUpperArm").box(4, 8, -1, 6, 15, 1, skin, "RightUpperArm")
    m.box(-2, 16, -2, 2, 19, 2, skin, "Head")
    return m


def kit_height(m):
    return float((m.extra or {}).get("Height", m.height))


def crop(img, bg):
    diff = ImageChops.difference(img, Image.new("RGB", img.size, bg))
    box = diff.getbbox()
    return img.crop(box) if box else img


def draw(m, studs, pps, bg, tint):
    x0, y0, z0, x1, y1, z1 = m.bounds()
    vh = y1 - y0 + 1
    ppv = studs / vh * pps
    need = int(max(x1 - x0, y1 - y0, z1 - z0) * ppv * 1.8) + 40
    img = render_voxels(m.v, size=need, glow=m.neon, bg=bg, px_per_vox=ppv, tint=tint, ss=2)
    return crop(img, bg)


def tinted(hexc, t):
    r, g, b = vox.hexc(hexc)
    return tuple(max(0, min(255, int(v * k))) for v, k in zip((r, g, b), t))


def row(items, pps, bg, tint, fg):
    """items: (label lines, monster or None, studs). Returns one image, models standing on a common baseline."""
    pics = []
    for lines, m, studs in items:
        if m is None:
            pic = Image.new("RGB", (int(studs * pps * 0.8) + 20, int(studs * pps) + 10), bg)
            ImageDraw.Draw(pic).rectangle([2, 2, pic.width - 3, pic.height - 3], outline=fg)
        else:
            pic = draw(m, studs, pps, bg, tint)
        pics.append((lines, pic))
    gap, label_h = 26, 58
    probe = ImageDraw.Draw(Image.new("RGB", (4, 4)))
    widths = [max([p.width] + [int(probe.textlength(t)) + 8 for t in lines]) for lines, p in pics]
    W = sum(widths) + gap * (len(pics) + 1)
    Hh = max(p.height for _, p in pics) + label_h + 20
    out = Image.new("RGB", (W, Hh), bg)
    d = ImageDraw.Draw(out)
    x = gap
    base = Hh - label_h
    for (lines, p), w in zip(pics, widths):
        out.paste(p, (x + (w - p.width) // 2, base - p.height))
        for i, t in enumerate(lines):
            d.text((x, base + 6 + i * 14), t, fill=fg)
        x += w + gap
    return out


def world_sheet(w):
    t = w.get("light", (1, 1, 1))
    bg = tinted(w["ground"], t)
    lum = 0.3 * bg[0] + 0.59 * bg[1] + 0.11 * bg[2]
    fg = (30, 24, 30) if lum > 128 else (235, 230, 240)
    regs, bosses = [], []
    for i, (eid, kit, size, name) in enumerate(w["enemies"]):
        m = load(kit)
        studs = (kit_height(m) if m else 5.0) * size
        parts = len(m.greedy()) if m else 0
        lines = [eid + (f' "{name}"' if name else ""), f"{kit}  x{size:g}", f"{studs:.1f} studs  {parts} parts"]
        (regs if i < 6 else bosses).append((lines, m, studs))
    pl = player()
    regs.insert(0, (["player", "", f"{PLAYER_H:g} studs"], pl, PLAYER_H))
    bosses.insert(0, (["player", "", f"{PLAYER_H:g} studs"], pl, PLAYER_H))
    r1 = row(regs, PPS_REG, bg, t, fg)
    r2 = row(bosses, PPS_BOSS, bg, t, fg)
    W = max(r1.width, r2.width)
    out = Image.new("RGB", (W, r1.height + r2.height + 40), bg)
    ImageDraw.Draw(out).text((12, 8), f"{w['world']}  (ground {w['ground']})", fill=fg)
    out.paste(r1, (0, 30))
    out.paste(r2, (0, 30 + r1.height + 10))
    return out


if __name__ == "__main__":
    args = sys.argv[1:]
    out_dir = os.path.join(ROOT, "docs", "design-review", "voxel-monsters", "worlds")
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
    os.makedirs(out_dir, exist_ok=True)
    for w in WORLDS:
        if args and w["world"] not in args:
            continue
        print(w["world"])
        img = world_sheet(w)
        img.save(os.path.join(out_dir, w["world"] + ".png"))
