"""Build every voxel monster: Lua data into src/ServerStorage/MapTools/VoxelMonsters/, previews and a contact sheet
into docs/design-review/voxel-monsters/.  Usage: python3 tools/voxel/build.py [name ...]"""
import importlib, os, pkgutil, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
LUA = os.path.join(ROOT, "src", "ServerStorage", "MapTools", "VoxelMonsters")
PREV = os.path.join(ROOT, "docs", "design-review", "voxel-monsters", "previews")
os.makedirs(LUA, exist_ok=True); os.makedirs(PREV, exist_ok=True)

import monsters  # noqa
import kits  # noqa
import variants  # noqa


def all_names():
    return sorted(n for _, n, _ in pkgutil.iter_modules(monsters.__path__) if not n.startswith("_"))


def build(name):
    mod = importlib.import_module("monsters." + name)
    m = kits.apply(mod.build(), name)
    lua, nbox = m.to_lua()
    with open(os.path.join(LUA, m.name + ".lua"), "w") as f:
        f.write(lua)
    img = m.render(size=320)
    d = ImageDraw.Draw(img)
    d.text((6, 4), f"{m.name}  {nbox} parts{'  BOSS' if m.boss else ''}", fill=(80, 40, 40))
    img.save(os.path.join(PREV, name + ".png"))
    return m, nbox, img


def build_variants():
    """_Variants.lua for the game, and a preview of every variant (previews/variants/<Name>.png)."""
    problems = variants.check()
    for msg in problems:
        print("VARIANT PROBLEM:", msg)
    assert not problems, "fix the variants above (tools/voxel/variants.py) before exporting"
    with open(os.path.join(LUA, "_Variants.lua"), "w") as f:
        f.write(variants.lua())
    out = os.path.join(PREV, "variants")
    os.makedirs(out, exist_ok=True)
    res = []
    for name in sorted(variants.VARIANTS):
        m = variants.build(name)
        nbox = len(m.greedy())
        img = m.render(size=320)
        ImageDraw.Draw(img).text((6, 4), f"{name}  ({variants.VARIANTS[name]['base']})  {nbox} parts"
                                 f"{'  BOSS' if m.boss else ''}", fill=(80, 40, 40))
        img.save(os.path.join(out, name + ".png"))
        res.append((m, nbox, img))
        print(f"{name:22s} {nbox:4d} parts  variant of {variants.VARIANTS[name]['base']}")
    return res


def sheet(items, path, cols=6):
    w = 320
    rows = (len(items) + cols - 1) // cols
    out = Image.new("RGB", (cols * w, rows * w), (245, 228, 205))
    for i, (_, _, img) in enumerate(items):
        out.paste(img, ((i % cols) * w, (i // cols) * w))
    out.save(path)


if __name__ == "__main__":
    names = sys.argv[1:] or all_names()
    res = []
    for n in names:
        m, nb, img = build(n)
        res.append((m, nb, img))
        print(f"{m.name:20s} {nb:4d} parts  {len(m.v):6d} voxels  rig={m.rig}")
    if len(sys.argv) == 1:
        sheet(res, os.path.join(ROOT, "docs", "design-review", "voxel-monsters", "contact-sheet.png"))
        sheet(build_variants(), os.path.join(ROOT, "docs", "design-review", "voxel-monsters", "variants-sheet.png"))
