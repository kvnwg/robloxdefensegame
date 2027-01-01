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
With a dump of the game with castles (dump_data.luau new castle > x.json; BALANCE_DATA=x.json) it fits that game and writes
out/tuned_castle.json: monsters only, the dice keep the prices they have (targets Castle).
"""
from __future__ import annotations

import copy
import json
import math
import os
import sys
import time

from model import HERE, GameData, load_calibration, load_json, out_json, wave_needs
from sim import Policy, Profile, Sim, hours
import tune_lib
from apply import written

TARGETS_JSON = os.path.join(HERE, "targets.json")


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
                          "BossHealthMult": gd.world(k)["Waves"]["BossHealthMult"], "FinalBossMult": 1.0,
                          "LateFrom": gd.world(k)["Waves"].get("LateGrowthFrom"),
                          "LateGrowth": gd.world(k)["Waves"].get("LateGrowthPerWave")}
                      for k in range(1, 9)}
        # starter dice: Wooden and the dice a new profile can buy with its starting Coins keep their data price, so the
        # first run doesn't depend on the tuned prices
        self.start_coins = targets.get("StartCoins", 300)
        names = targets.get("StarterDice") or ["Wooden", "Stone", "Iron"]
        self.starter = {i for i, d in enumerate(gd.dice) if self.gates[i] == 0 and d["Id"] in names}
        self.scale = {r: 10.0 ** (3 + 3 * r) for r in self.groups}  # price level per group (its first die's price)
        # groups whose rebirth has no hour target keep a fixed price level (targets PriceLevels)
        for r, lvl in (targets.get("PriceLevels") or {}).items():
            if int(r) in self.scale:
                self.scale[int(r)] = float(lvl)
        # worlds kept at fixed numbers (targets Pinned): the tuner doesn't fit them
        self.pinned = {int(k): dict(v) for k, v in (targets.get("Pinned") or {}).items()}
        for k, v in self.pinned.items():
            self.world[k].update(dict({"LateFrom": None, "LateGrowth": None}, **v))
        # worlds that keep their numbers up to a wave and climb faster after it (targets Keep): LateGrowth is fitted
        self.keep = {int(k): dict(v) for k, v in (targets.get("Keep") or {}).items() if int(k) not in self.pinned}
        for k, v in self.keep.items():
            self.world[k].update({x: v[x] for x in ("HealthMult", "HealthGrowth", "BossHealthMult") if x in v},
                                 LateFrom=int(v["UpTo"]))
            if not self.world[k].get("LateGrowth"):
                self.world[k]["LateGrowth"] = self.world[k]["HealthGrowth"]
        # worlds whose first waves are fitted to the load a fresh profile meets there, and which climb faster after
        # them (targets Early): HealthMult, HealthGrowth, BossHealthMult and LateGrowth are fitted
        self.early = {int(k): dict(v) for k, v in (targets.get("Early") or {}).items()
                      if int(k) not in self.pinned and int(k) not in self.keep}
        for k, v in self.early.items():
            self.world[k]["LateFrom"] = int(v["UpTo"])
            if not self.world[k].get("LateGrowth"):
                self.world[k]["LateGrowth"] = self.world[k]["HealthGrowth"]
        self.targeted = len(targets["RebirthHours"])  # groups 0 .. targeted-1 are tuned; later ones are the post-game
        self.slope = targets["PriceSlope"]
        self.bridge = targets.get("StarterBridge", True)
        step = targets.get("DiceStep") or {}
        self.step_min, self.step_max = float(step.get("Min", 1.5)), float(step.get("Max", 8))
        self.keep_prices = set(targets.get("KeepPrices") or [])  # groups whose dice cost what the data says (targets Castle)
        # Roll Speed hexes at the proposed prices (tune_lib.roll_speed_proposal), so the tuned journey uses them
        self.roll_speed = tune_lib.roll_speed_proposal(gd)[1]

    def prices(self):
        """Price of every die: the starter dice keep their price from the data (what a new profile's Coins buy); in
        each group the price grows as (Luck / Luck of the group's first die) ^ PriceSlope from the group's level.
        A group that holds starter dice (the first one) bridges the gap above them (targets StarterBridge): its other
        dice climb one smooth curve, the same price step for the same Luck step, from the last starter die to the
        group's top die, whose price stays level x (Luck ratio) ^ PriceSlope. Until 2026-12-17 the curve started at
        the level itself, so the shop read 100, 250, then 56,000 (user: "how the fuck does dice price go from 100 to
        250 to 56000???").
        The groups after the last rebirth target (the post-game) are priced by post_scale.
        Last, the whole ladder is put in order (targets DiceStep): in shop order every die costs at least Min and at
        most Max times the die before it. Until 2026-12-17 each group was priced on its own (a rebirth sets you back
        to the Wooden die and 0 Coins), so a group could start below the last group's top die: Sunfire 1B, then
        Aurora 400M."""
        out = [0.0] * len(self.gd.dice)
        for r in sorted(self.groups):
            prev = 0.0
            if r >= self.targeted:
                prev = max([out[i] for i in range(len(out)) if self.gates[i] < r] or [0.0])
            idx = [i for i in self.groups[r] if i not in self.starter]
            starters = sorted(self.starter & set(self.groups[r]))
            for i in starters:
                out[i] = float(self.gd.dice[i]["Price"])
                prev = max(prev, out[i])
            if not idx:
                continue
            base = self.gd.dice[idx[0]]["Luck"]
            bridge = None
            if self.bridge and starters:
                last = max(starters, key=lambda i: self.gd.dice[i]["Luck"])
                L0, p0 = self.gd.dice[last]["Luck"], out[last]
                top_L = self.gd.dice[idx[-1]]["Luck"]
                top = self.level(r) * (top_L / base) ** self.slope
                if p0 > 0 and top > p0 and top_L > L0:
                    bridge = (L0, p0, math.log(top / p0) / math.log(top_L / L0))
            for i in idx:
                L = self.gd.dice[i]["Luck"]
                if bridge:
                    L0, p0, e = bridge
                    p = p0 * (L / L0) ** e
                else:
                    p = self.level(r) * (L / base) ** self.slope
                out[i] = max(p, prev * self.step_min)  # never cheaper than the die before
                if r in self.keep_prices:
                    out[i] = float(self.gd.dice[i]["Price"])
                prev = out[i]
        # the whole ladder in shop order: each die lo..hi times the one before (the starter dice keep their price)
        lo, hi = self.step_min, self.step_max
        prev = 0.0
        for i in sorted(range(len(out)), key=lambda i: (self.gd.dice[i].get("Order", i), i)):
            if i in self.starter or self.gates[i] in self.keep_prices:
                prev = max(prev, out[i])
                continue
            p = out[i]
            if prev > 0:
                p = min(max(p, prev * lo), prev * hi)
            out[i] = round_price(p)
            prev = out[i]
        return out

    def level(self, r):
        return self.scale[r] if r < self.targeted else self.post_scale(r)

    def post_scale(self, r):
        """Price level of a group no rebirth target covers (the post-game dice): a straight line through the log10
        price levels of the last three tuned groups, carried on to group r."""
        tuned = sorted(g for g in self.scale if 0 < g < self.targeted)[-3:]
        if len(tuned) < 2:
            return self.scale[r]
        ys = [math.log10(self.scale[g]) for g in tuned]
        mx, my = sum(tuned) / len(tuned), sum(ys) / len(ys)
        slope = sum((x - mx) * (y - my) for x, y in zip(tuned, ys)) / sum((x - mx) ** 2 for x in tuned)
        return 10 ** (my + slope * (r - mx))

    def scales(self):
        return {k: dict(v) for k, v in self.world.items()}

    def sim_knobs(self):
        return {"DicePrices": self.prices(), "DiceRebirths": self.gates, "RollSpeedCosts": self.roll_speed}

    def dump(self):
        return {
            "DiceRebirths": {d["Id"]: self.gates[i] for i, d in enumerate(self.gd.dice)},
            "DicePrices": {d["Id"]: p for d, p in zip(self.gd.dice, self.prices())},
            "PriceScale": {str(r): self.level(r) for r in self.scale},
            "Worlds": {self.gd.world(k)["Id"]: dict(self.world[k]) for k in range(1, 9)},
            "RollSpeedCosts": list(self.roll_speed),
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
        self.tuned_json = out_json("tuned", self.gd)
        if (self.gd.gc.get("Castle") or {}).get("On"):
            self.t = dict(self.t, **{k: v for k, v in (self.t.get("Castle") or {}).items() if not k.startswith("_")})
        self.cal = cal or load_calibration()
        self.k = Knobs(self.gd, self.t)
        self.defence = Sim(self.gd, self.cal).defence  # shared: roll and defence caches don't depend on the knobs
        self.correction = [1.0] * (len(self.t["Walls"]) + 2)  # per anchor: simulated strength / assumed strength
        self.snaps = {}  # cycle -> the simulated player's profile just before the rebirth that ends the cycle
        self.anchor_prof = {}  # cycle -> the strongest simulated player of the cycle (see profile)
        self._traces = {}
        self.probe = self.sim()

    def sim(self, policy=None):
        return Sim(self.gd, self.cal, policy or Policy(max_hours=200, max_rebirths=6), scales=self.k.scales(),
                   knobs=self.k.sim_knobs(), defence=self.defence)

    # --- anchors ---------------------------------------------------------------------------------------------------
    def profile(self, r):
        """The anchor player of a cycle. r = -1: a fresh profile after spending its starting Coins (as the simulated
        player does). Else the strongest player of cycle r (between rebirth r and r + 1) as the last simulation had
        them: the player who skipped the rebirth, at the end of their branch (the last cycle: the player who clears
        Sky Realm, or the furthest one). Before the first simulation: a guess with the top die of the cycle."""
        gd = self.gd
        if r < 0:
            p = self.probe.new_profile(coins=self.k.start_coins)  # the start die (Data.Dice.Start)
            self.probe.shop_permanent(p)
            return p
        if r in self.anchor_prof:
            return copy.deepcopy(self.anchor_prof[r])
        p = Profile(rebirths=r)
        full = r >= 2
        for bid, b in gd.tree.items():
            n = len(b["Hexes"])
            p.tree[bid] = n if full else min(n, [4, 7][r])
        p.rs = {"Damage": r}
        p.total_item_rolls = 2e5 if r >= 1 else 2e4
        p.die = max(self.k.groups[r]) if r in self.k.groups else len(gd.dice) - 1
        return p

    def dry_run(self, world, r, scale, upto=100, bosses=False, keep_going=False):
        """A run from wave 1 by the anchor player of cycle r, played as Sim.play_run plays it (faster waves when
        strong, sold items) on a copy of the profile. Returns (last wave held, per-wave trace)."""
        sim = self.probe
        p = self.profile(r)
        th = sim.threat[world]
        old, t_old, x_old = th.scale, sim.t, sim.extra_luck
        th.scale, sim.extra_luck = scale, self.correction[r + 1]
        trace = []
        try:
            last, _ = sim.play_run(p, world, 1, 0.0, trace=trace, bosses=bosses, keep_going=keep_going, upto=upto)
        finally:
            th.scale, sim.t, sim.extra_luck = old, t_old, x_old
        return last, trace

    def loadout(self, r, world, wave):
        """Defence of the anchor player of cycle r at a wave of a run from wave 1 (at the world's current numbers)."""
        key = (world, r, tuple(sorted(self.k.world[world].items())))
        if key not in self._traces:
            self._traces[key] = self.dry_run(world, r, self.k.world[world], keep_going=True)[1]
        e = self._traces[key][wave - 1]
        sim, p = self.probe, self.profile(r)
        return dict(luck=e["luck"], turrets=sim.turret_cap(p, wave), dmg_mult=sim.dmg_mult(p),
                    mut=sim.mutation_mult(p), rolls=e["rolls"])

    def hold(self, world, wave, lo, scale=None, regular=True):
        return tune_lib.hold(self.probe, world, wave, scale=scale or self.k.world[world], regular_only=regular, **lo)

    def first_fail(self, world, r, scale, upto=100, regular=True):
        """First wave (1..upto) the anchor player of cycle r loses in a run from wave 1 (regular: the boss part of
        boss waves left out); upto + 1 if none."""
        return self.dry_run(world, r, scale, upto=upto, bosses=not regular)[0] + 1

    def need(self, world, wave, scale=None):
        """Monster health a second the defence must kill on a regular wave (the curve's measure of difficulty)."""
        th = self.probe.threat[world]
        old = th.scale
        th.scale = scale or self.k.world[world]
        w = th.wave(wave)
        th.scale = old
        return wave_needs(w, self.cal, bosses=False)[0]

    def fit_M(self, world, wave, r, g):
        """HealthMult that makes `wave` the first regular wave the cycle-r anchor can't hold, at growth g."""
        base = dict(self.k.world[world], HealthGrowth=g)
        lm = bisect(lambda m: self.first_fail(world, r, dict(base, HealthMult=10 ** m), upto=wave) >= wave, -8, 40, n=22)
        return 10 ** lm

    def fit_M_to_need(self, world, wave, need, g):
        """HealthMult that makes this regular wave need `need` health a second, at growth g."""
        base = dict(self.k.world[world], HealthGrowth=g)
        lm = bisect(lambda m: self.need(world, wave, dict(base, HealthMult=10 ** m)) <= need, -8, 40)
        return 10 ** lm

    # --- 1. the difficulty curve -----------------------------------------------------------------------------------
    def fit_curve(self):
        """Grasslands: growth and level from two anchors (a fresh profile's first game over, the strongest cycle-0
        player's wall), unless it is pinned (targets Pinned keeps a world at fixed numbers). A world right after a
        pinned world starts StepBack waves below that world's end and climbs steeply: its growth is fitted so the
        strongest cycle walled in it stops at its wall. Every other world climbs at its growth per wave (targets
        Growth); a world with a wall in it gets the level that puts the wall there, Sky Realm the level the last
        cycle clears, and the worlds between take a level in between (by how hard their first wave is). A wall of
        None is measured but not aimed at."""
        W = self.t["Walls"]
        pinned = self.k.pinned
        walls = {r: P for r, P in enumerate(W) if P is not None}
        for k, v in pinned.items():
            self.k.world[k].update(dict({"LateFrom": None, "LateGrowth": None}, **v))
        if 1 in self.k.early:
            self.fit_early(1, walls)
        elif 1 in self.k.keep:
            self.fit_keep(1, walls)
        elif 1 not in pinned:
            w_a, w_b = self.t["FirstLossTarget"], at(W[0])[1]

            def g_ok(lg):  # growth low enough that the strongest cycle-0 player still holds w_b
                g = 10 ** lg
                m = self.fit_M(1, w_a, -1, g)
                return self.first_fail(1, 0, dict(self.k.world[1], HealthMult=m, HealthGrowth=g), upto=w_b) >= w_b

            g1 = 10 ** bisect(g_ok, 0.0, math.log10(1.4), n=24)
            self.k.world[1].update(HealthGrowth=g1, HealthMult=self.fit_M(1, w_a, -1, g1))
            walls.pop(0, None)
        anchors = {1: self.need(1, 1)}
        for k in range(2, 9):
            here = sorted((r, at(P)[1]) for r, P in walls.items() if at(P)[0] == k)
            if k in pinned or k - 1 not in pinned or not here:
                continue
            # a world right after a pinned world starts StepBack waves below that world's end and climbs steeply:
            # its growth puts the wall of the strongest cycle walled in it where the targets say
            r, wave = here[-1]
            start = self.need(k - 1, 100 - self.t.get("StepBack", 10))

            def g_ok(lg, k=k, r=r, wave=wave, start=start):
                g = 10 ** lg
                sc = dict(self.k.world[k], HealthMult=self.fit_M_to_need(k, 1, start, g), HealthGrowth=g)
                return self.first_fail(k, r, sc, upto=wave) >= wave

            g = 10 ** bisect(g_ok, 0.0, math.log10(1.4), n=24)
            self.k.world[k].update(HealthGrowth=g, HealthMult=self.fit_M_to_need(k, 1, start, g))
            anchors[k] = self.need(k, 1)
            for rr, _ in here:
                walls.pop(rr)
        for r, P in sorted(walls.items()):
            world, wave = at(P)
            if world in pinned:
                continue
            g = self.growth(world)
            self.k.world[world].update(HealthGrowth=g, HealthMult=self.fit_M(world, wave, r, g))
            anchors[world] = self.need(world, 1)
        for k in pinned:
            anchors[k] = self.need(k, 1)
        # Sky Realm: the last cycle's player has FinalBossSpike x the Luck wave 99 needs (so they just beat the last boss)
        if 8 not in pinned:
            last, g8 = len(W), self.growth(8)
            lo99 = self.loadout(last, 8, 99)
            lo99 = dict(lo99, luck=lo99["luck"] / self.t["FinalBossSpike"])

            def ok8(lm):
                sc = dict(self.k.world[8], HealthMult=10 ** lm, HealthGrowth=g8)
                return self.hold(8, 99, lo99, sc) <= 1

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

    def fit_keep(self, k, walls):
        """A world that keeps its numbers up to wave UpTo (targets Keep; Grasslands since 2026-12-18, where today's
        Studio bot runs end a new player's first run around wave 25): from the next wave on, its monsters grow by
        LateGrowth a wave, fitted so the strongest cycle walled in it stops at its wall, but never so fast that one
        turret of targets SoloClear alone (the weakest Divine) stops clearing a wave before the last."""
        v = self.k.keep[k]
        self.k.world[k].update({x: v[x] for x in ("HealthMult", "HealthGrowth", "BossHealthMult") if x in v},
                               LateFrom=int(v["UpTo"]))
        self.fit_late(k, walls)

    def early_load(self, k, scale, wave, bosses=False):
        """Load of a wave in a fresh profile's run from wave 1 of world k at these numbers (the share of its
        defence's damage the wave takes; bosses: with the boss part of a boss wave)."""
        return self.dry_run(k, -1, scale, upto=wave, bosses=bosses, keep_going=True)[1][wave - 1]["load"]

    def fit_early(self, k, walls):
        """A world whose first waves are fitted to the load a fresh profile meets there (targets Early; Grasslands
        since 2026-12-18, user: "make waves 1-25 harder now"; until then they kept their 2026-12-15 numbers, Keep).
        In a fresh profile's run from wave 1: HealthMult so the first plain wave in Load takes its load (wave 1's
        monsters are HealthMult x the data's), HealthGrowth so the last one does (the waves between climb evenly),
        BossHealthMult so the boss wave in BossLoad does (the other bosses keep their size next to the waves). From
        wave UpTo + 1 its monsters grow by LateGrowth a wave (fit_late). The fresh profile buys in the breaks, so the
        prices of the first dice count (the data sets the starter dice's, PriceLevels the others')."""
        v = self.k.early[k]
        self.k.world[k]["LateFrom"] = int(v["UpTo"])
        loads = sorted((int(w), float(x)) for w, x in v["Load"].items())
        (w1, l1), (w2, l2) = loads[0], loads[-1]
        cur = dict(self.k.world[k])
        lm = bisect(lambda m: self.early_load(k, dict(cur, HealthMult=10 ** m), w1) <= l1, -3.0, 6.0, n=30)
        self.k.world[k]["HealthMult"] = 10 ** lm
        if w2 > w1:
            cur = dict(self.k.world[k])
            lg = bisect(lambda g: self.early_load(k, dict(cur, HealthGrowth=10 ** g), w2) <= l2,
                        0.0, math.log10(1.5), n=30)
            self.k.world[k]["HealthGrowth"] = 10 ** lg
        for wave, target in sorted((int(w), float(x)) for w, x in (v.get("BossLoad") or {}).items())[:1]:
            cur = dict(self.k.world[k])
            lb = bisect(lambda b: self.early_load(k, dict(cur, BossHealthMult=10 ** b), wave, bosses=True) <= target,
                        -4.0, 4.0, n=30)
            self.k.world[k]["BossHealthMult"] = 10 ** lb
        self.fit_late(k, walls)

    def fit_late(self, k, walls):
        """World k climbs faster after wave LateFrom (targets Keep, Early): LateGrowth so the strongest cycle walled
        in it stops at its wall, but never so fast that one turret of targets SoloClear alone (the weakest Divine)
        stops clearing a wave before the last. It may be slower than the growth before LateFrom: a new player on the
        Wooden die gets stronger much faster in the first 25 waves than anyone after them (2027-01-01), and a castle
        buys the early waves, which spawn in less time than it holds, far more than the late ones."""
        here = sorted((r, at(P)[1]) for r, P in walls.items() if at(P)[0] == k)
        solo = self.solo_spec(k)

        def ok(lg):
            sc = dict(self.k.world[k], LateGrowth=10 ** lg)
            if solo and self.solo_worst(k, sc, waves=range(1, 100))[0] > solo["MaxLoad"]:
                return False
            if not here:
                return True
            r, wave = here[-1]
            return self.first_fail(k, r, sc, upto=wave) >= wave

        lo = math.log10(min(self.k.world[k]["HealthGrowth"], self.t["Growth"]["default"]))
        self.k.world[k]["LateGrowth"] = 10 ** bisect(ok, lo, math.log10(1.4), n=24)
        for r, _ in here:
            walls.pop(r)

    def solo_spec(self, k):
        """targets SoloClear for world k: its turrets from FromTier up, the load they may reach, the night factor."""
        sc = self.t.get("SoloClear")
        if not sc or int(sc.get("World", 1)) != k:
            return None
        if "_solo" not in self.__dict__:
            self._solo = {}
        if k not in self._solo:
            self._solo[k] = {"Items": tune_lib.solo_turrets(self.gd, k, sc.get("FromTier", "Divine")),
                             "MaxLoad": float(sc.get("MaxLoad", 1.0)),
                             "Night": tune_lib.night_mult(self.gd, k) if sc.get("Night", True) else 1.0}
        return self._solo[k]

    def solo_worst(self, k, scale=None, waves=range(1, 101)):
        """The hardest wave for one SoloClear turret alone in world k: (load, wave, item, horde load, boss load)."""
        spec = self.solo_spec(k)
        return tune_lib.solo_worst(self.probe, k, spec["Items"], scale or self.k.world[k], waves, spec["Night"])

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

    def boss_cycles(self, k):
        """(cycle whose anchor meets world k's first boss, cycle whose anchor clears it): targets BossCycles, else WHO
        (a new profile for Grasslands' first boss)."""
        cyc = (self.t.get("BossCycles") or {}).get(str(k))
        if cyc:
            return cyc[0], cyc[1]
        return (-1 if k == 1 else self.WHO[k]), self.WHO[k]

    def fit_bosses(self):
        """Boss health per world: the first boss of the world (wave 10, where the boss is biggest next to the horde)
        needs BossSpike x the Luck of wave 9, for the player who meets it first (Grasslands: a new profile); the
        last boss (wave 100) needs FinalBossSpike x the Luck of wave 99, for the anchor player of the cycle that
        plays that world."""
        for k in range(1, 9):
            if k in self.k.pinned:
                continue
            first, final = self.boss_cycles(k)
            fits = ((10, self.t["BossSpike"], "BossHealthMult", first),
                    (100, self.t["FinalBossSpike"], "FinalBossMult", final))
            if k in self.k.keep or k in self.k.early:
                # its bosses keep their BossHealthMult (targets Keep) or got it from BossLoad (Early, fit_early):
                # only the last boss is fitted here
                fits = fits[1:]
            for wave, spike, key, r in fits:
                lo = self.loadout(r, k, wave)
                kw = {x: v for x, v in lo.items() if x != "luck"}
                L = tune_lib.luck_needed(self.probe, k, wave - 1, scale=self.k.world[k], **kw) * spike
                lo2 = dict(lo, luck=L)

                def ok(lm):
                    sc = dict(self.k.world[k], **{key: 10 ** lm})
                    return tune_lib.hold(self.probe, k, wave, scale=sc, **lo2) <= 1

                self.k.world[k][key] = 10 ** bisect(ok, -6, 12, n=30)
            solo = self.solo_spec(k)
            if solo:
                # the last boss never so big that one SoloClear turret alone can't clear wave 100 (targets SoloClear)
                def solo_ok(lm):
                    sc = dict(self.k.world[k], FinalBossMult=10 ** lm)
                    return self.solo_worst(k, sc, waves=[100])[0] <= solo["MaxLoad"]

                cur = math.log10(self.k.world[k]["FinalBossMult"])
                if not solo_ok(cur):
                    self.k.world[k]["FinalBossMult"] = 10 ** bisect(solo_ok, -6, cur, n=30)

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
            if target is None or r in self.k.keep_prices:  # no hour target: keep the group's level, just play the cycle
                h, snap = self.cycle_time(r, start, self.last_hours() * 3)
                log(f"  rebirth {r + 1}: " + ("the data's prices" if r in self.k.keep_prices else f"price level {self.k.scale[r]:.3g} (fixed)")
                    + f" -> {h:.2f} h" + (f" (target {target} h)" if target else ""))
                if snap is None:
                    log("  (stopped: that rebirth never comes)")
                    break
                start = snap
                continue
            best = None
            center = math.log10(self.k.scale[r])
            lo_s, hi_s = max(2.0, center - 5), center + 5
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

    def last_hours(self):
        return max(x for x in self.t["RebirthHours"] if x is not None)

    # --- 3. walls -----------------------------------------------------------------------------------------------------
    def measure(self):
        """The reference player; then from each rebirth point, the same player who doesn't rebirth. Their profiles
        become the anchors of the next difficulty fit."""
        n = len(self.t["RebirthHours"])
        s = self.sim(Policy(max_hours=self.last_hours() * 3, max_rebirths=n))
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
            self.anchor_prof[r] = copy.deepcopy(b.p)
            walls.append({"cycle": r, "from_h": hours(t0), "hours": span, "P": b.p.frontier, "P_at_rebirth": prof.frontier,
                          "die": self.gd.dice[b.p.die]["Id"], "luck": b.luck(b.p)})
        last = len(self.t["Walls"])
        if s.p.rebirths < last and s.p.rebirths >= len(s.snapshots[: len(self.t["Walls"])]):
            # the main line got stuck inside a cycle (its next rebirth never came): that player, as strong as the
            # cycle got, is the cycle's anchor until a later round measures it properly
            self.anchor_prof[s.p.rebirths] = copy.deepcopy(s.p)
        if len(s.snapshots) > last:
            self.anchor_prof[last] = copy.deepcopy(s.snapshots[last][1])
            end = {"cycle": last, "cleared": True, "P": s.snapshots[last][1].frontier}
        else:
            if s.p.rebirths == last:
                self.anchor_prof[last] = copy.deepcopy(s.p)
            end = {"cycle": last, "cleared": False, "P": s.p.frontier, "rebirths": s.p.rebirths,
                   "die": self.gd.dice[s.p.die]["Id"], "luck": s.luck(s.p)}
        first_loss = next((x["run_P"] for x in s.samples if x["run_P"] < 100), None)
        return s, times, walls, first_loss, end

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
            if target is None:
                continue
            world = at(target)[0]
            P = w["P"] + 1  # the first wave they couldn't hold
            if at(P)[0] != world:  # stuck in another world: step by a fixed factor
                f = 10.0 if P > target else 0.1
            else:
                f = ratio(r, world, P, target)
            self.correction[r + 1] *= f ** 0.8
        if first_loss and self.t.get("FirstLossTarget") and 1 not in self.k.pinned:
            f = ratio(-1, 1, first_loss + 1, self.t["FirstLossTarget"])
            self.correction[0] *= f ** 0.8
        self._traces.clear()

    def damp(self, before, keep=0.4):
        """Move each world's numbers only part of the way to the new fit (in log space), so rounds don't swing."""
        if not before:
            return
        for k in range(1, 9):
            for key, old in before[k].items():
                new = self.k.world[k][key]
                if key == "LateFrom" or not isinstance(old, (int, float)) or not isinstance(new, (int, float)):
                    continue
                if old > 0 and new > 0:
                    self.k.world[k][key] = 10 ** (keep * math.log10(old) + (1 - keep) * math.log10(new))

    def run(self, rounds=4):
        t0 = time.time()
        history = []
        before = None
        for rnd in range(rounds):
            log(f"round {rnd + 1}: difficulty curve")
            self.fit_curve()
            self.damp(before)
            # what the game gets is rounded: prices and hours are fitted to that (a run clears its last boss or it doesn't;
            # rounding only at the end once moved the 5th rebirth from 28.8 to 38.6 h, 2026-12-31)
            for k in range(1, 9):
                if k not in self.k.pinned:
                    self.k.world[k].update(written(self.k.world[k]))
            before = self.k.scales()
            self.probe = self.sim()
            for k in range(1, 9):
                v = self.k.world[k]
                late = f"  from wave {v['LateFrom'] + 1}: {v['LateGrowth']:.4f}" if v.get("LateFrom") and v.get("LateGrowth") else ""
                log(f"  {self.gd.world(k)['Name']:<15} HealthMult {v['HealthMult']:9.3g}  growth {v['HealthGrowth']:.4f}"
                    f"{late}  boss x{v['BossHealthMult']:.3g}  last boss x{v['FinalBossMult']:.3g}")
            if self.solo_spec(1):
                load, wave, it, hl, bl = self.solo_worst(1)
                log(f"  one {self.t['SoloClear'].get('FromTier', 'Divine')}+ turret alone in Grasslands: hardest "
                    f"{it.name if it else '-'} at wave {wave}, load {load:.2f} (horde {hl:.2f}, boss {bl:.2f}; at most "
                    f"{self.solo_spec(1)['MaxLoad']:g})")
            log(f"round {rnd + 1}: dice prices")
            self.tune_prices()
            log(f"round {rnd + 1}: walls")
            s, times, walls, first_loss, end = self.measure()
            log(f"  rebirths at hours: {', '.join(f'{x:.2f}' for x in times)}")
            log(f"  first game over of a fresh profile: P={first_loss} (target {self.t['FirstLossTarget']})")
            for w in walls:
                log(f"  cycle {w['cycle']}: P={w['P_at_rebirth']} at the rebirth; without it, {w['hours']:.1f} h later: "
                    f"P={w['P']} with {w['die']}, Luck {w['luck']:.3g} (target {self.t['Walls'][w['cycle']]})")
            log(f"  last cycle: {end}")
            history.append({"round": rnd + 1, "rebirth_hours": times, "walls": walls, "first_loss": first_loss,
                            "last_cycle": end, "correction": list(self.correction), "knobs": self.k.dump()})
            self.save(history, t0)
            off = max([abs(w["P"] - self.t["Walls"][w["cycle"]]) for w in walls if self.t["Walls"][w["cycle"]] is not None] + [0])
            # stop once the walls are within 6 waves and every rebirth with a target is within 12% of it (until
            # 2026-12-17 only the walls counted, and a round could stop with a rebirth 20% late)
            late = max([abs(math.log(times[i] / h)) for i, h in enumerate(self.t["RebirthHours"])
                        if h is not None and i < len(times)] + [0])
            if off <= 6 and (late <= math.log(1.12) or self.k.keep_prices) and rnd > 0 and len(times) >= len(self.t["RebirthHours"]):
                break
            self.correct(walls, first_loss)
        out = self.save(history, t0)
        log(f"wrote {self.tuned_json} in {time.time() - t0:.0f} s")
        return out

    def save(self, history, t0):
        """Writes the knobs of the best round, rounded as apply.py writes them into the game, (and every round's
        results) to out/tuned.json (with castles out/tuned_castle.json)."""
        best = min(history, key=lambda h: self.miss(h)) if history else None
        knobs = copy.deepcopy(best["knobs"] if best else self.k.dump())
        knobs["Worlds"] = {wid: written(w) for wid, w in knobs["Worlds"].items()}  # as apply.py writes them
        out = {"targets": self.t, "knobs": knobs, "best_round": best and best["round"],
               "history": history, "seconds": time.time() - t0}
        os.makedirs(os.path.dirname(self.tuned_json), exist_ok=True)
        with open(self.tuned_json, "w", encoding="utf-8") as f:
            json.dump(out, f, indent=1)
        return out

    def miss(self, h):
        """How far a round's results are from the targets (rebirth hours in log units + walls in waves / 25)."""
        m = 0.0
        for i, target in enumerate(self.t["RebirthHours"]):
            if target is None:
                continue
            got = h["rebirth_hours"][i] if i < len(h["rebirth_hours"]) else target * 4
            m += abs(math.log(got / target))
        for w in h["walls"]:
            if self.t["Walls"][w["cycle"]] is not None:
                m += abs(w["P"] - self.t["Walls"][w["cycle"]]) / 25
        if h["first_loss"] and self.t.get("FirstLossTarget") and 1 not in self.k.pinned:
            m += abs(h["first_loss"] - self.t["FirstLossTarget"]) / 25
        return m


if __name__ == "__main__":
    Tuner().run(rounds=int(sys.argv[1]) if len(sys.argv) > 1 else 4)
