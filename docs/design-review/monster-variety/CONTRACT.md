# Monster variety: the contract between data, server and client (2026-12-18)

The plan is `PLAN.md` in this folder. This file fixes the names the parts share, so the server, the client effects
and the data can be built at the same time. If a name here has to change, change it here first.

## Who owns which files

| Part | Owner | Files |
|---|---|---|
| Monster data | main session | `Data.Enemies` (new monsters, minions, `Abilities`, `Power`), `Data.Worlds` (`Roster` with `LastWave`, `Bosses` with pairs, `Twists`), `Data.Fx` (boss card titles) |
| Shared tuning (written first by the main session, the server may add keys) | server agent | `Data.MonsterPowers`, `Data.WaveTwists`, `Data.Elites` |
| Server | agent "monster-powers-server" | new `Services.MonsterPowers`; `EnemyService`, `EnemyModels`, `RunManager`, `Util.WaveMath`, `Util.HitReactRules`, `TurretService`, `BarracksService`, `StructureEffectService`, `ManningService`, `CombatService`, `CoinDropService` / wherever kill Coins are paid, `Util.CoinsByWave`, `PlayLog`, `Data.Admin` |
| Client | agent "monster-powers-fx" | new `Controllers.MonsterFxController`, new `Data.MonsterFx`; `HUDController` (twist tag, boss bar for pairs and rage), `BannerController` (twist line, two-boss card), `EnemyHitReactController`, `EnemyAnimController`, `DamageNumbersController`, `Data.Audio` |
| Models | agents "monster-models" | `tools/voxel/acts/<world>.py`, new bases in `tools/voxel/monsters/`, generated `src/ServerStorage/MapTools/VoxelMonsters/*.lua`, previews |
| Balance | main session | `tools/balance/*` |

Nobody but the main session edits `docs/FIXES.md`. Agents don't commit.

## Data shapes

**`Data.Enemies` entries** (new fields; old ones unchanged):
- `Abilities = { "Charge", "Summon", ... }`: power names from `Data.MonsterPowers` (Charge, Leap, Split, Explode, Heal, Ward, Shielded, Tank, Ranged, Swarm, Burrow, Summon, Enrage, Slam, Phase). Old names: `SummonMinions` means `Summon` (`MonsterPowers.Renamed`); `Thorns` is ignored.
- `Power = { <Name> = { ...overrides... } }`: per monster, over the defaults. The keys that only make sense per monster:
  - `Summon.Minion` and `Split.Minion`: an Enemies id or a list of ids (one is picked per minion).
  - `Ranged.Projectile`: Glob, Arrow, Shard, Spore, Fireball, Bolt, Spear.
- `Minion = true`: never in a roster; only called by a Summon or a Split.
- `Look`: the fallback model archetype, used until the monster's `Kit` exists in `ServerStorage.MonsterKit`.

**`Data.Worlds.<w>`:**
- `Roster` entries: `{ EnemyId, FirstWave, LastWave, Weight }`. `LastWave` is optional (no end).
- `Bosses` entries: `{ EnemyId = "A", Waves = { n } }`, or a pair: `{ EnemyIds = { "A", "B" }, Waves = { n }, HealthMult = 0.6 }`.
- `Twists` (optional): the order of twist ids for this world. The default is `Data.WaveTwists.Order`.

**`Data.MonsterPowers`, `Data.WaveTwists`, `Data.Elites`:** see the files. Their comments are the spec.

### How much health a wave brings (balance, added 2026-12-18)
- **Weight is a share of monsters.** A roster `Weight` is the monster's share of the monsters that come. A Swarm monster comes as a pack, so it is picked `Weight / Pack` as often (`PickWeight`, `WaveMath.PickEnemy`); packs don't change the mix (`WaveMath.MixShares`).
- **Casts don't make difficulty jump.** `Waves.MixFrom` (25 in worlds 1 to 5): after that wave, a regular monster's health is x `WaveMath.MixScale(world, wave)` = `MixHealth(MixFrom) / MixHealth(wave)`. `MixHealth` is the cast's average `Health x SplitFactor`, x (1 + `EliteChance` x (`Elites.HealthMult` - 1)). Summoned minions and split copies are regular monsters, so they get it too.
- **Twist waves keep a normal wave's health.**
  - Count: x `WaveMath.TwistCountMult`, clamped to `WaveTwists.MinCountMult` .. `MaxCountMult` (0.3 .. 3).
  - Health: each regular monster x `WaveMath.TwistHealthMult` (what the clamp cut off; 1 when not clamped).
  - Spawning: `RunManager` divides the spawn wait by `TwistCountMult`, so a twist wave spawns in the same time.
  - The Swarm twist picks `Abilities = { "Swarm" }`, flying or not.
