# Sound playtest logs (2026-12-15)

Logged in a Studio playtest (Grasslands solo) by watching every Sound/AudioPlayer start playing. Music and ambience
lines are left out. These show the sounds fire as designed; whether they *sound* right is the user's ear check.

## KACHING on Luck multipliers
75 s of Auto Roll (`LuckLand` is the KACHING, `ChainStep` the chain tick). Every multiplier played the KACHING;
a single multiplier plays at pitch 1.00, and each stacked one is `Badges.LuckPitchPerStack` (0.08) higher, capped
at `LuckMaxPitch` (1.6). The one chain in this run:

```
28.8 MULT x2   -> LuckLand speed 1.00 (ChainStep 1.00)
30.2 MULT x2   -> LuckLand speed 1.08 (ChainStep 1.08)
31.7 item WildflowerWall (chain resets)
37.6 MULT x2   -> LuckLand speed 1.00
```
All 13 multipliers in the run played it (x2, x3, x5); items never did.

## Turret build sounds by tier
Each turret placed with `PlaceRequest`; seconds from the request.

Common (Pebble Shooter): the mechanism only.
```
0.10 AssembleStart  0.51-0.64 AssembleTick x3  0.70 AssembleWhir  1.04 AssembleLock + Place
```
Rare (Rivet Gun): + its tier chime and sparkles at the lock.
```
1.16 AssembleLock + Place + Tier_Rare (vol 0.31) + RareChime (0.42)
```
Epic (Plasma Pinwheel): + a power-up swell as it flies together, a low boom at the lock.
```
0.11 PowerUp (vol 0.27, speed 1.15)
1.17 AssembleLock + Place + Tier_Epic (0.38) + RareChime (0.46) + Explosion (0.28, speed 0.86)
```
Infinite (The Last Shot): every layer, loudest and deepest.
```
0.09 PowerUp (0.54, speed 0.80) + BuildUp riser (0.27, speed 2.40)
1.50 AssembleLock + Place + RareChime (0.70) + Tier_Infinite (0.85) + Tier_InfiniteBell (0.80)
     + Explosion (0.77, speed 0.49) + BossStingerHit (0.61) + BossStinger (0.75) + RevealBurstBig (0.60)
1.63 Glitch (0.55)
```

## Item landings (fix 2026-12-15)
User: "no sound when it lands on a regular turret or structure though. still ticking yes, but no sound unless its luck".

**Why:** an Auto Roll item landing skipped its tier sound for Common and Uncommon, and the only sound left was the
`ReelStop` ding at volume 0.55. Measured in the sfx mix (`AudioAnalyzer` on `SfxFader`), that ding was as loud as one
tick (RMS 0.11), against the KACHING's 0.68.

**Now:** every landing plays the `ReelStop` ding (volume 1.4) plus its tier sound at `Audio.Landing` volume (Common
x1.8, Uncommon and Rare x2.3), Auto Roll included. Results under your "Skip animations below" setting stay quiet.
Seconds from each result:

```
LogHut Common            ReelStop 0.80 (1.40) + Tier_Common 0.80 (0.90)    landing RMS 0.361
BoomerangThrower Uncommon ReelStop 0.80 (1.40) + Tier_Uncommon 0.80 (1.26) landing RMS 0.347
HarpoonCrossbow Rare     ReelStop 0.80 (1.40) + Tier_Rare 0.80 (1.38)      landing RMS 0.348
LUCK x2                  ChainStep 0.80 + LuckLand 0.80 (1.60)             landing RMS 0.480
ticker clicks (all)      RollTick (2.20)                                   RMS ~0.105
```
Every item in the 24 s log landed with both sounds. Landings are about 3x louder than a tick, and the KACHING
stays the loudest.

