"""Helpers for tuning: the Luck a loadout needs to hold a wave, and wall waves for a Luck."""
import math
from model import Loadout


def hold(sim, world, wave, luck, turrets, rolls=None, dmg_mult=1.0, rate_mult=1.0, mut=1.0, scale=None,
         roll_s=1.45, regular_only=False):
    th_model = sim.threat[world]
    if scale is not None:
        old = th_model.scale
        th_model.scale = scale
    th = th_model.wave(wave)
    if scale is not None:
        th_model.scale = old
    if rolls is None:
        rolls = (sim.gc["Run"]["FirstWaveDelay"] + wave * 65) / roll_s / sim.defence[world].rm.rolls_per_item
    lo = Loadout(luck=luck, rolls=rolls, turrets=turrets, dmg_mult=dmg_mult, rate_mult=rate_mult, mutation_mult=mut)
    horde, boss = sim.defence[world].best(lo, th["avg_hp"], th["boss_hp"] or None)
    cut = sim.cal["MechanicCut"].get(str(world), 1.0)
    horde, boss = horde * cut, boss * cut
    need_h = th["hp_total"] / (th["seconds"] + sim.cal["Slack"])
    need_b = th["boss_hp"] / sim.cal["BossSeconds"] if th["boss_hp"] and not regular_only else 0.0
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
