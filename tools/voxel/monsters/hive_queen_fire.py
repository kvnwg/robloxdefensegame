"""Fire Ant Queen (Volcano boss, wave 90; she calls Fire Ant Soldiers): the Hive Queen (hive_queen.py) as the queen
of the Fire Ant Soldiers (ant_soldier.py), in their colours and with their features: a red head with big black eyes
and white glints, cream mandibles, a navy body and legs, a plain red gaster with a lighter top (the bee's stripes are
gone) and a dark stinger. A gold crown and staff with burning ember gems, and smoky amber wings (a queen ant's).

Neon (m.neon): GEM, GEM_L (the crown's gem and the staff's crystal). Puff (the death poof): the soldiers' red."""
import kits
from monsters import hive_queen as Q
from monsters import ant_soldier as A

kits.KITS.setdefault("hive_queen_fire", dict(kits.KITS["hive_queen"], Glow="#ff6a1e"))

GEM, GEM_L = "#ff6a1e", "#ffd36a"
WING = "#e0ae78"


def build():
    m = Q.build()
    m.name = "HiveQueenFire"
    m.notes = "Fire Ant Queen: the hive queen in the Fire Ant Soldiers' colours, with their mandibles."
    cmap = {Q.HEAD: A.RED, Q.HEAD_D: A.RED_D, Q.EYE: A.EYE, Q.EYE_L: A.WHITE, Q.DARK: A.NAVY, Q.DARK_L: A.NAVY_D,
            Q.GEM: GEM, Q.GEM_L: GEM_L, Q.WING: WING, Q.WHITE: A.CREAM}
    stinger = {(0, 13, 18), (0, 14, 18)}
    for k, (c, p) in list(m.v.items()):
        if p == "Tail" and c == Q.DARK and k not in stinger:
            nc = A.RED                                        # the bee's stripes go: a plain red gaster
        else:
            nc = cmap.get(c, c)
        m.v[k] = (nc, p)
    # the gaster's top a shade lighter, as on the soldiers
    top = max(k[1] for k, (c, p) in m.v.items() if p == "Tail")
    for k, (c, p) in list(m.v.items()):
        if p == "Tail" and k[1] >= top - 1 and c == A.RED:
            m.v[k] = (A.RED_L, p)
    # cream mandibles out in front of the jaw, curving in, as on the soldiers
    for s in (1, -1):
        m.box(2 * s, 25, -11, 5 * s, 27, -9, A.CREAM, "Head")
        m.box(1 * s, 25, -13, 3 * s, 26, -12, A.CREAM_D, "Head")
    m.neon = {GEM, GEM_L}
    m.extra["Puff"] = A.RED                                   # her death poof in the soldiers' red, not the navy body
    return m
