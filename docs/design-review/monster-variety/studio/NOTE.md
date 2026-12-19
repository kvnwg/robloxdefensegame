# Monster variety in Studio: looks, what showed up, frame cost (2026-12-18, PC)

FIXES lines (2026-12-18): "also i need more monster variance, playing against the same monsters for 100 rounds is so
boring" and "please bal;ance accordingly". D35 in CLAUDE.md, TESTING "Monster variety". This note covers checks 2
(looks, desktop and phone) and 5 (performance) of Part 16 in `../../day-2026-12-17/BRIEF.md`. The one-turret
balance runs (check 4) are in `../BALANCE-CHECKS.md` "Results in Studio".

## How it was checked
- **Runs:** admin PLAY (D32) in each world at the wave named below, god mode on, the free rolls skipped (DEBUG
  `FirstRoundBuff` 0). Every Play starts a new profile.
- **Powers:** the admin TOOLS "Monsters" buttons put the monster in front of you; bosses were given HEALTH x3 or x4
  with the MONSTERS slider where a turret would have killed them before their power went off.
- **Camera:** a scripted camera (follow or a high view over the pile), desktop 1450 x 772, phone the iPhone 17 Pro
  emulator in landscape (captures 627 x 288). Moving effects were filmed and cut into frame sheets (the time is in
  the corner of each frame).
- **On-top billboards:** Studio 0.750 captures draw nothing of a BillboardGui with `AlwaysOnTop` on, on desktop and
  phone (known since `../../turret-manning/NOTE.md`). That hides elite badges and health bars and damage numbers. For
  these captures `AlwaysOnTop` was switched off live on every billboard; with it off they draw. In the game they are
  on top, as built.

## Each item the brief lists
| Item | Files | What shows |
|---|---|---|
| Slam | `slam-desktop.jpg`, `slam-phone.jpg` | A red ring on the ground, its fill grows from the middle over 1.3 s, then a full red disc, then a white shockwave with dark cracks. |
| Charge lane, fuse | `charge-fuse-desktop.jpg`, `charge-lane-and-fuse-phone.jpg` | The charger aims: a red lane on the ground, then a white streak as it dashes. A bomber's fuse: a red ring round it that blinks faster, then a yellow blast dome. |
| Ward bubbles | `ward-night-desktop.jpg`, `ward-day-r1-*.jpg`, `ward-day-r2-*.jpg` | See "Fix 1" below. |
| The 4 elites | `elites-night-desktop.jpg`, `elites-phone.jpg` | Four elites side by side, each with a ring of light in its colour, a gold-edged health bar and its badge (shield, lightning, heart, ...). The Armored one sits in its shield bubble. |
| Burrow trail | `burrow-desktop.jpg` | Desert, a Sand Wyrm: it dives on the plaza with a ring of dust, a line of sand mounds runs towards the player, and it bursts out of the sand next to a wall at 6.6 s. |
| Summon circle | `summon-r1-desktop.jpg`, `summon-r2-*.jpg` | See "Fix 2" below. |
| Enrage, hot boss bar | `enrage-desktop.jpg`, `enrage-phone.jpg`, `enrage-boss-bar-phone.jpg` | Goblin Chief under half health: the whole boss flashes white, a red ring runs out on the ground, the screen edge pulses red, then the boss stays red-tinted. The boss bar under the wave card gets a glowing red outline that pulses. |
| Twist banners and tag | `twist-banners-desktop.jpg`, `twist-stampede-banner-phone.jpg`, `twist-tag-phone.jpg` | The WAVE banner's second line in each twist's colour: STAMPEDE orange (wave 83), SWARM green (87), SIEGE red (91), BRUTES purple (89), ELITE WAVE gold (92). During the wave a tag in the same colour sits under the wave card; on the phone it clears the tile rail. |
| Pair boss card and bar | `pair-boss-card-phone.jpg`, `pair-boss-bar-phone.jpg` | Grasslands wave 90: "2 BOSSES · WAVE 90", both silhouettes, "ORC WARLORD & GOBLIN CHIEF", "The Warband Returns", 61.8M HP. The boss bar has both names on two lines with the gold "&" and the summed health inside the bar; both fit on the phone. No desktop capture was taken. |
| Blue and cyan numbers | `shield-numbers-desktop.jpg`, `shield-numbers-phone.jpg`, `ward-numbers-desktop.jpg` | Front-shield hits: steel-blue 53 and 106 with a dark outline and a blue spark. Ward hits: pale cyan 133 / 266. On the phone at night the blue numbers read. |
| Acts at wave 83 | `act83-<world>-desktop.jpg`, `act83-<world>-phone.jpg` (Desert phone: `act83-desert-pileup-phone.jpg`), `act58-grasslands-desktop.jpg` | Each world's last act; counts in the table below. |

