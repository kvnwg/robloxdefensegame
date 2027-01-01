-- Audio: every sound effect and music track. All ids are FREE public Creator Store audio, verified with
-- MarketplaceService:GetProductInfo (2026-12-13). Licensed libraries: Roblox, ProSoundEffects (PSE), APM,
-- DistroKid; the rest are free public uploads. Swap an Id here to change a sound; no code changes needed.
-- Played on the client by Controllers.AudioController (Audio API: AudioPlayer -> Wire -> AudioFader ->
-- AudioDeviceOutput for 2D, AudioEmitter for 3D).
--   Sfx[name] = {
--     Id       = main asset,
--     Variants = optional extra asset ids (a random one plays each time),
--     Volume   = 0..1 base volume,           Speed = base PlaybackSpeed (default 1),
--     Pitch    = random pitch spread (0.06 = +-6%) for frequent sounds,
--     Gap      = min seconds between two plays of this sound (rate limit, default 0.03),
--     Layer    = optional other Sfx name played together with this one,
--   }
--   Tiers[rarityId]      = Sfx name for that rarity's reveal (one per tier, 10 tiers)
--   TierDuck[rarityId]   = { amount 0..1, seconds } music duck for big reveals
--   Shots[projectile]    = Sfx name for a turret shot (TurretFx projectile)
--   Music[name]          = { Id, Volume }  (Lobby, Boss, and one per world Id from Worlds.List)
--   Ambience[name]       = { Id, Volume }  looped 2D (weather) ; Weather[RunState.Weather] = Ambience key

local Audio = {}

local function id(n) return "rbxassetid://" .. n end

