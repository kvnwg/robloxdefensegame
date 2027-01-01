"""Balance model for Roll a Defense: the parts that turn game data into numbers.

Reads tools/balance/out/data.json (written by dump_data.luau from the real data modules, with turret stats
computed by the game's own ItemCatalog) and answers:
  * roll odds: what one roll gives at a Luck, with D1 (rarest first, easy items skipped), D2 (multiplier chains)
    and mutations, exactly as RollMath does it
  * defence: the expected DPS of your best N turrets after R rolls, against a horde and against a boss
  * threat: monster health, damage, Coins and spawn rate for any world and wave, as WaveMath and RunManager do it,
    with each wave's cast, twist, elites, bosses and monster powers (monsters.py)
Everything is in plain numbers; the player simulation (sim.py) strings them together over time.
"""
from __future__ import annotations

import json
import math
import os
import sys
from dataclasses import dataclass, field

import numpy as np

from monsters import MonsterRules

HERE = os.path.dirname(os.path.abspath(__file__))
DATA_JSON = os.environ.get("BALANCE_DATA") or os.path.join(HERE, "out", "data.json")


def out_json(name, gd):
    """out/<name>.json; for a game with castles (GameConfig.Castle.On in its dump) out/<name>_castle.json: the two games have
    their own numbers, and the one without castles must not change when the other is fitted."""
    castle = (gd.gc.get("Castle") or {}).get("On")
    return os.path.join(HERE, "out", name + ("_castle" if castle else "") + ".json")

CALIBRATION_JSON = os.path.join(HERE, "calibration.json")
# what each new turret really gets done of its DPS (act_share.luau measures it, act_share.py writes the file)
ACT_SHARE_JSON = os.path.join(HERE, "measured", "act_share.json")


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
    # With a castle (GameConfig.Castle.On; castle_wave.luau, MODEL.md "Castles"): it holds until the wave clock runs out
    # (WaveClock.Seconds, the last wave LastWaveSeconds) whatever its shape, so a wave takes at most the clock less Late
    # seconds of the defence's full fire (the first monsters have to walk there, the last ones are few). Boss: so long a
    # boss is under fire before it has broken its way to you; FirstBoss: while only one side is open (it stands before the
    # same wall all the time); LastBoss: the one of wave 100. Rush: on waves with more monsters than the spawn window lets
    # in, the faster start (GameConfig.Horde.Rush) brings this many of MaxAlive on top before they have piled up at the
    # walls. Use: the share of all that a player gets out of their castle (1 = as measured, 0 = nobody builds). Learn: in
    # this world they only get From of it on wave 1 and all of it from wave Full on, and Boss instead of FirstBoss: the
    # first castle grows part by part, and who hasn't found the button yet must not be dead at once (both are guesses).
    "Castle": {"Late": 25, "Boss": 40, "FirstBoss": 90, "LastBoss": 60, "Use": 1.0, "Rush": 0.5, "Learn": {"World": 1, "From": 0.5, "Full": 20}},
    # seconds after spawning ends until the last monsters are dead, and the break between waves
    "WaveTail": 15,
    "Break": 5,
    # lobby, loading and shopping between runs
    "RunOverhead": 45,
    # world mechanics (sandstorms, darkness, ...) as a cut to defence, per world order
    "MechanicCut": {"1": 1.0, "2": 0.9, "3": 0.9, "4": 0.9, "5": 0.85, "6": 0.85, "7": 0.8, "8": 0.8},
    # share of the kill gold on the ground a player picks up (D21: kill Coins drop as gold to collect)
    "PickupShare": 0.85,
    # monster powers: the few numbers the data can't give (monsters.DEFAULT_POWERS has them; any key here wins)
    "Powers": {},
    # How many times denser the monsters come with this many sides of the map open (GameConfig.Sides, 2026-12-31;
    # tools/waves/arrival.luau): the old turrets' blasts, lines and auras, whose densities were measured with four. The new
    # ones hardly care (act_share.luau). False: count four sides on every wave, as the game was before that day.
    "SideCrowd": {"1": 3.2, "2": 1.75, "3": 1.25, "4": 1.0},
    # A place kept free for piloting turrets (being built 2026-12-31); like this it changes nothing. A player sits on
    # their best turret Share of the time and it does Mult x as much meanwhile (D27's 1.5x fire rate x 1.5x damage
    # isn't counted either: the model's player never mans a turret).
    "Pilot": {"Share": 0.0, "Mult": 1.0},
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
    # a new turret (it has an Act): `dps` is all it does a second, over everything it hits
    act: bool = False
    planned: bool = False     # only in TURRET-BUILD.md so far
    share: list | None = None # [(log10 of the pile, log10 of a monster's health in seconds of `unit`, share of `unit` done)]
    boss_share: float = 1.0   # share of `unit` done to a lone boss
    unit: float = 0.0         # the DPS of its odds before the cut for holding or moving monsters (Dps.Soft)


