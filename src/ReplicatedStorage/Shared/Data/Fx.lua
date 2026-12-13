-- Fx: tunables for client visual effects (FxController, PolishFxController, BannerController,
-- RevealController, CameraShakeController). Pure data: change looks here, not in the controllers.
local Fx = {}

-- Global budgets (mobile-cheap). Effects farther than CullDistance from the camera are skipped.
Fx.CullDistance = 220
Fx.MaxProjectiles = 70       -- travelling projectiles alive at once (extra shots fall back to nothing)
Fx.MaxBeams = 40             -- Beam objects alive at once (lasers, beams, lightning segments)
Fx.MaxLights = 6             -- muzzle-flash PointLights alive at once
Fx.MaxEmitterColors = 20     -- cached spark emitters (one per projectile color)
Fx.MaxSplashes = 12          -- splash/mine explosions alive at once

-- Projectile travel time is distance / Speed clamped to [MinTime, MaxTime] (server damage is instant).
Fx.Projectiles = {
	Bullet = { Speed = 320, MinTime = 0.08, MaxTime = 0.18, Size = Vector3.new(0.35, 0.35, 1.6), Shape = "Block", Material = "Neon",
		Trail = { Lifetime = 0.08, Width = 0.3 }, Spark = 6 },
	Arrow = { Speed = 240, MinTime = 0.1, MaxTime = 0.22, Size = Vector3.new(0.18, 0.18, 2.4), Shape = "Block", Material = "Wood",
		Color = Color3.fromRGB(150, 105, 60), Trail = { Lifetime = 0.15, Width = 0.25, White = true }, Spark = 4 },
	Cannonball = { Speed = 170, MinTime = 0.16, MaxTime = 0.25, Size = Vector3.new(1.3, 1.3, 1.3), Shape = "Ball", Material = "Metal",
		Color = Color3.fromRGB(45, 45, 55), Arc = 0.18, Smoke = 30, Spark = 8 },
	Rocket = { Speed = 200, MinTime = 0.14, MaxTime = 0.25, Size = Vector3.new(0.55, 0.55, 1.9), Shape = "Block", Material = "Neon",
		Arc = 0.06, Smoke = 40, Fire = 60, Spark = 10 },
	Frost = { Speed = 220, MinTime = 0.1, MaxTime = 0.22, Size = Vector3.new(0.5, 0.5, 1.6), Shape = "Block", Material = "Ice",
		Trail = { Lifetime = 0.18, Width = 0.6 }, Spark = 8, Frosty = true },
}

-- Lasers and beams: Beam objects that fade over Time.
Fx.Beams = {
	Laser = { Width = 0.35, Time = 0.14 },
	Beam = { Width = 0.9, Time = 0.22 },
	Lightning = { Width = 0.35, Time = 0.2, Segments = 5, Jitter = 2.6, Rejag = 0.08 },
}

Fx.Muzzle = {
	Size = 0.7, GrowTo = 1.8, Time = 0.08,
	LightRange = 10, LightBrightness = 4, LightTime = 0.07,
	Sparks = 5,
}

Fx.Hit = {
	SparkLifetime = NumberRange.new(0.15, 0.35),
	SparkSpeed = NumberRange.new(14, 26),
	SparkSize = 0.35,
}

Fx.Splash = {
	FlashTime = 0.25, RingTime = 0.4, RingThickness = 0.4,
	Debris = 12, Smoke = 10,
	DebrisColor = Color3.fromRGB(90, 75, 60),
	ShakeRadius = 60,          -- camera shake only when the camera is this close
	ShakeIntensity = 0.5,      -- scaled by splash radius / 10 and closeness
	ShakeDuration = 0.3,
}

Fx.Slash = { Time = 0.15, Width = 0.5 }

-- Enemy deaths: cartoon smoke puff in the enemy color + coin burst for your own Coin gain.
Fx.Death = {
	PuffCount = 16, PuffSpeed = 11, PuffSize = 1.6,
	PopBalls = 5, PopTime = 0.35,          -- solid puffy balls that swell and fade
	Radius = 150,
}
Fx.Coins = {
	Min = 3, Max = 10,                     -- coins per burst (log-scaled by the Coin gain)
	Pool = 40,
	Size = Vector3.new(0.18, 1.1, 1.1),
	Color = Color3.fromRGB(255, 205, 60),
	PopTime = 0.35, FlyTime = 0.35, PopHeight = 5, Spread = 3.5, SpinSpeed = 14,
}

-- Core hit feedback.
Fx.CoreHit = {
	FlashColor = Color3.fromRGB(255, 50, 50),
	FlashTime = 0.35,
	VignetteColor = Color3.fromRGB(255, 30, 30),
	VignetteMin = 0.35,      -- strength (0..1) for a tiny hit
	VignetteFull = 0.15,     -- fraction of max health lost in one tick for full strength
	VignetteTime = 0.6,
	ShakeRadius = 90, ShakeIntensity = 0.6, ShakeDuration = 0.35,
	MinGap = 0.15,           -- seconds between pulses
}

