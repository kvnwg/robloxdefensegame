-- RollPresentation: every timing, chance and look of the roll presentation (Luxury pass 1, Reference pass).
-- Read by Controllers.RevealController (top-centre roll slot, Luck badges, rare-pull build-up and burst,
-- tier styles, near-miss teases) and Controllers.RollController (bottom BAG / ROLL / BUILD bar, FOCUS
-- mode, roll-button glow). Pure data: tune here.
--
-- "Odds" below always means how rare the pull was FOR THE PLAYER: EffectiveOdds = N / Luck
-- (the same number RevealController uses to pick pop / glow / cutscene, GameConfig.Reveal).
local RP = {}
local NEW_TURRETS = require(script.Parent:WaitForChild("GameConfig")).NewTurrets == true

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- Build-up before the burst (screen dims, roll bar glows in the tier color, music ducks, heartbeats).
RP.Buildup = {
	From = 1e3,             -- no build-up below these odds (GameConfig.Reveal.CutsceneAt): smaller pulls stay in the slot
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
	-- home: at the very top of the screen, centred (user request 2026-12-14 "move the roller up so it doesn't cover
	-- so much of the middle"); the wave card sits top-left, so the slot only slides right when it would touch it
	TopY = 4,                 -- px from the screen top to the top of the "1 in N" label
	HudAnchors = { "TopPills" }, -- lobby pills (searched in PlayerGui.HUD): the slot goes under them if shown
	TopGap = 16,              -- px between such an anchor and the slot
	MaxTopFrac = 0.26,
	AvoidLeft = { "TopStack" }, AvoidGap = 14, -- keep the slot group right of these HUD frames
	-- the ticker (user request 2026-12-14 "pop up the rolls that it's rolling past instead of instantly arriving at
	-- the item, ticking sound please"): before a result lands the slot flicks through Ticks other items, each
	-- popping in with a tick (Sound) and a light haptic, slowing down (each gap Growth x the one before, Seconds in
	-- all at normal roll speed; faster with Roll Speed / Quick Roll), then the result blooms in with the ding.
	-- Items are drawn like real rolls at your Luck but flatter (chance ^ Flatten), so rarer ones flash by now and then.
	-- No ticker before a cutscene pull (it has its own build-up) or a result below your skip setting.
	Spin = {
		Enabled = true, Ticks = 9, MinTicks = 5, Seconds = 0.7, Growth = 1.2, Flatten = 0.5,
		PopFrom = 0.82, PopTime = 0.09, Sound = "RollTick", Volume = 1, PitchFrom = 1, PitchTo = 1, -- steady pitch: a falling one whines
		Haptic = "RollTick",
		-- previews come from the slot's rack of drawn views (Slot ViewRack, see RevealController views);
		-- FreshPerSpin new items join it after each spin
		FreshPerSpin = 2,
		MaxExtraTicks = 5, -- extra (slower) ticks while the result's model draws (only at low frame rates)
	},
	HalfWidth = 96,           -- half the slot's width incl. its name line, at scale 1 (for AvoidLeft)
	-- gem crystal (hexagon of 3 bars inside a CanvasGroup)
	GemTransparency = 0.18,   -- whole crystal
	GemBody = 0.86,           -- inner body hexagon (rim = the rest)
	GemTable = 0.5,           -- lighter centre facet
	RimLighten = 0.55, TableLighten = 0.3, FacetTransparency = 0.6,
	-- labels
	OddsHeight = 28, OddsTextSize = 26, OddsRotation = -6, OddsFont = "Display",     OddsStroke = 2,
	OddsOffset = -6,          -- px above the gem top (label centre)
	NameHeight = 24, NameTextSize = 20, NameFont = "Display",    NameStroke = 1.5,
	NameOffset = 6,           -- px below the gem bottom
	TextStrokeColor = Color3.fromHex("0E1016"),
	-- bloom pop (user request 2026-12-14, from the reference recording; replaces the reel): the result appears
	-- in place at From x size, blooms past full size (Overshoot) and settles over Time while the crystal lights
	-- up (FlashFrom) and a soft glow in its tier colour (Glow: Rings stacked discs, Rest x gem, swelling from
	-- From to Peak, then resting at RestAlpha) blooms behind it. The landing ding (Audio ReelStop) plays.
	Bloom = {
		From = 0.7, Overshoot = 1.08, Time = 0.2, FlashFrom = 0.4,
		Glow = { Rings = 6, Rest = 1.55, From = 0.8, Peak = 2.1, Alpha = 0.83, RestAlpha = 0.9, Time = 0.35 },
	},
	BackingDarken = 0.35,     -- the soft disc right behind the gem: the tier colour this much darker

	-- the stand it lands on: a white streak (Width x gem, Thickness px) at Y (fraction of the gem) with a
	-- tier-coloured glow pool; flashes and stretches on landing, Dust motes skid out along it
	Stand = {
		Enabled = false,      -- off since the bloom pop (nothing drops onto it any more)
		Y = 0.97, Width = 2.4, Thickness = 6, Transparency = 0.05, LandStretch = 1.2, FlashTime = 0.3,
		GlowWidth = 1.25, GlowHeight = 0.3, GlowTransparency = 0.25, Dust = 10, DustTime = 0.45,
	},
	-- after the pop: hold, linger and fade
	Hold = 0.5,               -- seconds at full size (x RevealSeconds / GameConfig.Reveal.BaseSeconds)
	Linger = 1.8,             -- then stays this long before fading (focus mode keeps it)
	DiscardDelay = 0.55,      -- a full bag deleted the new roll: it shows this long (x reveal speed), then crumbles away
	FadeOut = 0.25,
	MinSpeed = 0.35,          -- hold multiplier floor (Roll Speed / Quick Roll)
	-- 3D model camera (fixed: a moved camera waits its turn to draw); the model sways as a 2D tilt of its view
	CameraFov = 30, CameraYaw = 28, CameraPitch = 18, CameraPad = 1.05,
	TiltDeg = 5, SwaySpeed = 1.1,
	SwayDelay = 0.3, SwayRamp = 0.6, -- the tilt eases in this long after a model shows
	FloatPx = 3, FloatSpeed = 2.2,  -- gem + model float
	ModelCache = 30,          -- built models kept for reuse
	-- Double Roll's second item (RevealController twinCard): right of the slot, Size of the slot, a beat after it;
	-- dropped below any shown child of these HUD frames it would cover (phones: the Claim button, the gear)
	-- and moved right until its name clears the main item's name by NameGap px
	Twin = { Gap = 26, Y = 6, Size = 0.64, Delay = 0.22, Text = "DOUBLE ROLL", Avoid = { "TopRight", "RightColumn" }, AvoidPad = 4,
		NameGap = 10 },
	-- Roblox draws about one ViewportFrame a frame, in turn over all shown ones (RevealController views):
	ViewRack = 10,            -- views kept in the slot, drawn and ready to show (each one slows every other's turn)
	-- frames in the rack before a view counts as drawn: shown ViewportFrames x ReadyPerView + ReadyMargin
	ReadyPerView = 1.1, ReadyMargin = 6, ReadyMinFrames = 12,
	ViewCache = 30,           -- built views kept outside the gui for reuse (cost nothing, draw again when back)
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

-- Luck multiplier badges (D2), as in the reference recording (user request 2026-12-14): a scalloped clover
-- (8 round bumps around a four-leaf clover, thick dark outline, drop shadow) in the multiplier's colour, with
-- "X2" in a light shade and a heavy dark stroke (RevealController.Clover).
--   * The first badge of a chain bursts in: a big soft glow with faint rays and a big "X2" (Intro) shrinks for
--     Intro.Time, then the badge snaps in. Later badges land LandScale x big where the item was and shrink to
--     Size over LandTime. Every landing scatters little clovers across the screen (Scatter, Distance x the
--     screen diagonal) and plays the casino payout (LuckLand, the KACHING, a step higher for every multiplier
--     stacked in the chain: LuckPitchPerStack up to LuckMaxPitch; bells from BellsAt, the jackpot jingle from JackpotAt).
--   * The newest badge sits in the slot; with the next result it moves left into the row, and the row plus
--     the slot stay centred on screen together (Spacing centre to centre). RowMax+ badges merge the two oldest.
--   * An item uses the chain: it blooms in beside the badges, then (UseDelay) they fly into it, it flashes and
--     the slot slides back to the centre. A rare-pull cutscene pops them away before it zooms in.
RP.Badges = {
	Size = 92,                -- badge size in the row and the slot (px at slot scale 1)
	Spacing = 104,            -- centre to centre in the row, and from the newest badge to the slot
	RowYOffset = 0,
	RowMax = 5,
	LandScale = 1.45, LandTime = 0.25,
	Intro = { Glow = 2.9, Rings = 7, GlowAlpha = 0.8, Rays = 10, TextScale = 1.35, Time = 0.17, PopFrom = 1.15, PopTime = 0.12 },
	SlideTime = 0.2,
	UseDelay = 0.4,           -- an item lands beside the badges, then they fly into it after this long
	FlyTime = 0.26, FlyStagger = 0.05, RecentreTime = 0.25,
	FlashTime = 0.35,
	Outline = 0.09,           -- dark outline (extra diameter, fraction of the badge size)
	TextSize = 44,
	Scatter = { Count = 16, Size = 30, Distance = 0.55, Time = 1.15, Spin = 160 },
	LuckPitchPerStack = 0.08, LuckMaxPitch = 1.6, BellsAt = 5, JackpotAt = 10,
	ReconcileAfter = 1.0,     -- row rebuilt from the LuckChain attribute if it stays out of step this long
	Colors = {                -- by multiplier (last one whose At <= value); Rainbow cycles hues
		{ At = 1, Color = Color3.fromHex("4CC23A") },    -- x2 green (reference)
		{ At = 3, Color = Color3.fromHex("4A84DD") },    -- x3 / x4 blue (reference)
		{ At = 5, Color = Color3.fromHex("9B5CF0") },    -- x5 violet
		{ At = 10, Color = Color3.fromHex("F2B21B") },   -- x10 gold
		{ At = 25, Color = Color3.fromHex("2FC4B0") },   -- x25 teal
		{ At = 100, Color = Color3.fromHex("E8453C") },  -- x100 red
		{ At = 1000, Color = rgb(255, 255, 255), Rainbow = true },
	},
}

-- Bottom bar (RollController): TURRETS / EQUIP BEST / STRUCTURES on a dark band, Coins + Luck chips above it.
-- Sizes are px before UIKit.hudScale.
RP.Bar = {
	Width = 460, MaxWidthFraction = 0.5,  -- never wider than this fraction of the screen
	BottomOffset = 6,
	ChipHeight = 34, ChipWidth = 100, ChipGap = 6, CenterGap = 12,  -- gap between the Coins and Luck chips
	SlotWidth = 84, SlotHeight = 40,     -- LeftSlot (AUTO) / RightSlot (UPGRADES) at the ends of the chip row
	BandHeight = 86, BandColor = Color3.fromHex("0C0C0E"), BandTransparency = 0.45,
	-- UI theme: glossy colour blocks like the left tiles (icon breaking out of the top, stroked white label)
	-- TURRETS / STRUCTURES (user request 2026-12-14, replace BAG / BUILD): each opens the item panel for its kind and
	-- shows a live 3D model of a real item breaking out of the top (UIKit.modelIcon), slowly swaying; a press spins it.
	TurretsColor = Color3.fromRGB(200, 126, 52), StructuresColor = Color3.fromRGB(58, 130, 220), SmallColor = Color3.fromRGB(104, 106, 120),
	-- picked for contrast on their colour (reviews 2026-12-14 and castle/turrets/turrets-button.jpg)
	TurretsModel = NEW_TURRETS and "FrogKing" or "PebbleShooter", StructuresModel = "StoneKeep",
	ModelIcon = { Y = 0.1, Size = 1.3, Yaw = 215, Pitch = 22, Fit = 0.84, Sway = 14, SwaySpeed = 0.7, PressSpin = 360 },
	ButtonSize = 70, ButtonWidth = 80, ButtonX = 0.23, -- TURRETS at ButtonX, STRUCTURES at 1 - ButtonX (80 wide: "STRUCTURES" stays readable on phones)
	EquipBest = { Width = 124, Height = 54 },  -- EQUIP BEST button in the band centre
	ShowRollButton = false,              -- rolls are free and automatic: no ROLL button (2026-12-13)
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

-- Rare-pull cutscenes (D18, docs/design-review/roll-cutscene/BRIEF.md and PLAN.md), played by
-- Controllers.PullCutscene. Times are seconds from the Jam (the ticker stopping dead). Shared.Util.PullMoment
-- turns these into one plan for the server (shield, freeze, knockback, pillar, Auto Roll pause) and the client.
-- Fixed lengths: Roll Speed and Quick Roll never shorten them.
RP.Surge = {
	Jam = {
		Ticks = 4, TickSeconds = 0.075,   -- the ticker before a cutscene pull: this many cards, then it jams
		At = 0, Judder = 3, JudderTime = 0.2, -- px and seconds the stopped card shakes
		SplitPx = 2, SplitTime = 0.1,     -- red / cyan copies of the gem and name
		Saturation = -0.6, Brightness = -0.1, DrainTime = 0.3,
		Sound = "Jam", Haptic = "Jam",
		Muffle = 700, MusicVolume = 0.55, -- the game's music: low-pass Hz and volume
	},
	LiftAt = 0.35, LiftTime = 0.35, LiftScale = 2.2, LiftY = 0.46, LiftSound = "LiftWhoosh",
	Letterbox = 0.08, Vignette = 0.55, Fov = -8, FovTime = 0.35,
	ClimbAt = 0.70,
	Beats = { 0.70, 1.25, 1.75, 2.20 }, -- heartbeats (gaps 0.55, 0.5, 0.45, then 0.4 to the held breath)
	-- odds counter, one step per beat: it climbs to the item's own odds at no Luck (PullCutscene CounterPlan), on a log
	-- scale from 1 in 2 with these weights; the fixed texts are only the fallback for a result without odds
	CounterSteps = { 0, 0.48, 0.81, 1 },
	Counter = { "1 in 2", "1 in 40", "1 in 300", "1 in 1,000+" },
	CounterScramble = 3,                -- last digits that scramble on the final step
	OrbSize = 150, OrbPunch = 0.12, RingSize = 3.2, RingTime = 0.55, BeatDim = 0.18, BeatFovKick = 1.5,
	ClimbDim = 0.45,                    -- screen darkness during the climb (0..1)
	BeatDimStep = 0.07,                 -- each beat leaves the screen this much darker
	OrbGrow = 0.08,                     -- each beat leaves the orb this much bigger (x its size)
	GlowGrow = 0.45,                    -- and its glow (x the orb size)
	Charge = { Rate = { 10, 16, 26, 40 }, Radius = 1.8, Time = 0.38, Size = 9 }, -- sparks a second streaming into the orb, by beat
	WorldVolume = 0.35,                 -- the game's own sounds during the climb
	HeartSound = "CsHeartbeat", HeartVolumes = { 0.7, 0.85, 1, 1.2 }, Riser = "CsRiser",
	HoldAt = 2.60, HoldTime = 0.3, HoldDim = 0.9,
	BreakAt = 2.90,
	Break = {
		Shards = 60, BigShards = 5, Distance = 0.75, Time = 0.9, Rays = 12, RaySpeed = 18,
		Tint = 0.5,                     -- the tier-colour flash starts this transparent (under the shards)
		ShowDim = 0.62,                 -- screen darkness behind the Showcase
		RingTime = 0.55, Shake = 1.4, ShakeTime = 0.45, FovKick = 6, FovBack = 0.6,
		Saturation = 0.25, SatTime = 0.6,
		Sounds = { "BigBoom", "ChoirSwell" }, Haptic = "Burst",
	},
	ShowAt = 3.15,
	Show = {
		ModelHeight = 0.38,             -- of the screen height
		RiseTime = 0.35, SpinTime = 0.55, TurnSpeed = 25, -- one fast spin, then degrees a second
		Ribbon = "HUGE PULL!", RibbonAt = 0.0, LetterGap = 0.025, LetterDrop = 26, LetterTime = 0.12,
		NameAt = 0.12, TierAt = 0.45, OddsAt = 0.55, ChipsAt = 0.72, OddsRotation = -10,
		ThudSound = "LetterThud", StampSound = "Stamp",
		NameSize = 52, TierSize = 26, OddsSize = 40, RibbonSize = 46,
	},
	ReturnAt = 4.15, ReturnTime = 0.45, StarSound = "StarWhoosh", HudStagger = 0.05,
	Length = 4.6,
	SkipFrom = 1.0,                     -- tap to skip from here: straight to the Break, then a short Showcase
	SkipShow = 0.6,                     -- the short Showcase after a skip (Break + this + Return ~ 1.2 s)
	LowFx = 0.5,                        -- Performance on: counts x this
}

RP.Cataclysm = {
	-- 0 .. FractureAt plays the SURGE's Jam, Lift-off and Climb unchanged (The Lie)
	FractureAt = 2.60, FractureTime = 0.5, FreezeTime = 0.15,
	Counter = "1 in 10,000+", -- fallback only: the roll carries the counter on to the item's own odds (CounterPlan)
	-- the cracks (FxImages Fissure): three growth stages snap in at CrackStages s after the Fracture, each with a punch
	-- (scale), a flare of the glow (from CrackSnapGlow transparency) and a knock; CrackGlow / CrackCore = their
	-- transparency at rest; CrackFlare on a ritual beat. (CrackBranches was the old drawn cracks' spoke count, until 2026-12-19.)
	CrackStages = { 0, 0.07, 0.15 }, CrackPunch = 1.06, CrackGlow = 0.3, CrackCore = 0, CrackFlare = 0.15, CrackSnapGlow = 0.4,
	Knocks = { 0, 0.12 },
	TapeStop = 0.6,                     -- the music slides to nothing over this, then is silent
	BlackoutAt = 3.10, BlackoutDim = 0.94,
	RitualAt = 3.60,
	Ritual = { MinSeconds = 2.4, MaxSeconds = 5, MinBeats = 5, MaxBeats = 8, BeatAccel = 0.82, MaxTeases = 3 },
	MaxAt = 1e9,                        -- the CATACLYSM grows (log scale) from MegaAt up to these odds
	Camera = { Back = 34, Up = 26, Orbit = 9, KickCloser = 0.06, WhipTime = 0.45, Fov = 62 }, -- studs, deg/s
	Rings = { Radii = { 9, 15, 21 }, Segments = 36, Width = 1.2, Gap = 0.12, Height = 0.35, DrawTime = 0.35, Spin = { 18, -12, 8 } },
	Pillar = { Width = 6, Height = 420, Glow = 14, FlareWidth = 1.5, LowFx = false },
	ImplodeAt = -0.5,                   -- seconds before the Shatter
	ShatterTime = 0.3,
	Shatter = { Shards = 30, Shake = 2.2, ShakeTime = 0.7, FovKick = 10, Dome = 320, DomeTime = 1.4,
		Tint = 0.5,
		-- the glass (FxImages Shards, 2026-12-19; until then flat dark panes): Glass pieces burst from the cracks, Size px
		-- (min, max), flying Speed px/s (min, max) out and Lift up, falling with Gravity, growing Grow x a second (towards
		-- the camera), gone after Life s; the cracks blow out by CrackBlow and fade over CrackFade
		Glass = 34, GlassSize = { 46, 150 }, Speed = { 420, 1250 }, Lift = 220, Gravity = 1500, Grow = 0.9, Life = 0.95,
		CrackBlow = 1.3, CrackFade = 0.22,
		Sounds = { "BigBoom", "BigBoomMid", "GlassShatter", "ChoirSwell" }, Haptic = "BigPull" },
	CoronationTime = 1.9,
	Coronation = { Scale = 3, Height = 14, BuildTime = 0.8, Turn = 20, HaloParts = 28, Sparkles = 10,
		CamRadius = 1.35, CamLow = -0.25, CamArc = 50, Confetti = 70,
		Band = 0.42, BandDim = 0.55,     -- dark band behind the text at the bottom (of the screen height, darkness)
		PillarWidth = 0.12 },            -- the light column thins to this behind the giant (x its width)
	ReturnTime = 0.6, TapeStart = 0.8,
	DimRitual = 0.42,                   -- screen darkness while the world shows (the ritual)
	RitualOrbScale = 0.72,              -- the orb shrinks to this up top while the world shows
	RitualCracks = 0.82,                -- the screen cracks fade by this much when the world shows
	RitualSaturation = -0.1,            -- colour comes back for the ritual, so the light reads
}

-- Effect images for the cutscenes and the bag catch (user 2026-12-19: the line cracks, the stroke rings, the dark
-- shatter panes and the bag splash "looked super cheap"). Drawn for this game by tools/vfx/texgen.py (assets/vfx,
-- review docs/design-review/roll-cutscene/textures/), uploaded 2026-12-19. White on transparent: tint with ImageColor3.
-- Ring: the rim sits at RingRim of the image's half-width. Fissure n / FissureGlow n: the crack's three growth stages
-- (core and glow); stage n reaches FissureReach[n] of the image's half-width. Shards: a 2 x 2 sheet of glass pieces.
RP.FxImages = {
	Ring = "rbxassetid://72138305722295", RingRim = 0.88,
	Glow = "rbxassetid://91650789706049",
	Glint = "rbxassetid://126852492026710",
	Shards = "rbxassetid://79589290207731", ShardsCells = 2,
	Fissure = { "rbxassetid://74944941449201", "rbxassetid://92989529734474", "rbxassetid://128091444488811" },
	FissureGlow = { "rbxassetid://102721113235303", "rbxassetid://93756326980945", "rbxassetid://118749944886446" },
	FissureReach = { 0.3, 0.64, 1 },
}

-- The last beat of both cutscenes (Controllers.BagCatch): the item flies into its bag button (TURRETS / STRUCTURES)
-- and the button catches it. User 2026-12-18: the old landing was "a freeze frame of a bunch of lines" (random
-- shards whose tweens the cutscene's cleanup cancelled 0.12 s after they started). Pixel sizes are at HUD scale 1.
RP.BagCatch = {
	Seconds = 0.5,                      -- the flight (speeds up into the button)
	Ease = 2.2,                         -- progress = time ^ Ease: a soft lift-off, a fast arrival
	Swing = 0.22, Lift = 0.16,          -- the path bows away from the button's side and up, x the flight's length
	-- the SURGE's item picture: it shrinks to LandSize x the button's longer side, tilts up to ViewTilt degrees on the
	-- way, in a glow ViewHalo x its size. The star (no picture): px of its glow (Halo), white core (Core) and four-point
	-- glint (Glint, turning GlintSpin degrees a second). Until 2026-12-19 a white dot with a white ribbon trail.
	LandSize = 0.6, ViewHalo = 1.25, ViewTilt = -14,
	Halo = 150, Core = 46, Glint = 96, GlintSpin = 220,
	-- the trail: a glint left behind every Every s (twice as far apart on Performance), Size px, shrinking, falling
	-- Fall px and fading over Life s, Jitter px off the path
	Trail = { Every = 0.028, Size = 28, Life = 0.4, Jitter = 16, Fall = 18 },
	Catch = {
		Dip = 0.86, DipTime = 0.05,     -- the button's scale on impact
		Pop = 1.1, PopTime = 0.09,      -- then past full size
		SettleTime = 0.32,              -- and back (Back easing)
		-- a band of light sweeps across its face: ShineWidth of the button wide, Shine at its brightest (a white
		-- face flash until 2026-12-19: the button looked pale)
		ShineTime = 0.38, ShineWidth = 0.5, Shine = 0.8,
		Glow = 3.2, GlowTime = 0.6,     -- the light burst behind it: x the button's longer side, fade
		Star = 2.8, StarTime = 0.5,     -- the four-point shine behind it, opening and turning
		-- the impact: a white four-point flash over the button, Flash x its longer side, gone in FlashTime
		Flash = 1.7, FlashTime = 0.24,
		Ring = 64, RingTime = 0.45,     -- the shockwave of light (FxImages.Ring) opens this many px past the button
		-- glints (FxImages.Glint) round it (Low: half): out SparkReach px at full SparkSize, then they fall SparkFall px
		-- and shrink
		Sparks = 9, SparkSize = 34, SparkReach = 58, SparkTime = 0.55, SparkFall = 18,
		Badge = 1.45, BadgeTime = 0.35, -- the count badge's punch
		-- "+1" in the tier's colours pops out of the button and rises past its top (the tier name in a pill until
		-- 2026-12-19); Height px, From = its start above the button's centre (x the button's height), Left = how far left
		-- of the centre (x the button's width), clear of the count badge on its top-right corner
		Tag = { On = true, Text = "+1", Height = 40, From = 0.1, Left = 0.12, Rise = 40, In = 0.2, Hold = 0.3, Fade = 0.22 },
		Sound = "BagCatch", Haptic = "Light",
	},
	DisplayOrder = 45,                  -- BagCatchUI (the flight), over the roll bar and a cutscene's last frames
}

-- Ribbon over the item, by odds for the player (the last one whose At <= odds)
RP.Banners = {
	{ At = 1e3, Text = "HUGE PULL!" },
	{ At = 1e4, Text = "INSANE PULL!" },
	{ At = 1e6, Text = "UNREAL PULL!" },
	{ At = 1e9, Text = "GODLY PULL!" },
}

return RP
