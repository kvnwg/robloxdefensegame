# Gold pickup sound: the seven candidates measured (2026-12-18, PC)

User: "picking up cash on the ground should be a money sound", then "like a coins clinking sound".

## How it was measured
In a Studio playtest (client), each candidate in `Audio.GoldPickupCandidates` was played on its own:
`AudioPlayer` (Volume 0.8) → `AudioAnalyzer`, read every frame (about 60 a second).
- **Audible:** how long the sound stays above 10% of its own loudest peak.
- **Peaks:** the sharp peaks in the first 0.5 s. A peak counts when it is above 40% of the loudest, after a dip.
- **Above 2 kHz:** the share of energy above 2 kHz, from `GetSpectrum()` (bins evenly spaced from 0 to 24 kHz).
- **RMS:** the highest `RmsLevel`, as for the ticker and the KACHING in `../sound-logs/NOTE.md` (ticker 0.11,
  KACHING 0.68).

A real coins clink has several sharp peaks close together and most of its energy above 2 kHz. A chime has one peak
and a long tonal tail.

| # | Candidate | Length | Audible | Peaks in 0.5 s | Above 2 kHz | RMS at 0.8 | Peak at 0.8 |
|---|---|---|---|---|---|---|---|
| 1 | Coins in a hand (the old default) | 1.24 s | 0.17 s | 1 | 100% | 0.053 | 0.15 |
| 2 | Dimes into a box | 1.27 s | 0.82 s | 4 | 88% | 0.086 | 0.28 |
| 3 | Coins thrown down | 2.21 s | 1.93 s | 3 | 100% | 0.279 | 0.51 |
| 4 | Big coin on wood | 1.38 s | 0.88 s | 2 | 51% | 0.194 | 0.53 |
| 5 | **Bag of coins** (the new default) | 0.72 s | 0.33 s | 3 | 100% | 0.088 | 0.36 |
| 6 | Hand through a coin pile | 1.20 s | 0.63 s | 2 | 100% | 0.201 | 0.71 |
| 7 | Light clinks (first of 3 variants) | 0.30 s | 0.06 s | 1 | 100% | 0.135 | 0.51 |

Candidate 1, measured twice, gave the same numbers both times. One quiet clink at 0.1 s, then nearly silence for
the rest of its 1.24 s.

## What changed
- **The default is now 5, "Bag of coins"** (`Audio.Sfx.GoldPickup`):
  - **Why 1 had to go:** the brief says to change the default if it "measures like a chime or is mostly silence", and
    1 is mostly silence. It is also the quietest of the seven.
  - **Why 5:** three sharp clinks within a third of a second, with all of its energy above 2 kHz. It is the shortest
    real clink of the seven, so a quick run of pickups (up to about 14 a second) stays a run of separate clinks and
    doesn't smear into a wash.
  - **The others:**
    - 2 has the most peaks, but rings for 0.8 s.
    - 3 rings for almost 2 s.
    - 4 has half its energy low (a thud).
    - 7 is a single tick.
- **Volume 3:** the game plays the clink at `GoldPickup.Volume` × 0.7 to 1.15, by pile size (`CoinDrops.Sound`, 0.85
  for a usual pile). At Volume 3 a usual pile measures RMS 0.28 (checked: Volume 2.55 measured 0.279, and Volume 3
  measured 0.328). That is near the asked-for 0.3: well above a tick (0.11) and well under the KACHING (0.68). The
  biggest piles reach about 0.38.
- **Each candidate has its own `Volume`** that gives the same RMS (0.28 for a usual pile). The admin TOOLS "Gold
  sound" card now sets that Volume along with the sound:
  - **Why:** before, it swapped only the sound, so every candidate played at the default's volume. After the
    default's change to Volume 3, "Coins thrown down" would have played about 3x too loud.
  - **The card starts on the sound in use** (it showed "1. Coins in a hand" whatever was playing).

## For the user
The sound itself is yours to judge by ear. In a run, open ADMIN, then TOOLS, then the "Gold sound" card. Step
through the seven with `<` and `>`: each plays at once, at the same loudness. PLAY plays it again, and gold you pick
up uses it until you leave. Tell the terminal the number you like.
