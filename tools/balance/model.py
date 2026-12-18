"""Balance model for Roll a Defense: the parts that turn game data into numbers.

Reads tools/balance/out/data.json (written by dump_data.luau from the real data modules, with turret stats
computed by the game's own ItemCatalog) and answers:
  * roll odds: what one roll gives at a Luck, with D1 (rarest first, easy items skipped), D2 (multiplier chains)
    and mutations, exactly as RollMath does it
  * defence: the expected DPS of your best N turrets after R rolls, against a horde and against a boss
  * threat: monster health, damage, Coins and spawn rate for any world and wave, as WaveMath and RunManager do it
Everything is in plain numbers; the player simulation (sim.py) strings them together over time.
"""
from __future__ import annotations

import json
import math
import os
from dataclasses import dataclass, field

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DATA_JSON = os.path.join(HERE, "out", "data.json")
CALIBRATION_JSON = os.path.join(HERE, "calibration.json")


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# ---------------------------------------------------------------------------------------------------------------
# Calibration: the few numbers the model can't read from data (how crowded the kill zone is, how much slack a wave
# leaves). Defaults are first guesses; Studio measurements (BalanceProbe, see BRIEF.md) replace them.
# ---------------------------------------------------------------------------------------------------------------
DEFAULT_CALIBRATION = {
    # enemies hit by an area shot: blast 1 + BlastDensity x radius^2, pierce 1 + LineDensity x range,
    # aura AuraDensity x range^2 (each capped at AreaCap)
    "BlastDensity": 0.04,
    "LineDensity": 0.05,
    "AuraDensity": 0.012,
    "AreaCap": 25,
    # a wave holds when the defence kills the wave's monster health within the spawn window + Slack seconds
    # (the monsters still walking in, what you and your walls soak while the last ones die)
    "Slack": 20,
    # seconds a boss is under fire before it would win (time in range + what you survive)
    "BossSeconds": 25,
    # D22 hit stop: a monster hit by a turret stands 0.2 s, then can't be stopped for 0.4 s (bosses 1.2 s), so under
    # fire it walks and swings at most 1/3 slower (bosses 1/7). Slack and BossSeconds stretch by these factors.
    # Guesses: the front of the horde is under heavy fire (1.5 at most), the boss is everyone's target (7/6 at most).
    "HitStopSlack": 1.2,
    "HitStopBoss": 1.15,
    # seconds after spawning ends until the last monsters are dead, and the break between waves
    "WaveTail": 15,
    "Break": 5,
    # lobby, loading and shopping between runs
    "RunOverhead": 45,
    # world mechanics (sandstorms, darkness, ...) as a cut to defence, per world order
    "MechanicCut": {"1": 1.0, "2": 0.9, "3": 0.9, "4": 0.9, "5": 0.85, "6": 0.85, "7": 0.8, "8": 0.8},
    # share of the kill gold on the ground a player picks up (D21: kill Coins drop as gold to collect)
    "PickupShare": 0.85,
}


def load_calibration():
    cal = dict(DEFAULT_CALIBRATION)
    if os.path.exists(CALIBRATION_JSON):
        cal.update(load_json(CALIBRATION_JSON))
    return cal


def slack_seconds(cal):
    """Seconds of slack after the spawn window (monsters still walking in, what walls and you soak), hit stop included."""
    return cal["Slack"] * cal.get("HitStopSlack", 1.0)


def boss_seconds(cal):
    """Seconds a boss is under fire before it would win, hit stop included."""
    return cal["BossSeconds"] * cal.get("HitStopBoss", 1.0)


# ---------------------------------------------------------------------------------------------------------------
# Game data
# ---------------------------------------------------------------------------------------------------------------
@dataclass
class Item:
    id: str
    category: str
    chance: float
    rarity: str
    world: int | None
    dps: float = 0.0          # per-target DPS, as the game computes it (Damage x FireRate)
    damage: float = 0.0
    rate: float = 0.0
    hit: str = "Single"
    splash: float = 0.0
    pierce_width: float = 0.0
    range: float = 0.0
    chains: int = 0
    spill: int = 0
    primary: float = 1.0
    health: float = 0.0
    kind: str = ""
    role: str = ""
    name: str = ""


