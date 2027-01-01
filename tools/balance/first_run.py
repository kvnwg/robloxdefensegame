"""A new player's first Grasslands run with real dice: what they roll, when they buy which die, and where the run ends.

The model (sim.py) plays the average bag. Here every roll is rolled: a new profile (Data.Dice.Start, targets StartCoins)
gets the First Round Buff's rolls, then rolls through the waves, places its best turrets as EQUIP BEST does (random
mutations and traits), and meets each wave by a random clock of day and night (night_spread.py: START pressed by hand, or
AUTO WAVE). Waves, Coins and loads are the model's. Three players:
  shops    spends the starting Coins, then buys in every break, whatever is the best value for its Coins (the model's new
           player: targets Early is fitted to it)
  waits    spends the starting Coins, then shops only after the run
  hoards   never buys anything
  python3 tools/balance/first_run.py [runs] [--data out/data.json] [--start Wooden] [--coins 300]
                                     [--die Stone=500] [--hex Luck=400] [--odds TubeMan=4] [--waves HealthMult=0.6]
                                     [--castle 0.5]
--start, --coins, --die, --hex, --odds and --waves try other numbers than the data's. In a dump of the game with castles
(--data) they all build one, as calibration "Castle" has it (Learn: bit by bit); --castle is the share of that they get
out of it, 0 = never builds. Read-only. report.py uses play()."""
from __future__ import annotations

import os
import random
import sys
from collections import Counter

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from model import HERE, GameData, load_calibration, load_json, turret_output, wave_needs  # noqa: E402
from sim import Policy, Sim  # noqa: E402

WORLD = 1


