"""How hard the structures that fight hit a crowd, next to turrets of the same odds.

The balance model's reference player fights with turrets only (MODEL.md section 4). Spiked rings (D26), barracks (D28),
launch pads (D29), axe arches, lightning fences and flame braziers (D30) also hurt monsters, so a player who places
them is ahead of the model. This prints, per structure, the damage per second it deals to a crowd as a multiple of
`ref` = the DPS of a single-target turret of the same Chance (role x1; every one of them is tuned from that number),
next to what the turrets of the same tier deal to a crowd, at three crowd densities:

  light   the density the model gives a turret's whole range (AuraDensity / pi monsters a square stud)
  crowd   the density where a turret aims (BlastDensity / pi), as for a structure the horde walks into
  packed  every target slot filled (monsters shoulder to shoulder round it)

How many monsters really stand in reach of each structure in a horde is a guess until it is measured in Studio
(docs/design-review/balance/BRIEF.md section 4). Measurements go in tools/balance/calibration.json as
"StructureMeasured": {"<ItemId>": {"Dps": <damage a second from the Studio log>, "Mult": <its mutation x trait damage
multiplier, 1 for none>}, ...}; this then prints a "measured" column next to the guesses.

Run: python3 tools/balance/structure_dps.py   (after dump_data.luau has written out/data.json)
"""
from __future__ import annotations

import math
import statistics
import sys

from model import GameData, horde_factor, load_calibration

MONSTER_R = 2.0   # a typical monster's radius in studs (EnemyService: Radius or 2)
SPACING = 4.0     # studs between packed monsters (D11 separation: a 60-enemy pack keeps ~4 studs)
TIERS = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite"]


def ref_dps(gd: GameData, chance: float, rarity: str) -> float:
    B = gd.raw["turretRoles"]["Balance"]
    tier = (B.get("TierDpsMult") or {}).get(rarity, 1)
    return B["BaseDps"] * chance ** B["Exponent"] * tier * B.get("FireRateMult", 1) * B.get("DamageMult", 1)


def structure_rows(gd: GameData, cal):
    """(item, kind, crowd factor at light / crowd / packed, what limits it) for every structure that hurts monsters."""
    gc = gd.gc
    rho = {"light": cal["AuraDensity"] / math.pi, "crowd": cal["BlastDensity"] / math.pi}
    rows = []
    for it in gd.raw["items"]:
        kind = it.get("Kind")
        st = it.get("Stats", {})
        ref = ref_dps(gd, float(it["Chance"]), it["Rarity"])
        out = {}
        if kind == "Spikes":
            # monsters touching the ring: a band round a disc of radius D / 2 (they can't get in)
            R = it["Footprint"]["X"] / 2
            reach = (gc.get("Spikes") or {}).get("Reach", 1.5)
            band = math.pi * ((R + reach + MONSTER_R) ** 2 - R ** 2)
            cap = it.get("SpikeTargets", 6)
            per = st["Damage"] / ref  # damage a second to each
            for k, r in rho.items():
                out[k] = per * min(cap, r * band)
            out["packed"] = per * min(cap, math.pi * 2 * R / SPACING)
            note = f"{per:.2f} a monster, up to {cap}"
        elif kind == "Barracks":
            squad = it["Barracks"]["SquadDps"]
            per = squad / ref
            out = {"light": per, "crowd": per, "packed": per}  # soldiers hit one monster each
            note = f"squad {per:.2f}, single targets"
        elif kind == "LaunchPad":
            # no recharge and no limit since 2026-12-17: every monster on the pad is thrown; each one again after its
            # flight, FlingImmune (1 s) and the walk back (Fling studs at about 16 studs a second)
            P = it["Pad"]
            area = it["Footprint"]["X"] * it["Footprint"]["Z"]
            per = st["Damage"] / ref  # one landing hit a thrown monster
            cycle = 0.45 + 0.012 * P["Fling"] + 1.0 + P["Fling"] / 16.0
            for k, r in rho.items():
                out[k] = per * max(1.0, r * area) / cycle
            out["packed"] = per * (area / SPACING ** 2) / cycle
            note = f"{per:.2f} a throw, each monster about every {cycle:.1f} s"
        elif kind == "AxeArch":
            A = it["Axe"]
            reach = (gc.get("Traps") or {}).get("AxeArch", {}).get("Reach", 1.4)
            half = reach + MONSTER_R
            zs = A["Blades"]
            lo, hi = min(zs) - half, max(zs) + half
            # monsters under one blade, and under both (the bands overlap at the middle)
            band = hi - lo
            both = max(0.0, (min(zs) + half) - (max(zs) - half)) if len(zs) > 1 else 0.0
            length = A["Opening"] + 2 * MONSTER_R
            per = st["Damage"] / A["Swing"] / ref  # one chop a pass (a pass = Swing seconds)
            for k, r in rho.items():
                chops = r * length * (band + both)  # monster-blades under it
                out[k] = per * min(A["Targets"] * len(zs), chops)
            packed = (length / SPACING) * ((band + both) / SPACING)
            out["packed"] = per * min(A["Targets"] * len(zs), packed)
            note = f"{per:.2f} a blade, {len(zs)} blade(s), up to {A['Targets']} a pass"
        elif kind == "ShockFence":
            F = it["Fence"]
            reach = (gc.get("Traps") or {}).get("ShockFence", {}).get("Reach", 0.8)
            band = 2 * (reach + MONSTER_R)
            jumps = sum(F["ChainFalloff"] ** j for j in range(1, F["Chains"] + 1))
            per = st["Damage"] / F["Zap"] / ref  # zaps on one monster on the line, each Zap seconds
            for k, r in rho.items():
                n = r * (F["Span"] + MONSTER_R) * band
                out[k] = per * n * (1 + jumps)
            n = (F["Span"] + MONSTER_R) / SPACING * max(1.0, band / SPACING)
            out["packed"] = per * n * (1 + jumps)
            note = f"{per:.2f} on the line, +{jumps:.2f} in jumps"
        elif kind == "Brazier":
            Bz = it["Brazier"]
            per = st["Damage"] / Bz["Every"] * (1 + (Bz["SecondFrac"] if Bz["Rings"] >= 2 else 0)) / ref
            area = math.pi * Bz["Radius"] ** 2
            for k, r in rho.items():
                out[k] = per * min(Bz["Targets"], r * area)
            out["packed"] = per * Bz["Targets"]
            note = f"{per:.2f} a monster in reach, up to {Bz['Targets']}"
        else:
            continue
        m = (cal.get("StructureMeasured") or {}).get(it["Id"])
        if m:
            out["measured"] = float(m["Dps"]) / float(m.get("Mult") or 1) / ref
        rows.append((it, kind, out, note))
    return rows


