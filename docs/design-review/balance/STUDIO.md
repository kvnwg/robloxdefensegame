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

## 3d. A fresh profile's first run

(below)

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
