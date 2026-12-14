-- GameConfig: global tuning numbers. Balancing goes here, never in game logic.

return {
	-- Difficulty: multiplier = 1 + PerExtraPlayer * (players - 1). Enemy health only.
	Difficulty = {
		PerExtraPlayer = 0.75,
	},

	-- Roll cost in Coins = floor(Base * Growth ^ (wave - 1)).
	-- Rolls are free (user decision 2026-12-13): Base 0. Auto Roll is paced by the reveal and the bag.
	RollCost = {
		Base = 0,
		Growth = 1.025,
	},

	-- Coins earned when selling an item = floor(SellBase * Chance ^ SellExponent).
	Selling = {
		SellBase = 5,
		SellExponent = 0.35,
		PlacedSellFrac = 1,   -- selling a placed turret/structure gives this fraction of its sell value (augments still apply)
		PlacedSellGap = 0.25, -- min seconds between sell requests for placed items
	},

	-- Floating damage numbers and world health bars (client visuals; the server batches damage per enemy).
	DamageNumbers = {
		BatchSeconds = 0.15,   -- server sums damage per enemy over this window
		MaxPerPacket = 24,     -- entries per DamageFx packet (unreliable remotes are size-limited)
		ShowDistance = 120,    -- client shows numbers only this close to the camera
		MaxOnScreen = 40,      -- oldest numbers are removed past this count
		Lifetime = 0.9,        -- seconds a number floats before it is gone
		BigHitFraction = 0.25, -- a batch dealing this fraction of the enemy's max health is shown as a big hit
		Colors = {
			Turret = Color3.fromRGB(255, 225, 90),
			Mine = Color3.fromRGB(255, 140, 60),
			Other = Color3.fromRGB(200, 200, 220),
			Big = Color3.fromRGB(255, 80, 80),
		},
	},
	HealthBars = {
		EnemyShowDistance = 150,  -- non-boss enemy bars (shown only once damaged)
		PlacedShowDistance = 120, -- placed turret/structure bars (shown only while damaged)
	},

	Run = {
		StartingCoins = 300,
		WavesPerBoss = 10,
		WavesToClear = 100,
		CheckpointEvery = 25, -- solo only
		BaseInventorySlots = 30,
		FirstWaveDelay = 40,          -- seconds before wave 1
		AutoStartOutsideStudio = false, -- until the lobby exists (Phase 8), live servers start a run on first join
	},

	-- Cash payout = floor(PerWave * waves * WorldMultiplier ^ (world - 1)), for waves since the last payout.
	Cash = {
		PerWave = 25,
		WorldMultiplier = 4,
	},

	-- Player movement (big maps). Sprint: hold Shift / gamepad L3 / on-screen button.
	Player = {
		WalkSpeed = 24,
		SprintSpeed = 40,
	},

	-- Auto Roll (D3, free since 2026-12-13): on by default, players can pause it (profile Settings.AutoRollOn).
	-- During a run the server rolls for each player who can afford it, once per RevealSeconds + GapSeconds.
	AutoRoll = {
		DefaultOn = true,
		TickSeconds = 0.2, -- how often the server checks
		GapSeconds = 0.25, -- extra pause after each reveal so the result can be read
		-- extra pause after a rare pull (odds for the player, GameConfig.Reveal.GlowAt / CutsceneAt) so its
		-- full reveal plays before the next auto roll; those pulls also get the full build-up on the client
		RarePauseSeconds = { Glow = 1.6, Cutscene = 5.2 },
		FullWarnSeconds = 10, -- how often "Bag full: Auto Roll paused" is shown while the bag is full
	},

	-- Coins (per run). Kill reward = enemy CoinReward x KillGrowth^(wave-1); wave clear bonus likewise.
	Coins = {
		KillGrowthPerWave = 1.04,
		WaveClearBonus = 30,
		WaveClearGrowthPerWave = 1.045,
	},

	-- Reveal size by effective odds (N / Luck).
	Reveal = {
		BaseSeconds = 2.4,     -- roll + reveal time at Roll Speed level 0 (also the min time between rolls); the reel uses ~60%
		SkipOptions = { 0, 1e2, 1e3, 1e6 }, -- choices for "skip animations below 1 in X"
		GlowAt = 1e3,
		CutsceneAt = 1e6,     -- plus server announcement
		GlobalAnnounceAt = 1e9, -- MessagingService
	},

	Rebirth = {
		RequiredWorldCleared = 8,
		LuckPerRebirth = 0.5,
		CashPerRebirth = 0.5,
	},

	LuckySpin = {
		CooldownSeconds = 24 * 60 * 60,
		-- Prize wheel slices (in wheel order). Kind: Cash | Potion (PotionId) | TraitRerolls. Weight = pick weight.
		-- Spin tickets (data.SpinTickets, from daily rewards) give an extra spin while the free one is cooling down.
		Prizes = {
			{ Kind = "Cash", Amount = 250, Weight = 28, Label = "250 Cash" },
			{ Kind = "TraitRerolls", Amount = 2, Weight = 22, Label = "2 Trait Rerolls" },
			{ Kind = "Potion", PotionId = "Luck2x", Amount = 1, Weight = 20, Label = "Luck Potion" },
			{ Kind = "Potion", PotionId = "Speed2x", Amount = 1, Weight = 12, Label = "Speed Potion" },
			{ Kind = "Potion", PotionId = "Cash2x", Amount = 1, Weight = 10, Label = "Cash Potion" },
			{ Kind = "TraitRerolls", Amount = 5, Weight = 6, Label = "5 Trait Rerolls" },
			{ Kind = "Potion", PotionId = "SuperLuck", Amount = 1, Weight = 4, Label = "Super Luck Potion" },
			{ Kind = "Cash", Amount = 10000, Weight = 2, Label = "10K Cash" },
		},
	},

	-- Potions (boosts, feel pass 2026-12-14): drunk from the Boosts menu (MetaRequest "UsePotion"); each adds its
	-- Seconds to data.Boosts[id]. Effects multiply while the timer runs (solo only, D5): LuckMult (Luck),
	-- CashMult (Cash earned), RevealMult (seconds per roll: 0.5 = rolls twice as fast), MutationMult (mutation chance).
	-- Order = menu order; Icon = Data.Icons key; Color = accent in the Boosts menu and the boost tray.
	Potions = {
		Luck2x = { Name = "Luck Potion", Short = "2x Luck", LuckMult = 2, Seconds = 15 * 60, Order = 1, Icon = "PotionLuck", Color = Color3.fromRGB(88, 220, 92) },
		SuperLuck = { Name = "Super Luck Potion", Short = "3x Luck", LuckMult = 3, Seconds = 10 * 60, Order = 2, Icon = "PotionSuperLuck", Color = Color3.fromRGB(255, 120, 220) },
		Cash2x = { Name = "Cash Potion", Short = "2x Cash", CashMult = 2, Seconds = 15 * 60, Order = 3, Icon = "PotionCash", Color = Color3.fromRGB(255, 200, 60) },
		Speed2x = { Name = "Speed Potion", Short = "2x Roll Speed", RevealMult = 0.5, Seconds = 15 * 60, Order = 4, Icon = "PotionSpeed", Color = Color3.fromRGB(80, 180, 255) },
		Mutation2x = { Name = "Mutation Potion", Short = "2x Mutations", MutationMult = 2, Seconds = 15 * 60, Order = 5, Icon = "PotionMutation", Color = Color3.fromRGB(190, 120, 255) },
	},
	-- Boost timers run only while they can help: during a solo run (not in the lobby, not in co-op, D5).
	BoostTimersOnlyInSoloRuns = true,

	-- Augments (Phase 7): offered after every boss wave.
	AugmentChoices = 3,
	AugmentPickSeconds = 30, -- a random pick is made for players who don't choose in time

	-- Placing turrets and structures (Phase 4)
	EnemyHealthMult = 10, -- every enemy's health x this (user request 2026-12-13: "mobs 10 times stronger")

	Placement = {
		-- How many turrets / structures a player may have placed at once (user decision 2026-12-13):
		-- turrets = BaseTurrets + TurretsPerRebirth x rebirths; structures = BaseStructures + 1 per
		-- StructureRebirthStep rebirths. Co-op uses the world's CoopPreset.Rebirths (default 0).
		-- Destroyed turrets/structures are gone for good (they never return to the bag).
		Limits = { BaseTurrets = 3, TurretsPerRebirth = 1, BaseStructures = 3, StructureRebirthStep = 2 },
		-- EQUIP BEST: free spots are searched in rings around the player (Start..Max studs, Step apart)
		EquipBest = { RingStart = 8, RingStep = 6, RingMax = 50, PerRing = 12 },
		MaxRadius = 420,          -- studs from the map centre where players may build
		SpawnClearance = 55,      -- no building this close to an enemy spawn
		MaxFoundation = 14,       -- max height difference under a footprint (studs)
		FoundationMaterial = Enum.Material.Cobblestone,
		FoundationColor = Color3.fromRGB(130, 125, 120),
		TurretSize = Vector3.new(4, 5, 4), -- hitbox of every turret
		-- Universal connections (PlacementRules.Snap): every structure of these kinds snaps flush
		-- against a side of any placed one (wall lines, L/T corners, walls off rooms, room rows).
		Connect = {
			Kinds = { Wall = true, Barricade = true, Room = true, Platform = true, Lantern = true },
			Distance = 4,         -- snaps when the piece is within this gap of a side (studs)
			ContactBonus = 2,     -- a spot touching more structures wins by this much per contact (studs)
			Magnet = 1.5,         -- pulls to a flush corner or the centre of the side within this (studs)
			MaxStackHeight = 40,  -- stacking: a stack's top may be at most this many studs above the ground
			MarkerRadius = 90,    -- build mode shows connectable sides within this distance
		},
		RotateStep = 45,          -- degrees per rotate press (rooms use 90)
		GridSize = 2,             -- build mode snaps ground spots to this grid (studs)
		GridSnapDefault = true,   -- grid snap on when build mode opens (G / GRID button toggles)
		SlotSnap = 4,             -- turrets snap to a free room/platform slot within this distance (studs)
		MaxPlacedPerPlayer = 80,
		EnemyAttackRange = 1.5,   -- gap at which enemies hit a structure
		MendingRegenFraction = 0.01, -- base regen (fraction of max HP/s) for a Regen trait on an item with 0 regen
		ChainRange = 18,          -- lightning jump distance
		ChainFalloff = 0.7,       -- damage multiplier per jump
		MineTriggerFraction = 0.5, -- mine goes off when an enemy is within BlastRadius x this
	},

	-- Player combat (Phase 5)
	Combat = {
		PlayerMaxHealth = 100,
		PlayerHealthGrowthPerWave = 1.025, -- matches enemy damage growth so late waves stay fair
		DamageTakenMult = 0.4,    -- enemies deal this fraction of their Damage to players
		BossDamageTakenMult = 0.25, -- bosses deal this fraction of their Damage to players
		MaxDamageReduction = 0.8, -- cap for damage reduction augments (Iron Skin)
		ReachHeight = 12,         -- enemies reach players within this height difference
		ReviveShieldSeconds = 4,  -- ForceField after a revive / Second Wind
		AggroRadius = 12,         -- enemies attack players this close
		LeashRadius = 26,         -- and give up past this distance
		RegenDelaySeconds = 6,    -- out-of-combat time before health regenerates
		RegenPerSecond = 0.04,    -- fraction of max health per second
		RespawnSeconds = 5,
	},

	-- Enemies hunt the players (D7: no Core). EnemyService.
	Hunt = {
		ChaseRadius = 140,        -- an enemy on its gate route starts chasing a living player this close
		RouteEndRadius = 30,      -- gate routes end this far from the map centre, then enemies chase
		RepathSeconds = 1,        -- re-path toward the hunted player this often
		RepathJitter = 0.4,       -- random extra delay so re-paths are staggered
		DirectRadius = 25,        -- within this (and line of sight) walk straight at the player
		MaxRepathsPerFrame = 3,   -- hunt re-evaluations per frame (CPU cap)
		MaxPathsInFlight = 6,     -- path requests running at once
	},

	-- Lobby and parties (Phase 8)
	Lobby = {
		MaxPartySize = 4,
		StartCountdown = 5,       -- seconds after the leader presses Start
		ArrivalTimeout = 25,      -- run servers start once the whole party arrived, or after this many seconds
	},
	Coop = {
		TerminalRange = 18,       -- studs from the base shop terminal to roll / buy run upgrades
	},
}
