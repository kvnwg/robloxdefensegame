"""Player simulation for Roll a Defense: a reference player from a fresh profile on.

The reference player plays solo with Auto Roll on, keeps AUTO WAVE on, sells half of what they roll, buys the
best-value die or upgrade between runs, continues from checkpoints after a game over, and rebirths as soon as a
rebirth step is met (or never, to show the wall). (There is no Run Shop any more: removed 2026-12-16.)

    python3 tools/balance/sim.py            # current data: timeline + walls, written to out/
"""
from __future__ import annotations

import copy
import math
import sys
from dataclasses import dataclass, field

from model import Defence, GameData, Loadout, Threat, load_calibration, wave_load


def wave_slots(gc, wave: int) -> int:
    """Run slots: turrets (and structures) added by the waves cleared in a run (user request 2026-12-18,
    LuckService:WaveSlots). While fighting `wave`, wave - 1 waves are cleared."""
    L = gc["Placement"]["Limits"]
    step = L.get("WaveStep") or 0
    if step <= 0:
        return 0
    return max(0, min(int(L.get("WaveSlotsMax", 3)), (int(wave) - 1) // int(step)))


@dataclass
class Policy:
    sell_share: float = 0.5      # share of rolled items the player sells (the rest are deleted when the bag is full)
    pickup_share: float | None = None  # share of the kill gold on the ground they pick up (None: calibration PickupShare)
    rebirth: bool = True         # rebirth as soon as a step is met
    passes: dict = field(default_factory=dict)  # owned passes: {"LuckMult": x, "CoinMult": y, "RevealMult": z,
    #                                             "Rolls": n (Double Roll), "Nonstop": True (Nonstop Rolling)}
    max_hours: float = 80.0
    max_rebirths: int = 8
    shop_in_run: bool = True     # also buys in the breaks of a run (the Upgrade menu is open there), not only after it


@dataclass
class Profile:
    coins: float = 300.0
    die: int = 0
    tree: dict = field(default_factory=dict)
    rebirths: int = 0
    rs: dict = field(default_factory=dict)       # rebirth stat levels
    unlocked: int = 1
    cleared: set = field(default_factory=set)
    highest_wave: int = 0
    cleared_since_rebirth: set = field(default_factory=set)
    checkpoints: dict = field(default_factory=dict)  # world -> (wave, item_rolls, luck_at_save)
    total_item_rolls: float = 0.0
    frontier: int = 0  # furthest (world - 1) x 100 + wave cleared


class Sim:
    def __init__(self, gd: GameData | None = None, cal=None, policy: Policy | None = None, scales=None, knobs=None,
                 defence=None):
        self.gd = gd or GameData()
        self.knobs = knobs or {}
        if self.knobs:
            self.gd = copy.deepcopy(self.gd)
            k = self.knobs
            for i, d in enumerate(self.gd.dice):
                if "DicePrices" in k:
                    d["Price"] = k["DicePrices"][i]
                if "DiceRebirths" in k:
                    d["Rebirths"] = k["DiceRebirths"][i]
            for key in ("LuckPerRebirth", "CoinsPerRebirth"):
                if key in k:
                    self.gd.gc["Rebirth"][key] = k[key]
            if "SellExponent" in k:
                self.gd.gc["Selling"]["SellExponent"] = k["SellExponent"]
            if "KillGrowthPerWave" in k:
                self.gd.gc["Coins"]["KillGrowthPerWave"] = k["KillGrowthPerWave"]
            if "WorldMultiplier" in k:
                self.gd.gc["Coins"]["WorldMultiplier"] = k["WorldMultiplier"]
            if "RollSpeedCosts" in k:
                for hx, cost in zip(self.gd.tree["RollSpeed"]["Hexes"], k["RollSpeedCosts"]):
                    hx["Cost"] = cost
        self.cal = cal or load_calibration()
        self.pol = policy or Policy()
        self.pickup = self.pol.pickup_share if self.pol.pickup_share is not None else self.cal["PickupShare"]
        self.scales = scales or {}
        self.defence = defence or {k: Defence(self.gd, k, self.cal) for k in range(1, 9)}
        self.threat = {k: Threat(self.gd, k, self.scales.get(k), self.cal) for k in range(1, 9)}
        self.gc = self.gd.gc
        self.events = []
        self.samples = []
        self.snapshots = []  # (t, profile) just before each rebirth, to branch "what if they don't rebirth"
        self.t = 0.0
        self.extra_luck = 1.0  # the tuner's correction for its anchor players (1 in a normal simulation)
        self.purchases = []  # (t, kind, what, cost, rebirths): every die and upgrade hex bought
        # a new profile's die and what a rebirth resets to (Data.Dice.Start: Wooden since 2027-01-01)
        self.start_die = self.gd.start_die
        # day and night (Grasslands, DayNightService): (monster health x, walk speed x, share of the waves at night).
        # A monster's health and speed are set when it spawns, at night NightEnemyHealthMult and NightEnemySpeedMult;
        # when a wave lands in a night depends on how long waves take and when START is pressed, so every wave counts
        # the night by its share of the day (NightFraction; calibration "NightShare" overrides it). A real run doesn't
        # average: tools/balance/night_spread.py plays these loads through random clocks (MODEL.md section 8).
        self.daynight = {}
        for k in range(1, 9):
            dn = (self.gd.world(k).get("Mechanics") or {}).get("DayNight")
            if dn and dn.get("NightEnemyHealthMult", 1.0) != 1.0:
                share = self.cal.get("NightShare", dn.get("NightFraction", 0.0))
                self.daynight[k] = (dn["NightEnemyHealthMult"], dn.get("NightEnemySpeedMult", 1.0), share)

    def new_profile(self, **kw) -> Profile:
        """A new player's profile: the start die (Data.Dice.Start) and the given fields."""
        kw.setdefault("die", self.start_die)
        return Profile(**kw)

    # --- profile maths (LuckService) -------------------------------------------------------------------------
    def tree_value(self, p: Profile, branch: str) -> float:
        b = self.gd.tree.get(branch)
        if not b:
            return 0.0
        n = p.tree.get(branch, 0)
        return sum(h["Value"] for h in b["Hexes"][:n])

    def rs_value(self, p: Profile, sid: str) -> float:
        s = self.gd.rebirth_stats.get(sid)
        return s["PerLevel"] * p.rs.get(sid, 0) if s else 0.0

    def index_mult(self, p: Profile) -> float:
        m = 1.10  # every trait: quickly
        if p.total_item_rolls > 1.5e5:
            m += 0.15  # every mutation (Void is 1 in 100K)
        m += 0.05 * len(p.cleared)
        return m

    def luck(self, p: Profile) -> float:
        L = self.gd.dice[p.die]["Luck"]
        L *= 1 + self.tree_value(p, "Luck")
        L *= 1 + self.gc["Rebirth"]["LuckPerRebirth"] * p.rebirths
        L *= self.index_mult(p)
        L *= 1 + self.rs_value(p, "Luck")
        L *= self.pol.passes.get("LuckMult", 1)
        return L * self.extra_luck

    def coin_mult(self, p: Profile) -> float:
        m = 1 + self.tree_value(p, "Money")
        m *= 1 + self.gc["Rebirth"]["CoinsPerRebirth"] * p.rebirths
        m *= 1 + self.rs_value(p, "Cash")
        m *= self.pol.passes.get("CoinMult", 1)
        return m

    def wave_bonus(self, p: Profile) -> float:
        return (1 + self.tree_value(p, "StartingCoins")) * (1 + self.rs_value(p, "StartingCoins"))

    def roll_seconds(self, p: Profile, reveal_mult: float = 1.0) -> float:
        node = self.gd.tree["RollSpeed"]
        mult = max(node.get("MinMultiplier", 0.3), 1 - self.tree_value(p, "RollSpeed"))
        mult *= self.pol.passes.get("RevealMult", 1) * reveal_mult
        return self.gc["Reveal"]["BaseSeconds"] * mult + self.gc["AutoRoll"]["GapSeconds"]

    # --- when Auto Roll rolls (D3, Util.RollGate) and the potions monsters drop (D23) -------------------------------
    def nonstop(self) -> bool:
        """The Nonstop Rolling pass: Auto Roll keeps rolling between waves too."""
        return bool(self.pol.passes.get("Nonstop"))

    def pre_wave_rolls(self, roll_s: float) -> float:
        """Rolls before the first wave of a run (a CONTINUE too): all the First Round Buff's rolls, because the first
        wave waits for them (D3, since 2026-12-18). Nonstop Rolling owners don't hold the wave: they roll what fits
        in FirstWaveDelay (and roll on through the waves anyway)."""
        if self.nonstop():
            return self.gc["Run"]["FirstWaveDelay"] / roll_s
        return self.gc["AutoRoll"].get("FirstRoundRolls", 0)

    def pre_wave_seconds(self, roll_s: float) -> float:
        """Seconds from a run's start to its first wave: the First Round Buff's rolls (at most FirstRoundHoldMax),
        then the AUTO WAVE countdown of FirstWaveDelay. Nonstop Rolling owners don't hold it: FirstWaveDelay."""
        delay = self.gc["Run"]["FirstWaveDelay"]
        if self.nonstop():
            return delay
        held = self.gc["AutoRoll"].get("FirstRoundRolls", 0) * roll_s
        return min(held, self.gc["AutoRoll"].get("FirstRoundHoldMax", 120)) + delay

    def live_seconds(self, dur: float) -> float:
        """The seconds of a wave plus its break in which Auto Roll rolls: the wave, not the break (unless Nonstop)."""
        return dur if self.nonstop() else max(0.0, dur - self.cal["Break"])

    def potion_step(self, pot: dict, kills: float, dur: float) -> dict:
        """One wave's expected potion drops (D23): every kill has PotionDrops.Chance of a drop, the Pool picks the
        buff, each drop adds its Seconds to that buff's timer (at most MaxSeconds; timers run in real time and carry
        over into the next wave). Updates `pot` (seconds left per buff) and returns the share of the wave each buff
        was on."""
        P = self.gd.potions
        chance, pool = P.get("Chance", 0), P.get("Pool") or []
        if not chance or not pool or dur <= 0:
            return {}
        total_w = sum(e.get("Weight", 1) for e in pool) or 1
        up = {}
        for e in pool:
            b = (P.get("Buffs") or {}).get(e["Id"])
            if not b:
                continue
            drops = kills * chance * e.get("Weight", 1) / total_w
            left = min(b.get("MaxSeconds", 300), pot.get(e["Id"], 0.0) + drops * b.get("Seconds", 60))
            on = min(left, dur)
            pot[e["Id"]] = left - on
            up[e["Id"]] = on / dur
        return up

    def potion_rolls(self, p: Profile, up: dict, roll_s: float) -> tuple[float, float]:
        """(roll factor, Luck factor) of a wave with potion uptimes `up`: more rolls while the Roll Speed potion is on,
        and rolls under the Luck potion count LuckMult times (for the rare items that make the defence, R rolls at
        L x Luck are worth L x R rolls)."""
        buffs = self.gd.potions.get("Buffs") or {}
        speed, luck = 1.0, 1.0
        for bid, u in up.items():
            b = buffs.get(bid) or {}
            if b.get("RevealMult"):
                speed += u * (roll_s / self.roll_seconds(p, b["RevealMult"]) - 1)
            if b.get("LuckMult"):
                luck += u * (b["LuckMult"] - 1)
        return speed, luck

    def wave_slots(self, wave: int) -> int:
        """Run slots (GameConfig.Placement.Limits WaveStep / WaveSlotsMax, LuckService:WaveSlots): 1 more turret for
        every WaveStep waves cleared in the run, at most WaveSlotsMax. While fighting `wave`, wave - 1 are cleared."""
        return wave_slots(self.gc, wave)

    def turret_cap(self, p: Profile, wave: int = 1) -> int:
        L = self.gc["Placement"]["Limits"]
        return L["BaseTurrets"] + L["TurretsPerRebirth"] * p.rebirths + self.wave_slots(wave)

    def dmg_mult(self, p: Profile) -> float:
        return (1 + self.tree_value(p, "TurretDamage")) * (1 + self.rs_value(p, "Damage"))

    def mutation_mult(self, p: Profile) -> float:
        return (1 + self.tree_value(p, "Fortune")) * (1 + self.rs_value(p, "MutationLuck"))

    # --- purchases ---------------------------------------------------------------------------------------------
    VALUE = {"Luck": 0.45, "TurretDamage": 1.0, "RollSpeed": 0.45, "Money": 0.3, "StartingCoins": 0.12, "Fortune": 0.05,
             "CoreHealth": 0.05}

    def shop_permanent(self, p: Profile):
        """Buy the best value per Coin (the best die you can afford, upgrade tree hexes) until nothing is affordable."""
        bought = []
        while True:
            cands = []
            cur = self.gd.dice[p.die]["Luck"]
            best_die = None
            for i, d in enumerate(self.gd.dice):
                if d.get("Rebirths", 0) > p.rebirths:
                    continue
                if d["Luck"] > cur and d["Price"] <= p.coins and (best_die is None or d["Luck"] > self.gd.dice[best_die]["Luck"]):
                    best_die = i
            if best_die is not None:
                d = self.gd.dice[best_die]
                cands.append((0.45 * math.log10(d["Luck"] / cur) / max(d["Price"], 1), ("die", best_die), d["Price"]))
            for bid, w in self.VALUE.items():
                b = self.gd.tree.get(bid)
                if not b:
                    continue
                n = p.tree.get(bid, 0)
                if n >= len(b["Hexes"]):
                    continue
                fr = b.get("From")
                if n == 0 and fr and p.tree.get(fr["Branch"], 0) < fr["Index"]:
                    # the game's UpgradeTree.CanBuy: a branch grows out of a hex of another (Wave Bonus out of Coins II,
                    # Fortune out of Luck X, Health out of Damage I); until 2026-12-18 the model skipped this
                    continue
                hx = b["Hexes"][n]
                if hx["Cost"] > p.coins:
                    continue
                before = self.tree_value(p, bid)
                if bid == "RollSpeed":
                    gain = w * math.log10(max(0.3, 1 - before) / max(0.3, 1 - before - hx["Value"]))
                else:
                    gain = w * math.log10((1 + before + hx["Value"]) / (1 + before))
                if gain > 0:
                    cands.append((gain / max(hx["Cost"], 1), ("tree", bid), hx["Cost"]))
            if not cands:
                break
            cands.sort(key=lambda c: -c[0])
            _, (kind, what), cost = cands[0]
            if kind == "die":
                p.die = what
            else:
                p.tree[what] = p.tree.get(what, 0) + 1
            p.coins -= cost
            bought.append((kind, what))
            self.purchases.append((self.t, kind, what if kind == "tree" else self.gd.dice[what]["Id"], cost, p.rebirths,
                                   p.tree.get(what, 0) if kind == "tree" else 0))
        return bought

    # --- a wave ------------------------------------------------------------------------------------------------
    def wave_check(self, p, world, wave, item_rolls, bosses=True):
        th = self.threat[world].wave(wave)
        luck = self.luck(p)
        lo = Loadout(luck=luck, rolls=item_rolls, turrets=self.turret_cap(p, wave), dmg_mult=self.dmg_mult(p),
                     mutation_mult=self.mutation_mult(p))
        horde, boss = self.defence[world].best(lo, th["avg_hp"], th["boss_hp"] or None, th["shield"], th["boss_shield"],
                                               th["crowd"], th["pile"])
        cut = self.cal["MechanicCut"].get(str(world), 1.0)
        horde, boss = horde * cut, boss * cut
        load = wave_load(th, horde, boss, self.cal, bosses=bosses)
        dn = self.daynight.get(world)
        if dn and dn[2] > 0:
            # the night part: tougher monsters (fewer of them die to one shot) that walk in faster
            hm, sm, share = dn
            hn, bn = self.defence[world].best(lo, th["avg_hp"] * hm, ((th["boss_hp"] or 0) * hm) or None, th["shield"],
                                              th["boss_shield"], th["crowd"], th["pile"])
            night = wave_load(th, hn * cut, bn * cut, self.cal, night=hm, bosses=bosses, speed=sm)
            load = (1 - share) * load + share * night
        return load <= 1.0, load, th, horde, boss, luck

    def play_run(self, p: Profile, world: int, start_wave: int = 1, item_rolls: float = 0.0, trace=None,
                 bosses=True, keep_going=False, upto=100, leave_for_rebirth=False):
        """Plays waves until a game over or the world clear. Returns (last wave cleared, kill Coins).
        For the tuner: `trace` (a list) gets each wave's loadout and load; bosses=False ignores the boss part of a
        wave; keep_going plays on through lost waves (to see the loadout later in the run); upto stops early.
        leave_for_rebirth: when a rebirth step is met during the run, leave at that checkpoint to rebirth."""
        ready_before = self.rebirth_ready(p)
        roll_s = self.roll_seconds(p)
        rm = self.defence[world].rm
        cm = self.coin_mult(p)
        wb = self.wave_bonus(p)
        sell_tree = 1 + self.tree_value(p, "SellValue")
        kill_coins = 0.0
        wave = start_wave
        if True:
            # the first wave (also after CONTINUE) waits for the First Round Buff's rolls (D3), then FirstWaveDelay
            # (AUTO WAVE on); with Nonstop Rolling it doesn't wait for the buff, and Auto Roll keeps rolling
            self.t += self.pre_wave_seconds(roll_s)
            item_rolls += self.pre_wave_rolls(roll_s) / rm.rolls_per_item * self.pol.passes.get("Rolls", 1)
        pot = {}  # potion timers (D23): seconds left per buff, this run only
        last_ok = start_wave - 1
        lost = False
        while wave <= upto:
            ok, load, th, horde, boss, luck = self.wave_check(p, world, wave, item_rolls, bosses)
            if trace is not None:
                trace.append({"wave": wave, "rolls": item_rolls, "load": load, "luck": luck})
            if not ok and not keep_going:
                # the wave is lost: about half of it was played
                self.t += th["seconds"] * 0.6 + 10
                break
            lost = lost or not ok
            rush = min(5.0, max(1.0, 1 / max(load, 1e-9)))  # a strong defence gets the wave sooner (Rush)
            spawn_s = th["total"] / th["per_sec"] / rush
            spawned = th["total"] if rush >= th["total"] / max(th["per_sec"] * th["max_seconds"], 1) or wave >= 100 else th["per_sec"] * th["max_seconds"]
            spawned = min(spawned, th["total"])
            dur = min(spawn_s, th["max_seconds"]) + self.cal["WaveTail"] * min(1, max(0.3, load))
            if th["castle"]:  # behind a castle one fights on until the clock runs out
                dur = max(dur, min(1, load) * (th["castle"]["Hold"] + 5))
            dur += self.cal["Break"]
            coins = (spawned * th["coin_per_kill"] + th["boss_coins"]) * cm
            coins *= self.pickup  # kill Coins drop as gold on the ground (D21)
            kill_coins += coins
            coins += th["clear_coins"] * cm * wb
            # Auto Roll rolls while the wave is fought, not in the break (D3), faster under a Roll Speed potion;
            # rolls under a Luck potion count double for the defence (D23)
            speed, luck_x = self.potion_rolls(p, self.potion_step(pot, spawned + (1 if th["boss_hp"] else 0), dur),
                                              roll_s)
            new_rolls = self.live_seconds(dur) * speed / roll_s / rm.rolls_per_item * self.pol.passes.get("Rolls", 1)
            _, sell, _ = self.defence[world].outcomes(luck, self.mutation_mult(p))
            coins += new_rolls * sell * self.pol.sell_share * sell_tree
            item_rolls += new_rolls * luck_x
            p.total_item_rolls += new_rolls
            self.t += dur
            p.coins += coins
            if self.pol.shop_in_run:  # the shop is open during a run: buy in the break
                old = self.luck(p)
                self.shop_permanent(p)
                item_rolls *= old / self.luck(p)  # the rolls so far, at the new Luck (as at a CONTINUE)
                roll_s, cm, wb = self.roll_seconds(p), self.coin_mult(p), self.wave_bonus(p)
                sell_tree = 1 + self.tree_value(p, "SellValue")
            if not lost:
                last_ok = wave
            p.highest_wave = max(p.highest_wave, wave)
            p.frontier = max(p.frontier, (world - 1) * 100 + wave)
            if wave % self.gc["Run"]["CheckpointEvery"] == 0 and wave < 100:
                p.checkpoints[world] = (wave, item_rolls, luck)
                if leave_for_rebirth and not lost and not ready_before and self.rebirth_ready(p):
                    break  # the step is met and saved here: leave the run and rebirth
            wave += 1
        if last_ok >= 100:
            bonus = self.gc["Coins"]["ClearBonusFrac"] * kill_coins
            p.coins += bonus
            p.cleared.add(world)
            p.cleared_since_rebirth.add(world)
            p.unlocked = max(p.unlocked, min(8, world + 1))
            p.checkpoints.pop(world, None)
        self.t += self.cal["RunOverhead"]
        return last_ok, kill_coins

    # --- rebirth (Util.RebirthRules) ------------------------------------------------------------------------------
    def rebirth_ready(self, p: Profile) -> bool:
        steps = self.gc["Rebirth"]["Steps"]
        r = p.rebirths
        if r < len(steps):
            s = steps[r]
            if "Wave" in s:
                return p.highest_wave >= s["Wave"]
            return s["World"] in p.cleared_since_rebirth or s["World"] in p.cleared
        return self.gc["Rebirth"]["RequiredWorldCleared"] in p.cleared_since_rebirth

    def do_rebirth(self, p: Profile):
        p.rebirths += 1
        p.coins = 0.0
        p.die = self.start_die  # dice go back to the start dice (ProgressionService Rebirth)
        p.tree = {}
        # checkpoints are kept, as ProgressionService does: you can continue a run with the turrets you rolled
        p.cleared_since_rebirth = set()
        self.rebirth_point(p)

    def rebirth_point(self, p: Profile):
        """1 Rebirth Stat point (every rebirth, the Day-7 free one too): Damage until maxed, then Luck, then Coins."""
        for sid in ("Damage", "Luck", "Cash"):
            s = self.gd.rebirth_stats.get(sid)
            if s and p.rs.get(sid, 0) < s.get("MaxLevel", 25):
                p.rs[sid] = p.rs.get(sid, 0) + 1
                break

    # --- the whole journey ---------------------------------------------------------------------------------------
    def quick_run(self, p: Profile, world: int, start_wave=1, rolls=0.0):
        """Dry run (no side effects): (last wave held, Coins earned, seconds), in steps of 4 waves."""
        roll_s = self.roll_seconds(p)
        rpi = self.defence[world].rm.rolls_per_item
        cm = self.coin_mult(p)
        coins, secs = 0.0, self.pre_wave_seconds(roll_s)
        rolls += self.pre_wave_rolls(roll_s) / rpi * self.pol.passes.get("Rolls", 1)
        pot = {}
        last = start_wave - 1
        for w in range(start_wave, 101, 4):
            ok, load, th, *_ = self.wave_check(p, world, w, rolls)
            if not ok:
                break
            dur = min(th["seconds"], th["max_seconds"]) + self.cal["WaveTail"]
            if th["castle"]:
                dur = max(dur, min(1, load) * (th["castle"]["Hold"] + 5))
            dur += self.cal["Break"]
            step = min(4, 101 - w)
            got = step * ((th["spawned"] * th["coin_per_kill"] + th["boss_coins"] / 4) * self.pickup
                          + th["clear_coins"]) * cm
            coins += got
            secs += step * dur
            speed, luck_x = self.potion_rolls(p, self.potion_step(pot, step * (th["spawned"] + (1 if th["boss_hp"] else 0)),
                                                                  step * dur), roll_s)
            rolls += step * self.live_seconds(dur) * speed * luck_x / roll_s / rpi * self.pol.passes.get("Rolls", 1)
            last = w + step - 1
        return last, coins, secs

    def choose_world(self, p: Profile):
        """Push the frontier when a run there (fresh, or from its checkpoint) would beat your record; otherwise farm
        the unlocked world with the most Coins per hour (a world you can clear and haven't since your last rebirth
        counts double)."""
        options = []
        for world in range(1, p.unlocked + 1):
            starts = [None] + ([p.checkpoints[world]] if world in p.checkpoints else [])
            for cp in starts:
                if cp:
                    wave0, rolls0, luck0 = cp
                    rolls = rolls0 * luck0 / self.luck(p)
                    last, coins, secs = self.quick_run(p, world, wave0 + 1, rolls)
                    if last <= wave0:
                        continue
                else:
                    last, coins, secs = self.quick_run(p, world)
                    if last < 1:
                        continue
                options.append((world, cp, last, coins / max(secs, 1)))
        front = p.unlocked
        base = (front - 1) * 100
        record = p.frontier - base if p.frontier > base else 0
        push = [o for o in options if o[0] == front and front not in p.cleared and o[2] > record]
        if push:
            o = max(push, key=lambda o: (o[2], o[3]))
            return o[0], o[1]
        best, best_score = (1, None), -1.0
        for world, cp, last, rate in options:
            score = rate * (2 if last >= 100 and world not in p.cleared_since_rebirth else 1)
            if score > best_score:
                best, best_score = (world, cp), score
        return best

    def run(self, p: Profile | None = None, t0: float = 0.0, until_hours: float | None = None, stop_rebirths=None):
        fresh = p is None
        p = p or self.new_profile()
        self.p = p
        self.t = t0
        limit = (until_hours if until_hours is not None else self.pol.max_hours) * 3600
        if fresh:
            self.shop_permanent(p)
        stall = 0
        last_progress = (0, 0)
        while self.t < limit and p.rebirths < self.pol.max_rebirths:
            if stop_rebirths is not None and p.rebirths >= stop_rebirths:
                break
            world, cp = self.choose_world(p)
            if cp:
                wave0, rolls0, luck0 = cp
                rolls = rolls0 * luck0 / self.luck(p)  # old rolls, at today's Luck
                reached, _ = self.play_run(p, world, wave0 + 1, rolls, leave_for_rebirth=self.pol.rebirth)
            else:
                reached, _ = self.play_run(p, world, 1, 0.0, leave_for_rebirth=self.pol.rebirth)
            self.samples.append({"t": self.t, "world": world, "wave": reached, "luck": self.luck(p), "coins": p.coins,
                                 "die": self.gd.dice[p.die]["Id"], "rebirths": p.rebirths,
                                 "P": progress(p), "run_P": (world - 1) * 100 + reached})
            if reached >= 100:
                self.events.append({"t": self.t, "event": f"clear W{world}", "rebirths": p.rebirths, "luck": self.luck(p)})
            bought = self.shop_permanent(p)
            if self.pol.rebirth and self.rebirth_ready(p):
                self.snapshots.append((self.t, copy.deepcopy(p)))
                self.events.append({"t": self.t, "event": f"rebirth {p.rebirths + 1}", "rebirths": p.rebirths,
                                    "luck": self.luck(p), "world": world, "wave": reached, "die": self.gd.dice[p.die]["Id"]})
                self.do_rebirth(p)
                self.shop_permanent(p)
            prog = (p.unlocked, p.highest_wave, len(p.cleared))
            if prog == last_progress and not bought:
                stall += 1
            else:
                stall = 0
            last_progress = prog
            if stall > 60:
                self.events.append({"t": self.t, "event": "stalled", "rebirths": p.rebirths, "luck": self.luck(p)})
                break
        return self


def hours(t):
    return t / 3600


def progress(p: Profile) -> int:
    """Furthest point reached: (world - 1) x 100 + wave, from cleared worlds and the record wave of the frontier."""
    best = max([w * 100 for w in p.cleared] + [0])
    return max(best, getattr(p, "frontier", 0))


def main():
    sim = Sim().run()
    for e in sim.events:
        print(f'{hours(e["t"]):7.2f} h  {e["event"]:<12} rebirths={e["rebirths"]} luck={e["luck"]:.3g}', {k: v for k, v in e.items() if k not in ("t", "event", "rebirths", "luck")})
    last = sim.samples[-1]
    print("end:", {k: (f"{v:.3g}" if isinstance(v, float) else v) for k, v in last.items()}, "hours", round(hours(sim.t), 1))


if __name__ == "__main__":
    main()