## Fix 1: ward bubbles were lost in daylight
- **Round 1:** at night the bubble's blue rim reads well (`ward-night-desktop.jpg`). In daylight on light stone or
  grass the ForceField shimmer only draws a thin rim: up close it shows (`ward-day-r1-desktop.jpg`), but at the
  phone's distance on wave 91 the warded monsters look like plain monsters (`ward-day-r1-phone.jpg`).
- **Change:** a faint tinted ball inside the shimmer (`MonsterFx.Ward.Bubble.Fill`: Glass, transparency 0.76 with a
  full shield, `Fade` 0.4 more as the shield is used up, 0.94 of the bubble's size; `MonsterFxController` stepWards
  moves it with the bubble in the same BulkMoveTo). It clears as the shield empties, so a nearly broken bubble looks
  nearly gone.
- **Round 2:** `ward-day-r2-desktop.jpg`: three clear pale-blue bubbles on the plaza, the monsters inside still read.
  `ward-day-r2-phone.jpg`: the bubbles read as pale-blue spheres at phone size.
- **New critique, left as is:** in a 300-monster pile with many warded monsters the fills overlap into a pale haze at
  the middle of the pile (`act83-desert-desktop.jpg`, centre). It only happens in a pile on an idle player; in a
  normal fight the warder's group is a handful of bubbles.

## Fix 2: the summon circle was lost on the plaza stone
- **Round 1** (`summon-r1-desktop.jpg`, Grasslands, Tusk Matriarch on the plaza): the circle is a pale yellow ring at
  the boss's feet, close to the colour of the plaza stone. Over its 0.9 s it is easy to miss.
- **Change:** a dark band just outside the ring (`MonsterFx.Summon.Rim`: 0.55 studs wide, the world's summon colour
  60% towards black, transparency 0.25; `Bursts.Summon` draws it with the ring and frees it after). The ring is wider
  (`Width` 1.2 -> 1.6) and the glow inside it stronger (`Glow` 0.8 -> 0.66).
- **Round 2:** `summon-r2-desktop.jpg`: a gold ring with a dark edge, clear on the stone. `summon-r2-phone.jpg`: the
  same at phone size.
- **Left as is:** the circle has a 10-stud radius and a big boss covers much of it; the minions rising out of it carry
  the moment.

## Critiques left as is
- **ELITE WAVE** is the same gold as the WAVE N above it, so it reads less like a twist than the other four.
- **The twist line** on the WAVE banner is small next to WAVE N and sits over the character.
- **The Armored elite's badge** uses the Turret icon: `Data.Icons` has no shield icon.
- **Pale cyan ward numbers** are close to white; they read mainly through their dark outline.
- **The charge lane** is faint on grass and clearer on stone.
- **The burrow mounds** are sand on sand in the Desert and read only by their shading (daylight checked, night not).
- **Enrage:** under heavy fire the damage numbers over the boss stack into one smear ("276K" over and over).
- **The night wave-camera sweep** (`wave-sweep-night-fogged-phone.jpg`, not part of this work): for about 2 s the
  screen is dark blue fog with pink streaks. Noted for the user, not changed.

