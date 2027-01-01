"""Helpers for tuning: the Luck a loadout needs to hold a wave, wall waves for a Luck, and one turret alone."""
import math
from model import Loadout, turret_output, wave_load, wave_needs

TIERS = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite"]


def hold(sim, world, wave, luck, turrets, rolls=None, dmg_mult=1.0, rate_mult=1.0, mut=1.0, scale=None,
         roll_s=1.45, regular_only=False):
    th_model = sim.threat[world]
    if scale is not None:
        old = th_model.scale
        th_model.scale = scale
    th = th_model.wave(wave)
    if scale is not None:
        th_model.scale = old
    if rolls is None:  # the First Round Buff, then rolls while waves are fought (D3; about 65 s a wave with its break, longer behind a castle)
        each = th["castle"]["Hold"] if th["castle"] else 65
        rolls = (sim.pre_wave_rolls(roll_s) + wave * sim.live_seconds(each) / roll_s) / sim.defence[world].rm.rolls_per_item
    lo = Loadout(luck=luck, rolls=rolls, turrets=turrets, dmg_mult=dmg_mult, rate_mult=rate_mult, mutation_mult=mut)
    horde, boss = sim.defence[world].best(lo, th["avg_hp"], th["boss_hp"] or None, th["shield"], th["boss_shield"],
                                          th["crowd"], th["pile"])
    cut = sim.cal["MechanicCut"].get(str(world), 1.0)
    load = wave_load(th, horde * cut, boss * cut, sim.cal, bosses=not regular_only)
    dn = sim.daynight.get(world)
    if dn and dn[2] > 0:  # the night share of the day, as Sim.wave_check counts it (2026-12-18)
        hm, sm, share = dn
        hn, bn = sim.defence[world].best(lo, th["avg_hp"] * hm, ((th["boss_hp"] or 0) * hm) or None, th["shield"],
                                         th["boss_shield"], th["crowd"], th["pile"])
        night = wave_load(th, hn * cut, bn * cut, sim.cal, night=hm, bosses=not regular_only, speed=sm)
        load = (1 - share) * load + share * night
    return load


def luck_needed(sim, world, wave, turrets, **kw):
    """Smallest Luck (log-bisection) that holds the wave; inf if even 1e30 can't."""
    lo, hi = -1.0, 30.0
    if hold(sim, world, wave, 10 ** hi, turrets, **kw) > 1:
        return math.inf
    if hold(sim, world, wave, 10 ** lo, turrets, **kw) <= 1:
        return 10 ** lo
    for _ in range(40):
        mid = (lo + hi) / 2
        if hold(sim, world, wave, 10 ** mid, turrets, **kw) <= 1:
            hi = mid
        else:
            lo = mid
    return 10 ** hi


def wall(sim, world, luck, turrets, **kw):
    """Last wave a fresh run holds at this Luck (0..100)."""
    last = 0
    for w in range(1, 101):
        if hold(sim, world, w, luck, turrets, **kw) > 1:
            return last
        last = w
    return last


NICE = (1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 7.5, 8)


def nice(x):
    """Round to a shop-friendly price: 1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 7.5 or 8 x a power of 10 (nearest in log)."""
    if x <= 0:
        return 0.0
    e = math.floor(math.log10(x))
    best = min((m * 10 ** k for k in (e - 1, e, e + 1) for m in NICE), key=lambda v: abs(math.log(v / x)))
    return float(round(best, 6))


def nice_up(x):
    """The next shop-friendly number at or above x."""
    if x <= 0 or not math.isfinite(x):
        return x
    e = math.floor(math.log10(x))
    return float(min(m * 10 ** k for k in (e, e + 1) for m in NICE if m * 10 ** k >= x * (1 - 1e-9)))


