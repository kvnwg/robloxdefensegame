-- UI: tunables for UI polish (Luxury pass 4) and the coin fly (Luxury pass 3). Read by UIKit,
-- NotifyController, CoinFlyController, RollController and the ReplicatedFirst LoadingScreen.
local UI = {}

-- 3D model icons (UIKit.modelIcon: roll bar TURRETS / STRUCTURES, headers). Roblox draws about one
-- ViewportFrame a frame, in turn over all shown ones (2026-12-15), so a camera that turns every frame only updates
-- once a round. The icons' cameras stay put: the sway is a 2D tilt (Sway x TiltPerSway degrees) and a press is a
-- springy wiggle.
UI.ModelIcon = { TiltPerSway = 0.3, KickDeg = 16, KickSpeed = 30, KickDamp = 5, KickSeconds = 0.7 }

-- Number tweens (UIKit.tweenNumber / UIKit.numberTo): counters ease to new values instead of jumping.
UI.NumberTween = {
	Seconds = 0.45, -- normal change
	MaxSeconds = 0.9, -- big changes (many magnitudes) take a bit longer
	PerMagnitude = 0.12, -- extra seconds per power of 10 between old and new value
	LogRatio = 50, -- if new/old differ by more than this, interpolate in log space (smooth over magnitudes)
	PunchScale = 1.12, -- counter label bump when it goes up (1 = off)
	PunchSeconds = 0.18,
}

-- Rarity frames on item cards (UIKit.rarityFrame): UIStroke in the tier color; animated gradient
-- border from AnimatedFromOrder (Rarities Order; 6 = Mythic) and a rainbow one for Rainbow tiers (Infinite).
UI.RarityFrame = {
	Thickness = { 2, 2, 2, 2.5, 2.5, 3, 3, 3.5, 3.5, 4 }, -- by tier Order (Common .. Infinite)
	AnimatedFromOrder = 6,
	RotateSpeed = 120, -- degrees per second
	RainbowRotateSpeed = 180,
	Highlight = 0.65, -- how far the moving highlight lerps the tier color to white
}

