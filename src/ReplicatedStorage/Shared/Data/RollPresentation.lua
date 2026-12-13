-- RollPresentation: every timing, chance and look of the roll presentation (Luxury pass 1).
-- Read by Controllers.RevealController (build-up, burst, tier styles, near-miss teases) and
-- Controllers.RollController (roll-bar glow, chain multiplier display). Pure data: tune here.
--
-- "Odds" below always means how rare the pull was FOR THE PLAYER: EffectiveOdds = N / Luck
-- (the same number RevealController uses to pick pop / glow / cutscene, GameConfig.Reveal).
local RP = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- Build-up before the burst (screen dims, roll bar glows in the tier color, music ducks, heartbeats).
RP.Buildup = {
	From = 1e3,             -- no build-up below these odds (GameConfig.Reveal.GlowAt)
	MaxAt = 1e9,            -- odds where the build-up reaches full length
	MinSeconds = 0.6,       -- length at From ...
	MaxSeconds = 2.5,       -- ... up to this at MaxAt (log-scaled in between)
	MinBeats = 2, MaxBeats = 4,  -- heartbeats (more and faster for rarer pulls)
	FirstBeatAt = 0.1,      -- fraction of the build-up before the first beat
	LastBeatBefore = 0.12,  -- seconds between the last beat and the burst
	BeatAccel = 0.72,       -- every gap is the previous gap x this (beats speed up)
	BeatSpeedMin = 1.0, BeatSpeedMax = 1.25, -- heartbeat sound PlaybackSpeed (rarer = faster)
	DimMin = 0.3, DimMax = 0.62,  -- black overlay opacity (0..1) at From .. MaxAt
	DimFadeIn = 0.25,
	BeatDimPulse = 0.12,    -- extra darkness on each beat
	DuckAmount = 0.85,      -- music ducked by this during the build-up (AudioController.Duck)
	RiserFrom = 1e5,        -- the rising noise build plays under the heartbeats from these odds
	ShakePerBeat = 0.35,    -- camera shake per beat at full length (0 at From)
	LadderSteps = 3,        -- the centre label climbs through up to this many tiers below the real one
	SpeedFloor = 0.45,      -- build-up x (RevealSeconds / BaseSeconds), never below this factor (Roll Speed / Quick Roll)
	AutoMaxFraction = 0.45, -- during Auto Roll the build-up is at most RevealSeconds x this ...
	AutoMaxSeconds = 0.6,   -- ... and never longer than this
	OrbSize = 150,          -- centre orb size in px (x screen scale)
	RollBarFadeOut = 0.5,   -- roll bar glow fade after the burst
}

-- Burst + card after the build-up.
RP.Burst = {
	FlashIn = 0.04, FlashOut = 0.35,     -- white flash
	TintFrom = 0.35, TintOut = 0.7,      -- tier-color flash (start transparency, fade time)
	Hold = { glow = 1.7, cutscene = 2.6 },  -- seconds the card stays after the burst (pop uses RevealSeconds)
	-- Seconds after the burst during which smaller results (a lower reveal mode) go to the side feed
	-- instead of replacing the card. Rolling itself is never blocked longer than below.
	Protect = { glow = 0.8, cutscene = 1.6 },
	-- The ROLL button is usable again RevealSeconds x this after the burst (the server only needs
	-- RevealSeconds x 0.95 between rolls; the card keeps playing while you roll on).
	UnblockFraction = 0.6,
	Shake = { glow = 0.4, cutscene = 1.2 }, ShakeTime = 0.6,
	BannerFromOrder = 3,    -- pop reveals show the tier banner from this tier Order (glow / cutscene always)
}

-- Near-miss teases: before landing, the reveal flickers through 1-3 RARER tiers (visual only;
-- the server result is already decided). Chance by reveal mode.
RP.Tease = {
	Chance = { pop = 0.03, glow = 0.22, cutscene = 0.45 },
	MinSteps = 1, MaxSteps = 3,
	FlickerSeconds = 0.12,  -- how long a rarer tier shows
	BackSeconds = 0.08,     -- how long the real tier shows between flickers
	PopMinRevealSeconds = 0.8, -- pops only tease when RevealSeconds is at least this (never on Auto Roll)
}

