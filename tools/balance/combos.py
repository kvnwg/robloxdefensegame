"""What combos are worth to a player who doesn't plan them, and to one who does (GameConfig.Combos;
docs/design-review/castle/COMBOS.md; MODEL.md "Combos"). Many players' rolls on the waves the reference player only just holds:

  by chance   places their strongest turrets (as EQUIP BEST does) and, with castles on, their rarest structures in the structure slots;
              a special room among them serves whoever happens to stand beside it
  planned     makes the best team of turrets and special rooms out of the same bag

  python3 tools/balance/combos.py      (with the switches as out/data.json has them; special rooms need both)
"""
import math
import random

# times as strong: a pair (combo_bench.luau: 1.15 to 1.34), a special room (1.13 to 1.28), two of them together (1.46 to 1.58)
PAIR, ROOM, TWO = 1.27, 1.2, 1.5


class Fits:
    """Who works with whom, from Data.Combos and Data.CastleRooms."""

    def __init__(self, gd):
        c = gd.raw["combos"]
        self.brings = dict(c["Brings"], WeatherJar="Frosted")  # (its snow and hail; the lines in the build screen leave it out)
        self.off, self.goes = {}, {}
        for tid, t in c["Turrets"].items():
            hits = t.get("Hits")
            kinds = set(hits.values()) if isinstance(hits, dict) else {hits}
            off = set()
            if "Heavy" in kinds:
                off.add("Frosted")
            if "Wind" in kinds or t.get("Food") or t.get("Throws"):
                off.add("Burning")
            if c["Lightning"].get(tid):
                off.add("Wet")
            self.off[tid], self.goes[tid] = off, set(t.get("Goes") or ())
        on = (gd.gc.get("Castle") or {}).get("On") and gd.gc.get("Combos")
        self.rooms = {k: r for k, r in c["Rooms"].items() if on and r.get("Built")}
        self.items = {k: v[0] for k, v in c["Items"].items()}
        self.serves = c["Serves"]
        self.tiers = [r["Id"] for r in gd.raw["rarities"]]

    def pairs(self, tid, ids):
        """How many of its coats somebody else in ids brings."""
        return sum(any(self.brings.get(o) == coat and o != tid for o in ids) for coat in self.off.get(tid, ()))

    def room(self, item):
        """(kind, how many it serves) of a structure, None if it isn't a room one can build."""
        kind = self.items.get(item.id)
        if kind not in self.rooms:
            return None
        tier = self.tiers.index(item.rarity) + 1
        return kind, max(n for frm, n in self.serves if tier >= frm)


def worth(pairs, rooms):
    return 1.0 if pairs + rooms == 0 else TWO if pairs + rooms > 1 else PAIR if pairs else ROOM


def total(team, fits, served=None):
    """team: [(id, dps)]; served: [the kinds of room that serve it]: what it does all together."""
    ids = [tid for tid, _ in team]
    return sum(dps * worth(fits.pairs(tid, ids), len(served[i]) if served else 0) for i, (tid, dps) in enumerate(team))


def with_rooms(team, fits, rooms, slots):
    """The best special rooms for a team, one after the other. rooms = [(kind, serves)] one has."""
    ids = [tid for tid, _ in team]
    pairs = [fits.pairs(tid, ids) for tid in ids]
    served = [set() for _ in team]
    left = list(rooms)
    for _ in range(slots):
        best = None
        for r in {x for x in left}:
            kind, n = r
            want = fits.rooms[kind].get("Goes")
            gains = sorted(((dps * (worth(pairs[i], len(served[i]) + 1) - worth(pairs[i], len(served[i]))), i) for i, (tid, dps) in enumerate(team)
                            if want in fits.goes.get(tid, ()) and kind not in served[i]), reverse=True)[:n]
            gain = sum(g for g, _ in gains)
            if gain > 0 and (best is None or gain > best[0]):
                best = (gain, r, [i for _, i in gains])
        if not best:
            break
        left.remove(best[1])
        for i in best[2]:
            served[i].add(best[1][0])
    return total(team, fits, served)


