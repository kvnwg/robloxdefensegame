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
--   Shots[projectile]    = Sfx name for a turret / weapon shot (TurretFx projectile)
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
	RareChime    = { Id = id(9116394545), Volume = 0.7 },                                    -- Magic Glows Soft Clusters Of Chiming Hits 1 (PSE)
	EpicStinger  = { Id = id(1842059783), Volume = 0.8 },                                    -- Heroic Arrival (sting a) (APM)
	PowerUp      = { Id = id(3406813517), Volume = 0.6 },                                    -- Power_Up (Auto Roll reveal)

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
	Sell         = { Id = id(90531793028786), Volume = 0.5, Gap = 0.25 },                    -- Cash Register (Kaching)
	SpinTick     = { Id = id(76648782400374), Volume = 0.4, Gap = 0.03 },                    -- W18_Wheel_Tick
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
	Swing        = { Id = id(123796710194563), Volume = 0.45, Pitch = 0.07, Gap = 0.08 },    -- Whoosh Swinging Sound
	EnemyHit     = { Id = id(9113225986), Volume = 0.3, Pitch = 0.1, Gap = 0.09 },           -- Axe Impact Giant Thuddy Hits On Wood Floor 5 (PSE)
	EnemyDeath   = { Id = id(9125640290), Volume = 0.35, Pitch = 0.08, Gap = 0.1 },          -- Magic Poofs Short Breathy Bursts (PSE)
	CoreHit      = { Id = id(130233922989465), Volume = 0.5, Pitch = 0.05, Gap = 0.4 },      -- StackyAssets RN - Crystal Hit1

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
}

-- Reveal sound per rarity tier (Rarities ids).
Audio.Tiers = {
	Common = "Tier_Common", Uncommon = "Tier_Uncommon", Rare = "Tier_Rare", Epic = "Tier_Epic",
	Legendary = "Tier_Legendary", Mythic = "Tier_Mythic", Divine = "Tier_Divine", Celestial = "Tier_Celestial",
	Cosmic = "Tier_Cosmic", Infinite = "Tier_Infinite",
}
-- Music duck for big reveals: { amount (0..1 of the music removed), seconds held }.
Audio.TierDuck = {
	Legendary = { 0.35, 1.5 }, Mythic = { 0.5, 2.5 }, Divine = { 0.7, 4 }, Celestial = { 0.75, 4 },
	Cosmic = { 0.8, 4.5 }, Infinite = { 0.85, 5 },
}
-- Extra duck by how rare the pull was for the player's Luck (GameConfig.Reveal glow / cutscene levels).
Audio.RevealDuck = { Glow = { 0.3, 1.5 }, Cutscene = { 0.7, 3.5 } }

-- Shot sound per projectile (TurretFx); Mine / Slash are weapon or mine events.
Audio.Shots = {
	Bullet = "Shot_Bullet", Arrow = "Shot_Arrow", Cannonball = "Shot_Cannon", Laser = "Shot_Laser",
	Rocket = "Shot_Rocket", Lightning = "Shot_Lightning", Beam = "Shot_Beam", Frost = "Shot_Frost",
	Mine = "Explosion", Slash = "Swing",
}

-- Looped ambience while RunState.Weather is set (2D, quiet).
Audio.Ambience = {
	Wind      = { Id = id(97357579003831), Volume = 0.35 },  -- Wind Sounds: Strong Wind Through Swedish Forest (DistroKid)
	Blizzard  = { Id = id(71284123166666), Volume = 0.4 },   -- Blizzard Outdoor SFX (loopable)
	Swamp     = { Id = id(9112810704), Volume = 0.45 },      -- Jungle Night 2 (PSE, loop)
	Lava      = { Id = id(9112823563), Volume = 0.3 },       -- Lava Rumble 2 (PSE, loop)
	CoreAlarm = { Id = id(125544832652645), Volume = 0.55 }, -- heartbeat sfx (looped while the Core is below CoreAlarmAt)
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
	Lobby         = { Id = id(139164113687966), Volume = 0.3 },  -- PEACE OF MIND (DistroKid, 3:34)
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

Audio.CrossfadeSeconds = 1.5
Audio.MaxSfxDistance = 220   -- 3D sounds farther than this from the camera are skipped
Audio.Max3D = 12             -- at most this many 3D one-shots at the same time
Audio.Pool3D = 4             -- AudioPlayers per 3D sound name
Audio.Pool2D = 3             -- AudioPlayers per 2D sound name
Audio.CoreAlarmAt = 0.25     -- Core health fraction that starts the heartbeat loop during a wave
-- Volume settings (0..1). The fader level is Volume / Default, so the defaults sound like the mix above.
Audio.DefaultVolume = { Music = 0.5, Sfx = 0.7 }

return Audio
