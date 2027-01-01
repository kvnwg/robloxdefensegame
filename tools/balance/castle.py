"""What a castle is worth in the model (GameConfig.Castle; docs/design-review/castle/BUILD.md Part F; MODEL.md "Castles").

Tough: what a wall takes = Tough.Base x N ^ Exponent (x Rare from Legendary on) of the best structure rolled in the run, x what
its mutation and trait do to its health (Util.CastleTough, CastleState.ToughOf). Hit: what a monster of the wave does to it (WaveMath.StructureDamage). Tough / Hit =
how many hits a wall takes; how much longer the defence then has comes from castle_wave.luau.

  python3 tools/balance/castle.py      the waves the reference player only just holds, and how many hits a wall takes there
"""
import math


def trait_health(gd):
    """[(health factor, probability)] of a structure's trait (RollMath.RollTrait)."""
    ts = [t for t in gd.traits if "Structure" in t["AppliesTo"]]
    tot = sum(t["Weight"] for t in ts)
    out = {}
    for t in ts:
        h = (t.get("Modifiers") or {}).get("Health", 1)
        out[h] = out.get(h, 0) + t["Weight"] / tot
    return sorted(out.items())


def tough_ladder(defence, luck, mutation_mult=1.0):
    """[(toughness, probability per item roll)], best first."""
    key = ("tough", round(math.log10(max(luck, 1e-9)), 3), round(mutation_mult, 3))
    got = defence._cache.get(key)
    if got is None:
        gd, rm = defence.gd, defence.rm
        c = gd.gc["Castle"]["Tough"]
        P = rm.item_probs(luck)
        muts, traits = rm.mutation_probs(mutation_mult), trait_health(gd)
        got = sorted(((c["Base"] * it.chance ** c["Exponent"] * (c.get("Rare", 1) if it.chance > c.get("RareFrom", math.inf) else 1) * mm * th, P[i] * pm * pt)
                      for i, it in enumerate(rm.pool) if it.category == "Structure" and P[i] > 0
                      for mm, pm in muts for th, pt in traits), reverse=True)
        defence._cache[key] = got
    return got


def tough(defence, luck, rolls, mutation_mult=1.0, q=0.5):
    """The castle's toughness after so many item rolls: q = 0.5 the middle player, 0.1 an unlucky one (one in ten has less)."""
    want, acc = -math.log(q), 0.0
    start = defence.gd.gc["Castle"]["Tough"]["Start"]
    for value, p in tough_ladder(defence, luck, mutation_mult):
        acc += p * rolls
        if acc >= want:  # (e^-acc of the players haven't rolled this or better)
            return max(value, start)
    return start


def structure_hit(threat, wave, boss=False, mult=None):
    """WaveMath.StructureDamage of the wave's monsters, on average (boss: its bosses together). mult: another
    Combat.StructureDamageMult than the data's."""
    gc = threat.gd.gc
    W = threat.w["Waves"]
    if boss:
        cast = [(e, 1.0) for e, _ in threat.bosses(wave)]
        horde = 1.0
    else:
        cast, horde = threat.roster(wave), gc["Horde"].get("DamageMult", 1)
    base = sum(e["Damage"] * f for e, f in cast) * gc["EnemyDamageMult"] * horde
    if mult is None:
        mult = (gc.get("Combat") or {}).get("StructureDamageMult", 1)
    return max(base * threat.strength(wave) * mult, base * W["DamageGrowthPerWave"] ** (wave - 1))


def frontier(s, low=0.8, high=1.3, mult=None):
    """Plays the simulation s and looks at the waves it only just holds or just loses (their load between low and
    high), one for every ten waves: what a wall takes there, in hits of a regular monster and of the boss."""
    out, last = [], [None]
    real = s.wave_check

    def check(p, world, wave, rolls, bosses=True):
        got = real(p, world, wave, rolls, bosses)
        key = (p.rebirths, world, wave // 10)
        if low < got[1] < high and key != last[0]:
            last[0] = key
            d, th = s.defence[world], s.threat[world]
            hard, unlucky, lucky = (tough(d, got[5], rolls, s.mutation_mult(p), q) for q in (0.5, 0.1, 0.9))
            hit = structure_hit(th, wave, mult=mult)
            boss = structure_hit(th, wave, True, mult) if th.bosses(wave) else None
            out.append({"Rebirths": p.rebirths, "World": world, "Wave": wave, "T": s.t, "Rolls": rolls, "Luck": got[5], "Load": got[1],
                        "Tough": hard, "Unlucky": unlucky, "Lucky": lucky, "Hit": hit, "Hits": hard / hit,
                        "BossHits": boss and hard / boss})
        return got

    s.wave_check = check
    s.run()
    s.wave_check = real
    return out


def main():
    from model import GameData
    from sim import Policy, Sim, hours
    print("rebirths world wave  hours   rolls      luck  load    tough (unlucky, lucky)      hit  hits a wall takes  of the boss")
    seen = frontier(Sim(GameData(), policy=Policy(max_hours=60, max_rebirths=6)))
    for w in seen:
        print(f"{w['Rebirths']:8d} {w['World']:5d} {w['Wave']:4d} {hours(w['T']):6.2f} {w['Rolls']:7.0f} {w['Luck']:9.3g} {w['Load']:5.2f} "
              f"{w['Tough']:9.3g} ({w['Unlucky']:.2g}, {w['Lucky']:.2g}) {w['Hit']:9.3g} {w['Hits']:9.0f}"
              + (f"  {w['BossHits']:.0f}" if w["BossHits"] else ""))
    hits = sorted(w["Hits"] for w in seen)
    print(f"the middle: {hits[len(hits) // 2]:.0f} hits, four in five waves {hits[len(hits) // 10]:.0f} to {hits[-1 - len(hits) // 10]:.0f}")


if __name__ == "__main__":
    main()