def turret_crowd(gd: GameData, cal):
    """Per tier: crowd DPS of every turret of that tier as a multiple of ref at its own Chance (the model's densities)."""
    per_tier = {}
    big = 1e300  # no monster dies: count every hit
    for item in gd.items:
        if item.category != "Turret":
            continue
        f = item.dps * horde_factor(item, item.damage, big, cal) / ref_dps(gd, item.chance, item.rarity)
        per_tier.setdefault(item.rarity, []).append((f, item))
    return per_tier


def main():
    gd = GameData()
    cal = load_calibration()
    rows = structure_rows(gd, cal)
    tur = turret_crowd(gd, cal)
    print("Crowd DPS as a multiple of a same-odds single-target turret (ref). Turrets: the model's densities.")
    print(f"{'tier':10} {'turrets median / best':>22}   structures that fight: light / crowd / packed")
    for tier in TIERS:
        ts = sorted(f for f, _ in tur.get(tier, []))
        tm = f"{statistics.median(ts):5.2f} / {max(ts):5.2f}" if ts else "   -"
        here = [r for r in rows if r[0]["Rarity"] == tier]
        print(f"{tier:10} {tm:>22}")
        for it, kind, out, note in sorted(here, key=lambda r: r[1]):
            meas = f"   measured {out['measured']:.2f}" if "measured" in out else ""
            print(f"{'':35}{kind:10} {it['Id']:24} {out['light']:6.2f} {out['crowd']:6.2f} {out['packed']:6.2f}   {note}{meas}")
    # summary by kind: crowd value next to the median turret of the same tier
    print()
    print("By kind, the 'crowd' value / the median same-tier turret (mean over its tiers):")
    by = {}
    for it, kind, out, _ in rows:
        ts = [f for f, _ in tur.get(it["Rarity"], [])]
        if not ts:
            continue
        m = statistics.median(ts)
        by.setdefault(kind, []).append((out["light"] / m, out["crowd"] / m, out["packed"] / m))
    for kind, v in sorted(by.items()):
        l, c, p = (statistics.mean(x[i] for x in v) for i in range(3))
        print(f"  {kind:10} light {l:5.2f}   crowd {c:5.2f}   packed {p:5.2f}   ({len(v)} items)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