-- Rarity text (client RarityText, user request 2026-12-14: "different rarities should have different colours, at a
-- certain point the rarity text should have some sort of glowing animation or a smoky animation"). Every tier has its
-- own colour ramp; from Epic up the text comes alive, more with every tier:
--   Colors   gradient across the text (Animate: "Shine" a white band sweeps through, "Drift" the ramp slides,
--            "Rainbow" the full hue wheel turns)
--   Glow     halo behind the text (0-1), Pulse = halo breathing (seconds per breath, 0 = steady)
--   Sparkles twinkling stars around the text, Embers rising sparks, Smoke soft wisps rising behind it,
--   Glitch   the text jolts sideways with a red/cyan split now and then
-- "Full" effects (halo, stars, embers, smoke, glitch) are drawn only where a label asks for them (big headers, the
-- roll reel, labels in the lobby); list rows get the colour ramp and its animation only.
UI.RarityText = {
	Stroke = Color3.fromRGB(14, 12, 22),
	ShineSeconds = 2.4,     -- one sweep of the white band
	DriftSeconds = 5,       -- one slide of a drifting ramp
	RainbowSeconds = 4,     -- one turn of the hue wheel
	SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
	SparkTexture = "rbxasset://textures/particles/sparkles_main.dds",
	GlitchEvery = { 2.2, 4.5 }, -- seconds between jolts
	GlowLayers = { 0.06, 0.13 }, -- rim light hugging the letters: stroke widths as a fraction of the text height
	GlowLayerAlpha = 0.4,  -- opacity of each rim layer at Glow = 1
	HaloAlpha = 0.85,      -- the soft field of light behind the word at Glow = 1 (opacity where all its rings overlap)
	HaloRings = 10,        -- stacked ellipses that make the soft falloff
	SmokeAlpha = 0.6,      -- smoke wisps at their thickest
	MinFxHalfHeight = 16,  -- halo, smoke and stars are sized for at least this half height (px), so small text glows too
	Tiers = {
		Common    = { Colors = { "d8d8d8", "aeb2b8" } },
		Uncommon  = { Colors = { "7dff8a", "34c94a" } },
		Rare      = { Colors = { "7cc2ff", "2f7df5" } },
		Epic      = { Colors = { "e1a2ff", "a64dff", "7a2cf0" }, Glow = 0.5, Pulse = 2.4 },
		Legendary = { Colors = { "fff0a0", "ffc531", "ff8a1c" }, Animate = "Shine", Glow = 0.75, Pulse = 2, Sparkles = 3 },
		Mythic    = { Colors = { "ffb0c4", "ff3f6c", "c3123f" }, Animate = "Shine", Glow = 0.85, Pulse = 1.2, Embers = 10 },
		Divine    = { Colors = { "ffffff", "fffbe6", "ffe58a" }, Animate = "Shine", Glow = 0.85, Pulse = 1.8, Sparkles = 7 },
		Celestial = { Colors = { "e8fdff", "8ef0ff", "5a9dff", "b58bff" }, Animate = "Drift", Glow = 0.7, Pulse = 2.2, Sparkles = 7 },
		Cosmic    = { Colors = { "ff7ad9", "9b5cff", "3d4bff", "39d5ff" }, Animate = "Drift", Glow = 0.8, Pulse = 1.6, Sparkles = 6, Smoke = 7 },
		Infinite  = { Animate = "Rainbow", Glow = 0.9, Pulse = 1.1, Sparkles = 7, Smoke = 8, Glitch = true },
	},
}

-- Toasts (NotifyController): stacked top-right, slide in from the right, tap to dismiss.
UI.Toasts = {
	-- No pop-up notifications (user 2026-12-18, "no more notifications taht pop up. we'll do all that stuff when we make thje
	-- tutorial so they understand"): false drops every toast (NotifyController.Toast; a call with opts.Force still shows)
	-- and Banners = false the explaining text banners (weather, night and day, second wind, revived; BannerController).
	-- The WAVE banner, the boss card, the cutscenes, the potion flash and the KEEP ROLLING tag are not notifications and stay.
	-- In Studio every one held back is printed to the Output once per LogEvery seconds. Other players' big pulls
	-- (Remotes.Announce "BigPull") become a line in the chat instead (ChatPulls).
	Enabled = false,
	Banners = false,
	ChatPulls = true,
	ChatPullColor = Color3.fromRGB(255, 204, 64),
	LogEvery = 5,
	Max = 4, -- on screen at once
	MaxSmallScreen = 3, -- viewport shorter than SmallScreenHeight
	SmallScreenHeight = 500,
	Width = 280,
	RightClear = 96, -- px kept free on the right for the HUD offer / Lucky Spin column
	-- the stack drops below the roll result slot when they would overlap (phones)
	SlotHalfWidth = 1.1, -- x the slot's width each side of its centre (room for the item name)
	SlotGap = 8,
	SlotMemory = 4, -- seconds the slot's spot stays reserved after it hides
	Height = 44,
	GoldHeight = 52,
	Gap = 6,
	SlideSeconds = 0.32,
	Seconds = 3, -- default time on screen
	ErrorSeconds = 2.5,
	GoldSeconds = 5,
	-- While an open menu lies under the stack (phones), toasts wait until it closes, so none covers its buttons
	-- (NotifyController). A toast within MenuReplySeconds of your own tap answers it and shows; held ones older than
	-- HeldMaxAge are dropped when they are let out, HeldMax at most are kept (the newest).
	MenuReplySeconds = 1.5,
	HeldMaxAge = 30,
	HeldMax = 3,
	-- kind -> look. Icon = Data.Icons key.
	Kinds = {
		info = { Color = Color3.fromRGB(150, 170, 255), Icon = "Star" },
		success = { Color = Color3.fromRGB(120, 230, 110), Icon = "Star" },
		error = { Color = Color3.fromRGB(238, 78, 92), Icon = "Warning" },
		coins = { Color = Color3.fromRGB(255, 204, 64), Icon = "Coin" },
		index = { Color = Color3.fromRGB(110, 200, 255), Icon = "Index" },
		checkpoint = { Color = Color3.fromRGB(110, 230, 200), Icon = "Trophy" },
		trophy = { Color = Color3.fromRGB(255, 204, 64), Icon = "Trophy" },
		rebirth = { Color = Color3.fromRGB(200, 140, 255), Icon = "Rebirth" },
		gift = { Color = Color3.fromRGB(255, 120, 130), Icon = "Daily" },
		boost = { Color = Color3.fromRGB(120, 230, 110), Icon = "PotionLuck" },
		gold = { Color = Color3.fromRGB(255, 204, 64), Icon = "Trophy", Gold = true },
	},
	-- Server Notify texts -> kind (Lua patterns, first match wins; otherwise the Notify kind is used)
	Patterns = {
		{ "^%+.-Coins", "coins" },
		{ "^Checkpoint saved", "checkpoint" },
		{ "^Sold ", "coins" },
		{ "^Index complete", "index" },
		{ "^World cleared", "trophy" },
		{ "^You cleared the final world", "trophy" },
		{ "^Rebirth", "rebirth" },
	},
}

-- Coins flying from a kill into the Coin counter (CoinFlyController).
UI.CoinFly = {
	Min = 3, Max = 9, -- coins per kill (more for bigger rewards)
	Pool = 40, -- max coins on screen
	Size = 30, -- px
	BurstRadius = { 26, 60 }, -- px, pop-out distance around the kill
	PopSeconds = 0.2,
	FlySeconds = 0.55,
	Stagger = 0.045, -- between coins
	Arc = 0.35, -- curve strength (fraction of the distance)
	Spin = 540, -- degrees per second
	EndScale = 0.6,
	ChipPunch = 1.12, -- coin chip bump on landing
}

-- Loading screen (ReplicatedFirst.LoadingScreen)
UI.Loading = {
	MaxSeconds = 15, -- never block longer than this
	MinSeconds = 1.2, -- show at least this long (no flash)
	-- Once the profile and HUD are ready and your character stands in the world, the screen stays up while the
	-- world renders behind it (user report 2026-12-15, "lobby light up is so delayed": the lobby's lights popped
	-- on a few seconds after the screen left, while Roblox raised its automatic graphics quality and lit the scene).
	-- It leaves after SettleSeconds once frames run steady (SteadyFrames in a row under SteadyFrameMs), and after
	-- SettleMaxSeconds at the latest.
	SettleSeconds = 2.5,
	SettleMaxSeconds = 5,
	SteadyFrames = 20,
	SteadyFrameMs = 40,
	TipSeconds = 5,
	-- redesign 2026-12-15 (docs/design-review/loading-screen): the lobby's night sky, a real 3D pair of dice over the
	-- wordmark, a thin progress line; then the sky lifts off the real world and the camera glides into yours
	TitleTop = "ROLL A",
	TitleMain = "DEFENSE",
	Tagline = "ROLL  ·  BUILD  ·  DEFEND",
	RollEvery = 2.8, -- seconds between dice rolls (each lands on a six)
	RollSeconds = 0.8,
	Reveal = {
		Seconds = 2.4, -- the glide from the establishing shot into your own camera
		HoldSeconds = 0.3, -- the establishing shot is drawn behind the sky this long before it lifts
		SkyFade = 0.6,
		LogoFade = 0.75,
		Fov = 50, -- the establishing shot's field of view (eases to yours)
		Lift = 4, -- studs the path bows upward mid-glide
		SkipSeconds = 0.4, -- a tap, click or key cuts the glide to this
		GuisAt = 0.9, -- the HUD and the other guis come back at this point of the glide
		-- the lobby's establishing shot (spawn grove behind, fountain, Dice Shop, Item Index and portals in view);
		-- used when your character is within Near studs of From and the server is not a run server
		Lobby = { From = Vector3.new(0, 128, 1838), Look = Vector3.new(0, 74, 1675), Near = 320 },
		-- elsewhere (run servers): a crane shot this far behind, above and beside your character, looking ahead of it
		Behind = 60, Up = 44, Side = 12, Ahead = 30,
	},
}

UI.Tips = {
	"Luck divides the odds: with x100 Luck, a 1 in 1K item is about 1 in 10.",
	"Luck multipliers chain! x2 then x3 means x6 Luck on your next roll.",
	"Keep chaining multipliers before you land an item to hit really rare pulls.",
	"Place up to 3 turrets (more with rebirths). Swap old ones for rarer rolls.",
	"Walls, bells and spiked rings pull enemies away from you. Use them to buy time.",
	"Mount turrets on fortress room roofs and walls for extra coverage.",
	"Every 10th wave is a boss. Afterwards you pick 1 of 3 augments.",
	"Solo runs save a checkpoint every 25 waves. Continue later from the lobby.",
	"Clear wave 100 to unlock the next world. There are 8 worlds to conquer.",
	"Each world has its own weather. Shelter in fortress rooms when storms hit.",
	"Better dice multiply your Luck permanently. Buy them with Coins in the Dice Shop.",
	"Mutations multiply stats: Golden x2, Rainbow x3, Shadow x5, Void x10.",
	"Coins are yours to keep: every monster pays some, bosses pay a bounty. Spend them on Dice and Upgrades.",
	"Tap Stats on the left during a run to see your Luck, Coins, kills and strongest turret.",
	"Auto Roll is free: tap AUTO by the roll bar to pause or resume it.",
	"You roll while a wave is fought. Before wave 1, the First Round Buff gives you a stack of rolls.",
}
-- with the castle on (GameConfig.Castle.On) these stand in their place; ComboTip is one more with GameConfig.Combos
UI.CastleTips = {
	[5] = "Bells and spiked rings pull enemies away from you. Use them to buy time.",
	[6] = "Walls, gates, rooms, towers and bridges are free: build your own castle. Turrets go on top of it and on its sides.",
	[10] = "Each world has its own weather. Wait out a storm inside a room of your castle.",
}
UI.ComboTip = "Some rooms you roll work with turrets: a Kitchen feeds the goat beside it, a Forge makes heavy things red hot."

-- Photo mode (PhotoModeController, Luxury pass 6): a PHOTO button shows after a Legendary or rarer pull
-- (and in Settings). Photo mode hides all UI, freezes the character and gives a free orbit camera.
UI.PhotoMode = {
	MinTierOrder = 5,      -- Rarities Order: 5 = Legendary and rarer show the PHOTO button
	ButtonSeconds = 8,     -- how long the button stays after the reveal
	ButtonDelay = 0.6,     -- extra wait after the reveal build-up ends
	MoveSpeed = 28,        -- studs/s (WASD / left stick / two-finger drag)
	FastMultiplier = 2.5,  -- holding Shift
	VerticalSpeed = 18,    -- Q / E (down / up)
	LookSensitivity = 0.3, -- degrees per pixel (mouse drag / one-finger drag)
	GamepadLook = 140,     -- degrees per second at full right stick
	StartDistance = 14,    -- camera distance from the focus point when photo mode opens
	MinDistance = 3, MaxDistance = 70,
	WheelStep = 3,         -- studs per mouse wheel notch
	PinchSpeed = 30,       -- studs per unit of pinch scale
	MaxRange = 220,        -- the focus point stays within this many studs of the character
	MinPitch = -85, MaxPitch = 60,
	-- ColorCorrection presets (cycled with the FILTER button / F / gamepad X)
	Filters = {
		{ Name = "Natural" },
		{ Name = "Vivid", Saturation = 0.35, Contrast = 0.12, Brightness = 0.02 },
		{ Name = "Warm", Saturation = 0.1, Contrast = 0.05, TintColor = Color3.fromRGB(255, 232, 205) },
		{ Name = "Cool", Saturation = 0.05, Contrast = 0.08, TintColor = Color3.fromRGB(205, 225, 255) },
		{ Name = "Dream", Saturation = 0.2, Brightness = 0.06, Contrast = -0.05, TintColor = Color3.fromRGB(255, 215, 245) },
		{ Name = "Noir", Saturation = -1, Contrast = 0.25 },
	},
}

-- Item Index panel (Controllers.IndexPanel, reference pass): blue-header window with a 4-column grid of
-- live 3D item tiles that sway and bob, mutation tabs on the left, filter buttons on the right.
UI.Index = {
	PanelWidth = 520, PanelHeight = 410, -- px before fit scaling
	HeaderHeight = 54,
	Columns = 4,
	TileGap = 8,
	Padding = 10,
	SectionHeaderHeight = 26,
	TileBorder = 3, -- rarity border thickness (px)
	TileColor = Color3.fromHex("1C1C21"),
	PanelColor = Color3.fromHex("2B2B30"),
	HeaderColor = Color3.fromHex("2E80F0"), -- drawn by PanelKit.header (Theme.Headers.Index)
	CloseColor = Color3.fromHex("E3242B"),
	SideGap = 10, -- between the panel and the tab / filter columns
	TabWidth = 112, TabHeight = 40, TabGap = 8,
	NoneTabColor = Color3.fromHex("B4ADA2"),
	-- the active mutation tab's colour (HUD restyle round 2: idle tabs are Theme.Tab.Idle grey); others use the mutation's
	TabActive = { None = Color3.fromRGB(46, 128, 240), Shadow = Color3.fromRGB(104, 92, 150) },
	FilterSize = 54, FilterGap = 8,
	MinScale = 0.6, MaxScale = 1,
	ScreenFill = 0.94, -- fraction of the screen the whole layout may use
	StackBelowAspect = 1.25, -- viewport width/height below this: tabs + filters go above the panel
	-- 3D tile animation (one shared RenderStepped loop, visible tiles only). The camera stays at rest (a moved
	-- camera waits its turn to draw, see UI.ModelIcon): the view tilts SwayDegrees x TiltPerSway, bobs and breathes in 2D.
	BaseYaw = 28, Pitch = 16, -- degrees: 3/4 view from slightly above
	SwayDegrees = 15, TiltPerSway = 0.3, SwaySpeed = 0.55, -- radians/s of the sway sine
	BobFraction = 0.035, BobSpeed = 1.3, -- bob height as a fraction of the tile
	BreatheFraction = 0.03, BreatheSpeed = 0.9, -- slow zoom in/out
	Fov = 35, FitPadding = 0.9, -- camera distance factor on the sphere fit (lower = bigger model)
	BuildsPerFrame = 2, -- lazy model builds per frame as tiles scroll into view
	SilhouetteColor = Color3.fromHex("141417"),
	Ambient = Color3.fromRGB(150, 150, 165),
	LightDirection = Vector3.new(-1, -1.6, -0.8),
	MutationTint = 0.28, -- tile background lerp toward the mutation color
	-- HUD restyle round 2 (the reference colours every index tile by rarity): a tile is a stage in its tier colour like
	-- the bag cards (Bag.StageTint), darkened this much at its top / bottom; items you haven't rolled are darker
	TileStage = { Have = { 0.38, 0.8 }, Missing = { 0.62, 0.86 }, RainbowValue = { 0.62, 0.4 } },
	SelectedScale = 1.08,
	TooltipWidth = 260, -- (230 until 2026-12-17: a launch pad's or a bell's longest line didn't fit on one row)
	TooltipStatSize = 14, TooltipStatMin = 11, -- the tooltip's stat lines: all one size, smaller when a long one needs it
	TooltipSlide = 18, TooltipSeconds = 0.16,
}

-- Reference-pass HUD (HUDController, ProgressMenuController, DailyPanel, SettingsPanel). Sizes are px at
-- hudScale 1 (UIKit.hudScale scales them down on phones).
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
UI.Hud = {
	-- bottom-left Coins block (D17; was Cash): big gold Coins with a coin icon and a Luck line, outside runs only (in a
	-- run the roll bar's Coin chip shows them). Moves to the top-left above the left tiles on touch.
	Coins = {
		TextSize = 44, Color = rgb(255, 214, 70), Stroke = Color3.fromHex("1A1206"), StrokeThickness = 2,
		IconSize = 46, IconGap = 6,
		SubSize = 15, SubColor = Color3.fromHex("B4ADA2"), Width = 260, Height = 52, SubHeight = 20,
	},
	-- left column of glossy tiles
	Tiles = {
		Size = 66, Gap = 8, Columns = 2, TouchColumns = 3, -- 66 since the HUD restyle round 2 (60 read small on desktop)
		CenterY = 0.46, -- PC: rail centred at this height
		-- touch: the rail (and the Coins block) slide off the left edge while a menu is open, because on phones the
		-- menus reach over it (HUD restyle round 3: the Index tabs covered the tiles); PC menus clear it, so it stays
		AwaySeconds = 0.14, BackSeconds = 0.22, AwayPad = 16,
		ShineEvery = { 4, 7 }, ShineSeconds = 0.7, -- idle shine sweep (random gap per tile)
		BounceScale = 1.12, BounceSeconds = 0.35, -- when a red ! dot appears
		-- feel pass (reference): saturated glossy tile per function, thick dark outline, faint checker, a gloss
		-- band on the top half, a big icon breaking out of the top edge; Shop is an animated rainbow.
		Colors = { -- top / bottom gradient per tile (picked so each tile's icon pops)
			Shop = "Rainbow",
			RunStats = { rgb(255, 214, 70), rgb(226, 138, 12) },
			Rebirth = { rgb(255, 92, 102), rgb(200, 24, 52) },
			Index = { rgb(92, 178, 255), rgb(30, 92, 225) },
			Dice = { rgb(190, 120, 255), rgb(110, 46, 220) },
			Upgrades = { rgb(120, 230, 96), rgb(32, 150, 60) },
			Quests = { rgb(70, 220, 220), rgb(16, 136, 168) },
			Spin = { rgb(255, 176, 64), rgb(234, 96, 20) },
			Boosts = { rgb(255, 128, 196), rgb(214, 46, 132) },
		},
		Rainbow = { rgb(255, 70, 90), rgb(255, 170, 40), rgb(250, 235, 60), rgb(60, 220, 110), rgb(50, 170, 255), rgb(170, 90, 255), rgb(255, 70, 160) },
		RainbowSpin = 50, -- rainbow gradient turns this many degrees per second (a slide would show a seam)
		Outline = rgb(14, 16, 26), OutlineThickness = 2.5, Radius = 10, Checker = 0.9, Gloss = 0.8,
		BadgeHalo = { Seconds = 1.3, Grow = 0.9 }, -- red ! badge: a halo ring that swells and fades
		-- icon motion (user 2026-12-16: "the spin icon for the menu should have the sparkles popping out. the quests
		-- should have a shine on the gold. the upgrades section should have the up pointer moving up and down"):
		-- each icon has its own motion (TileIconMotion). Loop: Bob (rises Px and back), Float (Px up and down + Tilt
		-- degrees), Sway (Deg back and forth). Spawn: sparkles or bubbles popping out every Every seconds. Accent
		-- (Wiggle / Twirl / Hop / Slosh): the tiles take turns, one starts every AccentEvery seconds. Shine: a white
		-- band over Region (centre and size as fractions of the square picture) every Every seconds.
		IconMotion = {
			AccentEvery = 1.4,
			Tiles = {
				Upgrades = { Loop = "Bob", Px = 5, Seconds = 1.1 },
				Rebirth = { Loop = "Float", Px = 2.5, Seconds = 2.6, Tilt = 4 },
				Index = { Loop = "Sway", Deg = 6, Seconds = 3.4 },
				Spin = { Loop = "Sway", Deg = 5, Seconds = 4.2,
					-- bursts of 2-4 stars that pop out of the orb's edge past the tile (review round 1: single 8-15 px ones
					-- were specks), each with a soft glow dot behind it
					Spawn = { Kind = "Sparkle", Every = { 0.45, 0.9 }, Burst = { 2, 4 }, Size = { 13, 21 }, From = 0.75, Dist = { 14, 26 },
						Seconds = 0.7, Glow = 0.55, ZIndex = 9,
						Colors = { rgb(255, 255, 255), rgb(255, 240, 150), rgb(255, 150, 220), rgb(140, 230, 255) } } },
				-- a wide band and a thin one behind it over the whole cup (review round 1: a 9 px band over the bowl alone
				-- didn't read at tile size)
				Quests = { Shine = { Every = { 2.2, 3 }, Seconds = 0.75, Pop = 1.07, Width = 0.5, Angle = 22, Alpha = 0,
					Trail = { Width = 0.16, Gap = 0.45 },
					Region = { X = 0.5, Y = 0.42, W = 0.76, H = 0.7, Radius = 0.5 },
					Glint = { Angle = -40, From = 0.55, Dist = { 3, 7 }, Size = { 12, 16 }, Seconds = 0.5, Colors = { rgb(255, 255, 255) } } } },
				Shop = { Accent = "Wiggle", AccentSeconds = 0.65, Deg = 10, Hop = 5 },
				Dice = { Accent = "Twirl", AccentSeconds = 0.75, Pop = 1.14 },
				Boosts = { Accent = "Slosh", AccentSeconds = 0.8, Deg = 9,
					-- the potion fizzes: bubbles rise inside the bottle and pop at its neck (review round 1: bubbles over the
					-- neck floated onto the Quests label above)
					Spawn = { Kind = "Bubble", Every = { 0.2, 0.5 }, Size = { 3, 6 }, X = 0, Y = 0.26, Jitter = 0.36, Rise = { 9, 14 },
						Seconds = 0.75, Color = rgb(220, 255, 220), Stroke = rgb(255, 255, 255) } },
				RunStats = { Accent = "Hop", AccentSeconds = 0.6, Px = 6 },
			},
		},
	},
	-- top-right Claim pill + gear (in the top-bar row)
	TopRight = { ClaimWidth = 150, Height = 46, Gear = 46, Gap = 8, Margin = 10, Y = 8, BadgeSize = 24 },
	-- top-centre lobby pills
	Pills = {
		Height = 46, Width = 128, Gap = 10, Y = 8,
		List = {
			{ Name = "Dice", Text = "Dice", Icon = "Dice", Color = rgb(255, 178, 28), Action = "Guide", Target = "DiceShop",
				Tip = "Show the way to the Dice Shop" },
			{ Name = "Index", Text = "Index", Icon = "Index", Color = rgb(56, 172, 246), Action = "Guide", Target = "Museum",
				Tip = "Show the way to the Index museum" },
			{ Name = "Shop", Text = "Shop", Icon = "Shop", Color = rgb(70, 206, 84), Action = "Panel", Panel = "Shop",
				Tip = "Game passes and items" },
		},
	},
	-- lobby PLAY button (bottom centre) and the PLAY menu (PlayMenuController)
	PlayMenu = {
		-- revamp 2026-12-14 (docs/design-review/play-ui): green breathing button with a breakout sword icon
		Button = { Width = 250, Height = 74, Bottom = 20, ShineEvery = 3.5, Breathe = 0.025, Rock = 8 },
		TileHeight = 104, MaxWidth = 720, MaxHeight = 500, SoloRowHeight = 58,
		-- world cards: the lobby portal art cropped around its horizon (HorizonAt = where the horizon sits on the card);
		-- height follows the space (MinHeight on phones .. MaxHeight), no flatter than MinAspect (width / height)
		Card = { HorizonAt = 0.7, MinAspect = 1.2, MinHeight = 64, MaxHeight = 140, LockedTint = rgb(105, 105, 118), CompactMaxHeight = 130, CompactAspect = 1.25 },
		-- compact mode (phones): window under CompactBelow px or screen under CompactViewport px tall -> no subtitle,
		-- slimmer rows, the cards in one row you swipe sideways
		CompactBelow = 420, CompactViewport = 460, CompactTabHeight = 36, CompactSoloRowHeight = 50,
		DisplayOrder = 24, -- PartyUI above the left rail, like the other menus
		WorldColors = {
			Grasslands = rgb(125, 220, 90), Desert = rgb(255, 211, 107), Snow = rgb(150, 210, 255), Swamp = rgb(183, 240, 106),
			Volcano = rgb(255, 140, 60), OceanIslands = rgb(127, 240, 236), HauntedForest = rgb(201, 166, 255), SkyRealm = rgb(255, 240, 176),
		},
	},
	-- path guide shown by the Dice / Index pills (client-only beam)
	Guide = { Seconds = 15, ArriveDistance = 16, Color = rgb(255, 230, 90), Width = 1.2 },
	-- top-left wave card (runs). Slim since the user's 2026-12-17 "the wave block on the top is too large and blocky.
	-- make it smaller and more out of the way" (was 340 x 78 plus a 44 px START / AUTO row under it): a head row with
	-- the wave number and the AUTO switch ("autowave should be within the same block"), your health as a thin bar with
	-- the enemies left and day / night beside it, and between waves a START strip that slides open at the card's foot.
	-- Sizes are before the HUD scale; on touch the card is never scaled under TouchMinScale and the strip is
	-- Foot.TouchHeight tall, so START and AUTO stay easy to hit.
	WaveCard = {
		Width = 264, BossHeight = 38, Y = 6, Pad = 8, Radius = 12, Stroke = 2.5, Transparency = 0.12,
		HeadHeight = 28, WaveText = 24, WaveIcon = 22,
		Health = { Height = 12, Gap = 5, Icon = 16, TextSize = 11, Stroke = 2 },
		Side = { Width = 78, Icon = 16, TextSize = 14 },
		Auto = { Width = 92, TextSize = 14, TrackWidth = 38, TrackHeight = 20, Knob = 16, Slide = 0.16,
			OffText = rgb(170, 174, 190), OffTrack = rgb(66, 70, 88) },
		Foot = { Height = 32, TouchHeight = 40, Gap = 7, TextSize = 18, OpenSeconds = 0.24, CloseSeconds = 0.16,
			FillTransparency = 0.78 }, -- FillTransparency: the light sweep across the strip during the AUTO countdown
		-- The wave clock (user request 2026-12-19, "timelimit of 2 minutes to beat each round. at 1:30, highligh all
		-- mobs that are alive in red and visible through walls"; GameConfig.Run.WaveClock, plan in
		-- docs/design-review/wave-clock/PLAN.md): while a wave is live a third row at the card's foot (where the START
		-- strip opens in a break): the time left as m:ss and a bar that drains. From GameConfig.Run.WaveClock.AlertLeft
		-- seconds left both turn red, with a punch as they turn and a small tick each second; while the clock is paused
		-- (a rare-pull cutscene, the revive offer) they dim and PAUSED sits over the bar.
		Clock = {
			Height = 20, TouchHeight = 24, Gap = 6, -- the row (number line) and the gap above it
			TextSize = 18, TouchTextSize = 20, NumberWidth = 48, -- the m:ss number, left-aligned in a fixed box
			BarHeight = 8, TouchBarHeight = 10, BarGap = 6, BarStroke = 2,
			PausedText = "PAUSED", PausedSize = 11,
			Fill = Color3.fromHex("C9C9D1"), -- counting (T.Color.TextDim): quiet, apart from health green and boss red
			Alert = Color3.fromHex("EE3A3F"), -- 0:30 left and less (T.Color.Red)
			Paused = Color3.fromHex("8C8C96"), -- paused (T.Color.TextFaint)
			AlertPunch = 1.3, AlertPunchSeconds = 0.3, -- the number as it turns red
			TickPunch = 1.08, TickSeconds = 0.22, -- the number each second in the alert
		},
		TouchMinScale = 0.85,
	},
	-- The hazard pill under the wave card (user 2026-12-19, "idk what the hazard status pills are, whatever u recc"):
	-- while a world hazard hurts you it says only what it is, in the twist tag's shape (no instructions: those go in
	-- the tutorial, D34). Frost fills the pill left to right as it builds. WeatherController.
	Hazard = {
		Height = 26, TextSize = 14, Icon = 17, Pad = 8, Gap = 5, Radius = 8, Stroke = 2.5, Lip = 0.16,
		Disc = 20, DiscAlpha = 0.45, DiscPad = 3, -- the dark disc behind the icon (px, transparency, left gap)
		In = 0.3, Out = 0.14, Swing = 7, Pulse = { Scale = 1.06, Seconds = 0.9 }, -- Pulse: Heat and Poison breathe
		Looks = {
			Heat = { Text = "HEAT", Color = rgb(242, 108, 28) },
			Frost = { Text = "FROST %d%%", Color = rgb(120, 200, 255), Empty = rgb(28, 52, 92), Sweep = 0.25 },
			Poison = { Text = "POISON", Color = rgb(126, 196, 54) },
		},
		FrostFrom = 0.05, -- the frost share the pill shows from
	},
	-- right side: featured offer + Lucky Spin buttons with spinning ray bursts
	Offer = {
		Size = 60, CycleSeconds = 4, RaySpeed = 45, Rays = 9, Top = 70,
		-- feel pass (reference): rays turn behind the art again, the icon rocks gently, the "OP!" tag shows
		Rock = { Degrees = 6, Seconds = 2.1 }, ArtColor = rgb(255, 178, 28), SpinArtColor = rgb(150, 90, 255),
		TagText = "OP!", TagColor = rgb(240, 40, 50),
		-- rotation through Data.Monetization (Kind = Pass | Product); owned passes are skipped
		Items = {
			{ Kind = "Pass", Key = "NonstopRolling", Icon = "Auto", Label = "Nonstop Rolling" },
			{ Kind = "Product", Key = "Jackpot1", Icon = "Luck", Label = "x1000 Luck" },
			{ Kind = "Pass", Key = "DoubleRoll", Icon = "Dice", Label = "Double Roll" },
			{ Kind = "Pass", Key = "Luck3x", Icon = "Luck", Label = "3x Luck" },
			{ Kind = "Pass", Key = "DoubleCash", Icon = "Coin", Label = "2x Coins" },
			{ Kind = "Pass", Key = "QuickRoll", Icon = "FireRate", Label = "2x Speed" },
		},
	},
	SpinButton = { Size = 60, Gap = 16, ReadyText = "SPIN!" },
	-- Collect All (user request 2026-12-17, "show it after every round on the top right as one those animated icons";
	-- D31, Controllers.CollectAllController): the top button of the right column, under the Claim pill, after every
	-- wave while gold of yours lies on the ground. Made like the featured offer (art square, turning rays, rocking
	-- icon) in its own teal; the gold waiting on a tilted tag over the art's corner; coins hop out of the bag.
	CollectAll = {
		ArtColor = rgb(36, 196, 172), RayColor = rgb(255, 244, 196), Icon = "CollectAll", Title = "Collect All",
		TagColor = rgb(255, 214, 64), TagRotation = 12, -- "+1.2K" over the art's top-right corner
		PopIn = 0.45, -- seconds: it springs in from half size (Back) when a wave ends
		Breathe = { Scale = 0.06, Seconds = 1.5 }, -- a soft pulse while it waits
		-- coins hop out of the bag: every Every seconds a burst of Burst, Size px, thrown Speed px/s mostly upward,
		-- falling with Gravity px/s^2, gone after Seconds
		Coins = { Every = { 0.45, 0.95 }, Burst = { 1, 3 }, Size = { 11, 16 }, Speed = { 60, 95 }, Gravity = 260,
			Seconds = 0.75, Spread = 55 },
		AutoAfterBuy = 120, -- seconds: buying the pass from this button collects at once if the purchase lands within this time
		Check = 0.5, -- seconds between checks of the gold on the ground (it also follows every pile change)
	},
	-- bottom-right active boosts (above the jump button on touch)
	Boosts = { Icon = 44, Gap = 8, Margin = 12 },
	-- run buffs in that tray (Controllers.BuffTray: dropped potions, manning a turret): a ring in the buff's colour,
	-- a badge with its short text, m:ss that blinks in the last BlinkSeconds. The tray wraps upward when a row would
	-- reach the roll bar / turret hotbar (MinPerRow..MaxPerRow slots a row, RowGap px between rows).
	BuffTray = {
		RingPad = 4, RingThickness = 2.5, DiscTransparency = 0.4, IconInset = 4, BadgeWidth = 28, BadgeHeight = 17,
		BlinkSeconds = 10, WarnColor = rgb(255, 120, 110), LandPunch = 1.45,
		RowGap = 6, MinPerRow = 2, MaxPerRow = 8,
	},
	-- touch jump button fallback geometry when TouchGui can't be read (px from the bottom-right corner)
	JumpFallback = { Small = { Size = 70, Right = 95, Bottom = 90 }, Large = { Size = 120, Right = 170, Bottom = 210 } },
}

-- Rolling only during waves (user requests 2026-12-16, RollGateController; the rules: Shared.Util.RollGate).
-- Chip: the First Round Buff counter, "FIRST ROUND BUFF" over a number counting down from 20 with each roll, shown in
-- the break before the first wave ("put it somewhere not important, like to the left of the claim button"). It sits
-- left of the Claim pill when the roll slot (with AllowBadges Luck badges beside it) leaves room there, else under
-- the top row, left of the right column (phones). Px at HUD scale 1.
-- Status: a pill above the roll bar while Auto Roll waits for the wave, with a KEEP ROLLING tag that opens the SHOP at
-- the Nonstop Rolling pass (the whole pill is the button). Px at roll bar scale 1.
UI.RollGate = {
	Chip = {
		Width = 164, Height = 46, Gap = 8, UnderGap = 6, Margin = 10, AllowBadges = 1,
		Caption = "FIRST ROUND BUFF", CaptionSize = 13, NumberSize = 24, UnitSize = 12, Unit = "ROLLS",
		Number = rgb(255, 194, 26), Empty = rgb(140, 140, 150), Flash = rgb(255, 255, 255),
		Punch = 1.35, PunchSeconds = 0.28, PopSeconds = 0.25,
		Tip = "First Round Buff: %d rolls before the first wave of the run starts. After that you roll only while a wave is fought "
			.. "(Nonstop Rolling keeps rolling between waves).", -- %d = GameConfig.AutoRoll.FirstRoundRolls
	},
	Status = {
		Height = 36, Gap = 6, Pad = 12, TextSize = 16, IconSize = 20,
		HitPad = 6, -- the tap target reaches this far past each end of the pill (on touch screens it is also 44+ px tall)
		Tip = "Auto Roll rolls while a wave is fought and waits in the break.",
		Texts = { Next = "Rolling resumes next wave", AtWave = "Rolling resumes at wave %d", Countdown = "Rolling resumes in %ds" },
		Cta = { Text = "KEEP ROLLING", Width = 132, Height = 26, Pass = "NonstopRolling",
			Tip = "Nonstop Rolling: Auto Roll keeps going between waves. Tap to see it in the shop." },
		-- The KEEP ROLLING tag only pops up now and then (user request 2026-12-17, "shouldn't be on the screen
		-- permanently. it can pop up sometimes, with an X on the top right to remove it"); the status text stays.
		Promo = {
			FirstDelay = 40,    -- s after joining before it can first pop up
			Every = 210,        -- s from one pop-up to the next
			ShowSeconds = 14,   -- it tucks itself away after this (or when the break ends)
			AfterClose = 600,   -- s it stays away after its X is pressed
			CloseSize = 24, CloseText = 17, -- the X (a small red square, as on every window; 18 read as a dot on phones)
			CloseHit = 30,      -- its tap target (on touch screens at least UIKit.T.Touch px)
			CloseOffset = { 7, -3 }, -- its centre from the tag's top-right corner (x right, y down; closer in it hid the G)
			PopSeconds = 0.28, HideSeconds = 0.14,
		},
	},
}

-- The wave gamble's JUMP chip (user requests 2026-12-19, "allow them to gamble levels foward. they can jump forward 5
-- levels, but if they lose they go back ten levels. and there's a 5 minute cooldown on the gamble", and 2026-12-31, "it
-- was always, u jump ahead 5 levels, and if u lose then u go back 10."; Controllers.WaveGambleController,
-- docs/design-review/wave-gamble/PLAN.md): a slim sub-card under the wave card in the HUD's top-left stack, in a solo
-- run's break; while a jump is on it folds into a small tag that says what a loss costs. Px at HUD scale 1 (the stack's
-- HudScale applies; on touch it is never under UI.Hud.WaveCard.TouchMinScale, so TouchHeight + 2 x HitPad stays a 44 px
-- target). The rules and the stakes are GameConfig.WaveGamble.
UI.WaveGamble = {
	LayoutOrder = 4, -- in HUD.TopStack: under the wave card (1), the boss bar (2) and the twist tag (3)
	Width = 264, -- the wave card's width (UI.Hud.WaveCard.Width)
	Height = 40, TouchHeight = 44, -- Ready and Armed: two lines
	WaitHeight = 28, TouchWaitHeight = 32, -- Cooldown: one quiet line
	Tag = { Width = 180, Height = 26, TouchHeight = 28, TextSize = 14, Radius = 8, Mark = 18, MarkX = 5, TextX = 29 }, -- the
	                                       -- jump is on, won or lost: a tag in the wave twists' shape
	HitPad = 5, -- touch: the tap target reaches this far above and below the chip (into the stack's gaps)
	Radius = 10, Stroke = 2.5, Transparency = 0.12, Studs = 0.95, -- the wave card's look
	Lip = 0.16, -- the coloured states (Armed gold, won green, lost red): the darker bottom share
	-- the skip mark: a gold tile with two dark chevrons (they turn round when the jump is lost)
	Mark = { Size = 24, X = 8, Radius = 6, Bar = 0.34, Thick = 0.13, Gap = 0.27 }, -- Bar, Thick, Gap: shares of Size
	TextX = 41, TitleSize = 16, SubSize = 12, WaitSize = 13,
	Clock = { Width = 58, Inset = 4, TextSize = 14 }, -- Cooldown: the m:ss in a dark well at the right end
	Back = Color3.fromRGB(255, 120, 120), -- "BACK TO 10" on charcoal: the red a boss wave's number has on the card
	Drain = 3, -- px: the bar that runs out while the chip waits for the second tap
	MaxWait = 5, -- s without an answer from the server before the chip gives up
	-- In / Out: the chip pops in and tucks away; Grow: from one size to another; Won / Lost: s the tag stays after the
	-- wave; the card's number counts to the new wave over Count s (after CountDelay) and punches to Punch
	Motion = { In = 0.24, Out = 0.14, Grow = 0.2, Won = 2.2, Lost = 2.8, CountDelay = 0.12, Count = 0.5, Punch = 1.22, Turn = 0.25,
		Shake = { -7, 6, -4, 2, 0 }, LossShake = { -9, 8, -6, 4, -2, 0 } }, -- px, 0.045 s a step (the START strip's shake)
	-- won or lost, the wave card itself takes the colour: its background turns (Mix: the share of its charcoal left) and
	-- goes back over Seconds, a line inside its edge a little later
	Wash = { Mix = 0.45, Seconds = 0.7, Edge = 3, EdgeSeconds = 1.2 },
	Texts = {
		Ready = "JUMP TO WAVE %d",
		Armed = { Touch = "TAP AGAIN TO JUMP", Mouse = "CLICK AGAIN TO JUMP", Gamepad = "PRESS AGAIN TO JUMP" },
		Lose = "LOSE: ", Back = "BACK TO %d", ArmedLose = "WAVE %d  \u{00B7}  LOSE: BACK TO %d",
		Wait = "JUMP AHEAD",
		Won = "WAVE %d BEATEN", Lost = "BACK TO WAVE %d",
		Tip = "Fight wave %d next. Beat it and the run goes on from there. Lose it and the run goes on at wave %d. "
			.. "Then wait %s for the next jump.",
		TipOn = "You jumped to wave %d. Beat it and the run goes on from there. Lose it and the run goes on at wave %d.",
		TipWait = "You can jump ahead again in %s.",
	},
	Sounds = { Jump = "RollWhoosh", Win = "LevelUp", Lose = "ChainShatter", Deny = "Error" },
	Haptics = { Jump = "Light", Lose = "Jam" }, -- (LevelUp and Error vibrate by themselves: Data.Haptics.BySound)
}

-- Daily Rewards panel (DailyPanel)
UI.Daily = {
	Width = 560, Height = 340, HeaderHeight = 52, Tile = 108, TileGap = 9, BigWidth = 160,
	-- feel pass (reference recording): saturated red checkered header with a red square X, charcoal body with a
	-- thick dark outline, near-black checkered tiles with borders coloured per day, gold border on today's tile,
	-- a white-pink-violet gradient border on Day 7, big glossy icons, lime "Reward Ready!" under the panel.
	HeaderColor = Color3.fromHex("E3242B"), HeaderTop = Color3.fromHex("FF5A5F"), HeaderStroke = Color3.fromHex("5E080C"),
	HeaderChecker = 0.84, -- checker transparency on the header (higher = fainter)
	PanelColor = Color3.fromHex("2B2B30"), PanelStroke = Color3.fromHex("0C0C0E"), PanelRadius = 10,
	TileColor = Color3.fromHex("131316"), TileChecker = 0.93, TileRadius = 9, TileStroke = 3,
	-- the X: a near-black outline like Theme.Close (HUD restyle round 2; dark red vanished on the red header)
	CloseColor = Color3.fromHex("E3242B"), CloseStroke = Color3.fromHex("0C0C0E"),
	FutureColors = { Color3.fromHex("3D7BFF"), Color3.fromHex("8A4DFF"), Color3.fromHex("3D7BFF"), Color3.fromHex("8A4DFF"),
		Color3.fromHex("3D7BFF"), Color3.fromHex("E04FD0") },
	BigColors = { Color3.fromHex("FFFFFF"), Color3.fromHex("FF7AD9"), Color3.fromHex("A46BFF") },
	BigColor = Color3.fromHex("FF7AD9"), TodayColor = Color3.fromHex("FFC53D"), ClaimedColor = Color3.fromHex("1D4A28"),
	CheckColor = Color3.fromHex("49D65B"), ReadyColor = Color3.fromHex("A6EA2C"), ReadyStroke = Color3.fromHex("23400A"),
	IconShare = 0.56, BigIconShare = 0.62, -- icon size as a share of the tile width
	ShimmerSpeed = 160, PulseScale = 0.04, PulseSpeed = 4,
	BurstCount = 16, BurstRadius = { 70, 150 }, BurstSeconds = 0.7,
}

-- Settings panel (SettingsPanel)
UI.Settings = {
	Width = 440, Height = 390, HeaderHeight = 54, RowHeight = 54, RowGap = 6,
	-- UI theme: grey header (PanelKit.header), charcoal body, near-black rows, green ON / red OFF pills (reference)
	HeaderColor = Color3.fromHex("787A86"), PanelColor = Color3.fromHex("2B2B30"), RowColor = Color3.fromHex("1C1C21"),
	OnColor = Color3.fromHex("3FD154"), OffColor = Color3.fromHex("EE3A3F"), SliderColor = Color3.fromHex("FFC21A"),
	ToggleWidth = 112, ToggleHeight = 40, SlideSeconds = 0.15,
}

-- Tag over every placed turret (TurretTagController, user request 2026-12-14: "when turrets are put down, the rarity
-- and dps should be shown above it"): tier name in its rarity colours, DPS (damage x shots per second, with the
-- item's mutation and trait), and the turret's health bar while it is damaged. Pops in when the placement assembly
-- locks. Sizes in pixels plus a little in studs, so near tags are a bit bigger than far ones.
-- Turret hotbar above the roll bar (TurretHotbarController): EQUIP BEST fills it, drag a card onto the map.
UI.Hotbar = {
	CardWidth = 82, CardHeight = 100, Gap = 8, Lift = 10, -- px above the Coins/Luck chips (74 x 88 until the quirk tag)
	IconBottom = 38,                                       -- px under the model: the quirk tag and the DPS line
	MinSlots = 3, MaxSlots = 6,                            -- one slot per turret you may place (TurretLimit)
	-- ranking (Util.TurretPower): a bag turret is an upgrade when its power beats your weakest placed one's by this
	UpgradeMargin = 1.001,
	-- the quirk tag under the model (user request 2026-12-19, "turrets should say their quriks, like splash damage,
	-- vs electric"): the main quirk in its colour, the crowd factor the ranking counts in white ("SPLASH x3.4")
	Quirk = { Height = 15, Bottom = 23, TextSize = 10, Pad = 4, BackAlpha = 0.15, StrokeAlpha = 0.25, TextLighten = 0.2 },
	-- EQUIP BEST with nothing to put on the bar (user request 2026-12-19, "if the 3 best turrets are already in the
	-- field, it should say that"): "YOUR BEST 3 ARE PLACED" / "NO TURRETS IN YOUR BAG" where the bar goes
	Notice = { Width = 252, Height = 52, Badge = 32, PopFrom = 0.6, PopSeconds = 0.26, Seconds = 3.2 },
	DragStartPixels = 10,                                  -- pointer travel before a press becomes a drag
	ChipLift = 78,                                         -- the floating card sits this far above a finger
	-- a slot that unlocks in a run (every 25 waves cleared, user request 2026-12-18): gold ring and NEW SLOT tag
	Unlock = {
		PopSeconds = 0.42, RingSeconds = 1.1, RingGrow = 22, RingThickness = 4,
		TagText = "NEW SLOT", TagWidth = 70, TagHeight = 20, TagSeconds = 2.6, Sound = "LevelUp",
	},
}

-- Item cards in the TURRETS / STRUCTURES panels (InventoryController; user request 2026-12-14: "the items when u
-- click into building or turret should show an image of that item"): a 3D picture of the item on a stage in its
-- tier colour at the top of every card, the name and tier under it. One model is built per item and mutation and
-- reused (Bag.KeepModels), and cards that didn't change are kept when the bag updates, so rolls don't redraw it.
UI.Bag = {
	Card = Vector2.new(150, 176), Gap = 8,                 -- px
	-- turret cards: a row taller, for the quirk tag under the rarity line (user request 2026-12-19, "turrets should
	-- say their quriks, like splash damage, vs electric"; Util.TurretPower, as on the turret hotbar)
	TurretCard = Vector2.new(150, 194),
	-- short screens (a phone held sideways): the cards shrink until one whole card fits the grid's height, never below
	-- this (InventoryController fitCards)
	MinCardScale = 0.72,
	-- the header's "Bag 2/30 · Rerolls 0" line: on a narrow panel (a phone held upright) it sits under the title
	-- (TitleTop/TitleHeight, LineTop/LineHeight, px) instead of beside it; back beside it once the header is Back px
	-- wider than where it stacked (InventoryController fitHeaderLine)
	HeaderLine = { Gap = 10, Back = 40, TitleTop = 4, TitleHeight = 26, LineTop = 30, LineHeight = 15 },
	Quirk = { Height = 16, Gap = 2, TextSize = 11, Pad = 6, BackAlpha = 0.3, StrokeAlpha = 0.25, TextLighten = 0.2 },
	-- the card's stat (user request 2026-12-15, "show the dps and rarity of the turret"): turrets DPS, structures
	-- health, a big number in the bottom-left under a small caption; it shrinks (down to MinSize) only when a very
	-- long number doesn't fit beside PLACE
	Stat = { Size = 19, MinSize = 13, UnitSize = 10, UnitColor = Color3.fromHex("C9D1E2") },
	TierSize = 12, RoleSize = 11, RoleMinSize = 8,         -- the rarity line under the name: tier (its colours) · role; a long one shrinks
	Stage = 92,                                            -- px, height of the picture area
	StageTop = 0.38, StageBottom = 0.8,                    -- tier colour darkened this much at the stage's top / bottom
	StageGlow = 0.55,                                      -- soft light behind the model (0 = none)
	StageTint = {                                          -- stage colours where the tier colour darkens badly
		Divine = Color3.fromRGB(255, 190, 70),             -- pale gold went olive
		Infinite = "Rainbow",                              -- a dark rainbow (its tier colour is white)
	},
	RainbowShade = 0.3,                                    -- Infinite stage: black overlay at the bottom (transparency)
	Yaw = 215, Pitch = 20, Fov = 34, Fit = 1.02,           -- camera: 3/4 view; margin around the model's outline
	DepthMargin = 0.3,                                     -- extra distance per stud of model depth (near parts look bigger)
	Ambient = Color3.fromRGB(165, 165, 180), LightColor = Color3.fromRGB(255, 250, 235),
	LightDirection = Vector3.new(-1, -2, -0.6),
	KeepModels = 160,                                      -- built models kept for reuse
	-- the bottom bar (2026-12-19, RECALL ALL joined it): Sell selected | Sell unused | Recall all, these shares of the
	-- width, Height px tall, Gap px apart, Bottom px above the panel's bottom edge. A panel narrower than TwoRowsBelow px
	-- puts Sell selected on a row of its own above the other two.
	BottomBar = { Height = 46, Gap = 8, Bottom = 14, Shares = { 0.34, 0.33, 0.33 }, TwoRowsBelow = 540 },
	-- RECALL ALL (user request 2026-12-19): the second tap must come within ConfirmSeconds; the result stays on the
	-- button for ResultSeconds
	Recall = { ConfirmSeconds = 4, ResultSeconds = 2.5 },
}

UI.TurretTag = {
	Enabled = true,
	MaxDistance = 140,        -- studs from the camera
	Width = 132, Height = 48, -- pixels
	StudsW = 1.2, StudsH = 0.4, -- extra size per stud of billboard scale
	Lift = 1.3,               -- studs above the top of the model
	TierSize = 14, DpsSize = 20, UnitSize = 12,
	UnitColor = Color3.fromHex("C9D1E2"),
	Stroke = Color3.fromHex("14121C"),
	Health = { Width = 78, Height = 7 },
	PopSeconds = 0.32,
	Interval = 0.25,          -- seconds between range checks
	StructureScale = 0.8,     -- structures: smaller tag (tier + what it is)
	StructureMaxDistance = 90,
	-- overlapping tags: the damaged (then rarer, then turret, then nearer) one stays, the other fades out. A tag's
	-- box is as wide as its widest text line (at least MinFill of the billboard; Fill before it has drawn) and
	-- FillH of its height; it hides past Hide overlap and comes back under Show.
	Declutter = { Fill = 0.7, MinFill = 0.35, FillH = 0.8, Hide = 0.2, Show = 0.06, FadeSpeed = 9 },
}

-- One window look for every menu (UI theme pass, user request 2026-12-14: "a consistent and nice looking theme"
-- from the reference recording's menus; plan in docs/design-review/ui-theme/PLAN.md). Built by PanelKit.header /
-- UIKit.panel / UIKit.button / PanelKit.row / PanelKit.tabStyle:
--  * window: charcoal body inside a thick near-black outline, soft drop shadow;
--  * header: a full-width bar in the colour of the tile that opens the window (lighter at the top), a faint checker,
--    a dark lip, a big glossy icon breaking out of its left end, a white title with a stroke in the header's dark
--    shade and a red square X;
--  * rows / cards: near-black with a faint checker and a dark outline; buttons: glossy colour blocks with a darker
--    lip, white labels with a stroke in the button's dark shade; tabs: dark pills, the active one in the header colour.
-- SHOP window (user request 2026-12-15, a shop recording; docs/design-review/shop-restyle/): sections of big colour
-- cards with divider pills, a tab rail outside the window's right edge that scrolls to a section, green price buttons
-- with the Robux mark, value pills, a ribbon on the featured card. Motion: rays turn behind the featured art, card
-- icons bob gently, one price button at a time catches a shine (every ShineEvery s), rainbow pills slide.
UI.Shop = {
	MaxSize = Vector2.new(660, 500), RailWidth = 72, RailGap = 6,
	Sections = { -- Id = Data.Monetization Section
		{ Id = "Featured", Label = "Featured", Icon = "Crown" },
		{ Id = "Jackpot", Label = "Jackpot", Icon = "Luck" },
		{ Id = "Mega", Label = "Mega", Icon = "Roll" },
		{ Id = "Passes", Label = "Passes", Icon = "Pass" },
		{ Id = "Extras", Label = "Extras", Icon = "Potion" },
	},
	Hero = { Height = 168, Top = rgb(168, 84, 255), Bottom = rgb(86, 26, 196), Rays = rgb(255, 216, 92), RaySpeed = 16,
		Perks = { "VIP chat tag", "VIP trail", "1.5x Coins", "1.5x Luck" }, Ribbon = "VIP" },
	-- Nonstop Rolling (user request 2026-12-16, "the most important purchasable"): the first and biggest card, above
	-- Double Roll, in a sliding rainbow frame. Halo = px between the frame and the card (the card's 3 px outline sits in
	-- it, so 7 shows 4 px of rainbow); 0 = no frame.
	Nonstop = { Height = 192, Top = rgb(58, 206, 255), Bottom = rgb(24, 78, 222), Rays = rgb(255, 255, 255), Halo = 7,
		Title = "NONSTOP ROLLING", Sub = "Keep rolling between waves!", Line = "Auto Roll never waits for the next wave:",
		Perks = { "No more waiting", "More rolls every run", "Solo + co-op", "Yours forever" },
		Ribbon = "MUST HAVE", RibbonColor = rgb(232, 40, 52), Price = Vector2.new(144, 58) },
	Jackpot = { Band = { rgb(255, 200, 46), rgb(236, 124, 14) }, Card = { rgb(255, 212, 70), rgb(242, 146, 20) },
		Icon = "Luck", Mult = "x1000", Line = "x1000 Luck on your next roll" },
	Mega = { Band = { rgb(150, 76, 255), rgb(58, 18, 150) }, Card = { rgb(122, 60, 240), rgb(52, 18, 138) },
		Icon = "Roll", Mult = "x10,000", Line = "x10,000 Luck on your next roll", Rainbow = true },
	CardHeight = 150, PassHeight = 128, ExtraHeight = 120, Gap = 8,
	PassColors = {
		Luck3x = { rgb(196, 86, 255), rgb(112, 32, 214) }, Luck15x = { rgb(86, 216, 100), rgb(26, 138, 50) },
		DoubleCash = { rgb(255, 208, 56), rgb(226, 138, 12) }, QuickRoll = { rgb(76, 164, 255), rgb(30, 82, 212) },
		ExtraSlots = { rgb(214, 140, 70), rgb(140, 80, 30) },
		CollectAll = { rgb(56, 222, 196), rgb(10, 128, 138) }, -- teal, so the gold bag pops (DoubleCash already is gold)
	},
	PassIcons = { DoubleRoll = "Dice", Luck3x = "ChainHot", Luck15x = "Chain", DoubleCash = "Coin", QuickRoll = "FireRate", ExtraSlots = "Bag",
		CollectAll = "CollectAll" },
	PassBig = { Luck3x = "x3 LUCK", Luck15x = "x1.5 LUCK", DoubleCash = "x2 COINS", QuickRoll = "x2 SPEED", ExtraSlots = "+20 SLOTS",
		CollectAll = "COLLECT ALL" },
	Extras = { rgb(98, 102, 120), rgb(50, 52, 62) },
	ExtraIcons = { LuckPotion = "PotionLuck", LuckPotion3 = "PotionLuck", TraitRerolls5 = "Reroll", TraitRerolls20 = "Reroll",
		Revive = "Revive", ExtraSlots = "Bag" },
	Price = { Color = rgb(63, 209, 84), Owned = rgb(92, 94, 106), Height = 36 },
	Tags = { ["Best Value"] = rgb(40, 140, 255), ["Most Spins"] = "Rainbow" },
	Divider = { Height = 34, Pill = rgb(28, 28, 33), Line = rgb(86, 86, 98) },
	Motion = { Bob = 3, BobSeconds = 2.4, ShineEvery = 2.6, ShineTime = 0.6, RainbowSpeed = 0.15, Stagger = 0.035 },
}

-- HUD restyle (user request 2026-12-15, a reference recording; docs/design-review/hud-restyle/PLAN.md): the header is
-- a banner wider than the window with its own outline, every pattern is studs instead of a checker, titles are in
-- Title Case with a near-black stroke, all text is heavy, and big icons get a solid near-black outline.
UI.Theme = {
	Window = { Color = rgb(43, 43, 48), Outline = rgb(12, 12, 14), OutlineThickness = 3, Radius = 12,
		ShadowOffset = 8, ShadowTransparency = 0.45 },
	-- the pattern on headers, rows, tiles and cards (UIKit.checker): a tiled raised stud (free Creator Store decal
	-- 93562271136097), Cell px a stud; Strength scales the callers' checker opacity (a stud covers its whole cell)
	Pattern = { Image = "rbxassetid://72597805072566", Strength = 2, CellScale = 0.8 },
	-- the header banner: Overhang px past the window on each side, its own Outline, light top (TopLight) to a deeper
	-- bottom (BottomShade); TitleCase turns "RUN STATS" into "Run Stats" (KeepCaps words stay in capitals)
	Header = { Height = 56, Checker = 0.86, CheckerCell = 13, Lip = 0, IconSize = 66, IconLeft = 6, IconLift = -4,
		TitleMax = 23, TitleStroke = 2.5, DeepShade = 0.58, TopLight = 0.3, BottomShade = 0.14,
		Overhang = 10, Outline = 3, OutlineColor = rgb(12, 12, 14), Radius = 10, TitleStrokeColor = rgb(12, 12, 14),
		TitleCase = true, KeepCaps = { VIP = true, XP = true, OK = true }, IconTilt = -6 },
	-- big icons (UIKit.glossIcon): a solid outline of Px (share of the icon size, clamped) under the icon
	IconOutline = { Color = rgb(12, 12, 14), Share = 0.035, Min = 1.5, Max = 3.5, ShadowTransparency = 0.6 },
	-- the red X: a near-black outline (round 2), so it stands apart on red and orange headers as in the reference
	Close = { Color = rgb(227, 36, 43), Stroke = rgb(12, 12, 14), Inset = 6, TextSize = 28 },
	Row = { Color = rgb(28, 28, 33), Outline = rgb(14, 14, 17), Checker = 0.95, Radius = 10 },
	-- idle pills mid-grey (reference), active = header colour; IconBreakout: a tab's icon is this x the pill's height and
	-- hangs IconOverhang of its width over the pill's left end (round 2, as the reference's tab icons do; our tab gaps are
	-- narrow, so a bigger overhang covers the tab before it)
	Tab = { Idle = rgb(86, 88, 100), IdleText = rgb(214, 214, 224), IconBreakout = 1.2, IconOverhang = 0.12 },
	-- Group tabs (PanelKit.tabStrip; user requests 2026-12-17, menus as tabs): pills in a window's title bar (Index |
	-- Stats | Quests, Lucky Spin | Boosts) or on the upgrade screen's top bar (Upgrades | Dice). Same size active or not,
	-- so nothing shifts when you switch. DeepShade darkens the bar's colour for the idle pills and the active name.
	GroupTabs = {
		Height = 38, TextSize = 19, PadX = 16, Gap = 6, Radius = 10, Outline = 2.5, TextStroke = 1.5, Lip = 0.14,
		DeepShade = 0.45, IdleTextTransparency = 0.06, IdleStrokeTransparency = 0.35, DarkTextShade = 0.25,
		PadLeft = 2, Lift = -1, DotSize = 17, DotX = 13, DotY = 2,
	},
	-- Studs: the big call-to-action buttons (PLAY, PLAY SOLO, START WAVE, EQUIP BEST) carry the stud pattern, larger
	-- than the headers' (Cell px before Pattern.CellScale; Transparency before Pattern.Strength), as the reference's big
	-- button does (UIKit.studs)
	Button = { Gloss = 0.86, Lip = 0.16, LipShade = 0.6, TextStroke = 2, Studs = { Cell = 18, Transparency = 0.9 } },
	-- header colour per window (base colour; the top is lightened by TopLight). Keys are PanelKit titles or ids.
	Headers = {
		Shop = rgb(246, 150, 28), Rebirth = rgb(228, 52, 74), Index = rgb(46, 128, 240), Dice = rgb(140, 72, 236),
		Upgrades = rgb(58, 176, 74), Quests = rgb(22, 170, 190), Spin = rgb(244, 124, 32), Boosts = rgb(226, 70, 152),
		Daily = rgb(227, 36, 43), Settings = rgb(120, 122, 134), Play = rgb(240, 168, 24), Bag = rgb(184, 112, 48),
		Turrets = rgb(200, 126, 52), Structures = rgb(58, 130, 220), -- the roll bar's TURRETS / STRUCTURES panels
		Odds = rgb(36, 150, 214), Build = rgb(58, 130, 220), BaseShop = rgb(170, 104, 50), Turret = rgb(84, 92, 110),
		Augments = rgb(150, 70, 230), Revive = rgb(228, 52, 74), RunStats = rgb(236, 160, 20), Default = rgb(90, 96, 112),
	},
}

-- Augment picker after a boss wave (UI theme, F4 2026-12-14): a themed window with one card per offer. Each card has a
-- band in its group's colour (Data.Augments.Groups) with a glossy icon breaking out of it, the name, the effect and a
-- PICK button. The picked card gets a gold outline and a check, the others dim, and the window closes after HoldSeconds.
-- The owned augments show as a strip of small icons under the wave card (HUD TopStack); tap it for the list.
UI.Augments = {
	Width = 860, Height = 400,          -- window size cap (px) on big screens
	NameSize = { 22, 16 }, DescSize = { 16, 13 }, -- text px: normal, compact (the same on every card)
	CompactBelow = 460,                 -- viewport height under this: slimmer header, no subtitle
	CardGap = 12, BandShare = 0.4,      -- gap between cards; top band share of a card's height
	IconShare = 0.95,                   -- icon size as a share of the band height (it breaks out of the band's top)
	DimTransparency = 0.45,             -- the dark layer over the game
	Stagger = 0.08,                     -- seconds between the cards' entrances
	HoldSeconds = 0.55,                 -- the pick stays on screen this long before the window closes
	WarnBelow = 5,                      -- the timer turns red and ticks over the last seconds
	Strip = { Height = 34, Icon = 26, MaxIcons = 8, ListWidth = 280 },
}

-- Revive offer when every player is down (UI theme, F4 2026-12-14): themed window over a dark red dim.
UI.Revive = {
	Width = 440, Height = 280, DisplayOrder = 26, DimTransparency = 0.4,
	BeatSeconds = 0.9,   -- the winged heart's lub-dub
	WarnBelow = 5,       -- the seconds turn red and tick over the last ones
}

-- Lucky Spin wheel (UI theme pass 2026-12-14): saturated wedges in turn, a prize icon + amount per wedge,
-- a dark rim with blinking bulbs, a gold hub and a red pointer.
UI.Spin = {
	Wedges = { rgb(236, 64, 72), rgb(255, 150, 40), rgb(255, 204, 40), rgb(70, 200, 90), rgb(38, 196, 200), rgb(60, 130, 240), rgb(150, 90, 245), rgb(236, 90, 190) },
	Step = 1.5,                  -- degrees per fill spoke (wedges are drawn from thin spokes)
	Rim = rgb(36, 26, 30), RimGold = rgb(255, 196, 40), RimWidth = 0.075,
	Bulbs = 16, BulbOn = rgb(255, 246, 200), BulbOff = rgb(255, 170, 40), BlinkSeconds = 0.45,
	Divider = rgb(255, 255, 255), DividerTransparency = 0.35,
	IconRadius = 0.235, IconSize = 0.165, AmountRadius = 0.395,  -- icons mid-wedge, amounts along the rim (wide there)
	Hub = rgb(255, 196, 40), Pointer = rgb(236, 50, 58),
}

-- Label motion (user 2026-12-16: "i need every labela dn everything to have a slight animation like the videos i
-- sent u"; study in docs/design-review/label-motion/). UIKit.labelFx: now and then a band of Tint sweeps across a
-- label's words (white words: a UIGradient multiplies, so white x Tint = Tint), one label of a Group at a time,
-- like the reference shop where one price button at a time gets a light sweep. Every = seconds between two sweeps
-- in a group. Tilt labels (big titles) also sway TiltDeg back and forth over TiltSeconds.
UI.LabelMotion = {
	Seconds = 0.65, Width = 0.14, Rotation = 16, Tint = rgb(255, 222, 110),
	-- round 2: the band runs across the words only: half width BandOfText of the words, starting Lead band widths
	-- before the first letter, at an even speed (it crossed the whole label box before, eased, and was over the
	-- words for a frame or two)
	BandOfText = 0.28, Lead = 1,
	MinGap = 6, -- round 2: one label shines at most once every MinGap seconds (START WAVE shone every 1.9 s)
	Groups = {
		Header = { Every = 2.6 }, -- menu titles
		Rail = { Every = 1.6 }, -- left menu tile names
		Hud = { Every = 2.2 }, -- wave card, pills
		Buttons = { Every = 1.9 }, -- big button captions
		Worlds = { Every = 0.85 }, -- PLAY menu world names
	},
	-- round 2: coloured words get a see-through copy on top, white (OverlayTint) in a band OverlayAlpha see-through
	OverlayTint = rgb(255, 255, 255), OverlayAlpha = 0.08,
	-- round 2: every other short label on screen takes a turn, one sweep started every Every seconds on a random
	-- one on screen
	-- (MinChars..MaxChars letters, words at least MinTextHeight px tall); ScanPerFrame candidates are checked a frame
	-- (perf 2026-12-17) a full pass over the candidates every ScanSeconds, at most ScanPerFrame a frame
	Auto = { Enabled = true, Every = 0.9, MinChars = 2, MaxChars = 24, MinTextHeight = 13, ScanPerFrame = 80, ScanSeconds = 3 },
	TiltDeg = 1.6, TiltSeconds = 3.8,
	TypeSeconds = 0.028, TypeStagger = 0.05, -- PLAY menu: world names type in, one letter every TypeSeconds, cards TypeStagger apart
}

-- The red glow on every monster still alive when the wave clock reaches GameConfig.Run.WaveClock.AlertLeft (user request
-- 2026-12-19, "at 1:30, highligh all mobs that are alive in red and visible through walls"; MonsterAlertController).
-- Mode "Container": one Highlight drawn on top of everything (walls, buildings, hills) on the monsters' container
-- workspace.Enemies (a Model since this change); monsters that die leave it (workspace.DyingEnemies) and lose the glow.
-- Mode "PerMonster" (fallback if the container glow doesn't draw): one Highlight each on the PerMonster monsters
-- nearest the camera, re-picked every PickSeconds. Roblox draws at most 31 Highlights at once and other effects use
-- some (boss rage, hit flashes, a CATACLYSM's frozen monsters), so PerMonster stays under that.
UI.MonsterAlert = {
	Mode = "Container",
	Fill = Color3.fromHex("EE3A3F"), Outline = Color3.fromHex("FF5A5F"), -- T.Color.Red, a touch lighter for the outline
	FillTransparency = 0.55, OutlineTransparency = 0,
	FadeIn = 0.3, FadeOut = 0.25,
	PerMonster = 24, PickSeconds = 0.25,
}

-- A side of the map opens (Controllers.SideMarkerController, GameConfig.Sides, user request 2026-12-31): a red pin with a
-- monster's eyes points at it for a few seconds, from the screen's edge while the rift is out of view, over the rift while
-- it is in view. No text. Px (not scaled: it has to be seen on a phone as well), studs, seconds.
UI.SideMarker = {
	DisplayOrder = 3, -- under the HUD: it never covers a button
	Seconds = 6, -- how long each pin stays; only the time you can see it counts (not behind a menu or a cutscene)
	Size = 50, Inner = 38, Outline = 2.5, TipRadius = 3, -- the pin: a drop (head and point in one), its dark middle
	-- the eyes: two gold discs X px either side of the middle, their tops cut slantwise by lids in the middle's colour
	Eye = { Size = 13, X = 8, Y = 2, LidWidth = 17, LidHeight = 9, LidY = -6.5, LidTurn = 24 },
	Over = 16, -- studs over the rift
	-- where it may be: this far in from each edge, clear of the HUD. Small: screens lower than SmallBelow px (phones)
	Margin = { Left = 210, Right = 120, Top = 215, Bottom = 235 },
	SmallMargin = { Left = 72, Right = 72, Top = 200, Bottom = 140 }, SmallBelow = 500,
	Build = { Left = 130, Right = 130, Top = 76, Bottom = 170 }, BuildSmall = { Left = 190, Right = 190, Top = 62, Bottom = 110 }, -- over the castle's build screen
	Follow = 14, -- how fast it glides to where it should be (share a second, exponential)
	Pulse = { Every = 1.2, Seconds = 0.7, Grow = 1.8 }, -- a ring that runs out from it
	In = 0.26, Out = 0.16,
	-- the rift itself opens: a ring runs over the ground, its pillar of light flares, sparks
	Rift = { Ring = 70, RingSeconds = 0.9, Flare = 3.2, FlareSeconds = 0.9, Light = 6, Sparks = 60, Wait = 4 },
	Sound = "RiftOpen",
}

return UI