def planned(have, rooms, fits, turrets, slots):
    """The best one can make of a bag: have = [(dps, id)], best first."""
    top = with_rooms([(tid, v) for v, tid in have[:turrets]], fits, rooms, slots)
    coats = sorted(set(fits.brings.values()))
    room_goes = {fits.rooms[k].get("Goes") for k, _ in rooms}
    for mask in range(1 << len(coats)):
        want = [c for i, c in enumerate(coats) if mask >> i & 1]
        team = []
        for c in want:  # the best that brings it
            got = next(((tid, v) for v, tid in have if fits.brings.get(tid) == c), None)
            if got and got not in team:
                team.append(got)

        def value(e):
            pairs = sum(c in fits.off.get(e[1], ()) and fits.brings.get(e[1]) != c for c in want)
            return -e[0] * worth(pairs, len(room_goes & fits.goes.get(e[1], set())))
        rest = list(team)
        for v, tid in sorted(have, key=value):
            if len(team) >= turrets:
                break
            if (tid, v) in rest:
                rest.remove((tid, v))
            else:
                team.append((tid, v))
        if len(team) <= turrets:
            top = max(top, with_rooms(team, fits, rooms, slots))
    return top


def poisson(rnd, lam, most):
    if lam > 50:
        return most
    u, left, k = rnd.random(), math.exp(-lam), 0
    acc = left
    while u > acc and k < most:
        k += 1
        left *= lam / k
        acc += left
    return k


def chance(outs, structures, fits, turrets, slots, rolls, value, n=300, seed=1):
    """outs: Defence.outcomes; structures: [(item, probability a roll)], rarest first; value(item, mutation) -> its DPS there.
    Over n players: how much stronger combos make those who place their strongest and those who plan (against the same strongest
    turrets without combos), and for how many of them one works, could work."""
    rnd = random.Random(seed)
    ladder = sorted(((value(it, mm), it.id, p) for it, mm, p in outs), reverse=True)
    sums = [0.0] * 4
    for _ in range(n):
        have = []
        for v, tid, p in ladder:
            have += [(v, tid)] * poisson(rnd, p * rolls, turrets)
            if len(have) >= turrets * 12:
                break
        best = [(tid, v) for v, tid in have[:turrets]]
        plain = sum(v for _, v in best)
        rooms, placed = [], []
        if fits.rooms:
            for it, p in structures:
                for _ in range(poisson(rnd, p * rolls, 2)):
                    r = fits.room(it)
                    if r:
                        rooms.append(r)
                    if len(placed) < slots:
                        placed.append(r)
        served = [set() for _ in best]
        for r in placed:
            if r and fits.rooms[r[0]].get("Goes"):
                for i in rnd.sample(range(len(best)), min(r[1], len(best))):
                    if fits.rooms[r[0]]["Goes"] in fits.goes.get(best[i][0], ()):
                        served[i].add(r[0])
        luck = total(best, fits, served) / plain
        plan = planned(have, rooms, fits, turrets, slots) / plain
        for i, x in enumerate((luck, max(plan, luck), luck > 1, plan > 1)):
            sums[i] += x
    return [x / n for x in sums]


def journey(s, n=300):
    """Plays the simulation s and looks at the waves it only just holds or just loses: one entry each with what combos are
    worth there: Chance (who places their strongest turrets), Plan, Works (share of the players for whom one works), Could."""
    from model import turret_output
    from sim import wave_slots
    fits, out = Fits(s.gd), []
    L = s.gc["Placement"]["Limits"]
    real = s.wave_check

    def check(p, world, wave, rolls, bosses=True):
        got = real(p, world, wave, rolls, bosses)
        if 0.6 < got[1] < 1.3 and wave % 10 in (4, 9):
            out.append((dict(Rebirths=p.rebirths, World=world, Wave=wave, T=s.t, Turrets=s.turret_cap(p, wave),
                             Slots=int(L["BaseStructures"] + p.rebirths // L["StructureRebirthStep"]) + wave_slots(s.gc, wave)), rolls, got[5], s.dmg_mult(p), s.mutation_mult(p), got[2]))
        return got

    s.wave_check = check
    s.run()
    s.wave_check = real
    for w, rolls, luck, dm, mm, th in out:
        d = s.defence[w["World"]]
        w["Chance"], w["Plan"], w["Works"], w["Could"] = chance(
            d.outcomes(luck, mm)[0], [(it, p) for it, p in zip(d.rm.pool, d.rm.item_probs(luck)) if it.category == "Structure" and p > 0],
            fits, w["Turrets"], w["Slots"], rolls,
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