## Did each thing show up
### Acts at wave 83 (about 20 s into the wave, idle player, so up to the 300 cap)
Every kind the world's roster has at wave 83 (`Data.Worlds.<w>.Roster`, FirstWave to LastWave) came, and nothing else.

| World | Monsters (elites in brackets) |
|---|---|
| Grasslands | Timber Wolf 61 (1), Puffcap 67, Hornet Swarm 58, Ruin Gargoyle 47 (1), Barrow Archer 36 (1), Rusted Knight 32 (1) |
| Desert | Quicksand Slime 54, Bone Jackal 45, Jackal Sentinel 45, Tomb Mimic 45, Sand Wyrm 37, Tomb Behemoth 28, Sun Priest 20, Dust Devil 10, plus elites of every kind but Dust Devil |
| Snow | Frost Imp 60 (2), Rime Ogre 52 (1), Frost Eye 51 (2), Snow Yeti 46 (1), Frozen Draugr 42, Snow Spirit 25, Rime Wraith 18 |
| Swamp | Fen Spider 79, Toxic Slime 56, Bog Fishman 39, Mud Hulk 34, Mud Crab 32, Bloater 22, Bog Hag 20, Marsh Wraith 12, plus elites |
| Volcano | Obsidian Gargoyle 49 (1), Lava Wyrm 36 (2), Hellfire Knight 35, Ash Cloud 35, Cinder Bomb 33 (3), Obsidian Plate 31, Basalt Juggernaut 28, Ash Acolyte 24, Ember Jelly 19 |

Grasslands waves 1, 33 and 58 matched TESTING step 2 as well (`act58-grasslands-desktop.jpg`).

### Powers
The power log after the TOOLS spawns in Grasslands (a Prism Lancer and a Watch Bell placed, so shields, splits and
tanks had something to meet):

`[MonsterPowers] Charge 21, ChargeHit 16, Elite 7, Enrage 1, Explode 20, Heal 4, Leap 4, Minion 57, Pop 7, Ranged 42, Shielded 42, Slam 10, Split 1, Summon 15, Swarm 88, Tank 24, Ward 17`

Burrow isn't in that line (Grasslands has no burrower); it fired 41 times in the Desert wave-83 run (play log row
`powers` "Burrow 41;Charge 57;ChargeHit 38;Elite 11;Leap 47;Ward 96"). So every power fired. Tank counts the times a
tank stood firm against the bell's lure.

### Twists and elites
- All five twist banners and the twist tag showed (table above). A forced twist that has no monster of its kind in the
  act falls back to the whole act, as `Data.WaveTwists` says: a Swarm twist in Snow at wave 84 printed "[RunManager]
  Twist Swarm forced on wave 84: no monster of its kind is in this act, so the wave picks from the whole act". In
  Grasslands at 83 the same twist brought 292 Hornet Swarms and 7 elite ones.
- The four elite kinds (TOOLS "Elite: Swift / Armored / Regenerating / Explosive") each showed their ring, badge and
  always-on health bar (`elites-night-desktop.jpg`, `elites-phone.jpg`).

## Performance (TESTING step 8)
Script profiler, 10 s each, about 300 monsters piled on an idle player in god mode: the worst case, with every
monster on screen and inside the effects' `ShowRadius`. Client and server measured one after the other. ms a frame =
ms a second / frames a second.

| | Desert 83 | Swamp 83 | Volcano 83 | Grasslands 83, Swarm twist |
|---|---|---|---|---|
| Client fps | 41.8 | 47.8 | 42.9 | 42.8 |
| EnemyAnimController | 0.79 | 0.84 | 0.85 | 0.90 |
| MonsterFxController | 0.48 | 0.48 | 0.66 | 0.08 |
| MonsterFx.Kit | 0.10 | 0.38 | 0.22 | 0.01 |
| MonsterFx.Shots | not in the top list | 0.08 | 0.13 | 0 |
| **Monster effects, all** | **0.58** | **0.94** | **1.01** | **0.09** |
| Server fps | 43.4 | 45.7 | 43.0 | 35.1 |
| Server heartbeat | 13.6 ms | 11.62 ms | 12.42 ms | 17.70 ms |
| EnemyService | 11.36 | 9.66 | 10.11 | 15.53 |
| CombatService | 1.37 | 1.12 | 1.13 | 1.81 |
| MonsterPowers | 0.29 | 0.31 | 0.43 | 0 |
| Powers.Support | 0.22 | 0.11 | 0.34 | 0 |
| Powers.Attacks | not in the top list | 0.16 | 0.20 | 0 |
| Powers.Movement | 0.02 | 0.00 | 0.02 | 0 |
| **Monster powers, all** | **0.53** | **0.58** | **0.99** | **0** |

