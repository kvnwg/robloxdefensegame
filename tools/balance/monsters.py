"""Monster variety for the balance model (user, 2026-12-18: "also i need more monster variance" and "please balance
accordingly"; plan in docs/design-review/monster-variety/PLAN.md).

What comes at a wave, and how much it takes to kill:
  * acts: a roster entry counts from FirstWave to LastWave (Util.WaveMath ActiveRoster)
  * Swarm packs: a Swarm monster comes in packs, picked Weight / Pack as often, so Weight stays its share of monsters
  * wave twists (Data.WaveTwists): waves 15, 25, ..., 95 bring only some kinds, with the count set so the wave keeps
    a normal wave's monster health (TwistFor, TwistCountMult; what the count's clamp cuts off goes into each
    monster's health, TwistHealthMult)
  * elites (Data.Elites): a few regular monsters from wave 21 on, 4x health and 4x Coins (EliteChance)
  * bosses: one per boss wave, or a pair at 0.6 health each (BossesFor)
  * powers (Data.MonsterPowers): Split adds its copies' health, Heal and Ward add health to the monsters round them,
    Shielded blocks single shots from the front, Burrow skips time in range, Summon calls minions during a boss fight,
    Enrage shortens a boss fight, Tank can't be hit-stopped (D22). Charge, Leap, Explode, Ranged and Slam hit
    structures and players harder: the model has no structure losses yet (task #42), so they are listed, not counted.

Everything here is in the data's own units (an enemy's base Health and CoinReward); model.Threat scales it by the
world's monster strength and Coins. The few numbers the data can't give (how many monsters a healer reaches, ...)
are calibration, `Powers` in calibration.json, first guesses until the play log and the TOOLS "Power log" measure
them. check_monsters.luau compares this mirror with the game's own WaveMath.
"""
from __future__ import annotations

from dataclasses import dataclass, field

# first guesses for what the data can't say (calibration.json "Powers" overrides any of them)
DEFAULT_POWERS = {
    # Shielded: share of single-target shots that meet the shield (monsters walk at your turrets, face first)
    "FrontShare": 0.75,
    # Heal: monsters a healer reaches on a pulse (MaxTargets caps it), pulses it gets off while monsters round it are
    # hurt, and the share of those that are hurt and live long enough to use the heal
    "HealCover": 8, "HealPulses": 3, "HealDamaged": 0.5,
    # Ward: monsters a warder reaches on a pulse, and shields each one uses up (the first, plus refills while the
    # warder lives); a warding boss pulses all fight long: the share of its shields that get used up
    "WardCover": 8, "WardRefills": 1.25, "BossWardUse": 0.8,
    # Burrow: extra health a burrower counts for, for the time in range it skips underground
    "BurrowExtra": 0.25,
    # elites: an Armored elite's shields used up; what a Regenerating elite heals back, as a share of its health
    "ArmoredRefills": 1.0, "RegenExtra": 0.1,
    # Heal and Ward together never add more than this share of the wave's health
    "SupportCap": 1.0,
}

POWER_NAMES = ("Charge", "Leap", "Split", "Explode", "Heal", "Ward", "Shielded", "Tank", "Ranged", "Swarm", "Burrow",
               "Summon", "Enrage", "Slam", "Phase")
# powers that hit structures and players harder: listed per act, not counted (no structure losses in the model yet)
PRESSURE = ("Charge", "Leap", "Explode", "Ranged", "Slam")


