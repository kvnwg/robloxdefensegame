"""Tests for apply.py and the two games in the data (GameConfig.Castle.On):
  1. castle_tough writes Castle.Tough.Base and Start and nothing else; apply.py castle has nothing left to write.
  2. With Castle.On false the dumped game is the one in out/data.json: no number of today's game moves with the castle's.
  3. With it on exactly the numbers of Data/CastleNumbers.lua differ: monsters, co-op Luck, dice prices.

    python3 tools/balance/apply_tests.py     # needs lune; about 10 s
"""
from __future__ import annotations

import json
import os
import re
import subprocess

import apply
from model import HERE

good = bad = 0


def check(ok, what):
    global good, bad
    good, bad = good + bool(ok), bad + (not ok)
    if not ok:
        print("FAIL", what)


def read(name):
    return open(os.path.join(apply.DATA, name), encoding="utf-8").read()


def dump(*args):
    out = subprocess.run(["lune", "run", "tools/balance/dump_data.luau", *args], cwd=apply.ROOT, capture_output=True, text=True, check=True)
    return json.loads(out.stdout)


def diff(a, b, path=""):
    """Paths at which two dumps differ, with both values."""
    if isinstance(a, dict) and isinstance(b, dict):
        return [d for k in sorted(set(a) | set(b)) for d in diff(a.get(k), b.get(k), f"{path}.{k}")]
    if isinstance(a, list) and isinstance(b, list) and len(a) == len(b):
        return [d for i, (x, y) in enumerate(zip(a, b)) for d in diff(x, y, f"{path}.{x.get('Id', i) if isinstance(x, dict) else i}")]
    return [] if a == b else [(path, a, b)]


# 1. the toughness
gc = read("GameConfig.lua")
new = apply.castle_tough(gc, {"CastleToughBase": 137, "CastleToughStart": 205})
lines = [(a, b) for a, b in zip(gc.split("\n"), new.split("\n")) if a != b]
check(len(lines) == 1 and len(gc.split("\n")) == len(new.split("\n")), "castle_tough changes one line")
check(re.search(r"^\t\tTough = \{ Start = 205, Base = 137, Exponent = 0\.45, RareFrom = 1e6, Rare = 5 \},$", new, re.M), "castle_tough writes Start and Base")
check(apply.castle_tough(new, {"CastleToughBase": 137, "CastleToughStart": 205}) == new, "castle_tough twice")
back = re.search(r"Tough = \{ Start = ([\d.]+), Base = ([\d.]+)", gc)
check(apply.castle_tough(new, {"CastleToughBase": float(back[2]), "CastleToughStart": float(back[1])}) == gc, "castle_tough back again")
k = json.load(open(os.path.join(HERE, "out", "tuned_castle.json"), encoding="utf-8"))["knobs"]
extra = json.load(open(os.path.join(HERE, "out", "report_extra_castle.json"), encoding="utf-8"))
check(apply.castle_tough(gc, extra) == gc, "Castle.Tough is the report's")
check(apply.castle_numbers(k, extra["CoopPresetLuck"], apply.dice_prices(read("Dice.lua")), apply.coop_lucks(read("Worlds.lua"))) == read("CastleNumbers.lua"), "CastleNumbers.lua is the fit's")

# 2. the switch off
now = json.load(open(os.path.join(HERE, "out", "data.json"), encoding="utf-8"))
flags = ["combos" if now["gameConfig"].get("Combos") else "nocombos"]
off = dump("new", "nocastle", *flags)
castle = {".gameConfig.Castle.On"}
for path, a, b in diff(now, off):
    check(path in castle or path.startswith(".gameConfig.Castle.Tough"), f"castles off: {path} is {b}, out/data.json has {a}")

# 3. the switch on
on = dump("new", "castle", *flags)
seen = set()
for path, a, b in diff(off, on):
    m = re.match(r"\.worlds\.(\w+)\.(Waves\.(\w+)|CoopPreset\.Luck)$", path)
    d = re.match(r"\.dice\.(\w+)\.Price$", path)
    if m:
        w = k["Worlds"][m[1]]
        want = {"HealthMult": w["HealthMult"], "HealthGrowthPerWave": w["HealthGrowth"], "BossHealthMult": w["BossHealthMult"],
                "FinalBossMult": w["FinalBossMult"], "LateGrowthPerWave": w.get("LateGrowth"), "LateGrowthFrom": w.get("LateFrom"),
                None: extra["CoopPresetLuck"][m[1]]}[m[3]]
        check(float(apply.num(want)) == float(apply.num(b)), f"castles on: {path} is {b}, not {want}")
        seen.add(m[1])
    elif d:
        check(b == k["DicePrices"][d[1]], f"castles on: {path} is {b}")
    else:
        check(path in castle, f"castles on: {path} changes too, {a} to {b}")
check(len(seen) == 8, f"castles on: monsters of {len(seen)} worlds differ")
print(f"apply: {good} passed, {bad} failed")
raise SystemExit(bad > 0)
