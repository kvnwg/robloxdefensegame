# Monster variety: plan (2026-12-18)

Asks (`docs/FIXES.md`, 2026-12-18):
- "also i need more monster variance, playing against the same monsters for 100 rounds is so boring"
- "please bal;ance accordingly"

## What is wrong today

- **Same cast all run.** Every world has 6 regular monsters. All 6 are in by wave 25 (`FirstWave` 1, 5, 8, 12, 18, 25) and stay until wave 100, only stronger. Nothing ever leaves (`WaveMath.PickEnemy` has no last wave).
- **Same boss five times.** Each world has 3 bosses: one for waves 10 to 50, one for 60 to 90, one for 100.
- **The monster powers are only labels.** Of the 8 names in `Data.Enemies` `Abilities`, only `Phase` (ghosts walk through walls) does anything. `Ranged`, `Shielded`, `Swarm`, `Tank`, `Thorns`, `SummonMinions` and `Enrage` change nothing. Monsters differ only in their numbers and looks: a "Ranged" spitter walks up and hits you like the rest.

## What changes

1. **Four acts per world.** Waves 1 to 25, 26 to 50, 51 to 75 and 76 to 100 each have their own cast.
   - Roster entries get a `LastWave`, so old monsters leave while new ones join, all the way into the 90s.
   - Each act brings 2 or 3 new monsters. By wave 80 none of the first act's monsters are left.
2. **Every monster fights in its own way.** Thirteen powers do what they say, and each one shows on screen (see Powers). The old labels are replaced.
3. **A different boss every boss wave.** Ten boss waves per world bring eight bosses, one wave with two bosses at once, and the world's final boss. Each boss has two or three moves.
4. **Wave twists.** Waves 15, 25 and so on to 95 (wave 5 too until 2027-01-01) get a twist from a rotating list: a stampede, a swarm, brutes, a siege or an elite wave. The twist is shown in the WAVE banner and on the wave card. A twist changes what comes, not how much: a twist wave carries about the same total health as a normal wave.
5. **Elites.** From wave 21 on, a few monsters (1% rising to 3% at wave 100, 15% in an elite wave) are elites:
   - bigger and tougher, and they pay more;
   - each has one power you can see (Swift, Armored, Regenerating or Explosive) in its own colour.
6. **Balanced** (the "please balance accordingly" line). The balance model counts every power, minion, twist and elite (see Balance) and is re-tuned to the same targets.

Worlds 6 to 8 are paused (COMING SOON). Their monsters keep their data. Only `Abilities` names that no longer exist are renamed.

## Powers (`Data.MonsterPowers`, server `Services.MonsterPowers`, client `Controllers.MonsterFxController`)

**How powers are set up:**
- **Where they live:** a monster's `Abilities` list names its powers. `Power = { <Name> = { ...overrides } }` sets them per monster, over the defaults in `Data.MonsterPowers.<Name>`.
- **Bosses:** a `Boss` sub-table in the defaults overrides them for bosses.
- **Later starts:** a power can start later in the run with `From = <wave>`.
- **Server:** it decides everything.
- **Clients:** they draw from model attributes and a `Remotes.MonsterFx` unreliable event. Every telegraph a player must react to uses an attribute (reliable), not the unreliable event.

**Cost:**
- 300 monsters at once must stay smooth.
- Each power ticks at most 5 times a second per monster, staggered.
- Area powers (Heal, Ward, Summon space) use a spatial grid, never a loop over every monster per monster.

**Hit stop (D22):** the server's stop and the client's rock both read `Util.HitReactRules`. Unstoppable monsters (Tank, a dashing Charge, a Leap in the air, Burrowed) can't be stopped, and the client must agree. They still flash white.