@dataclass
class WaveShape:
    """One wave of one world, in base units (Enemies Health and CoinReward), before the world's scaling."""
    wave: int
    twist: dict | None
    count_mult: float                     # x the normal monster count (twist waves)
    twist_health: float                   # x on every regular monster's health on a twist wave (WaveMath.TwistHealthMult)
    mix_scale: float                      # x on every regular monster's health (WaveMath.MixScale)
    mix: list                             # [(enemy, share of monsters)] of the regular monsters, packs counted
    health: float                         # mean base Health of a regular monster (plain: no powers, no elites, no
    #                                       mix scale)
    power_mult: float                     # x on the regular monsters' total health: copies, heal, ward, burrow, elites
    shield: float                         # share of that health that is front-shielded (Shielded)
    nostop: float                         # share of it that can't be hit-stopped (Tank)
    coins: float                          # mean base CoinReward of a regular monster, copies and elites counted
    elite_chance: float
    bosses: list = field(default_factory=list)  # [(enemy, HealthMult)]
    boss_health: float = 0.0              # base boss Health x HealthMult x their copies (boss units), enrage counted
    boss_plain: float = 0.0               # the same without copies and enrage
    boss_shield: float = 0.0              # share of the boss health that is front-shielded
    boss_nostop: float = 0.0              # share of it that can't be hit-stopped (Tank)
    boss_coins: float = 0.0               # base CoinReward of the bosses (boss bounty applied by Threat)
    copy_coins: float = 0.0               # base CoinReward their regular copies pay
    minion_health: float = 0.0            # base Health of the minions the bosses call during the fight (regular units)
    minion_coins: float = 0.0
    parts: dict = field(default_factory=dict)  # what each power adds, for the report: {name: extra share}
    pressure: dict = field(default_factory=dict)  # {power: share of monsters with it}


