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
	Width = 300,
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
	"Walls and hay bales pull enemies away from the Core. Use them to buy time.",
	"Mount turrets on fortress room roofs and walls for extra coverage.",
	"Every 10th wave is a boss. Afterwards you pick 1 of 3 augments.",
	"Solo runs save a checkpoint every 25 waves. Continue later from the lobby.",
	"Clear wave 100 to unlock the next world. There are 8 worlds to conquer.",
	"Each world has its own weather. Shelter in fortress rooms when storms hit.",
	"Better dice multiply your Luck permanently. Buy them with Cash in the Dice Shop.",
	"Mutations multiply stats: Golden x2, Rainbow x3, Shadow x5, Void x10.",
	"Sell unwanted items for Coins to roll even more.",
	"Auto Roll shows up once every 15 minutes of play. Lucky you!",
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

return UI
