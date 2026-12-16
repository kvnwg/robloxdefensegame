"""Balance report: what the tuned numbers do, next to the game as it is now.

    python3 tools/balance/report.py      # reads out/tuned.json; writes docs/design-review/balance/REPORT.md + charts

Every number comes from the model (model.py), the player simulation (sim.py) and the tuner's output (tune.py).
"""
from __future__ import annotations

import copy
import json
import math
import os

from model import HERE, Defence, GameData, Loadout, load_calibration, load_json
from sim import Policy, Profile, Sim, hours
from svgchart import BLUES, INK2, SERIES, Chart

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT_DIR = os.path.join(ROOT, "docs", "design-review", "balance")
TUNED_JSON = os.path.join(HERE, "out", "tuned.json")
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


def mult(x):
    return f"x{x:.3g}" if x < 1000 else "x" + num(x)


def where(P):
    """Progress points -> 'Snow 45'."""
    if P <= 0:
        return "start"
    k, w = (P - 1) // 100 + 1, (P - 1) % 100 + 1
    names = ["Grasslands", "Desert", "Snow", "Swamp", "Volcano", "Ocean", "Haunted", "Sky"]
    if w == 100:
        return f"{names[k - 1]} cleared"
    return f"{names[k - 1]} {w}"


class Report:
    def __init__(self):
        self.gd = GameData()
        self.cal = load_calibration()
        tuned = load_json(TUNED_JSON)
        self.targets = tuned["targets"]
        self.knobs = tuned["knobs"]
        self.tuned_meta = tuned
        self.defence = {k: Defence(self.gd, k, self.cal) for k in range(1, 9)}
        self.md = []

    # --- sims -----------------------------------------------------------------------------------------------------
    def scales(self):
        return {k: self.knobs["Worlds"][self.gd.world(k)["Id"]] for k in range(1, 9)}

    def sim_knobs(self):
        return {"DicePrices": [self.knobs["DicePrices"][d["Id"]] for d in self.gd.dice],
                "DiceRebirths": [self.knobs["DiceRebirths"][d["Id"]] for d in self.gd.dice]}

    def tuned(self, policy):
        return Sim(self.gd, self.cal, policy, scales=self.scales(), knobs=self.sim_knobs(), defence=self.defence)

    def current(self, policy):
        return Sim(self.gd, self.cal, policy, defence=self.defence)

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

    # --- writing --------------------------------------------------------------------------------------------------
    def h(self, level, s):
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
        self.s_new, self.line_new, self.t_new, self.br_new = self.journey(self.tuned, max(T["RebirthHours"]) * 2)
        self.s_old, self.line_old, self.t_old, _ = self.journey(self.current, 40, branch_factor=0)
        ev_old = {e["event"]: hours(e["t"]) for e in self.s_old.events}
        ev_new = {e["event"]: hours(e["t"]) for e in self.s_new.events}

        self.h(2, "1. The journey: rebirths and walls")
        self.p("The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade "
               "after each run, spends 30% of a run's Coins in the Run Shop, sells half of what they roll, continues "
               "from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.")
        rows = []
        for i, step in enumerate(steps):
            rows.append([f"Rebirth {i + 1}", step, f"{self.t_old[i]:.1f} h" if i < len(self.t_old) else "never",
                         f"{T['RebirthHours'][i]:.0f} h", f"{self.t_new[i]:.1f} h" if i < len(self.t_new) else "never"])
        clear8_old = ev_old.get("clear W8")
        rows.append(["Whole game", "clear all 8 worlds", f"{clear8_old:.1f} h" if clear8_old else "never", "",
                     f"{ev_new['clear W8']:.1f} h" if "clear W8" in ev_new else "never"])
        self.table(["", "Needs", "Now", "Target", "Tuned"], rows, ["---", "---", "--:", "--:", "--:"])

        self.p("**Walls.** From each rebirth point, the same player keeps playing without rebirthing for twice as "
               "long as the next rebirth takes. Where they end up stuck:")
        rows = []
        for b in self.br_new:
            r = b["cycle"]
            target = T["Walls"][r] if r < len(T["Walls"]) else None
            rows.append([f"{r} rebirths", f"{b['pts'][-1][0] - b['pts'][0][0]:.1f} h", where(target) if target else "",
                         where(b["P"]), b["die"], num(b["luck"])])
        self.table(["Player", "Played on for", "Target wall", "Stuck at", "Best die by then", "Luck"], rows,
                   ["---", "--:", "---", "---", "---", "--:"])
        self.chart_journey()
        self.p("![Progress over time](progress.svg)")
        self.p()

    def chart_journey(self):
        c = Chart(height=500)
        T = self.targets
        xmax = max(T["RebirthHours"]) * 1.25
        c.domain(0, xmax, 0, 800)
        c.title("Progress over time: with rebirths, and when you skip one",
                "Reference player, solo, no purchases. Each band is a world; a line going flat is a wall.")
        c.legend([("Tuned, rebirthing", SERIES[0], "line"), ("Tuned, skipping the next rebirth", SERIES[1], "line"),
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
        for i, (t, (_, prof)) in enumerate(zip(self.t_new, self.s_new.snapshots)):
            if t <= xmax:
                c.dot(t, prof.frontier, SERIES[0])
                c.text(c.px(t) - 8, c.py(prof.frontier) - 10, f"Rebirth {i + 1}", size=11.5, anchor="end", avoid=True)
        for b in self.br_new:
            x, y = b["pts"][-1]
            if x <= xmax:
                c.text(c.px(x) + 6, c.py(y) + 4, f"stuck: {where(b['P'])}", size=11, avoid=True)
        clear = next((hours(e["t"]) for e in self.s_old.events if e["event"] == "clear W8"), None)
        if clear and clear <= xmax:
            c.text(c.px(clear) + 6, c.py(800) + 14, f"the game now: all 8 worlds in {clear:.1f} h", size=11, avoid=True)
        c.save(os.path.join(OUT_DIR, "progress.svg"))

    # --- 2. monsters ------------------------------------------------------------------------------------------------
    def section_monsters(self):
        self.h(2, "2. Monster strength per world")
        self.p("Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the "
               "existing multipliers stay). Every world now climbs about 5% a wave, so each run starts easy and your "
               "Luck decides how far you get. A new world starts like the last world's wave *step back* (it is "
               "easier than the last world's end, so a world you just unlocked is playable). Bosses: every 10 waves "
               "a boss needs about BossSpike x the Luck of the wave before; the last boss of a world FinalBossSpike x.")
        S_old = {k: {} for k in range(1, 9)}
        S_new = self.scales()
        rows = []
        for k in range(1, 9):
            w = self.gd.world(k)
            W = w["Waves"]
            n = S_new[k]
            from model import Threat
            th_old, th_new = Threat(self.gd, k, S_old[k]), Threat(self.gd, k, n)
            sb = self.step_back(th_new, Threat(self.gd, k - 1, S_new[k - 1])) if k > 1 else ""
            rows.append([w["Name"], f"{W['HealthGrowthPerWave']:.3f} -> {n['HealthGrowth']:.3f}", mult(n["HealthMult"]),
                         num(th_old.wave(1)["avg_hp"]) + " -> " + num(th_new.wave(1)["avg_hp"]),
                         num(th_old.wave(99)["avg_hp"]) + " -> " + num(th_new.wave(99)["avg_hp"]),
                         num(th_old.wave(100)["boss_hp"]) + " -> " + num(th_new.wave(100)["boss_hp"]),
                         f"{sb} waves" if sb != "" else ""])
        self.table(["World", "Growth a wave", "HealthMult", "Monster wave 1", "Monster wave 99", "Last boss", "Step back"], rows,
                   ["---", "--:", "--:", "--:", "--:", "--:", "--:"])

    @staticmethod
    def step_back(th, th_prev):
        def need(t, w):
            x = t.wave(w)
            return x["hp_total"] / (x["seconds"] + 20)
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
        for d in self.gd.dice:
            rows.append([d["Name"] if "Name" in d else d["Id"], num(d["Luck"]), self.knobs["DiceRebirths"][d["Id"]],
                         num(d["Price"]), num(self.knobs["DicePrices"][d["Id"]])])
        self.table(["Die", "Luck", "Rebirths needed", "Price now", "Price tuned"], rows)

    # --- 4. upgrades ------------------------------------------------------------------------------------------------
    def defence_factor(self, branch, n):
        """Defence gain of upgrade hex n (1-based) of a branch, as the DPS factor of your best turrets."""
        b = self.gd.tree[branch]
        before = sum(h["Value"] for h in b["Hexes"][: n - 1])
        v = b["Hexes"][n - 1]["Value"]
        if branch == "Luck":
            return ((1 + before + v) / (1 + before)) ** 0.497
        if branch == "RollSpeed":
            base, gap = self.gd.gc["Reveal"]["BaseSeconds"], self.gd.gc["AutoRoll"]["GapSeconds"]
            lo = b.get("MinMultiplier", 0.3)
            t0 = base * max(lo, 1 - before) + gap
            t1 = base * max(lo, 1 - before - v) + gap
            return (t0 / t1) ** 0.497
        if branch == "TurretDamage":
            return (1 + before + v) / (1 + before)
        return None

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

    def upgrade_proposal(self):
        """Roll Speed hexes priced like the Luck hexes of the same defence value."""
        luck = self.gd.tree["Luck"]["Hexes"]
        rs = self.gd.tree["RollSpeed"]["Hexes"]
        # Coins per +10% defence along the Luck branch, by cost: interpolate in log space
        pts = []
        for n, hx in enumerate(luck, start=1):
            f = self.defence_factor("Luck", n)
            pts.append((math.log10(hx["Cost"]), hx["Cost"] * math.log(1.1) / math.log(f)))
        self.rs_new = []
        rows = []
        for n, hx in enumerate(rs, start=1):
            f = self.defence_factor("RollSpeed", n)
            # the Luck hex of the same position in the climb is the yardstick: same Coins per +10% defence
            yard = pts[min(n - 1, len(pts) - 1)][1]
            fair = yard * math.log(f) / math.log(1.1)
            fair = float(f"{fair:.2g}")
            self.rs_new.append(fair)
            rows.append([n, f"+{hx['Value'] * 100:.0f}%", num(hx["Cost"]), num(fair), f"{hx['Cost'] / fair:.1f}x"])
        self.p("**Roll Speed is the worst buy in the tree.** Each hex gives less defence than a Luck hex and costs "
               "more, so the reference player buys it last. Priced at the same Coins per +10% defence as the Luck hex "
               "in the same place, it would cost:")
        self.table(["Roll Speed hex", "Gives", "Cost now", "Fair cost", "Now too dear by"], rows,
                   ["--:", "--:", "--:", "--:", "--:"])
        self.p("Roll Speed also makes the game feel faster (more reveals a minute), so a fair price is the floor, "
               "not too generous. The proposal uses the fair costs.")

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
        rows = []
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
            bh = b["Damage"] * W["DamageGrowthPerWave"] ** 99 * gc["EnemyDamageMult"] * C["BossDamageTakenMult"] * b.get("AttackRate", 1)
            hp = C["PlayerMaxHealth"] * C["PlayerHealthGrowthPerWave"] ** 99 * w.get("PlayerHealthMult", 1)
            cells.append(f"{hp / bh:.0f} s")
            rows.append(cells)
        self.table(["World", "Wave 1", "Wave 50", "Wave 99", "Last boss alone"], rows)
        self.p("That already scales with the waves and stays about the same through the game, so it isn't changed: "
               "the turrets decide how many monsters reach you, the walls and rooms how long you can hide.")
        self.section_structures()

    def best_structure(self, k, luck, rolls):
        """Expected health of your best structure after `rolls` item rolls at `luck` (best of the run)."""
        d = self.defence[k]
        P = d.rm.item_probs(luck)
        items = [(it.health, P[i]) for i, it in enumerate(d.rm.pool) if it.category != "Turret" and P[i] > 0]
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
        self.p("**To your walls and rooms.** Today a monster hits a structure for its raw damage (no growth with "
               "your progress), while structures grow with their rarity. A frontier structure is soon out of reach: "
               "nothing can break an Epic room after the first worlds. The proposal: a monster hits structures for "
               "its damage x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`. "
               "Then a structure at your frontier lasts about the same time all game:")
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
            th_now, th_new = Threat(self.gd, k), Threat(self.gd, k, S[k])
            W = self.gd.world(k)["Waves"]
            ros = th_now.roster(wave)
            raw = sum(e["Damage"] * f for e, f in ros) * W["DamageGrowthPerWave"] ** (wave - 1) * gc["EnemyDamageMult"] * H["DamageMult"]
            scale = S[k]["HealthMult"] * S[k]["HealthGrowth"] ** (wave - 1)
            base = sum(e["Damage"] * f for e, f in ros) * gc["EnemyDamageMult"] * H["DamageMult"]
            lifetimes.append((hp, base * scale))
            rows.append([f"{r} rebirths", where(P), num(hp), num(raw), f"{hp / (raw * 10):,.0f} s"])
        # StructureDamageMult so the median lifetime against 10 attackers is about 25 s
        target = 25.0
        mults = sorted(hp / (10 * dmg * target) for hp, dmg in lifetimes)
        self.struct_mult = float(f"{mults[len(mults) // 2]:.2g}") if mults else 1.0
        for row, (hp, dmg) in zip(rows, lifetimes):
            hit = dmg * self.struct_mult
            row += [num(hit), f"{hp / (hit * 10):,.0f} s"]
        self.table(["Player at their wall", "Where", "Best structure (health)", "Hit now", "10 attackers break it in",
                    "Hit proposed", "10 attackers, proposed"], rows,
                   ["---", "---", "--:", "--:", "--:", "--:", "--:"])
        self.p(f"`Combat.StructureDamageMult` = {self.struct_mult:g} puts the middle of that column at about 25 s.")

    # --- 6. item ladder -----------------------------------------------------------------------------------------------
    def section_items(self):
        self.h(2, "6. The item ladder: turrets and structures to grow into")
        self.p("Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck "
               "grows, a new turret should come into reach every few times your Luck multiplies. Where the next "
               "turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat "
               "stretch. The rows below are the stretches the reference player crosses (from their first run in a "
               "world to their last).")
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
                    rows.append([self.gd.world(k)["Name"], f"{a.id} (1 in {num(a.chance)})", f"{b.id} (1 in {num(b.chance)})",
                                 f"x{ratio:.0f}", f"{num(lo)} to {num(hi)}"])
        self.table(["World", "Last turret before the gap", "Next turret", "Gap", "Rarity you reach there"], rows,
                   ["---", "---", "---", "--:", "---"])
        self.gaps = gaps_out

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
                 ("1.5x Luck (R$ 199)", {"LuckMult": 1.5}),
                 ("3x Luck (R$ 499)", {"LuckMult": 3}),
                 ("2x Coins (R$ 199)", {"CoinMult": 2}),
                 ("2x Roll Speed (R$ 249)", {"RevealMult": 0.5}),
                 ("Double Roll + VIP (R$ 799)", {"Rolls": 2, "LuckMult": 1.5, "CoinMult": 1.5}),
                 ("All of them", {"Rolls": 2, "LuckMult": 1.5 * 1.5 * 3, "CoinMult": 2 * 1.5, "RevealMult": 0.5})]
        rows = []
        for name, passes in cases:
            s, _, t, _ = self.journey(self.tuned, max(self.targets["RebirthHours"]) * 1.5, branch_factor=0, passes=passes)
            rows.append([name] + [f"{x:.1f} h" for x in t[:5]] + ["never"] * (5 - len(t[:5])))
        self.table(["Passes", "Rebirth 1", "Rebirth 2", "Rebirth 3", "Rebirth 4", "Rebirth 5"], rows)
        self.p("A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, "
               "so a paying player meets the same walls, sooner.")
        self.p("**Jackpot rolls.** One Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck. "
               "Its DPS against what you'd normally have at your best:")
        rows = []
        for b in self.br_new:
            sim = b["sim"]
            luck = sim.luck(sim.p)
            k = (b["P"] - 1) // 100 + 1
            best = self.best_turret_dps(k, luck, 3000.0)
            j1 = self.best_turret_dps(k, luck * 1000, 1.0)
            j2 = self.best_turret_dps(k, luck * 10000, 1.0)
            rows.append([f"{b['cycle']} rebirths at {where(b['P'])}", num(best), num(j1) + f" ({j1 / best:.1f}x)", num(j2) + f" ({j2 / best:.1f}x)"])
        self.table(["Player", "Best turret of a run (DPS)", "One Jackpot roll", "One Mega Jackpot roll"], rows)

    def best_turret_dps(self, k, luck, rolls):
        lo = Loadout(luck=luck, rolls=rolls, turrets=1)
        boss = self.defence[k].best(lo, 1e300, 1e300)[1]
        return boss

    # --- 8. co-op -------------------------------------------------------------------------------------------------------
    def section_coop(self):
        self.h(2, "8. Co-op presets")
        self.p("In co-op your own dice and upgrades don't count; everyone plays with the world's preset Luck. Next to "
               "it, the Luck the reference player has when they first play that world solo, and when they clear it.")
        rows = []
        for k in range(1, 9):
            w = self.gd.world(k)
            pre = w.get("CoopPreset", {}).get("Luck")
            xs = [x for x in self.s_new.samples if x["world"] == k]
            first = xs[0]["luck"] if xs else None
            clear = next((e["luck"] for e in self.s_new.events if e["event"] == f"clear W{k}"), None)
            rows.append([w["Name"], num(pre) if pre else "", num(first) if first else "", num(clear) if clear else ""])
        self.table(["World", "Co-op preset Luck", "Solo, first run", "Solo, at the clear"], rows)

    # --- all ------------------------------------------------------------------------------------------------------------
    def write(self):
        os.makedirs(OUT_DIR, exist_ok=True)
        self.h(1, "Balance report")
        self.p("Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` "
               "(targets: `tools/balance/targets.json`). How the model works: `MODEL.md`.")
        self.section_journey()
        self.section_monsters()
        self.section_dice()
        self.section_upgrades()
        self.section_damage()
        self.section_items()
        self.section_passes()
        self.section_coop()
        with open(os.path.join(OUT_DIR, "REPORT.md"), "w", encoding="utf-8") as f:
            f.write("\n".join(self.md))
        extra = {"StructureDamageMult": getattr(self, "struct_mult", None), "RollSpeedCosts": getattr(self, "rs_new", None),
                 "Gaps": [(k, a.id, b.id, r) for k, a, b, r in getattr(self, "gaps", [])]}
        with open(os.path.join(HERE, "out", "report_extra.json"), "w", encoding="utf-8") as f:
            json.dump(extra, f, indent=1)


if __name__ == "__main__":
    Report().write()
    print("wrote", os.path.join(OUT_DIR, "REPORT.md"))
