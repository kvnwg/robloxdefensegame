"""What share of rolls lands on each category (and each structure Kind) at a given Luck.

Runs the D1 roll rule on the game's own data dump: rarest first, items with Chance <= Luck are skipped,
each remaining item hits with Luck / Chance, the first hit wins, otherwise a random skipped item
(a random Common if none was skipped). Luck multipliers (D2) don't change the split, so they are left out.

    lune run tools/balance/dump_data.luau > tools/balance/out/data.json
    python3 tools/balance/roll_share.py [data.json] [--world Grasslands] [--kinds]

Use it before adding items: each new structure dilutes turret rolls a little.
--world takes a name or a number (Grasslands or 1); items carry their world as a number, so a world's exclusives
count only once the name is turned into that number (fixed 2026-12-16: they were left out before). Items with the
same odds keep the dump's order, which is the game's own (ItemCatalog.All as the game sorts it).
"""
import argparse
import collections
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LUCKS = [1, 10, 100, 1e3, 1e4, 1e6, 1e9, 1e12, 1e15]


def load(path):
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
    items = d["items"]
    return (list(items.values()) if isinstance(items, dict) else items), d.get("worlds") or []


def world_order(worlds, world):
    """A world's number from its name, Id or number."""
    if str(world).isdigit():
        return int(world)
    for w in worlds:
        if str(world).lower() in (str(w.get("Id", "")).lower(), str(w.get("Name", "")).lower()):
            return int(w["Order"])
    raise SystemExit(f"no world {world!r}")


def in_pool(i, order):
    w = i.get("World")
    return not w or int(w) == order


def shares(items, order, luck, key):
    pool = [i for i in items if in_pool(i, order)]
    pool.sort(key=lambda i: -i["Chance"])  # (stable: ties keep the game's order)
    hard = [i for i in pool if i["Chance"] > luck]
    easy = [i for i in pool if i["Chance"] <= luck]
    acc = collections.Counter()
    left = 1.0
    for i in hard:
        p = luck / i["Chance"]
        acc[key(i)] += left * p
        left *= 1 - p
    rest = easy or [i for i in pool if i.get("Rarity") == "Common"] or pool[-1:]
    for i in rest:
        acc[key(i)] += left / len(rest)
    return acc


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("data", nargs="?", default=os.path.join(HERE, "out", "data.json"))
    ap.add_argument("--world", default="Grasslands")
    ap.add_argument("--kinds", action="store_true", help="split structures by Kind")
    a = ap.parse_args()
    items, worlds = load(a.data)
    order = world_order(worlds, a.world)
    if a.kinds:
        key = lambda i: i["Category"] if i["Category"] != "Structure" else "S:" + str(i.get("Kind"))
    else:
        key = lambda i: i["Category"]
    counts = collections.Counter(key(i) for i in items if in_pool(i, order))
    cols = sorted(counts)
    print(f"{a.world}: {sum(counts.values())} items in the pool  " + "  ".join(f"{c} {counts[c]}" for c in cols))
    print("Luck      " + "".join(f"{c[:12]:>13}" for c in cols))
    for luck in LUCKS:
        s = shares(items, order, luck, key)
        t = sum(s.values()) or 1
        print(f"{luck:<9g} " + "".join(f"{s[c] / t:>13.2f}" for c in cols))


if __name__ == "__main__":
    main()