class MonsterRules:
    def __init__(self, gd, cal):
        raw = gd.raw
        self.gd = gd
        self.P = raw.get("monsterPowers") or {}
        self.T = raw.get("waveTwists") or {}
        self.E = raw.get("elites") or {}
        self.renamed = self.P.get("Renamed") or {}
        self.twists = {t["Id"]: t for t in (self.T.get("List") or [])}
        self.c = dict(DEFAULT_POWERS)
        self.c.update(cal.get("Powers") or {})
        self.boss_seconds = cal["BossSeconds"] * cal.get("HitStopBoss", 1.0)
        self._shapes = {}

    # --- powers --------------------------------------------------------------------------------------------------
    def abilities(self, e):
        out = []
        for a in e.get("Abilities") or []:
            a = self.renamed.get(a, a)
            if a in POWER_NAMES and a not in out:
                out.append(a)
        return out

    def has(self, e, name):
        return name in self.abilities(e)

    def power(self, e, name):
        """A monster's numbers for a power: the defaults, its own Power.<name>, then (bosses) the Boss tables."""
        base = self.P.get(name) or {}
        own = (e.get("Power") or {}).get(name) or {}
        out = {k: v for k, v in base.items() if k != "Boss"}
        out.update({k: v for k, v in own.items() if k != "Boss"})
        if e.get("IsBoss"):
            out.update(base.get("Boss") or {})
            out.update(own.get("Boss") or {})
        return out

    def enemy(self, eid):
        return self.gd.enemies[eid]

    def minions(self, e, name):
        m = self.power(e, name).get("Minion")
        if not m:
            return []
        return [self.enemy(i) for i in (m if isinstance(m, list) else [m])]

    def pack(self, e):
        if not self.has(e, "Swarm"):
            return 1.0
        p = self.power(e, "Swarm").get("Pack")
        if not p:
            return 1.0
        lo = max(1, int(p[0]))
        hi = max(lo, int(p[1] if len(p) > 1 else lo))
        return (lo + hi) / 2

    def split_factor(self, e, depth=0):
        """Health of a monster and all it splits into, over its own max health (copies get HealthFrac of their
        parent's max health; a copy of itself never splits again)."""
        if depth > 5 or not self.has(e, "Split"):
            return 1.0
        sp = self.power(e, "Split")
        kids = self.minions(e, "Split")
        child = sum(self.split_factor(k, depth + 1) for k in kids) / len(kids) if kids else 1.0
        return 1 + sp.get("Count", 2) * sp.get("HealthFrac", 0.35) * child

    def copy_coins(self, e, depth=0):
        """Base Coins the copies of one kill pay (CoinFrac of their own Coins, and their copies' in turn), in regular
        units (copies are never bosses)."""
        if depth > 5 or not self.has(e, "Split"):
            return 0.0
        sp = self.power(e, "Split")
        kids = self.minions(e, "Split") or [dict(e, IsBoss=False, Abilities=[])]
        frac = sp.get("CoinFrac", 0.3)
        each = sum(frac * k["CoinReward"] + self.copy_coins(k, depth + 1) for k in kids) / len(kids)
        return sp.get("Count", 2) * each

    def enrage_factor(self, e):
        """Share of a boss fight's time left when it enrages under Below health and speeds up by SpeedMult."""
        if not self.has(e, "Enrage"):
            return 1.0
        en = self.power(e, "Enrage")
        below = en.get("Below", 0.5)
        return (1 - below) + below / en.get("SpeedMult", 1.0)

    def shield_mult(self):
        """Health a front-shielded monster counts for against single shots: 1 / (1 - Block x FrontShare)."""
        block = (self.P.get("Shielded") or {}).get("Block", 0.6)
        return 1 / max(0.05, 1 - block * self.c["FrontShare"])

    # --- acts, twists, elites, bosses (Util.WaveMath) ------------------------------------------------------------
    def _collect(self, world, wave, ignore_last):
        out = []
        for r in world["Roster"]:
            e = self.gd.enemies.get(r["EnemyId"])
            last = r.get("LastWave")
            if e and not e.get("Minion") and r.get("FirstWave", 1) <= wave and (ignore_last or last is None or wave <= last):
                out.append(r)
        return out

    def active(self, world, wave):
        """Roster entries in play at a wave (FirstWave <= wave <= LastWave), as WaveMath.ActiveRoster: a gap in the
        data falls back to every entry started by then, else the first's."""
        out = self._collect(world, wave, False) or self._collect(world, wave, True)
        if not out and world["Roster"]:
            out = self._collect(world, world["Roster"][0].get("FirstWave", 1), True)
        return out

    def matches(self, e, picks):
        """A monster a twist picks (WaveMath fits): any of its rules (Flying, MinSpeed, one of the Abilities) fits."""
        if picks is None:
            return True
        if "Flying" in picks and bool(e.get("Flying")) == bool(picks["Flying"]):
            return True
        if picks.get("MinSpeed") and (e.get("Speed") or 0) >= picks["MinSpeed"]:
            return True
        if picks.get("Abilities") and set(self.abilities(e)).intersection(picks["Abilities"]):
            return True
        return False

    def _groups(self, world, wave, twist):
        """(main, extra) roster entries a wave picks from (WaveMath mix): the act, or a twist's part of it (main None
        when no monster of the act fits its Picks)."""
        act = self.active(world, wave)
        if not (twist and (twist.get("Picks") is not None or twist.get("Extra"))):
            return act, []
        main = [r for r in act if self.matches(self.enemy(r["EnemyId"]), twist.get("Picks"))]
        extra = [r for r in act if twist.get("Extra") and self.matches(self.enemy(r["EnemyId"]), twist["Extra"])]
        return (main or None), extra

    def twist_fits(self, world, wave, t):
        """WaveMath.TwistFits: its kind of monster is in the act, and an elite wave needs Elites.From."""
        if t.get("EliteChance") is not None and wave < (self.E or {}).get("From", 0):
            return False
        return self._groups(world, wave, t)[0] is not None

    def is_boss_wave(self, world, wave):
        every = world["Waves"]["BossEvery"]
        return wave > 0 and wave % every == 0

    def twist_for(self, world, wave):
        """The twist of a wave: waves Offset, Offset + Every, ... take the next twist of the world's list (never a
        boss wave, none before From); one with no monster of its kind in the act passes to the next in the list."""
        T = self.T
        if not T:
            return None
        off, every = T.get("Offset", 5), T.get("Every", 10)
        if wave < max(off, T.get("From") or 0) or (wave - off) % every != 0 or self.is_boss_wave(world, wave):
            return None
        order = world.get("Twists") or T.get("Order") or []
        if not order:
            return None
        k = (wave - off) // every
        for i in range(len(order)):
            t = self.twists.get(order[(k + i) % len(order)])
            if t and self.twist_fits(world, wave, t):
                return t
        return None

    def elite_chance(self, wave, twist=None):
        if twist and twist.get("EliteChance") is not None:
            return twist["EliteChance"]
        E = self.E
        if not E or wave < E.get("From", 1e9):
            return 0.0
        span = max(1, 100 - E["From"])
        x = min(1.0, (wave - E["From"]) / span)
        return E["ChanceFrom"] + (E["ChanceTo"] - E["ChanceFrom"]) * x

    def mix(self, world, wave, twist=None):
        """[(enemy, share of the monsters that come)] for the regular monsters of a wave, as WaveMath.MixShares:
        Weight is a monster's share (a Swarm monster is picked Weight / Pack as often and brings its pack); a twist's
        Extra brings Extra.Share of the picks."""
        main, extra = self._groups(world, wave, twist)
        if main is None:  # (TwistFor never picks such a twist)
            main, extra = self.active(world, wave), []
        s = min(1.0, max(0.0, (twist.get("Extra") or {}).get("Share", 0))) if (twist and extra) else 0.0
        per, order = {}, []
        for group, p in ((main, 1 - s), (extra, s)):
            pw = sum(r.get("Weight", 1) / self.pack(self.enemy(r["EnemyId"])) for r in group)
            if p <= 0 or pw <= 0:
                continue
            for r in group:
                if r["EnemyId"] not in per:
                    per[r["EnemyId"]] = 0.0
                    order.append(r["EnemyId"])
                per[r["EnemyId"]] += p * r.get("Weight", 1) / pw  # monsters of it per pick
        tot = sum(per.values())
        return [(self.enemy(eid), per[eid] / tot) for eid in order] if tot > 0 else []

    def elite_health(self):
        """An elite's health over a plain monster's, its kind's own shield or regeneration counted."""
        E = self.E
        if not E:
            return 1.0
        kinds = E.get("List") or []
        tot = sum(k.get("Weight", 1) for k in kinds) or 1
        mean = 0.0
        for k in kinds:
            f = 1.0
            if k.get("WardFrac"):
                f += k["WardFrac"] * self.c["ArmoredRefills"]
            if k.get("Frac"):
                f += self.c["RegenExtra"]
            mean += k.get("Weight", 1) * f / tot
        return E.get("HealthMult", 1) * mean

    def mix_health(self, world, wave, twist=None):
        """WaveMath.MixHealth: the base health one monster of a mix brings, its copies (SplitFactor) and the elites
        (with the mix's elite chance) counted."""
        HM = (self.E or {}).get("HealthMult", 1)
        m = self.mix(world, wave, twist)
        return sum(e["Health"] * self.split_factor(e) * s for e, s in m) \
            * (1 + self.elite_chance(wave, twist) * (HM - 1))

    def mix_scale(self, world, wave):
        """WaveMath.MixScale: regular monsters' health x this, so after Waves.MixFrom a wave brings the health of
        that wave's cast, whatever monsters make it up (1 up to MixFrom, and without MixFrom)."""
        frm = world["Waves"].get("MixFrom")
        if not frm or wave <= frm:
            return 1.0
        key = ("scale", world["Order"], wave)
        if key not in self._shapes:
            self._shapes[key] = self.mix_health(world, frm) / max(self.mix_health(world, wave), 1e-9)
        return self._shapes[key]

    def raw_count_mult(self, world, wave, twist):
        """HpMult x the normal mix's MixHealth over the twist mix's: the count that keeps a twist wave's health."""
        if not twist:
            return 1.0
        normal = self.mix_health(world, wave)
        tw = self.mix_health(world, wave, twist)
        if not (normal and tw > 0):
            return 1.0
        return self.T.get("HpMult", 1) * normal / tw

    def count_mult(self, world, wave, twist):
        """WaveMath.TwistCountMult: a twist wave's count over the normal count, the raw count rule within
        MinCountMult..MaxCountMult."""
        if not twist:
            return 1.0
        T = self.T
        m = self.raw_count_mult(world, wave, twist)
        return min(T.get("MaxCountMult", 2), max(T.get("MinCountMult", 0.3), m))

    def twist_health(self, world, wave, twist):
        """WaveMath.TwistHealthMult: what the count's clamp cut off, on each regular monster's health (1 unless
        clamped)."""
        if not twist:
            return 1.0
        return self.raw_count_mult(world, wave, twist) / self.count_mult(world, wave, twist)

    def bosses(self, world, wave):
        """[(enemy, HealthMult)] of a boss wave: the entry that lists the wave, else the last one started before."""
        if not self.is_boss_wave(world, wave):
            return []
        fallback = []
        for b in world["Bosses"]:
            ids = b.get("EnemyIds") or [b["EnemyId"]]
            entry = [(self.enemy(i), b.get("HealthMult", 1)) for i in ids]
            if wave in b["Waves"]:
                return entry
            if b["Waves"][0] <= wave:
                fallback = entry
        return fallback

    # --- one wave ------------------------------------------------------------------------------------------------
    def shape(self, world, wave, plain=False):
        """WaveShape of a wave. plain: the same wave as if it had no twist (for comparing; not cached)."""
        key = (world["Order"], wave)
        if not plain and key in self._shapes:
            return self._shapes[key]
        c = self.c
        twist = None if plain else self.twist_for(world, wave)
        mix = self.mix(world, wave, twist)
        chance = self.elite_chance(wave, twist)
        health = sum(e["Health"] * s for e, s in mix)
        # health each monster brings, copies included; shielded, unstoppable and burrowing shares of it
        eff, shield, nostop, burrow = 0.0, 0.0, 0.0, 0.0
        coins = 0.0
        heal_share = ward_share = 0.0
        pressure = {}
        for e, s in mix:
            h = e["Health"] * self.split_factor(e)
            eff += s * h
            if self.has(e, "Shielded"):
                shield += s * h
            if self.has(e, "Tank") and (self.P.get("Tank") or {}).get("NoStop", True):
                nostop += s * h
            if self.has(e, "Burrow"):
                burrow += s * h
            if self.has(e, "Heal"):
                heal_share += s
            if self.has(e, "Ward"):
                ward_share += s
            coins += s * (e["CoinReward"] + self.copy_coins(e))
            for pw in PRESSURE:
                if self.has(e, pw):
                    pressure[pw] = pressure.get(pw, 0.0) + s
        split_extra = eff / health - 1 if health else 0.0
        # Heal and Ward: health they add to the monsters round them, as shares of the average monster's
        hp_ = self.P.get("Heal") or {}
        wp = self.P.get("Ward") or {}
        # (each monster can only hold one shield, and heals only help the hurt: coverage of the wave at most 1)
        heal_cover = min(1.0, heal_share * min(hp_.get("MaxTargets", 12), c["HealCover"]))
        ward_cover = min(1.0, ward_share * (min(wp.get("MaxTargets", 8), c["WardCover"]) + (1 if wp.get("Self") else 0)))
        heal_extra = heal_cover * c["HealPulses"] * hp_.get("Frac", 0.08) * c["HealDamaged"]
        ward_extra = ward_cover * wp.get("Frac", 0.4) * c["WardRefills"]
        support = min(c["SupportCap"], heal_extra + ward_extra)
        burrow_extra = c["BurrowExtra"] * burrow / eff if eff else 0.0
        elite_extra = chance * (self.elite_health() - 1)
        power_mult = (eff / health if health else 1.0) * (1 + support) * (1 + burrow_extra) * (1 + elite_extra)
        E = self.E or {}
        coins *= 1 + chance * (E.get("CoinMult", 1) - 1)
        sh = WaveShape(
            wave=wave, twist=twist, count_mult=self.count_mult(world, wave, twist),
            twist_health=self.twist_health(world, wave, twist),
            mix_scale=self.mix_scale(world, wave), mix=mix, health=health,
            power_mult=power_mult, shield=shield / eff if eff else 0.0, nostop=nostop / eff if eff else 0.0,
            coins=coins, elite_chance=chance,
            parts={"Split": split_extra, "Heal": heal_extra if support else 0.0, "Ward": ward_extra if support else 0.0,
                   "Burrow": burrow_extra, "Elites": elite_extra},
            pressure=pressure,
        )
        # bosses
        T = self.boss_seconds
        for b, hm in self.bosses(world, wave):
            sh.bosses.append((b, hm))
            plain = b["Health"] * hm
            sh.boss_plain += plain
            full = plain * self.split_factor(b) / self.enrage_factor(b)
            sh.boss_health += full
            if self.has(b, "Shielded"):
                sh.boss_shield += full
            if self.has(b, "Tank") and (self.P.get("Tank") or {}).get("NoStop", True):
                sh.boss_nostop += full
            sh.boss_coins += b["CoinReward"]
            sh.copy_coins += self.copy_coins(b)
            if self.has(b, "Summon"):
                su = self.power(b, "Summon")
                kids = self.minions(b, "Summon")
                if kids:
                    n = T / su.get("Every", 9) * su.get("Count", 4)
                    each = sum(k["Health"] * self.split_factor(k) for k in kids) / len(kids)
                    sh.minion_health += n * each
                    sh.minion_coins += n * su.get("CoinFrac", 0.5) * sum(k["CoinReward"] for k in kids) / len(kids)
            # a boss that heals or wards the monsters round it: every pulse of the fight adds Frac of an average
            # monster's health to each monster it reaches, as far as they use it (hurt ones a heal, all a shield)
            for name, cover_key, use in (("Heal", "HealCover", c["HealDamaged"]), ("Ward", "WardCover", c["BossWardUse"])):
                if self.has(b, name):
                    pw = self.power(b, name)
                    pulses = T / pw.get("Every", 6)
                    sh.minion_health += pulses * min(pw.get("MaxTargets", 8), c[cover_key]) * pw.get("Frac", 0.1) \
                        * use * health
        if sh.boss_health:
            sh.boss_shield /= sh.boss_health
            sh.boss_nostop /= sh.boss_health
        if not plain:
            self._shapes[key] = sh
        return sh


