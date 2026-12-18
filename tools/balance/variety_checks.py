"""variety_checks.py: one-turret checks for Studio that test the balance model on the new monster casts.

"please bal;ance accordingly" (2026-12-18): the model counts what the monster powers add (split copies, heals, wards,
front shields, burrowing, elites, boss minions; monsters.py). Its first guesses for those powers need checking against
real play. This picks, for Grasslands and Desert at waves 33, 58 and 83 (plain waves of acts 2 to 4: no boss, no
twist; by day), turrets the model says should just hold the wave alone (load 0.5 to 0.85) and turrets it says should
fail (load 1.3 to 2.5, else the nearest above 1.3), on the data in src/.
In Studio each goes alone at the plaza with god mode on, the wave is played, and the play log row of that wave says
what happened. If a "holds" turret is overrun or a "fails" turret holds, the model's guesses are off for that act.

  python3 tools/balance/variety_checks.py            prints the table (markdown)
  python3 tools/balance/variety_checks.py --write    also writes docs/design-review/monster-variety/BALANCE-CHECKS.md
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import tune_lib  # noqa: E402
from model import Defence, GameData, Threat, load_calibration  # noqa: E402
from sim import Sim  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "docs", "design-review", "monster-variety", "BALANCE-CHECKS.md")
WORLDS = (1, 2)
WAVES = (33, 58, 83)  # plain waves (no boss, no twist) of acts 2, 3 and 4
HOLD = (0.5, 0.85)
FAIL = (1.3, 2.5)


def pick_hold(cands):
    """A turret that should hold: load in HOLD closest to 0.7, else the highest load under HOLD's top."""
    inside = [c for c in cands if HOLD[0] <= c[0] <= HOLD[1]]
    if inside:
        return min(inside, key=lambda c: abs(c[0] - 0.7))
    under = [c for c in cands if c[0] < HOLD[1]]
    return max(under, key=lambda c: c[0]) if under else None


def pick_fail(cands):
    """A turret that should fail: load in FAIL closest to 1.8, else the lowest load over FAIL's bottom."""
    inside = [c for c in cands if FAIL[0] <= c[0] <= FAIL[1]]
    if inside:
        return min(inside, key=lambda c: abs(c[0] - 1.8))
    over = [c for c in cands if c[0] > FAIL[0]]
    return min(over, key=lambda c: c[0]) if over else None


def main(write=False):
    gd = GameData()
    cal = load_calibration()
    defence = {k: Defence(gd, k, cal) for k in range(1, 9)}
    sim = Sim(gd, cal, defence=defence)
    lines = []
    lines.append("# Monster variety: one-turret checks for Studio (balance)\n")
    lines.append("Written by `tools/balance/variety_checks.py` from the data in `src/` (re-run it after the data changes). "
                 "The balance model now counts the monster powers (split copies, heals, wards, front shields, burrowing, "
                 "elites, boss minions; `tools/balance/monsters.py`), partly from first guesses. These checks test those "
                 "guesses in the game.\n")
    lines.append("**How:** admin PLAY the world at the wave (by day: in Grasslands TOOLS \"Toggle night\" until it is day), "
                 "god mode on, ITEMS: the turret (no mutation, trait None) at the plaza centre, nothing else placed; stand "
                 "9 studs south of it; START the wave. Write down the wave's time, whether monsters piled up on you, and "
                 "the play log row of that wave (`PLAYLOG,`). *Load* is how much of the turret's damage the wave needs as "
                 "the model judges it: under 1 it should clear the wave with few monsters reaching you; above 1 monsters "
                 "should pile up on you (with god mode on the wave may still end, slowly). The waves are plain ones of "
                 "acts 2, 3 and 4 (no boss, no twist; a wave the admin start lands on may still roll elites). Each "
                 "row lists the wave's share of monsters with each power, so a surprise can be traced to a power.\n")
    rows = []
    for k in WORLDS:
        w = gd.world(k)
        th = Threat(gd, k)
        items = [i for i in gd.pool(k) if i.category == "Turret"]
        for wave in WAVES:
            sh = th.shape(wave)
            cands = []
            for it in items:
                h, b = tune_lib.solo_load(sim, k, it, wave)
                cands.append((h + b, it))
            cands.sort(key=lambda c: c[0])
            assert not sh.twist and not sh.bosses, (w["Name"], wave)
            hold, fail = pick_hold(cands), pick_fail(cands)
            powers = ", ".join(f"{p} {v * 100:.0f}%" for p, v in sorted(sh.pressure.items(), key=lambda x: -x[1]))
            extra = f"+{(sh.power_mult - 1) * 100:.0f}%"
            for label, c in (("should hold", hold), ("should fail", fail)):
                if not c:
                    continue
                load, it = c
                rows.append([w["Name"], str(wave), f"{it.name} (`{it.id}`, {it.rarity}, {it.role or '-'})",
                             f"{load:.2f}", label, extra, f"{sh.shield * 100:.0f}%", powers or "-"])
    lines.append("| World | Wave | Turret | Load | Model says | Powers add | Front shields | Other powers (share of monsters) |")
    lines.append("| --- | --: | --- | --: | --- | --: | --: | --- |")
    for r in rows:
        lines.append("| " + " | ".join(r) + " |")
    lines.append("")
    lines.append("*Powers add* is how much more damage the wave takes to kill than its plain health (copies of splitters, "
                 "heals, wards, burrowing, elites); *front shields* the share of its health behind a front shield (single "
                 "shots from the front do 60% less). The other powers (charge, leap, explode, ranged) don't change the "
                 "damage it takes, but bombers and ranged monsters can break the turret: if the turret is destroyed, "
                 "write that down too (the model doesn't count turret losses yet).\n")
    text = "\n".join(lines)
    print(text)
    if write:
        with open(OUT, "w") as f:
            f.write(text)
        print("wrote", os.path.relpath(OUT, os.getcwd()))


if __name__ == "__main__":
    main("--write" in sys.argv)
