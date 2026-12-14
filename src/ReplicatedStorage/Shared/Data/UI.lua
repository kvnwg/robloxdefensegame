-- UI: tunables for UI polish (Luxury pass 4) and the coin fly (Luxury pass 3). Read by UIKit,
-- NotifyController, CoinFlyController, RollController and the ReplicatedFirst LoadingScreen.
local UI = {}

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

-- Toasts (NotifyController): stacked top-right, slide in from the right, tap to dismiss.
UI.Toasts = {
	Max = 4, -- on screen at once
	MaxSmallScreen = 3, -- viewport shorter than SmallScreenHeight
	SmallScreenHeight = 500,
	Width = 280,
	RightClear = 96, -- px kept free on the right for the HUD offer / Lucky Spin column
	Height = 44,
	GoldHeight = 52,
	Gap = 6,
	SlideSeconds = 0.32,
	Seconds = 3, -- default time on screen
	ErrorSeconds = 2.5,
	GoldSeconds = 5,
	IndexDelayMax = 6, -- "+1 Index entry!" waits for the reveal to finish, at most this long
	-- kind -> look. Icon = Data.Icons key.
	Kinds = {
		info = { Color = Color3.fromRGB(150, 170, 255), Icon = "Star" },
		success = { Color = Color3.fromRGB(120, 230, 110), Icon = "Star" },
		error = { Color = Color3.fromRGB(238, 78, 92), Icon = "Warning" },
		cash = { Color = Color3.fromRGB(120, 230, 110), Icon = "Cash" },
		coins = { Color = Color3.fromRGB(255, 204, 64), Icon = "Coin" },
		index = { Color = Color3.fromRGB(110, 200, 255), Icon = "Index" },
		checkpoint = { Color = Color3.fromRGB(110, 230, 200), Icon = "Trophy" },
		trophy = { Color = Color3.fromRGB(255, 204, 64), Icon = "Trophy" },
		rebirth = { Color = Color3.fromRGB(200, 140, 255), Icon = "Rebirth" },
		gold = { Color = Color3.fromRGB(255, 204, 64), Icon = "Trophy", Gold = true },
	},
	-- Server Notify texts -> kind (Lua patterns, first match wins; otherwise the Notify kind is used)
	Patterns = {
		{ "^%+.-Cash", "cash" },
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
	TipSeconds = 3.5,
	FadeSeconds = 0.6,
	Title = "ROLL A DEFENSE",
	Subtitle = "Roll. Build. Defend.",
}

UI.Tips = {
	"Luck divides the odds: with x100 Luck, a 1 in 1K item is about 1 in 10.",
	"Luck multipliers chain! x2 then x3 means x6 Luck on your next roll.",
	"Keep chaining multipliers before you land an item to hit really rare pulls.",
	"You can place only one turret of each type. Replace old ones with rarer rolls.",
	"Walls and hay bales pull enemies away from you. Use them to buy time.",
	"Mount turrets on fortress room roofs and walls for extra coverage.",
	"Every 10th wave is a boss. Afterwards you pick 1 of 3 augments.",
	"Solo runs save a checkpoint every 25 waves. Continue later from the lobby.",
	"Clear wave 100 to unlock the next world. There are 8 worlds to conquer.",
	"Each world has its own weather. Shelter in fortress rooms when storms hit.",
	"Better dice multiply your Luck permanently. Buy them with Cash in the Dice Shop.",
	"Mutations multiply stats: Golden x2, Rainbow x3, Shadow x5, Void x10.",
	"Rolls are free: sell unwanted items for Coins and spend them on run upgrades.",
	"Auto Roll is free: tap AUTO by the roll bar to pause or resume it.",
}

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
	HeaderHeight = 48,
	Columns = 4,
	TileGap = 8,
	Padding = 10,
	SectionHeaderHeight = 26,
	TileBorder = 3, -- rarity border thickness (px)
	TileColor = Color3.fromHex("252935"),
	PanelColor = Color3.fromHex("1B1E27"),
	HeaderColor = Color3.fromHex("1B1E27"),
	CloseColor = Color3.fromHex("252935"),
	SideGap = 10, -- between the panel and the tab / filter columns
	TabWidth = 112, TabHeight = 40, TabGap = 8,
	NoneTabColor = Color3.fromHex("B4ADA2"),
	FilterSize = 54, FilterGap = 8,
	MinScale = 0.6, MaxScale = 1,
	ScreenFill = 0.94, -- fraction of the screen the whole layout may use
	StackBelowAspect = 1.25, -- viewport width/height below this: tabs + filters go above the panel
	-- 3D tile animation (one shared RenderStepped loop, visible tiles only)
	BaseYaw = 28, Pitch = 16, -- degrees: 3/4 view from slightly above
	SwayDegrees = 15, SwaySpeed = 0.55, -- radians/s of the sway sine
	BobFraction = 0.035, BobSpeed = 1.3, -- bob height as a fraction of the model size
	BreatheFraction = 0.03, BreatheSpeed = 0.9, -- slow zoom in/out
	Fov = 35, FitPadding = 0.9, -- camera distance factor on the sphere fit (lower = bigger model)
	BuildsPerFrame = 2, -- lazy model builds per frame as tiles scroll into view
	SilhouetteColor = Color3.fromHex("12151C"),
	Ambient = Color3.fromRGB(150, 150, 165),
	LightDirection = Vector3.new(-1, -1.6, -0.8),
	MutationTint = 0.28, -- tile background lerp toward the mutation color
	SelectedScale = 1.08,
	TooltipWidth = 230,
	TooltipSlide = 18, TooltipSeconds = 0.16,
}