- **Verdict:** `Services.MonsterPowers` itself stays well under 1 ms a frame (0.29 to 0.43; Lune measured 0.29), and
  with its Powers modules 0.53 to 0.99. `MonsterFxController` with Kit and Shots is 0.09 to 1.01, the most in Volcano.
  No budget in `Data.MonsterFx` and no `TickHz` was lowered: these are the worst-case piles, and the monsters' own
  step costs ten times as much.
- **The big cost is the monster step, not the powers:** EnemyService 9.7 to 11.4 ms a frame at 300 monsters, 0.038 ms
  a monster in Desert against 0.032 in `../../perf-pass/NOTE.md`. EnemyAnimController (0.8 to 0.9) costs the client
  about as much as all the monster effects together.
- **The Swarm twist costs the server the most:** 300 small monsters in packs, EnemyService 15.5 ms a frame (0.052 a
  monster) and a 17.7 ms heartbeat, 35 fps on the server. It has no power cost at all: a pack is made at spawn.
- Settings > Performance (LowFx) lowers the client's share; not measured here.
- Also in the client list: `RarityText` 0.25 to 0.30 ms a frame, and the lobby's `LobbyDiceShop` still ran in a run
  (1.85 ms a second in Desert).

## Sounds
Check 3 of Part 16. Judging the 31 sounds by ear is the user's. What was done here: each one measured and its
`Volume` set so none stands far above or below the game's other sounds, and Creator Store candidates found for the
eight the effects helper thought a real sound would do clearly better.

### How it was measured
As for the gold clink (`../../gold-sound/NOTE.md`): in a playtest (client), each sound played on its own through an
`AudioPlayer` at its `Volume` and `Speed` straight into an `AudioAnalyzer`, read every frame; RMS is the highest
`RmsLevel`. The positional falloff in the game (x0.7 at 30 studs, x0.3 at 90) is not in these numbers. The two
references measured the same way in this run: the ticker's tick (`RollTick`) **0.102** and the KACHING (`LuckLand`)
**0.676**, matching `../../sound-logs/NOTE.md` (0.11 and 0.68).

### What was wrong
Eleven of the stand-ins were far too quiet for what they do. The worst:
- **HealPulse 0.003**: next to silent (the "Magic Glows" chime is a very quiet recording).
- **BurrowRumble 0.016, ChargeSnort 0.026, SummonRise 0.025, TankStep 0.028, TwistSting 0.035**: all under a third
  of a tick, though the snort and the twist stamp are things you should notice.
- **EnrageRoar 0.085**: a once-a-boss moment quieter than a tick.
- Too loud for how often they play: **ChargeImpact 0.241**, **MonsterFireball 0.132**, **MonsterThunk 0.116**.

### Bands
| Band | RMS | Sounds |
|---|---|---|
| Boss moments (once a boss or a wave) | 0.20 to 0.30 | SlamBoom, EnrageRoar, SummonCall (3 s long, every 9 s: 0.20), TwistSting (0.20) |
| Warnings a player must react to | 0.10 to 0.12 | SlamRise, ChargeSnort, FuseHiss, BurrowErupt, FuseBeep (0.10: a tick that repeats faster) |
| Single events | 0.08 to 0.16 | ChargeImpact 0.16, WardShatter 0.12, LeapWhoosh, LeapLand, BombFizzle, HealPulse, WardPulse, SplitPop 0.08 |
| Frequent small hits | 0.05 to 0.08 | WardCrack, ShieldBlock, SummonRise, BurrowRumble, TankStep, every monster shot (spit, splat, throw, thunk, ice, puff, fireball, fire hit, bolt) |

