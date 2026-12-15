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


def all_names():
    return sorted(n for _, n, _ in pkgutil.iter_modules(monsters.__path__) if not n.startswith("_"))


def build(name):
    mod = importlib.import_module("monsters." + name)
    m = mod.build()
    lua, nbox = m.to_lua()
    with open(os.path.join(LUA, m.name + ".lua"), "w") as f:
        f.write(lua)
    img = m.render(size=320)
    d = ImageDraw.Draw(img)
    d.text((6, 4), f"{m.name}  {nbox} parts{'  BOSS' if m.boss else ''}", fill=(80, 40, 40))
    img.save(os.path.join(PREV, name + ".png"))
    return m, nbox, img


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