class ActShare:
    """What the new turrets get done of the DPS of their odds, measured (act_share.luau) with the game's own acts: curves
    over how tough the monsters are for it, one for each size of the pile at the base, and its share against a lone boss.
    Weak monsters (Flood) were measured with new ones at the edge of its reach the moment there was room: in the other
    runs a strong turret killed them as they walked in, so those say how fast they walk, not how many it can kill.
    A turret that wasn't measured gets the middle of its tier, or of the tiers next to it."""

    def __init__(self, path=ACT_SHARE_JSON):
        d = load_json(path) if os.path.exists(path) else {"Turrets": {}}
        self.by = {k: t for k, t in d["Turrets"].items() if t["Piles"]}

    def of(self, item, soft):
        t = self.by.get(item.id)
        if t:
            return self.curves(t["Piles"], t.get("Flood")), t["Boss"]
        order = list(RARITY_ORDER)
        near = sorted({x["Tier"] for x in self.by.values()},
                      key=lambda r: (abs(order.index(r) - order.index(item.rarity)), order.index(r)))
        if not near:
            sys.exit("measured/act_share.json is missing: the new turrets need it (MODEL.md \"New turrets\")")
        some = [x for x in self.by.values() if x["Tier"] == near[0]]
        # (the others' own cut for holding or moving is taken out, this one's put in)
        def middle(get):
            H = get(some[0])["H"]
            rows = [np.array(get(x)["Share"], float) / x["Soft"] for x in some if get(x) and get(x)["H"] == H]
            return {"H": H, "Share": np.median(rows, axis=0) * soft}
        piles = {k: middle(lambda x, k=k: x["Piles"].get(k)) for k in some[0]["Piles"]}
        flood = middle(lambda x: x.get("Flood")) if some[0].get("Flood") else None
        return self.curves(piles, flood), float(np.median([x["Boss"] / x["Soft"] for x in some])) * soft


    @staticmethod
    def curves(piles, flood):
        """[(log10 pile, log10 H, share), ...], the smallest pile first. The flood stands in for the biggest pile's weak
        monsters; a smaller pile goes on below its weakest ones as the biggest does."""
        out = []
        for k in sorted(piles, key=int, reverse=True):
            H, share = np.log10(piles[k]["H"]), np.array(piles[k]["Share"], float)
            if flood:
                fh, fs = np.log10(flood["H"]), np.array(flood["Share"], float)
                if out:
                    big = out[0]
                    low = big[1] < H[0] - 1e-9
                    H, share = np.append(big[1][low], H), np.append(
                        big[2][low] * share[0] / float(np.interp(H[0], big[1], big[2])), share)
                else:
                    tough = H > fh[-1] + 1e-9
                    H, share = np.append(fh, H[tough]), np.append(fs, share[tough])
            out.append((math.log10(int(k)), H, share))
        return out[::-1]


RARITY_ORDER = ("Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite")


