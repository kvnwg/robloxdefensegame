"""Preview some variants and/or base monsters without rewriting _Variants.lua or the contact sheets (safe while other
people work on other worlds). Writes docs/design-review/voxel-monsters/previews/variants/<Name>.png for variants and
previews/<name>.png (plus the base's Lua module) for bases, and a strip of all of them to the path given with --out.

    python3 tools/voxel/vpreview.py WolfTimber GoblinChief goblin_sapper [--out docs/.../strip.png]
"""
import os, sys
from PIL import ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build  # noqa: E402  (sets up paths, imports monsters / kits / variants)
import variants  # noqa: E402


def main(args):
    out = None
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        args = args[:i] + args[i + 2:]
    problems = variants.check()
    for msg in problems:
        print("VARIANT PROBLEM:", msg)
    res = []
    vdir = os.path.join(build.PREV, "variants")
    os.makedirs(vdir, exist_ok=True)
    for name in args:
        if name in variants.VARIANTS:
            m = variants.build(name)
            nbox = len(m.greedy())
            img = m.render(size=320)
            ImageDraw.Draw(img).text((6, 4), f"{name}  ({variants.VARIANTS[name]['base']})  {nbox} parts"
                                     f"{'  BOSS' if m.boss else ''}", fill=(80, 40, 40))
            img.save(os.path.join(vdir, name + ".png"))
        else:
            m, nbox, img = build.build(name)
        res.append((m, nbox, img))
        print(f"{name:24s} {nbox:4d} parts{'  BOSS' if m.boss else ''}")
    if out and res:
        build.sheet(res, out, cols=min(6, len(res)))
        print("strip:", out)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
