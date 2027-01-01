"""Writes the tuned numbers into the game's data in src/ (the PC session copies them into Studio):
  * Data/Dice.lua         Price and Rebirths (rebirths needed to buy it) of every die
  * Data/Worlds.lua       each world's Waves.HealthMult, HealthGrowthPerWave, BossHealthMult, FinalBossMult, the
                          late growth (LateGrowthFrom, LateGrowthPerWave) where the tuner fits one, and the CoopPreset Luck
  * Data/UpgradeTree.lua  the Roll Speed hex prices
  * Data/GameConfig.lua   Combat.StructureDamageMult
With "castle", the numbers of the game with castles, which count only while GameConfig.Castle.On is true:
  * Data/CastleNumbers.lua  monsters and co-op Luck of every world, dice prices (the whole file is written here)
  * Data/GameConfig.lua     Castle.Tough.Base and Start

    python3 tools/balance/apply.py            # reads out/tuned.json and out/report_extra.json (run tune.py, report.py first)
    python3 tools/balance/apply.py castle     # reads out/tuned_castle.json and out/report_extra_castle.json
"""
from __future__ import annotations

import json
import os
import re
import sys

from model import HERE

ROOT = os.path.dirname(os.path.dirname(HERE))
DATA = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Data")


def num(x: float) -> str:
    """A Lua number with 3 significant figures: 9000, 0.156, 1.72e+04 -> 17200, 3.38e+08."""
    if x == 0:
        return "0"
    if abs(x) >= 1e6:
        m, e = f"{x:.3g}".split("e")
        return f"{m}e+{int(e):02d}"
    if abs(x) >= 100:
        return str(int(float(f"{x:.3g}")))
    return f"{x:.3g}"


def price(x: float) -> str:
    """Dice prices are already rounded to 2 significant figures: whole numbers, 1e+NN from a quadrillion."""
    if x < 1e15:
        return str(int(round(x)))
    m, e = f"{x:.3g}".split("e")
    return f"{m}e+{int(e):02d}"


def written(w):
    """A world's knobs as worlds() writes them into Worlds.lua. tune.py saves the knobs this way, so the report (and
    any check) runs the numbers the game gets: the journey is a staircase (a run clears its last boss or it doesn't),
    and Desert monsters 0.4% weaker moved the 3rd rebirth by 45 minutes."""
    out = {"HealthMult": float(num(w["HealthMult"])), "HealthGrowth": float(f"{w['HealthGrowth']:.4f}"),
           "BossHealthMult": float(num(w["BossHealthMult"])), "FinalBossMult": float(num(w["FinalBossMult"])),
           "LateFrom": None, "LateGrowth": None}
    if w.get("LateFrom") and w.get("LateGrowth"):
        out["LateFrom"], out["LateGrowth"] = int(w["LateFrom"]), float(f"{w['LateGrowth']:.4f}")
    return out


def edit(path, fn):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    t = fn(s)
    if t != s:
        with open(path, "w", encoding="utf-8") as f:
            f.write(t)
    return t != s


def dice(s, k):
    for die, p in k["DicePrices"].items():
        r = k["DiceRebirths"][die]
        pat = re.compile(r'(\{ Id = "' + die + r'",[^\n]*?)Price = [0-9e+.]+,( Rebirths = \d+,)?')
        s, n = pat.subn(lambda m: f"{m.group(1)}Price = {price(p)}, Rebirths = {r},", s)
        assert n == 1, die
    s = s.replace("-- Id, Name, Order, Luck (multiplier), Price (Coins), Rarity (Rarities tier Id, for color), Description.",
                  "-- Id, Name, Order, Luck (multiplier), Price (Coins), Rebirths (rebirths needed before you can buy it: each\n"
                  "-- rebirth unlocks the next group, the ceiling that makes a rebirth necessary), Rarity (Rarities tier Id, for\n"
                  "-- color), Description. Prices and Rebirths come from the balance model (tools/balance/apply.py).")
    return s