-- Boss entrance and boss footsteps.
Fx.Boss = {
	Darken = 0.45, DarkenTime = 0.35, Hold = 2.4,
	ShockwaveRadius = 40, ShockwaveTime = 0.8, ShockwaveColor = Color3.fromRGB(255, 70, 70),
	EntranceShake = 1.2, EntranceShakeTime = 0.8,
	StompRadius = 70, StompIntensity = 0.35, StompDuration = 0.18, StompEvery = 7, -- studs walked per stomp
}

-- Wave banner.
Fx.WaveBanner = {
	Color = Color3.fromRGB(255, 214, 90),
	BossColor = Color3.fromRGB(255, 70, 70),
	Panel = Color3.fromRGB(28, 24, 58),
	Accent = Color3.fromRGB(140, 110, 255),
	SlamTime = 0.28, Hold = 1.4, FadeTime = 0.45,
	SlamFrom = 2.6,          -- starting scale
}

-- Roll reveal tier effects: per-tier strength 0..1 is (Order - 1) / 9 from Data.Rarities.
Fx.Reveal = {
	RaysMin = 6, RaysMax = 16,
	SparklesMin = 6, SparklesMax = 36,
	GlowRings = 3,
	RaysFromOrder = 3,       -- rays start at Rare
	GlowFromOrder = 2,
}

-- Camera shake.
Fx.Shake = {
	MaxIntensity = 2.5,      -- studs of offset at full trauma
	MaxAngle = 1.2,          -- degrees of roll at full trauma
	Frequency = 18,
}

------------------------------------------------------------------ Luxury 3: combat feel

-- Hit-stop (HitStopController): a tiny client-only freeze of local visuals (enemy animation, shot
-- and poof animations slow to Scale), a camera hold, a small FOV zoom punch and a white flash.
-- Never touches the server. Player attribute "HitStopOn" (nil = on) turns it off.
--   Duration  seconds the visuals run at Scale     Hold   seconds the camera frame is held
--   Zoom      FOV degrees of the punch             ZoomTime seconds for punch in + out
--   Flash     white flash seconds (0 = none)        Shake / ShakeTime  camera shake after the hold
--   Gap       min seconds between two of this kind  MaxDistance  only within this many studs of the camera
Fx.HitStop = {
	MinGap = 0.45,               -- min seconds between any two hit-stops (keeps it from feeling laggy)
	BossHitFraction = 0.03,      -- a boss hit batch must deal this fraction of the boss max health
	KillMatchDistance = 7,       -- studs between a big-hit number and an enemy death to count as a big kill
	KillMatchTime = 0.45,
	Kinds = {
		BossHit = { Duration = 0.05, Scale = 0.05, Hold = 0.045, Zoom = 1.5, ZoomTime = 0.16, Flash = 0.1,
			Shake = 0.25, ShakeTime = 0.15, Gap = 0.7, MaxDistance = 160, Sound = "EnemyHit", Volume = 1.3 },
		BigKill = { Duration = 0.06, Scale = 0.05, Hold = 0.05, Zoom = 2, ZoomTime = 0.2, Flash = 0.12,
			Shake = 0.2, ShakeTime = 0.15, Gap = 1.2, MaxDistance = 90, Sound = "EnemyHit", Volume = 1.1 },
		BossDeath = { Duration = 0.14, Scale = 0.02, Hold = 0.08, Zoom = 5, ZoomTime = 0.45, Flash = 0.25,
			Shake = 1.1, ShakeTime = 0.6, Gap = 0, MaxDistance = 400, Sound = "Explosion", Volume = 1.2, ScreenFlash = 0.35 },
	},
	FlashColor = Color3.fromRGB(255, 255, 255),
	BurstColor = Color3.fromRGB(255, 250, 220), -- white burst ball where a killed enemy stood
}

-- Turrets feel alive (TurretAimController).
Fx.TurretLife = {
	ScanArc = 1.1,               -- radians either side of the last aim direction
	ScanPauseMin = 0.6, ScanPauseMax = 1.8, -- seconds to hold at each scan point
	ScanRate = 2.6,              -- smoothing rate (1/s) while scanning
	ScanPitch = 0.08,            -- radians of random pitch per scan point
	RecoilDist = 0.6,            -- barrel kickback (studs) at full recoil
	RecoilPitch = 0.12,          -- barrel kicks up (radians)
	RecoilDecay = 9,             -- recoil fade rate (1/s)
	HeadKick = 0.18,             -- head pushed back (studs)
	HeadShake = 0.05,            -- head yaw shake (radians)
	HeadShakeFreq = 55,
}

