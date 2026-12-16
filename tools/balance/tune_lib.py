"""Helpers for tuning: the Luck a loadout needs to hold a wave, and wall waves for a Luck."""
import math
from model import Loadout, boss_seconds, slack_seconds


def hold(sim, world, wave, luck, turrets, rolls=None, dmg_mult=1.0, rate_mult=1.0, mut=1.0, scale=None,
         roll_s=1.45, regular_only=False):
    th_model = sim.threat[world]
    if scale is not None:
        old = th_model.scale
        th_model.scale = scale
    th = th_model.wave(wave)
    if scale is not None:
        th_model.scale = old
    if rolls is None:  # the First Round Buff, then rolls while waves are fought (D3; about 65 s a wave with its break)
        rolls = (sim.pre_wave_rolls(roll_s) + wave * sim.live_seconds(65) / roll_s) / sim.defence[world].rm.rolls_per_item
    lo = Loadout(luck=luck, rolls=rolls, turrets=turrets, dmg_mult=dmg_mult, rate_mult=rate_mult, mutation_mult=mut)
    horde, boss = sim.defence[world].best(lo, th["avg_hp"], th["boss_hp"] or None)
    cut = sim.cal["MechanicCut"].get(str(world), 1.0)
    horde, boss = horde * cut, boss * cut
    need_h = th["hp_total"] / (th["seconds"] + slack_seconds(sim.cal))
    need_b = th["boss_hp"] / boss_seconds(sim.cal) if th["boss_hp"] and not regular_only else 0.0
    return need_h / max(horde, 1e-9) + (need_b / max(boss, 1e-9) if need_b else 0.0)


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
