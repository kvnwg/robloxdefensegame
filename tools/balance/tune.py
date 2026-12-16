"""Tuner for Roll a Defense: finds monster strength per world and dice prices that hit the targets in targets.json.

What it changes (everything else stays as the data has it):
  * Dice[i].Rebirths            rebirths needed to buy a die (targets DiceGates): each rebirth raises the Luck ceiling
  * Worlds[k].Waves.HealthMult  monster health per world (new field, x on top of everything else)
  * Worlds[k].Waves.HealthGrowthPerWave   how fast monsters grow within the world
  * Worlds[k].Waves.BossHealthMult, FinalBossMult (new)   how big a bump the bosses are
  * Dice[i].Price               so each rebirth comes at the target hour

How:
  1. The difficulty curve, from the model alone. A few "anchor" players (a fresh profile, and the strongest player of
     each cycle between rebirths) must get stuck at set waves (targets Walls). Between anchors each world climbs at
     its own rate, and a new world starts a little easier than the last one ended (targets WorldStepBack). Bosses are
     a set bump above the waves around them (BossSpike, FinalBossSpike).
  2. Rounds of: dice prices per cycle (bisection on the full player simulation) until each rebirth comes at its target
     hour; then from each rebirth point, a player who doesn't rebirth, to see where they get stuck; then the anchors
     are corrected by how much stronger or weaker the simulated player was than assumed, and the curve is refit.

    python3 tools/balance/tune.py [rounds]     # writes out/tuned.json
"""
from __future__ import annotations

import copy
import json
import math
import os
import sys
import time

from model import HERE, GameData, load_calibration, load_json
from sim import Policy, Profile, Sim, hours
import tune_lib

TARGETS_JSON = os.path.join(HERE, "targets.json")
TUNED_JSON = os.path.join(HERE, "out", "tuned.json")


def log(*a):
    print(*a, flush=True)


def at(P):
    """(world, wave) of a progress point."""
    return (P - 1) // 100 + 1, (P - 1) % 100 + 1


class Knobs:
    """The numbers the tuner owns, kept apart from the game data until a Sim is built with them."""

    def __init__(self, gd: GameData, targets):
        self.gd = gd
        order = {d["Id"]: i for i, d in enumerate(gd.dice)}
        tops = sorted((int(r), order[die]) for r, die in targets["DiceGates"].items())
        self.gates = [next((r for r, top in tops if i <= top), tops[-1][0]) for i in range(len(gd.dice))]
        self.groups = {}
        for i, r in enumerate(self.gates):
            self.groups.setdefault(r, []).append(i)
        self.world = {k: {"HealthMult": 1.0, "HealthGrowth": gd.world(k)["Waves"]["HealthGrowthPerWave"],
                          "BossHealthMult": gd.world(k)["Waves"]["BossHealthMult"], "FinalBossMult": 1.0}
                      for k in range(1, 9)}
        # starter dice: Wooden and the dice a new profile can buy with its starting Coins keep their data price, so the
        # first run doesn't depend on the tuned prices
        self.start_coins = targets.get("StartCoins", 300)
        self.starter = {i for i, d in enumerate(gd.dice) if self.gates[i] == 0 and d["Price"] <= self.start_coins}
        self.scale = {r: 10.0 ** (3 + 3 * r) for r in self.groups}  # price level per group (its first die's price)
        self.slope = targets["PriceSlope"]

    def prices(self):
        """Price of every die: the starter dice keep their price from the data (what a new profile's Coins buy); in
        each group the price grows as (Luck / Luck of the group's first die) ^ PriceSlope from the group's level."""
        out = [0.0] * len(self.gd.dice)
        prev = 0.0
        for r in sorted(self.groups):
            idx = [i for i in self.groups[r] if i not in self.starter]
            for i in self.starter & set(self.groups[r]):
                out[i] = float(self.gd.dice[i]["Price"])
                prev = max(prev, out[i])
            if not idx:
                continue
            base = self.gd.dice[idx[0]]["Luck"]
            for i in idx:
                L = self.gd.dice[i]["Luck"]
                p = max(self.scale[r] * (L / base) ** self.slope, prev * 1.5)  # never cheaper than the die before
                out[i] = round_price(p)
                prev = out[i]
        return out

    def scales(self):
        return {k: dict(v) for k, v in self.world.items()}

    def sim_knobs(self):
        return {"DicePrices": self.prices(), "DiceRebirths": self.gates}

    def dump(self):
        return {
            "DiceRebirths": {d["Id"]: self.gates[i] for i, d in enumerate(self.gd.dice)},
            "DicePrices": {d["Id"]: p for d, p in zip(self.gd.dice, self.prices())},
            "PriceScale": {str(r): s for r, s in self.scale.items()},
            "Worlds": {self.gd.world(k)["Id"]: dict(self.world[k]) for k in range(1, 9)},
        }


