"""What combos are worth to a player who doesn't plan them (GameConfig.Combos; docs/design-review/castle/COMBOS.md; MODEL.md
"Combos"). Their best turrets are what they are; when two of them happen to fit, one brings a coat (fire, water, cold) and the
other sets it off. chance(...) plays that many times over: rolls, picks the best ones as EQUIP BEST does, looks who fits whom;
and how much somebody gets who puts the team together for it.

  python3 tools/balance/combos.py      by chance, on the waves the reference player only just holds
"""
import math
import random

# Who brings a coat (COMBOS.md part 1; the special rooms, which bring some too, come on top once they are in the game)
BRINGS = {
    "Burning": {"GiantToaster", "HotPotato", "DiscoBall", "BabyVolcano", "PartyCake", "DragonEgg"},
    "Wet": {"GiantBathtub", "LandWhale"},
    "Frosted": {"SnowballRoller", "SnowGlobe", "WeatherJar"},
}
# one combo that works for a turret, two of them: times as strong (combo_bench.luau: 1.15 to 1.34 a pair; the purse caps two at 1.6)
WORTH = {0: 1.0, 1: 1.27, 2: 1.5}


def sets_off(turret):
    """The coats this turret sets off, from its line in Data.Combos.Turrets."""
    hits = turret.get("Hits")
    kinds = set(hits.values()) if isinstance(hits, dict) else {hits}
    out = set()
    if "Heavy" in kinds:
        out.add("Frosted")
    if "Wind" in kinds or turret.get("Food") or turret.get("Throws"):
        out.add("Burning")
    return out


def table(gd):
    return {k: sets_off(v) | ({"Wet"} if k == "WeatherJar" else set()) for k, v in gd.raw["combos"]["Turrets"].items()}


def worth(team, off):
    """team: [(id, dps)]: how much stronger the whole of it is for what fits in it."""
    total = got = 0.0
    for i, (tid, dps) in enumerate(team):
        n = sum(1 for coat in off.get(tid, ()) if any(o in BRINGS[coat] for j, (o, _) in enumerate(team) if j != i and o != tid))
        total += dps
        got += dps * WORTH[min(n, 2)]
    return got / total if total > 0 else 1.0


def fits(ids, off):
    """Does any of them set off what another brings?"""
    return any(o in BRINGS[coat] and o != tid for tid in set(ids) for coat in off.get(tid, ()) for o in ids)


def planned(have, off, turrets):
    """The best team out of what one has, for somebody who plans it: have = [(dps, id)], best first."""
    best = [(tid, v) for v, tid in have[:turrets]]
    top = sum(v for _, v in best) * worth(best, off)
    coats = list(BRINGS)
    for mask in range(1, 1 << len(coats)):
        want = [c for i, c in enumerate(coats) if mask >> i & 1]
        team = []
        for c in want:  # the best that brings it
            got = next(((tid, v) for v, tid in have if tid in BRINGS[c]), None)
            if got and got not in team:
                team.append(got)
        fits = sorted(have, key=lambda e: -e[0] * WORTH[min(2, sum(c in off.get(e[1], ()) and e[1] not in BRINGS[c] for c in want))])
        rest = list(team)
        for v, tid in fits:
            if len(team) >= turrets:
                break
            if (tid, v) in rest:
                rest.remove((tid, v))
            else:
                team.append((tid, v))
        got = sum(v for _, v in team) * worth(team, off)
        if len(team) <= turrets and got > top:
            top = got
    return top


def chance(outs, off, turrets, rolls, value, n=300, seed=1):
    """outs: Defence.outcomes; value(item, mutation) -> its DPS there. Over n players, how much stronger combos make them: those
    who place their strongest turrets, those who plan their team (against the same strongest turrets without combos)."""
    rnd = random.Random(seed)
    ladder = sorted(((value(it, mm), it.id, p) for it, mm, p in outs), reverse=True)
    luck_, plan, seen, could = 0.0, 0.0, 0, 0
    for _ in range(n):
        have = []
        for v, tid, p in ladder:  # (so many of it they have: Poisson, as few as fit)
            lam, k = p * rolls, 0
            if lam > 50:
                k = turrets
            else:
                u, left = rnd.random(), math.exp(-lam)
                acc = left
                while u > acc and k < turrets:
                    k += 1
                    left *= lam / k
                    acc += left
            have += [(v, tid)] * k
            if len(have) >= turrets * 12:
                break
        best = [(tid, v) for v, tid in have[:turrets]]
        plain = sum(v for _, v in best)
        luck_ += worth(best, off)
        plan += planned(have, off, turrets) / plain
        seen += fits([tid for tid, _ in best], off)
        could += fits([tid for _, tid in have], off)
    return luck_ / n, plan / n, seen / n, could / n


def journey(s, n=300):
    """Plays the simulation s and looks at the waves it only just holds or just loses: one entry each with what combos are
    worth there: Chance (who places their strongest turrets), Plan, Works (share of the players for whom one works), Could."""
    from model import turret_output
    off, out = table(s.gd), []
    real = s.wave_check

    def check(p, world, wave, rolls, bosses=True):
        got = real(p, world, wave, rolls, bosses)
        if 0.6 < got[1] < 1.3 and wave % 10 in (4, 9):
            out.append((dict(Rebirths=p.rebirths, World=world, Wave=wave, T=s.t, Turrets=s.turret_cap(p, wave)), rolls, got[5], s.dmg_mult(p), s.mutation_mult(p), got[2]))
        return got

    s.wave_check = check
    s.run()
    s.wave_check = real
    for w, rolls, luck, dm, mm, th in out:
        d = s.defence[w["World"]]
        w["Chance"], w["Plan"], w["Works"], w["Could"] = chance(
            d.outcomes(luck, mm)[0], off, w["Turrets"], rolls,
            lambda it, m: turret_output(it, m * d.trait * dm, th["avg_hp"], s.cal, th["crowd"], th["shield"], th["boss_shield"], d.shield_mult,
                                        1.0, th["pile"])[1], n)
    return [w for w, *_ in out]


def by_turrets(waves):
    """[(turrets, waves, {key: (mean, least, most)})]"""
    out = []
    for cap in sorted({w["Turrets"] for w in waves}):
        v = [w for w in waves if w["Turrets"] == cap]
        out.append((cap, len(v), {k: (sum(w[k] for w in v) / len(v), min(w[k] for w in v), max(w[k] for w in v))
                                  for k in ("Chance", "Plan", "Works", "Could")}))
    return out


def main():
    from model import GameData
    from sim import Policy, Sim, hours
    waves = journey(Sim(GameData(), policy=Policy(max_hours=60, max_rebirths=6)))
    for w in waves:
        print(f"{w['Rebirths']} rebirths, world {w['World']} wave {w['Wave']:3d}, {hours(w['T']):5.1f} h, {w['Turrets']} turrets: x{w['Chance']:.3f} by "
              f"chance, x{w['Plan']:.3f} planned; one works for {w['Works']:.0%}, could for {w['Could']:.0%}")
    for cap, n, v in by_turrets(waves):
        print(f"{cap} turrets, {n} waves: by chance x{v['Chance'][0]:.3f} ({v['Chance'][1]:.3f} to {v['Chance'][2]:.3f}), planned x{v['Plan'][0]:.3f} "
              f"({v['Plan'][1]:.3f} to {v['Plan'][2]:.3f}); a combo works for {v['Works'][0]:.0%} of the players, could for {v['Could'][0]:.0%}")


if __name__ == "__main__":
    main()
