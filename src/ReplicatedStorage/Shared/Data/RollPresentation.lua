-- RollPresentation: every timing, chance and look of the roll presentation (Luxury pass 1, Reference pass).
-- Read by Controllers.RevealController (top-centre roll slot, Luck badges, rare-pull build-up and burst,
-- tier styles, near-miss teases) and Controllers.RollController (bottom BAG / ROLL / BUILD bar, FOCUS
-- mode, roll-button glow). Pure data: tune here.
--
-- "Odds" below always means how rare the pull was FOR THE PLAYER: EffectiveOdds = N / Luck
-- (the same number RevealController uses to pick pop / glow / cutscene, GameConfig.Reveal).
local RP = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- Build-up before the burst (screen dims, roll bar glows in the tier color, music ducks, heartbeats).
RP.Buildup = {
	From = 1e6,             -- no build-up below these odds (GameConfig.Reveal.CutsceneAt): smaller pulls stay in the slot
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
	Chance = { pop = 0, glow = 0, cutscene = 0.45 },  -- teases only on rare (zoomed) pulls
	MinSteps = 1, MaxSteps = 3,
	FlickerSeconds = 0.12,  -- how long a rarer tier shows
	BackSeconds = 0.08,     -- how long the real tier shows between flickers
	PopMinRevealSeconds = 0.8, -- pops only tease when RevealSeconds is at least this (never on Auto Roll)
}