| Power | Who | What it does | What you see |
|---|---|---|---|
| **Charge** | boars, hounds, yetis, jackal skeletons; bosses | Its target (structure or player) is 12 to 30 studs ahead. It stops and paws for `Windup` 0.55 s, then dashes `SpeedMult` 3x for up to `Dash` 1.2 s in a straight line. The first thing it hits takes `HitMult` 2x its hit, and it is dazed 0.6 s. `Cooldown` 5 s. Bosses: `Windup` 0.9, `Dash` 1.6, and they plough on through regular structures, hitting each one. | Wind-up: it rears back, its eyes glow red, dust kicks up. Dash: a dust trail and speed lines. Impact: a thud and a small shake if near. Attribute `ChargeAt` (server time the wind-up began), `ChargeDir`. |
| **Leap** | spiders, wolves, mimics, gargoyles, frost crawlers | When a structure blocks it, or its target is 14 to 40 studs away, it jumps in an arc (`Height` 10, `Seconds` 0.9) to land just past the blocker or next to its target. It uses the launch pad arc (`EnemyService` Knock with Arc). `Cooldown` 6 s. Bosses land with a small Slam. | Crouch, dust on take-off, the arc, a landing puff. Attribute `LeapAt`. |
| **Split** | slimes, puffcaps, bloat lord, slime kings | On death it splits into `Count` 2 smaller copies (`Minion` id, or itself at `SizeMult` 0.6, each `HealthFrac` 0.35 of the parent's max). Copies never split again unless their own data says so (slime kings split into princes, princes into slimes). They pay `CoinFrac` 0.3. | A wet pop and the copies bounce out (attribute `Born` = server time, the client scales them in from 0.3). |
| **Explode** (bombers) | goblin sappers, frost imps, bloaters, cinder bombs | It runs at the nearest structure within `TargetRadius` 90 studs (a player if there is none). In reach it lights a `Fuse` of 1 s and stops. Then it blows up: every structure within `Radius` 11 takes `StructureMult` 6x its structure hit, every player in it 2x its hit. Killed before the fuse ends: it only pops, no blast. No Coins from its own blast. | A spark on its fuse all the time; a lit fuse blinks red and white faster and faster with a hiss; then the "Mine" explosion and a shake nearby. Attribute `FuseAt`; event `Explode {pos, radius}`. |
| **Heal** | goblin shaman, sun priest, snow spirit, bog hag, ash acolyte; some bosses | Every `Every` 3 s, it heals up to `MaxTargets` 12 monsters within `Radius` 18 by `Frac` 8% of their max health (not itself). Bosses heal for `BossFrac` 2%. | A green ring pulses out from its staff, and green plus signs rise from the healed. Event `Heal {pos, radius, list of healed positions (at most 8)}`. |
| **Ward** (shield giver) | dust devil, rime wraith, marsh wraith, ember jelly; some bosses | Every `Every` 6 s, it gives up to `MaxTargets` 8 monsters within `Radius` 16 (and itself) a shield of `Frac` 40% of their max health. The shield takes damage before health and doesn't stack; a new pulse only refills it. | A see-through bubble in the world's shield colour round each warded monster (one part each, only on screen within 160 studs), a crack flash when hit, a shatter when broken. Attribute `Ward` = shield fraction left (0 to 1); event `Ward {pos, radius}`. |
| **Shielded** (front shield) | shield beetles, tomb guards, rusted knights, frozen draugr, mud crabs, fire ants | It takes `Block` 60% less from single shots that hit it from the front (within `Arc` 70 degrees of where it faces). Blasts, beams, pierce lines and lightning go round it at full damage, and so does anything from the side or behind. | A blue spark on its shield and a steel-blue damage number (new DamageFx flag 32). |
| **Tank** (unstoppable) | brutes, hulks, ogres, gargoyles | No hit stop. Launch pads can't throw it, and bells can't lure it. Its hits on structures do `StructureMult` 2.5x. | Heavy footfalls: a dust puff every step, the ground shakes under big ones. It still flashes white (D22) but doesn't rock back. |
| **Ranged** | archers, spitters, casters, ink and spore throwers, frost eyes, ash clouds; some bosses | It stops at `Range` 34 studs from its target and shoots every 1/AttackRate. The shot lands after its travel time (`ProjectileSpeed` 60). It can hit players above `ReachHeight`, so a roof is no longer safe from it, and it hits structures from afar. Bosses fire a `Volley` of 3 lobbed shots at structures or players within 60 studs, each hitting a `Splash` of 6 studs. | The projectile flies (`Projectile` per monster: Glob, Arrow, Shard, Spore, Fireball, Bolt, Spear) and splats where it lands. Event `Shot {from, to, kind, travel}`. |
| **Swarm** (packs) | bats, hornets, wasps, midges, wisps, sprites, rats, jackals, icicle dashers | Spawns as a pack of `Pack` 3 to 4 at once, close together. Each counts toward the wave's total. | Tight packs. |
| **Burrow** | sand wyrm, lava wyrm, mire leech; boss wyrms and the emperor scorpion | From `From` 140 studs out, it dives and travels underground at `SpeedMult` 1.3x, untargetable: turrets, soldiers, bells and pads ignore it. It surfaces within `Until` 26 studs of its target, or after `MaxSeconds` 9 s. Once per life. Bosses dive at 75% and 40% health and erupt with a Slam. | A dirt mound trail moving along the ground (the model is under the ground), then an eruption of dirt as it surfaces. Attribute `Burrowed` (true while under). |
| **Summon** | bosses | Every `Every` 9 s it calls `Count` 4 of its `Minion` (one id or a list) around itself, at most `Max` 16 of its minions alive. Minions pay `CoinFrac` 0.5 and don't count toward the wave's total, but the wave waits for them. | A ring in the world colour, and the minions rise out of the ground. Event `Summon {pos, radius}`. |
| **Enrage** | bosses | Below `Below` 50% health: speed 1.35x, attack rate 1.5x, hits 1.3x. | A red glow and steam on the boss, a roar, the boss bar turns red. Attribute `Enraged`. |
| **Slam** | bosses | Every `Every` 9 s, when a player or structure is within `Trigger` 24 studs, it telegraphs a circle of `Radius` (5 studs x its Size) for `Telegraph` 1.3 s. Then it slams: every structure in the circle takes `StructureMult` 3x its structure hit, and every player in it its hit. A player can step out of the circle. | A red circle on the ground that fills over the telegraph, then a shockwave ring, dust and a shake. Attributes `SlamAt`, `SlamPos`, `SlamRadius`. |
| **Phase** | ghosts (worlds 7 and 8) | As today: walks through walls. | As today. |

Retired names: `Thorns` (removed), `SummonMinions` (now `Summon`).

## Elites (`Data.Elites`)

- **Who:** from wave `From` 21, each regular spawn (not minions, not bosses) has a `Chance` from 1% at wave 21 rising to 3% at wave 100; an elite wave makes it 15%.
- **Stats:** an elite is `SizeMult` 1.3x, `HealthMult` 4x, `DamageMult` 1.5x, and pays `CoinMult` 4x.
- **Kinds:** one, picked at random:

  | Kind | Colour | Power |
  |---|---|---|
  | Swift | yellow | 1.5x speed |
  | Armored | blue | its own Ward shield of 60%, refilled 8 s after it breaks |
  | Regenerating | green | heals 3% a second if not hit for 2 s |
  | Explosive | orange | blows up when it dies: structures within 10 studs take 5x its structure hit |

- **On screen:** a ring of light under it in the elite's colour, a soft glow, and a small badge over its health bar (the health bar gets a gold edge). Model attribute `Elite` = kind.

## Wave twists (`Data.WaveTwists`)

- **When:** waves 15, 25 and so on to 95, never on a boss wave. The world's `Twists` order rotates through them (default: Stampede, Swarm, Siege, Brutes, Elites, as if wave 5 had the first one, so each later wave keeps its twist).
- **Not wave 5** (`From = 15`, 2027-01-01): in a new player's first run its STAMPEDE broke the Common turrets before they could stop it (`docs/design-review/balance/MODEL.md`, section 8).
- **No twist fits:** if no monster of the twist's kind is in the current act, the next twist in the list is taken.
- **Not harder:** a twist wave carries `HpMult` (1.0) of a normal wave's monster health. Its count is the normal count x the normal mix's average health / the twist mix's (`WaveMath.TwistCountMult`, kept within 0.3 to 3x); what that limit cuts off goes into each monster's health (`TwistHealthMult`). Its monsters spawn that many times as fast, so the wave spawns in the same time.

| Twist | Name shown | What comes |
|---|---|---|
| Stampede | STAMPEDE | only runners, chargers and leapers of the act; more of them |
| Swarm | SWARM | only the pack monsters of the act (Swarm), flying or not; up to 3x as many |
| Siege | SIEGE | bombers and ranged monsters of the act (plus a few tanks) |
| Brutes | BRUTES | only tanks and shielded monsters, 1.25x bigger, few of them |
| Elites | ELITE WAVE | the normal mix, 15% elites |

- **Measured** (balance model, 2026-12-18): every twist wave's health matches its normal wave's. Waves whose twist leaves out the act's healers and warders (late Siege and Brutes waves) take 15 to 25% less to kill: a breather, not a spike.

- **On screen:** RunState `Twist` (id, "" otherwise). The WAVE banner gets a second line with the twist name in its colour, the wave card a small tag beside WAVE N. No explaining text (D34).

## Bosses per wave

A `Bosses` entry is `{ EnemyId = "...", Waves = { n } }`, or a pair: `{ EnemyIds = { "A", "B" }, Waves = { n }, HealthMult = 0.6 }`.
- `WaveMath.BossFor` keeps returning the first boss, and `WaveMath.BossesFor` returns the list.
- With two bosses, the boss bar shows both names ("ORC WARLORD & GOBLIN CHIEF") and their summed health.
- A new boss copies the Health, Damage, AttackRate and CoinReward of the old boss of its tier:
  - the wave-10 boss for waves 20 to 50;
  - the wave-60 boss for 70 and 90.

  So boss strength by wave stays as tuned. Sizes are 3 to 3.5 for waves 10 to 50 and 4 to 4.5 for 60 to 90.

## The casts

"Act" columns give `FirstWave` to `LastWave`. **Kit** names `ServerStorage.MonsterKit.Vox<Kit>`: a base monster as drawn (lower case), or a variant (`tools/voxel/variants.py`). **New** marks a kit that doesn't exist yet. Minions are not in the roster, only called by bosses or splits.

### 1 Grasslands: the farm road, the goblin warband, the wild wood, the barrow ruins
| Monster | Role / power | Waves | Weight | Kit |
|---|---|---|---|---|
| Goblin Raider (ThistleWalker) | grunt | 1-55 | 10 | goblin |
| Wild Boar (DashHare) | Charge | 5-60 | 6 | boar |
| Bat Swarm (GnatSwarm) | flyer, Swarm | 8-50 | 5 | bat |
| Spitter Slime (SpitterToad) | Ranged (Glob) | 12-50 | 4 | slime_pink |
| Shield Beetle | Shielded | 18-75 | 3 | rhino_beetle |
| Grizzly Brute (BoulderBrute) | Tank | 25-80 | 3 | cave_bear |
| Goblin Shaman | Heal | 26-70 | 2 | goblin_shaman |
| Goblin Sapper | Explode | 30-75 | 3 | **GoblinSapper** (new base: a goblin running with a big black bomb overhead) |
| Giant Rat | runner, Swarm (packs of 3) | 34-80 | 6 | giant_rat |
| Timber Wolf | Leap | 51-100 | 6 | **WolfTimber** |
| Hornet Swarm | flyer, Swarm | 51-100 | 5 | wasp |
| Puffcap | Split | 56-100 | 5 | **ShroomlingField** (brown cap, cream spots) |
| Rusted Knight | Shielded | 76-100 | 3 | **LivingArmorRust** |
| Barrow Archer | Ranged (Arrow) | 76-100 | 4 | **SkeletonArcherBarrow** |
| Ruin Gargoyle | Tank | 81-100 | 3 | **GargoyleRuin** |

| Wave | Boss | Moves | Kit |
|---|---|---|---|
| 10 | Tusk Matriarch | Charge, Summon Wild Boars | **BoarMatriarch** |
| 20 | Elder Treant (HollowStump) | Ward, Slam | treant |
| 30 | Goblin Chief | Summon Goblin Raiders and Sappers, Enrage | **GoblinChief** |
| 40 | Brood Mother | Summon Spiderlings (her kit at Size 0.45, Leap), Leap | **SpiderBrood** |
| 50 | Grizzly Alpha | Slam, Charge, Enrage | **BearAlpha** |
| 60 | Orc Warlord (ThornbackTitan) | Slam, Summon Goblin Sappers | OrcWarlord |
| 70 | Slime Monarch | Split into 2 Slime Princes (its kit at Size 2), each into 3 Spitter Slimes | slime_king |
| 80 | Scarecrow King | Summon Bat Swarms ("crows"), Ranged | **ScarecrowKing** |
| 90 | Orc Warlord & Goblin Chief | both at 0.6 health | (both) |
| 100 | Verdant Colossus | Slam, Summon Ruin Gargoyles, Enrage | golem |

### 2 Desert: the scorpion sands, the sun temple, the buried city, the deep tombs
| Monster | Role / power | Waves | Weight | Kit |
|---|---|---|---|---|
| Dune Scuttler | grunt | 1-55 | 10 | ScorpionDune |
| Sand Jackal | runner, Swarm (3) | 5-60 | 6 | WolfJackal |
| Scarab Wasps (ScarabCloud) | flyer, Swarm | 8-60 | 5 | WaspScarab |
| Tomb Archer (CactusSpitter) | Ranged (Arrow) | 12-80 | 4 | skeleton_archer |
| Tomb Guard (SandstoneGuard) | Shielded | 18-75 | 3 | SkeletonWarriorTomb |
| Tomb Behemoth | Tank | 25-100 | 3 | MummyTomb |
| Sand Wyrm | Burrow | 26-90 | 4 | **SerpentSand** |
| Sun Priest | Heal | 31-85 | 2 | **SkeletonMageSun** |
| Bone Jackal | Charge | 46-100 | 5 | **BoneJackal** |
| Tomb Mimic | Leap | 51-100 | 4 | **MimicTomb** |
| Dust Devil | flyer, Ward | 56-100 | 2 | **StormDust** |
| Quicksand Slime | Split | 71-100 | 4 | **SlimeQuicksand** |
| Jackal Sentinel | Shielded | 76-100 | 3 | **LivingArmorJackal** |

| Wave | Boss | Moves | Kit |
|---|---|---|---|
| 10 | Emperor Scorpion (BurrowingWyrm) | Burrow, Summon Dune Scuttlers | ScorpionEmperor |
| 20 | Great Mimic | Leap, Summon Scarab Wasps | **MimicGreat** |
| 30 | Tomb King | Summon Tomb Guards, Enrage | **SkeletonKing** |
| 40 | Sun Djinn | Ranged volley (Fireball), Ward | **DjinnSun** |
| 50 | Great Sand Wyrm | Burrow, Charge | **SerpentSandBoss** |
| 60 | Pharaoh Sentinel | Slam, Ward | GolemPharaoh |
| 70 | Pharaoh Lich | Summon Tomb Behemoths, Heal | **LichPharaoh** |
| 80 | Emperor Scorpion & Tomb King | both at 0.6 | (both) |
| 90 | Mummy Lord | Summon Tomb Behemoths, Enrage | **MummyLord** |
| 100 | Sunscorched Minotaur (SunscorchedSphinx) | Charge, Slam, Enrage | MinotaurSun |

### 3 Snow: the frozen pass, the yeti caves, the ice court, the frozen dead
| Monster | Role / power | Waves | Weight | Kit |
|---|---|---|---|---|
| Frost Crawler | Leap | 1-55 | 10 | SpiderFrost |
| Icicle Dasher | runner, Swarm (3) | 5-60 | 6 | wolf |
| Flurry Sprites | flyer, Swarm | 8-75 | 5 | FireElementalFrost |
| Sleet Slinger | Ranged (Shard) | 12-60 | 4 | GoblinShamanFrost |
| Glacier Shell | Shielded | 18-70 | 3 | BeetleGlacier |
| Rime Ogre | Tank | 25-85 | 3 | OrcFrost |
| Ice Slime | Split | 26-80 | 5 | slime_blue |
| Snow Yeti | Charge | 31-90 | 3 | **CaveBearYeti** |
| Frost Imp | Explode | 41-95 | 3 | **ImpFrost** (its fireball an ice bomb) |
| Rime Wraith | Ward | 51-100 | 2 | **WraithRime** |
| Frost Eye | flyer, Ranged (Shard) | 56-100 | 3 | **GazerSnow** |
| Frozen Draugr | Shielded | 71-100 | 3 | **SkeletonWarriorDraugr** |
| Snow Spirit | Heal | 76-100 | 2 | **GhostSnow** |

| Wave | Boss | Moves | Kit |
|---|---|---|---|
| 10 | Frostmaw Alpha | Charge, Summon Icicle Dashers | WolfFrostmaw |
| 20 | Yeti King | Slam, Charge | **CaveBearYetiKing** |
| 30 | Ice Slime King | Split into 2 princes (Size 2), each into 3 Ice Slimes | **SlimeKingIce** |
| 40 | Frost Wyrm | Ranged volley (Shard), Leap | **DragonFrost** |
| 50 | Draugr Lord | Summon Frozen Draugr, Enrage | **DreadKnightDraugr** |
| 60 | Blizzard Warden | Ward, Summon Flurry Sprites | FrostElementalWarden |
| 70 | The Frost Watcher | Ranged volley (Bolt), Ward | **GazerWatcher** |
| 80 | Frostmaw Alpha & Yeti King | both at 0.6 | (both) |
| 90 | Rime Warlord | Slam, Summon Rime Ogres | **OrcWarlordFrost** |
| 100 | Glacier Giant (GlacialLeviathan) | Slam, Summon Snow Yetis, Enrage | GiantFrost |

### 4 Swamp: the drowned path, the bloat fens, the spider hollows, the sunken shore
| Monster | Role / power | Waves | Weight | Kit |
|---|---|---|---|---|
| Bog Lurker | grunt | 1-55 | 10 | zombie |
| Mire Leech | Burrow | 5-70 | 5 | SerpentLeech |
| Marsh Midges | flyer, Swarm | 8-75 | 5 | WaspMidge |
| Spore Sprayer | Ranged (Spore) | 12-60 | 4 | shroomling |
| Bog Beetle (PeatTurtle) | Shielded | 18-75 | 3 | BeetleBog |
| Mud Hulk | Tank, Split into 2 Mud Slimes (its kit at Size 0.8) | 25-95 | 3 | SlimeMud |
| Bog Rat | runner, Swarm (3) | 26-80 | 6 | **GiantRatBog** |
| Bloater | Explode (a toxic burst) | 31-100 | 3 | **PudgeBloater** |
| Bog Hag | Heal | 36-90 | 2 | **GoblinShamanHag** |
| Fen Spider | Leap | 51-100 | 6 | **SpiderFen** |
| Marsh Wraith | Ward | 56-100 | 2 | **WraithSwamp** |
| Toxic Slime | Split | 61-100 | 4 | slime_green |
| Mud Crab | Shielded | 76-100 | 3 | **CrabMud** |
| Bog Fishman | Ranged (Spear) | 76-100 | 4 | **FishfolkBog** |

| Wave | Boss | Moves | Kit |
|---|---|---|---|
| 10 | Rotting Willow | Summon Bog Lurkers, Heal | TreantWillow |
| 20 | Bloat Lord | Split into 4 Bloaters, Slam | **PudgeBloatLord** |
| 30 | Fen Queen | Summon Fen Spiderlings (Fen Spider kit at Size 0.45), Leap | **SpiderFenQueen** |
| 40 | Leech King | Burrow, Summon Mire Leeches | **SerpentLeechKing** |
| 50 | Swamp Lich | Summon Bog Lurkers, Heal | **LichSwamp** |
| 60 | Mire Queen (FenHydra) | Summon Marsh Midges, Ward | HiveQueenMire |
| 70 | Zombie Brute | Slam, Enrage | **ZombieBrute** |
| 80 | Rotting Willow & Mire Queen | both at 0.6 | (both) |
| 90 | Rat King | Summon Bog Rats, Charge, Enrage | **GiantRatKing** |
| 100 | Heart of the Bog | Split, Summon Toxic Slimes, Enrage | SlimeKingBog |

### 5 Volcano: the ash fields, the ant nests, the forge, the demon gate
| Monster | Role / power | Waves | Weight | Kit |
|---|---|---|---|---|
| Cinder Imp | grunt | 1-55 | 10 | imp |
| Magma Hound | Charge | 5-60 | 6 | hellhound |
| Ember Wisps (AshWisps) | flyer, Swarm | 8-70 | 5 | fire_elemental |
| Ember Hurler | Ranged (Fireball), Split into 2 Ember Blobs (its kit at Size 0.6) | 12-65 | 4 | slime_magma |
| Fire Ant Soldier (ObsidianPlate) | Shielded | 18-90 | 3 | ant_soldier |
| Basalt Juggernaut | Tank | 25-100 | 3 | BoarMagma |
| Lava Wyrm | Burrow | 26-90 | 4 | **SerpentLava** |
| Ash Acolyte | Heal | 31-85 | 2 | **SkeletonMageAsh** |
| Cinder Bomb | Explode | 36-100 | 3 | **SlimeCinder** (a coal-black slime, ember cracks, a lit fuse on top) |
| Ember Jelly | flyer, Ward | 51-100 | 2 | **JellyEmber** |
| Obsidian Gargoyle | Leap | 56-100 | 5 | **GargoyleObsidian** |
| Ash Cloud | flyer, Ranged (Bolt) | 66-100 | 3 | **StormAsh** |
| Hellfire Knight | Shielded | 76-100 | 3 | **DreadKnightHellfire** |

| Wave | Boss | Moves | Kit |
|---|---|---|---|
| 10 | Magma Drake (MagmaSerpent) | Ranged volley (Fireball), Summon Ember Wisps | dragon |
| 20 | Great Lava Wyrm | Burrow, Ranged volley | **SerpentLavaBoss** |
| 30 | Imp King | Summon Cinder Imps and Cinder Bombs, Enrage | **ImpKing** |
| 40 | Hellhound Alpha | Charge, Summon Magma Hounds | **HellhoundAlpha** |
| 50 | Magma Crab | Shielded, Slam | **CrabMagma** |
| 60 | Caldera Tyrant | Summon Cinder Imps, Enrage | demon_lord |
| 70 | Ash Minotaur | Charge, Slam | **MinotaurAsh** |
| 80 | Magma Drake & Hellhound Alpha | both at 0.6 | (both) |
| 90 | Fire Ant Queen | Summon Fire Ant Soldiers, Ward | **HiveQueenFire** |
| 100 | Inferno Titan | Slam, Summon Hellfire Knights, Enrage | magma_titan |

**New kits:** 62 (61 colour variants, 1 new base). Every one gets a preview, an act line-up per world, and a pose check, and is built in Studio with `VoxelMonsterBuilder.KitAll()`.

## Numbers for new monsters

- **Regular monsters** take the world's grunt (its `FirstWave` 1 monster) times its role. These are the ratios the old six already use:

  | Role | Health | Speed | Hit | Rate | Coins | Size |
  |---|---|---|---|---|---|---|
  | grunt | 1 | 10 | 1 | 1 | 1 | 1 |
  | runner (pack) | 0.6 | 14 | 0.8 | 1.5 | 1.1 | 0.8 |
  | charger | 0.9 | 11 | 1.2 | 1 | 1.3 | 1 |
  | leaper | 0.8 | 11 | 1 | 1.2 | 1.2 | 0.9 |
  | flyer (pack) | 0.3 | 12 | 0.4 | 2 | 0.4 | 0.5 |
  | ranged | 1.5 | 8 | 1.6 | 0.8 | 1.8 | 1 |
  | ranged flyer | 1.2 | 9 | 1.4 | 0.8 | 1.8 | 0.9 |
  | bomber | 0.8 | 11 | 1 | 1 | 1.5 | 0.9 |
  | healer | 1.3 | 8 | 0.6 | 0.8 | 2.2 | 1 |
  | warder | 1.5 | 8 | 0.6 | 0.8 | 2.4 | 1 |
  | splitter | 1.2 | 9 | 1 | 1 | 1.2 | 1.1 |
  | shielded | 2.25 | 9 | 1.4 | 1 | 2.4 | 1.1 |
  | burrower | 1 | 11 | 1.2 | 1 | 1.5 | 0.9 |
  | tank | 4.5 | 8 | 3 | 0.7 | 4 | 1.6 |

- **Bosses:** a new boss copies the old boss of its tier (see Bosses per wave).
- **Not set by hand:** the balance model then fits the world's strength to the new mix (D20: no hand-tuned numbers).

## Balance (the "please balance accordingly" line)

The balance model (`tools/balance`, `monsters.py`) learns:
- **Acts:** a roster entry counts only between `FirstWave` and `LastWave`.
- **Casts don't make difficulty jump** (`Waves.MixFrom` 25 in worlds 1 to 5): from wave 26 on, a regular monster's health is x `WaveMath.MixScale` (the average health of wave 25's cast over this wave's, split copies and elites counted), so monsters joining and leaving change who comes, not how much health a wave brings. The world's curve (the tuner's numbers) sets the climb. Waves 1 to 25 keep the old cast's steps.
- **Bosses:** two-boss waves.
- **Each power's effect** on how much damage a wave really takes to kill. The few numbers the data can't give (how many monsters a healer reaches, how often a front shield faces the shot, ...) are first guesses in `monsters.DEFAULT_POWERS`; measured values go in `calibration.json` "Powers":

  | Power | Extra damage it takes to kill |
  |---|---|
  | Split | the copies' health |
  | Ward | shields on its neighbours |
  | Heal | the healing it can do while it lives |
  | Shielded | 2.5x against single shots from the front, 1x against area |
  | Burrow | time in range lost (more health arriving at once) |
  | Summon | the minions |
  | Bomber, Ranged, Slam | hits on structures |

