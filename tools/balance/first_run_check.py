"""The same first runs in the model and on the game's own server code: how hard the model thinks each wave was for the very
turrets that stood in first_run_real.luau (their odds, mutation and trait, by day), and whether it was held.
  python3 tools/balance/first_run_check.py <first_run_real lines> [data.json]"""
import json
import os
import sys
from collections import Counter, defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from first_run import FirstRun  # noqa: E402
from model import GameData  # noqa: E402
from sim import Policy, Sim  # noqa: E402


class Check:
    def __init__(self, gd):
        self.s = Sim(gd, policy=Policy())
        self.fr = FirstRun(self.s, 300)
        self.k = {it.id: i for i, it in enumerate(self.fr.rm.pool)}
        self.muts = {m["Id"]: m["Multiplier"] for m in gd.raw["mutations"]} if "mutations" in gd.raw else {}
        self.traits = {t["Id"]: t for t in gd.traits}

    def mult(self, tid, mutation, trait):
        t = self.traits.get(trait)
        act = bool(self.fr.rm.pool[self.k[tid]].act)
        m = (act and t.get("Act") or t).get("Modifiers", {}) if t else {}
        return (self.muts.get(mutation, 1) if mutation else 1) * m.get("Damage", 1) * m.get("FireRate", 1)

    def load(self, row):
        w, h, b = row["Wave"], 0.0, 0.0
        _, _, needs = self.fr.threat(w)
        for tid, mutation, trait in row["Turrets"]:
            v = self.fr.value(self.k[tid], self.mult(tid, mutation, trait), w, 0)
            h, b = h + v[0], b + v[1]
        nh, nb = needs[0]
        return nh / max(h, 1e-9) + (nb / max(b, 1e-9) if nb else 0)


def rows(path):
    return [json.loads(x) for x in open(path, encoding="utf-8") if x.startswith("{")]


def main():
    path = [a for a in sys.argv[1:]]
    c = Check(GameData(path[1]) if len(path) > 1 else GameData())
    R = rows(path[0])
    by = defaultdict(list)
    for r in R:
        r["Load"] = c.load(r)
        by[r["Wave"]].append(r)
    runs = len({r["Seed"] for r in R})
    print(f"{runs} runs")
    print("wave  came to it  lost there  of which the model says lost  |  the model's load: middle of those who held / who lost  |  turrets destroyed  seconds")
    mid = lambda x: sorted(x)[len(x) // 2] if x else float("nan")  # noqa: E731
    for w, v in sorted(by.items()):
        lost = [r for r in v if not r["Held"]]
        print(f"{w:4d}  {len(v):10d}  {len(lost):10d}  {sum(r['Load'] > 1 for r in lost):27d}  |  {mid([r['Load'] for r in v if r['Held']]):6.2f} / {mid([r['Load'] for r in lost]):.2f}"
              f"{'':36s}|  {sum(r.get('Lost', 0) for r in v) / len(v):.1f}  {mid([r['Seconds'] for r in v]):.0f}", dict(Counter(r.get("Why") for r in lost)))
    for a, b in ((0, .1), (.1, .2), (.2, .3), (.3, .5), (.5, 1), (1, 99)):
        v = [r for r in R if a <= r["Load"] < b]
        if v:
            print(f"load {a} to {b}: {len(v)} waves, lost {sum(not r['Held'] for r in v) / len(v):.0%}")


if __name__ == "__main__":
    main()