-- Reference-pass HUD (HUDController, ProgressMenuController, DailyPanel, SettingsPanel). Sizes are px at
-- hudScale 1 (UIKit.hudScale scales them down on phones).
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
UI.Hud = {
	-- bottom-left Cash block (moves to the top-left above the left tiles on touch, clear of the thumbstick)
	Cash = {
		TextSize = 44, Color = Color3.fromHex("58CC6A"), Stroke = Color3.fromHex("0E1016"), StrokeThickness = 1.5,
		SubSize = 15, SubColor = Color3.fromHex("B4ADA2"), Width = 260, Height = 52, SubHeight = 20,
		CoinsColor = rgb(255, 214, 70), -- run Coins line (only when the roll bar shows no Coin chip)
	},
	-- left column of glossy tiles
	Tiles = {
		Size = 60, Gap = 8, Columns = 2, TouchColumns = 3,
		CenterY = 0.46, -- PC: rail centred at this height
		ShineEvery = { 4, 7 }, ShineSeconds = 0.7, -- idle shine sweep (random gap per tile)
		BounceScale = 1.12, BounceSeconds = 0.35, -- when a red ! dot appears
		Colors = { -- top / bottom gradient per tile
			Shop = { rgb(255, 120, 196), rgb(150, 70, 255) },
			Rebirth = { rgb(255, 110, 110), rgb(196, 30, 60) },
			Index = { rgb(110, 190, 255), rgb(40, 90, 230) },
			Dice = { rgb(255, 220, 90), rgb(240, 140, 30) },
			Upgrades = { rgb(130, 240, 110), rgb(40, 160, 60) },
			Quests = { rgb(120, 240, 230), rgb(30, 150, 170) },
			Spin = { rgb(220, 150, 255), rgb(120, 60, 220) },
		},
	},
	-- top-right Claim pill + gear (in the top-bar row)
	TopRight = { ClaimWidth = 150, Height = 46, Gear = 46, Gap = 8, Margin = 10, Y = 8, BadgeSize = 24 },
	-- top-centre lobby pills
	Pills = {
		Height = 44, Width = 118, Gap = 8, Y = 8,
		List = {
			{ Name = "Dice", Text = "Dice", Icon = "Dice", Color = rgb(170, 110, 255), Action = "Guide", Target = "DiceShop",
				Tip = "Show the way to the Dice Shop" },
			{ Name = "Index", Text = "Index", Icon = "Index", Color = rgb(70, 160, 255), Action = "Guide", Target = "Museum",
				Tip = "Show the way to the Index museum" },
			{ Name = "Shop", Text = "Shop", Icon = "Shop", Color = rgb(80, 210, 90), Action = "Panel", Panel = "Shop",
				Tip = "Game passes and items" },
		},
	},
	-- lobby PLAY button (bottom centre) and the PLAY menu (PlayMenuController)
	PlayMenu = {
		Button = { Width = 230, Height = 70, Bottom = 20, ShineEvery = 3.5 },
		TileHeight = 64,
		WorldColors = {
			Grasslands = rgb(125, 220, 90), Desert = rgb(255, 211, 107), Snow = rgb(150, 210, 255), Swamp = rgb(183, 240, 106),
			Volcano = rgb(255, 140, 60), OceanIslands = rgb(127, 240, 236), HauntedForest = rgb(201, 166, 255), SkyRealm = rgb(255, 240, 176),
		},
	},
	-- path guide shown by the Dice / Index pills (client-only beam)
	Guide = { Seconds = 15, ArriveDistance = 16, Color = rgb(255, 230, 90), Width = 1.2 },
	-- top-centre wave card (runs)
	WaveCard = { Width = 340, Height = 78, BossHeight = 40, Y = 6 },
	-- right side: featured offer + Lucky Spin buttons with spinning ray bursts
	Offer = {
		Size = 60, CycleSeconds = 4, RaySpeed = 45, Rays = 9, Top = 70,
		TagText = "OP!", TagColor = rgb(240, 40, 50),
		-- rotation through Data.Monetization (Kind = Pass | Product); owned passes are skipped
		Items = {
			{ Kind = "Product", Key = "LuckPotion", Icon = "Potion", Label = "2x Luck" },
			{ Kind = "Pass", Key = "DoubleCash", Icon = "Cash", Label = "2x Cash" },
			{ Kind = "Pass", Key = "QuickRoll", Icon = "FireRate", Label = "Quick Roll" },
			{ Kind = "Pass", Key = "ExtraSlots", Icon = "Bag", Label = "+20 Slots" },
			{ Kind = "Product", Key = "TraitRerolls5", Icon = "Reroll", Label = "Rerolls" },
		},
	},
	SpinButton = { Size = 60, Gap = 16, ReadyText = "SPIN!" },
	-- bottom-right active boosts (above the jump button on touch)
	Boosts = { Icon = 44, Gap = 8, Margin = 12 },
	-- touch jump button fallback geometry when TouchGui can't be read (px from the bottom-right corner)
	JumpFallback = { Small = { Size = 70, Right = 95, Bottom = 90 }, Large = { Size = 120, Right = 170, Bottom = 210 } },
}