-- Big chain multiplier display above the roll bar (RollController).
RP.Chain = {
	TextSize = 40,          -- base text size (px)
	ScalePerLog = 0.16,     -- scale grows by this per x10 of the chain ...
	MaxScale = 1.9,         -- ... up to this
	PunchScale = 1.5, PunchTime = 0.28,  -- pop on every chain step
	PulseSpeed = 3, PulseSpeedPerLog = 1.1, PulseAmount = 0.05,
	GlowMin = 0.75, GlowPerLog = 0.06,   -- glow disc transparency at x2, lowered per x10
	Colors = {              -- by chain size (last one whose At <= chain); Rainbow cycles hues
		{ At = 1, Color = rgb(255, 214, 90) },
		{ At = 10, Color = rgb(255, 150, 50) },
		{ At = 100, Color = rgb(255, 70, 90) },
		{ At = 1e3, Color = rgb(220, 90, 255) },
		{ At = 1e4, Color = rgb(110, 230, 255) },
		{ At = 1e5, Color = rgb(255, 255, 255), Rainbow = true },
	},
	Shards = 14, ShardTime = 0.7, ShardSpeed = 240, ShardGravity = 500,  -- shatter when an item lands
	-- Music pitch rises with each step and eases back to 1 when the chain resets.
	PitchPerStep = 0.035, MaxPitch = 1.25, PitchUpSeconds = 0.4, PitchBackSeconds = 1.2,
	StepSoundSpeed = 0.08,  -- ChainStep sound speeds up by this per step (capped at 1.8x)
}

-- Per-tier style (Data.Rarities ids). Particle styles: Dots, Sparkles, Stars, Flames, Glitter, Snow,
-- Comets, CosmicDust, Glitch. Font = Enum.Font name. Gradient = banner text colors (left -> right).
-- Shine = light sweep over the banner; Animated = the banner gradient and card border flow (Mythic+).
RP.Tiers = {
	Common    = { Particle = "Dots",       Count = 8,  Front = false, Font = "FredokaOne",  BannerSize = 30, Stroke = 2, CardStroke = 4,
		Gradient = { rgb(255, 255, 255), rgb(170, 170, 180) } },
	Uncommon  = { Particle = "Sparkles",   Count = 12, Front = false, Font = "FredokaOne",  BannerSize = 34, Stroke = 2, CardStroke = 4,
		Gradient = { rgb(190, 255, 170), rgb(60, 200, 90) } },
	Rare      = { Particle = "Sparkles",   Count = 18, Front = true,  Font = "FredokaOne",  BannerSize = 38, Stroke = 3, CardStroke = 5, Shine = true,
		Gradient = { rgb(160, 220, 255), rgb(50, 120, 255) } },
	Epic      = { Particle = "Stars",      Count = 22, Front = true,  Font = "FredokaOne",  BannerSize = 44, Stroke = 3, CardStroke = 5, Shine = true,
		Gradient = { rgb(240, 170, 255), rgb(150, 60, 255) } },
	Legendary = { Particle = "Flames",     Count = 30, Front = false, Font = "LuckiestGuy", BannerSize = 50, Stroke = 4, CardStroke = 6, Shine = true,
		Gradient = { rgb(255, 245, 150), rgb(255, 170, 30), rgb(255, 90, 20) } },
	Mythic    = { Particle = "Glitter",    Count = 40, Front = true,  Font = "LuckiestGuy", BannerSize = 54, Stroke = 4, CardStroke = 6, Shine = true, Animated = true,
		Gradient = { rgb(255, 150, 170), rgb(255, 50, 90), rgb(255, 150, 60), rgb(255, 50, 90) } },
	Divine    = { Particle = "Snow",       Count = 46, Front = true,  Font = "LuckiestGuy", BannerSize = 58, Stroke = 4, CardStroke = 7, Shine = true, Animated = true,
		Gradient = { rgb(255, 255, 230), rgb(255, 230, 120), rgb(255, 255, 255), rgb(255, 210, 90) } },
	Celestial = { Particle = "Comets",     Count = 26, Front = true,  Font = "LuckiestGuy", BannerSize = 60, Stroke = 5, CardStroke = 7, Shine = true, Animated = true,
		Gradient = { rgb(200, 250, 255), rgb(110, 220, 255), rgb(170, 140, 255), rgb(110, 220, 255) } },
	Cosmic    = { Particle = "CosmicDust", Count = 60, Front = false, Font = "LuckiestGuy", BannerSize = 62, Stroke = 5, CardStroke = 8, Shine = true, Animated = true,
		Gradient = { rgb(80, 40, 180), rgb(220, 90, 255), rgb(90, 200, 255), rgb(80, 40, 180) } },
	Infinite  = { Particle = "Glitch",     Count = 34, Front = true,  Font = "Arcade",      BannerSize = 66, Stroke = 5, CardStroke = 8, Shine = true, Animated = true,
		Rainbow = true, Tear = true },
}

-- Infinite: reality tearing open.
RP.Infinite = {
	TearLines = 9,          -- jagged crack lines across the screen
	TearSegments = 5,       -- segments per line
	TearStagger = 0.05,     -- seconds between lines appearing
	TearWidth = 3,
	InvertFlashes = 3,      -- black / white alternating flashes at the burst
	InvertGap = 0.06,
	GlitchShakes = 8,       -- UI glitch jolts ...
	GlitchGap = 0.07,       -- ... this far apart
	GlitchOffset = 14,      -- px
	RGBOffset = 4,          -- px between the red / cyan copies of the banner text
	VoidSize = 760,         -- rainbow void disc behind the card (px x scale)
	CameraShake = 1.8,
}

return RP