### Before and after (`Audio.Sfx`, Volume at the sound's Speed)
| Sound | Was: Volume, RMS | Now: Volume, RMS |
|---|---|---|
| SlamRise | 0.3, 0.073 | 0.5, 0.122 |
| SlamBoom | 0.75, 0.227 | 1, 0.303 |
| ChargeSnort | 0.25, 0.026 | 1.15, 0.120 |
| ChargeImpact | 0.5, 0.241 | 0.33, 0.159 |
| LeapWhoosh | 0.25, 0.080 | unchanged |
| LeapLand | 0.4, 0.059 | 0.55, 0.082 |
| FuseHiss | 0.25, 0.095 | 0.32, 0.122 |
| FuseBeep | 1.4, 0.060 | 2.3, 0.098 |
| BombFizzle | 0.3, 0.041 | 0.6, 0.082 |
| HealPulse | 0.3, 0.003 | 8, 0.080 |
| WardPulse | 0.3, 0.078 | unchanged |
| WardCrack | 0.25, 0.096 | 0.18, 0.069 |
| WardShatter | 0.35, 0.115 | unchanged |
| ShieldBlock | 0.16, 0.066 | unchanged |
| SplitPop | 0.45, 0.059 | 0.6, 0.079 |
| SummonCall | 0.45, 0.246 | 0.37, 0.202 |
| SummonRise | 0.3, 0.025 | 0.72, 0.061 |
| BurrowErupt | 0.6, 0.048 | 1.5, 0.121 |
| BurrowRumble | 0.18, 0.016 | 0.56, 0.049 |
| EnrageRoar | 0.8, 0.085 | 2.8, 0.296 |
| TankStep | 0.22, 0.028 | 0.4, 0.051 |
| TwistSting | 0.7, 0.035 | 4, 0.198 |
| MonsterSpit | 0.3, 0.038 | 0.47, 0.059 |
| MonsterSplat | 0.3, 0.042 | 0.43, 0.061 |
| MonsterThrow | 0.22, 0.064 | unchanged |
| MonsterThunk | 0.25, 0.116 | 0.17, 0.079 |
| MonsterIceHit | 0.3, 0.025 | 0.72, 0.061 |
| MonsterPuff | 0.28, 0.039 | 0.43, 0.059 |
| MonsterFireball | 0.3, 0.132 | 0.18, 0.079 |
| MonsterFireHit | 0.3, 0.095 | 0.25, 0.079 |
| MonsterBoltHit | 0.3, 0.024 | 0.75, 0.060 |