def round_price(p):
    """Round to 2 significant figures so prices read cleanly in the shop."""
    if p < 100:
        return float(max(5, round(p / 5) * 5))
    e = 10 ** (math.floor(math.log10(p)) - 1)
    return float(round(p / e) * e)


def bisect(f, lo, hi, n=36):
    """Largest x in [lo, hi] with f(x) true, for f true below some point and false above it."""
    if not f(lo):
        return lo
    if f(hi):
        return hi
    for _ in range(n):
        mid = (lo + hi) / 2
        if f(mid):
            lo = mid
        else:
            hi = mid
    return lo


class Tuner:
    def __init__(self, targets=None, cal=None):
        self.gd = GameData()
        self.t = targets or load_json(TARGETS_JSON)
        self.cal = cal or load_calibration()
        self.k = Knobs(self.gd, self.t)
        self.defence = Sim(self.gd, self.cal).defence  # shared: roll and defence caches don't depend on the knobs
        self.correction = [1.0] * (len(self.t["Walls"]) + 2)  # per anchor: simulated strength / assumed strength
        self.snaps = {}  # cycle -> the simulated player's profile just before the rebirth that ends the cycle
        self._traces, self._secs = {}, {}
        self.probe = self.sim()

    def sim(self, policy=None):
        return Sim(self.gd, self.cal, policy or Policy(max_hours=200, max_rebirths=6), scales=self.k.scales(),
                   knobs=self.k.sim_knobs(), defence=self.defence)

    # --- anchors ---------------------------------------------------------------------------------------------------
    def profile(self, r):
        """r = -1: a fresh profile with the best die its starting Coins buy. Else the strongest player of cycle r
        (between rebirth r and r + 1): their profile from the last simulation if there is one (or a guess), with the
        top die of the cycle."""
        gd = self.gd
        prices = self.k.prices()
        if r < 0:
            p = Profile()
            p.die = max(i for i, d in enumerate(gd.dice) if self.k.gates[i] == 0 and prices[i] <= p.coins)
            return p
        if r in self.snaps:
            p = copy.deepcopy(self.snaps[r])
        else:
            p = Profile(rebirths=r)
            full = r >= 2
            for bid, b in gd.tree.items():
                n = len(b["Hexes"])
                p.tree[bid] = n if full else min(n, [4, 7][r])
            p.rs = {"Damage": r}
            p.total_item_rolls = 2e5 if r >= 1 else 2e4
        top = max(self.k.groups[r]) if r in self.k.groups else len(gd.dice) - 1
        p.die = top
        p.rebirths = r
        return p

    def shop_trace(self, world, r):
        """Run Shop levels in effect at each wave of a run from wave 1 (the reference player's buying rules)."""
        key = (world, r, round(math.log10(self.probe.coin_mult(self.profile(r))), 2))
        if key in self._traces:
            return self._traces[key]
        sim = self.probe
        p = self.profile(r)
        p.coins = 0.0
        cm, wb = sim.coin_mult(p), sim.wave_bonus(p)
        shop, run_coins, spent, trace = {}, 0.0, 0.0, []
        for w in range(1, 101):
            trace.append(dict(shop))
            th = sim.threat[world].wave(w)
            c = (th["spawned"] * th["coin_per_kill"] * (1 + 0.10 * shop.get("CoinGain", 0)) + th["boss_coins"]) * cm
            c += th["clear_coins"] * cm * wb
            p.coins += c
            run_coins += c
            spent += sim.shop_run(p, shop, run_coins * sim.pol.run_shop_share - spent, w, world)
        self._traces[key] = trace
        return trace

    def run_seconds(self, world, wave):
        """Seconds from the start of a run to wave `wave`, at the normal pace."""
        key = (world, wave)
        if key not in self._secs:
            t = self.gd.gc["Run"]["FirstWaveDelay"]
            for w in range(1, wave):
                th = self.probe.threat[world].wave(w)
                t += th["seconds"] + self.cal["WaveTail"] + self.cal["Break"]
            self._secs[key] = t
        return self._secs[key]

    def loadout(self, r, world, wave):
        """Defence of the anchor player at a wave of a run: rolls so far, Run Shop bought so far."""
        sim = self.probe
        p = self.profile(r)
        shop = self.shop_trace(world, r)[wave - 1]
        roll_s = sim.roll_seconds(p)
        rolls = self.run_seconds(world, wave) / roll_s / sim.defence[world].rm.rolls_per_item
        return dict(luck=sim.luck(p, shop.get("RunLuck", 0)) * self.correction[r + 1], turrets=sim.turret_cap(p, shop),
                    dmg_mult=sim.dmg_mult(p, shop), rate_mult=1 + 0.06 * shop.get("TurretFireRate", 0),
                    mut=sim.mutation_mult(p), rolls=rolls)

    def hold(self, world, wave, lo, scale=None, regular=True):
        return tune_lib.hold(self.probe, world, wave, scale=scale or self.k.world[world], regular_only=regular, **lo)

    def first_fail(self, world, r, scale, upto=100, regular=True):
        """First wave (1..upto) the anchor player of cycle r can't hold in a run from wave 1; upto + 1 if none."""
        for w in range(1, upto + 1):
            if regular and w % 10 == 0:
                continue
            if self.hold(world, w, self.loadout(r, world, w), scale, regular) > 1:
                return w
        return upto + 1

    def need(self, world, wave, scale=None):
        """Monster health a second the defence must kill on a regular wave (the curve's measure of difficulty)."""
        th = self.probe.threat[world]
        old = th.scale
        th.scale = scale or self.k.world[world]
        w = th.wave(wave)
        th.scale = old
        return w["hp_total"] / (w["seconds"] + self.cal["Slack"])

    def fit_M(self, world, wave, r, g):
        """HealthMult that makes `wave` the first regular wave the cycle-r anchor can't hold, at growth g."""
        base = dict(self.k.world[world], HealthGrowth=g)
        lm = bisect(lambda m: self.first_fail(world, r, dict(base, HealthMult=10 ** m), upto=wave) >= wave, -8, 40)
        return 10 ** lm

    def fit_M_to_need(self, world, wave, need, g):
        """HealthMult that makes this regular wave need `need` health a second, at growth g."""
        base = dict(self.k.world[world], HealthGrowth=g)
        lm = bisect(lambda m: self.need(world, wave, dict(base, HealthMult=10 ** m)) <= need, -8, 40)
        return 10 ** lm

    # --- 1. the difficulty curve -----------------------------------------------------------------------------------
    def fit_curve(self):
        """Grasslands: growth and level from two anchors (a fresh profile's first game over, the strongest cycle-0
        player's wall). Every other world climbs at its growth per wave (targets Growth); a world with a wall in it
        gets the level that puts the wall there, Sky Realm the level the last cycle clears, and the worlds between
        take a level in between (by how hard their first wave is)."""
        W = self.t["Walls"]
        w_a, w_b = self.t["FirstLossTarget"], at(W[0])[1]

        def g_ok(lg):  # growth low enough that the strongest cycle-0 player still holds w_b
            g = 10 ** lg
            m = self.fit_M(1, w_a, -1, g)
            return self.first_fail(1, 0, dict(self.k.world[1], HealthMult=m, HealthGrowth=g), upto=w_b) >= w_b

        g1 = 10 ** bisect(g_ok, 0.0, math.log10(1.4), n=24)
        self.k.world[1].update(HealthGrowth=g1, HealthMult=self.fit_M(1, w_a, -1, g1))
        anchors = {1: self.need(1, 1)}
        for r, P in enumerate(W[1:], start=1):
            world, wave = at(P)
            g = self.growth(world)
            self.k.world[world].update(HealthGrowth=g, HealthMult=self.fit_M(world, wave, r, g))
            anchors[world] = self.need(world, 1)
        # Sky Realm: the last cycle holds every regular wave at FinalClearLoad
        last, g8 = len(W), self.growth(8)

        def ok8(lm):
            sc = dict(self.k.world[8], HealthMult=10 ** lm, HealthGrowth=g8)
            return all(self.hold(8, w, self.loadout(last, 8, w), sc) <= self.t["FinalClearLoad"] for w in (50, 80, 95, 99))

        self.k.world[8].update(HealthGrowth=g8, HealthMult=10 ** bisect(ok8, -8, 40))
        anchors[8] = self.need(8, 1)
        ks = sorted(anchors)
        for k in range(1, 9):
            if k in anchors:
                continue
            lo = max(a for a in ks if a < k)
            hi = min(a for a in ks if a > k)
            f = (k - lo) / (hi - lo)
            start = 10 ** ((1 - f) * math.log10(anchors[lo]) + f * math.log10(anchors[hi]))
            g = self.growth(k)
            self.k.world[k].update(HealthGrowth=g, HealthMult=self.fit_M_to_need(k, 1, start, g))
        self.fit_bosses()

    def growth(self, k):
        over = self.t.get("Growth", {}).get(str(k)) or self.t.get("Growth", {}).get("default")
        return over or self.gd.world(k)["Waves"]["HealthGrowthPerWave"]

    def step_back(self, k):
        """How many waves of world k-1 a player goes back by entering world k (its wave 1 is as hard as world k-1's
        wave 100 - this). Negative: world k starts harder than world k-1 ended."""
        start = self.need(k, 1)
        for w in range(100, 0, -1):
            if self.need(k - 1, w) <= start:
                return 100 - w
        return 100

    WHO = {1: 0, 2: 1, 3: 2, 4: 3, 5: 3, 6: 3, 7: 4, 8: 4}

    def fit_bosses(self):
        """Boss health per world so a boss wave needs BossSpike x the Luck of the wave before it, and the last boss of
        the world FinalBossSpike x (for the anchor player of the cycle that plays that world)."""
        for k in range(1, 9):
            r = self.WHO[k]
            for wave, spike, key in ((50, self.t["BossSpike"], "BossHealthMult"), (100, self.t["FinalBossSpike"], "FinalBossMult")):
                lo = self.loadout(r, k, wave)
                kw = {x: v for x, v in lo.items() if x != "luck"}
                L = tune_lib.luck_needed(self.probe, k, wave - 1, scale=self.k.world[k], **kw) * spike
                lo2 = dict(lo, luck=L)

                def ok(lm):
                    sc = dict(self.k.world[k], **{key: 10 ** lm})
                    return tune_lib.hold(self.probe, k, wave, scale=sc, **lo2) <= 1

                self.k.world[k][key] = 10 ** bisect(ok, -6, 12)

    # --- 2. prices for the target hours ----------------------------------------------------------------------------
    def cycle_time(self, r, start, cap_hours):
        """Hours to rebirth r + 1, starting from `start` = (t, profile just before rebirth r) or None (fresh).
        Returns (hours, snapshot just before rebirth r + 1)."""
        s = self.sim(Policy(max_hours=cap_hours, max_rebirths=r + 1))
        if start is None:
            s.run(stop_rebirths=r + 1, until_hours=cap_hours)
        else:
            t0, prof = start
            p = copy.deepcopy(prof)
            s.do_rebirth(p)
            s.shop_permanent(p)
            s.events.append({"t": t0, "event": f"rebirth {r}", "rebirths": r - 1, "luck": s.luck(p)})
            s.run(p=p, t0=t0, stop_rebirths=r + 1, until_hours=cap_hours)
        ev = [e for e in s.events if e["event"].startswith("rebirth")]
        if len(s.snapshots) >= 1 and len(ev) >= (r + 1 if start is None else 2):
            snap = s.snapshots[-1]
            return hours(snap[0]), snap
        return math.inf, None

    def tune_prices(self):
        start = None
        for r, target in enumerate(self.t["RebirthHours"]):
            if r not in self.k.groups:
                break
            best = None
            center = math.log10(self.k.scale[r])
            lo_s, hi_s = max(0.0, center - 4), center + 4
            for _ in range(13):
                mid = (lo_s + hi_s) / 2
                self.k.scale[r] = 10 ** mid
                h, snap = self.cycle_time(r, start, target * 3)
                if best is None or abs(math.log(h / target)) < abs(math.log(best[1] / target)):
                    best = (mid, h, snap)
                if h > target:
                    hi_s = mid
                else:
                    lo_s = mid
                if abs(h - target) / target < 0.03:
                    break
            self.k.scale[r] = 10 ** best[0]
            log(f"  rebirth {r + 1}: price level {self.k.scale[r]:.3g} -> {best[1]:.2f} h (target {target} h)")
            if best[2] is None:
                log("  (stopped: that rebirth never comes)")
                break
            start = best[2]

    # --- 3. walls -----------------------------------------------------------------------------------------------------
    def measure(self):
        """The reference player; then from each rebirth point, the same player who doesn't rebirth."""
        n = len(self.t["RebirthHours"])
        s = self.sim(Policy(max_hours=max(self.t["RebirthHours"]) * 3, max_rebirths=n))
        s.run()
        times = [hours(e["t"]) for e in s.events if e["event"].startswith("rebirth")]
        walls = []
        for r, (t0, prof) in enumerate(s.snapshots):
            self.snaps[r] = copy.deepcopy(prof)
        for r, (t0, prof) in enumerate(s.snapshots[: len(self.t["Walls"])]):
            nxt = times[r + 1] if r + 1 < len(times) else hours(t0) + 4
            span = max(1.0, (nxt - hours(t0)) * self.t["WallHoursFactor"])
            b = self.sim(Policy(rebirth=False, max_hours=999, max_rebirths=99))
            b.run(p=copy.deepcopy(prof), t0=t0, until_hours=hours(t0) + span)
            walls.append({"cycle": r, "from_h": hours(t0), "hours": span, "P": b.p.frontier, "P_at_rebirth": prof.frontier})
        first_loss = next((x["run_P"] for x in s.samples if x["run_P"] < 100), None)
        return s, times, walls, first_loss

    def correct(self, walls, first_loss):
        """How much stronger the simulated player was than the anchor assumed, from where they really got stuck:
        the Luck the anchor needs at the measured wall over the Luck it needs at the target wall."""
        def ratio(r, world, P_meas, P_target):
            def need_at(w):
                lo = self.loadout(r, world, w)
                kw = {x: v for x, v in lo.items() if x != "luck"}
                return tune_lib.luck_needed(self.probe, world, w, scale=self.k.world[world], regular_only=True, **kw)
            wm, wt = at(max(1, P_meas))[1], at(P_target)[1]
            wm = wm if wm % 10 else wm - 1
            a, b = need_at(max(1, min(99, wm))), need_at(wt)
            return max(0.01, min(100.0, a / b)) if math.isfinite(a) and math.isfinite(b) and b > 0 else 1.0

        for w in walls:
            r = w["cycle"]
            target = self.t["Walls"][r]
            world = at(target)[0]
            P = w["P"] + 1  # the first wave they couldn't hold
            if at(P)[0] != world:  # stuck in another world: step by a fixed factor
                f = 10.0 if P > target else 0.1
            else:
                f = ratio(r, world, P, target)
            self.correction[r + 1] *= f ** 0.8
        if first_loss:
            f = ratio(-1, 1, first_loss + 1, self.t["FirstLossTarget"])
            self.correction[0] *= f ** 0.8
        self._traces.clear()

    def run(self, rounds=4):
        t0 = time.time()
        history = []
        for rnd in range(rounds):
            log(f"round {rnd + 1}: difficulty curve")
            self.fit_curve()
            self.probe = self.sim()
            for k in range(1, 9):
                v = self.k.world[k]
                log(f"  {self.gd.world(k)['Name']:<15} HealthMult {v['HealthMult']:9.3g}  growth {v['HealthGrowth']:.4f}"
                    f"  boss x{v['BossHealthMult']:.3g}  last boss x{v['FinalBossMult']:.3g}")
            log(f"round {rnd + 1}: dice prices")
            self.tune_prices()
            log(f"round {rnd + 1}: walls")
            s, times, walls, first_loss = self.measure()
            log(f"  first game over of a fresh profile: P={first_loss} (target {self.t['FirstLossTarget']})")
            for w in walls:
                log(f"  cycle {w['cycle']}: P={w['P_at_rebirth']} at the rebirth; without it, {w['hours']:.1f} h later: "
                    f"P={w['P']} (target {self.t['Walls'][w['cycle']]})")
            history.append({"round": rnd + 1, "rebirth_hours": times, "walls": walls, "first_loss": first_loss,
                            "correction": list(self.correction), "knobs": self.k.dump()})
            off = max([abs(w["P"] - self.t["Walls"][w["cycle"]]) for w in walls] + [0])
            if off <= 6 and rnd > 0:
                break
            self.correct(walls, first_loss)
        out = {"targets": self.t, "knobs": self.k.dump(), "history": history, "seconds": time.time() - t0}
        os.makedirs(os.path.dirname(TUNED_JSON), exist_ok=True)
        with open(TUNED_JSON, "w", encoding="utf-8") as f:
            json.dump(out, f, indent=1)
        log(f"wrote {TUNED_JSON} in {time.time() - t0:.0f} s")
        return out


if __name__ == "__main__":
    Tuner().run(rounds=int(sys.argv[1]) if len(sys.argv) > 1 else 4)