class GameData:
    def __init__(self, path=DATA_JSON):
        d = load_json(path)
        self.raw = d
        gc = d["gameConfig"]
        self.gc = gc
        self.items: list[Item] = []
        for it in d["items"]:
            st = it.get("Stats", {})
            w = it.get("World")
            item = Item(
                id=it["Id"], category=it["Category"], chance=float(it["Chance"]), rarity=it["Rarity"],
                world=int(w) if isinstance(w, (int, float)) else None, kind=it.get("Kind", ""), role=it.get("Role", ""),
                name=it.get("Name", it["Id"]),
            )
            if item.category == "Turret":
                item.damage = float(st.get("Damage", 0))
                item.rate = float(st.get("FireRate", 0))
                item.dps = item.damage * item.rate
                item.hit = it.get("Hit", "Single")
                item.splash = float(it.get("Splash", 0) or 0)
                item.pierce_width = float(it.get("PierceWidth", 0) or 0)
                item.range = float(st.get("Range", 0))
                item.chains = int(it.get("Chains", 0) or 0)
                item.spill = int(it.get("Spill", 0) or 0)
                item.primary = float(it.get("PrimaryMult", 1) or 1)
                item.health = float(st.get("Health", 0) or 0)
            else:
                item.health = float(st.get("Health", 0) or 0)
            self.items.append(item)
        self.items.sort(key=lambda x: -x.chance)  # rarest first, as RollMath checks them
        self.mutations = sorted(d["mutations"], key=lambda m: -m["Chance"])
        self.traits = d["traits"]
        rm = d["rollMultipliers"]
        self.roll_mults = sorted(rm["List"], key=lambda m: -m["Chance"])
        self.max_chain = float(rm.get("MaxChainMultiplier", 1e6))
        self.enemies = {e["Id"]: e for e in d["enemies"]}
        self.worlds = sorted(d["worlds"], key=lambda w: w["Order"])
        self.dice = sorted(d["dice"], key=lambda x: x["Order"])
        self.tree = {b["Id"]: b for b in d["upgradeTree"]}
        self.rebirth_stats = {s["Id"]: s for s in d["rebirthStats"]["List"]}
        self.potions = d.get("potionDrops") or {}  # Data.PotionDrops (D23), {} in an older dump
        self.index_rewards = d["indexRewards"]

    # items you can roll in a world (global items + that world's exclusives), rarest first
    def pool(self, world_order: int):
        return [i for i in self.items if i.world is None or i.world == world_order]

    def world(self, order: int):
        return self.worlds[order - 1]

    def trait_dps_mean(self):
        """Mean DPS factor of a turret's trait (weights as RollTrait picks them)."""
        tot, acc = 0.0, 0.0
        for t in self.traits:
            if "Turret" not in t["AppliesTo"]:
                continue
            m = t.get("Modifiers", {})
            f = m.get("Damage", 1) * m.get("FireRate", 1)
            tot += t["Weight"]
            acc += t["Weight"] * f
        return acc / tot