class FirstRun:
    def __init__(self, s: Sim, coins: float, seed: int = 11):
        self.s, self.coins = s, coins
        self.rng, self.np = random.Random(seed), np.random.default_rng(seed)
        self.D = s.defence[WORLD]
        self.rm = self.D.rm
        gd = s.gd
        self.commons = [i.id for i in self.rm.pool if i.category == "Turret" and i.rarity == "Common"]
        self.traits = {}
        for act in (False, True):
            f, w = [], []
            for t in gd.traits:
                if "Turret" in t["AppliesTo"]:
                    m = (act and t.get("Act") or t).get("Modifiers", {})
                    f.append(m.get("Damage", 1) * m.get("FireRate", 1))
                    w.append(t["Weight"])
            self.traits[act] = (f, w)
        self.muts = self.rm.mutation_probs(1.0)
        dn = gd.world(WORLD)["Mechanics"]["DayNight"]
        self.cycle, self.night = dn["CycleSeconds"], dn["NightFraction"]
        self._P, self._v, self._th = {}, {}, {}

    def threat(self, w):
        if w not in self._th:
            th = self.s.threat[WORLD].wave(w)
            hm, sm, _ = self.s.daynight[WORLD]
            needs = [wave_needs(th, self.s.cal, n, True, sp) for n, sp in ((1.0, 1.0), (hm, sm))]
            self._th[w] = (th, hm, needs)
        return self._th[w]

    def items(self, luck, n):
        """What n item rolls give at this Luck, the Luck multipliers of the chains counted in."""
        key = round(luck, 4)
        if key not in self._P:
            P = self.rm.item_probs(luck)
            self._P[key] = P / P.sum()
        return self.np.choice(len(self.rm.pool), size=n, p=self._P[key])

    def value(self, k, mult, w, night):
        key = (k, round(mult, 4), w, night)
        if key not in self._v:
            th, hm, _ = self.threat(w)
            m = hm if night else 1.0
            r = turret_output(self.rm.pool[k], mult, th["avg_hp"] * m, self.s.cal, th["crowd"], th["shield"], th["boss_shield"],
                              self.D.shield_mult, 1.0, th["pile"])
            self._v[key] = (r[1], r[2])
        return self._v[key]

    def share(self, t0, t1):
        """How much of this stretch of the run is night (a run starts at 10% of the day)."""
        n = max(1, int((t1 - t0) / 2))
        return sum(((t0 + (i + 0.5) * (t1 - t0) / n) / self.cycle + 0.1) % 1 >= 1 - self.night for i in range(n)) / n

    def run(self, shop="waits", auto=False, upto=60):
        s, rng = self.s, self.rng
        p = s.new_profile(coins=self.coins)
        if shop != "hoards":
            s.shop_permanent(p)
        q0 = 1 / self.rm.rolls_per_item
        cap0 = s.turret_cap(p, 1)
        bag, seen, log = [], Counter(), {"buys": [], "first": None, "pulls": []}
        t, due = 0.0, 0.0
        pilot = 1 + s.cal["Pilot"]["Share"] * (s.cal["Pilot"]["Mult"] - 1)
        use = s.cal["Castle"]["Use"]

        def roll(rolls, w):
            n = int(self.np.binomial(rolls, q0))
            sell = 0.0
            for k in self.items(s.luck(p), n):
                item = self.rm.pool[k]
                sell += float(self.rm.sell[k])
                if item.category != "Turret":
                    continue
                seen[item.id] += 1
                log["pulls"].append((w, item.rarity == "Common"))
                u, mult = rng.random(), 1.0
                for m, pm in self.muts:
                    if u < pm:
                        mult = m
                        break
                    u -= pm
                f, wt = self.traits[bool(item.act)]
                mult *= rng.choices(f, wt)[0]
                bag.append((item.damage * item.rate * mult, int(k), mult))
            bag.sort(reverse=True)
            del bag[8:]
            return sell

        roll_s = s.roll_seconds(p)
        roll(s.gc["AutoRoll"]["FirstRoundRolls"], 0)
        log["first"] = dict(seen)
        t = s.gc["AutoRoll"]["FirstRoundRolls"] * roll_s + (s.gc["Run"]["FirstWaveDelay"] if auto else rng.uniform(2, 25))
        end = upto
        for w in range(1, upto + 1):
            th, _, needs = self.threat(w)
            if w > 1:
                t += s.cal["Break"] if auto else rng.uniform(2, 20)
            dm, n = s.dmg_mult(p), s.turret_cap(p, w)
            loads = []
            for night in (0, 1):
                h = b = 0.0
                for i, (_, k, mult) in enumerate(bag[:n]):
                    up = pilot if i == 0 else 1.0
                    v = self.value(k, mult * dm, w, night)
                    h, b = h + up * v[0], b + up * v[1]
                nh, nb = needs[night]
                loads.append((nh / max(h, 1e-9), nb / max(b, 1e-9) if nb else 0.0))
            (hd, bd), (hn, bn) = loads
            rush = min(5.0, max(1.0, 1 / max(hd + bd, 1e-9)))
            f = rng.uniform(0.6, 1.4)
            spawn = min(th["total"] / th["per_sec"] / rush, th["max_seconds"])
            kn, kb = self.share(t, t + max(spawn * f, 1)), self.share(t, t + 0.5)
            load = hd + kn * (hn - hd) + bd + kb * (bn - bd)
            live = (spawn + s.cal["WaveTail"] * min(1, max(0.3, load))) * f
            if load > 1:
                end = w - 1
                t += live
                break
            if th["castle"]:  # behind a castle one fights on until the clock runs out (sim.py)
                live = max(live, min(1, load) * (th["castle"]["Hold"] * use + 5))
            t += live
            spawned = min(th["total"], th["per_sec"] * rush * th["max_seconds"])
            cm = s.coin_mult(p)
            p.coins += (spawned * th["coin_per_kill"] + th["boss_coins"]) * cm * s.pickup + th["clear_coins"] * cm * s.wave_bonus(p)
            due += live / roll_s
            k = int(due)
            due -= k
            p.coins += roll(k, w) * s.pol.sell_share * (1 + s.tree_value(p, "SellValue"))
            if shop == "shops":
                s.purchases = []
                s.shop_permanent(p)
                log["buys"] += [(w, t, kind, what, n) for _, kind, what, _, _, n in s.purchases]
                roll_s = s.roll_seconds(p)
        log.update(end=end, t=t, coins=p.coins, luck=s.luck(p), seen=seen, cap0=cap0)
        return log


def play(s: Sim, coins: float, runs: int = 1500, seed: int = 11, players=("waits", "shops", "hoards")):
    """{player: [log, ...]} of `runs` first runs each: half with START pressed by hand, half with AUTO WAVE."""
    fr = FirstRun(s, coins, seed)
    return fr, {shop: [fr.run(shop, auto=i % 2 == 1) for i in range(runs)] for shop in players}