class GameData:
    def __init__(self, path=DATA_JSON):
        d = load_json(path)
        self.raw = d
        gc = d["gameConfig"]
        self.gc = gc
        self.items: list[Item] = []
        shares = None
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
                if it.get("Act"):
                    shares = shares or ActShare()
                    keys = {t.get("Key") for t in it["Act"].get("Tags") or []}
                    cut = d["turretActRules"]["Dps"]["Soft"]
                    soft = (cut["Hold"] if "Hold" in keys else 1) * (cut["Move"] if "Move" in keys else 1)
                    item.act, item.planned, item.unit = True, bool(it.get("Planned")), item.dps / soft
                    item.share, item.boss_share = shares.of(item, soft)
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
        # the die a new profile has equipped, and what a rebirth resets you to (Data.Dice.Start: Wooden
        # since 2027-01-01, Iron before); the dice under it are owned too, so it is the least you ever have
        if "diceStart" not in d:
            raise KeyError("data.json has no diceStart: re-run `lune run tools/balance/dump_data.luau`")
        self.start_die = next(i for i, x in enumerate(self.dice) if x["Id"] == d["diceStart"])
        self.tree = {b["Id"]: b for b in d["upgradeTree"]}
        self.rebirth_stats = {s["Id"]: s for s in d["rebirthStats"]["List"]}
        self.potions = d.get("potionDrops") or {}  # Data.PotionDrops (D23), {} in an older dump
        self.index_rewards = d["indexRewards"]
        self._monster_rules = {}

    def monster_rules(self, cal):
        """The monster variety rules (monsters.MonsterRules) for a calibration, shared by every Threat."""
        key = json.dumps({"P": cal.get("Powers") or {}, "B": cal["BossSeconds"], "H": cal.get("HitStopBoss", 1.0)},
                         sort_keys=True)
        mr = self._monster_rules.get(key)
        if mr is None:
            mr = self._monster_rules[key] = MonsterRules(self, cal)
        return mr

    # items you can roll in a world (global items + that world's exclusives), rarest first
    def pool(self, world_order: int):
        return [i for i in self.items if i.world is None or i.world == world_order]

    def world(self, order: int):
        return self.worlds[order - 1]

    def trait_dps_mean(self, act=False):
        """Mean DPS factor of a turret's trait (weights as RollTrait picks them); act: on a new turret."""
        tot, acc = 0.0, 0.0
        for t in self.traits:
            if "Turret" not in t["AppliesTo"]:
                continue
            m = (act and t.get("Act") or t).get("Modifiers", {})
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
def horde_factor(item: Item, dmg: float, hp: float, cal, crowd: float = 1.0) -> float:
    """Damage that counts per shot against a crowd of monsters with `hp` health each, divided by dmg.
    crowd: how many times denser the crowd is than on a normal wave (a twist wave's monsters come count_mult x as
    fast, so blasts, pierce lines and auras catch that many more; the densities were measured on normal waves)."""
    cap = cal["AreaCap"]

    def capped(d):  # damage that counts on one monster
        return min(d, hp)

    if item.hit == "Aura":
        k = min(cap, cal["AuraDensity"] * crowd * item.range ** 2)
        k = max(1.0, k)
        return k * capped(dmg) / dmg
    if item.hit == "Pierce":
        k = min(cap, 1 + cal["LineDensity"] * crowd * item.range)
        total = (k - 1) * capped(dmg) + capped(dmg * item.primary)
        if item.splash > 0:
            total += min(cap, cal["BlastDensity"] * crowd * item.splash ** 2) * capped(dmg)
        return total / dmg
    if item.splash > 0:
        k = min(cap, 1 + cal["BlastDensity"] * crowd * item.splash ** 2)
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


def act_share(item: Item, h: float, pile: float = 300) -> float:
    """Share of `unit` a new turret does to a horde whose monsters have `h` seconds of it as health each, `pile` of them at the
    base. Weaker ones than were measured: it kills as many a second as it did there, no more; tougher ones: as at the
    toughest. Between two measured piles it goes with the logarithm of the pile, outside them it stays."""
    lh, lp = math.log10(max(h, 1e-12)), math.log10(max(pile, 1))

    def at(x, y):
        return y[0] * 10 ** (lh - x[0]) if lh < x[0] else float(np.interp(lh, x, y))
    curves = item.share
    if lp <= curves[0][0]:
        return at(*curves[0][1:])
    for a, b in zip(curves, curves[1:]):
        if lp <= b[0]:
            t = (lp - a[0]) / (b[0] - a[0])
            return (1 - t) * at(*a[1:]) + t * at(*b[1:])
    return at(*curves[-1][1:])