def defence_factor(gd, branch, n):
    """Defence gain of upgrade hex n (1-based) of a branch, as the DPS factor of your best turrets
    (defence ~ (Luck x rolls)^0.497, from the item data)."""
    b = gd.tree[branch]
    before = sum(h["Value"] for h in b["Hexes"][: n - 1])
    v = b["Hexes"][n - 1]["Value"]
    if branch == "Luck":
        return ((1 + before + v) / (1 + before)) ** 0.497
    if branch == "RollSpeed":
        base, gap = gd.gc["Reveal"]["BaseSeconds"], gd.gc["AutoRoll"]["GapSeconds"]
        lo = b.get("MinMultiplier", 0.3)
        t0 = base * max(lo, 1 - before) + gap
        t1 = base * max(lo, 1 - before - v) + gap
        return (t0 / t1) ** 0.497
    if branch == "TurretDamage":
        return (1 + before + v) / (1 + before)
    return None


def roll_speed_proposal(gd, factor=1.5):
    """Roll Speed hexes priced from the Luck hex in the same place: the same Coins per +10% defence (fair), then
    x factor because faster rolls also feel better, rounded to a shop-friendly number. Returns (fair, proposed)."""
    luck = gd.tree["Luck"]["Hexes"]
    rs = gd.tree["RollSpeed"]["Hexes"]
    yard = [hx["Cost"] * math.log(1.1) / math.log(defence_factor(gd, "Luck", n)) for n, hx in enumerate(luck, start=1)]
    fair, new = [], []
    for n, _ in enumerate(rs, start=1):
        f = defence_factor(gd, "RollSpeed", n)
        x = yard[min(n - 1, len(yard) - 1)] * math.log(f) / math.log(1.1)
        fair.append(x)
        new.append(nice(factor * x))
    return fair, new


# --- one turret alone (targets SoloClear; user, 2026-12-18: "the divine to infinite turrets should be able to solo
# clear") ------------------------------------------------------------------------------------------------------------
def solo_turrets(gd, world, from_tier="Divine"):
    """The turrets you can roll in a world (its pool, world exclusives included), from a tier up."""
    lo = TIERS.index(from_tier)
    return [i for i in gd.pool(world) if i.category == "Turret" and TIERS.index(i.rarity) >= lo]


def night_mult(gd, world):
    """Monster health at night in a world (Grasslands' day and night), the worst case of a wave."""
    return ((gd.world(world).get("Mechanics") or {}).get("DayNight") or {}).get("NightEnemyHealthMult", 1.0)


def night_speed(gd, world):
    """How much faster monsters walk at night in a world (they spend less time under fire on the way in)."""
    return ((gd.world(world).get("Mechanics") or {}).get("DayNight") or {}).get("NightEnemySpeedMult", 1.0)


def solo_load(sim, world, item, wave, scale=None, night=1.0):
    """(horde load, boss load) of one turret alone against a wave: as hold() measures a defence, for this turret with
    no mutation, no DPS trait, no upgrades and no rebirth. A wave holds when the two add up to 1 or less."""
    th_model = sim.threat[world]
    old = th_model.scale
    if scale is not None:
        th_model.scale = scale
    try:
        th = th_model.wave(wave)
    finally:
        th_model.scale = old
    cut = sim.cal["MechanicCut"].get(str(world), 1.0)
    _, horde, boss = turret_output(item, 1.0, th["avg_hp"] * night, sim.cal, th["crowd"], th["shield"], th["boss_shield"],
                                   sim.defence[world].shield_mult, pile=th["pile"])
    horde, boss = horde * cut, boss * cut
    # at night monsters also walk in faster (NightEnemySpeedMult), since 2026-12-18
    speed = night_speed(sim.gd, world) if night > 1.0 else 1.0
    need_h, need_b = wave_needs(th, sim.cal, night, speed=speed)
    return need_h / max(horde, 1e-9), (need_b / max(boss, 1e-9) if need_b else 0.0)


def solo_worst(sim, world, items, scale=None, waves=range(1, 101), night=1.0):
    """The hardest (turret, wave) for one turret alone: (load, wave, item, horde load, boss load), load = horde + boss."""
    worst = (0.0, None, None, 0.0, 0.0)
    for it in items:
        for w in waves:
            h, b = solo_load(sim, world, it, w, scale, night)
            if h + b > worst[0]:
                worst = (h + b, w, it, h, b)
    return worst
