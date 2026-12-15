"""Side-by-side check of voxel monsters against the concept sheets (docs/reference/voxel-monsters).

    python3 tools/voxel/compare.py [name ...] [--out DIR] [--views]

For each monster: [sheet picture | our model from the sheet's angle] (with --views also front, back and side),
written to DIR/<name>.png, plus DIR/all.png with every pair. Default DIR: docs/design-review/voxel-monsters/compare
"""
import importlib, os, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
REF = os.path.join(ROOT, "docs", "reference", "voxel-monsters")

SHEETS = {
    1: ["slime_green", "slime_blue", "slime_pink", "skeleton_warrior", "skeleton_archer",
        "goblin", "goblin_shaman", "orc", "imp", "bat",
        "spider", "shroomling", "treant", "golem", "ghost",
        "mimic", "slime_king", "dragon", "lich", "giant"],
    2: ["slime_magma", "slime_shadow", "fire_elemental", "frost_elemental", "storm_elemental",
        "zombie", "mummy", "skeleton_mage", "wraith", "bone_hound",
        "wolf", "boar", "cave_bear", "giant_rat", "serpent",
        "pudge_demon", "gazer", "hellhound", "crab", "fishfolk"],
    3: ["jellyfish", "octopus", "rhino_beetle", "wasp", "scorpion",
        "ant_soldier", "living_armor", "scarecrow", "gargoyle", "kraken",
        "demon_lord", "minotaur", "magma_titan", "hive_queen", "dread_knight"],
}
ORDER = [n for k in (1, 2, 3) for n in SHEETS[k]]
CELL = 300


def where(name):
    for k, names in SHEETS.items():
        if name in names:
            i = names.index(name)
            return k, i // 5, i % 5
    raise KeyError(name)


_sheet_cache = {}


def sheet_crop(name):
    k, r, c = where(name)
    if k not in _sheet_cache:
        _sheet_cache[k] = Image.open(os.path.join(REF, f"sheet{k}.webp")).convert("RGB")
    im = _sheet_cache[k]
    x0, y0 = c * CELL, 70 + r * CELL
    return im.crop((x0, y0, x0 + CELL, y0 + CELL - 40)).resize((CELL, CELL), Image.LANCZOS)


def model(name):
    mod = importlib.import_module("monsters." + name)
    return mod.build()


def pair(name, views=False):
    m = model(name)
    ref = sheet_crop(name)
    ours = m.render(size=CELL)
    tiles = [ref, ours]
    labels = ["sheet", "ours (sheet angle)"]
    if views:
        for yaw, pitch, lab in ((0, 8, "front"), (90, 8, "left side"), (180, 15, "back"), (-35, 24, "front-right")):
            tiles.append(m.render(size=CELL, yaw=yaw, pitch=pitch))
            labels.append(lab)
    out = Image.new("RGB", (CELL * len(tiles), CELL + 22), (250, 240, 228))
    d = ImageDraw.Draw(out)
    for i, (t, lab) in enumerate(zip(tiles, labels)):
        out.paste(t, (i * CELL, 22))
        d.text((i * CELL + 6, 5), f"{name} - {lab}", fill=(70, 30, 30))
    try:
        lua, nb = m.to_lua()
        d.text((CELL + 6 + 150, 5), f"{nb} parts{' BOSS' if m.boss else ''} rig={m.rig}", fill=(140, 40, 40))
    except Exception as e:  # noqa
        d.text((CELL + 6 + 150, 5), f"ERR {e}"[:40], fill=(200, 0, 0))
    return out


if __name__ == "__main__":
    args = [a for a in sys.argv[1:]]
    views = "--views" in args
    out_dir = os.path.join(ROOT, "docs", "design-review", "voxel-monsters", "compare")
    if "--out" in args:
        out_dir = args[args.index("--out") + 1]
        args.remove("--out"); args.remove(out_dir)
    args = [a for a in args if not a.startswith("--")]
    os.makedirs(out_dir, exist_ok=True)
    names = args or [n for n in ORDER if os.path.exists(os.path.join(HERE, "monsters", n + ".py"))]
    imgs = []
    for n in names:
        try:
            im = pair(n, views)
        except Exception as e:
            print("FAIL", n, e)
            continue
        im.save(os.path.join(out_dir, n + ".png"))
        imgs.append(im)
        print("ok", n)
    if len(imgs) > 1:
        cols = 2 if not views else 1
        w, h = imgs[0].size
        rows = (len(imgs) + cols - 1) // cols
        sheet = Image.new("RGB", (w * cols, h * rows), (250, 240, 228))
        for i, im in enumerate(imgs):
            sheet.paste(im, ((i % cols) * w, (i // cols) * h))
        sheet.save(os.path.join(out_dir, "all.png"))