def turret_output(item: Item, mult: float, hp: float, cal, crowd: float = 1.0, shield: float = 0.0,
                  boss_shield: float = 0.0, shield_mult: float = 1.0, rate_mult: float = 1.0, pile: float = 300):
    """(what EQUIP BEST ranks it by, DPS that counts against the horde, DPS against a boss) of one turret at `mult` x its
    damage. A new turret does what was measured (its hits are blasts, lines and touches: a front shield doesn't stop them)."""
    dmg = item.damage * mult
    rate = item.rate * rate_mult
    if item.act:
        unit = item.unit * mult * rate_mult
        return dmg * rate, unit * act_share(item, hp / unit, pile), unit * item.boss_share
    horde = dmg * rate * horde_factor(item, dmg, hp, cal, crowd) * shield_factor(item, shield, shield_mult)
    return horde, horde, dmg * item.primary * rate * shield_factor(item, boss_shield, shield_mult)


def single_shot(item: Item) -> bool:
    """A turret whose shots a front shield (Shielded) blocks: one target, no blast, no chain (pierce lines, auras,
    blasts and chains are area hits and do full damage; EnemyService Single)."""
    return item.hit == "Single" and item.splash <= 0 and item.chains <= 0


def shield_factor(item: Item, share: float, shield_mult: float) -> float:
    """DPS that counts against monsters whose health is `share` front-shielded, over the turret's plain DPS."""
    if share <= 0 or not single_shot(item):
        return 1.0
    return 1.0 / ((1 - share) + share * shield_mult)


def wave_needs(th: dict, cal, night: float = 1.0, bosses: bool = True, speed: float = 1.0):
    """(horde, boss) DPS a wave needs: its monster health over the spawn window + slack, plus the minions and the
    heals and shields the bosses bring during their fight; the boss health over the fight. Hit stop (D22) stretches
    the slack and the fight, except on what can't be stopped (Tank). night: monster health x (Grasslands' night,
    DayNightService); speed: how much faster they walk (night: NightEnemySpeedMult), which shortens the walk in
    (slack) and the boss fight."""
    hs = cal.get("HitStopSlack", 1.0)
    slack = cal["Slack"] * (1 + (hs - 1) * (1 - th.get("nostop", 0.0))) / speed
    castle = th.get("castle")
    use = cal["Castle"]["Use"] * castle["Use"] if castle else 0.0
    if castle:  # the castle holds them off until the clock runs out
        slack += use * max(0.0, castle["Hold"] - th["seconds"] - slack)
    need_h = th["hp_total"] * night / (th["seconds"] + slack)
    if castle:
        need_h *= 1 + use * (castle["Rush"] - 1)
    need_b = 0.0
    if bosses and th["boss_hp"]:
        hb = cal.get("HitStopBoss", 1.0)
        fight = cal["BossSeconds"] * (1 + (hb - 1) * (1 - th.get("boss_nostop", 0.0))) / speed
        minions = th.get("minion_hp", 0.0) * night / fight  # (they go on coming while it lives)
        if castle:  # (and with a castle there is the whole wave to kill them)
            plain, fight = fight, fight + use * max(0.0, castle["Boss"] - fight)
            whole = plain + use * max(0.0, castle["Hold"] - plain)
            minions *= fight / whole
        need_h += minions
        need_b = th["boss_hp"] * night / fight
    return need_h, need_b