Audio.Sfx = {
	-------------------------------------------------------------- UI
	UIClick      = { Id = id(15675059323), Volume = 0.45, Pitch = 0.04, Gap = 0.05 },        -- Roblox_UI_Bright_Click (Roblox)
	UIHover      = { Id = id(15675032796), Volume = 0.18, Speed = 1.25, Pitch = 0.05, Gap = 0.06 }, -- Roblox_UI_Small_Click (Roblox)
	Error        = { Id = id(87519554692663), Volume = 0.5, Gap = 0.3 },                     -- ui-simple-negative-error
	PanelOpen    = { Id = id(15675046931), Volume = 0.3, Gap = 0.1 },                        -- Roblox_UI_Sweep (Roblox)
	BuildOpen    = { Id = id(15675028888), Volume = 0.45, Gap = 0.2 },                       -- Roblox_UI_Whoosh_02 (Roblox)
	BuildClose   = { Id = id(15675012262), Volume = 0.4, Speed = 0.9, Gap = 0.2 },           -- Roblox_UI_Whoosh_04 (Roblox)

	-------------------------------------------------------------- rolling / reveals
	RollWhoosh   = { Id = id(137081214744553), Variants = { id(15675024286) }, Volume = 0.4, Pitch = 0.06, Gap = 0.08 }, -- whoosh / Roblox_UI_Whoosh_01
	RollClick    = { Id = id(15675032796), Volume = 0.4, Pitch = 0.06, Gap = 0.05 },         -- Roblox_UI_Small_Click (Roblox)
	RevealPop    = { Id = id(72264591133889), Volume = 0.55, Pitch = 0.04 },                 -- ui-pop-sound (Luck multiplier reveal)
	BagCatch     = { Id = id(72264591133889), Volume = 0.6, Speed = 0.82, Pitch = 0.03, Gap = 0.2 }, -- ui-pop-sound, lower: a rare pull lands in its bag button (BagCatch)
	-- casino roll sounds (user request 2026-12-14; measured silently in Studio: length, loudness envelope, brightness)
	ReelTick     = { Id = id(76648782400374), Volume = 0.42, Pitch = 0.03, Gap = 0.025 },     -- W18_Wheel_Tick (prize-wheel tick, 0.05 s; 90% of its energy under 800 Hz, a dull thup)
	-- the roll ticker (RollPresentation.Slot.Spin): a crisp single click, energy spread low/mid/high 27/44/29%,
	-- one transient and a short tail (measured with AudioAnalyzer); played at a steady pitch
	RollTick     = { Id = id(137727855471828), Volume = 2.2, Pitch = 0.03, Gap = 0.03 },      -- "Tick"
	-- the item landing ding: at 0.55 it measured as loud as one tick (RMS 0.11 vs the KACHING's 0.68), so landings sounded
	-- silent (user 2026-12-15, "no sound when it lands on a regular turret or structure"); 1.4 = RMS ~0.29
	ReelStop     = { Id = id(3299794881), Volume = 1.4, Pitch = 0.02, Gap = 0.15 },          -- Slot Machine Stop (reel stop ding, 0.6 s)
	LuckLand     = { Id = id(99563349329436), Volume = 1.6, Gap = 0.15 },                      -- "KACHING" (user's pick 2026-12-15), pitched up per stack
	LuckBells    = { Id = id(2415965014), Volume = 3, Gap = 0.3 },                           -- ding-ding stronger (casino bells, 0.7 s)
	LuckJackpot  = { Id = id(9119220836), Volume = 2, Gap = 0.5 },                           -- Slot Machine 3 (PSE): jackpot 7 jingle, 2 s
	RareChime    = { Id = id(9116394545), Volume = 0.7 },                                    -- Magic Glows Soft Clusters Of Chiming Hits 1 (PSE)
	EpicStinger  = { Id = id(1842059783), Volume = 0.8 },                                    -- Heroic Arrival (sting a) (APM)
	PowerUp      = { Id = id(3406813517), Volume = 0.6 },                                    -- Power_Up

	-- One reveal sound per rarity tier (ascending bell set 1..5, then orchestral stings layered on the top bell)
	Tier_Common     = { Id = id(15675055424), Volume = 0.5, Pitch = 0.05 },                  -- Roblox_UI_Cute_Pop (Roblox)
	Tier_Uncommon   = { Id = id(81200237742121), Volume = 0.55 },                            -- VC spin chime 1 (Vanta Systems)
	Tier_Rare       = { Id = id(124959903033615), Volume = 0.6 },                            -- VC spin chime 2
	Tier_Epic       = { Id = id(92611261051170), Volume = 0.65 },                            -- VC spin chime 3
	Tier_Legendary  = { Id = id(85343009717356), Volume = 0.7 },                             -- VC spin chime 4
	Tier_Mythic     = { Id = id(81975878080511), Volume = 0.75 },                            -- VC spin chime 5
	Tier_Divine     = { Id = id(1842059783), Volume = 0.75, Layer = "Tier_Mythic" },         -- Heroic Arrival (sting a) (APM)
	Tier_Celestial  = { Id = id(119099828605032), Volume = 0.8, Layer = "Tier_Mythic" },     -- Pride & Ambition StingB (APM)
	Tier_Cosmic     = { Id = id(95364696869699), Volume = 0.8, Layer = "Tier_Mythic" },      -- Arch Rivalry StingB (APM)
	Tier_Infinite   = { Id = id(1836077264), Volume = 0.85, Layer = "Tier_InfiniteBell" },   -- Epic And Ceremonial (APM)
	Tier_InfiniteBell = { Id = id(81975878080511), Volume = 0.8, Speed = 0.8 },              -- VC spin chime 5, lower

	-- Roll presentation (Luxury pass 1; verified free/public 2026-12-13). Length = seconds, used to line
	-- the riser's hard stop up with the burst.
	Heartbeat    = { Id = id(114700932959965), Variants = { id(78450512221142) }, Volume = 0.8, Gap = 0.1 }, -- Heartbeat Single / Single Heartbeat 1
	BuildUp      = { Id = id(1837834264), Volume = 0.45, Length = 4, Gap = 0.2 },             -- REVERSE HARD STOP-Noise Build 03 (APM, 4 s)
	RevealBurst  = { Id = id(9119872797), Volume = 0.7, Gap = 0.15 },                         -- Synth Whomps 8 (PSE, low thud impact)
	RevealBurstBig = { Id = id(98613621656686), Volume = 0.6, Gap = 0.3 },                    -- big hit (1-in-1M+ pulls)
	Glitch       = { Id = id(140043289814504), Variants = { id(131507757356742) }, Volume = 0.55, Gap = 0.12 }, -- white-noise-glitch-gfx / radio error glitchy vibration
	TeaseTick    = { Id = id(15675032796), Volume = 0.35, Speed = 1.4, Gap = 0.05 },          -- Roblox_UI_Small_Click (near-miss flicker)
	ChainStep    = { Id = id(81200237742121), Volume = 0.5, Gap = 0.05 },                     -- VC spin chime 1 (pitched up per chain step)
	ChainShatter = { Id = id(118987440163311), Volume = 0.45, Gap = 0.2 },                    -- glass_shatter_01 (chain resets)

	-------------------------------------------------------------- economy
	Coin         = { Id = id(135483737426662), Volume = 0.3, Pitch = 0.08, Gap = 0.12 },     -- Coin Collect
	-- your gold on the ground reaching you (CoinDropController; user 2026-12-18, "picking up cash on the ground should be a
	-- money sound", "like a coins clinking sound"): real coins clinking, one per pile as its gold arrives, a quick run
	-- climbing a little (Data.CoinDrops.Sound). The admin TOOLS "Gold sound" swaps in GoldPickupCandidates (below) to try.
	-- BagOfCoins: 3 sharp clinks in 0.33 s, all of it above 2 kHz (measured 2026-12-18, docs/design-review/gold-sound/);
	-- Volume 3 gives RMS 0.28 for a usual pile (x0.85, CoinDrops.Sound). Was "Coins in a hand", mostly silence.
	GoldPickup   = { Id = id(9121189379), Volume = 3, Pitch = 0.04, Gap = 0.03, Pool = 6 },
	CollectAll   = { Id = id(15675028888), Volume = 0.5, Speed = 0.8, Gap = 0.5 },           -- Roblox_UI_Whoosh_02, low: every pile flies in (Collect All, D31)
	Sell         = { Id = id(90531793028786), Volume = 0.5, Gap = 0.25 },                    -- Cash Register (Kaching)
	SpinTick     = { Id = id(76648782400374), Volume = 0.4, Gap = 0.03 },                    -- W18_Wheel_Tick
	CountTick    = { Id = id(137727855471828), Volume = 1.6, Speed = 0.82, Gap = 0.3 },     -- "Tick", lower: countdown seconds (AUTO WAVE, party start)
	PanelClose   = { Id = id(15675012262), Volume = 0.2, Speed = 1.2, Gap = 0.15 },          -- Roblox_UI_Whoosh_04, light: the last menu closes
	SpinWin      = { Id = id(1840076509), Volume = 0.7 },                                    -- Through the Roof (sting) (APM)
	Upgrade      = { Id = id(3120909354), Volume = 0.55, Gap = 0.2 },                        -- Level_up
	BuyDie       = { Id = id(15675043410), Volume = 0.6, Gap = 0.2 },                        -- Roblox_UI_Tonal_Stinger (Roblox)
	Checkpoint   = { Id = id(15675043410), Volume = 0.55, Speed = 1.1 },                     -- Roblox_UI_Tonal_Stinger (Roblox)
	LevelUp      = { Id = id(112485797063762), Volume = 0.6 },                               -- UI - Level Up
	Rebirth      = { Id = id(1839471222), Volume = 0.75, Layer = "LevelUp" },                -- Privilege (APM)

	-------------------------------------------------------------- building
	Place        = { Id = id(9119912427), Volume = 0.65, Pitch = 0.06, Gap = 0.08 },         -- Table Impact Drop Leg On Wood Table 1 (PSE)
	Pickup       = { Id = id(4612375802), Volume = 0.5, Pitch = 0.04 },                      -- pickup_collect
	Break        = { Id = id(9125869504), Volume = 0.6, Pitch = 0.06, Gap = 0.2 },           -- Rock Cracks Rock Hitting Rock Impact Debris (PSE)
	-- placement assembly (PlaceAssemblyController): ratchet as the pieces fly in, a tick per piece (pitch rises),
	-- a servo whir as a turret head drops, then a metal clunk + wood thud when it locks in
	AssembleStart = { Id = id(9116785204), Volume = 0.42, Pitch = 0.05, Gap = 0.1 },         -- Metal Ratchet Small Ratchet Clicks 13 (PSE)
	AssembleTick  = { Id = id(9120098454), Volume = 0.22, Gap = 0.055 },                     -- Toggle Switch Metal Industrial Equipment 66 (PSE)
	AssembleWhir  = { Id = id(9118920576), Volume = 0.32, Speed = 1.15, Pitch = 0.05, Gap = 0.15 }, -- Servo Motor 13 (PSE)
	AssembleLock  = { Id = id(9125819208), Volume = 0.62, Pitch = 0.04, Gap = 0.08, Layer = "Place" }, -- Robot Impact Metal Clangs Clunks 2 (PSE)

	-------------------------------------------------------------- combat (3D)
	Shot_Bullet    = { Id = id(9117399569), Volume = 0.28, Pitch = 0.08, Gap = 0.06 },       -- Pistol Single Shots 1, silenced 9mm (PSE)
	Shot_Arrow     = { Id = id(136967567038278), Volume = 0.4, Pitch = 0.07, Gap = 0.07 },   -- SFX_Bow_Shot_1
	Shot_Cannon    = { Id = id(118395612976324), Volume = 0.45, Pitch = 0.06, Gap = 0.12 },  -- Cannon Blast
	Shot_Laser     = { Id = id(1624609598), Volume = 0.3, Pitch = 0.06, Gap = 0.07 },        -- Laser Shot
	Shot_Beam      = { Id = id(1624609598), Volume = 0.22, Speed = 0.62, Pitch = 0.04, Gap = 0.1 }, -- Laser Shot, slowed into a hum
	Shot_Rocket    = { Id = id(12222065), Volume = 0.4, Pitch = 0.06, Gap = 0.12 },          -- Launching rocket.wav (Roblox)
	Shot_Lightning = { Id = id(9114277757), Volume = 0.4, Pitch = 0.06, Gap = 0.1 },         -- Electric Zaps 12 (PSE)
	Shot_Frost     = { Id = id(140692325552736), Volume = 0.4, Pitch = 0.07, Gap = 0.09 },   -- WX_Ice_Crack_02
	Shot_Retro     = { Id = id(120147902163457), Volume = 0.3, Pitch = 0.06, Gap = 0.07 },   -- Retro Pew (fallback)
	Explosion    = { Id = id(138533090376585), Volume = 0.55, Pitch = 0.07, Gap = 0.12 },    -- Explosion Blast Impact Boom
	EnemyHit     = { Id = id(9113225986), Volume = 0.3, Pitch = 0.1, Gap = 0.09 },           -- Axe Impact Giant Thuddy Hits On Wood Floor 5 (PSE)
	SpikeHit     = { Id = id(9113225986), Volume = 0.2, Speed = 1.35, Pitch = 0.12, Gap = 0.12 }, -- the same axe hit, higher: a spiked ring stabs (StructureFxController)
	-- war bells and launch pads (StructureFxController, LaunchPadController); stand-ins made from sounds the game
	-- already uses, to be swapped for a real bell toll and spring after a listen in Studio
	BellToll     = { Id = id(81975878080511), Volume = 0.9, Speed = 0.42, Pitch = 0.03, Gap = 0.25 },  -- VC spin chime 5, slowed into a deep bell
	BellBoom     = { Id = id(9125484526), Volume = 0.45, Speed = 1.1, Gap = 0.25 },                     -- Deep Hits Big Reverberant Booms (PSE): the bell's body
	PadSpring    = { Id = id(9125819208), Volume = 0.45, Speed = 1.35, Pitch = 0.06, Gap = 0.1 },      -- Robot Impact Metal Clangs (PSE), higher: the spring
	PadLaunch    = { Id = id(137081214744553), Volume = 0.55, Speed = 0.8, Pitch = 0.05, Gap = 0.15 }, -- whoosh, lower: up you go
	PadLand      = { Id = id(9119912427), Volume = 0.5, Speed = 0.9, Pitch = 0.06, Gap = 0.15 },       -- Table Impact Drop (PSE): you land
	-- Barracks soldiers (SoldierController): ids already used above, tuned for little soldiers
	SoldierHit   = { Id = id(9113225986), Volume = 0.16, Speed = 1.2, Pitch = 0.12, Gap = 0.12 },  -- the axe hit, lighter: a soldier's swing lands
	SoldierFall  = { Id = id(9125640290), Volume = 0.28, Speed = 0.8, Pitch = 0.08, Gap = 0.25 },  -- Magic Poofs (PSE), lower: a soldier falls
	SoldierReady = { Id = id(9125819208), Volume = 0.26, Speed = 1.25, Pitch = 0.05, Gap = 0.4 },  -- Metal Clangs (PSE), higher: a trained soldier steps out
	EnemyDeath   = { Id = id(9125640290), Volume = 0.35, Pitch = 0.08, Gap = 0.1 },          -- Magic Poofs Short Breathy Bursts (PSE)
	PlayerHurt   = { Id = id(130233922989465), Volume = 0.5, Pitch = 0.05, Gap = 0.4 },      -- StackyAssets RN - Crystal Hit1
	-- axe arches, lightning fences, flame braziers (StructureFxController): ids already used above, tuned for them
	AxeSwing     = { Id = id(137081214744553), Volume = 0.22, Speed = 0.62, Pitch = 0.08, Gap = 0.3 },  -- whoosh, slowed: a heavy blade swings through
	AxeChop      = { Id = id(9113225986), Volume = 0.34, Speed = 0.82, Pitch = 0.1, Gap = 0.1 },      -- the axe hit, lower: the blade bites
	FenceZap     = { Id = id(9114277757), Volume = 0.32, Speed = 1.1, Pitch = 0.1, Gap = 0.12 },      -- Electric Zaps 12 (PSE), a little higher
	BrazierBurst = { Id = id(12222065), Volume = 0.42, Speed = 0.55, Pitch = 0.06, Gap = 0.2 },       -- Launching rocket, slowed: a roar of fire
	BrazierThump = { Id = id(9119872797), Volume = 0.3, Speed = 1.2, Pitch = 0.05, Gap = 0.2 },       -- Synth Whomps 8 (PSE): the burst's thump

	-- monster powers, wave twists and elites (MonsterFxController and its MonsterFx modules, BannerController; monster
	-- variety 2026-12-18, tuning in Data.MonsterFx). Stand-ins made from sounds the game already uses, slowed or sped
	-- up to fit: every one NEEDS A LISTEN IN STUDIO and may be swapped for a better Creator Store sound (after each:
	-- what it plays and what it should sound like). Volumes set from measurements (2026-12-18, at Speed, straight
	-- into an AudioAnalyzer; the tick measures RMS 0.10, the KACHING 0.68): boss moments about 0.3, warnings a player
	-- must react to 0.10 to 0.12, single events 0.08 to 0.12, frequent small hits 0.05 to 0.08. Candidates for a real
	-- sound and the numbers: docs/design-review/monster-variety/studio/NOTE.md "Sounds".
	SlamRise     = { Id = id(1837834264), Volume = 0.5, Speed = 2.6, Gap = 0.3 },                    -- REVERSE HARD STOP-Noise Build 03 (APM), sped up so its stop meets the landing: a slam winds up
	SlamBoom     = { Id = id(1837830640), Volume = 1, Pitch = 0.05, Gap = 0.2 },                   -- BOOM-Mid Boom 04 (APM): a ground slam lands
	ChargeSnort  = { Id = id(9113980319), Volume = 1.15, Speed = 1.6, Pitch = 0.08, Gap = 0.3 },     -- Giant Crab Monster Roar Growl 1 (PSE), fast: a charger snorts and paws
	ChargeImpact = { Id = id(9113225986), Volume = 0.33, Speed = 0.7, Pitch = 0.08, Gap = 0.15 },     -- Axe Impact Thuddy Hits (PSE), low: a charger rams something
	LeapWhoosh   = { Id = id(137081214744553), Volume = 0.25, Speed = 0.8, Pitch = 0.08, Gap = 0.12 }, -- whoosh, lower: a leaper takes off
	LeapLand     = { Id = id(9119912427), Volume = 0.55, Speed = 0.7, Pitch = 0.08, Gap = 0.1 },      -- Table Impact Drop (PSE), low: a leaper lands
	FuseHiss     = { Id = id(12222065), Volume = 0.32, Speed = 1.7, Pitch = 0.06, Gap = 0.2 },       -- Launching rocket, fast: a bomber's fuse catches and hisses
	FuseBeep     = { Id = id(137727855471828), Volume = 2.3, Speed = 1.25, Gap = 0.03 },             -- "Tick", higher: the fuse beeps, faster and higher to the blast (Fuse BeepSpeed*)
	BombFizzle   = { Id = id(9125640290), Volume = 0.6, Speed = 1.3, Pitch = 0.08, Gap = 0.15 },     -- Magic Poofs (PSE), higher: a bomber killed before its blast pops harmlessly
	HealPulse    = { Id = id(9116394545), Volume = 8, Speed = 1.35, Pitch = 0.05, Gap = 0.4 },     -- Magic Glows chiming hits (PSE), higher: a healer's pulse
	WardPulse    = { Id = id(92611261051170), Volume = 0.3, Speed = 0.7, Pitch = 0.04, Gap = 0.4 },  -- VC spin chime 3, low: a warder shields the monsters round it
	WardCrack    = { Id = id(9114858583), Volume = 0.18, Speed = 1.4, Pitch = 0.1, Gap = 0.12 },     -- Ice Crackle Large Block Cracks (PSE), higher: a shield bubble takes a hit
	WardShatter  = { Id = id(118987440163311), Volume = 0.35, Speed = 1.15, Pitch = 0.06, Gap = 0.1 }, -- glass_shatter_01, a little higher: a shield bubble breaks
	ShieldBlock  = { Id = id(9125819208), Volume = 0.16, Speed = 1.7, Pitch = 0.1, Gap = 0.15 },     -- Robot Impact Metal Clangs (PSE), high and light: a front shield blocks a shot
	SplitPop     = { Id = id(72264591133889), Volume = 0.6, Speed = 0.6, Pitch = 0.08, Gap = 0.12 }, -- ui-pop-sound, low: a splitter bursts into copies
	SummonCall   = { Id = id(9125484526), Volume = 0.37, Speed = 0.75, Gap = 0.5 },                  -- Deep Hits Big Reverberant Booms (PSE), lower: a summoner calls
	SummonRise   = { Id = id(9125869504), Volume = 0.72, Speed = 0.6, Pitch = 0.1, Gap = 0.15 },     -- Rock Cracks Debris (PSE), low: a minion climbs out of the ground
	BurrowErupt  = { Id = id(9125869504), Volume = 1.5, Speed = 0.75, Pitch = 0.06, Gap = 0.15 },    -- Rock Cracks Debris (PSE): a burrower dives or bursts out
	BurrowRumble = { Id = id(9125869504), Volume = 0.56, Speed = 0.45, Pitch = 0.1, Gap = 0.5 },     -- Rock Cracks Debris (PSE), very low: earth churning over a burrower
	EnrageRoar   = { Id = id(9113980319), Volume = 2.8, Speed = 0.8, Gap = 2 },                      -- Giant Crab Monster Roar Growl 1 (PSE), deeper than BossRoar: a boss enrages
	TankStep     = { Id = id(9119872797), Volume = 0.4, Speed = 0.75, Pitch = 0.08, Gap = 0.1 },    -- Synth Whomps 8 (PSE), low: a giant's footfall
	TwistSting   = { Id = id(9114026047), Volume = 4, Speed = 0.85, Gap = 0.5 },                   -- Date Stamp Big Office Impact (PSE), lower: a twist's name stamps under WAVE N
	-- monster shots (MonsterFx Shots): launch and hit per kind
	MonsterSpit     = { Id = id(72264591133889), Volume = 0.47, Speed = 0.55, Pitch = 0.1, Gap = 0.08 },  -- ui-pop-sound, low: a spitter spits a glob or spores
	MonsterSplat    = { Id = id(9125640290), Volume = 0.43, Speed = 0.7, Pitch = 0.1, Gap = 0.08 },      -- Magic Poofs (PSE), low: a glob splats
	MonsterThrow    = { Id = id(137081214744553), Volume = 0.22, Speed = 1.1, Pitch = 0.08, Gap = 0.1 }, -- whoosh: a spear is thrown
	MonsterThunk    = { Id = id(9113225986), Volume = 0.17, Speed = 1.2, Pitch = 0.1, Gap = 0.08 },     -- Axe Impact Thuddy Hits (PSE), higher: an arrow or spear sticks
	MonsterIceHit   = { Id = id(140692325552736), Volume = 0.72, Speed = 1.2, Pitch = 0.08, Gap = 0.08 }, -- WX_Ice_Crack_02, higher: an ice shard shatters
	MonsterPuff     = { Id = id(9125640290), Volume = 0.43, Speed = 0.9, Pitch = 0.1, Gap = 0.08 },     -- Magic Poofs (PSE): a spore cloud bursts
	MonsterFireball = { Id = id(12222065), Volume = 0.18, Speed = 0.8, Pitch = 0.08, Gap = 0.1 },        -- Launching rocket, lower: a fireball roars off
	MonsterFireHit  = { Id = id(138533090376585), Volume = 0.25, Speed = 1.3, Pitch = 0.08, Gap = 0.1 }, -- Explosion Blast Impact Boom, higher and small: a fireball bursts
	MonsterBoltHit  = { Id = id(9114277757), Volume = 0.75, Speed = 0.8, Pitch = 0.08, Gap = 0.1 },      -- Electric Zaps 12 (PSE), lower: a bolt strikes

	-- the new turrets' shows (Controllers.TurretShows; 2026-12-31): ids already used above, tuned for them; their loudness
	-- is lowered again by rarity (Data.TurretActRules.ShowByTier). NEED A LISTEN IN STUDIO, each beside its turret
	GoatSnort    = { Id = id(9113980319), Volume = 0.9, Speed = 2.5, Pitch = 0.12, Gap = 0.4 },      -- Giant Crab Monster Roar Growl 1 (PSE), very fast: a goat grumbles
	GoatButt     = { Id = id(9113225986), Volume = 0.4, Speed = 0.75, Pitch = 0.08, Gap = 0.08 },     -- Axe Impact Thuddy Hits (PSE), low: horns on stone
	StoneBounce  = { Id = id(9119912427), Volume = 0.5, Speed = 0.72, Pitch = 0.1, Gap = 0.06 },      -- Table Impact Drop (PSE), low: a boulder bounces
	StoneBreak   = { Id = id(9125869504), Volume = 0.7, Speed = 1.15, Pitch = 0.1, Gap = 0.1 },       -- Rock Cracks Debris (PSE): a boulder falls apart
	SnowGate     = { Id = id(9125626478), Volume = 0.5, Speed = 1.1, Pitch = 0.05, Gap = 0.1 },       -- the lever clunk: a gate lifts
	SnowCrunch   = { Id = id(96692894596329), Volume = 0.7, Speed = 0.8, Pitch = 0.1, Gap = 0.12 },   -- Snow Footstep 1, low: a snowball rolls on
	SnowStick    = { Id = id(72264591133889), Volume = 0.45, Speed = 0.75, Pitch = 0.12, Gap = 0.05 }, -- ui-pop-sound, low: a monster gets stuck in the snowball
	SnowBurst    = { Id = id(9125640290), Volume = 0.75, Speed = 0.6, Pitch = 0.06, Gap = 0.1 },      -- Magic Poofs (PSE), low: a big snowball bursts
	DiscoKick    = { Id = id(1837830640), Volume = 0.35, Speed = 1.9, Gap = 0.2 },                    -- BOOM-Mid Boom 04 (APM), fast: the bass drum
	DiscoDrop    = { Id = id(9119872797), Volume = 0.75, Speed = 0.9, Gap = 0.5, Layer = "DiscoChime" }, -- Synth Whomps 8 (PSE): the beat drops
	DiscoChime   = { Id = id(9116394545), Volume = 3, Speed = 1.2, Gap = 0.5 },                       -- Magic Glows chiming hits (PSE): the glitter over it
	TubeFlop     = { Id = id(137081214744553), Volume = 0.2, Speed = 1.35, Pitch = 0.12, Gap = 0.1 },  -- whoosh, higher: an arm flops over
	TubeSlap     = { Id = id(9119912427), Volume = 0.42, Speed = 1.5, Pitch = 0.12, Gap = 0.08 },      -- Table Impact Drop (PSE), high: it slaps down
	GloveWind    = { Id = id(9125819208), Volume = 0.2, Speed = 1.6, Pitch = 0.06, Gap = 0.1 },        -- Robot Impact Metal Clangs (PSE), high: a spring is squeezed
	GlovePow     = { Id = id(9113225986), Volume = 0.42, Speed = 0.9, Pitch = 0.08, Gap = 0.08 },      -- Axe Impact Thuddy Hits (PSE): the glove hits
	GloveBell    = { Id = id(3299794881), Volume = 0.5, Speed = 1.25, Pitch = 0.02, Gap = 0.3 },       -- Slot Machine Stop ding, higher: ding! goes the ring
	GloveCrash   = { Id = id(9119912427), Volume = 0.4, Speed = 0.8, Pitch = 0.1, Gap = 0.1 },         -- Table Impact Drop (PSE), low: a monster lands on its friends
	ToastLever   = { Id = id(9120098454), Volume = 0.55, Speed = 0.8, Pitch = 0.05, Gap = 0.1 },       -- Toggle Switch Metal (PSE), low: the lever goes down
	ToastPop     = { Id = id(9125819208), Volume = 0.42, Speed = 1.45, Pitch = 0.05, Gap = 0.1, Layer = "ToastDing" }, -- Robot Impact Metal Clangs (PSE), higher: the toaster pops
	ToastDing    = { Id = id(3299794881), Volume = 0.35, Speed = 1.6, Pitch = 0.02, Gap = 0.1 },       -- Slot Machine Stop ding, high: done!
	ToastLand    = { Id = id(12222065), Volume = 0.16, Speed = 1.5, Pitch = 0.1, Gap = 0.08 },         -- Launching rocket, fast: burning toast hits the ground and hisses on
	ToastCrumble = { Id = id(9125640290), Volume = 0.4, Speed = 1.15, Pitch = 0.1, Gap = 0.08 },       -- Magic Poofs (PSE): a slice falls to crumbs
	TrapLever    = { Id = id(9125626478), Volume = 0.4, Speed = 1.3, Pitch = 0.06, Gap = 0.1 },        -- Lever Mechanism clunk (PSE), higher: the mouse yanks its lever
	TrapLand     = { Id = id(9119912427), Volume = 0.42, Speed = 0.95, Pitch = 0.08, Gap = 0.1 },      -- Table Impact Drop (PSE): the trap lands on its back
	TrapSnap     = { Id = id(9114026047), Volume = 4.5, Speed = 1.35, Pitch = 0.06, Gap = 0.08 },      -- Date Stamp Big Office Impact (PSE), faster: SNAP
	TrapCrank    = { Id = id(9116785204), Volume = 0.42, Speed = 1.1, Pitch = 0.05, Gap = 0.1 },       -- Metal Ratchet Small Ratchet Clicks (PSE): it winds itself up
	LogKick      = { Id = id(9113225986), Volume = 0.32, Speed = 1, Pitch = 0.08, Gap = 0.08 },        -- Axe Impact on wood (PSE): the beaver's tail hits the log
	LogThud      = { Id = id(9119912427), Volume = 0.62, Speed = 0.6, Pitch = 0.08, Gap = 0.08 },      -- Table Impact Drop (PSE), low: a log hits the ground
	LogRoll      = { Id = id(9125869504), Volume = 0.45, Speed = 0.8, Pitch = 0.08, Gap = 0.15 },      -- Rock Cracks Debris (PSE), low: it rumbles on
	LogBonk      = { Id = id(9119912427), Volume = 0.4, Speed = 1.7, Pitch = 0.14, Gap = 0.05 },       -- Table Impact Drop (PSE), high: bonk, a head
	LogBreak     = { Id = id(9113225986), Volume = 0.5, Speed = 0.65, Pitch = 0.08, Gap = 0.08, Layer = "LogBonk" }, -- Axe Impact on wood (PSE), low: it splits into firewood
	CornToss     = { Id = id(9125640290), Volume = 0.4, Speed = 1.35, Pitch = 0.08, Gap = 0.1 },       -- Magic Poofs (PSE), higher: the pot spits a handful
	CornPop      = { Id = id(72264591133889), Volume = 0.5, Speed = 1.25, Pitch = 0.22, Gap = 0.03, Pool = 5 }, -- ui-pop-sound, every pitch: pop, pop, pop-pop
	MonkeyThrow  = { Id = id(137081214744553), Volume = 0.24, Speed = 1.3, Pitch = 0.1, Gap = 0.08 },  -- whoosh, higher: a banana flies
	MonkeyMunch  = { Id = id(96692894596329), Volume = 0.5, Speed = 1.5, Pitch = 0.12, Gap = 0.05 },   -- Snow Footstep 1, high: munch, munch
	BananaSplat  = { Id = id(9125640290), Volume = 0.45, Speed = 0.8, Pitch = 0.1, Gap = 0.08 },       -- Magic Poofs (PSE), low: splat
	BananaSlip   = { Id = id(137081214744553), Volume = 0.45, Speed = 1.9, Pitch = 0.08, Gap = 0.08 }, -- whoosh, very high: a foot shoots away
	BananaCrash  = { Id = id(9119912427), Volume = 0.45, Speed = 0.9, Pitch = 0.1, Gap = 0.08 },       -- Table Impact Drop (PSE): they go down in a heap
	YoYoDrop     = { Id = id(137081214744553), Volume = 0.32, Speed = 0.75, Pitch = 0.06, Gap = 0.1 }, -- whoosh, lower: down it goes
	YoYoSpin     = { Id = id(9118920576), Volume = 0.34, Speed = 1.4, Pitch = 0.05, Gap = 0.15 },      -- Servo Motor 13 (PSE), higher: it spins on the spot
	YoYoHit      = { Id = id(9113225986), Volume = 0.26, Speed = 1.25, Pitch = 0.1, Gap = 0.06 },      -- Axe Impact on wood (PSE), higher: it rolls over somebody
	YoYoCatch    = { Id = id(9119912427), Volume = 0.35, Speed = 1.6, Pitch = 0.06, Gap = 0.1 },       -- Table Impact Drop (PSE), high: slap, back in the hand
	JackNote     = { Id = id(81200237742121), Volume = 0.42, Gap = 0.03, Pool = 4 },                    -- VC spin chime 1: a note of the tune (the show sets its pitch)
	JackShut     = { Id = id(9119912427), Volume = 0.4, Speed = 1.35, Pitch = 0.05, Gap = 0.2 },       -- Table Impact Drop (PSE), higher: the lid shuts over him
	JackPop      = { Id = id(9125819208), Volume = 0.5, Speed = 1.15, Pitch = 0.05, Gap = 0.2, Layer = "JackBoing" }, -- Robot Impact Metal Clangs (PSE): the lid flies open
	JackBoing    = { Id = id(137081214744553), Volume = 0.55, Speed = 0.8, Gap = 0.2 },                -- whoosh, low: out he comes
	JackYell     = { Id = id(9113980319), Volume = 1.3, Speed = 1.9, Pitch = 0.08, Gap = 0.3 },        -- Giant Crab Monster Roar Growl 1 (PSE), fast: BWAAH
	JackHome     = { Id = id(9119912427), Volume = 0.35, Speed = 1.1, Pitch = 0.05, Gap = 0.2 },       -- Table Impact Drop (PSE): back on his box
	PaintSpit    = { Id = id(72264591133889), Volume = 0.32, Speed = 0.8, Pitch = 0.08, Gap = 0.1 },   -- ui-pop-sound, lower: ptoo
	PaintSplat   = { Id = id(9125640290), Volume = 0.26, Speed = 1.05, Pitch = 0.12, Gap = 0.08 },     -- Magic Poofs (PSE): splat
	PaintPop     = { Id = id(72264591133889), Volume = 0.75, Speed = 0.6, Pitch = 0.05, Gap = 0.1, Layer = "PaintBurst" }, -- ui-pop-sound, low: POP
	PaintBurst   = { Id = id(9125640290), Volume = 0.55, Speed = 0.7, Pitch = 0.08, Gap = 0.1 },       -- Magic Poofs (PSE), low: paint everywhere

	-- group 1a (2026-12-31): Chicken Coop, The Fisherman, Hornet Hive, Garden Gnomes, Frog King, Monster Flinger. Need a listen too
	HenAngry     = { Id = id(9113980319), Volume = 0.55, Speed = 3.6, Pitch = 0.14, Gap = 0.3 },     -- Giant Crab Monster Roar Growl 1 (PSE), as fast as it goes: a squawk
	HenPeck      = { Id = id(137727855471828), Volume = 0.35, Speed = 0.8, Pitch = 0.15, Gap = 0.07 }, -- "Tick", lower: a beak
	HenDown      = { Id = id(9125640290), Volume = 0.45, Speed = 1.7, Pitch = 0.1, Gap = 0.15 },     -- Magic Poofs (PSE), fast: feathers
	EggBang      = { Id = id(138533090376585), Volume = 0.35, Speed = 1.7, Pitch = 0.1, Gap = 0.12, Layer = "EggSplat" }, -- Explosion Blast Impact Boom, fast: an egg goes off
	EggSplat     = { Id = id(72264591133889), Volume = 0.6, Speed = 0.55, Gap = 0.12 },              -- ui-pop-sound, low: the yolk
	RodCast      = { Id = id(137081214744553), Volume = 0.5, Speed = 1.35, Pitch = 0.06, Gap = 0.2 }, -- whoosh, fast: the line flies out
	RodHook      = { Id = id(3299794881), Volume = 0.4, Speed = 1.3, Gap = 0.2 },                    -- Slot Machine Stop: got one!
	RodReel      = { Id = id(9116785204), Volume = 0.45, Speed = 1.5, Pitch = 0.05, Gap = 0.2 },     -- Metal Ratchet Small Ratchet Clicks 13 (PSE), fast: the reel
	RodSnap      = { Id = id(136967567038278), Volume = 0.5, Speed = 1.2, Pitch = 0.08, Gap = 0.2 }, -- SFX_Bow_Shot_1: the line twangs
	FishDrop     = { Id = id(9113225986), Volume = 0.6, Speed = 0.55, Pitch = 0.06, Gap = 0.12, Layer = "FishDust" }, -- Axe Impact Thuddy Hits (PSE), very low: a hard landing
	FishDust     = { Id = id(9125869504), Volume = 0.4, Speed = 0.9, Gap = 0.12 },                   -- Rock Cracks Debris (PSE)
	HiveBuzz     = { Id = id(9118920576), Volume = 0.35, Speed = 2.4, Pitch = 0.12, Gap = 0.25 },    -- Servo Motor 13 (PSE), very fast: hornets take off
	HiveSting    = { Id = id(72264591133889), Volume = 0.3, Speed = 1.9, Pitch = 0.15, Gap = 0.05 }, -- ui-pop-sound, high: a sting
	HiveGrow     = { Id = id(15675055424), Volume = 0.45, Speed = 0.7, Pitch = 0.05, Gap = 0.3 },    -- Roblox_UI_Cute_Pop, low: one more hornet
	GnomeGiggle  = { Id = id(15675055424), Volume = 0.45, Speed = 1.5, Pitch = 0.2, Gap = 0.25 },    -- Roblox_UI_Cute_Pop, high: a gnome is up to something
	GnomeWhack   = { Id = id(9113225986), Volume = 0.45, Speed = 1.15, Pitch = 0.1, Gap = 0.07 },    -- Axe Impact Thuddy Hits (PSE), fast: a garden tool on a shin
	GnomeThrow   = { Id = id(137081214744553), Volume = 0.35, Speed = 1.6, Pitch = 0.12, Gap = 0.12 }, -- whoosh, fast
	GnomePot     = { Id = id(118987440163311), Volume = 0.4, Speed = 0.8, Pitch = 0.1, Gap = 0.08 }, -- glass_shatter_01, low: a flower pot breaks
	FrogTongue   = { Id = id(136967567038278), Volume = 0.5, Speed = 0.75, Pitch = 0.08, Gap = 0.12 }, -- SFX_Bow_Shot_1, low: the tongue shoots out
	FrogGulp     = { Id = id(72264591133889), Volume = 0.65, Speed = 0.42, Pitch = 0.06, Gap = 0.12 }, -- ui-pop-sound, very low: gulp
	FrogSpit     = { Id = id(9125640290), Volume = 0.5, Speed = 1.25, Pitch = 0.1, Gap = 0.12 },     -- Magic Poofs (PSE): spat out
	FrogBurp     = { Id = id(9113980319), Volume = 0.7, Speed = 0.75, Pitch = 0.05, Gap = 0.8 },     -- Giant Crab Monster Roar Growl 1 (PSE), low: a royal burp
	FrogFlop     = { Id = id(1837830640), Volume = 0.6, Speed = 0.95, Gap = 0.3, Layer = "FrogSplat" }, -- BOOM-Mid Boom 04 (APM): the belly
	FrogSplat    = { Id = id(9125640290), Volume = 0.7, Speed = 0.5, Gap = 0.3 },                    -- Magic Poofs (PSE), low
	FlingGrab    = { Id = id(6875748361), Volume = 0.35, Speed = 2, Pitch = 0.06, Gap = 0.5 },       -- Viking War Horn, fast: the elephant trumpets
	FlingWhirl   = { Id = id(137081214744553), Volume = 0.45, Speed = 0.9, Pitch = 0.08, Gap = 0.15 }, -- whoosh: round it goes
	FlingThrow   = { Id = id(137418155440140), Volume = 0.6, Speed = 1.8, Pitch = 0.05, Gap = 0.2 }, -- WX_Wind_Gust_Strong_02, fast: let go
	FlingLand    = { Id = id(1837830640), Volume = 0.5, Speed = 1.25, Pitch = 0.05, Gap = 0.15, Layer = "FishDust" }, -- BOOM-Mid Boom 04 (APM), fast: it lands in the pack

	-- group 2a (2026-12-31): Junk Cannon, Hot Potato, Human Cannonball, Giant Cat, Baby Volcano, Hungry Chest, Pinball Cannon, Party
	-- Cake. Need a listen too
	JunkLoad     = { Id = id(9120098454), Volume = 0.4, Speed = 1.3, Pitch = 0.12, Gap = 0.15 },     -- Toggle Switch Metal Industrial (PSE): clunk, down the pipe
	JunkFire     = { Id = id(118395612976324), Volume = 0.38, Speed = 1.3, Pitch = 0.1, Gap = 0.12 }, -- Cannon Blast, higher: a trumpet of a cannon
	JunkThud     = { Id = id(9119912427), Volume = 0.5, Speed = 1, Pitch = 0.12, Gap = 0.05 },       -- Table Impact Drop (PSE): a boot, a stone
	JunkClang    = { Id = id(9125819208), Volume = 0.4, Speed = 1.7, Pitch = 0.12, Gap = 0.06 },     -- Robot Impact Metal Clangs (PSE), fast: a pan
	JunkRing     = { Id = id(2415965014), Volume = 0.35, Speed = 1.25, Pitch = 0.06, Gap = 0.12, Layer = "JunkThud" }, -- ding-ding: the alarm clock
	JunkBoom     = { Id = id(138533090376585), Volume = 0.5, Speed = 1.15, Pitch = 0.06, Gap = 0.1 }, -- Explosion Blast Impact Boom: a rare one goes up
	PotatoToss   = { Id = id(15675055424), Volume = 0.4, Speed = 0.95, Pitch = 0.08, Gap = 0.06 },    -- cute pop: off it goes
	PotatoTick   = { Id = id(137727855471828), Volume = 0.22, Speed = 1.1, Pitch = 0.02, Gap = 0.05 }, -- tick: faster and higher with every throw
	PotatoBang   = { Id = id(1837830640), Volume = 0.55, Speed = 1.1, Pitch = 0.06, Gap = 0.1 },      -- mid boom, deeper the more throws
	DummyShot    = { Id = id(118395612976324), Volume = 0.5, Speed = 0.95, Pitch = 0.05, Gap = 0.15, Layer = "DummyWhee" }, -- Cannon Blast: and off they go
	DummyWhee    = { Id = id(137081214744553), Volume = 0.35, Speed = 0.8, Pitch = 0.06, Gap = 0.15 }, -- whoosh, long: through the air
	DummySlam    = { Id = id(9113225986), Volume = 0.7, Speed = 0.8, Pitch = 0.08, Gap = 0.1 },        -- thud on wood, low: down
	CatSwat      = { Id = id(137081214744553), Volume = 0.45, Speed = 1.15, Pitch = 0.08, Gap = 0.12 }, -- whoosh: a paw goes by
	CatHit       = { Id = id(9119912427), Volume = 0.6, Speed = 0.7, Pitch = 0.08, Gap = 0.12 },       -- Table Impact Drop (PSE), low: smack
	CatPounce    = { Id = id(9113980319), Volume = 0.35, Speed = 1.9, Pitch = 0.05, Gap = 0.5 },       -- creature roar, high: mrrraow
	CatLand      = { Id = id(1837830640), Volume = 0.6, Speed = 0.75, Pitch = 0.05, Gap = 0.4 },       -- mid boom, low: all of it at once
	CatPurr      = { Id = id(9112823563), Volume = 0.35, Speed = 1.7, Pitch = 0.04, Gap = 0.3 },       -- lava rumble, fast: purring
	LavaBurp     = { Id = id(103148587203698), Volume = 0.6, Speed = 1.3, Pitch = 0.08, Gap = 0.2 },   -- lava bubbles, quick: a burp
	LavaTantrum  = { Id = id(9112823563), Volume = 0.6, Speed = 1.1, Pitch = 0.05, Gap = 0.5 },        -- lava rumble: it has had enough
	LavaPlop     = { Id = id(9119912427), Volume = 0.4, Speed = 0.85, Pitch = 0.12, Gap = 0.08 },      -- Table Impact Drop (PSE), low: a lump lands
	LavaErupt    = { Id = id(1837830640), Volume = 0.55, Speed = 0.9, Pitch = 0.05, Gap = 0.4 },       -- mid boom: up it goes
	ChestBait    = { Id = id(9113849492), Volume = 0.55, Speed = 1.1, Pitch = 0.06, Gap = 0.2 },       -- coins clinking: free gold
	ChestOpen    = { Id = id(9112823563), Volume = 0.5, Speed = 1.5, Pitch = 0.05, Gap = 0.4 },        -- lava rumble, fast: the ground opens
	ChestSnap    = { Id = id(9113225986), Volume = 0.8, Speed = 0.6, Pitch = 0.05, Gap = 0.3 },        -- thud on wood, low: jaws as big as a barn door
	ChestMunch   = { Id = id(9113225986), Volume = 0.4, Speed = 1.25, Pitch = 0.1, Gap = 0.12 },       -- thud on wood: munch
	ChestSpit    = { Id = id(72264591133889), Volume = 0.45, Speed = 0.85, Pitch = 0.1, Gap = 0.05 },  -- pop, low: ptooey
	ChestBurp    = { Id = id(9113980319), Volume = 0.35, Speed = 1.5, Pitch = 0.08, Gap = 0.4 },       -- creature roar, high: pardon
	PinPull      = { Id = id(9116785204), Volume = 0.4, Speed = 1.3, Pitch = 0.05, Gap = 0.3 },        -- ratchet: the plunger is pulled
	PinShot      = { Id = id(9125626478), Volume = 0.7, Speed = 0.8, Pitch = 0.05, Gap = 0.3 },        -- lever clunk, low: and let go
	PinHit       = { Id = id(2415965014), Volume = 0.34, Speed = 1, Pitch = 0.03, Gap = 0.05 },        -- ding: points! (the show raises it with every bounce)
	PinBumper    = { Id = id(15675055424), Volume = 0.5, Speed = 0.8, Pitch = 0.06, Gap = 0.06 },      -- cute pop, low: a bumper kicks
	PinWall      = { Id = id(9125819208), Volume = 0.45, Speed = 1.3, Pitch = 0.08, Gap = 0.08 },      -- metal clang: off a wall
	PinFull      = { Id = id(3299794881), Volume = 0.55, Speed = 1.1, Pitch = 0.02, Gap = 1 },         -- reel ding: at full speed
	CakeNote     = { Id = id(15675055424), Volume = 0.45, Speed = 1, Pitch = 0, Gap = 0.05 },          -- cute pop: one note of the birthday tune a rocket (the show tunes it)
	CakeWhoosh   = { Id = id(12222065), Volume = 0.3, Speed = 1.6, Pitch = 0.08, Gap = 0.3 },          -- launching rocket, small and high
	CakeBang     = { Id = id(138533090376585), Volume = 0.42, Speed = 1.5, Pitch = 0.14, Gap = 0.07 }, -- explosion, high: a firework
	CakeCandle   = { Id = id(81200237742121), Volume = 0.5, Speed = 1.1, Pitch = 0.03, Gap = 0.5 },    -- chime: one more candle

	-- group 2b (2026-12-31): Dice Thrower, Wanted Poster, Genie Lamp, Giant Bathtub, Shrink Lamp, Grave Digger, Ghost Train, Snow Globe.
	-- Need a listen too
	DiceRattle   = { Id = id(9119912427), Volume = 0.4, Speed = 2.1, Pitch = 0.2, Gap = 0.05, Layer = "DiceShake" }, -- Table Impact Drop (PSE), very fast: a die in a cup
	DiceShake    = { Id = id(9116785204), Volume = 0.4, Speed = 0.8, Pitch = 0.08, Gap = 0.2 },      -- Metal Ratchet Small Ratchet Clicks (PSE), low: rattle, rattle
	DiceThrow    = { Id = id(137081214744553), Volume = 0.6, Speed = 0.7, Pitch = 0.05, Gap = 0.2 }, -- whoosh, low: out it goes
	DiceLand     = { Id = id(1837830640), Volume = 0.6, Speed = 1.15, Pitch = 0.05, Gap = 0.15, Layer = "LogThud" }, -- BOOM-Mid Boom 04 (APM): as heavy as it looks
	DiceBang     = { Id = id(138533090376585), Volume = 0.5, Pitch = 0.04, Gap = 0.05, Pool = 6 },   -- Explosion Blast Impact Boom: each one a little higher
	DicePuff     = { Id = id(9125640290), Volume = 0.6, Speed = 0.55, Gap = 0.2 },                   -- Magic Poofs (PSE), low: one sad puff
	DiceAgain    = { Id = id(15675055424), Volume = 0.6, Speed = 0.8, Gap = 0.3 },                   -- Roblox_UI_Cute_Pop: a six, again!
	WantedShot   = { Id = id(9117399569), Volume = 0.34, Speed = 0.9, Pitch = 0.08, Gap = 0.05 },    -- Pistol Single Shots 1 (PSE): bang
	WantedPing   = { Id = id(9125819208), Volume = 0.16, Speed = 2.3, Pitch = 0.2, Gap = 0.12 },     -- Robot Impact Metal Clangs (PSE), very high: ricochet
	WantedNoon   = { Id = id(81975878080511), Volume = 0.8, Speed = 0.5, Gap = 0.5 },                -- VC spin chime 5, slowed: the clock strikes noon
	WantedBang   = { Id = id(118395612976324), Volume = 0.3, Speed = 1.7, Pitch = 0.1, Gap = 0.05, Pool = 6 }, -- Cannon Blast, fast: he means it
	WantedNew    = { Id = id(9114026047), Volume = 4, Speed = 1, Gap = 0.3 },                        -- Date Stamp Big Office Impact (PSE): stamped, WANTED
	WantedPaid   = { Id = id(9121189379), Volume = 3, Speed = 0.9, Gap = 0.3, Layer = "Sell" },      -- coins clinking + Cash Register: the reward
	GenieWish    = { Id = id(9116394545), Volume = 3, Speed = 1.05, Gap = 0.5, Layer = "GeniePoof" }, -- Magic Glows chiming hits (PSE): your wish is my command
	GeniePoof    = { Id = id(9125640290), Volume = 0.5, Speed = 0.75, Pitch = 0.1, Gap = 0.1 },      -- Magic Poofs (PSE), low: out of thin air
	GenieRise    = { Id = id(1837834264), Volume = 0.35, Speed = 5, Gap = 0.3 },                     -- REVERSE HARD STOP-Noise Build 03 (APM), very fast: it comes down (its stop meets the landing)
	GenieFist    = { Id = id(1837830640), Volume = 0.9, Speed = 0.9, Pitch = 0.04, Gap = 0.2, Layer = "LogThud" }, -- BOOM-Mid Boom 04 (APM): the fist
	GenieClang   = { Id = id(9125819208), Volume = 0.6, Speed = 0.72, Pitch = 0.1, Gap = 0.06, Pool = 5 }, -- Robot Impact Metal Clangs (PSE), low: an anvil
	GenieWhirl   = { Id = id(137081214744553), Volume = 0.3, Speed = 1.45, Pitch = 0.1, Gap = 0.12 }, -- whoosh, fast: two swords go round
	GenieClap    = { Id = id(9113225986), Volume = 0.5, Speed = 1.1, Pitch = 0.06, Gap = 0.12 },     -- Axe Impact Thuddy Hits (PSE): CLAP
	TubBlow      = { Id = id(15675055424), Volume = 0.3, Speed = 1.25, Pitch = 0.15, Gap = 0.2 },    -- Roblox_UI_Cute_Pop: bubbles float off
	TubPop       = { Id = id(72264591133889), Volume = 0.3, Speed = 1.7, Pitch = 0.2, Gap = 0.05, Pool = 5 }, -- ui-pop-sound, high: a bubble pops
	TubTip       = { Id = id(9125819208), Volume = 0.4, Speed = 0.55, Gap = 0.3 },                   -- Robot Impact Metal Clangs (PSE), very low: the tub groans over
	TubPour      = { Id = id(137418155440140), Volume = 0.7, Speed = 1.3, Gap = 0.3 },               -- WX_Wind_Gust_Strong_02, fast: the water goes over the edge
	TubWave      = { Id = id(137418155440140), Volume = 0.9, Speed = 0.8, Gap = 0.5, Layer = "FrogSplat" }, -- WX_Wind_Gust_Strong_02, low: here comes the wave
	TubSplash    = { Id = id(9125640290), Volume = 0.45, Speed = 0.65, Pitch = 0.12, Gap = 0.08 },   -- Magic Poofs (PSE), low: splash
	TubQuack     = { Id = id(9113980319), Volume = 0.7, Speed = 3.1, Pitch = 0.06, Gap = 0.2 },      -- Giant Crab Monster Roar Growl 1 (PSE), very fast: QUACK
	TubSquash    = { Id = id(1837830640), Volume = 0.6, Speed = 1.4, Gap = 0.2, Layer = "TubSqueak" }, -- BOOM-Mid Boom 04 (APM), fast: a very big duck comes down
	TubSqueak    = { Id = id(72264591133889), Volume = 0.6, Speed = 0.7, Gap = 0.2 },                -- ui-pop-sound, low: and squeaks
	TubPlop      = { Id = id(15675055424), Volume = 0.5, Speed = 0.6, Gap = 0.3 },                   -- Roblox_UI_Cute_Pop, low: plop, back in the tub
	ShrinkClick  = { Id = id(15675032796), Volume = 0.6, Speed = 0.7, Gap = 0.3 },                   -- Roblox_UI_Small_Click, low: the lamp goes on, or off
	ShrinkZap    = { Id = id(120147902163457), Volume = 0.34, Speed = 0.6, Pitch = 0.08, Gap = 0.12, Layer = "ShrinkDown" }, -- Retro Pew, slowed: a shrink ray
	ShrinkDown   = { Id = id(9116394545), Volume = 1.2, Speed = 1.7, Pitch = 0.1, Gap = 0.2 },       -- Magic Glows chiming hits (PSE), fast: down to nothing
	ShrinkPop    = { Id = id(15675055424), Volume = 0.3, Speed = 1.6, Pitch = 0.2, Gap = 0.08 },     -- Roblox_UI_Cute_Pop, high: one is small
	ShrinkSqueak = { Id = id(72264591133889), Volume = 0.6, Speed = 2.1, Pitch = 0.2, Gap = 0.05, Pool = 5 }, -- ui-pop-sound, very high: squeak, underfoot
	ShrinkFizz   = { Id = id(9125640290), Volume = 0.14, Speed = 1.7, Pitch = 0.2, Gap = 0.35 },     -- Magic Poofs (PSE), fast, soft: the light burns
	DigSwing     = { Id = id(137081214744553), Volume = 0.6, Speed = 0.55, Pitch = 0.05, Gap = 0.2 }, -- whoosh, very low: the shovel comes round
	DigWhack     = { Id = id(9125819208), Volume = 0.7, Speed = 0.8, Pitch = 0.1, Gap = 0.2, Layer = "LogThud" }, -- Robot Impact Metal Clangs (PSE): CLANG
	DigScoop     = { Id = id(9119912427), Volume = 0.6, Speed = 0.7, Pitch = 0.08, Gap = 0.2 },      -- Table Impact Drop (PSE), low: into the earth
	DigFling     = { Id = id(137081214744553), Volume = 0.45, Speed = 0.9, Pitch = 0.06, Gap = 0.2 }, -- whoosh: a gravestone goes
	DigSmash     = { Id = id(1837830640), Volume = 0.6, Speed = 1.25, Pitch = 0.06, Gap = 0.15, Layer = "LogThud" }, -- BOOM-Mid Boom 04 (APM), fast: and lands
	DigRise      = { Id = id(9114858583), Volume = 0.7, Speed = 0.6, Gap = 0.3, Layer = "DigGroan" }, -- Ice Crackle Large Block Cracks (PSE), low: the earth opens
	DigGroan     = { Id = id(9113980319), Volume = 0.35, Speed = 0.75, Pitch = 0.08, Gap = 0.3 },    -- Giant Crab Monster Roar Growl 1 (PSE), low: somebody gets up
	DigClaw      = { Id = id(9119912427), Volume = 0.2, Speed = 2.6, Pitch = 0.25, Gap = 0.08, Pool = 5 }, -- Table Impact Drop (PSE), very fast: bones
	DigRest      = { Id = id(9119912427), Volume = 0.4, Speed = 1.8, Pitch = 0.2, Gap = 0.1, Layer = "GeniePoof" }, -- the same: they fall to bits
	DigCaw       = { Id = id(9113980319), Volume = 0.16, Speed = 2.5, Pitch = 0.1, Gap = 2 },        -- Giant Crab Monster Roar Growl 1 (PSE), very fast, soft: his crow
	TrainHorn    = { Id = id(6875748361), Volume = 0.55, Speed = 1.9, Gap = 0.5, Layer = "TrainHorn2" }, -- Viking War Horn, fast: HOOOT
	TrainHorn2   = { Id = id(6875748361), Volume = 0.4, Speed = 2.4, Gap = 0.5 },                    -- the same, a third higher: a train has two
	TrainTrack   = { Id = id(9125819208), Volume = 0.12, Speed = 1.9, Pitch = 0.1, Gap = 0.05, Pool = 5 }, -- Robot Impact Metal Clangs (PSE), high: rail after rail
	TrainOut     = { Id = id(137418155440140), Volume = 0.9, Speed = 1.1, Gap = 0.5, Layer = "LogThud" }, -- WX_Wind_Gust_Strong_02: out of the tunnel
	TrainChuff   = { Id = id(9125640290), Volume = 0.4, Speed = 0.6, Pitch = 0.06, Gap = 0.08, Pool = 5 }, -- Magic Poofs (PSE), low: chuff, chuff, chuff
	TrainHit     = { Id = id(9113225986), Volume = 0.4, Speed = 0.9, Pitch = 0.15, Gap = 0.08, Pool = 5 }, -- Axe Impact Thuddy Hits (PSE): run over
	TrainGone    = { Id = id(9116394545), Volume = 1.6, Speed = 0.7, Gap = 0.5, Layer = "GeniePoof" }, -- Magic Glows chiming hits (PSE), low: gone, as if it never was
	GhostOut     = { Id = id(1837834264), Volume = 0.1, Speed = 7, Pitch = 0.15, Gap = 0.2 },        -- REVERSE HARD STOP-Noise Build 03 (APM), very fast: whooo
	GhostBoo     = { Id = id(9125640290), Volume = 0.4, Speed = 1.1, Pitch = 0.2, Gap = 0.08, Pool = 5 }, -- Magic Poofs (PSE): BOO
	SnowPuff     = { Id = id(9125640290), Volume = 0.4, Speed = 0.9, Pitch = 0.12, Gap = 0.15 },     -- Magic Poofs (PSE): a cloud puffs off
	SnowFlurry   = { Id = id(137418155440140), Volume = 0.5, Speed = 1.7, Pitch = 0.12, Gap = 0.2 }, -- WX_Wind_Gust_Strong_02, fast: and blows
	GlobeFly     = { Id = id(137081214744553), Volume = 0.8, Speed = 0.42, Gap = 0.5 },              -- whoosh, very low: something huge turns over
	GlobeLand    = { Id = id(1837830640), Volume = 0.8, Speed = 0.95, Gap = 0.5, Layer = "GlobeGlass" }, -- BOOM-Mid Boom 04 (APM): down it comes
	GlobeGlass   = { Id = id(9114858583), Volume = 0.6, Speed = 1.35, Pitch = 0.05, Gap = 0.3 },     -- Ice Crackle Large Block Cracks (PSE): glass on stone
	GlobeUp      = { Id = id(9116394545), Volume = 1.8, Speed = 0.8, Gap = 0.5 },                    -- Magic Glows chiming hits (PSE), low: down is up
	GlobeBump    = { Id = id(9113225986), Volume = 0.6, Speed = 1.25, Gap = 0.3, Layer = "GlobeTink" }, -- Axe Impact Thuddy Hits (PSE): heads
	GlobeTink    = { Id = id(9125819208), Volume = 0.3, Speed = 2, Pitch = 0.1, Gap = 0.2 },         -- Robot Impact Metal Clangs (PSE), high: on glass
	GlobeFall    = { Id = id(1837830640), Volume = 0.8, Speed = 1.15, Gap = 0.5, Layer = "LogThud" }, -- BOOM-Mid Boom 04 (APM): and down again
	-- group 3b (2026-12-31): Haunted Organ. Need a listen too
	OrganNote    = { Id = id(6875748361), Volume = 0.2, Speed = 3, Gap = 0.05, Pool = 5 }, -- Viking War Horn, very fast: a pipe (the show sets its pitch)
	OrganReed    = { Id = id(81200237742121), Volume = 0.2, Gap = 0.05, Pool = 5 },                  -- VC spin chime 1, soft: its first breath
	OrganPass    = { Id = id(9125640290), Volume = 0.34, Speed = 1.2, Pitch = 0.2, Gap = 0.08, Pool = 5 }, -- Magic Poofs (PSE): a note goes through somebody
	OrganChord   = { Id = id(6875748361), Volume = 0.45, Speed = 1.35, Gap = 0.3, Layer = "OrganChord2" }, -- Viking War Horn, faster: all the stops out
	OrganChord2  = { Id = id(6875748361), Volume = 0.35, Speed = 2.02, Gap = 0.3 },                  -- the same, a fifth higher
	OrganRide    = { Id = id(137418155440140), Volume = 0.7, Speed = 1.2, Gap = 0.5 },               -- WX_Wind_Gust_Strong_02: they are off
	JarOpen      = { Id = id(9125819208), Volume = 0.45, Speed = 1.5, Gap = 0.3, Layer = "JarWind" }, -- Robot Impact Metal Clangs (PSE), high: the lid flies open
	JarWind      = { Id = id(137418155440140), Volume = 0.9, Speed = 0.9, Gap = 0.4 },               -- WX_Wind_Gust_Strong_02: and out it comes
	JarBlow      = { Id = id(137418155440140), Volume = 0.4, Speed = 1.35, Pitch = 0.1, Gap = 0.6 }, -- the same, softer: it wanders
	JarGust      = { Id = id(137418155440140), Volume = 1, Speed = 0.7, Gap = 0.5, Layer = "JarSuck" }, -- the same, low: it swells
	JarSuck      = { Id = id(1837834264), Volume = 0.3, Speed = 4.4, Gap = 0.5 },                    -- REVERSE HARD STOP-Noise Build 03 (APM), very fast: and draws them up
	JarCow       = { Id = id(6875748361), Volume = 0.45, Speed = 1.15, Pitch = 0.05, Gap = 0.4 },              -- Viking War Horn, a little high: a cow that is not amused
	JarThud      = { Id = id(9113225986), Volume = 0.5, Speed = 0.85, Pitch = 0.12, Gap = 0.08, Pool = 5 }, -- Axe Impact Thuddy Hits (PSE): one comes down
	JarTake      = { Id = id(9125640290), Volume = 0.7, Speed = 0.7, Gap = 0.3 },                    -- Magic Poofs (PSE), low: it took something in
	JarShut      = { Id = id(9119912427), Volume = 0.6, Speed = 1.3, Gap = 0.3 },                    -- Table Impact Drop (PSE), higher: the lid shuts
	ChessLay     = { Id = id(9119912427), Volume = 0.7, Speed = 0.8, Gap = 0.4, Layer = "ChessPut" }, -- Table Impact Drop (PSE), low: the board folds out
	ChessPut     = { Id = id(9119912427), Volume = 0.35, Speed = 2, Pitch = 0.06, Gap = 0.1 },       -- the same, fast: a man put down on the little board
	ChessClock   = { Id = id(15675032796), Volume = 0.5, Speed = 0.8, Gap = 0.1 },                   -- Roblox_UI_Small_Click, low: he hits the clock
	ChessStep    = { Id = id(9119912427), Volume = 0.5, Speed = 0.75, Pitch = 0.1, Gap = 0.06, Pool = 5 }, -- Table Impact Drop (PSE), low: a pawn as tall as a house
	ChessLeap    = { Id = id(137418155440140), Volume = 0.5, Speed = 1.7, Gap = 0.3 },               -- WX_Wind_Gust_Strong_02, fast: the knight is in the air
	ChessLand    = { Id = id(1837830640), Volume = 0.65, Speed = 1.2, Pitch = 0.05, Gap = 0.12, Layer = "LogThud" }, -- BOOM-Mid Boom 04 (APM): and down
	ChessCharge  = { Id = id(9116785204), Volume = 0.6, Speed = 0.6, Gap = 0.3, Layer = "ChessLeap" }, -- Metal Ratchet Small Ratchet Clicks (PSE), slow: the rook grinds off
	ChessSweep   = { Id = id(137418155440140), Volume = 0.8, Speed = 1.4, Gap = 0.3 },               -- WX_Wind_Gust_Strong_02: the queen's skirts
	ChessMate    = { Id = id(1837830640), Volume = 1, Speed = 0.8, Gap = 0.5, Layer = "GlobeFall" },  -- BOOM-Mid Boom 04 (APM), low: checkmate
	ClockLay     = { Id = id(9116394545), Volume = 0.45, Speed = 1.2, Gap = 0.4 },                   -- Magic Glows (PSE): the dial opens on the lane
	ClockTick    = { Id = id(15675032796), Volume = 0.7, Speed = 0.75, Gap = 0.1 },                  -- Roblox_UI_Small_Click, low: tick
	ClockTock    = { Id = id(15675032796), Volume = 0.7, Speed = 0.55, Gap = 0.1 },                  -- the same, lower: tock
	ClockSwing   = { Id = id(9113225986), Volume = 0.45, Speed = 0.8, Pitch = 0.08, Gap = 0.12 },    -- Axe Impact Thuddy Hits (PSE), low: the hands run into them
	ClockHour    = { Id = id(9125484526), Volume = 0.6, Speed = 1.3, Gap = 0.5, Layer = "BellToll" },                    -- Deep Hits Big Reverberant Booms (PSE): BONG
	ClockCuckoo  = { Id = id(9117181540), Volume = 0.7, Speed = 1.7, Gap = 0.2 },                    -- Owl Hooting (PSE), fast: cuckoo
	ClockBack    = { Id = id(1837834264), Volume = 0.6, Speed = 1.5, Gap = 0.5 },                    -- REVERSE HARD STOP-Noise Build 03 (APM), faster: time runs backwards
	BookOpen     = { Id = id(9119912427), Volume = 0.8, Speed = 0.6, Gap = 0.4, Layer = "BookPage" }, -- Table Impact Drop (PSE), very low: the big book falls open
	BookPage     = { Id = id(137081214744553), Volume = 0.6, Speed = 0.65, Gap = 0.3 },              -- whoosh, low: a page as big as the field turns
	BookPop      = { Id = id(72264591133889), Volume = 0.45, Speed = 0.9, Pitch = 0.15, Gap = 0.05, Pool = 5 }, -- ui-pop-sound: a card stands up
	BookShut     = { Id = id(9119912427), Volume = 0.6, Speed = 0.75, Gap = 0.4 },                   -- Table Impact Drop (PSE), low: shut
	BookShark    = { Id = id(137081214744553), Volume = 0.5, Speed = 0.8, Pitch = 0.08, Gap = 0.2, Layer = "TubSplash" }, -- whoosh: the shark is in the air
	BookBite     = { Id = id(72264591133889), Volume = 0.75, Speed = 0.45, Pitch = 0.06, Gap = 0.15, Layer = "BookDive" }, -- ui-pop-sound, very low: snap
	BookDive     = { Id = id(9125640290), Volume = 0.7, Speed = 0.6, Pitch = 0.08, Gap = 0.15 },     -- Magic Poofs (PSE), low: and under again
	BookGun      = { Id = id(118395612976324), Volume = 0.4, Speed = 1.05, Pitch = 0.1, Gap = 0.05, Pool = 5 }, -- Cannon Blast: a broadside
	BookBoom     = { Id = id(9113225986), Volume = 0.55, Speed = 0.7, Pitch = 0.12, Gap = 0.06, Pool = 5 }, -- Axe Impact Thuddy Hits (PSE), low: a ball or a rock lands
	BookHorn     = { Id = id(6875748361), Volume = 0.3, Speed = 1.7, Gap = 2.5 },                    -- Viking War Horn, fast: charge
	BookGallop   = { Id = id(9113225986), Volume = 0.35, Speed = 1.5, Pitch = 0.12, Gap = 0.07, Pool = 5 }, -- Axe Impact on wood (PSE), high: hooves
	BookErupt    = { Id = id(1837830640), Volume = 0.55, Speed = 1.15, Pitch = 0.05, Gap = 0.3 },    -- BOOM-Mid Boom 04 (APM): the volcano goes off
	BookRoar     = { Id = id(9113980319), Volume = 0.4, Speed = 1.25, Pitch = 0.06, Gap = 3 },       -- Creature Mix Giant Crab Monster Roar (PSE), higher: the dinosaur
	BookStomp    = { Id = id(1837830640), Volume = 0.7, Speed = 0.95, Pitch = 0.05, Gap = 0.2, Layer = "BookBoom" }, -- BOOM-Mid Boom 04 (APM): stomp
	BookBlow     = { Id = id(137418155440140), Volume = 0.9, Speed = 1.15, Pitch = 0.05, Gap = 0.4 }, -- WX_Wind_Gust_Strong_02: huff, and puff

	-- group 3b, second half (2026-12-31): Moon Winch, Land Whale, Flying Saucer, Star Bear, Playtime. Need a listen too
	MoonPull     = { Id = id(9116785204), Volume = 0.4, Speed = 1.1, Pitch = 0.05, Gap = 0.3 },      -- Metal Ratchet Small Ratchet Clicks (PSE): one pull at the chain
	MoonStone    = { Id = id(9113225986), Volume = 0.5, Speed = 0.65, Pitch = 0.12, Gap = 0.06, Pool = 5 }, -- Axe Impact Thuddy Hits (PSE), low: a stone from up there
	MoonHang     = { Id = id(1837834264), Volume = 0.6, Speed = 2.1, Gap = 0.5 },                    -- REVERSE HARD STOP-Noise Build 03 (APM), fast: the chain gives
	MoonLand     = { Id = id(1837830640), Volume = 1, Speed = 0.55, Gap = 0.5, Layer = "MoonQuake" }, -- BOOM-Mid Boom 04 (APM), very low: the moon is down
	MoonQuake    = { Id = id(9125484526), Volume = 0.9, Speed = 0.7, Gap = 0.5, Layer = "GlobeFall" }, -- Deep Hits Big Reverberant Booms (PSE), low
	MoonHome     = { Id = id(137418155440140), Volume = 0.6, Speed = 0.6, Gap = 0.5 },               -- WX_Wind_Gust_Strong_02, very low: and off home
	WhaleSong    = { Id = id(6875748361), Volume = 0.4, Speed = 0.62, Pitch = 0.08, Gap = 3 },       -- Viking War Horn, slow: it sings
	WhaleDive    = { Id = id(9125640290), Volume = 0.8, Speed = 0.5, Pitch = 0.08, Gap = 0.3 },      -- Magic Poofs (PSE), very low: under it goes
	WhaleBlow    = { Id = id(137418155440140), Volume = 0.6, Speed = 1.9, Pitch = 0.1, Gap = 0.2 },  -- WX_Wind_Gust_Strong_02, very fast: it blows
	WhaleRumble  = { Id = id(1837834264), Volume = 0.7, Speed = 2.6, Gap = 0.5 },                    -- REVERSE HARD STOP-Noise Build 03 (APM), fast: the ground swells
	WhaleLeap    = { Id = id(137418155440140), Volume = 1, Speed = 0.95, Gap = 0.4, Layer = "WhaleCall" }, -- WX_Wind_Gust_Strong_02: out it comes
	WhaleCall    = { Id = id(6875748361), Volume = 0.55, Speed = 0.9, Gap = 0.5 },                   -- Viking War Horn, a little slow: wheee
	WhaleFlop    = { Id = id(1837830640), Volume = 1, Speed = 0.68, Gap = 0.4, Layer = "WhaleWash" }, -- BOOM-Mid Boom 04 (APM), low: flat on its belly
	WhaleWash    = { Id = id(137418155440140), Volume = 0.9, Speed = 0.75, Gap = 0.4, Layer = "FrogSplat" }, -- WX_Wind_Gust_Strong_02, low: and what it throws up
	SaucerFly    = { Id = id(137081214744553), Volume = 0.5, Speed = 0.7, Pitch = 0.1, Gap = 0.4 },  -- whoosh, slow: off to the next
	SaucerBeam   = { Id = id(9125604415), Volume = 0.45, Speed = 1.3, Pitch = 0.05, Gap = 0.4, Layer = "SaucerLift" }, -- Heavenly Presence High Frequency Feedback Stings 10 (PSE), fast: beam on
	SaucerLift   = { Id = id(15675046931), Volume = 0.5, Speed = 0.8, Gap = 0.4 },                   -- Roblox_UI_Sweep, slow: up they go
	SaucerBonk   = { Id = id(72264591133889), Volume = 0.6, Speed = 0.55, Pitch = 0.1, Gap = 0.15, Layer = "SaucerKnock" }, -- ui-pop-sound, very low: a rubber hammer
	SaucerKnock  = { Id = id(9119912427), Volume = 0.6, Speed = 1.1, Pitch = 0.1, Gap = 0.15 },      -- Table Impact Drop Leg On Wood Table 1 (PSE): bonk
	SaucerZap    = { Id = id(9114277757), Volume = 0.5, Speed = 1.15, Pitch = 0.1, Gap = 0.15 },     -- Electric Zaps 12 (PSE): the shock test
	SaucerPhoto  = { Id = id(15675059323), Volume = 0.7, Speed = 0.7, Pitch = 0.04, Gap = 0.15 },    -- Roblox_UI_Bright_Click, low: say cheese
	SaucerDrop   = { Id = id(9119872797), Volume = 0.6, Speed = 1.2, Pitch = 0.08, Gap = 0.15 },     -- Synth Whomps 8 (PSE): they land
	SaucerMoo    = { Id = id(6875748361), Volume = 0.55, Speed = 0.78, Pitch = 0.03, Gap = 1 },      -- Viking War Horn, slow: MOO
	SaucerCow    = { Id = id(1837830640), Volume = 0.8, Speed = 1.1, Gap = 0.4, Layer = "SaucerMoo" }, -- BOOM-Mid Boom 04 (APM): a cow lands
	BearNote     = { Id = id(9116394545), Volume = 0.45, Speed = 1.2, Gap = 0.05, Pool = 4 },        -- Magic Glows Soft Clusters Of Chiming Hits 1 (PSE): a line is drawn (each a little higher)
	BearStar     = { Id = id(9125640290), Volume = 0.3, Speed = 1.6, Pitch = 0.2, Gap = 0.06, Pool = 4 }, -- Magic Poofs (PSE), fast: a star comes down
	BearCome     = { Id = id(1846902441), Volume = 0.35, Speed = 1.15, Gap = 1 },                    -- Drama Sting 7, choir (APM): it steps down
	BearLand     = { Id = id(9119872797), Volume = 0.8, Speed = 0.8, Gap = 0.3, Layer = "BearRoar" }, -- Synth Whomps 8 (PSE), low: four paws at once
	BearRoar     = { Id = id(9113980319), Volume = 0.8, Speed = 0.62, Pitch = 0.05, Gap = 0.5 },     -- Giant Crab Monster Roar Growl 1 (PSE), slow: a very big bear
	BearStep     = { Id = id(9119872797), Volume = 0.55, Speed = 1.05, Pitch = 0.08, Gap = 0.2 },    -- Synth Whomps 8 (PSE): a paw
	BearPound    = { Id = id(1837830640), Volume = 0.9, Speed = 0.8, Gap = 0.4, Layer = "BearNote" }, -- BOOM-Mid Boom 04 (APM), low: both paws
	BearGone     = { Id = id(9116394545), Volume = 0.6, Speed = 0.8, Gap = 0.5 },                    -- Magic Glows Soft Clusters Of Chiming Hits 1 (PSE), low: only stars are left
	PlayPeek     = { Id = id(6875748361), Volume = 0.3, Speed = 1.45, Gap = 1, Layer = "PlayOoh" },   -- Viking War Horn, fast: ooooh, what's that?
	PlayOoh      = { Id = id(1846902441), Volume = 0.3, Speed = 1.3, Gap = 1 },                      -- Drama Sting 7, choir (APM), high: a face as big as a hill
	PlayGiggle   = { Id = id(15675055424), Volume = 0.6, Speed = 0.8, Gap = 0.05, Pool = 4 },        -- Roblox_UI_Cute_Pop, low (the show makes a run of them): a giant giggles
	PlayCar      = { Id = id(9118920576), Volume = 0.6, Speed = 0.6, Pitch = 0.04, Gap = 0.3 },      -- Servo Motor 13 (PSE), low: brrrmm
	PlayHonk     = { Id = id(6875748361), Volume = 0.45, Speed = 2.9, Gap = 0.1 },                   -- Viking War Horn, very fast: honk
	PlayStomp    = { Id = id(9119912427), Volume = 0.9, Speed = 0.62, Pitch = 0.05, Gap = 0.12, Layer = "PlayBoom" }, -- Table Impact Drop Leg On Wood Table 1 (PSE), low: a toy on the table
	PlayBoom     = { Id = id(1837830640), Volume = 0.55, Speed = 1.15, Pitch = 0.05, Gap = 0.12 },   -- BOOM-Mid Boom 04 (APM): and it is as big as a house
	PlayRawr     = { Id = id(9113980319), Volume = 0.7, Speed = 1.45, Pitch = 0.1, Gap = 0.35 },     -- Giant Crab Monster Roar Growl 1 (PSE), fast: rawr
	PlayFly      = { Id = id(9118920576), Volume = 0.5, Speed = 1.7, Gap = 0.5, Layer = "PlayWhee" }, -- Servo Motor 13 (PSE), high: nyeeeow
	PlayWhee     = { Id = id(137081214744553), Volume = 0.5, Speed = 0.75, Gap = 0.5 },              -- whoosh, slow: up they go
	PlayBlock    = { Id = id(9113225986), Volume = 0.8, Speed = 0.72, Pitch = 0.04, Gap = 0.12, Layer = "PlayBoom" }, -- Axe Impact on wood (PSE), low: a block on a block
	PlayFlick    = { Id = id(72264591133889), Volume = 0.9, Speed = 0.7, Gap = 0.2 },                -- ui-pop-sound, low: flick
	PlayCrash    = { Id = id(9119912427), Volume = 1, Speed = 0.8, Pitch = 0.1, Gap = 0.04, Pool = 4 }, -- Table Impact Drop (PSE): blocks everywhere
	PlayThump    = { Id = id(1837830640), Volume = 1, Speed = 0.6, Gap = 0.4, Layer = "BellBoom" },  -- BOOM-Mid Boom 04 (APM), low: a flat hand on the table
	PlayDoodle   = { Id = id(137081214744553), Volume = 0.25, Speed = 1.7, Gap = 0.5 },              -- whoosh, high and soft: crayons on your screen

	-- group 3a (2026-12-31): Castle Giant, Two Doors, Dragon Egg, Weather Jar, Copycat. Need a listen too
	GiantSwing   = { Id = id(137081214744553), Volume = 0.6, Speed = 0.5, Pitch = 0.05, Gap = 0.2 }, -- whoosh, very low: an arm as thick as a tree goes up
	GiantPunch   = { Id = id(9043342211), Volume = 0.8, Speed = 1.1, Pitch = 0.05, Gap = 0.2, Layer = "LogThud" }, -- SUB BOOM: into the ground
	GiantQuake   = { Id = id(9119912427), Volume = 0.4, Speed = 0.6, Pitch = 0.15, Gap = 0.05 },     -- Table Impact Drop (PSE), low: the ground rears up
	GiantFist    = { Id = id(1837830640), Volume = 0.8, Speed = 1, Pitch = 0.04, Gap = 0.1, Layer = "GiantStones" }, -- BOOM-Mid Boom 04 (APM): a fist comes out (each one deeper)
	GiantStones  = { Id = id(9113225986), Volume = 0.6, Speed = 0.7, Pitch = 0.12, Gap = 0.1 },      -- Axe Impact Thuddy Hits (PSE), low: stones fall
	GiantRise    = { Id = id(9112823563), Volume = 0.55, Speed = 1.3, Pitch = 0.06, Gap = 0.2 },     -- lava rumble, fast: stone grinds on stone
	GiantWake    = { Id = id(9112823563), Volume = 0.8, Speed = 0.8, Gap = 1, Layer = "GiantRoar" }, -- lava rumble, low: the tower wakes up
	GiantRoar    = { Id = id(9113980319), Volume = 0.7, Speed = 0.6, Pitch = 0.04, Gap = 0.5 },      -- Giant Crab Monster Roar Growl 1 (PSE), low: ROAR
	GiantClap    = { Id = id(118395612976324), Volume = 0.8, Speed = 0.7, Gap = 0.3, Layer = "GiantPunch" }, -- Cannon Blast, low: two hands as big as houses
	DoorOpen     = { Id = id(9125626478), Volume = 0.55, Speed = 0.9, Pitch = 0.1, Gap = 0.1 },     -- lever clunk: the latch, and it flies open
	DoorCarpet   = { Id = id(137081214744553), Volume = 0.6, Speed = 0.9, Pitch = 0.08, Gap = 0.1 }, -- whoosh: the carpet shoots out
	DoorBite     = { Id = id(9119912427), Volume = 0.5, Speed = 1.3, Pitch = 0.1, Gap = 0.1 },      -- Table Impact Drop (PSE), quick: got them
	DoorSlam     = { Id = id(9113225986), Volume = 0.8, Speed = 0.9, Pitch = 0.06, Gap = 0.1 },     -- Axe Impact Thuddy Hits (PSE): SLAM
	DoorSpit     = { Id = id(15675055424), Volume = 0.7, Speed = 0.5, Pitch = 0.06, Gap = 0.1, Layer = "DoorOpen" }, -- cute pop, low: bleurgh
	DoorHeap     = { Id = id(1837830640), Volume = 0.65, Speed = 1.25, Pitch = 0.06, Gap = 0.1, Layer = "GiantStones" }, -- BOOM-Mid Boom 04 (APM): furniture lands
	DoorPiano    = { Id = id(9125819208), Volume = 0.5, Speed = 0.6, Pitch = 0.05, Gap = 0.2 },     -- metal clang, low: all the strings at once
	DragonSpit   = { Id = id(103148587203698), Volume = 0.6, Speed = 1.2, Pitch = 0.08, Gap = 0.2, Layer = "DragonWhoosh" }, -- lava bubbles: the egg spits
	DragonWhoosh = { Id = id(12222065), Volume = 0.35, Speed = 1.5, Pitch = 0.08, Gap = 0.2 },      -- launching rocket, quick: sparks go up
	DragonSpark  = { Id = id(9112823563), Volume = 0.3, Speed = 1.8, Pitch = 0.12, Gap = 0.08 },    -- lava rumble, high: one lands
	DragonCrack  = { Id = id(9116785204), Volume = 0.6, Speed = 0.8, Pitch = 0.05, Gap = 0.3 },     -- ratchet, slow: the shell gives
	DragonGrow   = { Id = id(118987440163311), Volume = 0.45, Speed = 0.8, Pitch = 0.05, Gap = 0.3 }, -- glass shatter, low: too big for its place
	DragonRoar   = { Id = id(9113980319), Volume = 0.8, Speed = 1, Pitch = 0.06, Gap = 0.3 },       -- crab roar: a squeak at first, later not
	DragonIn     = { Id = id(137418155440140), Volume = 0.45, Speed = 1.5, Pitch = 0.08, Gap = 0.2 }, -- wind gust: it takes a breath
	DragonFire   = { Id = id(9112823563), Volume = 0.8, Speed = 1, Pitch = 0.05, Gap = 0.2, Layer = "DragonIn" }, -- lava rumble: fire
	WeatherTurn  = { Id = id(9116785204), Volume = 0.45, Speed = 1.3, Pitch = 0.05, Gap = 0.3 },    -- ratchet: the tray turns to another jar
	WeatherCork  = { Id = id(72264591133889), Volume = 0.5, Speed = 0.8, Pitch = 0.08, Gap = 0.2 }, -- pop: a cork jumps
	WeatherHail  = { Id = id(118987440163311), Volume = 0.4, Speed = 1.35, Pitch = 0.15, Gap = 0.06 }, -- glass shatter, quick: a lump of ice
	WeatherSnow  = { Id = id(137418155440140), Volume = 0.45, Speed = 0.75, Pitch = 0.05, Gap = 0.4 }, -- wind gust, low: a blizzard
	WeatherFreeze = { Id = id(9116394545), Volume = 0.45, Speed = 1.5, Pitch = 0.05, Gap = 0.4 },   -- magic glows, high: they freeze
	WeatherThaw  = { Id = id(118987440163311), Volume = 0.3, Speed = 0.9, Pitch = 0.1, Gap = 0.12 }, -- glass shatter: out of the ice
	WeatherBreath = { Id = id(137081214744553), Volume = 0.4, Speed = 0.55, Pitch = 0.05, Gap = 0.4 }, -- whoosh, slow: it breathes in
	WeatherWind  = { Id = id(137418155440140), Volume = 0.75, Speed = 1.2, Pitch = 0.06, Gap = 0.4 }, -- wind gust: and out
	WeatherBolt  = { Id = id(9114277757), Volume = 0.6, Speed = 0.75, Pitch = 0.1, Gap = 0.08, Layer = "WeatherBoom" }, -- Electric Zaps 12 (PSE), lower
	WeatherBoom  = { Id = id(9043342211), Volume = 0.55, Speed = 1.4, Pitch = 0.1, Gap = 0.15 },    -- SUB BOOM, quick: thunder
	CopycatFly    = { Id = id(137081214744553), Volume = 0.4, Speed = 0.85, Pitch = 0.08, Gap = 0.2, Pool = 3 },   -- whoosh: off it goes
	CopycatStroke = { Id = id(137418155440140), Volume = 0.6, Speed = 1.5, Pitch = 0.05, Gap = 0.2, Pool = 3 },    -- wind gust, quick: the brush over the lane
	CopycatSplash = { Id = id(9125640290), Volume = 0.75, Speed = 0.7, Pitch = 0.05, Gap = 0.2, Layer = "CopycatThud", Pool = 3 }, -- magic poof, low: a bucket of paint
	CopycatThud   = { Id = id(1837830640), Volume = 0.45, Speed = 1.3, Gap = 0.2, Pool = 3 },                        -- mid boom, under it
	CopycatClonk  = { Id = id(9125819208), Volume = 0.45, Speed = 1.15, Pitch = 0.05, Gap = 0.2, Pool = 3 },        -- metal clang: and the bucket after it
	CopycatWhirl  = { Id = id(81200237742121), Volume = 0.5, Speed = 1.15, Gap = 0.3, Pool = 2 },                    -- spin chime: it paints like mad
	CopycatBecome = { Id = id(9125640290), Volume = 0.6, Speed = 1.15, Gap = 0.3, Layer = "CopycatTada", Pool = 2 }, -- magic poof: the picture gets up
	CopycatTada   = { Id = id(9116394545), Volume = 0.45, Speed = 1.1, Gap = 0.3, Pool = 2 },                        -- magic glows, over it
	CopycatDab    = { Id = id(15675055424), Volume = 0.22, Speed = 1.3, Pitch = 0.12, Gap = 0.2, Pool = 2 },         -- cute pop: a dab
	-- group 3a, second half (2026-12-31): The Cursor, Pocket Black Hole, Instant Replay, Boss on a Leash. Need a listen too
	CursorClick   = { Id = id(15675059323), Volume = 0.8, Speed = 0.8, Pitch = 0.04, Gap = 0.06, Pool = 3 },        -- UI Bright Click, lower: a click as big as a house
	CursorDrag    = { Id = id(15675046931), Volume = 0.6, Speed = 0.8, Pitch = 0.05, Gap = 0.2, Pool = 2 },         -- UI Sweep: the box is pulled open
	CursorPick    = { Id = id(15675055424), Volume = 0.6, Speed = 0.8, Pitch = 0.05, Gap = 0.2, Layer = "CursorFly", Pool = 2 }, -- cute pop: picked up
	CursorFly     = { Id = id(15675028888), Volume = 0.5, Speed = 0.8, Pitch = 0.06, Gap = 0.2, Pool = 2 },         -- UI Whoosh 02, low: off to the bin
	CursorBin     = { Id = id(9113225986), Volume = 0.9, Speed = 0.7, Pitch = 0.05, Gap = 0.2, Layer = "CursorLid", Pool = 2 }, -- Axe Impact Thuddy Hits (PSE), low: the lid slams
	CursorLid     = { Id = id(9125819208), Volume = 0.7, Speed = 0.75, Pitch = 0.05, Gap = 0.2, Pool = 2 },         -- metal clang, low, over it
	CursorOut     = { Id = id(72264591133889), Volume = 0.6, Speed = 0.7, Pitch = 0.05, Gap = 0.2, Pool = 2 },      -- pop, low: out they come
	CursorError   = { Id = id(87519554692663), Volume = 0.55, Speed = 1, Pitch = 0.02, Gap = 0.05, Pool = 4 },      -- ui-simple-negative-error: a window pops up (each one higher)
	CursorHang    = { Id = id(140043289814504), Volume = 0.5, Speed = 0.8, Gap = 0.4, Pool = 2 },                   -- white-noise glitch: it hangs
	CursorTip     = { Id = id(9119912427), Volume = 0.6, Speed = 0.6, Pitch = 0.08, Gap = 0.05, Layer = "CursorThud", Pool = 4 }, -- Table Impact Drop (PSE), low: a window falls flat
	CursorThud    = { Id = id(9043342211), Volume = 0.45, Speed = 1.5, Pitch = 0.08, Gap = 0.08, Pool = 3 },        -- SUB BOOM, quick, under it
	HoleHop       = { Id = id(15675055424), Volume = 0.55, Speed = 0.7, Pitch = 0.05, Gap = 0.2, Layer = "HoleFly", Pool = 2 },  -- cute pop, low: out of the pocket
	HoleFly       = { Id = id(137081214744553), Volume = 0.4, Speed = 0.6, Pitch = 0.05, Gap = 0.2, Pool = 2 },     -- whoosh, slowed
	HoleSuck      = { Id = id(1837834264), Volume = 0.55, Speed = 2.6, Gap = 0.4, Pool = 2 },                       -- REVERSE HARD STOP-Noise Build 03 (APM), sped up: everything is pulled in, and stops dead
	HoleSlurp     = { Id = id(72264591133889), Volume = 0.45, Speed = 0.55, Pitch = 0.12, Gap = 0.05, Pool = 5 },   -- pop, low: one more noodle is gone
	HoleGulp      = { Id = id(9119872797), Volume = 0.5, Speed = 0.6, Gap = 0.3, Pool = 2 },                        -- Synth Whomps 8 (PSE), low: gulp, in the quiet
	HoleBurp      = { Id = id(9113980319), Volume = 1.6, Speed = 0.7, Pitch = 0.05, Gap = 0.4, Layer = "HoleBoom", Pool = 2 }, -- Giant Crab Growl 1 (PSE), deep: the burp
	HoleBoom      = { Id = id(1837830640), Volume = 0.8, Speed = 0.9, Gap = 0.4, Pool = 2 },                        -- BOOM-Mid Boom 04 (APM) under it
	HoleStar      = { Id = id(9116394545), Volume = 5, Speed = 1.1, Gap = 0.2, Pool = 2 },                          -- Magic Glows chiming hits (PSE): the star is on its way
	HoleStarHit   = { Id = id(138533090376585), Volume = 0.6, Speed = 1.15, Pitch = 0.05, Gap = 0.2, Layer = "HoleStar", Pool = 2 }, -- Explosion Blast Impact Boom: it lands

	ReplayRoll    = { Id = id(9118920576), Volume = 0.34, Speed = 0.85, Pitch = 0.05, Gap = 0.3, Pool = 2 },        -- Servo Motor 13 (PSE): the projector runs
	ReplayBump    = { Id = id(9043342211), Volume = 0.4, Speed = 1.8, Pitch = 0.1, Gap = 0.05, Layer = "ReplayPuff", Pool = 4 }, -- SUB BOOM, quick: one runs into itself
	ReplayPuff    = { Id = id(15675055424), Volume = 0.35, Speed = 1.2, Pitch = 0.1, Gap = 0.05, Pool = 4 },        -- cute pop over it
	ReplayRewind  = { Id = id(1837834264), Volume = 0.5, Speed = 3.4, Gap = 0.5, Layer = "ReplayWind" },            -- REVERSE HARD STOP-Noise Build 03 (APM), fast: everything is wound back
	ReplayWind    = { Id = id(9116785204), Volume = 0.5, Speed = 2, Gap = 0.5 },                                    -- Metal Ratchet Small Ratchet Clicks 13 (PSE), very fast
	ReplayClap    = { Id = id(9113225986), Volume = 0.9, Speed = 0.8, Gap = 0.3, Layer = "ReplayBoard" },           -- Axe Impact Thuddy Hits (PSE), low: CLAP, two boards
	ReplayBoard   = { Id = id(9043342211), Volume = 0.6, Speed = 1.3, Gap = 0.3 },                                  -- SUB BOOM under it
	ReplayPlay    = { Id = id(9118920576), Volume = 0.4, Speed = 0.7, Gap = 0.4 },                                  -- Servo Motor 13 (PSE), slower: the film runs
	ReplayFlash   = { Id = id(138533090376585), Volume = 0.7, Speed = 0.95, Gap = 0.3, Layer = "HoleBoom" },        -- Explosion Blast Impact Boom: the end of the reel
	PetBark       = { Id = id(9113980319), Volume = 0.9, Speed = 1.45, Pitch = 0.06, Gap = 0.3, Pool = 2 },          -- Giant Crab Growl 1 (PSE), fast: WOOF
	PetRattle     = { Id = id(9116785204), Volume = 0.6, Speed = 1.1, Pitch = 0.06, Gap = 0.4 },                     -- Metal Ratchet Small Ratchet Clicks 13 (PSE): the chain runs out
	PetClang      = { Id = id(9125819208), Volume = 1.1, Speed = 0.62, Pitch = 0.04, Gap = 0.4, Layer = "PetTwang" }, -- metal clang, low: the chain is out
	PetTwang      = { Id = id(9125819208), Volume = 0.6, Speed = 1.5, Gap = 0.4 },                                   -- metal clang, high, over it
	PetThud       = { Id = id(1837830640), Volume = 0.9, Speed = 1.05, Pitch = 0.05, Gap = 0.3 },                    -- BOOM-Mid Boom 04 (APM): on its back
	PetWhoosh     = { Id = id(137081214744553), Volume = 0.6, Speed = 0.7, Pitch = 0.06, Gap = 0.2 },                -- whoosh, low: off to the side
	PetSweep      = { Id = id(137081214744553), Volume = 1, Speed = 0.45, Pitch = 0.04, Gap = 0.4, Layer = "PetRattle" }, -- whoosh, very low: the chain comes through
	PetGrow       = { Id = id(9112823563), Volume = 0.9, Speed = 1, Gap = 0.1, Layer = "PetPump", Pool = 3 },        -- lava rumble: it grows
	PetPump       = { Id = id(9043342211), Volume = 0.9, Speed = 0.8, Gap = 0.1, Pool = 3 },                         -- SUB BOOM under it
	PetRoar       = { Id = id(9113980319), Volume = 2.4, Speed = 0.72, Gap = 1 },                                    -- Giant Crab Growl 1 (PSE), deep: the roar you know from its wave
	PetSlam       = { Id = id(1837830640), Volume = 1.4, Speed = 0.7, Gap = 0.5, Layer = "HoleBoom" },               -- BOOM-Mid Boom 04 (APM), low, and an explosion
	PetShrink     = { Id = id(12222065), Volume = 0.35, Speed = 1.7, Gap = 0.5 },                                    -- launching rocket, high: pfffff, the air goes out
	PetHome       = { Id = id(15675055424), Volume = 0.6, Speed = 0.6, Pitch = 0.06, Gap = 0.4 },                    -- cute pop, low: onto the cushion
	PetShake      = { Id = id(9116785204), Volume = 0.5, Speed = 1.7, Gap = 0.5 },                                   -- ratchet clicks, fast: collar and chain when it shakes itself
	PetNew        = { Id = id(15675043410), Volume = 0.6, Gap = 1 },                                                 -- Roblox_UI_Tonal_Stinger: a new boss on the leash

	-- combos (Controllers.TurretFx.SetOffs)
	ComboIce      = { Id = id(140692325552736), Volume = 0.6, Speed = 1.05, Pitch = 0.1, Gap = 0.07, Pool = 4 },     -- WX_Ice_Crack_02: a frosted one breaks
	ComboIceBig   = { Id = id(118987440163311), Volume = 0.6, Speed = 0.85, Pitch = 0.08, Gap = 0.12, Layer = "ComboIce", Pool = 3 }, -- glass_shatter_01, low: a row of them
	ComboFlare    = { Id = id(12222065), Volume = 0.5, Speed = 0.62, Pitch = 0.08, Gap = 0.1, Pool = 3 },            -- launching rocket, slowed: tar goes up in flames
	ComboGust     = { Id = id(12222065), Volume = 0.2, Speed = 1.35, Pitch = 0.1, Gap = 0.2 },                       -- launching rocket, quick: the fire jumps over
	ComboFood     = { Id = id(12222065), Volume = 0.4, Speed = 0.95, Pitch = 0.1, Gap = 0.12 },                      -- launching rocket: dinner is burning
	ComboBolt     = { Id = id(9114277757), Volume = 0.55, Speed = 0.95, Pitch = 0.1, Gap = 0.1 },                    -- Electric Zaps 12 (PSE): wet and struck
	ComboJump     = { Id = id(9114277757), Volume = 0.5, Speed = 1.25, Pitch = 0.1, Gap = 0.15 },                    -- Electric Zaps 12 (PSE), higher: from one to the next to the next
	ComboRim      = { Id = id(9116394545), Volume = 1.1, Speed = 1.5, Pitch = 0.06, Gap = 0.6 },                     -- Magic Glows chiming hits (PSE), higher: starlight runs out to the rim
	ComboSteam    = { Id = id(9125640290), Volume = 0.35, Speed = 1.9, Pitch = 0.12, Gap = 0.12 },                   -- Magic Poofs (PSE), fast: pssst

	-- a castle's special rooms (Controllers.CastleRoomFx.Moves): one of a kind at a time is enough
	RoomCook      = { Id = id(137081214744553), Volume = 0.26, Speed = 1.25, Pitch = 0.1, Gap = 0.25 },              -- whoosh, higher: a snack flies out of the hatch
	RoomEat       = { Id = id(15675055424), Volume = 0.32, Speed = 0.8, Pitch = 0.12, Gap = 0.2 },                   -- Roblox_UI_Cute_Pop, low: gulp
	RoomBellows   = { Id = id(137418155440140), Volume = 0.22, Speed = 2.3, Pitch = 0.1, Gap = 0.35 },               -- WX_Wind_Gust_Strong_02, fast: a puff of the bellows
	RoomWind      = { Id = id(137418155440140), Volume = 0.4, Speed = 1.15, Pitch = 0.06, Gap = 0.6 },               -- WX_Wind_Gust_Strong_02: the sails take a run
	RoomSpout     = { Id = id(137418155440140), Volume = 0.45, Speed = 1.55, Pitch = 0.06, Gap = 0.4, Layer = "TubSplash" }, -- the same, faster: the lions spit
	RoomBolt      = { Id = id(9114277757), Volume = 0.6, Speed = 0.7, Pitch = 0.06, Gap = 0.3 },                     -- Electric Zaps 12 (PSE), low: into the needle
	RoomFrost     = { Id = id(137418155440140), Volume = 0.34, Speed = 1.9, Pitch = 0.06, Gap = 0.4, Layer = "ComboIce" }, -- a gust, quick, and ice: the doors fly open
	RoomTar       = { Id = id(9125640290), Volume = 0.55, Speed = 0.42, Pitch = 0.06, Gap = 0.4 },                   -- Magic Poofs (PSE), very low: blubb
	RoomStars     = { Id = id(9116785204), Volume = 0.2, Speed = 1.5, Pitch = 0.08, Gap = 1 },                       -- ratchet clicks: the dome turns

	-- old names kept for callers from Phase 17
	TurretShot   = { Id = id(120147902163457), Volume = 0.3, Pitch = 0.06, Gap = 0.07 },     -- Retro Pew
	Laser        = { Id = id(1624609598), Volume = 0.3, Pitch = 0.06, Gap = 0.07 },          -- Laser Shot
	Cannon       = { Id = id(118395612976324), Volume = 0.45, Pitch = 0.06, Gap = 0.12 },    -- Cannon Blast
	Zap          = { Id = id(9114277757), Volume = 0.4, Pitch = 0.06, Gap = 0.1 },           -- Electric Zaps 12 (PSE)

	-------------------------------------------------------------- run events
	WaveHorn     = { Id = id(6875748361), Volume = 0.5 },                                    -- Viking War Horn
	BossWaveHorn = { Id = id(6875748361), Volume = 0.65, Speed = 0.72 },                     -- Viking War Horn, deeper (boss waves)
	BossRoar     = { Id = id(9113980319), Volume = 0.7, Gap = 1 },                           -- Creature Mix Giant Crab Monster Roar Growl 1 (PSE)
	GameOver     = { Id = id(129285831966291), Volume = 0.6 },                               -- Arcade retro game over
	Cleared      = { Id = id(1836473422), Volume = 0.8 },                                    -- Victory Fanfare Sting (APM)
	AugmentOffer = { Id = id(9116394545), Volume = 0.65 },                                   -- Magic Glows Soft Clusters Of Chiming Hits 1 (PSE)
	AugmentPick  = { Id = id(3406813517), Volume = 0.6, Speed = 1.15 },                      -- Power_Up
	Revive       = { Id = id(9116394545), Volume = 0.8, Speed = 0.85 },                      -- Magic Glows (PSE), lower
	Gust         = { Id = id(137418155440140), Volume = 0.6 },                               -- WX_Wind_Gust_Strong_02
	RiftOpen     = { Id = id(9125869504), Volume = 0.8, Speed = 0.6, Gap = 1, Layer = "Gust" }, -- Rock Cracks Debris (PSE), low, and a wind: a side of the map opens (SideMarkerController)
	BossStinger  = { Id = id(9125484526), Volume = 0.75, Gap = 1, Layer = "BossStingerHit" },  -- Deep Hits Big Reverberant Booms Rumbling Tail 1 (PSE)
	BossStingerHit = { Id = id(1837830640), Volume = 0.55, Gap = 1 },                         -- BOOM-Mid Boom 04 (APM)
	-------------------------------------------------------------- rare-pull cutscenes (Controllers.PullCutscene)
	-- Bus = "Moment": played on their own bus, so they keep playing while the game's own music and sounds are
	-- muffled, tape-stopped or cut (AudioController.Moment). Free Roblox-licensed libraries (PSE / APM).
	Jam          = { Id = id(9125626478), Volume = 0.9, Bus = "Moment", Gap = 0.3 },   -- Lever Mechanism Crank Clicks Big Metal Clunk 4 (PSE)
	LiftWhoosh   = { Id = id(15675028888), Volume = 0.5, Speed = 0.9, Bus = "Moment", Gap = 0.3 }, -- Roblox_UI_Whoosh_02 (Roblox)
	CsHeartbeat  = { Id = id(114700932959965), Volume = 0.9, Bus = "Moment", Gap = 0.1 }, -- Heartbeat Single
	CsRiser      = { Id = id(1837834264), Volume = 0.5, Length = 4, Bus = "Moment", Gap = 0.3 }, -- REVERSE HARD STOP-Noise Build 03 (APM)
	BigBoom      = { Id = id(9043342211), Volume = 1.1, Bus = "Moment", Gap = 0.2 },    -- SUB BOOM 01 (APM)
	BigBoomMid   = { Id = id(1837830640), Volume = 0.8, Bus = "Moment", Gap = 0.2 },   -- BOOM-Mid Boom 04 (APM)
	ChoirSwell   = { Id = id(1846902441), Volume = 0.75, Bus = "Moment", Gap = 0.5 },  -- Drama Sting 7, choir (APM)
	GlassCrack   = { Id = id(9114858583), Volume = 1, Bus = "Moment", Gap = 0.3 },     -- Ice Crackle Large Block Cracks 1 (PSE)
	GlassShatter = { Id = id(118987440163311), Volume = 0.9, Bus = "Moment", Gap = 0.3 }, -- glass_shatter_01
	SubDrone     = { Id = id(9119806932), Volume = 0.8, Bus = "Moment", Gap = 0.5 },   -- Synth Drone Deep Pulsing Sub Rumble Fast 1 (PSE)
	Ringing      = { Id = id(9125604415), Volume = 0.35, Bus = "Moment", Gap = 0.5 },  -- Heavenly Presence High Frequency Feedback Stings 10 (PSE)
	Stamp        = { Id = id(9114026047), Volume = 0.9, Bus = "Moment", Gap = 0.1 },   -- Date Stamp Big Office Impact Good Squeak 2 (PSE)
	LetterThud   = { Id = id(9119912427), Volume = 0.3, Speed = 1.45, Pitch = 0.08, Bus = "Moment", Gap = 0.05 }, -- Table Impact Drop (PSE), higher
	StarWhoosh   = { Id = id(137081214744553), Volume = 0.55, Speed = 1.25, Bus = "Moment", Gap = 0.2 }, -- whoosh (roll)
	CsTick       = { Id = id(137727855471828), Volume = 1.2, Speed = 1.3, Bus = "Moment", Gap = 0.03 }, -- "Tick", higher: the odds counter
	PhotoShutter = { Id = id(15675032796), Volume = 0.5, Speed = 0.8, Gap = 0.2 },            -- Roblox_UI_Small_Click, lower (photo mode)
}

-- Coin clinks to try for Sfx.GoldPickup (admin TOOLS "Gold sound" swaps them in while you play; put the pick above).
-- Found 2026-12-18 with the Creator Store search and Roblox's own sound tags ("Chink_clink", "Coin_(dropping)");
-- PSE = Pro Sound Effects, the licensed library the game already uses. After each: how long it is audible (seconds).
-- Each one's Volume gives the same loudness (RMS about 0.28 for a usual pile), so they compare fairly by ear.
Audio.GoldPickupCandidates = {
	{ Name = "Coins in a hand", Id = id(9113849492), Volume = 5 },              -- Coins Or Keys Jingle 6 (PSE), 0.17 (1.2 long, the rest silent)
	{ Name = "Dimes into a box", Id = id(9125726243), Volume = 3.1 },           -- Pay Phone Coin Release Dropping Dimes Into Box 2 (PSE), 0.8
	{ Name = "Coins thrown down", Id = id(9113849583), Volume = 0.95 },         -- Coin Throws 2 (PSE): quarters and pennies on concrete, 1.9
	{ Name = "Big coin on wood", Id = id(9125445376), Volume = 1.35 },          -- Coins Drop 3 Inch Medallions Metal Hits To Wood 3 (PSE), 0.9
	{ Name = "Bag of coins", Id = id(9121189379), Volume = 3 },                 -- BagOfCoins (DataSigh), 0.33: the default
	{ Name = "Hand through a coin pile", Id = id(18561790025), Volume = 1.3 },  -- Coins Movement Rummage Through Pile, 0.6
	{ Name = "Light clinks", Id = id(73232555352581), Volume = 1.95, Variants = { id(121031346689398), id(132532427978912) } }, -- VC coin clink 1-3 (Vanta Systems, maker of the spin chimes), 0.06
}

-- Reveal sound per rarity tier (Rarities ids).
Audio.Tiers = {
	Common = "Tier_Common", Uncommon = "Tier_Uncommon", Rare = "Tier_Rare", Epic = "Tier_Epic",
	Legendary = "Tier_Legendary", Mythic = "Tier_Mythic", Divine = "Tier_Divine", Celestial = "Tier_Celestial",
	Cosmic = "Tier_Cosmic", Infinite = "Tier_Infinite",
}
-- An item landing in the roll slot (a "pop" reveal, Auto Roll included) makes NO sound (Sound = false; user request
-- 2026-12-16: "the sound needs to be removed when u roll a regular item. the ticking should still be there, but the ding
-- needs to be removed. keep it for the luck rolls though"). The ticker's clicks, the Luck badges (ChainStep, LuckLand
-- KACHING, LuckBells, LuckJackpot) and the rare-pull cutscenes keep their sounds. Silent with it: the ReelStop ding,
-- the tier sound, a skipped or waiting result, the Double Roll twin card and the bag-full poof.
-- Sound = true brings back the ding plus the tier sound at TierVolume (or ByTier[tier]) x its own volume
-- (measured in the sfx mix: ticks RMS ~0.105, a Common landing ~0.36, the KACHING alone ~0.68).
Audio.Landing = { Sound = false, TierVolume = 1.8, ByTier = { Uncommon = 2.3, Rare = 2.3 } }
-- Music duck for big reveals: { amount (0..1 of the music removed), seconds held }.
Audio.TierDuck = {
	Legendary = { 0.35, 1.5 }, Mythic = { 0.5, 2.5 }, Divine = { 0.7, 4 }, Celestial = { 0.75, 4 },
	Cosmic = { 0.8, 4.5 }, Infinite = { 0.85, 5 },
}
-- Extra duck by how rare the pull was for the player's Luck (GameConfig.Reveal glow / cutscene levels).
Audio.RevealDuck = { Glow = { 0.3, 1.5 }, Cutscene = { 0.7, 3.5 } }

-- Shot sound per projectile (TurretFx); Mine is the mine explosion event.
Audio.Shots = {
	Bullet = "Shot_Bullet", Arrow = "Shot_Arrow", Cannonball = "Shot_Cannon", Laser = "Shot_Laser",
	Rocket = "Shot_Rocket", Lightning = "Shot_Lightning", Beam = "Shot_Beam", Frost = "Shot_Frost",
	Mine = "Explosion",
}

-- Looped ambience while RunState.Weather is set (2D, quiet).
Audio.Ambience = {
	Wind      = { Id = id(97357579003831), Volume = 0.35 },  -- Wind Sounds: Strong Wind Through Swedish Forest (DistroKid)
	Blizzard  = { Id = id(71284123166666), Volume = 0.4 },   -- Blizzard Outdoor SFX (loopable)
	Swamp     = { Id = id(9112810704), Volume = 0.45 },      -- Jungle Night 2 (PSE, loop)
	Lava      = { Id = id(9112823563), Volume = 0.3 },       -- Lava Rumble 2 (PSE, loop)
	LowHealthAlarm = { Id = id(125544832652645), Volume = 0.55 }, -- heartbeat sfx (looped while your health is below LowHealthAlarmAt)
}

Audio.Weather = {
	Sandstorm = "Wind",
	Blizzard  = "Blizzard",
	PoisonFog = "Swamp",
}

-- One-shot sounds for Announce "Weather" events (payload.Name).
Audio.WeatherEvents = {
	Wind     = "Gust",
	Eruption = "Explosion",
	Meteors  = "Explosion",
	Tide     = "WaveHorn",
}

Audio.Music = {
	Lobby         = { Id = id(1839930857), Volume = 0.22 },      -- Sparkle Breeze (b) (APM, 4:12): carefree synth pop with sleigh bells (user 2026-12-15: "lobby music needs to be changed"; was PEACE OF MIND, slow ambient)
	Grasslands    = { Id = id(1839153973), Volume = 0.3 },       -- Fun Mission (APM, 2:29) (was Feel Good Factors, 1:03 loop)
	Desert        = { Id = id(103198544664262), Volume = 0.3 },  -- Arabian Sands Reverie (DistroKid, 4:27)
	Snow          = { Id = id(102784728384361), Volume = 0.3 },  -- Frozen Winter Mountains (DistroKid, 3:33)
	Swamp         = { Id = id(126368889260339), Volume = 0.3 },  -- Bayou Benediction (DistroKid, 5:40)
	Volcano       = { Id = id(73559352792955), Volume = 0.3 },   -- The Throne of Fire (Cathedral Inferno Mix) (DistroKid, 3:48)
	OceanIslands  = { Id = id(132913849361340), Volume = 0.3 },  -- Soft Island Path (DistroKid, 1:59)
	HauntedForest = { Id = id(77520500686656), Volume = 0.3 },   -- Spooky Haunted Tales (DistroKid, 6:41)
	SkyRealm      = { Id = id(127764695423302), Volume = 0.3 },  -- Kingdom of the sky (DistroKid, 3:49)
	Boss          = { Id = id(139997523791273), Volume = 0.35 }, -- Boss Battle Burnout (DistroKid, 2:52)
}

-------------------------------------------------------------- Luxury pass 6: small details
-- All ids below verified free/public with MarketplaceService:GetProductInfo (2026-12-13).

-- Footsteps by surface (Controllers.FootstepController). Each surface is a list of variants (one plays at
-- random with Pitch spread). Registered below as Sfx "Step_<Surface>" so AudioController plays them.
Audio.Footsteps = {
	Enabled = true,
	Volume = 0.32,          -- base volume of the local player's steps (2D)
	Pitch = 0.08,           -- random pitch spread
	StepStuds = 5.2,        -- studs travelled per step at walk speed
	SprintStride = 1.25,    -- stride multiplier when running faster than SprintAbove (fewer, heavier steps)
	SprintAbove = 20,       -- horizontal speed (studs/s) that counts as sprinting
	SprintVolume = 1.2,     -- volume multiplier while sprinting
	MinSpeed = 3,           -- slower than this = no steps
	MinInterval = 0.2,      -- never faster than this (seconds between steps)
	Others = true,          -- also play nearby players' steps (3D)
	OthersRadius = 45,      -- studs from the camera
	OthersVolume = 0.7,     -- multiplier for other players' 3D steps
	MuteDefaultRunning = true, -- set the default Roblox "Running" sound to volume 0 (avoids doubled steps)
	Default = "Stone",      -- surface for materials not listed in Materials
	Surfaces = {
		Grass    = { Volume = 0.9, Ids = { id(129956418693357), id(78534941650081), id(110522236020035), id(135037154891351), id(85194033965547) } }, -- footstep grass 1-4 (Robloxmastermanyay), Venture Footstep Grass
		Sand     = { Volume = 0.9, Ids = { id(98912102275037), id(133165325559671) } },  -- Sand Footstep, Venture Footstep Sand
		Snow     = { Volume = 0.85, Ids = { id(96692894596329), id(128551000876862), id(104023118530628), id(123155171379155), id(81113579770044) } }, -- Snow Footstep - 1/2/3/5 (prodaikawa), Venture Footstep Snow
		Stone    = { Volume = 0.8, Ids = { id(133325104274958), id(93803555891980), id(85682518019906), id(80346333847986) } }, -- Stone Footstep 1-4 (SFX) (YuvoNet)
		Gravel   = { Volume = 0.8, Ids = { id(97191716418261), id(85682518019906) } },  -- Venture Footstep Gravel, Stone Footstep 3
		Concrete = { Volume = 0.8, Ids = { id(87061775498714), id(107199811484184), id(73271661447977) } }, -- Concrete Footstep, Venture Footstep Concrete / Tile
		Wood     = { Volume = 0.85, Ids = { id(116028889166618), id(75982487060381), id(92705710431057), id(76286399907074), id(111727675061014) } }, -- footstep wood 1-4 (Robloxmastermanyay), Venture Footstep Wood
		Ice      = { Volume = 0.8, Ids = { id(107494638156040), id(109539706772312) } }, -- Ice Footstep, Venture Footstep Ice
		Mud      = { Volume = 0.8, Ids = { id(17763013466), id(129537457463566), id(133930842570037) } }, -- Footstep in Mud, Footsteps On Mud, Venture Footstep Mud
		Metal    = { Volume = 0.7, Ids = { id(89370658606132) } },                       -- Venture Footstep Metal
		Water    = { Volume = 0.8, Ids = { id(127348026432663) } },                      -- Venture Footstep Water
	},
	-- Enum.Material name -> surface (terrain and part materials; Humanoid.FloorMaterial)
	Materials = {
		Grass = "Grass", LeafyGrass = "Grass", Fabric = "Grass", Carpet = "Grass",
		Sand = "Sand", Salt = "Sand",
		Snow = "Snow",
		Ice = "Ice", Glacier = "Ice", Glass = "Ice",
		Wood = "Wood", WoodPlanks = "Wood",
		Mud = "Mud", Ground = "Mud",
		Rock = "Stone", Slate = "Stone", Basalt = "Stone", Granite = "Stone", CrackedLava = "Stone",
		Limestone = "Stone", Sandstone = "Stone",
		Pebble = "Gravel",
		Concrete = "Concrete", Marble = "Concrete", Cobblestone = "Concrete", Brick = "Concrete",
		Asphalt = "Concrete", Pavement = "Concrete", SmoothPlastic = "Concrete", Plastic = "Concrete", Neon = "Concrete",
		Metal = "Metal", DiamondPlate = "Metal", CorrodedMetal = "Metal", Foil = "Metal",
		Water = "Water",
	},
}

-- Quiet looping bed per world (+ lobby), layered under the weather ambience, plus random one-shots.
--   Bed / Layer = { Id, Volume, Speed? }   Night = optional bed while RunState.IsNight
--   OneShots = { { Id, Volume, Pitch? }, ... }  OneShotEvery = { min, max } seconds between one-shots
Audio.WorldAmbience = {
	Lobby = {
		Bed = { Id = id(9120557412), Volume = 0.22 },                 -- Water Fountain 1 (PSE; splashing + birds)
		Layer = { Id = id(9116971178), Volume = 0.1 },                -- Morning Forest Birds 3 (PSE)
		OneShots = { { Id = id(107341232723506), Volume = 0.18 }, { Id = id(105187159766272), Volume = 0.16 } }, -- Carolina wren song, Bird call 1
		OneShotEvery = { 12, 26 },
	},
	Grasslands = {
		Bed = { Id = id(9116971178), Volume = 0.16 },                 -- Morning Forest Birds 3 (PSE; chirps + light breeze)
		Night = { Id = id(9112809528), Volume = 0.14 },               -- Jungle Frogs 4 (PSE; night chirps)
		OneShots = { { Id = id(107341232723506), Volume = 0.16 }, { Id = id(105187159766272), Volume = 0.14 } },
		OneShotEvery = { 14, 30 },
	},
	Desert = {
		Bed = { Id = id(9114057104), Volume = 0.2 },                  -- Desert Wind Whistley Light Gusts 1 (PSE)
		OneShots = { { Id = id(137418155440140), Volume = 0.12, Pitch = 0.1 } }, -- WX_Wind_Gust_Strong_02 (quiet)
		OneShotEvery = { 18, 36 },
	},
	Snow = {
		Bed = { Id = id(5799870105), Volume = 0.2 },                  -- Ambient wind (Mukar)
		Layer = { Id = id(9114057128), Volume = 0.08, Speed = 0.85 }, -- Desert Wind Whistley Light Gusts 2 (PSE), lower and colder
		OneShots = { { Id = id(140692325552736), Volume = 0.1, Pitch = 0.15 } }, -- WX_Ice_Crack_02 (distant ice creak)
		OneShotEvery = { 20, 40 },
	},
	Swamp = {
		Bed = { Id = id(9112809528), Volume = 0.2 },                  -- Jungle Frogs 4 (PSE; frogs, insects, wind in foliage)
		OneShots = { { Id = id(73626983091367), Volume = 0.18 }, { Id = id(105446346126478), Volume = 0.18 }, { Id = id(9117181540), Volume = 0.12 } }, -- Frog Croak 1/2 (Zelgraz), Owl Hooting (PSE)
		OneShotEvery = { 10, 22 },
	},
	Volcano = {
		Bed = { Id = id(9112795571), Volume = 0.22 },                 -- Hollow Rumble 2 (PSE; deep steady drone)
		OneShots = { { Id = id(103148587203698), Volume = 0.18, Pitch = 0.1 }, { Id = id(109420497143027), Volume = 0.18, Pitch = 0.1 } }, -- Lava_Bubbles_Clip_2/3 (AirBubble Studio)
		OneShotEvery = { 9, 20 },
	},
	OceanIslands = {
		Bed = { Id = id(9112751378), Volume = 0.2 },                  -- British Surf Birds 1 (PSE; waves on rocks + seagulls)
		OneShots = { { Id = id(9118858259), Volume = 0.14 }, { Id = id(9120614596), Volume = 0.16 }, { Id = id(9120617557), Volume = 0.14 } }, -- Seagull Squawks 3, Wave Single Medium Roll In 2, Waves Med To Large 6 (PSE)
		OneShotEvery = { 10, 22 },
	},
	HauntedForest = {
		Bed = { Id = id(9114625552), Volume = 0.16 },                 -- Gods Wind Spooky Eerie 3 (PSE)
		OneShots = { { Id = id(9118066673), Volume = 0.16 }, { Id = id(5829815715), Volume = 0.14 }, { Id = id(89659350030351), Volume = 0.14 }, { Id = id(9117181540), Volume = 0.14 } }, -- Raven 8 (PSE), crow caw, Crow Craw sound, Owl Hooting (PSE)
		OneShotEvery = { 9, 20 },
	},
	SkyRealm = {
		Bed = { Id = id(9112832297), Volume = 0.18 },                 -- Mountain Birds 2 (PSE; distant birds, heavy air)
		Layer = { Id = id(9114057104), Volume = 0.1, Speed = 1.1 },   -- Desert Wind Whistley Light Gusts 1 (PSE), high wind
		OneShots = { { Id = id(137418155440140), Volume = 0.1, Pitch = 0.12 } }, -- WX_Wind_Gust_Strong_02 (quiet)
		OneShotEvery = { 16, 32 },
	},
}
Audio.AmbienceWeatherDuck = 0.45 -- world beds play at this level while a weather loop (sandstorm, blizzard, fog) runs
Audio.AmbienceFade = 2.5         -- seconds to fade beds in / out

-- Music intensity (AudioController): intermission is calmer (quieter + high frequencies cut by an
-- AudioEqualizer on the music bus), busy waves louder, boss waves loudest with a slight pitch lift and a
-- drum-hit stinger at the boss spawn.
Audio.MusicIntensity = {
	TweenSeconds = 2,
	Intermission = { Volume = 0.72, HighGain = -14, MidGain = -3 },  -- dB on the music EQ
	Lobby        = { Volume = 0.9, HighGain = -4, MidGain = 0 },
	Wave         = { Volume = 1, HighGain = 0, MidGain = 0 },
	Busy         = { Volume = 1.12, HighGain = 1, MidGain = 0, Pitch = 1.01 }, -- EnemiesAlive >= BusyEnemies
	Boss         = { Volume = 1.18, HighGain = 2, MidGain = 1, Pitch = 1.03 },
	BusyEnemies = 18,
	-- Optional drum loop layered on busy and boss waves. Off by default: it's a full track and its tempo
	-- won't match every world's music. Turn on to try it.
	Percussion = { Enabled = false, Id = id(110184030258486), Volume = 0.18 }, -- Battlefront Echoes (Action Movie Drum Sounds) (DistroKid)
}

Audio.CrossfadeSeconds = 1.5
Audio.MaxSfxDistance = 220   -- 3D sounds farther than this from the camera are skipped
Audio.Max3D = 12             -- at most this many 3D one-shots at the same time
Audio.Pool3D = 4             -- AudioPlayers per 3D sound name
Audio.Pool2D = 3             -- AudioPlayers per 2D sound name
-- Countdown ticks (AudioController.CountdownTick): the last seconds before a wave (AUTO WAVE) or a party start tick,
-- each a little higher than the one before.
Audio.Countdown = { WaveLast = 3, PartyLast = 5, AugmentLast = 5, ReviveLast = 5, PitchStep = 0.07 }
Audio.LowHealthAlarmAt = 0.25 -- your health fraction that starts the heartbeat loop during a run
-- Volume settings (0..1). The fader level is Volume / Default, so the defaults sound like the mix above.
Audio.DefaultVolume = { Music = 0.5, Sfx = 0.7 }

-- Register footstep surfaces and world one-shots as Sfx entries (Step_<Surface>, Amb_<World>_<n>).
do
	local F = Audio.Footsteps
	for name, s in pairs(F.Surfaces) do
		local variants = {}
		for i = 2, #s.Ids do
			variants[#variants + 1] = s.Ids[i]
		end
		Audio.Sfx["Step_" .. name] = { Id = s.Ids[1], Variants = variants, Volume = F.Volume * (s.Volume or 1), Pitch = F.Pitch, Gap = 0.06 }
	end
	for world, w in pairs(Audio.WorldAmbience) do
		for i, o in ipairs(w.OneShots or {}) do
			Audio.Sfx["Amb_" .. world .. "_" .. i] = { Id = o.Id, Volume = o.Volume or 0.15, Pitch = o.Pitch or 0.06, Gap = 2 }
		end
	end
end

return Audio
