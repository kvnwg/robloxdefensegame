"""Where a new player's first Grasslands run ends when its waves fall in the day or at night by a real clock.

The model counts Grasslands' nights by their share of the day (Sim.daynight, 40%): every wave carries 40% of the night
penalty. In the game a monster's health and speed are set when it spawns (RunManager statsFor, DayNightService): a run
starts at phase 0.1 of a 240 s day, night is its last 40%, and a boss spawns at its wave's start, so a boss is all day
or all night. This plays the model's own day and night loads of every wave through random clocks:
  START: the player presses START 2 to 20 s into each break (and 2 to 25 s after the 20 free rolls);
  AUTO:  AUTO WAVE on (15 s before the first wave, 5 s breaks).
Wave lengths come from the model (the Rush included) x a random 0.6 to 1.4. It prints where the runs end.

  python3 tools/balance/night_spread.py [runs]

Read-only: it writes nothing. This is the average bag on random clocks; first_run.py rolls the dice too, which spreads
the ends far more, and the report uses that one (docs/design-review/balance/MODEL.md section 8)."""
from __future__ import annotations

import copy
import os
import random
import statistics
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from model import HERE, Loadout, load_json, wave_needs  # noqa: E402
from sim import Policy, Sim  # noqa: E402


def parts(s, p, world, wave, item_rolls, bosses):
    """The wave's load in four parts, as Sim.wave_check builds it: (horde, boss) by day and at full night."""
    th = s.threat[world].wave(wave)
    lo = Loadout(luck=s.luck(p), rolls=item_rolls, turrets=s.turret_cap(p, wave), dmg_mult=s.dmg_mult(p),
                 mutation_mult=s.mutation_mult(p))
    cut = s.cal["MechanicCut"].get(str(world), 1.0)
    hm, sm, _ = s.daynight[world]
    out = []
    for night, speed in ((1.0, 1.0), (hm, sm)):
        horde, boss = s.defence[world].best(lo, th["avg_hp"] * night, ((th["boss_hp"] or 0) * night) or None,
                                            th["shield"], th["boss_shield"], th["crowd"], th["pile"])
        need_h, need_b = wave_needs(th, s.cal, night, bosses, speed)
        out += [need_h / max(horde * cut, 1e-9), (need_b / max(boss * cut, 1e-9) if need_b else 0.0)]
    return th, out


def trace(s, prof):
    """Every Grasslands wave of this profile's first run as Sim.play_run plays it (keep_going): the four load parts
    and the wave's spawn and live seconds."""
    rows, orig = [], s.wave_check

    def check(p, world, wave, item_rolls, bosses=True):
        res = orig(p, world, wave, item_rolls, bosses)
        th, (hd, bd, hn, bn) = parts(s, p, world, wave, item_rolls, bosses)
        share = s.daynight[world][2]
        mix = (1 - share) * (hd + bd) + share * (hn + bn)
        assert abs(mix - res[1]) < 1e-6 * max(1.0, res[1]), (wave, mix, res[1])  # the same load as the model's
        rush = min(5.0, max(1.0, 1 / max(hd + bd, 1e-9)))
        spawn = min(th["total"] / th["per_sec"] / rush, th["max_seconds"])
        rows.append({"wave": wave, "day": (hd, bd), "night": (hn, bn), "spawn": spawn,
                     "live": spawn + s.cal["WaveTail"] * min(1, max(0.3, hd + bd))})
        return res

    s.wave_check = check
    try:
        s.play_run(copy.deepcopy(prof), 1, 1, 0.0, keep_going=True, upto=100)
    finally:
        s.wave_check = orig
    return rows, s.roll_seconds(prof)


def load_at(r, horde_night, boss_night):
    (hd, bd), (hn, bn) = r["day"], r["night"]
    return hd + horde_night * (hn - hd) + bd + boss_night * (bn - bd)


def end_fixed(rows, k):
    """The last wave held when every wave carries share k of the night (the model: k = 0.4)."""
    for r in rows:
        if load_at(r, k, k) > 1:
            return r["wave"] - 1
    return 100


def spread(s: Sim, coins: float, runs: int = 3000, seed: int = 7):
    """A new player's first Grasslands run on s's numbers: the start die and `coins` spent as Sim.shop_permanent
    spends them. Returns the player, the last wave held by day / at the model's share / at full night, and Counters
    of the last wave held over `runs` random clocks with START pressed by hand and with AUTO WAVE on."""
    dn = s.gd.world(1)["Mechanics"]["DayNight"]
    cycle, night = dn["CycleSeconds"], dn["NightFraction"]
    rng = random.Random(seed)

    def is_night(t):
        return ((t / cycle + 0.1) % 1) >= 1 - night  # a run starts at 10% of the day

    def night_share(t0, t1):
        if t1 <= t0:
            return 1.0 if is_night(t0) else 0.0
        step, t, n, tot = max((t1 - t0) / 40, 0.25), t0, 0.0, 0.0
        while t < t1:
            dt = min(step, t1 - t)
            n += dt if is_night(t + dt / 2) else 0.0
            tot += dt
            t += dt
        return n / tot

    def end_random(rows, roll_s, auto):
        t = 20 * roll_s + (15 if auto else rng.uniform(2, 25))  # the 20 free rolls, then the first wave
        for r in rows:
            if r["wave"] > 1:
                t += 5 if auto else rng.uniform(2, 20)  # the break: AUTO WAVE's 5 s, or when START is pressed
            f = rng.uniform(0.6, 1.4)
            if load_at(r, night_share(t, t + r["spawn"] * f), 1.0 if is_night(t) else 0.0) > 1:
                return r["wave"] - 1
            t += r["live"] * f
        return 100

    p = s.new_profile(coins=coins)
    s.shop_permanent(p)
    rows, roll_s = trace(s, p)
    share = s.daynight[1][2]
    return {"player": p, "rows": rows, "share": share,
            "fixed": (end_fixed(rows, 0.0), end_fixed(rows, share), end_fixed(rows, 1.0)),
            "start": Counter(end_random(rows, roll_s, False) for _ in range(runs)),
            "auto": Counter(end_random(rows, roll_s, True) for _ in range(runs)), "runs": runs}


def main():
    runs = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
    s = Sim(policy=Policy())  # the game as the data in src/ has it
    coins = load_json(os.path.join(HERE, "targets.json")).get("StartCoins", 300)
    r = spread(s, coins, runs)
    p = r["player"]
    print(f"new player: {s.gd.dice[p.die]['Id']} die, upgrades {dict((k, v) for k, v in p.tree.items() if v)}, "
          f"{round(p.coins)} Coins left")
    day, mid, allnight = r["fixed"]
    print(f"every wave at a share of the night: by day the last wave held is {day}, at the model's {r['share']:.0%} "
          f"{mid}, all night {allnight}")
    for key, name in (("start", "START pressed"), ("auto", "AUTO WAVE")):
        c = r[key]
        ends = sorted(c.elements())
        spread_txt = ", ".join(f"wave {w}: {100 * n / runs:.0f}%" for w, n in sorted(c.items()) if n / runs >= 0.005)
        print(f"{name}: {runs} random clocks; last wave held (median {statistics.median(ends):g}): {spread_txt}")
    print("day load (night load) of waves 18 to 30:",
          ", ".join(f"{x['wave']}: {sum(x['day']):.2f} ({sum(x['night']):.2f})" for x in r["rows"] if 18 <= x["wave"] <= 30))


if __name__ == "__main__":
    main()