- **Twists:** health-neutral by design; the check is that they stay so.
- **Elites:** their extra health and Coins.

Then it is re-tuned to the same targets (rebirth play times, the skip-a-rebirth wall, one Divine or rarer turret clears Grasslands, the last boss 2 hits). `REPORT.md` shows each effect and what changed, and `spot_check` and `hit_share` are re-run.

## Work

| Part | Who | Files |
|---|---|---|
| Casts, bosses, numbers, boss titles | cloud (main) | `Data.Enemies`, `Data.Worlds` (Roster, Bosses, Twists), `Data.Fx` (BossCard titles) |
| Powers, twists, elites, boss pairs, admin tools, power log | cloud agent "monster-powers-server" | new `Services.MonsterPowers`, `Data.MonsterPowers`, `Data.WaveTwists`, `Data.Elites`; `EnemyService`, `RunManager`, `WaveMath`, `HitReactRules`, `TurretService`, `BarracksService`, `StructureEffectService`, `ManningService`, `CombatService`, `CoinsByWave`, `PlayLog`, `Data.Admin` |
| What every power, twist and elite looks and sounds like | cloud agent "monster-powers-fx" | new `Controllers.MonsterFxController`, `Data.MonsterFx`; `HUDController` (twist tag), `BannerController` (twist line), `EnemyHitReactController`, `EnemyAnimController` (no rock for unstoppable), `DamageNumbersController` (flag 32), `Data.Audio` |
| The 62 kits | cloud agents "monster-models" (by world) | `tools/voxel` (variants, the new base), `src/ServerStorage/MapTools/VoxelMonsters/*`, previews and act line-ups in this folder |
| Balance | cloud (main) | `tools/balance` |
| Studio: sync, build kits, play every act and boss, screenshots, the power log | PC | Part 16 of the day brief |

## Studio checks (PC)

- **Admin runs** of each world at waves 1, 30, 55 and 80, and every boss wave:
  - screenshots on desktop and phone show a different cast in each act and a different boss each boss wave;
  - one screenshot of each power going off, and the TOOLS "Power log" line for each;
  - a twist wave and an elite.
- **Performance:** a 300-monster wave of the last act (healers, warders and bombers in it) keeps the server heartbeat about where it was (see `docs/design-review/perf-pass/`).
- **Balance:** the play log (`Services.PlayLog`) rows of those runs.