-- Luck chain sound (RevealController's badge row).
RP.Chain = {
	-- Music pitch rises with each step and eases back to 1 when the chain resets.
	PitchPerStep = 0.035, MaxPitch = 1.25, PitchUpSeconds = 0.4, PitchBackSeconds = 1.2,
	StepSoundSpeed = 0.08,  -- ChainStep sound speeds up by this per step (capped at 1.8x)
}

-- Per-tier style (Data.Rarities ids). Particle styles: Dots, Sparkles, Stars, Flames, Glitter, Snow,
-- Comets, CosmicDust, Glitch. Font: unused (all UI text is Montserrat, UIKit.Fonts). Gradient = banner text colors (left -> right).
-- Shine = light sweep over the banner; Animated = the banner gradient and card border flow (Mythic+).
RP.Tiers = {
	Common    = { Particle = "Dots",       Count = 8,  Front = false, Font = "Display",     BannerSize = 30, Stroke = 2, CardStroke = 4,
		Gradient = { rgb(255, 255, 255), rgb(170, 170, 180) } },
	Uncommon  = { Particle = "Sparkles",   Count = 12, Front = false, Font = "Display",     BannerSize = 34, Stroke = 2, CardStroke = 4,
		Gradient = { rgb(190, 255, 170), rgb(60, 200, 90) } },
	Rare      = { Particle = "Sparkles",   Count = 18, Front = true,  Font = "Display",     BannerSize = 38, Stroke = 3, CardStroke = 5, Shine = true,
		Gradient = { rgb(160, 220, 255), rgb(50, 120, 255) } },
	Epic      = { Particle = "Stars",      Count = 22, Front = true,  Font = "Display",     BannerSize = 44, Stroke = 3, CardStroke = 5, Shine = true,
		Gradient = { rgb(240, 170, 255), rgb(150, 60, 255) } },
	Legendary = { Particle = "Flames",     Count = 30, Front = false, Font = "Display",     BannerSize = 50, Stroke = 4, CardStroke = 6, Shine = true,
		Gradient = { rgb(255, 245, 150), rgb(255, 170, 30), rgb(255, 90, 20) } },
	Mythic    = { Particle = "Glitter",    Count = 40, Front = true,  Font = "Display",     BannerSize = 54, Stroke = 4, CardStroke = 6, Shine = true, Animated = true,
		Gradient = { rgb(255, 150, 170), rgb(255, 50, 90), rgb(255, 150, 60), rgb(255, 50, 90) } },
	Divine    = { Particle = "Snow",       Count = 46, Front = true,  Font = "Display",     BannerSize = 58, Stroke = 4, CardStroke = 7, Shine = true, Animated = true,
		Gradient = { rgb(255, 255, 230), rgb(255, 230, 120), rgb(255, 255, 255), rgb(255, 210, 90) } },
	Celestial = { Particle = "Comets",     Count = 26, Front = true,  Font = "Display",     BannerSize = 60, Stroke = 5, CardStroke = 7, Shine = true, Animated = true,
		Gradient = { rgb(200, 250, 255), rgb(110, 220, 255), rgb(170, 140, 255), rgb(110, 220, 255) } },
	Cosmic    = { Particle = "CosmicDust", Count = 60, Front = false, Font = "Display",     BannerSize = 62, Stroke = 5, CardStroke = 8, Shine = true, Animated = true,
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


---------------------------------------------------------------- Reference pass
-- Top-centre roll slot (RevealController): every result shows here, small, above the character.
-- Sizes are px at slot scale 1 (scale = viewport / ScaleRef, clamped).
RP.Slot = {
	Size = 112,               -- gem size
	ModelSize = 0.92,         -- 3D model viewport, fraction of the gem
	ScaleRef = { X = 1100, Y = 620 }, ScaleMin = 0.62, ScaleMax = 1.15,
	-- vertical home: just under the top HUD card (HudAnchors, searched in PlayerGui.HUD), clamped
	HudAnchors = { "TopStack", "TopPills", "TopBar" },
	TopGap = 16,              -- px between the HUD card and the slot (the tilted "1 in N" label sits in this gap)
	DefaultTopFrac = 0.11,    -- top of the slot when no HUD card is found (fraction of screen height)
	MinTopFrac = 0.08, MaxTopFrac = 0.26,
	-- gem crystal (hexagon of 3 bars inside a CanvasGroup)
	GemTransparency = 0.18,   -- whole crystal
	GemBody = 0.86,           -- inner body hexagon (rim = the rest)
	GemTable = 0.5,           -- lighter centre facet
	RimLighten = 0.55, TableLighten = 0.3, FacetTransparency = 0.6,
	-- labels
	OddsHeight = 28, OddsTextSize = 26, OddsRotation = -6, OddsFont = "Display",     OddsStroke = 2,
	OddsOffset = -6,          -- px above the gem top (label centre)
	NameHeight = 24, NameTextSize = 20, NameFont = "Display",    NameStroke = 1.5,
	NameOffset = 10,          -- px below the gem bottom (clears the stand)
	TextStrokeColor = Color3.fromHex("0E1016"),
	-- drop (replaces the old pop): the result falls Height x gem size from above in Time (easing in),
	-- lands on the stand at ImpactScale, settles with a HopPx hop over Settle seconds
	Drop = { Height = 0.42, Time = 0.16, FromScale = 0.85, ImpactScale = 1.12, Settle = 0.22, HopPx = 6 },
	-- reel: Count rarer items (up to TierSpread tiers above the result, rarest last) scroll down past the
	-- slot at Spacing x gem, easing out over RevealSeconds x TimeFrac (clamped), then the result lands.
	-- Window: Above / Below x gem around the gem (faded edges), WinWidth x gem wide.
	Reel = {
		Enabled = true, Count = 7, TierSpread = 3, Spacing = 1.25,
		TimeFrac = 0.62, MinTime = 0.45, MaxTime = 2,   -- reel seconds = RevealSeconds x TimeFrac (clamped)
		StartGap = 0.25, LandAt = 0.82, Above = 1.3, Below = 0.45, WinWidth = 2.2, TickSound = true,
		-- casino sounds (user request 2026-12-14): a prize-wheel tick per card (pitch creeps up as the reel slows),
		-- a slot-machine stop on landing; Luck multipliers add a jackpot ping (higher for bigger ones), casino bells
		-- from BellsAt and the full jackpot jingle from JackpotAt (Data.Audio ReelTick/ReelStop/LuckLand/...)
		TickRise = 0.03, BellsAt = 5, JackpotAt = 10, LuckPitchPerDouble = 0.05, LuckMaxPitch = 1.35,
		RimTransparency = 0.1, BodyTransparency = 0.3,  -- passing cards: translucent crystal like the gem
	},

	-- the stand it lands on: a white streak (Width x gem, Thickness px) at Y (fraction of the gem) with a
	-- tier-coloured glow pool; flashes and stretches on landing, Dust motes skid out along it
	Stand = {
		Y = 0.97, Width = 2.4, Thickness = 6, Transparency = 0.05, LandStretch = 1.2, FlashTime = 0.3,
		GlowWidth = 1.25, GlowHeight = 0.3, GlowTransparency = 0.25, Dust = 10, DustTime = 0.45,
	},
	-- (legacy pop numbers, unused since the drop)
	-- pop: PopFrom -> PopOvershoot -> 1 over PopTime, then hold, linger and fade
	PopFrom = 0.7, PopOvershoot = 1.15, PopTime = 0.2, PopUpFraction = 0.55,
	Hold = 0.5,               -- seconds at full size (x RevealSeconds / GameConfig.Reveal.BaseSeconds)
	Linger = 1.8,             -- then stays this long before fading (focus mode keeps it)
	FadeOut = 0.25,
	MinSpeed = 0.35,          -- hold multiplier floor (Roll Speed / Quick Roll)
	-- 3D model camera (orbits gently: idle sway)
	CameraFov = 30, CameraYaw = 28, CameraPitch = 18, CameraPad = 1.05,
	SwayDeg = 14, SwaySpeed = 1.1, BobDeg = 4, BobSpeed = 1.7,
	FloatPx = 3, FloatSpeed = 2.2,  -- gem + model float
	ModelCache = 30,          -- built models kept for reuse
	Ambient = rgb(170, 170, 185), LightColor = rgb(255, 250, 240),
	-- eye candy per tier Order (1 Common .. 10 Infinite)
	SparklesFromOrder = 2,    -- tier particle style (RP.Tiers) around the slot
	SparkleCountMult = 0.55,
	RaysFromOrder = 3,        -- rotating rays behind the gem
	RaysMin = 6, RaysPerOrder = 1, RaysSize = 2.3, RaysSpeed = 30, RaysSpeedPerOrder = 9, RaysTransparency = 0.45,
	GlowRingFromOrder = 4,    -- PlayTierFx rings/sparkles around the slot
	FxScale = 0.4,            -- scale of particles / tier fx around the slot
	EdgeTintFromOrder = 4,    -- brief screen-edge tint
	EdgeTint = 0.55, EdgeTintTime = 0.6, EdgeTintWidth = 0.16,
	ShakeFromOrder = 5,       -- camera shake (Legendary+)
	ShakeBase = 0.25, ShakePerOrder = 0.12, ShakeTime = 0.45,
	GlowModeBoost = 1.5,      -- 1 in 1K+ for the player: more sparkles + rings
	-- rare pulls (1 in 1M+ for the player): the slot zooms to the centre with the build-up, then settles back
	CutsceneY = 0.48, CutsceneScale = 1.9,  -- title clears the top HUD card, tier banner clears the roll bar ZoomTime = 0.35, SettleTime = 0.4,
	CutsceneDim = 0.35,
}

-- Luck multiplier badges (D2): pop large in the slot, burst, then slide into a row left of the slot.
RP.Badges = {
	PopSize = 112,            -- badge size when it pops in the slot (px at slot scale 1)
	RowSize = 64,             -- size in the row
	RowGap = 6, RowGapToSlot = 16, RowYOffset = 0,
	RowMax = 6,               -- more badges merge the two oldest into one (their product)
	PopTime = 0.22, PopOvershoot = 1.18,
	PopHold = 0.32,           -- seconds big in the slot (x RevealSeconds / BaseSeconds)
	SlideTime = 0.28, BumpScale = 1.15,
	FlyTime = 0.26, FlyStagger = 0.05,  -- badges fly into the item that used them
	FlashTime = 0.35,
	Outline = 0.06,           -- dark outline (fraction of the badge size)
	TextSize = 34,
	BurstCount = 12, BurstSize = 26, BurstDistance = 420, BurstTime = 0.9,
	ReconcileAfter = 1.0,     -- row rebuilt from the LuckChain attribute if it stays out of step this long
	Colors = {                -- by multiplier (last one whose At <= value); Rainbow cycles hues
		{ At = 1, Color = Color3.fromHex("58CC6A") },   -- x2 green   (UIKit tokens)
		{ At = 3, Color = Color3.fromHex("4DA3FF") },   -- x3 blue
		{ At = 5, Color = Color3.fromHex("A879FF") },   -- x5 violet
		{ At = 10, Color = Color3.fromHex("FFC53D") },  -- x10 gold
		{ At = 25, Color = Color3.fromHex("4FD8C4") },  -- x25 teal
		{ At = 100, Color = Color3.fromHex("EF4E4E") }, -- x100 red
		{ At = 1000, Color = rgb(255, 255, 255), Rainbow = true },
	},
}

-- Bottom bar (RollController): BAG / ROLL / BUILD on a dark band, Coins + Luck chips above it.
-- Sizes are px before UIKit.hudScale.
RP.Bar = {
	Width = 460, MaxWidthFraction = 0.5,  -- never wider than this fraction of the screen
	BottomOffset = 6,
	ChipHeight = 34, ChipWidth = 100, ChipGap = 6, CenterGap = 12,  -- gap between the Coins and Luck chips
	SlotWidth = 84, SlotHeight = 40,     -- LeftSlot (AUTO) / RightSlot (UPGRADES) at the ends of the chip row
	BandHeight = 86, BandColor = Color3.fromHex("0C0C0E"), BandTransparency = 0.45,
	-- UI theme: glossy colour blocks like the left tiles (icon breaking out of the top, stroked white label)
	BagColor = Color3.fromRGB(200, 126, 52), BuildColor = Color3.fromRGB(58, 130, 220), SmallColor = Color3.fromRGB(104, 106, 120),
	ButtonSize = 70, ButtonX = 0.23,     -- BAG at ButtonX, BUILD at 1 - ButtonX
	EquipBest = { Width = 124, Height = 54 },  -- EQUIP BEST button in the band centre
	ShowRollButton = false,              -- rolls are free and automatic: no ROLL button (2026-12-13)
	SmallSize = 50, SmallX = 0.075,      -- ODDS / FOCUS at the band ends
	LabelSize = 13,
	RollSize = 78, RollY = 30,           -- ROLL hexagon size and centre (px from the band top)
	RollRim = Color3.fromHex("FFC53D"), RollBody = Color3.fromHex("1C1C21"), RollRimOff = Color3.fromHex("3E3E46"),
	RollGlow = Color3.fromHex("FFC53D"), GlowPulse = 2.2, GlowMin = 0.7, GlowMax = 0.88,
	AutoGlow = Color3.fromHex("58CC6A"),
	BadgeColor = Color3.fromHex("EE3A3F"), FreeColor = Color3.fromHex("3FD154"),
	PressGap = 0.3,                      -- seconds between roll requests from the button
	FocusGlyph = "\u{1F441}",
}

-- FOCUS mode ("hide"): HUD hidden, screen dimmed, the slot ~2x bigger in the centre with white wings.
RP.Focus = {
	Y = 0.42, Scale = 2.0, Dim = 0.45, MoveTime = 0.35,
	WingLength = 1.15, WingThickness = 5, WingOffset = 0.95, WingShimmer = 0.06,
	-- ScreenGuis that stay on in focus mode (everything else is turned off and restored after)
	KeepGuis = {
		"RollUI", "RevealUI", "NotifyUI", "AugmentUI", "GameOverScreen", "PhotoUI", "TouchGui", "CoinFlyUI",
		"ShopUI", "Controls", "DebugPanel", "CeremonyUI", "FxHitStop", "FxVignette", "TooltipUI", "LoadingScreen",
		"Freecam", "BubbleChat",
	},
}

return RP
