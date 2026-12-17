# Balance model in Studio: what the playtests showed (PC, 2026-12-17)

The checks of `BRIEF.md` section 3, run in Studio on the data in `src/` (the sync of Part 1 of `../batch-2026-12-16/BRIEF.md` brought every script over; `python tools/verify_export.py`: 0 problems).

## 3a. Dice need rebirths: as the brief says

- Fresh profile, 1B Coins: Wooden to Ruby show their price and BUY; Amethyst and up a grey **REBIRTH 1** (… REBIRTH 5) with the lock chest. Tapping one flashes "Unlocks at 1 rebirth".
- The Amethyst pedestal in the lobby: "Unlocks at Rebirth 1 (price then: 1.8M Coins)" and a REBIRTH 1 button; tapping it flashes "Unlocks at 1 rebirth".
- The server: `ShopRequest("BuyDie", "Amethyst")` → `false Unlocks at 1 rebirth`; Ruby → `true Done`.
- After one rebirth: Amethyst, Obsidian, Crystal, Platinum BUY; Diamond REBIRTH 2.
- Prices in the panel: Gold 56K, Emerald 97K, Sapphire 170K, Ruby 300K, Amethyst 1.8M, Obsidian 3.5M, Crystal 7.2M, Platinum 16M, Diamond 27M.
- Looks: `dice-lock/NOTE.md` (2 rounds, desktop and phone). On the first open in a fresh Studio session the lock chest drew a moment late.

## 3b. Monster health matches the model: exactly

`WaveMath.Health` in a Play server, and spawned monsters' `MaxHealth` in game (daytime, game clock 9.3 to 9.6):

| World | Monster | Wave 1 | Wave 25 | Wave 50 | Wave 99 | Boss wave 10 | Boss wave 50 | Last boss |
|---|---|---|---|---|---|---|---|---|
| Grasslands | Goblin Raider | 160 | 325 (in game 325) | 680 (in game 680) | 2,898 | Elder Treant 19,571 | 63,843 (in game 63,843) | Verdant Colossus 1,166,179 |
| Desert | Dune Scuttler | 9,120 (in game 9,120) | 84,869 | 866,717 (in game 866,717) | 82,368,377 | Emperor Scorpion 92,362 (in game 92,362) | 3,802,723 (in game 3,802,723) | Sunscorched Minotaur 629,587,840 |
| Snow | Frost Crawler | 6,060,800 | 19,546,685 | 66,192,015 | 722,905,055 | | | |

Also in game: Grasslands Elder Treant at wave 25, 30,491; Desert Dune Scuttler at wave 10, 21,051.

**Does a Desert boss still read as a boss?** By its numbers it has about 4.4x a regular monster's health at wave 10 (92.4K against 21K); Grasslands keeps about 94x. It keeps its size, name card and boss bar, but against a defence that holds the horde it will go down about as fast as a few regular monsters. That is the model's choice (the hordes are what stop you). I only spawned it for the numbers and didn't play a Desert boss wave for the feel, so the user should judge it in play.

## 3c. Hits on structures grow with the monsters: exactly

`WaveMath.StructureDamage`: Grasslands 6.00 / 20.12 / 67.47 at waves 1 / 50 / 99, last boss 6,915.35; Desert 13.95 / 1,326.08 / 126,023.6, last boss 13.83M; Snow 7,636.6 / 83,401.9 / 910,860.4.

In game, a Razor Halo at Desert wave 50 took hits of exactly 1,326.08 from Dune Scuttlers (six in a row), and from the other walkers their own share (Damage x the same world strength): Tomb Guard 1,872.11, Tomb Archer 2,184.13, Tomb Behemoth 4,056.24 (and 2,652.16 / 4,368.26 when two landed in the same tick).

## 3d. A fresh profile's first run: ended at wave 22, far short of the model

**The run (2026-12-17, PC):** a fresh profile (300 Coins, Luck 1, Wooden die), solo Grasslands, Auto Roll and AUTO WAVE
on, no DEBUG help. A test-only bot in the Client DM played it: it placed its 3 best turrets (and swapped in a better
one as it came), sold everything else every 20 s, picked the first augment, and walked to every gold pile within 110
studs of the plaza whose nearest monster was more than 24 studs away (only while above 40% health), else back to the
plaza centre. It doesn't dodge or kite, so it is a weaker player than a person; treat its wave as a lower bound.