# ---------------------------------------------------------------------------------------------------------------
# Roll odds (RollMath)
# ---------------------------------------------------------------------------------------------------------------
class RollModel:
    def __init__(self, gd: GameData, world_order: int):
        self.gd = gd
        self.pool = gd.pool(world_order)
        self.N = np.array([i.chance for i in self.pool])
        self.is_turret = np.array([i.category == "Turret" for i in self.pool])
        self.is_common = np.array([i.rarity == "Common" for i in self.pool])
        sb = gd.gc["Selling"]
        self.sell = sb["SellBase"] * self.N ** sb["SellExponent"]
        self._chain = self._chain_states()

    def _chain_states(self, eps=1e-13):
        """Chain multiplier an item roll is made at (D2): values and weights over item rolls."""
        q = []  # probability a roll lands each multiplier (checked rarest first)
        surv = 1.0
        for m in self.gd.roll_mults:
            p = 1.0 / m["Chance"]
            q.append((m["Multiplier"], surv * p))
            surv *= 1 - p
        q0 = surv  # no multiplier: an item
        states = {1.0: 1.0}
        frontier = {1.0: 1.0}
        while frontier:
            nxt = {}
            for c, w in frontier.items():
                for mult, p in q:
                    w2 = w * p
                    if w2 < eps:
                        continue
                    c2 = min(c * mult, self.gd.max_chain)
                    nxt[c2] = nxt.get(c2, 0) + w2
            for c, w in nxt.items():
                states[c] = states.get(c, 0) + w
            frontier = nxt
        vals = np.array(list(states.keys()))
        wts = np.array(list(states.values())) * q0
        self.rolls_per_item = 1 / q0
        return vals, wts / wts.sum()

    def item_probs_at(self, luck: float) -> np.ndarray:
        """P(item) for one item roll at this Luck (RollMath.RollItem)."""
        N = self.N
        hard = N > luck
        p = np.where(hard, luck / N, 0.0)
        surv = np.concatenate(([1.0], np.cumprod(1 - p)[:-1]))
        P = p * surv
        fallback = float(np.prod(1 - p))
        easy = ~hard
        if easy.any():
            P = P + np.where(easy, fallback / easy.sum(), 0.0)
        else:
            P = P + np.where(self.is_common, fallback / self.is_common.sum(), 0.0)
        return P

    def item_probs(self, luck: float) -> np.ndarray:
        """P(item) for one item roll, over the multiplier chain it was made at."""
        vals, wts = self._chain
        P = np.zeros(len(self.N))
        for c, w in zip(vals, wts):
            P += w * self.item_probs_at(luck * c)
        return P

    def mutation_probs(self, chance_mult: float = 1.0):
        out, surv = [], 1.0
        for m in self.gd.mutations:
            p = min(1.0, chance_mult / m["Chance"])
            out.append((m["Multiplier"], surv * p))
            surv *= 1 - p
        out.append((1.0, surv))
        return out


# ---------------------------------------------------------------------------------------------------------------
# Defence: what your best turrets do
# ---------------------------------------------------------------------------------------------------------------
def horde_factor(item: Item, dmg: float, hp: float, cal) -> float:
    """Damage that counts per shot against a crowd of monsters with `hp` health each, divided by dmg."""
    cap = cal["AreaCap"]

    def capped(d):  # damage that counts on one monster
        return min(d, hp)

    if item.hit == "Aura":
        k = min(cap, cal["AuraDensity"] * item.range ** 2)
        k = max(1.0, k)
        return k * capped(dmg) / dmg
    if item.hit == "Pierce":
        k = min(cap, 1 + cal["LineDensity"] * item.range)
        total = (k - 1) * capped(dmg) + capped(dmg * item.primary)
        if item.splash > 0:
            total += min(cap, cal["BlastDensity"] * item.splash ** 2) * capped(dmg)
        return total / dmg
    if item.splash > 0:
        k = min(cap, 1 + cal["BlastDensity"] * item.splash ** 2)
        total = (k - 1) * capped(dmg) + capped(dmg * item.primary)
        left = dmg * item.primary - hp
        if item.spill > 0 and left > 0:
            total += min(left, item.spill * hp)
        return total / dmg
    if item.chains > 0:
        total = capped(dmg * item.primary)
        for k in range(1, item.chains + 1):
            total += capped(dmg * 0.8 ** k)
        return total / dmg
    # single target (+ overkill spill)
    if dmg >= hp:
        return min(dmg, (1 + item.spill) * hp) / dmg
    shots = math.ceil(hp / dmg)
    return hp / shots / dmg


@dataclass
class Loadout:
    """Your turrets for a wave: luck, rolls so far, how many you can place, and damage bonuses."""
    luck: float
    rolls: float           # item rolls made this run (at this luck; earlier ones converted)
    turrets: int
    dmg_mult: float = 1.0  # upgrade tree x rebirth stat
    rate_mult: float = 1.0 # fire-rate bonus (nothing gives one since the Run Shop was removed)
    mutation_mult: float = 1.0


