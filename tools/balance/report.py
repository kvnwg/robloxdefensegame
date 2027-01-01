"""Balance report: what the tuned numbers do, next to the game as it is now.

    python3 tools/balance/report.py [now.json]     # reads out/tuned.json; writes docs/design-review/balance/REPORT.md + charts

With the game with castles (dump_data.luau new castle combos > x.json, BALANCE_DATA=x.json, out/tuned_castle.json) it writes a
report of its own, REPORT-CASTLE.md, where now.json is the game without them.

now.json: a dump of the game as players have it, when out/data.json already holds something new next to the tuned numbers
(2026-12-31: the new turrets). Without it *now* is out/data.json.

Every number comes from the model (model.py), the player simulation (sim.py) and the tuner's output (tune.py).
"""
from __future__ import annotations

import copy
import json
import math
import os
import re
import statistics
import sys

from model import (HERE, Defence, GameData, Loadout, act_share, load_calibration, load_json, out_json, turret_output,
                   wave_load, wave_needs)
from sim import Policy, Profile, Sim, hours, wave_slots
from svgchart import BLUES, INK2, SERIES, Chart
import castle
import combos
import first_run
import tune_lib

class CoopSim(Sim):
    """A co-op party with the world's preset: preset Luck (no personal boosts), 3 turrets each, the preset's Roll
    Speed hexes, monster health x (1 + 0.75 x (players - 1)). One player's view: the party's turrets and rolls
    are pooled (best 3 x players turrets out of everyone's rolls)."""

    def __init__(self, *a, players=2, rs_hexes=0, **kw):
        super().__init__(*a, **kw)
        self.players = players
        self.preset_luck = 1.0
        self.rs_total = sum(h["Value"] for h in self.gd.tree["RollSpeed"]["Hexes"][:rs_hexes])

    def luck(self, p):
        return self.preset_luck

    def coin_mult(self, p):
        return 1.0

    def wave_bonus(self, p):
        return 1.0

    def dmg_mult(self, p):
        return 1.0

    def mutation_mult(self, p):
        return 1.0

    def turret_cap(self, p, wave=1):
        L = self.gc["Placement"]["Limits"]
        return L["BaseTurrets"] + wave_slots(self.gc, wave)

    def roll_seconds(self, p, reveal_mult=1.0):
        lo = self.gd.tree["RollSpeed"].get("MinMultiplier", 0.3)
        return (self.gc["Reveal"]["BaseSeconds"] * max(lo, 1 - self.rs_total) * reveal_mult
                + self.gc["AutoRoll"]["GapSeconds"])

    def wave_check(self, p, world, wave, item_rolls, bosses=True):
        th = self.threat[world].wave(wave, self.players)
        luck = self.luck(p)
        lo = Loadout(luck=luck, rolls=item_rolls * self.players, turrets=self.turret_cap(p, wave) * self.players,
                     dmg_mult=self.dmg_mult(p), mutation_mult=1.0)
        horde, boss = self.defence[world].best(lo, th["avg_hp"], th["boss_hp"] or None, th["shield"], th["boss_shield"],
                                               th["crowd"], th["pile"])
        cut = self.cal["MechanicCut"].get(str(world), 1.0)
        horde, boss = horde * cut, boss * cut
        load = wave_load(th, horde, boss, self.cal, bosses=bosses)
        return load <= 1.0, load, th, horde, boss, luck


ROOT = os.path.dirname(os.path.dirname(HERE))
OUT_DIR = os.path.join(ROOT, "docs", "design-review", "balance")
TARGETS_JSON = os.path.join(HERE, "targets.json")  # report-only targets (FinalBossHits) are read from here
SUFFIX = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]


