"""Monster variety line-ups (2026-12-18, docs/design-review/monster-variety/): for each playable world, one row per
act (waves 1-25, 26-50, 51-75, 76-100) with every monster of the act's cast at its in-game size, then the boss of
every boss wave (a pair side by side). Read from the game data in src/ (Data.Enemies, Data.Worlds), so it shows what
the game will spawn. A monster new in an act is marked NEW; a 5-stud player stands at the start of every row.

    python3 tools/voxel/acts_lineup.py [World ...] [--out DIR]   (default DIR: docs/design-review/monster-variety/models)
"""
import os
import re
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)

import lineup  # noqa: E402  (load, player, row, kit_height, tinted)
import variants  # noqa: E402
from worlds import WORLDS  # noqa: E402

DATA = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Data")
ACTS = ((1, 25), (26, 50), (51, 75), (76, 100))
PPS_ACT = 18   # output pixels per stud, act rows
PPS_BOSS = 7   # boss rows
PLAYABLE = ("Grasslands", "Desert", "Snow", "Swamp", "Volcano")


def read_enemies():
    out = {}
    for line in open(os.path.join(DATA, "Enemies.lua"), encoding="utf-8"):
        m = re.search(r'\{ Id = "([^"]+)"', line)
        if not m:
            continue
        e = {"Id": m.group(1)}
        for key in ("Name", "Kit"):
            k = re.search(key + r' = "([^"]+)"', line)
            e[key] = k.group(1) if k else None
        size = re.search(r"\bSize = ([0-9.]+)", line)
        e["Size"] = float(size.group(1)) if size else 1.0
        e["IsBoss"] = "IsBoss = true" in line
        out[e["Id"]] = e
    return out


def read_worlds():
    """{ world id: { "Roster": [(id, first, last)], "Bosses": [(wave, [ids])] } } for the worlds in Data.Worlds."""
    worlds, cur, block = {}, None, None
    for line in open(os.path.join(DATA, "Worlds.lua"), encoding="utf-8"):
        m = re.match(r'\t\tId = "([^"]+)"', line)
        if m:
            cur = worlds.setdefault(m.group(1), {"Roster": [], "Bosses": []})
            block = None
            continue
        if cur is None:
            continue
        if re.match(r"\t\tRoster = \{", line):
            block = "Roster"
        elif re.match(r"\t\tBosses = \{", line):
            block = "Bosses"
        elif re.match(r"\t\t\}", line):
            block = None
        elif block == "Roster":
            r = re.search(r'EnemyId = "([^"]+)",\s*FirstWave = (\d+)', line)
            if r:
                last = re.search(r"LastWave = (\d+)", line)
                cur["Roster"].append((r.group(1), int(r.group(2)), int(last.group(1)) if last else 10 ** 9))
        elif block == "Bosses":
            ids = re.search(r"EnemyIds = \{([^}]*)\}", line)
            ids = re.findall(r'"([^"]+)"', ids.group(1)) if ids else re.findall(r'EnemyId = "([^"]+)"', line)
            waves = re.search(r"Waves = \{([^}]*)\}", line)
            if ids and waves:
                for w in re.findall(r"\d+", waves.group(1)):
                    cur["Bosses"].append((int(w), ids))
    return worlds


def kit_key(kit):
    """The name lineup.load takes for a kit: a variant's name, or its base module's file name (GiantRatKing ->
    giant_rat_king)."""
    if kit in variants.VARIANTS:
        return kit
    snake = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", kit).lower()
    return snake if os.path.exists(os.path.join(HERE, "monsters", snake + ".py")) else None


def item(e, kit_cache, note="", waves=""):
    kit = (e.get("Kit") or "").removeprefix("Vox")
    if kit not in kit_cache:
        key = kit_key(kit) if kit else None
        if kit and not key:
            print("  no model for", e["Id"], e.get("Kit"))
        kit_cache[kit] = lineup.load(key) if key else None
    m = kit_cache[kit]
    studs = (lineup.kit_height(m) if m else 5.0) * e["Size"]
    lines = [e.get("Name") or e["Id"], f"{kit or '?'}  x{e['Size']:g}{('  ' + note) if note else ''}",
             f"{waves + '  ' if waves else ''}{studs:.1f} studs"]
    return (lines, m, studs)


def world_sheet(w, enemies, data, kit_cache):
    t = w.get("light", (1, 1, 1))
    bg = lineup.tinted(w["ground"], t)
    lum = 0.3 * bg[0] + 0.59 * bg[1] + 0.11 * bg[2]
    fg = (30, 24, 30) if lum > 128 else (235, 230, 240)
    pl = lineup.player()
    me = (["player", "", f"{lineup.PLAYER_H:g} studs"], pl, lineup.PLAYER_H)
    rows = []
    seen = set()
    for a, b in ACTS:
        cast = [(eid, f, last) for eid, f, last in data["Roster"] if f <= b and last >= a]
        cast.sort(key=lambda c: (c[1], c[0]))
        items = [me]
        for eid, f, last in cast:
            span = f"waves {f}-{last if last < 10 ** 9 else 100}"
            items.append(item(enemies[eid], kit_cache, "NEW" if a > 1 and eid not in seen else "", span))
        seen.update(c[0] for c in cast)
        rows.append((f"Waves {a}-{b}: {len(cast)} monsters", lineup.row(items, PPS_ACT, bg, t, fg)))
    bosses = sorted(data["Bosses"])
    for half in (bosses[:5], bosses[5:]):
        items = [me]
        for wave, ids in half:
            for i, eid in enumerate(ids):
                items.append(item(enemies[eid], kit_cache, f"wave {wave}" + (" (pair, 0.6 health)" if len(ids) > 1 else "")))
        rows.append(("Boss waves " + ", ".join(str(wv) for wv, _ in half), lineup.row(items, PPS_BOSS, bg, t, fg)))
    W = max(r.width for _, r in rows)
    H = sum(r.height + 26 for _, r in rows) + 34
    out = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(out)
    d.text((12, 8), f"{w['world']}: monster variety, acts and boss waves (in-game sizes; ground {w['ground']})", fill=fg)
    y = 34
    for title, r in rows:
        d.text((12, y), title, fill=fg)
        out.paste(r, (0, y + 16))
        y += r.height + 26
    return out


if __name__ == "__main__":
    args = sys.argv[1:]
    out_dir = os.path.join(ROOT, "docs", "design-review", "monster-variety", "models")
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
    os.makedirs(out_dir, exist_ok=True)
    enemies, worlds = read_enemies(), read_worlds()
    kit_cache = {}
    for w in WORLDS:
        name = w["world"]
        if name not in PLAYABLE or (args and name not in args):
            continue
        wid = name.replace(" ", "")
        data = worlds.get(wid)
        if not data:
            print("no data for", name)
            continue
        img = world_sheet(w, enemies, data, kit_cache)
        path = os.path.join(out_dir, wid.lower() + "-acts.png")
        img.save(path)
        print(name, img.size, os.path.relpath(path, ROOT))
