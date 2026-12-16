"""What share of rolls lands on each category (and each structure Kind) at a given Luck.

Runs the D1 roll rule on the game's own data dump: rarest first, items with Chance <= Luck are skipped,
each remaining item hits with Luck / Chance, the first hit wins, otherwise a random skipped item
(a random Common if none was skipped). Luck multipliers (D2) don't change the split, so they are left out.

    lune run tools/balance/dump_data.luau > tools/balance/out/data.json
    python3 tools/balance/roll_share.py [data.json] [--world Grasslands] [--kinds]

Use it before adding items: each new structure dilutes turret rolls a little.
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
    return list(items.values()) if isinstance(items, dict) else items


def shares(items, world, luck, key):
    pool = [i for i in items if not i.get("World") or i.get("World") == world]
    pool.sort(key=lambda i: -i["Chance"])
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
    items = load(a.data)
    if a.kinds:
        key = lambda i: i["Category"] if i["Category"] != "Structure" else "S:" + str(i.get("Kind"))
    else:
        key = lambda i: i["Category"]
    counts = collections.Counter(key(i) for i in items if not i.get("World") or i.get("World") == a.world)
    cols = sorted(counts)
    print(f"{a.world}: {sum(counts.values())} items in the pool  " + "  ".join(f"{c} {counts[c]}" for c in cols))
    print("Luck      " + "".join(f"{c[:12]:>13}" for c in cols))
    for luck in LUCKS:
        s = shares(items, a.world, luck, key)
        t = sum(s.values()) or 1
        print(f"{luck:<9g} " + "".join(f"{s[c] / t:>13.2f}" for c in cols))


if __name__ == "__main__":
    main()
