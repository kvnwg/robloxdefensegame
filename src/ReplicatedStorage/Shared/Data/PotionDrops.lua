-- PotionDrops: potions that monsters drop (user 2026-12-16: "allow for a 0.1% chance for mobs to drop like a quick
-- 60 second luck potion, or a 60 second roll speed potion that auto applies", and "it should flash in the user's
-- face that that's being applied").
-- Every kill gives every player in the run their own Chance of a drop. A drop picks one buff from Pool (by Weight)
-- and applies itself at once: no bag, no USE button. A second drop of a buff you already have adds its Seconds,
-- at most MaxSeconds in all. The timers count real time, end with the run and are not saved.
-- Unlike the potions you buy (GameConfig.Potions: solo only, D5), these work in co-op too.
-- Server: Services.RunBuffService (the drops and the buffs; LuckService applies them).
-- Client: Controllers.PotionDropController (the moment) and Controllers.BuffTray (the timer slots, bottom right).
local PotionDrops = {}

PotionDrops.Chance = 0.001 -- per kill, per player in the run (1 in 1,000)
PotionDrops.DebugChance = 1 -- the Studio debug button "Potion drops 100%"
-- A drop is skipped while its buff has less room left under MaxSeconds than this share of its Seconds
-- (so a full timer doesn't turn every kill into a tiny top-up).
PotionDrops.MinRoomShare = 0.5

-- what a drop can be (Weight = relative odds)
PotionDrops.Pool = {
	{ Id = "Luck", Weight = 1 },
	{ Id = "RollSpeed", Weight = 1 },
}

-- Buffs[id]: Name (tooltips, log), Flash (big text of the moment), Effect (short effect text), Badge (on its tray
-- slot), the effect (LuckMult = x Luck, RevealMult = x seconds per roll, so 0.5 rolls twice as fast), Seconds per
-- drop, MaxSeconds (cap), Icon (Data.Icons key), Color (accent), Order (tray order).
PotionDrops.Buffs = {
	Luck = {
		Name = "Luck Potion", Flash = "LUCK POTION!", Effect = "2x Luck", Badge = "2x",
		LuckMult = 2,
		Seconds = 60, MaxSeconds = 300,
		Icon = "PotionLuck", Color = Color3.fromRGB(88, 220, 92), Order = 1,
	},
	RollSpeed = {
		Name = "Roll Speed Potion", Flash = "ROLL SPEED POTION!", Effect = "2x Roll Speed", Badge = "2x",
		RevealMult = 0.5,
		Seconds = 60, MaxSeconds = 300,
		Icon = "PotionSpeed", Color = Color3.fromRGB(80, 180, 255), Order = 2,
	},
}

-- The moment, on the screen of the player who got it (seconds are real time).
PotionDrops.Moment = {
	-- 1. the bottle pops up out of the monster, in a burst of light in its colour
	Pop = {
		Seconds = 0.3,        -- rise
		Rise = 3.5,           -- studs up from the monster
		Hover = 0.15,         -- pause at the top before it flies
		Size = 3.2,           -- bottle billboard size in studs ...
		MinPixels = 30,       -- ... plus this many pixels, so it reads from far away
		Sparkles = 14,        -- burst at the pop
		LightRange = 12, LightBrightness = 3,
		PillarHeight = 10, PillarSeconds = 0.55, -- a short beam of light up from the spot
	},
	-- 2. it flies into you (faster when far away, so it always takes MinSeconds..MaxSeconds)
	Fly = {
		MinSeconds = 0.6, MaxSeconds = 1.0, PerStud = 0.004,
		ArcShare = 0.3, MinArc = 4, MaxArc = 18, -- arc height: this share of the distance, within these studs
		MaxStuds = 260,       -- farther away than this: no flight, the flash plays at once
		TrailSeconds = 0.25,
		HeadHeight = 1.5,     -- studs above your HumanoidRootPart
	},
	-- 3. the flash in your face, then 4. the bottle shrinks into its slot in the buff tray
	Flash = {
		DisplayOrder = 28,    -- over the HUD and menus (24), under the photo mode and clear ceremony (60)
		CenterY = 0.55,       -- card centre as a share of the screen height: below the roll slot (D15)
		BarGap = 8,           -- px the card keeps above the roll bar (moves up on short phone screens)
		In = 0.2, Hold = 0.65, Out = 0.35, -- 1.2 s in all
		Wash = 0.55, WashSeconds = 0.4,    -- full-screen tint: transparency at the start, then its fade
		-- glow at the screen edges: transparency at the edge, fade seconds, depth (share of the screen); the top
		-- edge is TopShare as deep (the roll slot is there, D15)
		Edge = 0.15, EdgeSeconds = 0.6, EdgeDepth = 0.24, TopShare = 0.5,
		Width = 600,          -- card width in px at scale 1 (the name must fit on one line)
		Icon = 150, Title = 46, Effect = 26, -- px at scale 1
		Rays = 12, RaySpeed = 50, RayTransparency = 0.35,
		Glow = 0.85,          -- soft glow behind the bottle (peak opacity)
		Ring = 0.45,          -- seconds of the expanding ring
		MinScale = 0.6, MaxScale = 1.1, -- scale = the screen against 1000 x 640, within these
	},
	Sounds = { Pop = "RareChime", PopVolume = 0.8, Apply = "PowerUp", ApplyVolume = 1 }, -- Data.Audio.Sfx (PowerUp also buzzes)
	Shake = { Intensity = 0.25, Seconds = 0.18 },
	WaitMax = 30,             -- seconds a moment waits for a rare-pull cutscene; after that only the tray shows it
}

return PotionDrops