# ---------------------------------------------------------------------------------------------------------------------
# Check against the game: python3 tools/balance/monsters.py --check
# ---------------------------------------------------------------------------------------------------------------------
def check(lune=None):
    """Runs check_monsters.luau (the game's WaveMath, with Lune) and compares every wave of worlds 1-5 with this
    mirror: the cast and its shares, MixHealth, MixScale, the twist and its count and health, elites, the bosses and
    every monster's SplitFactor. Prints the differences; returns how many there are."""
    import json
    import os
    import shutil
    import subprocess
    import model

    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.dirname(os.path.dirname(here))
    lune = lune or os.environ.get("LUNE") or shutil.which("lune") or "lune"
    raw = subprocess.run([lune, "run", "tools/balance/check_monsters.luau"], cwd=root, capture_output=True, text=True,
                         check=True).stdout
    game = json.loads(raw[raw.index("{"):])
    gd = model.GameData()
    mr = MonsterRules(gd, model.load_calibration())
    bad = []

    def near(a, b, tol=1e-6):
        return abs(a - b) <= tol * max(1.0, abs(a), abs(b))

    for eid, f in game["split"].items():
        if eid in gd.enemies and not near(mr.split_factor(gd.enemies[eid]), f):
            bad.append(f"SplitFactor {eid}: model {mr.split_factor(gd.enemies[eid]):.6g}, game {f:.6g}")
    for world in gd.worlds[:5]:
        waves = game["worlds"].get(world["Id"]) or {}
        for key, g in (waves.items() if isinstance(waves, dict) else enumerate(waves, start=1)):
            wave = int(key)
            sh = mr.shape(world, wave)
            tw = sh.twist["Id"] if sh.twist else False
            where = f"{world['Id']} wave {wave}"
            if tw != g["twist"]:
                bad.append(f"{where}: twist model {tw}, game {g['twist']}")
                continue
            m = {e["Id"]: s for e, s in sh.mix}
            if set(m) != set(g["mix"]) or any(not near(m[k], g["mix"][k]) for k in m):
                bad.append(f"{where}: mix model {m}, game {g['mix']}")
            checks = (("MixHealth", mr.mix_health(world, wave), g["mixHealth"]),
                      ("MixScale", sh.mix_scale, g["mixScale"]),
                      ("TwistCountMult", sh.count_mult, g["countMult"]),
                      ("EliteChance", sh.elite_chance, g["eliteChance"]))
            for name, a, b in checks:
                if b is not None and not near(a, b):
                    bad.append(f"{where}: {name} model {a:.6g}, game {b:.6g}")
            if g["twistHealth"] is not False and not near(sh.twist_health, g["twistHealth"]):
                bad.append(f"{where}: TwistHealthMult model {sh.twist_health:.6g}, game {g['twistHealth']:.6g}")
            bm = [[e["Id"], hm] for e, hm in sh.bosses]
            if bm != [list(x) for x in g["bosses"]]:
                bad.append(f"{where}: bosses model {bm}, game {g['bosses']}")
    no_th = all(w.get("twistHealth") is False for ws in game["worlds"].values()
                for w in (ws.values() if isinstance(ws, dict) else ws))
    for line in bad[:60]:
        print(line)
    print(f"{len(bad)} difference(s) between monsters.py and the game's WaveMath"
          + (" (the game has no TwistHealthMult yet: not compared)" if no_th else ""))
    return len(bad)


if __name__ == "__main__":
    import sys
    if "--check" in sys.argv:
        sys.exit(1 if check() else 0)
    print("python3 tools/balance/monsters.py --check   compares this mirror with the game's WaveMath (needs Lune)")