-- Daily Rewards panel (DailyPanel)
UI.Daily = {
	Width = 520, Height = 300, HeaderHeight = 46, Tile = 96, TileGap = 8, BigWidth = 138,
	-- design reset: UIKit tokens; day tiles share one quiet outline, today = gold, Day 7 = violet
	HeaderColor = Color3.fromHex("1B1E27"), PanelColor = Color3.fromHex("1B1E27"), TileColor = Color3.fromHex("252935"),
	FutureColors = { Color3.fromHex("343947"), Color3.fromHex("343947"), Color3.fromHex("343947"), Color3.fromHex("343947"),
		Color3.fromHex("343947"), Color3.fromHex("343947") },
	BigColor = Color3.fromHex("A879FF"), TodayColor = Color3.fromHex("FFC53D"), ReadyColor = Color3.fromHex("58CC6A"),
	ShimmerSpeed = 160, PulseScale = 0.04, PulseSpeed = 4,
	BurstCount = 16, BurstRadius = { 70, 150 }, BurstSeconds = 0.7,
}

-- Settings panel (SettingsPanel)
UI.Settings = {
	Width = 440, Height = 380, HeaderHeight = 46, RowHeight = 54, RowGap = 6,
	HeaderColor = Color3.fromHex("1B1E27"), PanelColor = Color3.fromHex("1B1E27"), RowColor = Color3.fromHex("252935"),
	OnColor = Color3.fromHex("58CC6A"), OffColor = Color3.fromHex("343947"), SliderColor = Color3.fromHex("FFC53D"),
	ToggleWidth = 112, ToggleHeight = 40, SlideSeconds = 0.15,
}

return UI