def worlds(s, k, coop):
    for wid, w in k["Worlds"].items():
        start = s.index(f'Id = "{wid}", Name =')
        a = s.index("Waves = {", start)
        b = s.index("\n\t\t},", a)
        block = s[a:b]
        block, n = re.subn(r"HealthGrowthPerWave = [0-9.]+,[^\n]*",
                           f"HealthGrowthPerWave = {w['HealthGrowth']:.4f},", block)
        assert n == 1, wid
        block = re.sub(r"\n\t\t\tHealthMult = [^\n]*", "", block)
        block = block.replace(f"HealthGrowthPerWave = {w['HealthGrowth']:.4f},",
                              f"HealthGrowthPerWave = {w['HealthGrowth']:.4f},\n\t\t\tHealthMult = {num(w['HealthMult'])}, "
                              f"FinalBossMult = {num(w['FinalBossMult'])}, -- monster strength (balance model, tools/balance)", 1)
        block, n = re.subn(r"BossHealthMult = [0-9.e+]+", f"BossHealthMult = {num(w['BossHealthMult'])}", block)
        assert n == 1, wid
        # the late growth (Grasslands since 2026-12-18): written after the HealthMult line, or taken out
        block = re.sub(r"\n\t\t\tLateGrowthFrom = [^\n]*", "", block)
        if w.get("LateFrom") and w.get("LateGrowth"):
            i = block.index("-- monster strength (balance model, tools/balance)")
            j = block.index("\n", i)
            block = (block[:j] + f"\n\t\t\tLateGrowthFrom = {int(w['LateFrom'])}, LateGrowthPerWave = {w['LateGrowth']:.4f}, "
                     f"-- from wave {int(w['LateFrom']) + 1} monsters grow this much a wave instead (balance model)" + block[j:])
        s = s[:a] + block + s[b:]
        if coop and wid in coop:
            c = s.index("CoopPreset = {", start)
            e = s.index("\n", c)
            line = re.sub(r"Luck = [0-9e+.]+", f"Luck = {num(coop[wid])}", s[c:e], count=1)
            s = s[:c] + line + s[e:]
    s = s.replace("--   (wave WavesToClear) x FinalBossMult too (WaveMath.Health; numbers from tools/balance/apply.py). SpawnInterval/BreakSeconds in seconds.",
                  "--   (wave WavesToClear) x FinalBossMult too (WaveMath.Health; numbers from tools/balance/apply.py). Optional\n"
                  "--   LateGrowthFrom/LateGrowthPerWave: after wave LateGrowthFrom the growth a wave is LateGrowthPerWave instead.\n"
                  "--   SpawnInterval/BreakSeconds in seconds.")
    s = s.replace("--   Enemies.Health * HealthGrowthPerWave^(wave-1); bosses also x BossHealthMult.",
                  "--   Enemies.Health * HealthMult * HealthGrowthPerWave^(wave-1); bosses also x BossHealthMult, the last boss\n"
                  "--   (wave WavesToClear) x FinalBossMult too (WaveMath.Health; numbers from tools/balance/apply.py).")
    return s


def roll_speed(s, costs):
    a = s.index('{ Id = "RollSpeed"')
    b = s.index("} },", a)
    block = s[a:b]
    it = iter(costs)
    block = re.sub(r"Cost = [0-9e+.]+", lambda m: f"Cost = {price(next(it))}", block)
    return s[:a] + block + s[b:]


def combat_line(s, key, x, comment):
    """Set GameConfig.Combat.<key> = x: in place when the line is there, else right after BossDamageTakenMult."""
    line = f"\t\t{key} = {num(x)}, -- {comment}"
    pat = re.compile(r"^\t\t" + key + r" = [^\n]*$", re.M)
    if pat.search(s):
        return pat.sub(lambda m: line, s, count=1)
    i = s.index("\t\tBossDamageTakenMult")
    j = s.index("\n", i) + 1
    return s[:j] + line + "\n" + s[j:]


def structure_mult(s, x):
    return combat_line(s, "StructureDamageMult", x, "a monster's hit on placed things = its Damage x the world's monster "
                       "strength x this (WaveMath.StructureDamage; balance model)")


def castle_tough(s, extra):
    """Castle.Tough.Base and Start (what a wall takes before anything is rolled)."""
    out, n = re.subn(r"(Tough = \{ Start = )[\d.]+(, Base = )[\d.]+", lambda m: f"{m[1]}{extra['CastleToughStart']:g}{m[2]}{extra['CastleToughBase']:g}", s)
    assert n == 1, "Castle.Tough not found"
    return out


CASTLE_NUMBERS = """-- CastleNumbers: what is different in the game with castles (GameConfig.Castle.On). Data.Worlds and Data.Dice put these over
-- their own numbers while the switch is on; with it off nobody reads this. The monsters are fitted to somebody who builds a
-- castle, which holds a wave off until its clock runs out. What a wall takes is GameConfig.Castle.Tough.
-- Written by the balance model (python3 tools/balance/apply.py castle): don't change a number here, change a target
-- (tools/balance/targets.json, Castle) and fit again. Waves: as in Data.Worlds. CoopLuck: CoopPreset.Luck, where it is another.
-- Prices: the dice that cost something else.
return {
	Worlds = {
%s
	},
	Prices = {
%s
	},
}
"""