- **The balance model mirrors all of this** in `tools/balance/monsters.py`. `python3 tools/balance/monsters.py --check` runs the game's `WaveMath` with Lune and compares every wave of worlds 1 to 5. Change both together. On 2026-12-18 it found 0 differences.

## Server to client

### Model attributes
These are set by the server on enemy models (`workspace.Enemies.*`). Times are `workspace:GetServerTimeNow()`. An attribute is nil when it doesn't apply.

| Attribute | Type | Meaning |
|---|---|---|
| `NoStop` | bool | It can't be hit-stopped right now: a Tank always, a Charge while dashing, a Leap in the air, while Burrowed. Clients don't hold its walk or rock it back. It still flashes white (D22). |
| `Ward` | number 0..1 | The share of its shield left. It drops when hit (crack flash) and goes to 0 when broken (shatter), then nil. Written at most 10 times a second per monster, rounded to 0.05. |
| `ChargeAt`, `ChargeWindup`, `ChargeDash`, `ChargeDir` | number, number, number, Vector3 | The wind-up began at `ChargeAt` and lasts `ChargeWindup`. Then it dashes for at most `ChargeDash` along `ChargeDir` (flat, unit length). Cleared when the dash ends. |
| `LeapAt`, `LeapSeconds` | number, number | The jump began; the monster is in the air for `LeapSeconds`. Cleared after landing. |
| `FuseAt`, `FuseSeconds` | number, number | The fuse was lit; it blows at `FuseAt + FuseSeconds`. |
| `Burrowed` | bool | It is under the ground (the server keeps the model below the surface; the client draws a mound trail at ground level above it). |
| `Enraged` | bool | A boss under its Enrage health. |
| `SlamAt`, `SlamPos`, `SlamRadius`, `SlamSeconds` | number, Vector3, number, number | The telegraph began. The slam lands at `SlamAt + SlamSeconds` on the circle at `SlamPos` (ground height). Cleared after it lands. |
| `Born` | number | When it came out of a split or a summon. The client plays its entrance: a split copy hops out spinning, a summoned minion rises out of the ground (it doesn't scale it in: that would fight the server's sizes and the walk squash). |
| `BornFrom` | string | Set with `Born`: "Split" or "Summon", how it came. The client picks the entrance (a hop out of the split, a rise out of the ground) from it, also when the unreliable `Split` / `Summon` event was dropped. |
| `Elite` | string | The elite kind (`Data.Elites` id). |

Existing attributes stay as they are: `EnemyId` (always the real Enemies id, also for bigger copies), `IsBoss`, `Health`, `MaxHealth`, `Scale`, `HitAt`, `Frozen`, `Dead`, `DeathFrom`.

### `Remotes.MonsterFx`
An `UnreliableRemoteEvent` in `ReplicatedStorage.Remotes`, made by `Services.MonsterPowers`. Use FindFirstChild, else Instance.new, as `StructureEffectService` does for `LaunchPad`.
- **Sending:** the server sends at most one batch a frame, `FireAllClients(batch)`. `batch` is an array of events, kept under about 800 bytes a packet.
- **Events:** each event is a table with `K` = its kind:

| K | Fields | When |
|---|---|---|
| `Heal` | `P` Vector3, `R` radius, `T` array of Vector3 (at most `ShowTargets`): the healed monsters' root positions | a healer pulses |
| `Ward` | `P`, `R` | a warder pulses |
| `Shot` | `F` from, `T` to, `J` projectile kind, `D` travel seconds, `S` splash radius or nil | a ranged monster or boss shoots (one event per shot of a volley) |
| `Explode` | `P`, `R`, `E` the elite kind id ("Explosive") for an Explosive elite's death blast, nil for a bomber | a bomber or an Explosive elite blows up |
| `Pop` | `P` | a bomber killed before its fuse ended (no blast) |
| `Split` | `P`, `Z` the parent's Scale | a splitter died and split |
| `Summon` | `P`, `R` | a boss calls minions |
| `Slam` | `P`, `R` | a slam lands (the telegraph was the attributes) |
| `Dive` | `P`, `Z` | a burrower goes under |
| `Surface` | `P`, `Z` | a burrower comes up |
| `Impact` | `P`, `Z` | a charge hits something |
| `Land` | `P`, `Z` | a leap lands |