| | Studio (bot) | Model (brief) | Model (today's `out/data.json`, rerun on the PC) |
|---|---|---|---|
| Run ended | GameOver at wave 22 (the horde, not a boss) | about wave 79 | wave 59 lost (59 cleared) |
| Time | 10 min 31 s of run time (12 min with the lobby) | about 31 min | 26 min |
| Wave 50 | not reached | about 16 min, about 144K Coins | |
| Coins made | 17,047 (17,347 with the start) | | 234K kill Coins |
| Gold picked up | 12,352 of 13,649 dropped = **90%** | 85% guessed | |
| Rolls | 328 (Luck x1.5 at the end from an augment) | 193 item rolls by wave 22 | |
| Load at wave 22 | lost | 0.24 (the defence 4x what the wave needs) | |

- **Wave times:** wave 1 at 42 s, 5 at 2:00, 10 at 3:32, 15 at 6:08, 20 at 8:01, 21 at 9:22 (after the wave-20 boss
  and its augment pick), 22 at 9:57; the bot died 21 s into wave 22 with 112 to 143 monsters alive.
- **Its turrets were Uncommon:** Golden Dandelion Mortar (1 in 50), Golden Pepper Spitter (1 in 45), Golden Mint Frost
  Fountain (1 in 65); its best pull was a structure (Iron Spike Ring, 1 in 2,500), which it doesn't place.
- **What the model misses:** monsters destroyed 2 of its 3 best turrets during the run. Run Stats at the end: #1
  Rainbow Rusty Ballista 285K damage (36% of all turret damage), **Gone**; #2 Golden Dandelion Mortar 267K, placed;
  #3 Dandelion Mortar 140K, **Gone**. Turrets stand round the player, monsters hunt the player and attack what blocks
  their way (D7), and a destroyed turret is gone for good (D4). The model keeps every turret for the whole run.
- **The brief's 79 / 31 min vs the model today:** run from today's `tools/balance/out/data.json`, the model's first run
  is lost at wave 60 after 26 min, not wave 79 after 31 min; something in the data changed since the brief's numbers.
- **Roll Speed hex 1 (80 Coins):** affordable many times over after the first run (17K Coins).
- **Verdict:** more than 5 waves from the model, so by the brief: the model's guessed constants need measuring (the
  gold share is now measured: 90%), and turret losses aren't in the model at all. A person who kites would last
  longer than the bot; how much longer needs a person's run (the user's, or the co-op test).

## 3e. The new turrets and structures: built and checked

The 7 turret variants didn't exist (each turret drew its design's base look). Built in `Util.TurretDesigns` and checked over four rounds, desktop and phone, placed in a run, in the bag and in the Index; the 5 fortresses checked placed at desktop and phone size. Looks, critiques and screenshots: `items/NOTE.md`.
- **Fixed on the way:** Thunderforge's toy-orange bronze, Starstorm's magenta, the Aurora Halo reading as the gold angel lance, and the two white-winged turrets (Aurora Halo, Seraphfall) blooming into white shapes on the phone (now night-blue and azure bases).
- **Structures:** no change needed; each reads as a distinct fortress.

## 3f. Strong turrets still clear Grasslands fast: yes, the 7 new ones too

One turret at the plaza, Grasslands wave 99, then the wave-100 boss wave (table: `turret-hordes/NOTE.md`, "Expansion 4 turrets").

| Turret | Tier | Wave 99 | Boss dead (s into wave 100) | Model, slowest of the tier (wave 99 / boss) |
|---|---|---|---|---|
| Thunderforge Railgun | Mythic | 28.6 s | 0.4 s | 20 s / under 1 s |
| Starbinder Arbalest | Divine | 30.2 s | 9.0 s | 16 s / under 1 s |
| Seraphfall Mortar | Divine | 30.6 s | 6.6 s | 16 s / under 1 s |
| Comet Tail Prism | Celestial | 39.8 s | 20.2 s | 7 s / under 1 s |
| Aurora Halo Lance | Celestial | 27.2 s | under 1 s | 7 s / under 1 s |
| Supernova Howitzer | Cosmic | 32.6 s | 16.0 s | 11 s / under 1 s |
| Starstorm Coil | Cosmic | 32.8 s | 19.0 s | 11 s / under 1 s |

- **Against the model:** the model counts only the seconds of damage; in Studio a wave also takes as long as its 900 monsters need to spawn (about 22 s at the rush pace) and walk in, so nothing finishes under about 27 s. The long-range turrets sit at that floor; the short-range ones (Beam, Cannon, Tesla) wait for the horde to walk into their range, and their bosses die when they get there (16–20 s in). None is far slower than the older turrets of its role.
- **Slowest strong turret on Grasslands:** still Aurora Ice Spire (Legendary Frost, 48.7 s, the 2026-12-16 rerun); of the new ones, Comet Tail Prism (39.8 s, a Beam).
- **The other 37** weren't run again: since their rerun (2026-12-16, on today's 900-monster waves) no turret number and nothing in Grasslands changed (Grasslands is pinned).

## 3h. The last boss takes 2 hits: yes

- Grasslands, wave 100, fresh profile: max health 1,152. The Verdant Colossus hit for exactly **670.79** (1,008 → 337, after 144 of chip damage from the horde; alone that is 1,152 → 481). Its second hit killed (60.76 → dead).
- Desert: the Sunscorched Minotaur hit for **1,255.92** of 1,959 max health; the second hit kills.
- Other bosses unchanged: the Orc Warlord at Grasslands wave 90 hit for 540.23 of 900.

## 3i. Rebirth steps count solo runs only: solo half yes, co-op half not run

- Fresh profile: "Reach wave 50 solo to rebirth" and "Solo: wave 0/50".
- Solo Grasslands, `SetWave 49`, waves 49 and 50 finished: "Rebirth unlocked! Open REBIRTH in the lobby" as wave 50 ended; the bar read "Wave 50 reached solo". REBIRTH (with its CONFIRM?) gave rebirth 1 and the next step "Clear World 1: Grasslands solo", "Solo: 0/1 worlds cleared".
- After `UnlockWorlds` and 5 rebirths, a 6th answered "Clear World 8: Sky Realm solo again to rebirth".
- Looks: on a phone the longest text shrank to about 6 px, so it wraps over two lines now (`RebirthPanel`); `rebirth-solo/NOTE.md`.
- **Not run:** the co-op toast. It needs two players in Test > Local Server, which the Studio tools can't start; one player can't fake it (the server counts the players in the run).
