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

return Fx