def castle_numbers(k, coop, dice_now, coop_now):
    """Data/CastleNumbers.lua. dice_now, coop_now: what the dice cost and the co-op presets' Luck without castles."""
    worlds_, prices = [], []
    for wid, w in k["Worlds"].items():
        late = f"LateGrowthFrom = {w['LateFrom']}, LateGrowthPerWave = {w['LateGrowth']:.4f}, " if w.get("LateFrom") and w.get("LateGrowth") else ""
        luck = f", CoopLuck = {num(coop[wid])}" if float(num(coop[wid])) != coop_now[wid] else ""
        worlds_.append(f"\t\t{wid} = {{ Waves = {{ HealthMult = {num(w['HealthMult'])}, HealthGrowthPerWave = {w['HealthGrowth']:.4f}, {late}"
                       f"BossHealthMult = {num(w['BossHealthMult'])}, FinalBossMult = {num(w['FinalBossMult'])} }}{luck} }},")
    for die, p in k["DicePrices"].items():
        if float(p) != float(dice_now[die]):
            prices.append(f"\t\t{die} = {price(p)},")
    return CASTLE_NUMBERS % ("\n".join(worlds_), "\n".join(prices))


def dice_prices(s):
    return {m[1]: float(m[2]) for m in re.finditer(r'\{ Id = "(\w+)",[^\n]*? Price = ([0-9e+.]+),', s)}


def coop_lucks(s):
    out = {}
    for m in re.finditer(r'\n\t\tId = "(\w+)", Name =', s):
        out[m[1]] = float(re.compile(r"CoopPreset = \{ Luck = ([0-9e+.]+)").search(s, m.end())[1])
    return out


def main_castle():
    k = json.load(open(os.path.join(HERE, "out", "tuned_castle.json"), encoding="utf-8"))["knobs"]
    extra = json.load(open(os.path.join(HERE, "out", "report_extra_castle.json"), encoding="utf-8"))
    path = os.path.join(DATA, "CastleNumbers.lua")
    old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
    data = {name: open(os.path.join(DATA, name + ".lua"), encoding="utf-8").read() for name in ("Dice", "Worlds")}
    new = castle_numbers(k, extra["CoopPresetLuck"], dice_prices(data["Dice"]), coop_lucks(data["Worlds"]))
    changed = ["CastleNumbers"] if new != old else []
    with open(path, "w", encoding="utf-8") as f:
        f.write(new)
    if edit(os.path.join(DATA, "GameConfig.lua"), lambda s: castle_tough(s, extra)):
        changed.append("GameConfig (Castle.Tough)")
    print("updated:", ", ".join(changed) or "nothing")


def final_boss_mult(s, x, hits):
    return combat_line(s, "FinalBossDamageTakenMult", x, "the last boss (wave WavesToClear) deals this fraction of its "
                       f"Damage to players instead: {hits} hits kill you with no Health upgrades, in every world "
                       "(WaveMath.PlayerHitMult; balance model, targets FinalBossHits)")


def main():
    tuned = json.load(open(os.path.join(HERE, "out", "tuned.json"), encoding="utf-8"))
    extra = json.load(open(os.path.join(HERE, "out", "report_extra.json"), encoding="utf-8"))
    k = tuned["knobs"]
    changed = []
    if edit(os.path.join(DATA, "Dice.lua"), lambda s: dice(s, k)):
        changed.append("Dice")
    if edit(os.path.join(DATA, "Worlds.lua"), lambda s: worlds(s, k, extra.get("CoopPresetLuck"))):
        changed.append("Worlds")
    rs = k.get("RollSpeedCosts") or extra.get("RollSpeedCosts")
    if rs and edit(os.path.join(DATA, "UpgradeTree.lua"), lambda s: roll_speed(s, rs)):
        changed.append("UpgradeTree")
    if extra.get("StructureDamageMult") and edit(os.path.join(DATA, "GameConfig.lua"),
                                                 lambda s: structure_mult(s, extra["StructureDamageMult"])):
        changed.append("GameConfig")
    if extra.get("FinalBossDamageTakenMult") and edit(os.path.join(DATA, "GameConfig.lua"),
                                                      lambda s: final_boss_mult(s, extra["FinalBossDamageTakenMult"],
                                                                                extra.get("FinalBossHits", 2))):
        changed.append("GameConfig (last boss)")
    print("updated:", ", ".join(changed) or "nothing")


if __name__ == "__main__":
    main_castle() if "castle" in sys.argv[1:] else main()
