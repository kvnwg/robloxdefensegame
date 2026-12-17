"""Compares the admin panel's Coins-by-wave numbers (Util.CoinsByWave, D32) with the balance model.

Run from the repo root after
    lune run tools/balance/check_coins_by_wave.luau > tools/balance/out/coins_by_wave.json
with  python3 tools/balance/check_coins_by_wave.py
It prints, per world, what waves 1..N-1 pay for N = 25, 50, 82 and 101 (a whole clear without the clear bonus) in both,
and the gap. The game rounds every kill's Coins; the model doesn't, so the first waves of Grasslands differ a little.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from model import GameData, Threat  # noqa: E402

HERE = os.path.dirname(__file__)
game = json.load(open(os.path.join(HERE, "out", "coins_by_wave.json")))
gd = GameData()
worst = 0.0
for order in range(1, 9):
    th = Threat(gd, order)
    wid = th.w["Id"]
    rows = game[wid]
    line = []
    for upto in (25, 50, 82, 101):
        model = sum(t["total"] * t["coin_per_kill"] + t["boss_coins"] + t["clear_coins"]
                    for t in (th.wave(w) for w in range(1, upto)))
        ours = sum(k + c for k, c in rows[: upto - 1])
        gap = (ours - model) / model if model else 0.0
        worst = max(worst, abs(gap) if upto >= 50 else 0.0)
        line.append(f"to {upto}: {ours:.4g} vs {model:.4g} ({gap * 100:+.2f}%)")
    print(f"{wid:14s} " + "  ".join(line))
print(f"worst gap from wave 50 on: {worst * 100:.2f}%")