def commons(fr, logs):
    """(how many of the Common turrets a player has seen in the free rolls, by the end of the run, and who saw each)."""
    C = fr.commons
    n = len(logs)
    first = sum(sum(c in x["first"] for c in C) for x in logs) / n
    ever = sum(sum(c in x["seen"] for c in C) for x in logs) / n
    return first, ever, {c: (sum(c in x["first"] for x in logs) / n, sum(c in x["seen"] for x in logs) / n) for c in C}


def common_share(logs, lo, hi):
    """The share of the turrets rolled from wave lo to hi that are Commons."""
    a = [c for x in logs for w, c in x["pulls"] if lo <= w <= hi]
    return sum(a) / max(len(a), 1)


def ends(logs):
    c = Counter(x["end"] + 1 for x in logs)
    return c, sorted(c.elements())[len(logs) // 2]


def boughts(logs):
    """What the player who shops in the breaks buys: {thing: (share of runs, median wave it is bought after, minutes)}."""
    out = {}
    for x in logs:
        done = set()
        for w, t, kind, what, n in x["buys"]:
            key = (kind, what, n)
            if key not in done:
                done.add(key)
                out.setdefault(key, []).append((w, t / 60))
    return {k: (len(v) / len(logs), sorted(v)[len(v) // 2][0], sorted(a[1] for a in v)[len(v) // 2]) for k, v in out.items()}


def main():
    a = sys.argv[1:]
    runs = int(a[0]) if a and not a[0].startswith("-") else 1500
    opt = lambda k: [a[i + 1] for i, x in enumerate(a[:-1]) if x == k]  # noqa: E731
    gd = GameData(opt("--data")[0]) if opt("--data") else GameData()
    by = {d["Id"]: d for d in gd.dice}
    for x in opt("--die"):
        k, v = x.split("=")
        by[k]["Price"] = float(v)
    for x in opt("--hex"):
        k, v = x.split("=")
        gd.tree[k]["Hexes"][0]["Cost"] = float(v)
    for x in opt("--odds"):
        k, v = x.split("=")
        for i in gd.items.values() if isinstance(gd.items, dict) else gd.items:
            if i.id == k:
                i.chance = float(v)
    for x in opt("--waves"):
        k, v = x.split("=")
        gd.world(WORLD)["Waves"][k] = float(v)
    cal = load_calibration()
    if opt("--castle"):
        cal["Castle"] = dict(cal["Castle"], Use=float(opt("--castle")[0]))
    s = Sim(gd, cal, policy=Policy())
    if opt("--start"):
        s.start_die = next(i for i, d in enumerate(gd.dice) if d["Id"] == opt("--start")[0])
    coins = float(opt("--coins")[0]) if opt("--coins") else load_json(os.path.join(HERE, "targets.json")).get("StartCoins", 300)
    fr, res = play(s, coins, runs)
    p = s.new_profile(coins=coins)
    s.shop_permanent(p)
    print(f"new player: {gd.dice[p.die]['Id']} die, {coins:g} Coins, buys {dict((k, v) for k, v in p.tree.items() if v)}, "
          f"{p.coins:g} left, Luck {s.luck(p):.2f}")
    for who, logs in res.items():
        first, ever, each = commons(fr, logs)
        c, med = ends(logs)
        print(f"{who}: Commons seen {first:.1f} of {len(fr.commons)} in the free rolls, {ever:.1f} in the run; "
              + ", ".join(f"{k} {u:.0%}/{v:.0%}" for k, (u, v) in each.items()))
        print("   Commons among the turrets rolled: free rolls " + f"{common_share(logs, 0, 0):.0%}, waves 1-5 {common_share(logs, 1, 5):.0%}, "
              f"6-10 {common_share(logs, 6, 10):.0%}, 11-20 {common_share(logs, 11, 20):.0%}, 21-30 {common_share(logs, 21, 30):.0%}")
        print(f"   lost at wave (median {med}; {sorted(x['t'] for x in logs)[len(logs) // 2] / 60:.0f} min): "
              + ", ".join(f"{w}: {n / len(logs):.0%}" for w, n in sorted(c.items()) if n / len(logs) >= 0.015))
        if who == "shops":
            b = sorted(boughts(logs).items(), key=lambda kv: kv[1][1])
            print("   buys (share of runs, after wave, minute): " + ", ".join(
                f"{k[1] + ' die' if k[0] == 'die' else k[1] + ' ' + str(k[2])} {v[0]:.0%} w{v[1]} {v[2]:.1f}" for k, v in b if v[0] > 0.3))


if __name__ == "__main__":
    main()