def wave_load(th: dict, horde: float, boss: float, cal, night: float = 1.0, bosses: bool = True,
              speed: float = 1.0) -> float:
    """A wave holds when this is 1 or less: the horde DPS it needs over yours, plus the boss DPS over yours."""
    need_h, need_b = wave_needs(th, cal, night, bosses, speed)
    return need_h / max(horde, 1e-9) + (need_b / max(boss, 1e-9) if need_b else 0.0)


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
        self.turrets = [i for i in self.rm.pool if i.category == "Turret"]
        self.trait = gd.trait_dps_mean(act=any(i.act for i in self.turrets))
        self.shield_mult = gd.monster_rules(cal).shield_mult()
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

    def best(self, lo: Loadout, hp: float, boss_hp: float | None = None, shield: float = 0.0,
             boss_shield: float = 0.0, crowd: float = 1.0, pile: float = 300):
        """Expected (horde DPS, boss DPS) of your best `turrets` turrets, picked like EQUIP BEST (turret_output).
        shield / boss_shield: share of the monsters' / bosses' health behind a front shield (single shots lose some);
        crowd: how much denser the crowd is than on a normal wave (horde_factor); pile: how many monsters stand at the
        base (act_share, the new turrets)."""
        outs, _, _ = self.outcomes(lo.luck, lo.mutation_mult)
        vals = []
        S = self.shield_mult
        for item, mm, p in outs:
            rank, horde, boss = turret_output(item, mm * self.trait * lo.dmg_mult, hp, self.cal, crowd, shield, boss_shield, S,
                                              lo.rate_mult, pile)
            vals.append((rank, horde, boss, p))
        vals.sort(key=lambda v: -v[0])
        h = np.array([v[1] for v in vals])
        b = np.array([v[2] for v in vals])
        p = np.array([v[3] for v in vals])
        tail = np.cumsum(p)  # P(a roll is at least this good)
        lam = lo.rolls * tail  # expected count of rolls at least this good
        horde_sum, boss_sum = 0.0, 0.0
        P = self.cal["Pilot"]
        pilot = 1 + P["Share"] * (P["Mult"] - 1)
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
            up = pilot if k == 1 else 1.0
            horde_sum += up * float((dens * h).sum())
            boss_sum += up * float((dens * b).sum())
            prev = ge
        return horde_sum, boss_sum