class Defence:
    """Expected best-N turret DPS after R item rolls at a Luck, for one world's pool."""

    def __init__(self, gd: GameData, world_order: int, cal):
        self.gd = gd
        self.rm = RollModel(gd, world_order)
        self.cal = cal
        self.trait = gd.trait_dps_mean()
        self.turrets = [i for i in self.rm.pool if i.category == "Turret"]
        self._cache = {}

    def outcomes(self, luck: float, mutation_mult: float = 1.0):
        """Per item roll: list of (turret, mutation multiplier, probability), and P(turret)."""
        key = (round(math.log10(max(luck, 1e-9)), 3), round(mutation_mult, 3))
        if key in self._cache:
            return self._cache[key]
        P = self.rm.item_probs(luck)
        muts = self.rm.mutation_probs(mutation_mult)
        outs = []
        for idx, item in enumerate(self.rm.pool):
            if item.category != "Turret" or P[idx] <= 0:
                continue
            for mm, pm in muts:
                outs.append((item, mm, P[idx] * pm))
        sell = float((P * self.rm.sell).sum())
        res = (outs, sell, P)
        self._cache[key] = res
        return res

    def best(self, lo: Loadout, hp: float, boss_hp: float | None = None):
        """Expected (horde DPS, boss DPS) of your best `turrets` turrets, picked by horde DPS like EQUIP BEST."""
        outs, _, _ = self.outcomes(lo.luck, lo.mutation_mult)
        vals = []
        for item, mm, p in outs:
            dmg = item.damage * mm * self.trait * lo.dmg_mult
            rate = item.rate * lo.rate_mult
            horde = dmg * rate * horde_factor(item, dmg, hp, self.cal)
            boss = dmg * item.primary * rate
            vals.append((horde, boss, p))
        vals.sort(key=lambda v: -v[0])
        h = np.array([v[0] for v in vals])
        b = np.array([v[1] for v in vals])
        p = np.array([v[2] for v in vals])
        tail = np.cumsum(p)  # P(a roll is at least this good)
        lam = lo.rolls * tail  # expected count of rolls at least this good
        horde_sum, boss_sum = 0.0, 0.0
        # k-th best: P(X_k >= v_j) = P(Poisson(lam_j) >= k)
        prev = np.zeros_like(lam)
        for k in range(1, lo.turrets + 1):
            # P(Poisson >= k) = 1 - sum_{i<k} e^-lam lam^i / i!
            cdf = np.zeros_like(lam)
            term = np.exp(-lam)
            for i in range(k):
                cdf += term
                term = term * lam / (i + 1)
            ge = 1 - cdf
            dens = np.diff(np.concatenate(([0.0], ge)))
            horde_sum += float((dens * h).sum())
            boss_sum += float((dens * b).sum())
            prev = ge
        return horde_sum, boss_sum