def num(x, digits=3):
    """1,234 / 12.3K / 4.5M ... as the game shows big numbers."""
    if x is None or (isinstance(x, float) and not math.isfinite(x)):
        return "never"
    if abs(x) < 1000:
        return f"{x:,.0f}" if abs(x) >= 10 or x == int(x) else f"{x:.2g}"
    e = min(int(math.log10(abs(x)) // 3), len(SUFFIX) - 1)
    v = x / 10 ** (3 * e)
    s = f"{v:.{digits}g}"
    return s + SUFFIX[e]


nice, nice_up = tune_lib.nice, tune_lib.nice_up

# Items added with the balance model (Expansion 4, 2026-12-16) for the gaps of the item ladder (section 6)
NEW_ITEMS = ["ThunderforgeRailgun", "StarbinderArbalest", "SeraphfallMortar", "CometTailPrism", "AuroraHaloLance",
             "SupernovaHowitzer", "StarstormCoil", "StormglassKeep", "DawnwardRampart", "CelestineBarricade",
             "BlackstarBarricade", "StarwheelHall"]


def mult(x):
    return f"x{x:.3g}" if x < 1000 else "x" + num(x)


def reb(n):
    """'1 rebirth', '2 rebirths'."""
    return f"{n} rebirth" + ("" if n == 1 else "s")


def where(P):
    """Progress points -> 'Snow 45'."""
    if P <= 0:
        return "start"
    k, w = (P - 1) // 100 + 1, (P - 1) % 100 + 1
    names = ["Grasslands", "Desert", "Snow", "Swamp", "Volcano", "Ocean", "Haunted", "Sky"]
    if w == 100:
        return f"{names[k - 1]} cleared"
    return f"{names[k - 1]} {w}"


def hits_text(frac):
    """A hit of `frac` x your health -> '2 (58% a hit)'."""
    return f"{math.ceil(1 / frac - 1e-9)} ({frac * 100:.0f}% a hit)"


def up2(x):
    """Round up to 2 significant figures."""
    e = math.floor(math.log10(x)) - 1
    return math.ceil(x / 10 ** e - 1e-9) * 10 ** e


def final_boss_mult(ratios, n):
    """The one DamageTakenMult that makes every world's last boss kill in exactly n hits: n - 1 < 1 / (mult x ratio) <= n
    for every ratio (the boss's hit / your health before the mult). Returns (mult, fits): the geometric middle of the
    range in 2 digits (more if 2 fall outside it), or (the smallest mult giving at least n hits everywhere, False)."""
    lo = 1 / (n * min(ratios))
    hi = 1 / ((n - 1) * max(ratios)) if n > 1 else 4 * lo
    if lo >= hi:
        return up2(lo), False
    mid = math.sqrt(lo * hi)
    for sig in (2, 3, 4):
        m = float(f"{mid:.{sig}g}")
        if lo <= m < hi:
            return m, True
    return mid, True


def Threat_scale_now(gd, k):
    """The world's numbers as the data in src/ has them, as a tuner scale dict."""
    W = gd.world(k)["Waves"]
    return {"HealthMult": W.get("HealthMult", 1), "HealthGrowth": W["HealthGrowthPerWave"],
            "BossHealthMult": W["BossHealthMult"], "FinalBossMult": W.get("FinalBossMult", 1),
            "LateFrom": W.get("LateGrowthFrom"), "LateGrowth": W.get("LateGrowthPerWave")}


class Report:
    def __init__(self):
        self.gd = GameData()
        self.now_path = sys.argv[1] if len(sys.argv) > 1 else None
        self.gd_now = GameData(self.now_path) if self.now_path else self.gd
        self.cal = load_calibration()
        tuned = load_json(out_json("tuned", self.gd))
        self.targets = tuned["targets"]
        self.final_hits = load_json(TARGETS_JSON).get("FinalBossHits")  # not a tuning target: no re-tune needed
        self.last_hours = max(x for x in self.targets["RebirthHours"] if x is not None)
        self.pinned = {int(k) for k in (self.targets.get("Pinned") or {})}
        self.keep = {int(k): v for k, v in (self.targets.get("Keep") or {}).items() if int(k) not in self.pinned}
        self.early = {int(k): v for k, v in (self.targets.get("Early") or {}).items()
                      if int(k) not in self.pinned and int(k) not in self.keep}
        self.knobs = tuned["knobs"]
        self.tuned_meta = tuned
        self.defence = {k: Defence(self.gd, k, self.cal) for k in range(1, 9)}
        self.defence_now = {k: Defence(self.gd_now, k, self.cal) for k in range(1, 9)} if self.now_path else self.defence
        self.md = []
        self.rs_fair, self.rs_new = self.rs_proposal()
        self.acts = [i for i in self.gd.items if i.act]  # the new turrets (GameConfig.NewTurrets)
        self.castle = bool((self.gd.gc.get("Castle") or {}).get("On"))  # the game with castles: a report of its own
        self.sections = 0

    # --- sims -----------------------------------------------------------------------------------------------------
    def scales(self):
        return {k: self.knobs["Worlds"][self.gd.world(k)["Id"]] for k in range(1, 9)}

    def sim_knobs(self, roll_speed=True):
        k = {"DicePrices": [self.knobs["DicePrices"][d["Id"]] for d in self.gd.dice],
             "DiceRebirths": [self.knobs["DiceRebirths"][d["Id"]] for d in self.gd.dice]}
        if roll_speed:
            k["RollSpeedCosts"] = self.rs_new
        return k

    def tuned(self, policy, roll_speed=True):
        return Sim(self.gd, self.cal, policy, scales=self.scales(), knobs=self.sim_knobs(roll_speed), defence=self.defence)

    def current(self, policy):
        return Sim(self.gd_now, self.cal, policy, defence=self.defence_now)

    def journey(self, make, max_h, rebirths=5, branch_factor=2.0, passes=None):
        s = make(Policy(max_hours=max_h, max_rebirths=rebirths, passes=passes or {}))
        s.run()
        line = [(0.0, 0)] + [(hours(x["t"]), x["P"]) for x in s.samples]
        times = [hours(e["t"]) for e in s.events if e["event"].startswith("rebirth")]
        branches = []
        if branch_factor:
            for r, (t0, prof) in enumerate(s.snapshots[:4]):
                span = max(1.0, ((times[r + 1] if r + 1 < len(times) else hours(t0) + 4) - hours(t0)) * branch_factor)
                b = make(Policy(rebirth=False, max_hours=999, max_rebirths=99, passes=passes or {}))
                b.run(p=copy.deepcopy(prof), t0=t0, until_hours=hours(t0) + span)
                branches.append({"cycle": r, "pts": [(hours(t0), prof.frontier)] + [(hours(x["t"]), x["P"]) for x in b.samples],
                                 "P": b.p.frontier, "die": self.gd.dice[b.p.die]["Id"], "luck": b.luck(b.p), "sim": b})
        return s, line, times, branches

    def first_run_ends(self):
        """The wave a new player's first Grasslands run ends on (the start die, Data.Dice.Start, and the starting Coins
        spent as sim.run spends them), three ways: as the model counts nights (by their share of the day), by day,
        and in a run where every wave falls at night. None where the run clears the world."""
        out = []
        for share in (None, 0.0, 1.0):
            s = self.tuned(Policy())
            if share is not None and 1 in s.daynight:
                hm, sm, _ = s.daynight[1]
                s.daynight[1] = (hm, sm, share)
            p = s.new_profile(coins=self.targets.get("StartCoins", 300))
            s.shop_permanent(p)
            last, _ = s.play_run(p, 1, 1, 0.0)
            out.append(last + 1 if last < 100 else None)
        return out

    def coming_soon(self):
        """World numbers the game shows as COMING SOON (Data.Lobby.ComingSoon): they can't be played yet."""
        path = os.path.join(HERE, "..", "..", "src", "ReplicatedStorage", "Shared", "Data", "Lobby.lua")
        try:
            m = re.search(r"ComingSoon\s*=\s*\{([^}]*)\}", open(path).read())
        except OSError:
            return []
        ids = set(re.findall(r"(\w+)\s*=\s*true", m.group(1))) if m else set()
        return [k for k in range(1, 9) if self.gd.world(k)["Id"] in ids]

    def open_end(self):
        """With COMING SOON worlds: (last open world, its name, hours of the reference player's rebirths that open
        worlds can give, hours of their first clear of the last open world after those rebirths)."""
        soon = self.coming_soon()
        if not soon:
            return None
        last = min(soon) - 1
        steps = self.gd.gc["Rebirth"]["Steps"]
        reachable = [i for i, st in enumerate(steps) if st.get("World", 0) <= last]
        n = len(reachable)
        t_last = self.t_new[n - 1] if n and n - 1 < len(self.t_new) else 0.0
        clear = next((hours(e["t"]) for e in self.s_new.events
                      if e["event"] == f"clear W{last}" and hours(e["t"]) >= t_last - 1e-9), None)
        return last, self.gd.world(last)["Name"], n, t_last, clear, [self.gd.world(k)["Name"] for k in soon]

    # --- writing --------------------------------------------------------------------------------------------------
    def h(self, level, s):
        if self.castle and level == 2:  # (the castle report leaves sections out: number what is there)
            self.sections += 1
            s = f"{self.sections}. " + re.sub(r"^\d+\. ", "", s)
        self.md.append("#" * level + " " + s + "\n")

    def p(self, s=""):
        self.md.append(s + "\n")

    def table(self, head, rows, align=None):
        align = align or ["---"] + ["--:"] * (len(head) - 1)
        self.md.append("| " + " | ".join(head) + " |")
        self.md.append("| " + " | ".join(align) + " |")
        for r in rows:
            self.md.append("| " + " | ".join(str(c) for c in r) + " |")
        self.md.append("")

    # --- 1. the journey -------------------------------------------------------------------------------------------
    def section_journey(self):
        T = self.targets
        steps = ["reach wave 50", "clear Grasslands", "clear Desert", "clear Swamp", "clear Sky Realm"]
        self.s_new, self.line_new, self.t_new, self.br_new = self.journey(self.tuned, self.last_hours * 2)
        self.s_old, self.line_old, self.t_old, _ = self.journey(self.current, 40, branch_factor=0)
        ev_old = {e["event"]: hours(e["t"]) for e in self.s_old.events}
        ev_new = {e["event"]: hours(e["t"]) for e in self.s_new.events}

        self.h(2, "1. The journey: rebirths and walls")
        self.p("The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade "
               "after each run and in the breaks between waves, sells half of what they roll, continues from checkpoints, and rebirths as soon as "
               "they can. They buy nothing with Robux.")
        rows = []
        for i, step in enumerate(steps):
            rows.append([f"Rebirth {i + 1}", step, f"{self.t_old[i]:.1f} h" if i < len(self.t_old) else "never",
                         f"{T['RebirthHours'][i]:.0f} h" if T["RebirthHours"][i] is not None else "-",
                         f"{self.t_new[i]:.1f} h" if i < len(self.t_new) else "never"])
        clear8_old = ev_old.get("clear W8")
        rows.append(["Whole game", "clear all 8 worlds", f"{clear8_old:.1f} h" if clear8_old else "never", "",
                     f"{ev_new['clear W8']:.1f} h" if "clear W8" in ev_new else "never"])
        self.table(["", "Needs", "Now", "Target", "Tuned"], rows, ["---", "---", "--:", "--:", "--:"])
        if 1 in self.pinned and None in T["RebirthHours"]:
            self.p("The first two rebirths have no target (-): Grasslands keeps its numbers (section 2), so they "
                   "come within the first hour. The climb that makes rebirths necessary starts in Desert.")
        elif (1 in self.keep or 1 in self.early) and None in T["RebirthHours"]:
            self.p("The first two rebirths have no target (-): they come when the reference player reaches wave 50 "
                   "and clears Grasslands, " + ("whose first 25 waves are set by how hard they are for a new player "
                   "and " if 1 in self.early else "") + "whose climb from wave 26 puts the wall of a player with no "
                   "rebirth at wave 90 (section 2).")
        end = self.open_end()
        if end:
            last, name, n, t_last, clear, soon = end
            self.p(f"**{', '.join(soon[:-1])} and {soon[-1]} are COMING SOON in the game today** "
                   f"(`Data.Lobby.ComingSoon`). Until they open, {name} is the end: the reference player has "
                   f"{n} rebirths at {t_last:.1f} h" + (f" and clears {name} at {clear:.1f} h" if clear else "")
                   + ", and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, "
                   "ready for when they open.")

        self.p("**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to "
               "twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end "
               "up stuck:")
        rows = []
        for b in self.br_new:
            r = b["cycle"]
            target = T["Walls"][r] if r < len(T["Walls"]) else None
            rows.append([reb(r), f"{b['pts'][-1][0] - b['pts'][0][0]:.1f} h", where(target) if target else "",
                         where(b["P"]), b["die"], num(b["luck"])])
        self.table(["Player", "Played on for", "Target wall", "Stuck at", "Best die by then", "Luck"], rows,
                   ["---", "--:", "---", "---", "---", "--:"])
        if None in T["Walls"]:
            self.p("A wall with no target is measured, not aimed at. With 0 rebirths you rebirth at wave 50 long "
                   "before you would reach it.")
        self.chart_journey()
        self.p(f"![Progress over time]({self.svg()})")
        self.p()
        self.first_half_hour()
        self.free_rebirths()

    def first_half_hour(self):
        """A new player's first run with real dice (first_run.py), before and after, and the model's first 30 minutes."""
        coins = self.targets.get("StartCoins", 300)
        self.h(3, "A new player's first half hour")
        s = self.tuned(Policy())
        p = s.new_profile(coins=coins)
        s.shop_permanent(p)
        names = {b["Id"]: b["Name"] for b in self.gd.tree.values()}
        dice_by = {d["Id"]: d for d in self.gd.dice}
        first = " and ".join(f"{names[k]} {'I' * v}" for k, v in p.tree.items() if v)
        self.p(f"A new profile has the {self.gd.dice[p.die]['Name']} die (x{self.gd.dice[p.die]['Luck']:g} Luck) and {coins:g} Coins. "
               f"The model's player spends them on {first}. Every roll below is really rolled ({2 * 750:,} first runs each, with "
               "random mutations, traits and nights; `first_run.py`), for two players: one buys in the breaks of the run, the "
               "other only after it.")
        rows, self.first = [], {}
        cases = ((("Before", self.current(Policy())),) if self.now_path else ()) + (("Now", s),)
        label = {}
        if self.castle:
            label = {"Before": "Without castles", "Now": "Builds as the model does", "Half": "Half as good a castle", "None": "Never builds"}
            cases += (("Half", self.with_castle(0.5)(Policy())), ("None", self.with_castle(0)(Policy())))
        for when, sim in cases:
            fr, res = first_run.play(sim, coins, 1500, players=("shops", "waits"))
            for who, text in (("shops", "buys in the breaks"), ("waits", "buys after the run")):
                logs = res[who]
                free, ever, _ = first_run.commons(fr, logs)
                c, med = first_run.ends(logs)
                n = len(logs)
                self.first[(when, who)] = {"free": free, "ever": ever, "ten": c[10] / n, "median": med, "fr": fr, "logs": logs,
                                           "mean": sum(w * k for w, k in c.items()) / n}
                rows.append([f"{label.get(when, when)}: {text}", f"{free:.1f}", f"{ever:.1f}", f"{first_run.common_share(logs, 0, 5):.0%}",
                             f"{first_run.common_share(logs, 6, 20):.0%}", f"{c[10] / n:.0%}", f"wave {med}",
                             f"{self.first[(when, who)]['mean']:.0f}"])
        self.table([f"First run ({len(fr.commons)} Common turrets)", "Commons seen in the 20 free rolls", "in the whole run",
                    "Commons among the turrets rolled, waves 1-5", "waves 6-20", "Lost at the wave-10 boss", "Half are out by",
                    "Lost at, on average"], rows)
        fr, logs = self.first[("Now", "shops")]["fr"], self.first[("Now", "shops")]["logs"]
        each = first_run.commons(fr, logs)[2]
        item = {i.id: i for i in self.gd.items}
        self.p("In the 20 free rolls a player sees " + ", ".join(f"{item[k].name} (1 in {item[k].chance:g}) {u:.0%}" for k, (u, _) in each.items())
               + " of the time.")
        got = first_run.boughts(logs)
        dice = [(k[1], v) for k, v in got.items() if k[0] == "die" and v[0] >= 0.1]
        luck1 = got.get(("tree", "Luck", 1))
        self.p("The player who buys in the breaks gets " + ", ".join(
            [f"Luck I after wave {luck1[1]} ({luck1[2]:.0f} min, {luck1[0]:.0%} of players get that far)"] * bool(luck1)
            + [f"the {dice_by[k]['Name']} die after wave {v[1]} ({v[2]:.0f} min, {v[0]:.0%})" for k, v in sorted(dice, key=lambda x: x[1][1])]) + ".")
        s = self.tuned(Policy(max_hours=0.5)).run()
        rows, t0 = [], 0.0
        for x in s.samples:
            buys = [dice_by[w]["Name"] + " die" if kind == "die" else f"{names[w]} {lvl}"
                    for t, kind, w, _, _, lvl in s.purchases if t0 <= t < x["t"] and (kind == "die" or w == "Luck")]
            rows.append([f"{t0 / 60:.0f} to {x['t'] / 60:.0f} min", f"{self.gd.world(x['world'])['Name']}, to wave {x['wave'] + 1 if x['wave'] < 100 else 100}",
                         ", ".join(buys) or "-", f"x{num(x['luck'])}"])
            t0 = x["t"]
        self.p("The model's average player, run by run (dice and Luck upgrades only):")
        self.table(["When", "Run", "Buys on the way", "Luck after it"], rows, ["---", "---", "---", "--:"])

    def free_rebirths(self):
        """The daily streak's Day-7 free rebirth (+1 rebirth, nothing reset: ProgressionService:FreeRebirth): how much
        sooner the reference player clears Sky Realm when they get one every 7 days of play."""
        rows = []
        for per_day in (1, 2, 4):
            s = self.tuned(Policy(max_hours=60, max_rebirths=99))
            p, frees, end, step = None, 0, None, 7.0 * per_day
            while end is None and (p is None or hours(s.t) < 59):
                s.run(p=p, t0=s.t if p else 0.0, until_hours=min(60.0, (frees + 1) * step))
                p = s.p
                end = next((hours(e["t"]) for e in s.events if e["event"] == "clear W8"), None)
                if end is None and hours(s.t) >= (frees + 1) * step - 1e-9:
                    p.rebirths += 1  # ProgressionService:FreeRebirth: +1 rebirth and its Rebirth Stat point
                    s.rebirth_point(p)
                    frees += 1
                elif end is None:
                    break
            rows.append([f"{per_day} h a day", frees, f"{end:.1f} h" if end else "later"])
        base = next((hours(e["t"]) for e in self.s_new.events if e["event"] == "clear W8"), None)
        self.p("**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens "
               "the next dice group and the next rebirth needs the next step). A player who plays a little every day "
               "gets more of them before the end, so it works as a catch-up for light players"
               + (f" (playing without it: Sky Realm at {base:.1f} h)" if base else "") + ":")
        self.table(["Plays", "Free rebirths on the way", "Sky Realm cleared after (hours played)"], rows,
                   ["---", "--:", "--:"])

    def chart_journey(self):
        c = Chart(height=500)
        T = self.targets
        xmax = self.last_hours * 1.25
        c.domain(0, xmax, 0, 800)
        c.title("Progress over time: with rebirths, and when you skip one",
                "Reference player, solo, no Robux. Each band is a world. A flat line is a wall, or the climb "
                "back after a rebirth.")
        c.legend([("Proposed, rebirthing", SERIES[0], "line"), ("Proposed, skipping the next rebirth", SERIES[1], "line"),
                  ("The game now", SERIES[2], "line")])
        names = ["Grasslands", "Desert", "Snow", "Swamp", "Volcano", "Ocean Islands", "Haunted Forest", "Sky Realm"]
        for k in range(9):
            c.hline(c.py(k * 100))
        for k, n in enumerate(names):
            c.text(c.l - 10, c.py(k * 100 + 50) + 4, n, size=11.5, anchor="end")
        c.x_axis([x for x in range(0, int(xmax) + 1, 5)], fmt=lambda v: f"{v} h", label="Hours played")
        c.line([(x, y) for x, y in self.line_old if x <= xmax], SERIES[2], step=True)
        for b in self.br_new:
            c.line([(x, y) for x, y in b["pts"] if x <= xmax], SERIES[1], step=True)
        c.line([(x, y) for x, y in self.line_new if x <= xmax], SERIES[0], step=True)
        # rebirths that come close together (the first two, from the pinned Grasslands) share one label, set beside
        # the last of them where the chart is empty
        pts = [(i + 1, t, prof.frontier) for i, (t, (_, prof)) in enumerate(zip(self.t_new, self.s_new.snapshots))
               if t <= xmax]
        groups = []
        for n, t, P in pts:
            if groups and t - groups[-1][-1][1] < xmax * 0.04:
                groups[-1].append((n, t, P))
            else:
                groups.append([(n, t, P)])
        for g in groups:
            for n, t, P in g:
                c.dot(t, P, SERIES[0])
            n, t, P = g[-1]
            if len(g) == 1:
                c.text(c.px(t), c.py(P) - 12, f"Rebirth {n}", size=11.5, anchor="middle", avoid=True, bg=True)
            else:
                c.text(c.px(t) + 10, c.py(P) + 18, f"Rebirths {g[0][0]}–{n}", size=11.5, anchor="start", avoid=True,
                       bg=True)
        for b in self.br_new:
            x, y = b["pts"][-1]
            if x <= xmax:
                c.text(c.px(x) + 6, c.py(y) + 4, f"stuck: {where(b['P'])}", size=11, avoid=True, bg=True)
            else:  # the branch plays on past the chart's end: label its flat line just above, at the right edge
                x, y = [pt for pt in b["pts"] if pt[0] <= xmax][-1]
                c.text(c.px(x), c.py(y) - 8, f"stuck: {where(b['P'])}", size=11, anchor="end", avoid=True, bg=True)
        clear = next((hours(e["t"]) for e in self.s_old.events if e["event"] == "clear W8"), None)
        if clear and clear <= xmax:
            c.text(c.px(clear) + 6, c.py(800) + 14, f"the game now: all 8 worlds in {clear:.1f} h", size=11, avoid=True, bg=True)
        c.save(os.path.join(OUT_DIR, self.svg()))

    def svg(self):
        return "progress-castle.svg" if self.castle else "progress.svg"

    # --- 2. monsters ------------------------------------------------------------------------------------------------
    def section_monsters(self):
        self.h(2, "2. Monster strength per world")
        S_new = self.scales()
        if 1 in self.pinned:
            g2 = (S_new[2]["HealthGrowth"] - 1) * 100
            gs = sorted((S_new[k]["HealthGrowth"] - 1) * 100 for k in range(3, 9))
            rest = f"about {gs[0]:.0f}%" if gs[-1] - gs[0] < 0.5 else f"{gs[0]:.0f}% to {gs[-1]:.0f}%"
            self.p("Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the "
                   "existing multipliers stay). **Grasslands keeps its numbers** (pinned in `targets.json`): it is the "
                   "easy first world, where every Legendary or rarer turret clears any round fast (your ask of "
                   "2026-12-15, the table after this one). **Desert climbs "
                   f"{g2:.0f}% a wave**: it starts like Grasslands' wave {100 - self.targets.get('StepBack', 10)} and "
                   "its 100 waves cover the whole way from a player who just cleared Grasslands to a player with 2 "
                   f"rebirths. The other worlds climb {rest} a wave, so each run starts easy and your Luck decides how "
                   "far you get. A new world starts like the last world's wave *step back* (easier than the last "
                   "world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a "
                   "world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it.")
        elif 1 in self.early:
            v = self.early[1]
            up = int(v["UpTo"])
            loads = sorted((int(w), float(x)) for w, x in v["Load"].items())
            (w1, l1), (w2, l2) = loads[0], loads[-1]
            boss = sorted((int(w), float(x)) for w, x in (v.get("BossLoad") or {}).items())[:1]
            g1 = (S_new[1]["HealthGrowth"] - 1) * 100
            gl = (S_new[1]["LateGrowth"] - 1) * 100
            gs = sorted((S_new[k]["HealthGrowth"] - 1) * 100 for k in range(2, 9))
            rest = f"about {gs[0]:.0f}%" if gs[-1] - gs[0] < 0.5 else f"{gs[0]:.0f}% to {gs[-1]:.0f}%"
            wall = self.targets["Walls"][0]
            boss_txt = f" and {boss[0][1]:.0%} on the wave-{boss[0][0]} boss" if boss else ""
            self.p("Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the "
                   f"existing multipliers stay). **Grasslands' first {up} waves are set by how hard they are for a new "
                   "player** (`Early` in `targets.json`; fitted again to the Wooden start, 2027-01-01): a fresh "
                   f"profile (the Wooden die, 3 turrets, buying in the breaks) uses about {l1:.0%} of its turrets' damage "
                   f"on wave {w1}, {l2:.0%} on wave {w2}{boss_txt}. These shares look lower than the 30%, 60% and 65% "
                   "of the Iron start because this player buys in the breaks; the real dice in section 1 show that the "
                   "first run ends about where it did. That gives Grasslands health "
                   f"x{S_new[1]['HealthMult']:.3g} and {g1:.1f}% more a wave. **From wave {up + 1} its monsters grow "
                   f"{gl:.1f}% a wave** (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth "
                   f"gets stuck around wave {wall} and needs the first rebirth (wave 50) to clear it. One Divine or "
                   "rarer turret alone still clears every Grasslands wave (the table after this one). Every 25 waves "
                   "cleared in a run add a turret slot (your ask of 2026-12-18; `Placement.Limits.WaveStep`), so "
                   "waves 26, 51 and 76 on are fought with 1, 2 and 3 more turrets, and the model counts them. The "
                   f"other worlds climb {rest} a wave, so each run starts easy and your Luck decides how far you get. "
                   "A new world starts like the last world's wave *step back* (easier than the last world's end, so a "
                   "world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the "
                   "toughest. Boss health is set so a boss takes about as much Luck as the waves around it "
                   "(Grasslands' bosses are sized by its first boss; its last boss is fitted).")
        elif 1 in self.keep:
            up = int(self.keep[1]["UpTo"])
            gl = (S_new[1]["LateGrowth"] - 1) * 100
            gs = sorted((S_new[k]["HealthGrowth"] - 1) * 100 for k in range(2, 9))
            rest = f"about {gs[0]:.0f}%" if gs[-1] - gs[0] < 0.5 else f"{gs[0]:.0f}% to {gs[-1]:.0f}%"
            wall = self.targets["Walls"][0]
            self.p("Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the "
                   f"existing multipliers stay). **Grasslands keeps its numbers up to wave {up}** (`Keep` in "
                   "`targets.json`): the Studio bot runs of 2026-12-17 ended a new player's first run at waves 22 to "
                   f"31, so that stays as it is. **From wave {up + 1} its monsters grow {gl:.1f}% a wave** "
                   f"(`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth gets stuck around "
                   f"wave {wall} and needs the first rebirth (wave 50) to clear it (your 'yes' of 2026-12-18 to "
                   "dropping the rule that every Legendary or rarer turret clears any Grasslands round fast). One "
                   "Divine or rarer turret alone still clears every Grasslands wave (the table after this one). The "
                   f"other worlds climb {rest} a wave, so each run starts easy and your Luck decides how far you get. "
                   "A new world starts like the last world's wave *step back* (easier than the last world's end, so a "
                   "world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the "
                   "toughest. Boss health is set so a boss takes about as much Luck as the waves around it "
                   "(Grasslands' bosses keep their size next to the waves; its last boss is fitted).")
        else:
            g1 = (S_new[1]["HealthGrowth"] - 1) * 100
            gs = sorted((S_new[k]["HealthGrowth"] - 1) * 100 for k in range(2, 9))
            rest = f"about {gs[0]:.0f}%" if gs[-1] - gs[0] < 0.5 else f"{gs[0]:.0f}% to {gs[-1]:.0f}%"
            self.p("Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the "
                   f"existing multipliers stay). Grasslands climbs {g1:.0f}% a wave: it is the first world, so its 100 "
                   "waves cover the whole way from a new player's first run to a player with one rebirth. The other "
                   f"worlds climb {rest} a wave, so each run starts easy and your Luck decides how far you get. A new "
                   "world starts like the last world's wave *step back* (it is easier than the last world's end, so a "
                   "world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the "
                   "toughest. Boss health is set so a boss takes about as much Luck as the waves around it.")
        S_old = {k: {} for k in range(1, 9)}
        rows, self.last_boss = [], {}
        for k in range(1, 9):
            w = self.gd.world(k)
            W = self.gd_now.world(k)["Waves"]
            n = S_new[k]
            from model import Threat
            th_old, th_new = Threat(self.gd_now, k, S_old[k]), Threat(self.gd, k, n)
            self.last_boss[k] = th_new.wave(100)["boss_hp"] / th_old.wave(100)["boss_hp"]
            sb = self.step_back(th_new, Threat(self.gd, k - 1, S_new[k - 1])) if k > 1 else ""
            late = (f", from wave {n['LateFrom'] + 1}: {n['LateGrowth']:.3f}" if n.get("LateFrom") and n.get("LateGrowth")
                    else "")
            rows.append([w["Name"], f"{W['HealthGrowthPerWave']:.3f} -> {n['HealthGrowth']:.3f}{late}", mult(n["HealthMult"]),
                         num(th_old.wave(1)["avg_hp"]) + " -> " + num(th_new.wave(1)["avg_hp"]),
                         num(th_old.wave(99)["avg_hp"]) + " -> " + num(th_new.wave(99)["avg_hp"]),
                         num(th_old.wave(100)["boss_hp"]) + " -> " + num(th_new.wave(100)["boss_hp"]),
                         f"{sb} waves" if sb != "" else ""])
        self.table(["World", "Growth a wave", "HealthMult", "Monster wave 1", "Monster wave 99", "Last boss", "Step back"], rows,
                   ["---", "--:", "--:", "--:", "--:", "--:", "--:"])
        if self.targets.get("SoloClear"):
            self.solo_table(S_new)
        else:
            self.strong_turrets(S_new[1])
        if self.acts:
            self.act_table()
        self.section_variety()

    def act_table(self):
        """What the new turrets do of their DPS, by tier (measured/act_share.json)."""
        self.h(3, "The new turrets")
        self.p("A new turret's DPS is all the damage it does a second, over everything it hits (`Data.TurretActRules`), while an "
               "old one's was for one monster. `Dps.Crowd` in it was fitted so the best new turrets of a bag do as much to a "
               "horde as the best old ones did (`act_fit.py`), so monsters, walls, barracks and spiked rings keep their place "
               "next to them. How much of its DPS each turret gets done was measured with the game's own code (`act_share.luau`): "
               "less on monsters it kills at a touch, about all of it on tough ones. *Health* is a monster's health in seconds of "
               "the turret's DPS; 130 monsters stand at the base here, about a wave 25 to 30 that is only just held.")
        H = [0.07, 0.25, 1, 4]
        rows = []
        for tier in tune_lib.TIERS:
            its = [i for i in self.acts if i.rarity == tier]
            if not its:
                continue
            mid = lambda f: statistics.median(f(i) for i in its)
            rows.append([tier, len(its), f"{num(min(i.dps for i in its))} to {num(max(i.dps for i in its))}"]
                        + [f"{mid(lambda i: act_share(i, h, 130) * i.unit / i.dps):.2f}" for h in H]
                        + [f"{mid(lambda i: i.boss_share * i.unit / i.dps):.2f}"])
        self.table(["Tier", "Turrets", "DPS"] + [f"Health {h:g}" for h in H] + ["Lone boss"], rows)
        planned = [i.name for i in self.acts if i.planned]
        if planned:
            self.p(f"Not built yet, counted by their odds and the middle of their tier: {', '.join(planned)}.")

    def section_variety(self):
        """Monster variety (user, 2026-12-18: "also i need more monster variance" and "please balance accordingly"):
        what each act brings, what its powers add, and that twist waves keep a normal wave's health."""
        from model import Threat
        self.h(3, "Monster variety: acts, powers, twists and bosses")
        self.p("Each world's monsters change through the run: four acts (waves 1-25, 26-50, 51-75, 76-100) with their "
               "own cast, a different boss every boss wave (two at once on some), a twist on waves 15, 25, ..., 95, and "
               "elites from wave 21. From wave 26 a regular monster's health is scaled so a change of cast doesn't make "
               "the difficulty jump (`Waves.MixFrom`, `WaveMath.MixScale`): the world's curve above sets the climb. "
               "*Powers add* is how much more damage the act's waves take to kill than their plain health, from the "
               "monster powers the model counts (`monsters.py`, MODEL.md section 3): copies of splitters, heals, "
               "shields, burrowing and elites. *Front shields* is the share of the health behind a front shield (single "
               "shots do 45% less to it). *Hits harder* lists the powers that hit structures and players harder, which "
               "the model doesn't count yet.")
        rows = []
        acts = ((1, 25), (26, 50), (51, 75), (76, 99))
        for k in range(1, 6):
            if k in self.coming_soon():
                continue
            th = Threat(self.gd, k)
            name = self.gd.world(k)["Name"]
            for lo, hi in acts:
                waves = [w for w in range(lo, hi + 1) if th.shape(w).twist is None and w % 10]
                shapes = [th.shape(w) for w in waves]
                cast = []
                for sh in shapes:
                    for e, _ in sh.mix:
                        if e["Name"] not in cast:
                            cast.append(e["Name"])
                pm = sum(sh.power_mult for sh in shapes) / len(shapes)
                shield = sum(sh.shield for sh in shapes) / len(shapes)
                press = {}
                for sh in shapes:
                    for pw, v in sh.pressure.items():
                        press[pw] = press.get(pw, 0) + v / len(shapes)
                hard = ", ".join(f"{pw} {v * 100:.0f}%" for pw, v in sorted(press.items(), key=lambda x: -x[1]))
                rows.append([name if lo == 1 else "", f"{lo}-{hi + 1 if hi == 99 else hi}", f"{len(cast)}: " + ", ".join(cast),
                             f"+{(pm - 1) * 100:.0f}%", f"{shield * 100:.0f}%", hard or "-"])
        self.table(["World", "Waves", "Monsters", "Powers add", "Front shields", "Hits harder (share of monsters)"], rows,
                   ["---", "---", "---", "--:", "--:", "---"])
        # twists: kill effort against the same wave without its twist
        rows = []
        for k in range(1, 6):
            if k in self.coming_soon():
                continue
            th = Threat(self.gd, k)
            w = self.gd.world(k)
            cells = []
            for wave in range(15, 100, 10):  # (Data.WaveTwists From)
                sh = th.shape(wave)
                if not sh.twist:
                    cells.append(f"{wave}: -")
                    continue
                n = th.mr.shape(w, wave, plain=True)
                normal = n.health * n.mix_scale * n.power_mult
                tw = sh.health * sh.mix_scale * sh.power_mult * sh.count_mult * sh.twist_health
                cells.append(f"{wave} {sh.twist['Name'].title()} x{sh.count_mult:.1f}: {tw / normal:.2f}")
            rows.append([w["Name"], " · ".join(cells)])
        self.p("**Twist waves** bring a normal wave's monster health in a different shape: the count changes (x, "
               "0.3 to 3 times as many) and what that limit cuts off goes into each monster's health "
               "(`WaveMath.TwistCountMult`, `TwistHealthMult`). The number after each twist is the damage it takes to "
               "kill the twist wave over the same wave without its twist, powers counted (1.00 = the same). Under 1 "
               "is a short breather: a twist that leaves the healers and warders out.")
        self.table(["World", "Twist waves: count, kill effort vs a normal wave"], rows, ["---", "---"])
        rows = []
        for k in range(1, 6):
            if k in self.coming_soon():
                continue
            th = Threat(self.gd, k)
            cells = []
            for wave in range(10, 101, 10):
                names = " + ".join(e["Name"] for e, _ in th.bosses(wave))
                cells.append(f"{wave} {names}")
            rows.append([self.gd.world(k)["Name"], " · ".join(cells)])
        self.p("**Bosses**, one per boss wave (two at 60% health each where a pair is listed):")
        self.table(["World", "Boss waves"], rows, ["---", "---"])

    def solo_table(self, S_new):
        """One turret alone (targets SoloClear; user, 2026-12-18: "the divine to infinite turrets should be able to
        solo clear"): the weakest turret of each tier, its hardest wave and load, now and tuned."""
        import tune_lib
        from sim import Sim
        sc = self.targets["SoloClear"]
        k = int(sc.get("World", 1))
        night = tune_lib.night_mult(self.gd, k) if sc.get("Night", True) else 1.0
        sim = Sim(self.gd, self.cal, defence=self.defence)
        sim_now = Sim(self.gd_now, self.cal, defence=self.defence_now)
        now_scale = {x: v for x, v in Threat_scale_now(self.gd_now, k).items()}
        rows = []
        for tier in tune_lib.TIERS[tune_lib.TIERS.index("Legendary"):]:
            its = [i for i in tune_lib.solo_turrets(self.gd, k, tier) if i.rarity == tier]
            if not its:
                continue
            were = [i for i in tune_lib.solo_turrets(self.gd_now, k, tier) if i.rarity == tier]
            old = tune_lib.solo_worst(sim_now, k, were, now_scale, night=night)
            new = tune_lib.solo_worst(sim, k, its, S_new[k], night=night)
            ok = "yes" if new[0] <= 1 else "no"
            rows.append([tier, len(its), new[2].name, f"wave {old[1]}: {old[0]:.2f}", f"wave {new[1]}: {new[0]:.2f}", ok])
        lo = sc.get("FromTier", "Divine")
        self.p(f"**One turret alone on {self.gd.world(k)['Name']}** (your ask of 2026-12-18: \"the divine to infinite "
               "turrets should be able to solo clear\"). The weakest turret of each tier, alone, with no mutation, no "
               "DPS trait, no upgrade and no rebirth, against every wave, the bosses and the last boss included, at "
               f"night (monsters {night:g}x tougher). *Load* is how much of the turret's damage its hardest wave "
               "needs, as the model judges a wave: 1 = it just holds, above 1 the wave gets through. The tuner keeps "
               f"{lo} and rarer at {float(sc.get('MaxLoad', 1)):g} or less, a margin for what the model can't see.")
        self.table(["Tier", "Turrets", "Weakest", "Now: hardest wave, load", "Tuned: hardest wave, load", "Clears alone"],
                   rows, ["---", "--:", "---", "--:", "--:", "---"])

    def strong_turrets(self, scale_new):
        """One Legendary-or-rarer turret alone on Grasslands: seconds of pure damage to kill wave 99's monsters and
        the last boss, slowest turret of each tier (user ask 2026-12-15)."""
        from model import Threat
        tiers = ["Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite"]
        th_old, th_new = Threat(self.gd, 1, {}), Threat(self.gd, 1, scale_new)

        S = self.defence[1].shield_mult

        def secs(th, it):
            w99, w100 = th.wave(99), th.wave(100)
            out = turret_output(it, 1.0, w99["avg_hp"], self.cal, w99["crowd"], w99["shield"], w100["boss_shield"], S,
                                pile=w99["pile"])
            return w99["hp_total"] / out[1], w100["boss_hp"] / out[2]

        def t(x):
            return f"{x:.0f} s" if x < 120 else (f"{x / 60:.0f} min" if x < 7200 else f"{x / 3600:.1f} h")

        rows = []
        for tier in tiers:
            its = [i for i in self.gd.items if i.category == "Turret" and i.rarity == tier and i.world in (None, 1)]
            if not its:
                continue
            o = [secs(th_old, i) for i in its]
            n = [secs(th_new, i) for i in its]
            rows.append([tier, len(its), t(max(x[0] for x in o)) + " -> " + t(max(x[0] for x in n)),
                         t(max(x[1] for x in o)) + " -> " + t(max(x[1] for x in n))])
        self.p("**Strong turrets on Grasslands.** One turret alone, the slowest of each tier: seconds of damage to "
               "kill all of wave 99's monsters, and the last boss (wave 100). The wave also takes as long as its "
               "monsters need to walk in, so the real clear time is at least that.")
        self.table(["Tier", "Turrets", "Wave 99, slowest turret", "Last boss, slowest turret"], rows,
                   ["---", "--:", "--:", "--:"])

    @staticmethod
    def step_back(th, th_prev):
        def need(t, w):
            return wave_needs(t.wave(w), {"Slack": 20, "BossSeconds": 25, "Castle": {"Use": 1}}, bosses=False)[0]
        start = need(th, 1)
        for w in range(100, 0, -1):
            if need(th_prev, w) <= start:
                return 100 - w
        return 100

    # --- 3. dice ----------------------------------------------------------------------------------------------------
    def section_dice(self):
        self.h(2, "3. Dice: each rebirth unlocks the next group")
        self.p("A die now needs a number of rebirths before you can buy it. That is the ceiling that makes a rebirth "
               "necessary: without one, your Luck stops growing and the monsters keep getting stronger. Prices "
               "climb inside a group so each rebirth comes at its target hour.")
        rows = []
        now = {d["Id"]: d["Price"] for d in self.gd_now.dice}
        for d in self.gd.dice:
            rows.append([d["Name"] if "Name" in d else d["Id"], num(d["Luck"]), self.knobs["DiceRebirths"][d["Id"]],
                         num(now.get(d["Id"], d["Price"])), num(self.knobs["DicePrices"][d["Id"]])])
        self.table(["Die", "Luck", "Rebirths needed", "Price now", "Price tuned"], rows)
        self.post_game()

    def post_game(self):
        """The dice no rebirth target covers (bought after the last rebirth): when the reference player buys them."""
        n = len(self.targets["RebirthHours"])
        post = [d["Id"] for d in self.gd.dice if self.knobs["DiceRebirths"][d["Id"]] >= n]
        if not post:
            return
        s = self.tuned(Policy(max_hours=self.last_hours * 2, max_rebirths=n))
        s.run()
        if s.p.rebirths < n:
            return
        t0 = s.t
        more = self.tuned(Policy(rebirth=False, max_hours=hours(t0) + 24))
        more.run(p=s.p, t0=t0)
        when = {what: hours(t - t0) for t, kind, what, *_ in more.purchases if kind == "die" and what in post}
        clear = next((hours(e["t"] - t0) for e in more.events if e["event"] == "clear W8"), None)
        names = {d["Id"]: d.get("Name", d["Id"]) for d in self.gd.dice}
        parts = []
        for j, i in enumerate(post):
            if i in when:
                parts.append(f"buys {names[i]} {when[i]:.1f} h after it")
            elif any(x in when for x in post[j + 1:]):
                parts.append(f"skips {names[i]} (it can afford the next die by then)")
            else:
                parts.append(f"doesn't reach {names[i]} within 24 h")
        self.p(f"**After the {n}th rebirth** (the post-game) the dice of the last group are priced by carrying on the "
               "price growth of the groups before. The reference player climbs back to a Sky Realm clear "
               + (f"{clear:.1f} h after that rebirth" if clear else "(not within 24 h)") + ", "
               + ", ".join(parts) + ".")

    # --- 4. upgrades ------------------------------------------------------------------------------------------------
    def defence_factor(self, branch, n):
        return tune_lib.defence_factor(self.gd, branch, n)

    def section_upgrades(self):
        self.h(2, "4. Upgrades: what a Coin buys")
        self.p("Defence = the damage a second of your best turrets. Your best turret's DPS grows about as the square "
               "root of (Luck x rolls) (the item data: DPS ~ rarity^0.5), so +20% Luck or +20% roll speed is worth "
               "about +9.5% defence, while +10% turret damage is +10%. *Coins per +10%* is the price of 10% more "
               "defence at that hex: lower is better value.")
        rows = []
        for branch in ("Luck", "TurretDamage", "RollSpeed"):
            b = self.gd.tree[branch]
            for n, hx in enumerate(b["Hexes"], start=1):
                f = self.defence_factor(branch, n)
                per = hx["Cost"] * math.log(1.1) / math.log(f) if f and f > 1 else None
                rows.append([b.get("Name", branch), n, f"+{hx['Value'] * 100:.0f}%", num(hx["Cost"]), f"x{f:.3f}", num(per)])
        self.table(["Branch", "Hex", "Gives", "Cost", "Defence", "Coins per +10%"], rows,
                   ["---", "--:", "--:", "--:", "--:", "--:"])
        self.upgrade_proposal()

    def rs_proposal(self):
        return tune_lib.roll_speed_proposal(self.gd)

    def upgrade_proposal(self):
        rs = self.gd.tree["RollSpeed"]["Hexes"]
        # when the reference player buys each Roll Speed hex, in minutes after the start of the cycle (median of cycles)
        old = self.tuned(Policy(max_hours=self.last_hours * 1.1, max_rebirths=5), roll_speed=False)
        old.run()

        def delays(sim):
            starts = [0.0] + [hours(e["t"]) for e in sim.events if e["event"].startswith("rebirth")]
            out = {}
            for t, kind, what, cost, r, lvl in sim.purchases:
                if kind == "tree" and what == "RollSpeed" and r < len(starts):
                    out.setdefault(lvl, []).append((hours(t) - starts[r]) * 60)
            return {n: sorted(v)[len(v) // 2] for n, v in out.items()}
        d_old, d_new = delays(old), delays(self.s_new)
        rows = []
        for n, hx in enumerate(rs, start=1):
            rows.append([n, f"+{hx['Value'] * 100:.0f}%", num(hx["Cost"]), num(self.rs_fair[n - 1]), num(self.rs_new[n - 1]),
                         f"{d_old[n]:.0f} min" if n in d_old else "never", f"{d_new[n]:.0f} min" if n in d_new else "never"])
        self.p("**Roll Speed is the worst buy in the tree.** A hex gives less defence than the Luck hex in the same place "
               "and costs more. *Fair* is the price at which it buys as much defence per Coin as that Luck hex; the "
               "proposal is 1.5x fair (faster rolls also feel better), rounded. The last two columns are when the "
               "reference player buys the hex, in minutes after a rebirth (the median over their cycles).")
        self.table(["Roll Speed hex", "Gives", "Cost now", "Fair", "Proposed", "Bought after (now)", "Bought after (proposed)"],
                   rows, ["--:", "--:", "--:", "--:", "--:", "--:", "--:"])
        self.p("Every upgrade hex is cheap next to the dice, so the whole tree is bought again within a few hours of "
               "each rebirth either way. The new prices move Roll Speed up in that climb, next to the Luck hexes, "
               "instead of last.")

    # --- 5. damage ----------------------------------------------------------------------------------------------------
    def section_damage(self):
        gc = self.gd.gc
        C, H = gc["Combat"], gc["Horde"]
        self.h(2, "5. How much damage monsters do")
        self.p("**To you.** A hit on a player = the monster's Damage x DamageGrowthPerWave^(wave - 1) x EnemyDamageMult "
               f"({gc['EnemyDamageMult']}) x horde {H['DamageMult']} x DamageTakenMult ({C['DamageTakenMult']}). Your health "
               f"= {C['PlayerMaxHealth']} x {C['PlayerHealthGrowthPerWave']}^(wave - 1) x the world's PlayerHealthMult. At most "
               f"{H['MaxAttackersPerPlayer']} monsters can hit you in {H['AttackerWindow']} s. Seconds to die = standing in "
               "the middle of the horde, no upgrades, no regeneration.")
        rows, ratios = [], []  # ratios: the last boss's hit / your health, before DamageTakenMult
        from model import Threat
        for k in range(1, 9):
            w = self.gd.world(k)
            W = w["Waves"]
            th = Threat(self.gd, k)
            cells = [w["Name"]]
            for wave in (1, 50, 99):
                ros = th.roster(wave)
                hit = sum(e["Damage"] * f for e, f in ros) * W["DamageGrowthPerWave"] ** (wave - 1) * gc["EnemyDamageMult"] * H["DamageMult"] * C["DamageTakenMult"]
                hp = C["PlayerMaxHealth"] * C["PlayerHealthGrowthPerWave"] ** (wave - 1) * w.get("PlayerHealthMult", 1)
                rate = H["MaxAttackersPerPlayer"] / H["AttackerWindow"]
                cells.append(f"{hp / (hit * rate):.0f} s")
            b = th.boss(100)
            raw = b["Damage"] * W["DamageGrowthPerWave"] ** 99 * gc["EnemyDamageMult"]  # before DamageTakenMult
            hp = C["PlayerMaxHealth"] * C["PlayerHealthGrowthPerWave"] ** 99 * w.get("PlayerHealthMult", 1)
            ratios.append(raw / hp)
            rows.append(cells)
        now_mult = C.get("FinalBossDamageTakenMult") or C["BossDamageTakenMult"]
        if self.final_hits:
            self.final_mult, fits = final_boss_mult(ratios, self.final_hits)
        for cells, r in zip(rows, ratios):
            cells.append(hits_text(r * now_mult))
            if self.final_hits:
                cells.append(hits_text(r * self.final_mult))
        heads = ["World", "Wave 1", "Wave 50", "Wave 99", "Last boss now: hits to kill you"]
        self.table(heads + (["Last boss, tuned"] if self.final_hits else []), rows)
        self.p("That already scales with the waves and stays about the same through the game, so it isn't changed: "
               "the turrets decide how many monsters reach you, the walls and rooms how long you can hide.")
        if self.final_hits:
            pct = [r * self.final_mult * 100 for r in ratios]
            self.p(f"**The last boss takes {self.final_hits} hits** to kill you (your ask of 2026-12-16; targets "
                   f"`FinalBossHits`): its hit is {min(pct):.0f}–{max(pct):.0f}% of your health in every world with no "
                   "Health upgrades, so a player at full health lives through one hit. `Combat.FinalBossDamageTakenMult` "
                   f"{self.final_mult:g} for the boss of wave {gc['Run']['WavesToClear']} only; the other bosses keep "
                   f"`BossDamageTakenMult` {C['BossDamageTakenMult']}. Health upgrades (the tree and Rebirth Stats) "
                   "give more hits, and so does Iron Skin."
                   + ("" if fits else f" No single number gives exactly {self.final_hits} hits everywhere (the hit "
                      f"differs too much between worlds), so this one gives at least {self.final_hits}."))
        else:
            one = sum(r * now_mult >= 1 for r in ratios)
            if one:
                self.p(f"**The last boss kills you in one hit** in {one} of 8 worlds (its hit is more than your "
                       "health). Set targets `FinalBossHits` to pick the number of hits.")
        self.section_structures()

    # the structures the 25 s rule is about: walls and rooms (and barricades and platforms). War bells are built
    # tankier on purpose (they pull the whole horde onto themselves), and the structures that fight aren't walls.
    WALL_KINDS = ("Wall", "Barricade", "Room", "Platform")

    def best_structure(self, k, luck, rolls):
        """Expected health of your best wall or room after `rolls` item rolls at `luck` (best of the run)."""
        d = self.defence[k]
        P = d.rm.item_probs(luck)
        items = [(it.health, P[i]) for i, it in enumerate(d.rm.pool)
                 if it.category != "Turret" and it.kind in self.WALL_KINDS and P[i] > 0]
        items.sort(key=lambda x: -x[0])
        acc, ev, none = 0.0, 0.0, 1.0
        for hp, p in items:
            p_ge = 1 - math.exp(-rolls * (acc + p))
            ev += hp * (p_ge - (1 - none))
            none = 1 - p_ge
            acc += p
        return ev

    def section_structures(self):
        gc = self.gd.gc
        H = gc["Horde"]
        self.p("**To your walls and rooms.** Structures grow with their rarity, so monster hits on them grow with "
               "the monsters (since 2026-12-16, `WaveMath.StructureDamage`): a monster hits a structure for its damage "
               "x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`, and never "
               "less than its plain hit (so the first waves of Grasslands stay as they were). Then a structure at your "
               "frontier lasts about the same time all game. *Now* is the game's data, *tuned* the new monster "
               "strength with the new `StructureDamageMult`:")
        rows = []
        from model import Threat
        S = self.scales()
        lifetimes = []
        for b in self.br_new:
            r, P = b["cycle"], b["P"]
            k, wave = (P - 1) // 100 + 1, (P - 1) % 100 + 1
            sim = b["sim"]
            prof = sim.p
            luck = sim.luck(prof)
            rolls = 3000.0
            hp = self.best_structure(k, luck, rolls)
            th_now, th_new = Threat(self.gd_now, k), Threat(self.gd, k, S[k])
            W = self.gd.world(k)["Waves"]
            ros = th_now.roster(wave)
            raw = sum(e["Damage"] * f for e, f in ros) * W["DamageGrowthPerWave"] ** (wave - 1) * gc["EnemyDamageMult"] * H["DamageMult"]
            scale = th_new.strength(wave)
            base = sum(e["Damage"] * f for e, f in ros) * gc["EnemyDamageMult"] * H["DamageMult"]
            lifetimes.append((hp, base * scale, raw))
            cur_mult = (gc.get("Combat") or {}).get("StructureDamageMult")
            now = max(base * th_now.strength(wave) * cur_mult, raw) if cur_mult else raw
            rows.append([reb(r), where(P), num(hp), num(now), f"{hp / (now * 10):,.0f} s"])
        # StructureDamageMult so the median lifetime against 10 attackers is about 25 s
        target = 25.0
        mults = sorted(hp / (10 * dmg * target) for hp, dmg, _ in lifetimes)
        self.struct_mult = float(f"{mults[len(mults) // 2]:.2g}") if mults else 1.0
        # keep the game's number when the new one is within 5% of it: a few % is noise, not worth a change in Studio
        cur = (gc.get("Combat") or {}).get("StructureDamageMult")
        if cur and abs(self.struct_mult / cur - 1) <= 0.05:
            self.struct_mult = float(cur)
        for row, (hp, dmg, raw) in zip(rows, lifetimes):
            hit = max(dmg * self.struct_mult, raw)  # WaveMath.StructureDamage: never less than today's hit
            row += [num(hit), f"{hp / (hit * 10):,.0f} s"]
        self.table(["Player at their wall", "Where", "Best wall or room (health)", "Hit now", "10 attackers break it in",
                    "Hit tuned", "10 attackers, tuned"], rows,
                   ["---", "---", "--:", "--:", "--:", "--:", "--:"])
        self.p(f"`Combat.StructureDamageMult` = {self.struct_mult:g} puts the middle of that column at about 25 s."
               )
        if self.gd.gc.get("Combos"):
            self.section_combos()

    def with_castle(self, use, learned=False):
        """The tuned game for somebody who gets `use` of what a castle does (0 = never builds one, 1 = as measured); learned: from
        wave 1 of Grasslands on."""
        cal = copy.deepcopy(self.cal)
        cal["Castle"]["Use"] = use
        if learned:
            cal["Castle"]["Learn"]["From"] = 1.0
        return lambda policy: Sim(self.gd, cal, policy, scales=self.scales(), knobs=self.sim_knobs(), defence=self.defence)

    def section_castle(self):
        """What the castle does (GameConfig.Castle), and how much a wall takes (Castle.Tough.Base)."""
        C, cal = self.gd.gc["Castle"], self.cal["Castle"]
        clock = self.gd.gc["Run"]["WaveClock"]
        self.struct_mult = self.gd.gc["Combat"]["StructureDamageMult"]  # (stays: it also counts for rings, fences, barracks)
        self.h(2, "4. Your castle")
        self.p("Monsters go round it and in, or have to break through a part, and it is whole again after every "
               "wave. Measured with the game's own wave, monster, power and castle code (`castle_wave.luau`): somebody inside a "
               "castle of their best structure lives until the wave clock runs out. So a castle doesn't add damage, it buys the "
               f"whole clock: about {clock['Seconds'] - cal['Late']} s of your turrets' full fire a wave (the last wave "
               f"{clock['LastWaveSeconds'] - cal['Late']} s) instead of the spawn time and about 24 s more, and a boss is under "
               f"fire for about {cal['Boss']} s instead of 27 s. The monsters below are fitted to somebody who builds one "
               f"(in Grasslands bit by bit: {cal['Learn']['From']:.0%} of it on wave 1, all of it from wave {cal['Learn']['Full']}).")
        rows = []
        for name, make in (("Castle as the model builds it", self.tuned), ("A whole castle from wave 1", self.with_castle(1, True)),
                           ("Half as good a castle", self.with_castle(0.5)),
                           ("Never builds", self.with_castle(0))):
            s = make(Policy())
            p = s.new_profile(coins=self.targets.get("StartCoins", 300))
            s.shop_permanent(p)
            trace = []
            s.play_run(p, 1, 1, 0.0, trace=trace, bosses=True, keep_going=True, upto=60)
            load = {t["wave"]: t["load"] for t in trace}
            lost = next((t["wave"] for t in trace if t["load"] > 1), None)
            s2, _, times, _ = self.journey(make, self.last_hours * 2, branch_factor=0)
            rows.append([name] + [f"{load[w]:.0%}" for w in (1, 10, 24)] + [f"wave {lost}" if lost else "after wave 60",
                        ", ".join(f"{t:.1f}" for t in times[:5]) + ("" if len(times) > 4 else f", then none until {self.last_hours * 2:g}")])
        self.table(["Grasslands, a new player", "Load wave 1", "Wave 10 (boss)", "Wave 24", "First run ends at", "Rebirths (h)"], rows)
        got = load_json(os.path.join(HERE, "measured", "castle_waves.json"))
        names = {"ring": "Ring of walls and a gate", "keep": "Compact keep, three storeys", "line": "Long walls with one tower",
                 "sprawl": "Thrown together (random)"}
        waves = sorted({(r["World"], r["Wave"]) for r in got["Waves"]}, key=lambda x: (self.gd_order(x[0]), x[1]))
        by = {(r["World"], r["Wave"], r["Layout"]): r for r in got["Waves"]}
        rows, all_ = [], {k: [] for k in names}
        for w in waves:
            vals = {k: by[(*w, k)]["Need"] for k in names if (*w, k) in by}
            mid = statistics.mean(vals.values())
            for k, v in vals.items():
                all_[k].append(mid / v)
            rows.append([f"{w[0]} {w[1]}"] + [f"{mid / vals[k]:.2f}" if k in vals else "-" for k in names])
        rows.append(["**On average**"] + [f"**{statistics.mean(v):.2f}**" for v in all_.values()])
        self.p("**Shape is taste.** The same waves, parts and toughness, four ways to build; 1 = the middle of the four, 1.10 = holds "
               "with a tenth less damage (one run each, so one wave says little by itself, about 0.1 is luck; waves 1, 5, 10, 15 and 19 with "
               "the walls a new player has by then, the others with 900 hits):")
        self.table(["Wave"] + list(names.values()), rows)
        self.p("Two things do count, and both can be seen and guessed. Something to get into (a room, a gate or a tower): the same "
               "long walls without one lose to archers and flyers when two sides are open (they need about 40% more damage on "
               "wave 49). And a roof: on the flying SWARM wave (15) open walls are worth little, rooms still hold.")
        want = load_json(TARGETS_JSON)["WallHits"]
        waves = castle.frontier(self.tuned(Policy(max_hours=self.last_hours * 1.2, max_rebirths=5)), mult=self.struct_mult)
        hits = sorted(w["Hits"] for w in waves)
        T = C["Tough"]
        mid = hits[len(hits) // 2]
        base = float(f"{T['Base'] * want / mid:.2g}")
        self.castle_base, self.castle_start = base, float(f"{base * 1.5:.2g}")
        k = base / T["Base"]
        some = {}
        for w in waves:
            some.setdefault((w["Rebirths"], w["World"]), w)
        rows = [[f"{hours(w['T']):.1f} h, {reb(w['Rebirths'])}", where((w["World"] - 1) * 100 + w["Wave"]), num(w["Tough"] * k), f"{w['Hits'] * k:,.0f}",
                 f"{w['Unlucky'] * k / w['Hit']:,.0f}", f"{w['BossHits'] * k:,.0f}" if w["BossHits"] else "-"] for w in some.values()]
        self.p(f"**A wall takes about as many hits all game** if you go on rolling better structures: `Castle.Tough.Base` {base:g} puts the "
               f"middle at {want:,} hits of a regular monster (four in five waves {hits[len(hits) // 10] * k:,.0f} to "
               f"{hits[-1 - len(hits) // 10] * k:,.0f}); then the first part falls 25 to 45 s after the first hit. On old structures it "
               "falls much sooner. The waves the reference player only just holds, the first for each world and rebirth:")
        self.table(["When", "Where", "Wall's toughness", "Hits it takes", "One in ten players", "Hits of the boss"], rows,
                   ["---", "---", "--:", "--:", "--:", "--:"])

    def section_combos(self):
        if self.castle:
            self.h(2, "5. Combos and special rooms")
        waves = combos.journey(self.tuned(Policy(max_hours=self.last_hours * 1.2, max_rebirths=5)))
        self.combos = waves
        self.p("A turret one thing works for (another turret's coat, a special room) does up to 1.3x as much, 1.6x with two or more: "
               "the combo purse gives no more than that, whatever one builds (`combos.py`). Played for the waves the reference player only just holds: many players' rolls, their strongest turrets placed "
               "(*by chance*), and the best team they could make of the same bag (*planned*); how much stronger the whole defence is:")
        rows = [[cap, n, f"x{v['Chance'][0]:.2f}", f"x{v['Plan'][0]:.2f}", f"x{v['Plan'][2]:.2f}", f"{v['Works'][0]:.0%}", f"{v['Could'][0]:.0%}"]
                for cap, n, v in combos.by_turrets(waves)]
        self.table(["Turrets", "Waves", "By chance", "Planned", "Planned, best wave", "Have one working by chance", "Could have one"], rows)
        mean = statistics.mean(w["Chance"] for w in waves)
        self.p(f"By chance it is x{mean:.2f}: too little to fit monsters to, so they aren't, and nobody is punished for not using combos. "
               "Planning is a real reward, and less than a rebirth is worth. Somebody whose every team is planned that well, who never "
               "rebirths, gets stuck here (100 would mean they can skip it):")
        plan, best = statistics.mean(w["Plan"] for w in waves), max(w["Plan"] for w in waves)
        rows = [["No combos"] + [where(b["P"]) for b in self.br_new]]
        for name, x in (("Planned", plan), ("Planned, always as good as the best wave", best)):
            br = self.journey(self.stronger(x), self.last_hours * 2)[3]
            rows.append([f"{name}: x{x:.2f}"] + [where(b["P"]) for b in br])
        self.table(["Turrets"] + [reb(b["cycle"]) for b in self.br_new], rows, ["---"] * (1 + len(self.br_new)))
        if self.castle:
            self.p("**All eight special rooms are counted**, as `castle_bench.luau` measured them in a team (one room for six turrets "
                   "helps less than for one). A room takes one of the structure slots: 3 on wave 5, 4 on wave 30 and 6 on wave 90 with no "
                   "rebirth, 5, 6 and 8 with four or five. So all eight at once (1.50x) need wave 76 and four rebirths; the three big "
                   "castles measured with seven or eight rooms gave 1.34 to 1.38x.")

    def gd_order(self, world_id):
        return next(w["Order"] for w in self.gd.worlds if w["Id"] == world_id)

    # --- 6. item ladder -----------------------------------------------------------------------------------------------
    def section_items(self):
        self.h(2, "6. The item ladder: turrets and structures to grow into")
        self.p("Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck "
               "grows, a new turret should come into reach every few times your Luck multiplies. Where the next "
               "turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat "
               "stretch. The model looks for them along the reference player's way (from their first run in a world "
               "to their last).")
        rows = []
        gaps_out = []
        for k in range(1, 9):
            pool = sorted((i for i in self.gd.pool(k) if i.category == "Turret"), key=lambda i: i.chance)
            lo, hi = self.reach(k)
            if lo is None:
                continue
            for a, b in zip(pool, pool[1:]):
                ratio = b.chance / a.chance
                if ratio >= 15 and b.chance > lo and a.chance < hi:
                    gaps_out.append((k, a, b, ratio))
                    rows.append([self.gd.world(k)["Name"], f"{a.name} (1 in {num(a.chance)})", f"{b.name} (1 in {num(b.chance)})",
                                 f"x{ratio:.0f}", f"{num(lo)} to {num(hi)}"])
        if rows:
            self.table(["World", "Last turret before the gap", "Next turret", "Gap", "Rarity you reach there"], rows,
                       ["---", "---", "---", "--:", "---"])
        else:
            self.p("**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.")
        self.gaps = gaps_out
        self.new_items_table()

    def new_items_table(self):
        """The items added for the gaps, and when the reference player first has the Luck to roll them in a run."""
        by_id = {i.id: i for i in self.gd.items}
        new = [by_id[i] for i in NEW_ITEMS if i in by_id]
        if not new or self.acts:  # (with the new turrets, 2026-12-31, their list closed the gaps itself)
            return
        self.p(f"**{len(new)} new items fill the stretches that were flat before** (they are in the data, so every "
               "number in this report already counts them). Each is a role that hits crowds, so it raises your "
               "damage against the horde too, not only against bosses. *In reach* is when the reference player can "
               "first expect one in a run (Luck x 3,000 rolls reaches its rarity).")
        rows = []
        for it in sorted(new, key=lambda i: i.chance):
            first = next((x for x in self.s_new.samples if x["luck"] * 3000.0 >= it.chance), None)
            reach = (f"{hours(first['t']):.1f} h, {self.gd.world(first['world'])['Name']}, {reb(first['rebirths'])}"
                     if first else "after rebirth 5")
            what = (it.role or "-") if it.category == "Turret" else it.kind
            rows.append([it.name or it.id, it.category, what, it.rarity, f"1 in {num(it.chance)}", reach])
        self.table(["Item", "Category", "Role / kind", "Tier", "Odds", "In reach"], rows,
                   ["---", "---", "---", "---", "--:", "---"])

    def reach(self, k):
        """Rarity range (Luck x rolls of a run) the reference player covers in world k."""
        xs = [x for x in self.s_new.samples if x["world"] == k]
        if not xs:
            return None, None
        rolls = 3000.0
        lucks = [x["luck"] for x in xs]
        return min(lucks) * rolls, max(lucks) * rolls

    # --- 7. Robux ----------------------------------------------------------------------------------------------------
    def section_passes(self):
        self.h(2, "7. What the Robux passes change")
        self.p("The same reference player with each pass. Hours to each rebirth (tuned numbers).")
        mon = self.gd.raw.get("monetization", {})
        cases = [("No passes", {}),
                 ("Nonstop Rolling (R$ 1,000)", {"Nonstop": True}),
                 ("1.5x Luck (R$ 199)", {"LuckMult": 1.5}),
                 ("3x Luck (R$ 499)", {"LuckMult": 3}),
                 ("2x Coins (R$ 199)", {"CoinMult": 2}),
                 ("2x Roll Speed (R$ 249)", {"RevealMult": 0.5}),
                 ("Double Roll + VIP (R$ 799)", {"Rolls": 2, "LuckMult": 1.5, "CoinMult": 1.5}),
                 ("All of them", {"Rolls": 2, "LuckMult": 1.5 * 1.5 * 3, "CoinMult": 2 * 1.5, "RevealMult": 0.5,
                                  "Nonstop": True})]
        rows, fives = [], {}
        for name, passes in cases:
            s, _, t, _ = self.journey(self.tuned, self.last_hours * 1.5, branch_factor=0, passes=passes)
            rows.append([name] + [f"{x:.1f} h" for x in t[:5]] + ["never"] * (5 - len(t[:5])))
            if len(t) >= 5:
                fives[name] = t[4]
        self.table(["Passes", "Rebirth 1", "Rebirth 2", "Rebirth 3", "Rebirth 4", "Rebirth 5"], rows)
        base = fives.get("No passes")
        per = []
        for name, t5 in fives.items():
            price = re.search(r"R\$ ([\d,]+)", name)
            if base and price:
                per.append(((base - t5) / int(price.group(1).replace(",", "")) * 100, name, base - t5))
        if per:
            per.sort(reverse=True)
            best = per[0]
            self.p(f"**Most time saved per Robux: {best[1].split(' (')[0]}** ({best[2]:.1f} h less to rebirth 5, "
                   f"{best[0]:.1f} h per 100 Robux; the others, per 100 Robux: " + ", ".join(f"{n.split(' (')[0]} {v:.1f} h" for v, n, _ in per[1:])
                   + "). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.")
        self.p("A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, "
               "so a paying player meets the same walls, sooner.")
        self.p("**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: "
               "about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you "
               "the turret you'd otherwise roll far into it. The table compares it with the best turret of your first "
               "5 minutes, for the reference player at each wall:")
        rows, r1, r2 = [], [], []
        for b in self.br_new:
            sim = b["sim"]
            luck = sim.luck(sim.p)
            k = (b["P"] - 1) // 100 + 1
            per_roll = sim.roll_seconds(sim.p) * self.defence[k].rm.rolls_per_item  # seconds per item roll
            five = 300.0 / per_roll
            early = self.best_turret_dps(k, luck, five)
            j1 = self.best_turret_dps(k, luck * 1000, 1.0)
            j2 = self.best_turret_dps(k, luck * 10000, 1.0)
            r1.append(j1 / early)
            r2.append(j2 / early)
            rows.append([f"{reb(b['cycle'])} at {where(b['P'])}", f"{five:,.0f}", num(early),
                         num(j1) + f" ({j1 / early:.1f}x)", num(j2) + f" ({j2 / early:.1f}x)",
                         f"{1000 * per_roll / 60:,.0f} min / {10000 * per_roll / 3600:,.1f} h"])
        self.table(["Player", "Rolls in 5 min", "Best turret after 5 min (DPS)", "One Jackpot roll",
                    "One Mega Jackpot roll", "Auto Roll to match it (Jackpot / Mega)"], rows,
                   ["---", "--:", "--:", "--:", "--:", "--:"])
        if r1:
            self.p(f"So one Jackpot is about the turret you'd have 5 minutes into a run ({min(r1):.1f}x to "
                   f"{max(r1):.1f}x), a Mega Jackpot {min(r2):.1f}x to {max(r2):.1f}x that: a head start, not a skip, "
                   "and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the "
                   "roll gives a random one of the easy items).")

    def best_turret_dps(self, k, luck, rolls):
        lo = Loadout(luck=luck, rolls=rolls, turrets=1)
        boss = self.defence[k].best(lo, 1e300, 1e300)[1]
        return boss

    # --- 8. co-op -------------------------------------------------------------------------------------------------------
    def coop_needed(self, k, players):
        """Smallest preset Luck at which a party of `players` clears world k in one run (no checkpoints in co-op)."""
        w = self.gd.world(k)
        legacy = (w.get("CoopPreset") or {}).get("UpgradeLevels", {}).get("RollSpeed", 0)
        node = self.gd.tree["RollSpeed"]
        value = min(node["Legacy"]["PerLevel"] * legacy, node["Legacy"].get("Cap", 9))
        hexes = sum(1 for i in range(len(node["Hexes"])) if sum(h["Value"] for h in node["Hexes"][:i + 1]) <= value + 1e-9)
        s = CoopSim(self.gd, self.cal, Policy(), scales=self.scales(), knobs=self.sim_knobs(), defence=self.defence,
                    players=players, rs_hexes=hexes)

        def clears(logL):
            s.preset_luck = 10 ** logL
            last, _ = s.play_run(Profile(coins=0.0), k, 1, 0.0)
            return last >= 100
        lo, hi = 0.0, 30.0
        if not clears(hi):
            return math.inf
        if clears(lo):
            return 1.0
        for _ in range(30):
            mid = (lo + hi) / 2
            if clears(mid):
                hi = mid
            else:
                lo = mid
        return 10 ** hi

    def stronger(self, x):
        """The tuned game for somebody whose turrets do x times as much."""
        def make(policy):
            s = self.tuned(policy)
            real = s.dmg_mult
            s.dmg_mult = lambda p: real(p) * x
            return s
        return make

    def section_coop(self):
        self.h(2, "8. Co-op presets")
        self.p("In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's "
               "preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party "
               "must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's "
               "party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is "
               "the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never "
               "lower than today's preset, so co-op gets no harder anywhere.")
        rows = []
        self.coop_new = {}
        for k in range(1, 9):
            w = self.gd.world(k)
            pre = ((self.gd_now if self.castle else self.gd).world(k).get("CoopPreset") or {}).get("Luck")
            n2, n4 = self.coop_needed(k, 2), self.coop_needed(k, 4)
            prop = max(nice_up(n2), pre or 0)  # never below today's preset: co-op doesn't get harder anywhere
            self.coop_new[w["Id"]] = prop
            xs = [x for x in self.s_new.samples if x["world"] == k]
            first = xs[0]["luck"] if xs else None
            clear = next((e["luck"] for e in self.s_new.events if e["event"] == f"clear W{k}"), None)
            rows.append([w["Name"], num(pre) if pre else "", num(n2), num(n4), num(prop),
                         num(first) if first else "", num(clear) if clear else ""])
        self.table(["World", "Preset now", "Needed, 2 players", "Needed, 4 players", "Proposed preset",
                    "Solo, first run", "Solo, at the clear"], rows)
        self.p("**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count "
               "your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party "
               "with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping "
               "every wall. A co-op clear still unlocks the next world for every member.")

    # --- summary ------------------------------------------------------------------------------------------------------
    def summary(self):
        ev_old = {e["event"]: hours(e["t"]) for e in self.s_old.events}
        ev_new = {e["event"]: hours(e["t"]) for e in self.s_new.events}
        clear_old, clear_new = ev_old.get("clear W8"), ev_new.get("clear W8")
        walls = ", ".join(f"{reb(b['cycle'])}: {where(b['P'])}" for b in self.br_new)
        out = ["## In short\n"]
        here = " (before the change)" if self.now_path else " (the data in `src/`)"
        if clear_old:
            out.append(f"- **The game now**{here}: the reference player clears all 8 worlds in "
                       f"{clear_old:.1f} h.\n")
        else:
            best = max((y for _, y in self.line_old), default=0)
            rebs = sum(1 for e in self.s_old.events if e["event"].startswith("rebirth"))
            out.append(f"- **The game now**{here}: the reference player gets stuck at {where(best)} "
                       f"with {reb(rebs)} and never clears all 8 worlds. "
                       + ("That is the new turrets against monsters that were fitted to the old ones" if self.acts and not self.now_path else
                          "The data was tuned before the model's latest inputs (the measurements in `calibration.json` and "
                          "the game changes since)") + "; the tuned numbers below take them in.\n")
        out.append("- **Tuned:** rebirths at " + ", ".join(f"{t:.1f}" for t in self.t_new[:5]) + " h (targets "
                   + ", ".join("-" if t is None else f"{t:g}" for t in self.targets["RebirthHours"]) + "), all 8 worlds in "
                   + (f"{clear_new:.0f} h" if clear_new else "more than the run") + ". Skip a rebirth and you hit "
                   f"a wall ({walls}).\n")
        if 1 in self.pinned:
            out.append("- **Grasslands stays as it is**, so every Legendary or rarer turret still clears any Grasslands "
                       "round fast (your ask of 2026-12-15; section 2). The first two rebirths (wave 50, a Grasslands "
                       "clear) come within the first hour, and the climb that makes rebirths necessary starts in Desert.\n")
        elif 1 in self.keep:
            S1 = self.scales()[1]
            up = int(self.keep[1]["UpTo"])
            out.append(f"- **Grasslands gets harder** (your 'yes' of 2026-12-18): waves 1 to {up} stay as they were, "
                       f"then monsters grow {(S1['LateGrowth'] - 1) * 100:.1f}% a wave instead of 3%, so a player who "
                       f"never rebirths gets stuck around wave {self.targets['Walls'][0]}, and the first rebirth (at wave 50) "
                       "is what gets you through it. One Divine or rarer turret alone still clears every Grasslands wave; "
                       "Legendary and Mythic turrets no longer do (section 2).\n")

        def at(w):
            return (f"the wave-{w} boss" if w % 10 == 0 else f"wave {w}") if w else "the world clear"

        if 1 in self.early:
            S1 = self.scales()[1]
            v = self.early[1]
            up = int(v["UpTo"])
            loads = sorted((int(w), float(x)) for w, x in v["Load"].items())
            bl = sorted((int(w), float(x)) for w, x in (v.get("BossLoad") or {}).items())
            F = self.first
            new, old = F[("Now", "shops")], F.get(("Before", "shops"))
            new2, old2 = F[("Now", "waits")], F.get(("Before", "waits"))
            die = self.gd.dice[self.gd.start_die]
            was = lambda x, k, f: f" ({format(x[k], f)} before)" if x else ""  # noqa: E731
            out.append(f"- **A new player starts on the {die['Name']} die** (your 'i thinik u just gotta decrease their starting luck "
                       f"buddy', 2027-01-01): x{die['Luck']:g} Luck, so the Common turrets come up: {new['free']:.1f} of the "
                       f"{len(new['fr'].commons)}{was(old, 'free', '.1f')} in the 20 free rolls and {new['ever']:.1f}{was(old, 'ever', '.1f')} by "
                       "the end of the first run. Stone (500 Coins) and Iron (1,500) are the first things to save for.\n")
            out.append(f"- **Grasslands' first {up} waves are fitted to that player**, about as hard as before: with real dice a first run "
                       f"ends at wave {new['mean']:.0f} on average{was(old, 'mean', '.0f')} for one who buys in the breaks and at wave "
                       f"{new2['mean']:.0f}{was(old2, 'mean', '.0f')} for one who buys only after the run; {new['ten']:.0%}{was(old, 'ten', '.0%')} "
                       f"and {new2['ten']:.0%}{was(old2, 'ten', '.0%')} of them lose at the wave-10 boss. On average luck the first one's "
                       f"turrets use {loads[0][1]:.0%} of their damage on wave {loads[0][0]}, {loads[-1][1]:.0%} on wave {loads[-1][0]}"
                       + (f" and {bl[0][1]:.0%} on the wave-{bl[0][0]} boss" if bl else "") + f". From wave {up + 1} monsters grow "
                       f"{(S1['LateGrowth'] - 1) * 100:.1f}% a wave, so a player who never rebirths still gets stuck around wave "
                       f"{self.targets['Walls'][0]}. One Divine or rarer turret alone still clears every Grasslands wave (section 2).\n")
        dn = ((self.gd.world(1).get("Mechanics") or {}).get("DayNight")) or {}
        if dn.get("NightEnemyHealthMult", 1) != 1:
            share = self.tuned(Policy()).daynight[1][2]
            ends = self.first_run_ends()
            out.append(f"- **Grasslands nights are in the model** (2026-12-18): at night monsters spawn "
                       f"{dn['NightEnemyHealthMult']:g}x tougher and walk {dn.get('NightEnemySpeedMult', 1):g}x faster, "
                       f"for {dn['NightFraction']:.0%} of each {dn['CycleSeconds'] / 60:g}-minute day. The model counts the night on "
                       f"every wave by its share of the day ({share:.0%}): with average luck a new player who buys in the breaks then "
                       f"first loses at {at(ends[0])} (by day at {at(ends[1])}, with every wave at night at {at(ends[2])}). The real "
                       "dice above (section 1) play random clocks. One Divine or rarer turret alone is still checked at full night "
                       "(section 2).\n")
        if self.gd.gc["Placement"]["Limits"].get("WaveStep"):
            out.append("- **A turret and a structure slot every 25 waves** (your ask of 2026-12-18): the model fights "
                       "waves 26–50 with one more turret, 51–75 with two and 76–100 with three, on top of what rebirths "
                       "add, and the tuned numbers count them.\n")
        out.append("- **Monster variety** (your 'also i need more monster variance' and 'please balance accordingly', "
                   "2026-12-18): the model now knows who comes in each act, the two-boss waves, the wave twists and "
                   "elites, and what each monster power adds to the damage a wave takes to kill (split copies, heals, "
                   "wards, front shields, burrowing, boss minions; `monsters.py`, which matches the game's `WaveMath` "
                   "on every wave). The tuned numbers take them in. A new cast doesn't make a wave jump in health "
                   "(`Waves.MixFrom`), and a twist wave brings a normal wave's health in another shape (section 2). "
                   "Bombers', ranged and slam hits on structures and players aren't in the model yet.\n")
        end = self.open_end()
        if end:
            last, name, n, t_last, clear, soon = end
            out.append(f"- **Worlds {min(self.coming_soon())}–8 are COMING SOON** in the game today, so until they "
                       f"open you get {n} rebirths (at {t_last:.1f} h) and {name} is the end"
                       + (f" (cleared at {clear:.1f} h)" if clear else "") + " (section 1).\n")
        if self.acts:
            out.append(f"- **The {len(self.acts)} new turrets** ('replace all previous turrets with these ideas', 2026-12-31) are "
                       "what the reference player rolls and places, each counted with what it was measured to do with its DPS "
                       "(end of section 2).\n")
        if getattr(self, "combos", None):
            out.append("- **Combos are a bonus:** monsters aren't tougher for them (section 5, *Combos*).\n")
        out.append("- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new "
                   "prices; every world " + ("after Grasslands " if 1 in self.pinned else "") + "gets a monster "
                   "strength (HealthMult, growth a wave, boss health); monsters "
                   "hit walls and rooms harder as they get stronger (`StructureDamageMult` "
                   f"{getattr(self, 'struct_mult', 1):g}); Roll Speed gets cheaper; co-op presets get the Luck a "
                   "party needs" + ("" if self.acts else
                                    f"; {len([i for i in NEW_ITEMS if any(x.id == i for x in self.gd.items)])} new items "
                                    "fill the flat stretches of the item ladder") + ".\n")
        out.append("- **Decided 2026-12-16:** "
                   + (f"the last boss takes {self.final_hits} hits to kill you (section 5); " if self.final_hits else "")
                   + "the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).\n")
        if 1 in self.pinned:
            out.append("- **To decide:** if you'd rather have the first wall in Grasslands after all (then one Legendary "
                       "turret alone needs minutes to hours for late Grasslands).\n")
        if 1 in self.early:
            out.append("- **Still a guess until you've played it:** the model keeps every turret alive and never counts your own "
                       "health, so a real first run may end sooner than the model's. Play it with the admin MONSTERS HEALTH slider "
                       "and tell the terminal what felt right.\n")
        if 1 in self.keep:
            best = self.tuned_meta["history"][self.tuned_meta["best_round"] - 1]
            fl = best.get("first_loss")
            fl_txt = f"it first loses at wave {fl}" if fl and fl < 100 else "it clears Grasslands"
            out.append("- **Still a guess until your play log comes in:** the model's new player is stronger than "
                       f"the Studio bot ({fl_txt}, where the bot died at waves 22 to 31), so the first "
                       f"{int(self.keep[1]['UpTo'])} waves are held where the game has them, not where the model would "
                       "put them.\n")
        out.append("")
        return out

    # --- all ------------------------------------------------------------------------------------------------------------
    def write_castle(self):
        """The game with castles (GameConfig.Castle.On): what changes next to the game without them (now.json)."""
        self.h(1, "Balance report: the game with castles")
        self.p("Written by `tools/balance/report.py` from `tools/balance/out/tuned_castle.json` (targets: `targets.json`, `Castle`). "
               "These numbers are in `Data/CastleNumbers.lua` and only count while `GameConfig.Castle.On` is true; with the switch off "
               "the game has the numbers of `REPORT.md`. *Now* and *before* are the game without castles, *tuned* is the game with them.")
        at = len(self.md)
        self.section_journey()
        self.section_monsters()
        self.section_dice()
        self.section_castle()
        if self.gd.gc.get("Combos"):
            self.section_combos()
        self.section_coop()
        F, T = self.first, self.targets
        S, S0 = self.scales(), {k: Threat_scale_now(self.gd_now, k) for k in range(1, 9)}
        strength = lambda s, w: s["HealthMult"] * s["HealthGrowth"] ** (min(w, s["LateFrom"]) - 1) * s["LateGrowth"] ** max(0, w - s["LateFrom"])  # noqa: E731
        more = [strength(S[1], w) / strength(S0[1], w) for w in (1, 25, 50, 99)]
        g = lambda when, who: F[(when, who)]  # noqa: E731
        lose = lambda when: f"{g(when, 'shops')['ten']:.0%} and {g(when, 'waits')['ten']:.0%}"  # noqa: E731
        mean = lambda when: f"{g(when, 'shops')['mean']:.0f} and {g(when, 'waits')['mean']:.0f}"  # noqa: E731
        out = ["## In short\n",
               "- **Rebirths** at " + ", ".join(f"{t:.1f}" for t in self.t_new[:5]) + " h (without castles "
               + ", ".join(f"{t:.1f}" for t in self.t_old[:5]) + "; targets " + ", ".join("-" if t is None else f"{t:g}" for t in T["RebirthHours"])
               + "). Skip a rebirth and you hit a wall (" + ", ".join(f"{reb(b['cycle'])}: {where(b['P'])}" for b in self.br_new) + ").\n",
               "- **A castle buys time, so monsters are tougher early on.** It holds them off until the wave clock runs out, and longer waves "
               f"bring more rolls. In Grasslands they have {more[0]:.1f}x the health on wave 1, {more[1]:.1f}x on wave 25, {more[2]:.1f}x on wave 50 and "
               f"{more[3]:.1f}x on wave 99; in the other worlds about the same as without castles, with last bosses about "
               f"{statistics.median(self.last_boss.values()):.1f}x as big (there is time to fight them; section 2).\n",
               "- **A new player's first run** (real dice; one who buys in the breaks, and one who buys only after it). Lost at the wave-10 "
               f"boss: {lose('Now')} who build as the model does, {lose('Half')} whose castle is half as good, {lose('Before')} without "
               f"castles in the game. The run ends on average at waves {mean('Now')}, {mean('Half')}, and {mean('Before')} without castles. "
               f"One who never builds loses at that boss in {lose('None')} of runs, at wave {mean('None')} on average.\n",
               f"- **Walls:** `Castle.Tough.Base` {self.castle_base:g}, `Start` {self.castle_start:g}: a wall of your best structure takes about "
               f"{load_json(TARGETS_JSON)['WallHits']:,} hits all game if you go on rolling better ones (section 4). Which shape you build hardly matters.\n"]
        if getattr(self, "combos", None):
            out.append("- **Combos are a bonus:** monsters aren't tougher for them (section 5).\n")
        out.append("- **Played through on the game's own code** (`first_run_real.luau`, a new player who buys nothing): a ring with the turrets "
                   "by its gate loses none of 24 runs by wave 5 and 83% by the wave-10 boss; a player without castles in the game who runs "
                   "round their turrets 8% and 55%. A low castle of rooms loses 15 of 16 runs, to the clock (`MODEL.md` section 8).\n")
        out.append("- **Still a guess until it is played:** the model's player stands where the fewest monsters get at them and repairs "
                   "nothing during a wave; how fast people learn to build is a guess (`calibration.json`, Castle.Learn).\n")
        self.md[at:at] = out
        with open(os.path.join(OUT_DIR, "REPORT-CASTLE.md"), "w", encoding="utf-8") as f:
            f.write("\n".join(self.md))
        with open(out_json("report_extra", self.gd), "w", encoding="utf-8") as f:
            json.dump({"CoopPresetLuck": self.coop_new, "CastleToughBase": self.castle_base, "CastleToughStart": self.castle_start}, f, indent=1)

    def write(self):
        os.makedirs(OUT_DIR, exist_ok=True)
        if self.castle:
            return self.write_castle()
        self.h(1, "Balance report")
        self.p("Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` "
               "(targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data "
               + ("before the change these numbers are for: the Iron start and the monsters fitted to it" if self.now_path else
                  "in `tools/balance/out/data.json` (dumped from `src/`)") + ", *tuned* the proposal.")
        at = len(self.md)
        self.section_journey()
        self.section_monsters()
        self.section_dice()
        self.section_upgrades()
        self.section_damage()
        self.section_items()
        self.section_passes()
        self.section_coop()
        self.md[at:at] = self.summary()
        with open(os.path.join(OUT_DIR, "REPORT.md"), "w", encoding="utf-8") as f:
            f.write("\n".join(self.md))
        extra = {"StructureDamageMult": getattr(self, "struct_mult", None), "RollSpeedCosts": getattr(self, "rs_new", None),
                 "FinalBossDamageTakenMult": getattr(self, "final_mult", None), "FinalBossHits": self.final_hits,
                 "CoopPresetLuck": getattr(self, "coop_new", None),
                 "Gaps": [(k, a.id, b.id, r) for k, a, b, r in getattr(self, "gaps", [])]}
        with open(out_json("report_extra", self.gd), "w", encoding="utf-8") as f:
            json.dump(extra, f, indent=1)


if __name__ == "__main__":
    Report().write()
    print("wrote the report in", OUT_DIR)