# ---------------------------------------------------------------------------------------------------------------
# Threat: monsters of a world and wave (WaveMath + RunManager)
# ---------------------------------------------------------------------------------------------------------------
class Threat:
    def __init__(self, gd: GameData, world_order: int, scale=None, cal=None):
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
        # each wave's cast, twist, elites, bosses and powers (monsters.py; shapes are in base units, so the tuner's
        # scale doesn't touch them)
        self.cal = cal or load_calibration()
        self.mr = gd.monster_rules(self.cal)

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

    def health_factor(self, wave, boss=False, players=1):
        """WaveMath.Health over an enemy's base Health, before MixScale and TwistHealthMult."""
        W = self.w["Waves"]
        h = self.growth_factor(wave) * (1 + 0.75 * (players - 1))
        if boss:
            h *= self.scale.get("BossHealthMult", W["BossHealthMult"])
            if wave >= 100:
                h *= self.scale.get("FinalBossMult", W.get("FinalBossMult", 1))
        h *= self.health_mult * self.scale.get("HealthMult", W.get("HealthMult", 1))
        if not boss:
            h *= self.H.get("HealthMult", 1)
        return h

    def enemy_health(self, e, wave, players=1):
        """WaveMath.Health of one enemy (regular monsters x the wave's MixScale and TwistHealthMult)."""
        h = e["Health"] * self.health_factor(wave, bool(e.get("IsBoss")), players)
        if not e.get("IsBoss"):
            sh = self.mr.shape(self.w, wave)
            h *= sh.mix_scale * sh.twist_health
        return max(1.0, h)

    def shape(self, wave):
        return self.mr.shape(self.w, wave)

    def roster(self, wave):
        """[(enemy, share of the monsters that come)] of a wave: its act, or its twist's part of it."""
        return list(self.mr.shape(self.w, wave).mix)

    def bosses(self, wave):
        """[(enemy, HealthMult)] of a boss wave (a pair at their HealthMult each), [] on other waves."""
        return list(self.mr.shape(self.w, wave).bosses)

    def boss(self, wave):
        """The (first) boss of a boss wave, or None."""
        b = self.bosses(wave)
        return b[0][0] if b else None

    def count(self, wave):
        W = self.w["Waves"]
        return min(W["MaxEnemyCount"], math.floor(W["BaseEnemyCount"] + W["CountPerWave"] * (wave - 1)))

    def wave(self, wave, players=1):
        """Numbers for one wave: avg monster health, health arriving per second, boss health, Coins.

        The wave's cast (act or twist), elites, bosses and powers come from monsters.py: avg_hp is a spawned
        monster's plain health (its cast's mean, MixScale and TwistHealthMult on), hp_total all the health the wave
        brings (split copies, heals, shields, burrowing and elites counted: power_mult), boss_hp the bosses' (a pair
        both, copies and rage counted), minion_hp what the bosses call and heal or shield during their fight. A twist
        wave has count_mult x the monsters and spawns them count_mult x as fast (RunManager), in the same time."""
        W = self.w["Waves"]
        sh = self.mr.shape(self.w, wave)
        reg = self.health_factor(wave, False, players) * sh.mix_scale * sh.twist_health
        avg_hp = max(1.0, sh.health * reg)
        n = self.count(wave)
        interval = W["SpawnInterval"]
        per_sec = self.H.get("CountMult", 1) / interval * sh.count_mult  # monsters a second at the normal pace
        hp_rate = avg_hp * sh.power_mult * per_sec
        bf = self.health_factor(wave, True, players)
        boss_hp = sh.boss_health * bf
        world_scale = self.coins["WorldMultiplier"] ** (self.order - 1) * self.scale.get("CoinMult", 1)
        kg = self.coins["KillGrowthPerWave"] ** (wave - 1)
        rm = self.H.get("RewardMult", 1)
        coin_per_kill = sh.coins * rm * kg * world_scale
        boss_coins = (sh.boss_coins * self.coins["BossBounty"] + (sh.copy_coins + sh.minion_coins) * rm) \
            * kg * world_scale
        clear = self.coins["WaveClearBonus"] * self.coins["WaveClearGrowthPerWave"] ** (wave - 1) * world_scale
        total = n * self.H.get("CountMult", 1) * sh.count_mult
        if wave < 100:
            seconds = min(W.get("MaxWaveSeconds", 90), n * interval)  # spawning stops at MaxWaveSeconds
            spawned = min(total, per_sec * seconds)
        else:
            seconds = total / per_sec  # the last wave spawns everything, at the normal pace
            spawned = total
        # sides of the map the monsters come from (Util.SideRules.CountFor)
        opens = W.get("SidesOpenAt") or (self.gd.gc.get("Sides") or {}).get("OpenAt")
        thick = self.cal["SideCrowd"]
        sides = max(1, sum(wave >= w for w in opens)) if opens and thick else 4
        # how many stand at the base on average while a wave is only just held: they are all there within half a minute (as
        # many as may be alive at once) and then get fewer until the last one dies (tools/waves/arrival.luau "held")
        alive = self.H.get("MaxAlive", 300)
        pile = spawned / 2 if spawned <= alive else alive - alive * alive / (2 * spawned)
        castle = None
        if (self.gd.gc.get("Castle") or {}).get("On"):
            clock, c = self.gd.gc["Run"]["WaveClock"], self.cal["Castle"]
            hold = (clock["Seconds"] if wave < 100 else clock["LastWaveSeconds"]) - c["Late"]
            learns = self.order == c["Learn"]["World"]
            learn = c["Learn"] if learns else {"From": 1, "Full": 2}
            castle = {"Hold": hold, "Boss": min(hold, c["LastBoss" if wave >= 100 else "FirstBoss" if sides == 1 and not learns else "Boss"]), "Rush": min(total, spawned + c["Rush"] * alive) / spawned,
                      "Use": min(1.0, learn["From"] + (1 - learn["From"]) * (wave - 1) / (learn["Full"] - 1))}
        return {
            "castle": castle,
            "seconds": seconds, "spawned": spawned, "hp_total": spawned * avg_hp * sh.power_mult,
            "avg_hp": avg_hp, "hp_rate": hp_rate, "n": n, "per_sec": per_sec, "interval": interval,
            "boss_hp": boss_hp, "boss_plain": sh.boss_plain * bf, "coin_per_kill": coin_per_kill,
            "boss_coins": boss_coins, "clear_coins": clear,
            "max_seconds": W.get("MaxWaveSeconds", 90), "total": total,
            "minion_hp": sh.minion_health * self.health_factor(wave, False, players) * sh.mix_scale,
            "shield": sh.shield, "nostop": sh.nostop, "boss_shield": sh.boss_shield, "boss_nostop": sh.boss_nostop,
            "twist": sh.twist["Id"] if sh.twist else None, "power_mult": sh.power_mult,
            "crowd": sh.count_mult * (thick[str(sides)] if thick else 1), "sides": sides, "pile": pile,
        }
