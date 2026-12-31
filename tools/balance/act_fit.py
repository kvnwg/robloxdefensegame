"""Fits the new turrets' DPS (Data.TurretActRules Dps.Crowd, one number a tier) to what the old turrets did.

Why: an old turret's DPS was for one monster, and against a horde it did that several times over; a new one's DPS is all it does.
Everything else in the game that is strong or weak next to turrets (spiked rings, barracks, traps, monsters' hits on walls, prices)
was set against the old ones, so the new ones have to do as much as they did: then monsters keep their strength and the tuner
(tune.py) only has to correct what is left. How: the old game's reference player is played (sim.py); at every wave that costs
them a good part of their damage, their best N new turrets have to do as much against that wave's horde as their best N old ones.
Dps.Crowd[tier] is moved until they do, the waves counted by how much of the work that tier's turrets do, every stretch of the
game (a power of ten of Luck) as much as every other, and neighbouring tiers held together a little (SMOOTH). At the end tiers
that came out weaker than a commoner one share one number (rising), so a rarer turret always has more DPS (the user's ask).
The old game is counted as the model always did, with monsters from four sides (SideCrowd off): that is what everything was
set against. (In a pile at the base the old blasts, lines and auras really did 2 to 15 times that, act_share.luau old: the
game was easier than the model said. The new turrets are counted by what was measured, so the targets now hold for real.)
Bosses aren't fitted: a new turret does more to a lone boss than an old one, and the tuner's boss health takes that up.

    lune run tools/balance/dump_data.luau old > old.json
    lune run tools/balance/dump_data.luau new > new.json
    python3 tools/balance/act_fit.py old.json new.json [write]

write: puts the numbers into src/ReplicatedStorage/Shared/Data/TurretActRules.lua (nobody edits them by hand, D20)."""
import math
import os
import re
import sys

import numpy as np

from model import HERE, RARITY_ORDER, Defence, GameData, load_calibration, turret_output
from sim import Policy, Sim

STEPS = 30
SMOOTH = 0.15  # how much a tier's number leans on its neighbours': this share of an average tier's weight
RULES_LUA = os.path.join(HERE, "..", "..", "src", "ReplicatedStorage", "Shared", "Data", "TurretActRules.lua")


def waves_played(gd, cal):
    """Every wave the old reference player fought: (world, wave, loadout, monster health, needed crowd values, old horde DPS)."""
    out, last = [], []
    best = Defence.best

    def spy(self, lo, hp, *a, **k):
        r = best(self, lo, hp, *a, **k)
        last.append((lo, hp, a, r))
        return r

    check = Sim.wave_check

    def wave_check(self, p, world, wave, rolls, bosses=True):
        last.clear()
        r = check(self, p, world, wave, rolls, bosses)
        lo, hp, a, d = last[0]  # (by day)
        out.append((world, wave, lo, hp, a, d[0], r[1]))
        return r

    Defence.best, Sim.wave_check = spy, wave_check
    try:
        Sim(gd, cal, Policy(max_hours=60, max_rebirths=6)).run()
    finally:
        Defence.best, Sim.wave_check = best, check
    return out


def by_tier(d, lo, hp, pile):
    """Horde DPS of the best N of a loadout, by tier (as Defence.best adds it up)."""
    outs, _, _ = d.outcomes(lo.luck, lo.mutation_mult)
    vals = []
    for item, mm, p in outs:
        rank, horde, _ = turret_output(item, mm * d.trait * lo.dmg_mult, hp, d.cal, rate_mult=lo.rate_mult, pile=pile)
        vals.append((rank, horde, p, RARITY_ORDER.index(item.rarity)))
    vals.sort(key=lambda v: -v[0])
    lam = lo.rolls * np.cumsum([v[2] for v in vals])
    dens = np.zeros(len(vals))
    for k in range(1, lo.turrets + 1):
        term, cdf = np.exp(-lam), np.zeros_like(lam)
        for i in range(k):
            cdf += term
            term = term * lam / (i + 1)
        dens += np.diff(np.concatenate(([0.0], 1 - cdf)))
    sums = np.zeros(len(RARITY_ORDER))
    for v, w in zip(vals, dens):
        sums[v[3]] += w * v[1]
    return sums