- **Where `P` is:** at ground height for `Explode`, `Slam`, `Summon`, `Dive`, `Surface`, `Impact` and `Land`; at the monster's root (its PrimaryPart, where `EnemyService` puts it every frame, without the small walk bob) for `Heal`, `Ward`, `Pop` and `Split`. `Z` is the monster's `Scale` (its `Size`).
- **Together:** a boss's `Land` (a leap with `LandRadius`) or `Surface` (an eruption with `EruptRadius`) is sent in the same batch as its `Slam`, with the same `P`. The `Slam` draws the ring and the shake; the `Land` / `Surface` draws only its own dust.

### RunState attributes
- `Twist` (string): the wave's twist id, or "".
- `BossName` (string): for a pair, both names joined with " & ".
- `BossHealth`, `BossMaxHealth` (number): summed over the wave's living bosses.
- `BossEnraged` (bool): any of them is enraged.

### Announce
- `WaveStart` adds `Twist` (id or "") and `BossNames` (array). `BossName` stays the joined string.
- `BossSpawn` keeps `{ BossName }` (the joined string).

### `Remotes.DamageFx` flags
On top of today's flags (1 Turret, 2 Mine, 4 Other, 8 big hit, 16 boss):
- **32:** part of the hit was blocked by a front shield. Shown as a steel-blue number, with a blue spark at its position.
- **64:** the hit went into a Ward or Armored shield. Shown as a pale cyan number.

## Server notes (for "monster-powers-server")
- **Bigger copies:** elites, Brutes, splits into itself. `EnemyModels` caches templates by `enemy.TemplateKey or enemy.Id`. A copy is a shallow copy of the entry with its new `Size` and `TemplateKey = Id .. "@" .. size`. It keeps `Id`.
- **Burrowed monsters can't be targeted:** turrets, soldiers, structure effects, bells, pads and manned turrets skip them. The simplest way is for `EnemyService:GetEnemies()` to leave them out; check every caller.
- **Tank:** `EnemyService:Damage` skips the hit stop while `NoStop`. `Fling` and `Lure` skip Tanks.
- **Coins:** minions and split copies pay their `CoinFrac`, elites `CoinMult`. A bomber's own blast pays nothing.
- **Wave count:**
  - Swarm packs count each monster toward the wave's total.
  - Summoned minions and split copies don't count toward it.
  - The wave still ends only when `EnemyService:Count()` is 0.
- **`Util.WaveMath`:** pure, and read by the balance tools through Lune. Only add to it; don't change existing signatures. Needed:
  - `PickEnemy` respects `LastWave` (and an optional twist);
  - `BossesFor(world, wave)` returns the list of `{ EnemyId, HealthMult }`; `BossFor` stays (first boss);
  - `ActiveRoster(world, wave)`;
  - `TwistFor(world, wave)` returns the twist table or nil;
  - the twist count rule (`Data.WaveTwists` HpMult): `TwistCountMult`, `TwistHealthMult`, `WaveCount`;
  - `EliteChance(wave, twist)`;
  - for the balance model and `MixScale`: `MixShares`, `SplitFactor`, `MixHealth`, `MixScale`, `Pack`, `Power`, `Abilities`.
- **Admin TOOLS, a "Monsters" section:** spawn any monster by id near you; force the next wave's twist (each twist); spawn an elite of each kind; "Power log", which prints how often each power went off this run (`[MonsterPowers] Charge 12, Leap 4, ...`). The PC uses the Power log as proof.
- **`PlayLog`:** a column for the twist, and one for the elites spawned this wave.
- **Cost:** `MonsterPowers.TickHz`, staggered. Heal, Ward, Summon and Explode search a spatial grid. Nothing loops over every monster per monster per frame.