"Now" was measured again after the change, in a fresh playtest. `AudioPlayer.Volume` takes values up to 10 (checked:
5 and 10 read back), so HealPulse's 8 and TwistSting's 4 are allowed; a quiet recording raised that much is still
clean (HealPulse's loudest peak is 0.27 at 8).

### Candidates for a real sound
All free Pro Sound Effects sounds from the Creator Store (licensed for Roblox), measured at Volume 1 and Speed 1.
"Volume for the band" is the `Volume` that gives the band's RMS above. Sounds uploaded by players were left out on
purpose: several were ripped from other games.

| For | Asset id | Name | Length (audible) | RMS at 1 | Above 2 kHz | Volume for the band |
|---|---|---|---|---|---|---|
| SlamBoom (now Mid Boom 04, APM) | 9125404320 | Boom Impact Deep Distant Thumping Hits 36 | 2.96 s (1.97) | 0.281 | 0% | 1.07 |
| | 9113551995 | Boom Thump Rumble Deep Resonant Impact 1 | 4.56 s (2.04) | 0.357 | 0% | 0.84 |
| | 9126009571 | Subwoofer Impact Deep Rumbling Pops 2 | 0.63 s (0.35) | 0.469 | 0% | 0.64 |
| ChargeSnort (now a crab-monster roar, fast) | 9113634952 | Bull Goblin Snorts 7 | 1.27 s (1.08) | 0.056 | 21% | 2.1 |
| | 9113634765 | Bull Goblin Snorts 3 | 1.08 s (0.90) | 0.078 | 22% | 1.5 |
| | 9113636194 | Bull Grunts Snorts Constant 3 | 2.44 s (2.23) | 0.209 | 3% | 0.57 |
| FuseBeep (now "Tick", higher) | 9125933631 | Sharp Beeps High Pitch Descending Short Bursts 9 | 0.51 s (0.37) | 0.037 | 99% | 2.7 |
| | 9117060548 | Nasa Transmission Beep 4 | 0.53 s (0.32) | 0.062 | 100% | 1.6 |
| | 9126132982 | Tone Clusters Short Burst Of Soft Beep Tones 8 | 0.31 s (0.07) | 0.059 | 100% | 1.7 |
| WardCrack (now an ice block cracking) | 9125611419 | Ice Freeze Large Piece Crackles Liquid Nitrogen 3 | 2.47 s (2.34) | 0.574 | 87% | 0.12 |
| | 9113547370 | Bone Cracks 11 | 2.14 s (1.60) | 0.099 | 97% | 0.71 |
| WardShatter (now glass_shatter_01) | 9114615010 | Glass Smashes 7 | 2.06 s (1.00) | 0.231 | 96% | 0.52 |
| | 9113850618 | Coke Glass Smash 1 | 2.52 s (0.65) | 0.203 | 87% | 0.59 |
| BurrowRumble (now rock cracks, very low) | 9113222322 | Avalanche Rumble 8 | 4.99 s (3.25) | 0.119 | 0% | 0.42 |
| | 9113221411 | Avalanche Rumble 2 | 7.85 s (6.10) | 0.035 | 0% | 1.4 |
| | 9125885005 | Rocks Tumble Falling Down Cliff Grit Scattering 24 | 2.65 s (2.36) | 0.026 | 1% | 1.9 |
| EnrageRoar (now the crab-monster roar, deeper) | 9113985445 | Creature Roar Constant Deep Throaty Growls 2 | 2.67 s (2.12) | 0.168 | 6% | 1.8 |
| | 9113985598 | Creature Roar Mix Of Animals Gate Creaks 2 | 3.26 s (2.92) | 0.115 | 18% | 2.6 |
| TwistSting (now a date stamp, lower) | 9125482087 | Date Stamp Big Office Impact Squeak Reverberant 1 | 1.96 s (0.59) | 0.141 | 58% | 1.4 |
| | 9114025813 | Date Stamp Big Office Impact Good Squeak 8 | 1.43 s (0.92) | 0.040 | 59% | 5 |
| | 9125401226 | Boom Impact Deep Distant Thumping Hits 3 (a heavier sting) | 2.95 s (1.73) | 0.249 | 0% | 0.8 |

Dropped after measuring: Glass Smashes 1 (9114614607, RMS 0.012, nearly silent) and Giant Crab Monster Roar Growl 4
(9113980644, loaded as 0.11 s although the store lists 2.9 s).

Notes for picking:
- **FuseBeep** repeats faster as the blast nears, so a long beep smears; Tone Clusters 8 (0.07 s audible) stays a
  tick, Sharp Beeps 9 and Nasa Beep 4 ring for about a third of a second.
- **WardCrack** plays on every hit a bubble takes (at most every 0.12 s); both candidates ring longer than a second,
  so they would need a shorter cut or a higher `Speed`.
- **BurrowRumble** plays every 0.5 s while a burrower moves; Avalanche Rumble 8 is the steadiest of the three.

For the user: listen in a run (admin TOOLS, the Monsters buttons) and say which sounds are wrong; for any of the
eight above, name the candidate you like and the terminal will swap it in at the Volume in the table.
