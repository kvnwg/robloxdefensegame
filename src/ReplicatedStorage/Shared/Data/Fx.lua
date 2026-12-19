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

-- Lobbing turrets (Data.TurretRoles Lob, the Mortar; D38 "turrets need a clear line"): their shells fly in this high
-- arc (peak Arc x the distance, about 52 degrees up) instead of the projectile's own, so they read as fired over walls.
Fx.Lob = { Arc = 0.32, MinTime = 0.24, MaxTime = 0.36 }

-- Lasers and beams: Beam objects that fade over Time.
Fx.Beams = {
	Laser = { Width = 0.35, Time = 0.14 },
	Beam = { Width = 0.9, Time = 0.22 },
	Lightning = { Width = 0.35, Time = 0.2, Segments = 5, Jitter = 2.6, Rejag = 0.08 },
	-- turret hit modes (Data.TurretRoles): Pierce = the cutting line (width = the item's PierceWidth x WidthMult),
	-- Aura = beams to the nearest few enemies + a ground pulse at most every PulseEvery s per turret
	Pierce = { WidthMult = 0.5, MinWidth = 0.6, Time = 0.28, Sparks = 5 },
	Aura = { Width = 0.5, Time = 0.16, Beams = 4, PulseEvery = 0.45, PulseTime = 0.4, PulseThickness = 0.5 },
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


-- Enemy deaths: cartoon smoke puff in the enemy color + coin burst for your own Coin gain.
Fx.Death = {
	PuffCount = 16, PuffSpeed = 11, PuffSize = 1.6,
	PopBalls = 5, PopTime = 0.35,          -- solid puffy balls that swell and fade
	Radius = 150,
}
-- Death ragdoll (EnemyRagdollController, client only): a copy of the dead enemy falls apart at its joints.
Fx.Ragdoll = {
	Radius = 120,           -- only enemies this close to the camera ragdoll
	MaxActive = 10,         -- ragdolls at once (the oldest is cleared early)
	MaxParts = 400,         -- visible parts across all ragdolls at once
	MaxChunks = 6,          -- loose pieces per ragdoll (smaller limbs stay on the piece above them); each costs physics
	Life = 2.2,             -- seconds before it fades out
	FadeTime = 0.45,
	EvictFade = 0.15,       -- a ragdoll cleared early (over MaxActive / MaxParts) fades this fast instead of vanishing
	Knockback = 14,         -- studs/s pushed back (away from its facing), scaled down for big enemies
	Pop = 16,               -- studs/s upward
	Spin = 6,               -- rad/s random tumble
	BossLife = 3.5,
	LowFx = false,          -- ragdolls with Settings > Performance on (LowFx)
	ServerLinger = 0.5,     -- seconds the server keeps a killed enemy (in workspace.DyingEnemies) before destroying it
}
-- Monster walk (EnemyAnimController, Util.MonsterGait; user 2026-12-19: "half the time i see the monsters gliding
-- instead of walking"). The controller updates on a 30 Hz tick; a monster updates every Div-th tick of its tier.
-- Every joint written makes the physics step re-place the parts it carries, so far tiers write fewer joints.
Fx.MonsterWalk = {
	Radius = 150,           -- studs from the camera: monsters in view within it get every joint (head, waist, tail...)
	Near = 70,              -- ... and the nearest MaxFull of them within Near update every tick
	MaxFull = 32,           -- the next 2 x MaxFull in view update every 2nd tick, the rest every MidDiv-th tick
	MidDiv = 4,
	MaxClips = 36,          -- monsters with animation clips (model attribute Clips) playing them at once (nearest first)
	MaxSquash = 16,         -- hop rigs that squash and stretch (resizing the Body rebuilds its geometry)
	-- Past Radius, a monster in view still steps: only the joints that walk (legs and arms, wings, a hopper's hop, a
	-- flyer's or floater's hover, a serpent's wave), every FarDiv-th tick, out to FarRadius x its Size (FarScale clamps
	-- the Size: every monster walks out to FarRadius, a boss up to 3 times as far). Farther, it goes back to its rest
	-- pose. Until 2026-12-19 every monster past Radius slid along in its rest pose: rifts are 240 studs out.
	FarRadius = 400,
	FarScale = { Min = 1, Max = 3 },
	FarDiv = 4,
	MinSeenHz = 6,          -- a monster in view updates at least this often while the frame rate allows (at Studio's
	                        -- 15 fps the FarDiv and MidDiv tiers update every 2.5th tick instead of every 4th)
	UnseenDiv = 8,          -- out of view within UnseenRadius: walking joints only, every 8th tick (its shadow can
	UnseenRadius = 40,      -- reach the screen); out of view farther: none until the camera turns to it
	ViewMarginDeg = 15,     -- degrees past the screen edge that still count as in view
	ViewReach = 4,          -- studs of reach per unit of a monster's half width, so a big body poking into view counts
	-- Speed from the replicated Root (MonsterGait.Observe): positions arrive in bursts (far monsters move every 2nd
	-- server frame, the network batches), so each move counts over the time since the last move seen, and a pause
	-- shorter than HoldSeconds (a 0.2 s hit stop) keeps the speed.
	HoldSeconds = 0.3,      -- no move for this long (or HoldMult x the usual time between moves, if longer): it stands
	HoldMult = 2.5,
	SpanMult = 1.5,         -- a move after a pause counted over at most SpanMult x the usual time between moves
	SpeedRate = 8,          -- how fast the speed follows a new reading (per second)
	StopRate = 12,          -- how fast it falls to 0 once the monster stands
	TeleportSpeed = 200,    -- studs/s: a faster jump is a teleport, not a walk (a Swift elite's charge is ~110)
	MinMove = 0.02,         -- studs: smaller changes are not a move
	-- Legs alias when drawn too seldom (a goblin under the Rush speed-up steps 7 times a second; drawn 7.5 times a
	-- second its legs look still): the walk cycle moves at most 1 / MinSamples of a cycle per update (bug legs, which
	-- swing twice a cycle, half that) and the legs take up to MaxStrideBoost x bigger steps instead.
	MinSamples = 3,
	MaxStrideBoost = 1.4,
	SkipRadians = 0.002,    -- a joint whose angle moved less than this since its last write isn't written again
	SkipStuds = 0.004,      -- ... nor a body that moved less than this (x its Size) and turned less than SkipRadians
	-- A monster this client holds in a hit stop that the server keeps moving (the two clocks disagree near the end of
	-- its immunity) walks on: moved more than SlipStuds + its speed x SlipSeconds since the stop began (checked every
	-- tick, whatever its tier).
	SlipStuds = 0.15,
	SlipSeconds = 0.05,
	-- No new position for StallSeconds (or StallMult x the usual time between new positions, if longer): the server
	-- holds the monster still (a hit stop this client missed, a swing at a wall), so its legs hold mid-stride instead of
	-- stepping in place; they ease to rest once its speed falls.
	StallSeconds = 0.1,
	StallMult = 1.5,
	MaxCatchUp = 0.5,       -- seconds of walk a monster catches up in one update after waiting
}
Fx.Coins = {
	Min = 3, Max = 10,                     -- coins per burst (log-scaled by the Coin gain)
	Pool = 40,
	Size = Vector3.new(0.18, 1.1, 1.1),
	Color = Color3.fromRGB(255, 205, 60),
	PopTime = 0.35, FlyTime = 0.35, PopHeight = 5, Spread = 3.5, SpinSpeed = 14,
}

-- Local player hit feedback (red screen edge).
Fx.PlayerHit = {
	VignetteColor = Color3.fromRGB(255, 30, 30),
	VignetteMin = 0.35,      -- strength (0..1) for a tiny hit
	VignetteFull = 0.15,     -- fraction of max health lost in one tick for full strength
	VignetteTime = 0.6,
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
	Panel = Color3.fromRGB(43, 43, 48),     -- boss card body (UI theme charcoal)
	Accent = Color3.fromRGB(140, 110, 255),
	SlamTime = 0.28, Hold = 1.4, FadeTime = 0.45,
	SlamFrom = 2.6,          -- starting scale
	-- UI theme (2026-12-14): no box; big gold "WAVE N" + a glossy ribbon tag, centred at Y (below the roll slot)
	Y = 0.45, TagColor = Color3.fromRGB(59, 140, 255), Ink = Color3.fromRGB(12, 12, 14),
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

-- Low health (PolishFxController): persistent red screen-edge pulse.
Fx.LowHealth = {
	Threshold = 0.25,            -- persistent red edge pulse below this fraction of your health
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
		HollowStump = "Ancient of the Wood",
		ThornbackTitan = "Scourge of the Meadows",
		VerdantColossus = "Heart of the Green",
		BurrowingWyrm = "Terror Beneath the Dunes",
		PharaohSentinel = "Keeper of the Sealed Tomb",
		SunscorchedSphinx = "Bull of the Burning Sands",
		FrostmawAlpha = "Leader of the Pack",
		BlizzardWarden = "Voice of the Storm",
		GlacialLeviathan = "Walker of the Endless Ice",
		RottingWillow = "Weeping Death",
		FenHydra = "Queen of the Mire Swarm",
		HeartOfTheBog = "The Swamp Itself",
		MagmaSerpent = "Child of the Caldera",
		CalderaTyrant = "Lord of Ash",
		InfernoTitan = "The Living Eruption",
		DeepwaterMaw = "Hunger of the Tides",
		CoralColossus = "Reef Breaker",
		TideLeviathan = "Ruler of the Waves",
		HollowHorseman = "Oathbreaker of the Hollow",
		BlackwoodWitch = "Watcher of the Dead Fields",
		CryptSovereign = "King of the Restless Dead",
		StormcallerRoc = "Wings of Thunder",
		ThunderTitan = "Breaker of Skies",
		CelestialWarden = "Guardian of the Heavens",
		-- monster variety: a boss each boss wave (2026-12-18, docs/design-review/monster-variety/PLAN.md)
		TuskMatriarch = "Mother of the Herd", GoblinChief = "Warboss of the Hills", BroodMother = "Queen of the Webbed Wood",
		GrizzlyAlpha = "Lord of the Wild Wood", SlimeMonarch = "The Ever-Dividing", ScarecrowKing = "Lord of the Crows",
		GreatMimic = "The Hungry Treasure", TombKing = "Ruler of the Buried City", SunDjinn = "Flame of the Noon Sun",
		GreatSandWyrm = "Devourer of Caravans", PharaohLich = "The Undying Pharaoh", MummyLord = "First of the Wrapped Dead",
		YetiKing = "Tyrant of the High Peaks", IceSlimeKing = "The Frozen Ooze", FrostWyrm = "Wings of the Blizzard",
		DraugrLord = "Lord of the Frozen Dead", FrostWatcher = "The Eye That Never Thaws", RimeWarlord = "Breaker of the Ice Court",
		BloatLord = "The Swollen One", FenQueen = "Mother of the Hollows", LeechKing = "Thirst of the Deep Bog",
		SwampLich = "Keeper of the Drowned", ZombieBrute = "The Risen Hulk", RatKing = "Crown of the Sunken Shore",
		GreatLavaWyrm = "Burrower of the Molten Deep", ImpKing = "Crowned in Cinders", HellhoundAlpha = "Leader of the Burning Pack",
		MagmaCrab = "Shell of the Caldera", AshMinotaur = "Horns of the Forge", FireAntQueen = "Mother of the Ash Nests",
	},
	-- Two bosses on one wave (Worlds.<w>.Bosses EnemyIds): the card shows both names and this title, keyed
	-- "<first id>+<second id>" (falls back to the first boss's title).
	PairTitles = {
		["ThornbackTitan+GoblinChief"] = "The Warband Returns",
		["BurrowingWyrm+TombKing"] = "Kings of the Sand",
		["FrostmawAlpha+YetiKing"] = "The Peaks Howl",
		["RottingWillow+FenHydra"] = "Rot and Swarm",
		["MagmaSerpent+HellhoundAlpha"] = "Drake and Hound",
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

-- Tier VFX on placed turrets and structures (TierVfxController, client-only). Built locally for placed
-- items within Radius of the camera, removed past DropRadius. Offsets are studs from the bottom
-- centre of the item's Hitbox (turret Hitbox = 4 x 5 x 4); structures scale radii by their footprint
-- and use StructureRate of the particle rates. Spin = radians per second around the item's up axis.
-- Colours default to the tier colour (Data.Rarities); Colors = { a, b } blends a -> b.
-- Player attribute LowFx = true: no particles/beams/lights, rings stay.
local GOLD = Color3.fromRGB(255, 205, 90)
local PALEGOLD = Color3.fromRGB(255, 240, 190)
local CRIMSON = Color3.fromRGB(255, 40, 70)
local MAGENTA = Color3.fromRGB(255, 70, 200)
local HOLY = Color3.fromRGB(255, 248, 215)
local CYAN = Color3.fromRGB(120, 235, 255)
local VIOLET = Color3.fromRGB(150, 90, 255)
local SPACE = Color3.fromRGB(95, 60, 210)
local PINK = Color3.fromRGB(255, 120, 220)
Fx.TierVfx = {
	Enabled = true,
	Radius = 200,
	DropRadius = 240,
	Near = 80,          -- full frame rate inside this distance
	FarHz = 15,         -- update rate past Near
	MaxLights = 8,      -- tier PointLights on at once (nearest first)
	StructureRate = 0.55,
	StructureSkip = { Orbs = true, CrystalRing = true, Halo = true, Planets = true, GalaxyDisc = true, CrackRing = true },
	-- these kinds get no ground rings (they're long and thin; an Uncommon axe arch or lightning fence, 20 studs long and
	-- 2 to 4 deep, sat in a 22-stud lime disc until 2026-12-17)
	StructureNoRings = { Wall = true, Barricade = true, AxeArch = true, ShockFence = true },
	RingFeatures = { Rim = true, BaseRing = true, Rune = true, GalaxyDisc = true, CrackRing = true },
	StructureScaleMax = 2.2, -- structure radii = turret radii x clamp(footprint / 4, 1, this)
	-- ItemModels' static tier decor that the live VFX replaces on placed turrets (kept in ViewportFrames)
	HideBakedTurret = { TierFx = true, TierLight = true, TierCrystal = true, Halo = true },
	HideBakedStructure = { TierFx = true, TierLight = true },
	Textures = {
		Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
		Fire = "rbxasset://textures/particles/fire_main.dds",
		Smoke = "rbxasset://textures/particles/smoke_main.dds",
	},
	Mutation = { Y = 1.05, Radius = 1.7, Segments = 10, Width = 0.16, Spin = -0.9, Transparency = 0.15 },
	Tiers = {
		[1] = {},
		[2] = { Rim = { Radius = 2.55, Y = 0.2, Transparency = 0.6 } },
		[3] = {
			Rim = { Radius = 2.6, Y = 0.2, Transparency = 0.45 },
			Motes = { Rate = 2.5, Size = 0.22, Life = { 1.4, 2.2 }, Rise = 2.2 },
		},
		[4] = {
			Rim = { Radius = 2.6, Y = 0.2, Transparency = 0.4 },
			Motes = { Rate = 4, Size = 0.28, Life = { 1.4, 2.4 }, Rise = 2.6 },
			BaseRing = { Y = 0.55, Thick = 0.14, Radius = 2.75, Segments = 12, Width = 0.2, Spin = 0.6 },
		},
		[5] = {
			Motes = { Rate = 4, Size = 0.3, Life = { 1.4, 2.4 }, Rise = 2.8, Color = PALEGOLD },
			BaseRing = { Y = 0.55, Thick = 0.14, Radius = 2.8, Segments = 14, Width = 0.22, Spin = 0.7, Color = GOLD },
			Aura = { Rate = 5, Size = 1.1, Height = 5, Colors = { GOLD, PALEGOLD } },
			Column = { Height = 6.5, Width = 3.4, Transparency = 0.72, Color = GOLD },
			Orbs = { Count = 3, Radius = 2.55, Height = 3.4, Size = 0.42, Spin = 1.3, Bob = 0.25, Color = PALEGOLD },
			Light = { Range = 12, Brightness = 1.6, Color = GOLD },
		},
		[6] = {
			Motes = { Rate = 4, Size = 0.3, Life = { 1.2, 2 }, Rise = 3, Color = MAGENTA },
			Flame = { Rate = 9, Size = 1.5, Life = { 0.6, 1.0 }, Colors = { CRIMSON, MAGENTA } },
			Rune = { Y = 0.4, Thick = 0.1, Radius = 3.3, Segments = 18, Width = 0.18, Spin = -0.45, Inner = 2.5, InnerCount = 6, Colors = { CRIMSON, MAGENTA } },
			CrystalRing = { Count = 5, Radius = 2.8, Height = 3.9, Size = 0.36, Spin = 0.8, Bob = 0.2, Colors = { CRIMSON, MAGENTA } },
			Light = { Range = 14, Brightness = 1.8, Color = MAGENTA },
		},
		[7] = {
			Motes = { Rate = 4, Size = 0.32, Life = { 1.6, 2.6 }, Rise = 2.4, Color = HOLY },
			BaseRing = { Y = 0.55, Thick = 0.14, Radius = 2.9, Segments = 16, Width = 0.22, Spin = 0.5, Color = GOLD },
			Pillar = { Height = 70, Width = 1.2, Transparency = 0.72, Color = HOLY },
			Halo = { Radius = 1.25, Height = 4.3, Segments = 14, Width = 0.18, Spin = 1.1, Bob = 0.15, Color = GOLD },
			Feathers = { Rate = 2.5, Size = 0.55, Color = HOLY },
			Column = { Height = 5, Width = 3, Transparency = 0.78, Color = HOLY },
			Light = { Range = 16, Brightness = 2, Color = HOLY },
		},
		[8] = {
			Stars = { Rate = 14, Size = 0.2, Radius = 4.5, Colors = { Color3.new(1, 1, 1), CYAN } },
			Nebula = { Rate = 2.5, Size = 3.2, Colors = { CYAN, VIOLET } },
			Rune = { Y = 0.4, Thick = 0.1, Radius = 3.3, Segments = 18, Width = 0.16, Spin = 0.35, Inner = 2.5, InnerCount = 8, Colors = { CYAN, VIOLET } },
			Orbs = { Count = 4, Radius = 2.6, Height = 3.6, Size = 0.36, Spin = 1.0, Bob = 0.3, Colors = { CYAN, VIOLET } },
			Halo = { Radius = 1.3, Height = 4.4, Segments = 14, Width = 0.16, Spin = -1.2, Bob = 0.15, Color = CYAN },
			Pillar = { Height = 80, Width = 1.2, Transparency = 0.77, Colors = { CYAN, VIOLET } },
			Light = { Range = 16, Brightness = 2.2, Color = CYAN },
		},
		[9] = {
			GalaxyDisc = { Y = 0.35, Radius = 3.4, Arms = 3, Dots = 7, Size = 0.5, Spin = 0.8, DiscTransparency = 0.3, Colors = { PINK, CYAN }, Disc = Color3.fromRGB(30, 16, 70) },
			Planets = {
				{ Radius = 2.6, Height = 3.0, Size = 0.6, Spin = 1.1, Color = Color3.fromRGB(255, 150, 90) },
				{ Radius = 3.3, Height = 3.8, Size = 0.42, Spin = -0.75, Color = CYAN },
				{ Radius = 2.0, Height = 4.5, Size = 0.3, Spin = 1.9, Color = PINK },
			},
			Dust = { Rate = 9, Size = 0.25, Radius = 4, Colors = { VIOLET, PINK } },
			Stars = { Rate = 10, Size = 0.18, Radius = 5, Colors = { Color3.new(1, 1, 1), VIOLET } },
			Halo = { Radius = 1.35, Height = 4.4, Segments = 16, Width = 0.18, Spin = 1.3, Bob = 0.15, Color = PINK },
			Pillar = { Height = 90, Width = 1.4, Transparency = 0.72, Colors = { VIOLET, PINK } },
			Light = { Range = 18, Brightness = 2.4, Color = VIOLET },
		},
		[10] = {
			Rainbow = { Speed = 0.22 },
			Glitch = { Every = { 0.9, 2.6 }, Duration = 0.08, Jitter = 0.35 },
			CrackRing = { Y = 0.3, Radius = 3.5, Cracks = 14, Length = { 0.8, 2.0 }, Width = 0.14 },
			Rune = { Y = 0.4, Thick = 0.1, Radius = 3.0, Segments = 20, Width = 0.18, Spin = 0.6, Inner = 2.3, InnerCount = 8 },
			CrystalRing = { Count = 6, Radius = 2.8, Height = 3.8, Size = 0.36, Spin = -0.9, Bob = 0.2 },
			Orbs = { Count = 3, Radius = 2.2, Height = 4.6, Size = 0.32, Spin = 1.6, Bob = 0.2 },
			Halo = { Radius = 1.35, Height = 4.4, Segments = 16, Width = 0.18, Spin = 1.4, Bob = 0.15 },
			Flame = { Rate = 8, Size = 1.4, Life = { 0.6, 1.0 } },
			Stars = { Rate = 12, Size = 0.2, Radius = 5 },
			Pillar = { Height = 100, Width = 1.6, Transparency = 0.67 },
			Light = { Range = 20, Brightness = 3 },
		},
	},
	-- star glint that flashes on the barrel tip of Legendary+ turrets now and then
	Glint = { MinTier = 5, Every = { 2.5, 5.5 }, Size = 1.8, Life = 0.35 },
	-- power-up flash when a turret/structure is placed (sizes lerp from Common to Infinite)
	PlaceFlash = {
		Time = 0.6, Ring = { 4, 14 }, Burst = { 6, 60 }, LightRange = { 8, 24 }, LightBrightness = { 1.5, 5 },
		BeamMinTier = 5, BeamHeight = 40, BeamWidth = 3, BeamTime = 0.8,
	},
	-- enemy gates flare up when a wave starts (Announce WaveStart)
	GateSurge = { Seconds = 3, RateMult = 5, LightMult = 2.5, Rings = 2, Segments = 12, Radius = { 3, 9 }, Spin = 5, BossColor = Color3.fromRGB(255, 70, 70) },
}

-- Placement assembly (PlaceAssemblyController, user request 2026-12-14): a newly placed turret or structure builds
-- itself. Its pieces fly in from an exploded view bottom-up and snap home (ease-out-back), then a turret's head
-- drops on spinning and locks in: clunk, haptic thump, small camera shake, dust and the tier flash. Distances in
-- studs are multiplied by the model's size (hitbox width / 4). Times in seconds.
Fx.Assemble = {
	Enabled = true,
	Radius = 170,            -- only animate placements this close to the camera (others just appear)
	MaxConcurrent = 6,       -- more at once (e.g. a checkpoint restore) just appear
	ReadyDelay = 1.5,        -- models already there when you join / stream in are never animated
	Turret = {
		Spread = 0.42, SpreadPerTier = 0.045,  -- time over which pieces start, bottom first (+ per tier above Common)
		Jitter = 0.08, Flight = 0.3,           -- random start offset, seconds each piece flies
		Explode = { 1.6, 3.6 }, Lift = { 2.2, 5 }, Spin = 1.3, -- start offset out / up, random start rotation (radians)
		Overshoot = 1.55,                      -- ease-out-back strength of the snap
		HeadDrop = 3.4, HeadSpin = 540, HeadTime = 0.34, HeadLead = 0.06, -- head falls from above while spinning
		Settle = 0.26, SettleDip = 0.16,       -- the whole turret dips and springs back after the lock
		Shake = { 0.2, 0.55 }, ShakeTime = 0.3, -- camera shake at the lock, Common .. Infinite (own placements)
	},
	Structure = {
		Spread = 0.26, SpreadPerTier = 0.015, Jitter = 0.05, Flight = 0.24,
		Explode = { 0.8, 1.8 }, Lift = { 1.6, 3.2 }, Spin = 0.9, Overshoot = 1.4,
		Settle = 0.18, SettleDip = 0.08,
		Shake = { 0.1, 0.22 }, ShakeTime = 0.2,
	},
	FadeIn = 0.35,           -- share of a piece's flight spent fading in
	TickGap = 0.06,          -- at most one piece tick per this many seconds
	TickSpeed = { 0.85, 1.45 }, -- tick pitch climbs as the build completes
	MinTickVolume = 0.35,    -- pieces smaller than this (studs^3, before scaling) don't tick
	OthersVolume = 0.6,      -- other players' placements: 3D sounds at this volume, no ticks/haptics/shake
	-- Rarer turrets build louder (user request 2026-12-15, "the more rare it is, the more extreme the sound effect"):
	-- layers on top of the normal assembly sounds, each from tier order At up. A {a, b} value goes from a at tier At to
	-- b at Infinite. Tier = the tier's own reveal chime (Audio.Tiers). Structures = fortresses get it too. The sounds
	-- also vibrate (Data.Haptics.BySound: the booms are a Burst / BigPull).
	StartLayers = {
		{ At = 4, Sound = "PowerUp", Speed = { 1.15, 0.8 }, Volume = { 0.45, 0.9 } },   -- Epic+: a power-up swell as it flies together
		{ At = 7, Sound = "BuildUp", Speed = { 3.2, 2.4 }, Volume = { 0.35, 0.6 } },     -- Divine+: a short riser under it
	},
	LockLayers = {
		{ At = 2, Tier = true, Volume = { 0.45, 1 }, Structures = true },                  -- Uncommon+: its tier's chime
		{ At = 3, Sound = "RareChime", Volume = { 0.6, 1 } },                              -- Rare+: sparkles
		{ At = 4, Sound = "Explosion", Speed = { 0.85, 0.5 }, Volume = { 0.5, 1.4 }, Structures = true }, -- Epic+: a low boom, deeper per tier
		{ At = 5, Sound = "BossStingerHit", Volume = { 0.55, 1.1 } },                      -- Legendary+: a mid boom
		{ At = 6, Sound = "BossStinger", Volume = { 0.55, 1 }, Delay = 0.04 },             -- Mythic+: a deep boom with a rumbling tail
		{ At = 9, Sound = "RevealBurstBig", Volume = { 0.8, 1 } },                         -- Cosmic+: the big-pull hit
		{ At = 10, Sound = "Glitch", Volume = 1, Delay = 0.12 },                           -- Infinite: reality glitches
	},
}

return Fx