# ---------------------------------------------------------------------------------------------------------------
# Threat: monsters of a world and wave (WaveMath + RunManager)
# ---------------------------------------------------------------------------------------------------------------
class Threat:
    def __init__(self, gd: GameData, world_order: int, scale=None):
        self.gd = gd
        self.w = gd.world(world_order)
        self.order = world_order
        gc = gd.gc
        self.H = gc.get("Horde", {})
        self.health_mult = gc.get("EnemyHealthMult", 1)
        self.damage_mult = gc.get("EnemyDamageMult", 1)
        self.coins = gc["Coins"]
        # optional overrides from the tuner: { "HealthMult": x, "HealthGrowth": g, "CoinMult": y }
        self.scale = scale or {}

    def health_growth(self):
        return self.scale.get("HealthGrowth", self.w["Waves"]["HealthGrowthPerWave"])

    def late(self):
        """(wave the late growth starts after, its growth a wave) or None (WaveMath strength: Waves.LateGrowthFrom,
        Waves.LateGrowthPerWave; Grasslands since 2026-12-18). Tuner overrides: LateFrom, LateGrowth (None = none)."""
        W = self.w["Waves"]
        knee = self.scale["LateFrom"] if "LateFrom" in self.scale else W.get("LateGrowthFrom")
        late = self.scale["LateGrowth"] if "LateGrowth" in self.scale else W.get("LateGrowthPerWave")
        return (knee, late) if knee and late else None

    def growth_factor(self, wave):
        """Monster growth of a wave before HealthMult, as WaveMath's strength: growth^(wave - 1), and with a late
        growth from wave LateGrowthFrom + 1 on: growth^(from - 1) x late^(wave - from)."""
        g = self.health_growth()
        kl = self.late()
        if kl and wave > kl[0]:
            return g ** (kl[0] - 1) * kl[1] ** (wave - kl[0])
        return g ** (wave - 1)

    def strength(self, wave):
        """WaveMath strength: HealthMult x growth (what monster health and hits on structures grow by)."""
        return self.scale.get("HealthMult", self.w["Waves"].get("HealthMult", 1)) * self.growth_factor(wave)

    def enemy_health(self, e, wave, players=1):
        W = self.w["Waves"]
        h = e["Health"] * self.growth_factor(wave) * (1 + 0.75 * (players - 1))
        if e.get("IsBoss"):
            h *= self.scale.get("BossHealthMult", W["BossHealthMult"])
            if wave >= 100:
                h *= self.scale.get("FinalBossMult", W.get("FinalBossMult", 1))
        h *= self.health_mult * self.scale.get("HealthMult", W.get("HealthMult", 1))
        if not e.get("IsBoss"):
            h *= self.H.get("HealthMult", 1)
        return max(1.0, h)

    def roster(self, wave):
        out = [(self.gd.enemies[r["EnemyId"]], r["Weight"]) for r in self.w["Roster"] if r["FirstWave"] <= wave]
        tot = sum(wt for _, wt in out)
        return [(e, wt / tot) for e, wt in out]

    def boss(self, wave):
        W = self.w["Waves"]
        if wave <= 0 or wave % W["BossEvery"] != 0:
            return None
        fallback = None
        for b in self.w["Bosses"]:
            if wave in b["Waves"]:
                return self.gd.enemies[b["EnemyId"]]
            if b["Waves"][0] <= wave:
                fallback = self.gd.enemies[b["EnemyId"]]
        return fallback

    def count(self, wave):
        W = self.w["Waves"]
        return min(W["MaxEnemyCount"], math.floor(W["BaseEnemyCount"] + W["CountPerWave"] * (wave - 1)))

    def wave(self, wave, players=1):
        """Numbers for one wave: avg monster health, health arriving per second, boss health, Coins."""
        W = self.w["Waves"]
        ros = self.roster(wave)
        avg_hp = sum(self.enemy_health(e, wave, players) * f for e, f in ros)
        n = self.count(wave)
        interval = W["SpawnInterval"]
        per_sec = self.H.get("CountMult", 1) / interval  # monsters a second at the normal pace
        hp_rate = avg_hp * per_sec
        b = self.boss(wave)
        boss_hp = self.enemy_health(b, wave, players) if b else 0.0
        world_scale = self.coins["WorldMultiplier"] ** (self.order - 1) * self.scale.get("CoinMult", 1)
        kg = self.coins["KillGrowthPerWave"] ** (wave - 1)
        coin_per_kill = sum(e["CoinReward"] * f for e, f in ros) * self.H.get("RewardMult", 1) * kg * world_scale
        boss_coins = (b["CoinReward"] * self.coins["BossBounty"] * kg * world_scale) if b else 0.0
        clear = self.coins["WaveClearBonus"] * self.coins["WaveClearGrowthPerWave"] ** (wave - 1) * world_scale
        total = n * self.H.get("CountMult", 1)
        if wave < 100:
            seconds = min(W.get("MaxWaveSeconds", 90), n * interval)  # spawning stops at MaxWaveSeconds
            spawned = min(total, per_sec * seconds)
        else:
            seconds = total / per_sec  # the last wave spawns everything, at the normal pace
            spawned = total
        return {
            "seconds": seconds, "spawned": spawned, "hp_total": spawned * avg_hp,
            "avg_hp": avg_hp, "hp_rate": hp_rate, "n": n, "per_sec": per_sec, "interval": interval,
            "boss_hp": boss_hp, "coin_per_kill": coin_per_kill, "boss_coins": boss_coins, "clear_coins": clear,
            "max_seconds": W.get("MaxWaveSeconds", 90), "total": n * self.H.get("CountMult", 1),
        }