-- Glow on turrets powered by an augment (server sets model attributes Powered + PoweredBy).
Fx.Powered = {
	Colors = {
		TurretDamage = Color3.fromRGB(255, 90, 60),
		TurretFireRate = Color3.fromRGB(255, 210, 60),
		TurretRangePerNeighbor = Color3.fromRGB(70, 220, 255),
		BossDamage = Color3.fromRGB(190, 90, 255),
	},
	Default = Color3.fromRGB(120, 255, 160),
	RingThickness = 0.25,        -- ring height (studs)
	RingPad = 1.2,               -- ring diameter beyond the turret footprint
	PulseSpeed = 2.4,            -- radians per second
	RingTransparency = { 0.15, 0.6 }, -- min / max over the pulse
	LightRange = 9, LightBrightness = { 0.6, 1.8 },
	LightDistance = 90,          -- PointLights only on turrets this close to the camera
	MaxLights = 8,
}

-- Core drama (PolishFxController): cracks at health stages, gem dims, red low-health edge pulse.
Fx.CoreCracks = {
	Stages = {                   -- at or below At (fraction of max health) these many cracks show
		{ At = 0.75, Count = 5 },
		{ At = 0.5, Count = 7 },
		{ At = 0.25, Count = 9 },
	},
	Color = Color3.fromRGB(255, 120, 40),
	Width = 0.18, Depth = 0.06, Segments = { 3, 4 },
	GemDim = { 0, 0.25, 0.5, 0.7 }, -- how much the gem/runes darken per stage (0 = full health)
	DimColor = Color3.fromRGB(25, 30, 45),
	PulseBelow = 0.25,           -- cracks pulse and smoke at or below this fraction
	Smoke = true,
	Seed = 7,
}
Fx.CoreLow = {
	Threshold = 0.25,            -- persistent red edge pulse below this Core health fraction
	Min = 0.15, Max = 0.55,      -- pulse strength range (0..1)
	Speed = 4.2,                 -- radians per second (heartbeat-ish)
}

-- Wave start camera sweep (WaveCameraController): up over the map to the enemy gates and back.
-- Player attribute "WaveCameraOn" (nil = on). Skipped by any input.
Fx.WaveCamera = {
	Enabled = true,
	Every = 1,                   -- sweep on every Nth wave
	FromWave = 1,
	OnBossWaves = false,         -- boss waves show the boss name card instead
	OutTime = 0.8, HoldTime = 0.9, BackTime = 0.8, SkipBlend = 0.3,
	DistanceFactor = 1.2,        -- camera distance from the map centre = gate radius x this
	Pitch = 62,                  -- degrees looking down
	Fov = 70,
	OrbitDegrees = 10,           -- slow drift during the hold
	RespawnGrace = 4,            -- no sweep within this many seconds of spawning
	SafeRadius = 45,             -- no sweep with an enemy this close to the player
	BeaconColor = Color3.fromRGB(255, 70, 70),
	BeaconHeight = 220, BeaconWidth = 9,
	Sound = "Gust", Volume = 0.6,
}

-- Boss name card (BannerController).
Fx.BossCard = {
	Hold = 3.0,
	PortraitTint = Color3.fromRGB(10, 6, 20), -- silhouette colour
	Titles = {                   -- epithet under the boss name (falls back to "Terror of <world>")
		HollowStump = "The Rotten Root",
		ThornbackTitan = "Bramble Crusher",
		VerdantColossus = "Heart of the Green",
		BurrowingWyrm = "Terror Beneath the Dunes",
		PharaohSentinel = "Keeper of the Sealed Tomb",
		SunscorchedSphinx = "Riddle of the Burning Sands",
		FrostmawAlpha = "Leader of the Pack",
		BlizzardWarden = "Voice of the Storm",
		GlacialLeviathan = "The Frozen Deep",
		RottingWillow = "Weeping Death",
		FenHydra = "Many-Headed Horror",
		HeartOfTheBog = "The Swamp Itself",
		MagmaSerpent = "Child of the Caldera",
		CalderaTyrant = "Lord of Ash",
		InfernoTitan = "The Living Eruption",
		DeepwaterMaw = "Hunger of the Tides",
		CoralColossus = "Reef Breaker",
		TideLeviathan = "Ruler of the Waves",
		HollowHorseman = "Rider Without a Head",
		BlackwoodWitch = "Mother of Curses",
		CryptSovereign = "King of the Restless Dead",
		StormcallerRoc = "Wings of Thunder",
		ThunderTitan = "Breaker of Skies",
		CelestialWarden = "Guardian of the Heavens",
	},
}

-- Build mode camera (BuildController, Luxury pass 6): when build mode opens (tray or placing) the Custom
-- camera eases up and back to a higher 3/4 view; when it closes it eases back to where it was. The player
-- keeps camera control the whole time (zoom is forced only during the short transition).
Fx.BuildCamera = {
	Enabled = true,
	Zoom = 42,          -- camera distance during build mode (never zooms in if already farther)
	TouchZoom = 48,     -- phones / tablets get a slightly wider view
	Pitch = -48,        -- degrees (negative = looking down); only tilts down if the view is flatter than this
	Seconds = 0.55,     -- ease in
	ReturnSeconds = 0.45, -- ease back on close
	Restore = true,     -- return to the zoom and tilt from before build mode
}

return Fx
