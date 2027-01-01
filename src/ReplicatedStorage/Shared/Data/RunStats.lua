-- RunStats: the Run Stats panel (user request 2026-12-16, in the place of the removed Run Shop): this run's Luck,
-- Coins made, your strongest turret by damage done, kills and more.
-- Server: Services.RunStatsService counts the numbers (they start from zero when a run starts and stay readable after
-- it ends, until the next one). Client: Controllers.RunStatsPanel shows them (the gold Stats tile on the left during a
-- run, tapping the Coin chip on the roll bar, or the RUN STATS button at the co-op roll station).
local RunStats = {}

RunStats.RefreshSeconds = 1   -- while the panel is open it asks the server for fresh numbers this often
RunStats.MinRequestGap = 0.5  -- the server answers each player at most this often
RunStats.TopTurrets = 3       -- turrets listed by damage done (the first gets the big card; the panel has room for 3)
RunStats.LuckParts = 3        -- the biggest Luck factors named under the Luck number (all of them are in its tooltip)
RunStats.MinPartShown = 1.005 -- Luck factors closer to x1 than this are left out of the breakdown
-- The select card (Controllers.SelectController) shows a placed turret's damage done this run (user request
-- 2026-12-19, in the place of its Range): the server writes it on the turret's model (attribute DamageDealt) at most
-- this often, and only when it changed, so a horde's hundreds of hits a second don't each replicate (0.1 to 2 s).
RunStats.DealtSyncSeconds = 0.3

-- The panel (px at full size; the window is PanelKit's, so it scales and scrolls like the other menus).
RunStats.Panel = {
	MaxSize = Vector2.new(640, 540), -- the window's largest size (other menus: 640 x 480); tall enough that a desktop
	                         -- shows every row without scrolling (phones scroll)
	Gap = 8,                 -- between rows and between cards in a row
	HeroHeight = 108,        -- the Luck and Coins cards
	TurretHeight = 136,      -- the strongest turret card
	TileHeight = 80,         -- the small stat tiles (kills, bosses, damage, rolls, deaths): icon, number, caption
	TileColumnsWide = 5,     -- tiles per row from TileWideAt px of body width, else TileColumnsNarrow
	TileColumnsNarrow = 3,
	TileWideAt = 520,
	PullHeight = 64,         -- the best pull row
	PairHeight = 72, PairPicture = 60, PairFit = 0.76, -- the best pair (GameConfig.Combos): the two that did the most damage together, and their pictures
	RunnersWideAt = 470,     -- from this body width the runner-up turrets sit beside the strongest one, else below it
	RunnerHeight = 42,       -- one runner-up line (name, then its numbers); the turret card has room for two
	StageWidth = 124,        -- the strongest turret's 3D stage
	IconSize = 52,           -- glossy icons on the Luck and Coins cards
	TileIconSize = 32,
	BigText = 40,            -- Luck and Coins numbers
	TurretText = 30,         -- the strongest turret's damage
	TileText = 24,           -- tile numbers
	CaptionText = 13,        -- small captions in capitals (LUCK, COINS MADE, ...)
	Tint = 0.8,              -- transparency of a card's colour wash at its left edge (it fades out to the right)
	LuckColor = Color3.fromRGB(110, 235, 120),
	CoinColor = Color3.fromRGB(255, 214, 70),
	TurretColor = Color3.fromRGB(255, 150, 70),
	PullColor = Color3.fromRGB(190, 120, 255),
	PairColor = Color3.fromRGB(255, 205, 84),
	ChainColor = Color3.fromRGB(255, 120, 200),
	ModelYaw = 215, ModelPitch = 18, ModelFit = 1.0, ModelSway = 6, -- the turret's 3D picture (UIKit.modelIcon)
	-- tiles: icon (Data.Icons key) and colour per stat
	Tiles = {
		{ Key = "Kills", Text = "KILLS", Icon = "Kills", Color = Color3.fromRGB(196, 120, 255),
			Tip = "Monsters your turrets defeated this run" },
		{ Key = "Bosses", Text = "BOSSES", Icon = "Boss", Color = Color3.fromRGB(255, 96, 96),
			Tip = "Bosses defeated this run" },
		{ Key = "Damage", Text = "DAMAGE", Icon = "Damage", Color = Color3.fromRGB(255, 150, 70),
			Tip = "All the damage your turrets did this run" },
		{ Key = "Rolls", Text = "ROLLS", Icon = "Roll", Color = Color3.fromRGB(90, 190, 255),
			Tip = "How many times you rolled this run" },
		{ Key = "Deaths", Text = "DEATHS", Icon = "Revive", Color = Color3.fromRGB(236, 90, 120),
			Tip = "How many times you fell this run" },
	},
}

return RunStats
