"""Keeps what act_share.luau measured where the model reads it (measured/act_share.json) and prints it.

  lune run tools/balance/act_share.luau new boss > a.jsonl
  lune run tools/balance/act_share.luau new sides=1 alive=25 health=0.07,0.25,1,4 seconds=30 > b.jsonl   (alive=50 too)
  lune run tools/balance/act_share.luau new sides=1 alive=130 health=0.07,0.25,1,4 seconds=30 > c.jsonl
  lune run tools/balance/act_share.luau new sides=4 alive=300 health=0.02,0.07,0.25,1,4 seconds=30 > d.jsonl
  lune run tools/balance/act_share.luau new flood health=0.002,0.02 seconds=20 > e.jsonl
  python3 tools/balance/act_share.py a.jsonl b.jsonl c.jsonl d.jsonl e.jsonl   adds them (turrets measured again are replaced;
                                                                       the same turret with other seeds is averaged)
  python3 tools/balance/act_share.py                                   only prints the table

The piles are the game's: half of a wave of 50 (wave 1), of 100 (wave 5) and of 260 (waves 25 to 30), from one side, and a
late wave with as many alive as may be, from four. Shares are of the DPS of a turret's odds before the cut for holding or
moving monsters (Data.TurretActRules Dps.Soft); Soft is that cut, kept so a turret that isn't measured yet can take the
middle of its neighbours (model.ActShare)."""
import json
import os
import statistics
import sys

from model import ACT_SHARE_JSON, RARITY_ORDER, load_json


def main():
    d = load_json(ACT_SHARE_JSON) if os.path.exists(ACT_SHARE_JSON) else {"Turrets": {}}
    T = d["Turrets"]
    fresh = {}
    for path in sys.argv[1:]:
        with open(path, encoding="utf-8") as f:
            for line in f:
                r = json.loads(line)
                if not r["New"]:
                    continue
                if "Bad" in r:
                    sys.exit(f"{r['Id']}: {r['Bad']}")
                t = T.setdefault(r["Id"], {"Tier": r["Tier"], "Soft": 1, "Boss": 0.0, "Piles": {}})
                t["Tier"], t["Soft"] = r["Tier"], r["Soft"]
                if "Boss" in r:
                    t["Boss"] = r["Boss"]
                    continue
                key = (r["Id"], "Flood" if r.get("Flood") else str(r["Pile"]))
                if key not in fresh:
                    fresh[key] = {}
                fresh[key].setdefault(r["H"], []).append(r["Share"])
                curve = {"H": sorted(fresh[key]), "Share": [float(f"{statistics.mean(fresh[key][h]):.3g}") for h in sorted(fresh[key])]}
                if r.get("Flood"):
                    t["Flood"] = curve
                else:
                    t["Piles"][key[1]] = {"Sides": r["Sides"], **curve}
    if len(sys.argv) > 1:
        rows = [f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in
                sorted(T.items(), key=lambda kv: (RARITY_ORDER.index(kv[1]["Tier"]), kv[0]))]
        with open(ACT_SHARE_JSON, "w", encoding="utf-8") as f:
            f.write('{"About": "act_share.luau: share of the DPS of its odds each new turret does to a horde, by how many monsters stand '
                    'there (Piles) and their health in seconds of that DPS (H), and against a lone boss (Boss)",\n "Turrets": {\n'
                    + ",\n".join(rows) + "\n }}\n")
    piles = sorted({k for t in T.values() for k in t["Piles"]}, key=int)
    for tier in RARITY_ORDER:
        for i, t in T.items():
            if t["Tier"] == tier:
                print(f"{tier:10} {i:16} soft {t['Soft']:<5} boss {t['Boss']:<6}",
                      "   ".join((["flood: " + " ".join(f"{x:5.2f}" for x in t["Flood"]["Share"])] if "Flood" in t else []) + [f"{k}: " + " ".join(f"{x:5.2f}" for x in t["Piles"][k]["Share"]) for k in piles if k in t["Piles"]]))
    for k in piles:
        H = next(t["Piles"][k]["H"] for t in T.values() if k in t["Piles"])
        some = [t for t in T.values() if k in t["Piles"] and t["Piles"][k]["H"] == H]
        print(f"middle of all, {k} alive: health", H, "share",
              [round(statistics.median(t["Piles"][k]["Share"][n] / t["Soft"] for t in some), 2) for n in range(len(H))], "(before Soft)")


if __name__ == "__main__":
    main()
