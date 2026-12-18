"""Colour variants for the monster variety acts (2026-12-18, docs/design-review/monster-variety/PLAN.md): one module per
world, so several people can work on them at once without touching variants.py.

Each module defines register(V, M, family, BOSS): the same helpers variants.py uses, passed in (so the variants land in
the VARIANTS of whichever copy of variants.py is running, also when it runs as a script). variants.py calls load().
"""
import importlib

WORLDS = ("grasslands", "desert", "snow", "swamp", "volcano")


def load(V, M, family, BOSS):
    for w in WORLDS:
        importlib.import_module(__name__ + "." + w).register(V, M, family, BOSS)