def rising(value, weight):
    """The nearest rising row of numbers (weighted, by their logarithm): neighbours in the wrong order share their middle."""
    blocks = []  # [sum of weight x log, weight, how many]
    for v, w in zip(value, weight):
        w = max(w, 1e-3)
        blocks.append([w * math.log(v), w, 1])
        while len(blocks) > 1 and blocks[-2][0] / blocks[-2][1] > blocks[-1][0] / blocks[-1][1]:
            a = blocks.pop()
            blocks[-1] = [x + y for x, y in zip(blocks[-1], a)]
    return [math.exp(b[0] / b[1]) for b in blocks for _ in range(b[2])]


def main():
    old, new = GameData(sys.argv[1]), GameData(sys.argv[2])
    cal = load_calibration()
    played, seen = [], set()
    for x in waves_played(old, dict(cal, SideCrowd=False)):
        world, wave, lo, hp, a, horde, load = x
        key = (world, wave, lo.turrets, round(math.log10(lo.luck) * 4), round(math.log10(max(lo.rolls, 1)) * 4))
        if 0.35 <= load <= 1.5 and key not in seen:
            seen.add(key)
            played.append(x)
    print(f"{len(played)} waves of the old reference player that cost 35% to 150% of their damage")
    decade = [int(math.log10(max(x[2].luck, 1))) for x in played]
    share = [1 / decade.count(d) for d in decade]
    start = new.raw["turretActRules"]["Dps"]["Crowd"]
    now = {t: float(start[t]) for t in RARITY_ORDER}
    base = {i.id: (i.damage, i.unit, i.rarity) for i in new.items if i.act}
    defence = {}
    for step in range(STEPS):
        for i in new.items:
            if i.act:
                f = now[i.rarity] / float(start[i.rarity])
                i.damage, i.unit = base[i.id][0] * f, base[i.id][1] * f
        move, weight, off = np.zeros(10), np.zeros(10), []
        for (world, wave, lo, hp, a, horde, load), w in zip(played, share):
            d = defence.get(world) or defence.setdefault(world, Defence(new, world, cal))
            s = by_tier(d, lo, hp, a[4])
            r = math.log(horde / s.sum())
            off.append(r)
            move += w * r * s / s.sum()
            weight += w * s / s.sum()
        lam = SMOOTH * weight.sum() / 10
        was = [math.log(now[t] / float(start[t])) for t in RARITY_ORDER]
        for k, t in enumerate(RARITY_ORDER):
            near = [was[j] for j in (k - 1, k + 1) if 0 <= j < 10]
            want = (weight[k] * was[k] + 0.7 * move[k] + lam * sum(near) / len(near)) / (weight[k] + lam)
            now[t] = float(start[t]) * math.exp(want)
        if step in (0, STEPS - 1):
            q = np.exp(np.percentile(off, [10, 50, 90]))
            print(f"step {step}: the old ones do x{q[1]:.2f} of the new ones' horde damage (middle; x{q[0]:.2f} to x{q[2]:.2f} for 8 in 10 waves)")
    print("before rising:", {t: float(f"{v:.2g}") for t, v in now.items()})
    fit = {t: float(f"{v:.2g}") for t, v in zip(RARITY_ORDER, rising([now[t] for t in RARITY_ORDER], weight))}
    row = sorted((i for i in new.items if i.act), key=lambda i: i.chance)
    dps = [base[i.id][0] * i.rate * fit[i.rarity] / float(start[i.rarity]) for i in row]
    wrong = [f"{b.id} under {a.id}" for a, b, x, y in zip(row, row[1:], dps, dps[1:]) if y <= x]
    print("every rarer turret has more DPS" if not wrong else "NOT RISING: " + ", ".join(wrong))
    print("waves that tier's turrets carry:", {t: round(float(w), 1) for t, w in zip(RARITY_ORDER, weight)})
    print("Dps.Crowd was", start)
    print("Dps.Crowd fit", fit)
    if "write" in sys.argv[3:]:
        with open(RULES_LUA, encoding="utf-8") as f:
            s = f.read()
        text = ", ".join(f"{t} = {fit[t]:g}" for t in RARITY_ORDER[:7]) + ",\n\t\t\t" + ", ".join(f"{t} = {fit[t]:g}" for t in RARITY_ORDER[7:])
        s, n = re.subn(r"Crowd = \{[^}]*\}", "Crowd = { " + text + " }", s, count=1)
        assert n == 1
        with open(RULES_LUA, "w", encoding="utf-8") as f:
            f.write(s)
        print("written")


if __name__ == "__main__":
    main()
