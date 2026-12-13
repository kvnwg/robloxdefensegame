-- Audio: every sound effect and music track (free Creator Store audio; ProSoundEffects / APM / DistroKid
-- tracks are Roblox-licensed and free to use). Swap an Id here to change a sound; no code changes needed.
-- Played on the client by Controllers.AudioController (Audio API: AudioPlayer -> Wire -> AudioDeviceOutput
-- for 2D, AudioEmitter for 3D).
--   Sfx[name]   = { Id, Volume, Speed (optional PlaybackSpeed), Gap (optional min seconds between plays) }
--   Music[name] = { Id, Volume }  (Lobby, Boss, and one per world Id from Worlds.List)
--   Weather[RunState.Weather] = Sfx/Ambience key looped while that weather is active

local Audio = {}

Audio.Sfx = {
	-- UI / rolling
	UIClick      = { Id = "rbxassetid://15675059323", Volume = 0.5, Gap = 0.05 },   -- Roblox_UI_Bright_Click (Roblox)
	RollWhoosh   = { Id = "rbxassetid://137081214744553", Volume = 0.45, Gap = 0.08 }, -- whoosh
	RevealPop    = { Id = "rbxassetid://72264591133889", Volume = 0.6 },              -- ui-pop-sound
	RareChime    = { Id = "rbxassetid://9116394545", Volume = 0.7 },                 -- Magic Glows Soft Clusters Of Chiming Hits 1 (ProSoundEffects)
	EpicStinger  = { Id = "rbxassetid://1842059783", Volume = 0.8 },                 -- Heroic Arrival (sting a) (APM)
	Coin         = { Id = "rbxassetid://135483737426662", Volume = 0.35, Gap = 0.12 }, -- Coin Collect
	Sell         = { Id = "rbxassetid://9113849492", Volume = 0.6 },                 -- Coins Or Keys Jingle 6 (ProSoundEffects)
	Error        = { Id = "rbxassetid://87519554692663", Volume = 0.5, Gap = 0.3 },  -- ui-simple-negative-error
	PowerUp      = { Id = "rbxassetid://3406813517", Volume = 0.6 },                 -- Power_Up
	SpinTick     = { Id = "rbxassetid://76648782400374", Volume = 0.4, Gap = 0.03 }, -- W18_Wheel_Tick
	SpinWin      = { Id = "rbxassetid://1840076509", Volume = 0.7 },                 -- Through the Roof (sting) (APM)

	-- Building
	Place        = { Id = "rbxassetid://9119912427", Volume = 0.7 },                 -- Table Impact Drop Leg On Wood Table 1 (ProSoundEffects)
	Pickup       = { Id = "rbxassetid://4612375802", Volume = 0.55 },                -- pickup_collect
	Break        = { Id = "rbxassetid://9125869504", Volume = 0.6, Gap = 0.2 },  -- Rock Cracks Rock Hitting Rock Impact Debris (ProSoundEffects)

	-- Combat (3D)
	TurretShot   = { Id = "rbxassetid://120147902163457", Volume = 0.3, Gap = 0.07 }, -- Retro Pew
	Laser        = { Id = "rbxassetid://1624609598", Volume = 0.3, Gap = 0.07 },     -- Laser Shot
	Cannon       = { Id = "rbxassetid://118395612976324", Volume = 0.45, Gap = 0.12 }, -- Cannon Blast
	Zap          = { Id = "rbxassetid://9114277757", Volume = 0.4, Gap = 0.1 },      -- Electric Zaps 12 (ProSoundEffects)
	Explosion    = { Id = "rbxassetid://138533090376585", Volume = 0.55, Gap = 0.12 }, -- Explosion Blast Impact Boom
	Swing        = { Id = "rbxassetid://123796710194563", Volume = 0.45, Gap = 0.08 }, -- Whoosh Swinging Sound
	EnemyHit     = { Id = "rbxassetid://9113225986", Volume = 0.4, Gap = 0.08 },     -- Axe Impact Giant Thuddy Hits On Wood Floor 5 (ProSoundEffects)
	EnemyDeath   = { Id = "rbxassetid://9125640290", Volume = 0.35, Gap = 0.1 },     -- Magic Poofs Short Breathy Bursts (ProSoundEffects)
	CoreHit      = { Id = "rbxassetid://130233922989465", Volume = 0.5, Gap = 0.4 },  -- StackyAssets RN - Crystal Hit1

	-- Run events
	WaveHorn     = { Id = "rbxassetid://6875748361", Volume = 0.5 },                 -- Viking War Horn
	BossRoar     = { Id = "rbxassetid://9113980319", Volume = 0.7 },                 -- Creature Mix Giant Crab Monster Roar Growl 1 (ProSoundEffects)
	GameOver     = { Id = "rbxassetid://129285831966291", Volume = 0.6 },            -- Arcade retro game over
	Cleared      = { Id = "rbxassetid://1836473422", Volume = 0.8 },                 -- Victory Fanfare Sting (APM)
	AugmentPick  = { Id = "rbxassetid://3406813517", Volume = 0.6, Speed = 1.15 },   -- Power_Up
	Gust         = { Id = "rbxassetid://137418155440140", Volume = 0.6 },            -- WX_Wind_Gust_Strong_02
}

-- Looped ambience while RunState.Weather is set (2D, quiet).
Audio.Ambience = {
	Wind      = { Id = "rbxassetid://97357579003831", Volume = 0.35 },  -- Wind Sounds: Strong Wind Through Swedish Forest (DistroKid)
	Blizzard  = { Id = "rbxassetid://71284123166666", Volume = 0.4 },   -- Blizzard Outdoor SFX (loopable)
	Swamp     = { Id = "rbxassetid://9112810704", Volume = 0.45 },      -- Jungle Night 2 (ProSoundEffects, loop)
	Lava      = { Id = "rbxassetid://9112823563", Volume = 0.3 },       -- Lava Rumble 2 (ProSoundEffects, loop)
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
	Lobby         = { Id = "rbxassetid://139164113687966", Volume = 0.3 },  -- PEACE OF MIND (DistroKid)
	Grasslands    = { Id = "rbxassetid://1845693101", Volume = 0.3 },       -- Feel Good Factors (APM)
	Desert        = { Id = "rbxassetid://103198544664262", Volume = 0.3 },  -- Arabian Sands Reverie (DistroKid)
	Snow          = { Id = "rbxassetid://102784728384361", Volume = 0.3 },  -- Frozen Winter Mountains (DistroKid)
	Swamp         = { Id = "rbxassetid://126368889260339", Volume = 0.3 },  -- Bayou Benediction (DistroKid)
	Volcano       = { Id = "rbxassetid://73559352792955", Volume = 0.3 },   -- The Throne of Fire (Cathedral Inferno Mix) (DistroKid)
	OceanIslands  = { Id = "rbxassetid://132913849361340", Volume = 0.3 },  -- Soft Island Path (DistroKid)
	HauntedForest = { Id = "rbxassetid://77520500686656", Volume = 0.3 },   -- Spooky Haunted Tales (DistroKid)
	SkyRealm      = { Id = "rbxassetid://127764695423302", Volume = 0.3 },  -- Kingdom of the sky (DistroKid)
	Boss          = { Id = "rbxassetid://139997523791273", Volume = 0.35 }, -- Boss Battle Burnout (DistroKid)
}

Audio.CrossfadeSeconds = 1.5
Audio.MaxSfxDistance = 220 -- 3D sounds farther than this from the camera are skipped

return Audio
