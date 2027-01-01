-- GameConfig: global tuning numbers. Balancing goes here, never in game logic.

return {
	-- The new turrets (user request 2026-12-31, "replace all previous turrets with these ideas"; Shared.Turrets,
	-- docs/design-review/castle/TURRET-BUILD.md). false: the 88 old ones roll and show in the Index; the new ones exist
	-- (ItemCatalog.ById, the admin's ITEMS tab, saves) but can't be rolled. true: the new ones roll and the old ones are out
	-- of the game, also out of saves (ItemCatalog.Old, ProgressionService:MigrateRemovedItems). This one line is the switch;
	-- what goes with it: docs/design-review/castle/SWITCH.md.
	NewTurrets = true,

	-- What the turrets do together (user request 2026-12-31, "i want them to compliment eachother"; docs/design-review/castle/COMBOS.md,
	-- Data.Combos). false: fire, water, lightning and everything else work as they always did. true: coats, what sets them off, and
	-- the combo purse that pays for it (Services.Combos). The special rooms of a castle need this and Castle.On.
	Combos = false,

	-- Building your own castle (user requests 2026-12-31; docs/design-review/castle/PROPOSAL.md, BUILD.md part F). false:
	-- nothing of it runs, structures work as they always did. true: Services.CastleService builds, breaks and rebuilds
	-- castles out of the shapes in Data.CastleParts.Build.
	Castle = {
		On = false,
		-- true: the parts are shown as the plain boxes one bumps into, redder as they are hurt (to look for a fault in the rules).
		-- false: in cubes (Controllers.CastleCubesController), and the build screen's pictures and ghosts like them
		Plain = false,
		BuildRadius = 100, -- studs from the map centre a part may reach (every world is flat out to Map.CoreFlatRadius, 110)
		-- What holds a part up (Util.CastleGraph). A part on the ground stands. Higher up it stands on parts that stand, with at
		-- least Half of it over them, or it hangs on standing neighbours it touches over MinJoin steps (2.25 studs each), at
		-- most Reach parts out from one that is held up from below (so two towers can be 4 bridges, 72 studs, apart).
		Stand = { Half = 0.5, MinJoin = 2, Reach = 2 },
		-- Where a part goes when you point (Util.CastleJoin.Spot): it clicks onto a part within Range studs of the pointer. Among
		-- the spots near it the best is the nearest, where touching a part more (up to 3), lying in the middle of a side or flush
		-- with its corner, and standing the way it was turned count as this many studs nearer.
		-- On: a wall or a bridge that goes on from another one's end, in one line with it.
		-- NoDoor: a bridge at the corner of a room, where no door fits, counts as so much further off than one a step in.
		Snap = { Range = 14, Touch = 2, Line = 1.5, Turned = 6, On = 4, NoDoor = 6 },
		-- Castle size: how many parts a castle may have. Start, 1 more for every Every waves cleared in the run, at most Max.
		Size = { Start = 12, Every = 2, Max = 60 },
		-- Toughness: how much a wall can take (other shapes: x their Health in Data.CastleParts.Build). Start until the first
		-- structure is rolled; then Base x N ^ Exponent of the best structure rolled in the run ("1 in N"), x Rare when it is
		-- rarer than 1 in RareFrom (Legendary and up), x what its mutation and trait do to its health. Looks never count.
		-- It grows as a turret's DPS does (Data.TurretRoles.Balance: the same exponent, the same step at Legendary), and monsters
		-- grow with that: so a wall lasts about as long at wave 5, 30 and 90 for one who goes on rolling better structures. The
		-- balance model sets Base (tools/balance, MODEL.md "Castles").
		Tough = { Start = 260, Base = 170, Exponent = 0.45, RareFrom = 1e6, Rare = 5 },
		-- Today's structures of these kinds aren't placed any more: one builds the castle out of its own shapes instead, and the
		-- best structure rolled is its toughness. They stay in the bag to be sold, and go first when it is full. The other kinds
		-- (spiked rings, lightning fences, axe arches, bells, barracks) are placed as always, from the build screen.
		Replaces = { Wall = true, Barricade = true, Room = true, Platform = true },
		-- What stands of a part that is being broken, for turrets that look past it: in so many heights (Util.TurretSight), and
		-- turrets look again at most every SightEvery seconds
		Stumps = 8, SightEvery = 0.5,
		BuildInFight = true, -- new parts may go up during a wave too, where the castle's size has room and nothing broken lies
		KeepSlack = 1, -- studs a turret may stand into the place kept free before a doorway or over a ladder
		Designs = 3, DesignEvery = 0.12, -- saved castles a player has; seconds between two parts of one that is being put up
		HitHeight = 3, -- studs above a monster's feet: where its hits take the cubes out
		Tick = 0.1, -- seconds between two reports of the parts' health to the players
		RequestGap = 0.08, -- seconds between two of a player's building requests
		HandsASecond = 20, -- so often a second the server takes what a player has in their hand (CastleBuild.Hands.Every: they send about 8)
		Steps = 40, -- how many steps a player can take back (a whole row or design is one step)
		-- Where monsters go (Util.CastleNav, Services.CastleHunt), within Radius studs of the map centre. In studs of walking: a
		-- monster rather goes that far round than through a gate (Gate), a wall or room (Wall, and Weak more when it has a wall's
		-- whole health, so of two walls the weaker one) or a turret in its way (Other). Half round the biggest castle is about
		-- 300 studs: nobody breaks a wall while there is a way in or a gate, but a longer maze is broken through.
		-- Yard: a yard counts with so many spots (2.25 studs apart). Up: higher than this over the ground a player is on the
		-- castle, not beside it. Place: a player on open ground has moved on after so many steps (then the ways are worked out
		-- anew). GateEnd: how many steps before a gate one looks whether it leads out. Big: monsters with a bigger radius need
		-- three steps of room. Look: how far ahead a monster steers. Start: this near it takes on what it has to break.
		-- Slack: studs of room round a turret.
		Nav = {
			Radius = 115, Gate = 360, Wall = 720, Weak = 40, Other = 700, Yard = 4, Up = 6, Place = 3, GateEnd = 1, Big = 2.6,
			Look = 27, Start = 7, Slack = 0.8,
			-- the server's side: seconds between two looks of a monster, of a player's place, and the least between two new
			-- fields for a player who runs; work done a frame (new ways take about 45,000: 0.4 s)
			Every = 0.25, PlaceEvery = 0.25, FieldEvery = 0.6, Work = 1800, Forget = 3,
			-- a monster that couldn't move Jam studs for JamSeconds hits whatever it stands at
			Jam = 2, JamSeconds = 2.5, There = 12, -- (There: studs from a player in the open that count as being with them)
			Keep = 4, -- studs beyond its reach a monster may be pushed off before it lets go of a part
			FlyAhead = 6, FlyUp = 40, FlyDown = 20, -- flyers over a castle: studs they look ahead, studs a second up and down
			Direct = 25, -- a player this near on open ground is walked straight at
		},
	},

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
		WavesPerBoss = 10,
		WavesToClear = 100,
		CheckpointEvery = 25, -- solo only
		BaseInventorySlots = 30,
		-- seconds before the run's first wave when AUTO WAVE is on, counted from the moment everyone's First Round
		-- Buff is used (AutoRoll.FirstRoundRolls; otherwise: press START WAVE). Was 40 from the run start until
		-- 2026-12-18, when the 20 rolls (about 32 s) could still be rolling as the wave began.
		FirstWaveDelay = 15,
		-- Wave flow (user request 2026-12-14): a wave ends only when every enemy is dead; then everyone presses
		-- START WAVE (co-op: all players, READY n/m) unless they tick AUTO WAVE (profile Settings.AutoWaveOn), which
		-- starts the next wave after the world's BreakSeconds. A wave whose last enemies stop dying for
		-- StuckSeconds after spawning ended loses its non-boss stragglers (no rewards).
		AutoWaveDefault = false,
		StuckSeconds = 90,
		AutoStartOutsideStudio = false, -- until the lobby exists (Phase 8), live servers start a run on first join
		-- Wave clock (user request 2026-12-19, "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs
		-- that are alive in red and visible through walls"; Services.WaveClock, RunManager): every wave has Seconds from
		-- the moment it starts to kill all its monsters (the last wave of a world, WavesToClear, LastWaveSeconds: its
		-- monsters take about 110 s just to arrive). From AlertLeft seconds left every monster still alive glows red
		-- through walls and the clock on the wave card turns red. At 0:00 the monsters that are stuck (not moved
		-- StuckStuds in the last StuckSeconds while not attacking, shooting, being hit, held or thrown; bosses never
		-- count) are removed without rewards; if any monster is left, the run is lost (RunState EndReason "TimeUp").
		-- The clock stops while a rare-pull cutscene plays and while the revive offer is open. Admin TOOLS can switch
		-- it off for the server (nothing saved).
		WaveClock = {
			Enabled = true,
			Seconds = 120,
			LastWaveSeconds = 150,
			AlertLeft = 30,
			StuckStuds = 4,
			StuckSeconds = 20,
		},
	},

	-- Player movement (big maps). Sprint: hold Shift / click the gamepad's left stick; on phones push the movement
	-- stick to its edge (no RUN button since 2026-12-17, Controllers.SprintController).
	Player = {
		WalkSpeed = 24,
		SprintSpeed = 40,
		TouchRun = {
			-- How far the stick is pushed, 1 = at its edge (measured in Studio's iPhone 17 Pro emulator 2026-12-17):
			--   * Roblox's dynamic stick has no visible edge: its ThumbstickStart is a 0-size marker where the touch
			--     began, and the knob (ThumbstickEnd, 45 px on phones, 90 on big screens) follows the finger without a
			--     limit; its move vector is already 1 about 20 px out. So the edge is EdgeThumbs knob widths from
			--     where the touch began (72 px on a phone).
			--   * the classic fixed stick (a player setting): the knob's distance from its ring's centre in ring radii.
			-- There is no PlayerModule in PlayerScripts to ask for the move vector, so "moving" is the Humanoid's
			-- MoveDirection.
			RunAt = 0.95,  -- run from here
			WalkAt = 0.75, -- walk again below this (the gap stops flicker at the edge)
			EdgeThumbs = 1.6,
			MinMove = 0.05, -- a MoveDirection under this is standing still
			CheckSeconds = 0.05,
			-- PlayerGui.TouchGui.TouchControlFrame.<DynamicFrame>.<Ring> / <Thumb>, and the classic
			-- <ClassicFrame>.<Outer>.<Stick>
			DynamicFrame = "DynamicThumbstickFrame", Ring = "ThumbstickStart", Thumb = "ThumbstickEnd",
			ClassicFrame = "ThumbstickFrame", Outer = "OuterImage", Stick = "StickImage",
		},
	},

	-- Auto Roll (D3, free since 2026-12-13): on by default, players can pause it (profile Settings.AutoRollOn).
	-- During a wave (see FirstRoundRolls below) the server rolls for each player who can afford it, once per
	-- RevealSeconds + GapSeconds.
	AutoRoll = {
		DefaultOn = true,
		TickSeconds = 0.2, -- how often the server checks
		GapSeconds = 0.25, -- extra pause after each reveal so the result can be read
		-- extra pause after a rare pull (odds for the player, GameConfig.Reveal.GlowAt / CutsceneAt) so its
		-- full reveal plays before the next auto roll; those pulls also get the full build-up on the client
		RarePauseSeconds = { Glow = 1.6, Cutscene = 5.2 }, -- (the cutscenes' own lengths come from Shared.Util.PullMoment)
		FullWarnSeconds = 10, -- how often "Bag full: the weakest item is deleted" is shown (RollService:DiscardOverflow)
		-- Rolling only during waves (user request 2026-12-16, Shared.Util.RollGate): rolls happen from the moment a
		-- wave starts until its last monster dies; in the break they wait. Before the first wave of a run (also a run
		-- continued from a checkpoint) every player gets FirstRoundRolls rolls, the First Round Buff. The Nonstop
		-- Rolling pass (Data.Monetization, KeepRolling) rolls in breaks.
		-- User request 2026-12-18, "the start of every map needs 20 rolls or else how tf will someone play": the
		-- run's first wave waits until everyone's buff is used (RunManager, RunState BuffHold = buff rolls still to
		-- come; START WAVE shows them), and buff rolls roll even with AUTO paused. Only a player who can roll holds it
		-- (not a co-op player away from the ROLL STATION, nor a Nonstop owner, whose rolls don't use the buff), and
		-- after FirstRoundHoldMax seconds of the break the wave can start anyway, so nothing can stall a run.
		FirstRoundRolls = 20,
		FirstRoundHoldMax = 120,
		BreakNoteSeconds = 4, -- how often a refused roll request says why (a tap, a Jackpot), per player
	},

	-- Coins (D17, user request 2026-12-15: one currency instead of Coins + Cash): kept in the profile between runs
	-- (ServerScriptService.Services.Wallet; a new profile starts with ProfileTemplate.Coins). Earned from every kill
	-- (each player in the run gets the full reward), wave clears, boss bounties, world clears, selling items, daily
	-- rewards, quests and the Lucky Spin; spent on Dice and the upgrade tree. Only a rebirth resets them.
	-- Kill reward = enemy CoinReward x KillGrowthPerWave^(wave-1) x WorldMultiplier^(world-1) x horde share
	--   x the player's Coin multiplier (LuckService:CoinMultiplier) x augments; bosses x BossBounty.
	-- Wave clear = WaveClearBonus x WaveClearGrowthPerWave^(wave-1) x WorldMultiplier^(world-1) x Coin multiplier
	--   x Wave Bonus (LuckService:WaveBonusMult). Clearing a world pays ClearBonusFrac x the run's kill Coins.
	Coins = {
		KillGrowthPerWave = 1.04,
		WaveClearBonus = 30,
		WaveClearGrowthPerWave = 1.045,
		WorldMultiplier = 4,
		BossBounty = 3,
		ClearBonusFrac = 0.5,
	},

	-- Reveal size by effective odds (N / Luck).
	Reveal = {
		BaseSeconds = 1.2,     -- roll + reveal time at Roll Speed level 0 (also the min time between rolls); back to 1.2 since the bloom pop replaced the reel
		SkipOptions = { 0, 1e2, 1e3, 1e4, 1e6 }, -- choices for "skip animations below 1 in X" (1 in 10K keeps only the big cutscene)
		GlowAt = 1e3,         -- glow step; the cutscene wins from CutsceneAt, so with both at 1e3 there is no glow step any more
		CutsceneAt = 1e3,     -- full-screen cutscene from 1 in 1K for the player (D18, user decision 2026-12-15; was 1e6)
		MegaAt = 1e4,         -- the bigger cutscene from 1 in 10K (docs/design-review/roll-cutscene/BRIEF.md)
		ServerAnnounceAt = 1e6, -- message to everyone in the server (stayed at 1M when the cutscene moved to 1K)
		GlobalAnnounceAt = 1e9, -- MessagingService
		-- the SURGE / CATACLYSM on the server (Shared.Util.PullMoment, RollService, EnemyService)
		Moment = {
			TickerLead = 0.35,  -- the short ticker before the Jam (RollPresentation.Surge.Jam)
			ShieldPad = 0.6,    -- the player can't be hurt until the cutscene ends + this
			PausePad = 0.6,     -- Auto Roll waits the cutscene length + this
			FreezeRadius = 80,  -- CATACLYSM: monsters this close freeze from the Blackout to the Shatter
			KnockbackStuds = 25, KnockbackTime = 0.35, BossKnockback = 0.5,
			StunSeconds = 1.5,
			PillarLinger = 4,   -- the light column stays this long after the cutscene, for everyone
		},
	},

	Rebirth = {
		-- what each rebirth needs (Util.RebirthRules, user request 2026-12-14): rebirth 1 at wave 50, 2 at wave 100
		-- (World 1 cleared), 3 at World 2 cleared, 4 at World 4, 5 at World 8; every rebirth after that needs a
		-- fresh clear of RequiredWorldCleared. Only solo runs count (user decision 2026-12-16); co-op clears still
		-- unlock worlds.
		Steps = { { Wave = 50 }, { World = 1 }, { World = 2 }, { World = 4 }, { World = 8 } },
		RequiredWorldCleared = 8,
		LuckPerRebirth = 0.5,
		CoinsPerRebirth = 0.5, -- +50% Coins earned per rebirth
	},

	LuckySpin = {
		CooldownSeconds = 24 * 60 * 60,
		-- Prize wheel slices (in wheel order). Kind: Coins | Potion (PotionId) | TraitRerolls. Weight = pick weight.
		-- Spin tickets (data.SpinTickets, from daily rewards) give an extra spin while the free one is cooling down.
		Prizes = {
			{ Kind = "Coins", Amount = 500, Weight = 28, Label = "500 Coins" },
			{ Kind = "TraitRerolls", Amount = 2, Weight = 22, Label = "2 Trait Rerolls" },
			{ Kind = "Potion", PotionId = "Luck2x", Amount = 1, Weight = 20, Label = "Luck Potion" },
			{ Kind = "Potion", PotionId = "Speed2x", Amount = 1, Weight = 12, Label = "Speed Potion" },
			{ Kind = "Potion", PotionId = "Cash2x", Amount = 1, Weight = 10, Label = "Coin Potion" },
			{ Kind = "TraitRerolls", Amount = 5, Weight = 6, Label = "5 Trait Rerolls" },
			{ Kind = "Potion", PotionId = "SuperLuck", Amount = 1, Weight = 4, Label = "Super Luck Potion" },
			{ Kind = "Coins", Amount = 20000, Weight = 2, Label = "20K Coins" },
		},
	},

	-- The wave gamble (user requests 2026-12-19, "allow them to gamble levels foward. they can jump forward 5 levels,
	-- but if they lose they go back ten levels. and there's a 5 minute cooldown on the gamble", and 2026-12-31, "wait no
	-- that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10."; Services.
	-- WaveGamble, Util.WaveGambleRules, the JUMP chip under the wave card): nothing is left to chance. Pressed in a solo
	-- run's break after wave W, the next wave is W + Forward. Clear it and the run goes on from there; lose it and the
	-- run goes on at wave W - Back instead of ending.
	WaveGamble = {
		Enabled = true,
		Forward = 5,           -- the wave you jump to: this many after the last wave cleared (never the final wave)
		Back = 10,             -- lost: the next wave is this many before the last wave cleared
		CooldownSeconds = 300, -- real time, from the press and again from the end of the wave you jumped to; kept in
		                       -- the save, so leaving doesn't reset it
		FromWave = 11,         -- offered once the last wave cleared is at least this (11 - 10 = wave 1: a loss always
		                       -- costs all 10)
		MinJump = 2,           -- not offered when the jump would be shorter than this (after wave 98 the next wave is 99)
		SoloOnly = true,       -- in co-op it would move everyone's wave
		ConfirmSeconds = 4,    -- the first tap asks; a second tap within this jumps (as SELL UNUSED)
		LateSeconds = 1,       -- not offered when an AUTO WAVE countdown has less than this left (the press would come
		                       -- too late); a jump starts the countdown again
		LostSeconds = 1.6,     -- a lost jump: how long the card shows it (and counts back) before everyone stands at
		                       -- the spawn again and the break opens
		RequestGap = 0.5,      -- seconds between two requests from one player
	},

	-- Potions (boosts, feel pass 2026-12-14): drunk from the Boosts menu (MetaRequest "UsePotion"); each adds its
	-- Seconds to data.Boosts[id]. Effects multiply while the timer runs (solo only, D5): LuckMult (Luck),
	-- CoinMult (Coins earned; the Coin Potion keeps the id Cash2x for saves), RevealMult (seconds per roll: 0.5 = rolls twice as fast), MutationMult (mutation chance).
	-- Order = menu order; Icon = Data.Icons key; Color = accent in the Boosts menu and the boost tray.
	Potions = {
		Luck2x = { Name = "Luck Potion", Short = "2x Luck", LuckMult = 2, Seconds = 15 * 60, Order = 1, Icon = "PotionLuck", Color = Color3.fromRGB(88, 220, 92) },
		SuperLuck = { Name = "Super Luck Potion", Short = "3x Luck", LuckMult = 3, Seconds = 10 * 60, Order = 2, Icon = "PotionSuperLuck", Color = Color3.fromRGB(255, 120, 220) },
		Cash2x = { Name = "Coin Potion", Short = "2x Coins", CoinMult = 2, Seconds = 15 * 60, Order = 3, Icon = "PotionCash", Color = Color3.fromRGB(255, 200, 60) },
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
	EnemyDamageMult = 3, -- every enemy's damage (to players and to placed things) x this (user request 2026-12-14: "triple")
	-- Hordes (user request 2026-12-14: "20x the amount of mobs, make them 5x weaker"): every wave spawns CountMult times
	-- the normal number of mobs in the same time, each with HealthMult / DamageMult and RewardMult Coins.
	-- Bosses are unchanged. At most MaxAlive enemies at once (spawning waits); Spread = random start offset (studs).
	-- half as many monsters a wave, each twice as strong and worth twice the Coins (user 2026-12-16, "waves should be
	-- half the but twice as strong"; was 20x as many at 0.2 each): a wave's total health and Coins stay the same
	Horde = { CountMult = 10, HealthMult = 0.4, DamageMult = 0.4, RewardMult = 0.4, MaxAlive = 300, GroupSize = 4, Spread = 7,
		-- attack slots: at most this many enemies can hurt one player at a time (the rest of the crowd jostles around);
		-- an enemy keeps its slot while it keeps hitting within AttackerWindow seconds. Bosses always hit.
		MaxAttackersPerPlayer = 5, AttackerWindow = 1.6,
		-- personal space (user request 2026-12-14 "monsters shouldn't clump together"): every enemy keeps
		-- Radius x RadiusMult + Padding studs around it; overlapping enemies are pushed apart (bigger ones move less)
		-- at up to MaxPushSpeed studs/s. Flyers only push flyers. Cell = spatial grid size (studs).
		-- Rate: passes a second (the server moves monsters every frame; pushes at 30/s look the same and cost half)
		Separation = { Enabled = true, RadiusMult = 1.1, Padding = 0.8, Strength = 0.7, MaxPushSpeed = 16, Cell = 8, Rate = 30 },
		-- Monsters farther than Distance studs (flat) from every player have their model moved every Every-th frame
		-- (they still walk every frame): moving a monster costs per part, and far ones are small on screen
		FarMove = { Distance = 150, Every = 2 },
		-- a defence that kills as fast as monsters arrive shouldn't wait on the spawn clock (user request 2026-12-15,
		-- strong turrets "should all be able to clear any round ... incredibly fast"): while fewer than Below monsters
		-- are within Radius studs (flat) of the map centre or of a player (piling up at the base), groups come
		-- IntervalMult as far apart (MaxAlive still caps them; the ones still walking in don't count, so a defence
		-- that kills everything it reaches gets the whole wave sooner, and a struggling one keeps the normal pace).
		-- Meanwhile monsters farther than FarDistance from every player walk FarSpeedMult as fast (bosses don't).
		-- Linger: only monsters that stayed within Radius this many seconds count as piling up (walking in to a short-range
		-- turret and dying there doesn't; EnemyService:CountWithin)
		Rush = { Below = 30, Radius = 60, Linger = 4, IntervalMult = 0.2, FarSpeedMult = 2, FarDistance = 100 } },

	Placement = {
		-- How many turrets / structures a player may have placed at once (user decision 2026-12-13):
		-- turrets = BaseTurrets + TurretsPerRebirth x rebirths; structures = BaseStructures + 1 per
		-- StructureRebirthStep rebirths. Co-op uses the world's CoopPreset.Rebirths (default 0).
		-- Run slots (user request 2026-12-18, "unlock 1 new turret and 1 new structure every 25 rounds. so 3 becomes
		-- 4"): every WaveStep waves cleared in a run add 1 to both, at most WaveSlotsMax (waves 25, 50 and 75), on top
		-- of the rebirths (LuckService:WaveSlots; a CONTINUE or an admin start at a later wave has the slots its
		-- waves earned).
		-- Destroyed turrets/structures are gone for good (they never return to the bag).
		Limits = { BaseTurrets = 3, TurretsPerRebirth = 1, BaseStructures = 3, StructureRebirthStep = 2,
			WaveStep = 25, WaveSlotsMax = 3 },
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
		-- Fortresses (user request 2026-12-15, "no more tiny walls that are infinite tier... a large structure with multiple
		-- rooms, and the monster need to get through each room to actually topple it"): walls, barricades and rooms of
		-- FromTier and rarer are built as a grid of rooms (ItemCatalog sets item.Fortress and the footprint, ItemModels
		-- buildFortress, PlacementService cells). The health is split over the rooms (rooms boxed in on every side take
		-- InnerWeight shares); an enemy damages the room nearest to it, a room at 0 collapses into rubble (turrets on it drop
		-- off) and the enemies walk on to the next one. The structure topples when its last room falls.
		Fortress = {
			FromTier = 4, -- Epic
			Kinds = { Wall = true, Barricade = true, Room = true },
			Grid = { -- rooms across (X) x deep (Z), by tier order
				Wall      = { [4] = { 2, 1 }, [5] = { 3, 1 }, [6] = { 3, 1 }, [7] = { 4, 1 }, [8] = { 4, 1 }, [9] = { 4, 2 }, [10] = { 5, 2 } },
				Barricade = { [4] = { 2, 1 }, [5] = { 2, 1 }, [6] = { 2, 2 }, [7] = { 2, 2 }, [8] = { 3, 2 }, [9] = { 3, 2 }, [10] = { 3, 3 } },
				Room      = { [4] = { 2, 2 }, [5] = { 2, 2 }, [6] = { 3, 2 }, [7] = { 3, 3 }, [8] = { 3, 3 }, [9] = { 3, 3 }, [10] = { 3, 3 } },
			},
			Cell = { [4] = 11, [5] = 12, [6] = 13, [7] = 14, [8] = 15, [9] = 16, [10] = 17 }, -- room width (studs)
			HeightFrac = 0.72,      -- room height = width x this (a little lower for barricades)
			BarricadeHeight = 0.6,
			TowerHeight = 1.35,     -- corner rooms of grids 3+ wide or deep are towers this much taller
			KeepHeight = 1.6,       -- a room boxed in on every side is the keep
			InnerWeight = 2,        -- health shares of a boxed-in room (outer rooms take 1)
			Rubble = { Pieces = 7, Height = 0.18 }, -- server: a low mound of rubble where a room fell (height x room width)
			HideDelay = 0.3,        -- clients copy a falling room for the crumble, then the server puts its parts away
			Collapse = { Time = 1.1, Drop = 0.55, MaxParts = 45, Spin = 50, Shake = 0.35 }, -- client crumble (FortressFxController)
			-- stacking (2026-12-16): a room cut down to the deck under a stacked piece (or grown back) is pressed down / springs
			-- up on clients for Time seconds, past its height by Overshoot, with dust (x room width) and a clunk
			DeckFx = { Time = 0.3, Overshoot = 1.4, Dust = 0.55, Volume = 0.7, MaxAge = 1.5 },
		},
		-- falling stacks (user request 2026-12-15, PlacementService Fall/Settle): a stacked piece stands on everything under
		-- its footprint whose top meets its floor, and drops only when the last of them is gone
		Fall = {
			Gravity = 110,          -- studs/s² of the drop (the client animates it; the server moves it at once)
			Tolerance = 0.35,       -- a piece stands on another when its floor is this close to the other's top (studs)
			MinOverlapArea = 1,     -- ...and their footprints share at least this much (square studs)
			MinDrop = 0.5,          -- shorter drops just settle in place
			DamagePerStud = 0.025,  -- the landing knocks off this fraction of max health per stud fallen...
			MaxDamageFrac = 0.5,    -- ...at most this much (so only an already damaged piece breaks)
			PlayerPad = 0.8,        -- players this close to the landing footprint are moved out of the way...
			PushMargin = 2.5,       -- ...to this far outside its nearest free side (onto its roof if every side is blocked)
			Squash = 0.12,          -- client: the landing dip (fraction of the drop, at most 0.6 studs)
			SettleSeconds = 0.3,    -- client: dip and spring back after the landing
			-- turrets mounted on a structure that is destroyed drop onto what is under them (user request 2026-12-15):
			-- a free roof slot of your structure below, else the ground there or this close beside it (rings), else the bag
			TurretSearch = 24, TurretSearchStep = 3,
		},
		Connect = {
			Kinds = { Wall = true, Barricade = true, Room = true, Platform = true, Barracks = true },
			Distance = 4,         -- snaps when the piece is within this gap of a side (studs)
			ContactBonus = 2,     -- a spot touching more structures wins by this much per contact (studs)
			Magnet = 1.5,         -- pulls to a flush corner or the centre of the side within this (studs)
			MaxStackHeight = 40,  -- stacking: a stack's top may be at most this many studs above the ground (a fortress on a
			                      -- fortress fits: Infinite on Infinite tops out at 31, its deck is at 24, so a third storey up to 16 tall fits)
			MarkerRadius = 90,    -- build mode shows connectable sides within this distance
		},
		-- ways between rooms that touch (user request 2026-12-14): doorways through shared walls, a hatch and ladder
		-- between stacked rooms (PlacementService refreshPassages)
		Passages = {
			Enabled = true,
			Width = 4, Height = 6,     -- doorway through two side-by-side rooms' shared walls (studs)
			MinShared = 6,             -- the rooms must share at least this much wall
			Touch = 0.6,               -- rooms this close count as touching
			SameFloor = 0.75,          -- floor heights within this are the same floor
			Hatch = 4,                 -- square hatch through the lower roof and the upper floor
			LadderLift = 2.6,          -- the ladder sticks out this far above the upper floor
			LadderColor = Color3.fromRGB(122, 84, 52), RungColor = Color3.fromRGB(150, 108, 70),
		},
		RotateStep = 45,          -- degrees per rotate press (rooms use 90)
		GridSize = 2,             -- build mode snaps ground spots to this grid (studs)
		GridSnapDefault = true,   -- grid snap on when build mode opens (G / GRID button toggles)
		SlotSnap = 4,             -- turrets snap to a free room/platform slot within this distance (studs)
		-- Free mounts (user request 2026-12-31, "make sure u add palces to actually put the turrets, let turrets stick to
		-- sides of walls"): a turret hangs on the outside of any wall face, on a bracket, at the height you point at, or
		-- stands anywhere on a flat top. Every turret can, whatever its size. The maths is Util.MountMath, the checks
		-- PlacementRules.MountPlacement; the roof and wall slots stay and pull a turret in as magnets.
		Mounts = {
			Enabled = true,
			Grid = 1,               -- studs: a mount's U and V snap to this (from the middle of the face or the fortress room)
			MinHeight = 5,          -- a side mount's floor is at least this far above the structure's floor (as high as fits on
			                        -- a lower wall), so people and monsters on foot pass under it
			-- where turrets may go, by structure kind: "All" its four sides and its top, "Top" only its top (a platform's
			-- sides are open). Fortresses go by their Kind, room by room. A kind missing here takes no free mounts.
			Kinds = { Wall = "All", Barricade = "All", Room = "All", Platform = "Top" },
			-- studs kept free along the edge of a top where the turret fits inside (battlements, railings)
			TopInset = { Room = 1.6, Platform = 0.6, Fortress = 1.6 },
			SlotMagnet = 1.5,       -- pointing this close to a free slot puts the turret in the slot
			DoorMargin = 0.6,       -- studs kept clear round a door (its frame)
			-- a fortress's towers have a parapet that sticks out near their roof: a turret whose body reaches the band From
			-- studs under the roof hangs Out studs further out, clear of it (ItemModels FORT_LOOK.Parapet)
			Parapet = { Out = 0.7, From = 2.3 },
			GroundTolerance = 0.25, -- a hill may reach this far over a side mount's floor
			Clear = 1.5,            -- studs kept free under a side mount's floor when it is put up: room for its bracket
			-- the bracket (ItemModels.Bracket): a shelf as wide as the turret on two corbels. Shelf / Corbel: how thick the
			-- shelf is and how far the corbels hang under it, x the turret's width, between Min and Max studs. Into: studs it
			-- reaches into the wall
			Bracket = { Shelf = 0.11, ShelfMin = 0.5, ShelfMax = 1, Corbel = 0.3, CorbelMin = 1.2, CorbelMax = 2.4, Into = 1 },
			LedgeWidth = 4.4,       -- a room's wall-slot ledge: a wider turret gets a bracket round it and sits further out
		},
		MaxPlacedPerPlayer = 80,
		EnemyAttackRange = 1.5,   -- gap at which enemies hit a structure
		MendingRegenFraction = 0.01, -- base regen (fraction of max HP/s) for a Regen trait on an item with 0 regen (turrets only: structures don't heal since 2026-12-19)
		ChainRange = 18,          -- lightning jump distance
		ChainFalloff = 0.7,       -- damage multiplier per jump
		-- Turrets need a clear line (D38, user request 2026-12-19: "make it so that turrets cant shoot through walls, except
		-- for the structure they're standing on, make sure their range indicator shows their blind spots"; Util.TurretSight).
		-- A turret hits a monster only if the line from its eye to the monster's centre or to its head crosses no sight box.
		-- The structure it stands on and everything holding that one up never block it. Turrets never block.
		Sight = {
			Enabled = true, -- false: turrets shoot through everything again and rings show no blind spots (an A/B switch)
			-- how each structure kind blocks: "Box" its whole hitbox, "Deck" only the top DeckThickness studs (shots pass under
			-- a platform's deck, between its legs), "Solids" only its solid parts (an axe arch's legs, a fence's pylons),
			-- false never (low or open). Fortresses always block room by room (a fallen room doesn't, a room cut down to the
			-- deck only that high). A kind missing here blocks with its hitbox.
			Kinds = {
				Wall = "Box", Barricade = "Box", Room = "Box", Barracks = "Box", Platform = "Deck",
				AxeArch = "Solids", ShockFence = "Solids",
				Spikes = false, LaunchPad = false, Bell = false, Brazier = false,
			},
			DeckThickness = 1,
			-- true: a turret also shoots past every structure joined to the one it stands on (side by side, within JoinStuds,
			-- top under its eye), like the gunner's see-through (Data.Manning SeeThrough). Off: only the structure it stands on
			-- and what holds that one up, as the user asked.
			Joined = false, JoinStuds = 1,
			-- true: in a castle (Castle.On, never without) turrets see and hit through every wall while the wave clock's red
			-- alert is on (the last 30 seconds: what glows red through the walls for the player, D36), with what they roll along
			-- the ground too. The range ring doesn't change. Off: it saves hardly any run (docs/design-review/balance/MODEL.md
			-- section 8: the monsters left at the end stand in plain sight, the turrets are too weak for them).
			Alert = false,
			EyeUp = 1,         -- the eye: this far above the turret's hitbox centre (where its range has always been measured from)
			Head = 0.8,        -- a monster's head: this share of its root height above its centre...
			FlyerHead = 0.8,   -- ...flyers: this share of their radius above their centre
			Bins = 180,        -- angle buckets of a turret's view (2 degrees): a monster is checked only against the boxes in its bucket
			Margin = 1.25,     -- a turret's view keeps the boxes within range x Margin + 8 studs (weather and augments change range)
			MaxTests = 4000,   -- safety cap: box tests in one look of one turret; past it the rest count as hidden for that look
			-- the range ring shades what the turret can't hit (Controllers.SightShade: placing, dragging from the hotbar, a
			-- clicked turret), for a monster CentreY / HeadY above the ground (a 5-stud monster)
			Ring = {
				CentreY = 2.5, HeadY = 4.5,
				Samples = 180,     -- angles round the ring (plus the corners and edges of every box)
				Simplify = 0.25,   -- studs: the shading's outline is straightened within this
				MinLength = 0.5,   -- blind stretches shorter than this along a line aren't drawn
				MaxTriangles = 180,
				Refresh = 0.12,    -- seconds: worked out again at most this often while the ring moves...
				Idle = 1,          -- ...and this often while it stands still (structures change)
				PieceCache = 0.3,  -- seconds: the placed structures are read again at most this often
				Lift = 0.12,       -- studs above the ring's plane (just over its disc)
				Thickness = 0.04,
				-- a dark see-through shade, like a shadow cast on the ring (0.5 until 2026-12-31: too faint over the Neon disc)
				Color = Color3.fromHex("0C0C0E"), Transparency = 0.35, Material = Enum.Material.SmoothPlastic,
			},
		},
	},

	-- Spiked rings (structure Kind "Spikes", user request 2026-12-16, "u can add some structures that might damage them
	-- though, like a large spiked ring"; lanterns were removed the same day). A round ring of spikes with a gap at its
	-- front for players; monsters can't walk into it (a round solid, EnemyService pushOut) and those within AttractRadius
	-- go for it. Every TickSeconds each ring hurts up to MaxTargets (+ MaxTargetsPerTier per tier above Common) ground
	-- monsters whose edge is within Reach studs of it and whose height overlaps its spikes (flyers fly over; bosses are
	-- hurt). Damage per second to each = DpsFrac x the DPS a turret of the same Chance fires with (Data.TurretRoles
	-- Balance: BaseDps x Chance^Exponent x TierDpsMult x FireRateMult x DamageMult, role x1); ItemCatalog stores it as
	-- item.Stats.Damage, so mutations and traits apply and the bag / Index / tag show it. Turret buffs don't apply.
	-- Kills pay like turret kills (EnemyService:Damage with the ring's owner as the source). StructureEffectService;
	-- clients draw the stabs (StructureFxController, sound Audio.Sfx.SpikeHit).
	Spikes = {
		TickSeconds = 0.25,
		DpsFrac = 0.35,
		Reach = 1.5,          -- studs between a monster's edge and the ring's edge that still count as touching
		-- Each ring's size follows its own odds (user request 2026-12-17, "also as the rarity goes up,the thorn rings
		-- should get bigger"; until then every ring of a tier had the tier's size, 12 to 36 studs): entry k is the
		-- diameter / spike height (studs) at the commonest odds of tier k (Rarities MinChance), entry 11 at the top of
		-- Infinite; a ring in between is placed by log10 of its Chance (ItemCatalog applySpikes). Thorn Ring (1 in 6)
		-- is 14 studs across, Endless Thornwheel (1 in 1e23) 75.
		DiameterCurve = { 12, 15, 19, 23, 28, 34, 41, 49, 58, 68, 78 },
		HeightCurve = { 4.5, 5.2, 6, 6.8, 7.6, 8.5, 9.5, 10.6, 11.8, 13.2, 14.6 },
		-- monsters hurt at once: this many per stud across (the old fixed sizes had 0.42 to 0.5), at least MinTargets,
		-- so a bigger ring hurts more of them (Thorn Ring 6, Endless Thornwheel 31)
		TargetsPerStud = 0.42, MinTargets = 6,
		-- by tier order (Common .. Infinite): how far past its rim a ring pulls monsters in (studs; PlacementService
		-- measures from the nearest point of the ring)
		Attract = { 18, 20, 22, 25, 28, 30, 33, 35, 38, 40 },
		DoorWidth = 4.5,      -- the gap at the ring's front (model -Z) players walk in through (studs; ItemModels)
		-- Turrets inside a ring (user request 2026-12-17, "i should be able to place turrets withjin spike rings"): a
		-- ground turret whose whole footprint is within the ring's open middle (ItemModels.SpikeClear: inside the base
		-- ring and the spikes' feet, less this margin) can stand there, and a ring can go round such turrets; both
		-- stand on the same floor. Monsters can't get in, so they can't hit those turrets until the ring is gone.
		InnerMargin = 0.3,
		FxPoints = 3,         -- clients get up to this many stab points per tick (sparks + a soft hit sound)
		LogSeconds = 5,       -- Studio only: each ring prints its damage per second and kills this often (0 = off)
	},

	-- Player combat (Phase 5)
	Combat = {
		PlayerMaxHealth = 100,
		PlayerHealthGrowthPerWave = 1.025, -- matches enemy damage growth so late waves stay fair
		DamageTakenMult = 0.4,    -- enemies deal this fraction of their Damage to players
		BossDamageTakenMult = 0.25, -- bosses deal this fraction of their Damage to players
		FinalBossDamageTakenMult = 0.097, -- the last boss (wave WavesToClear) deals this fraction of its Damage to players instead: 2 hits kill you with no Health upgrades, in every world (WaveMath.PlayerHitMult; balance model, targets FinalBossHits)
		StructureDamageMult = 0.032, -- a monster's hit on placed things = its Damage x the world's monster strength x this (WaveMath.StructureDamage; balance model)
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
		-- enemies start this far from the map centre along each gate route, out of a glowing rift (user request
		-- 2026-12-14: spawn closer, not at the map edges; the gates stand at 480). nil = at the gates.
		SpawnDistance = 240,
		-- Column: a soft pillar of light in the rift's colour, so an open side is seen from the plaza over the hills
		-- (two beams that fade out upwards: a wide faint one and a thin core)
		Rift = { Radius = 6, Shards = 11, Rocks = 7, MoteRate = 12, BurstCount = 14, LightRange = 18, LightBrightness = 2,
			Column = { Height = 70, Width = 9, Transparency = 0.72, CoreWidth = 2.5, CoreTransparency = 0.45 } },
	},

	-- The sides monsters come from (user request 2026-12-31: "right now the monsters just rush in from 4 different poihnts on
	-- the map, but i feel like it's just kind of brain dead with no strategy"; Util.SideRules, Services.SpawnSides). OpenAt:
	-- the wave each side opens with. The first is drawn at random each run, each next one is a neighbour of the open ones;
	-- a side that opened stays open. 26, 51 and 76 are the waves that bring a new cast (D35) and the ones after your new
	-- turret and structure slot (D4), so a new side always comes with something new to hold it with. A world can have its
	-- own: Worlds.<w>.Waves.SidesOpenAt.
	Sides = { OpenAt = { 1, 26, 51, 76 } },

	-- Structures that hurt monsters by doing something you can see (user request 2026-12-16, "i just need u to come
	-- up with more creative ideas thatn just blocks of buildings"): Pendulum Axe Arches, Lightning Fences and Flame
	-- Braziers. Items in Data.Traps; Util.TrapRules turns these numbers into each item's shape and stats;
	-- StructureEffectService does the damage, StructureFxController draws it. One hit = DpsFrac x the DPS a turret of
	-- the same Chance fires with (Data.TurretRoles Balance, role x1) x the seconds before the same monster can be hit
	-- again, so a monster that stays in reach takes DpsFrac x that DPS a second (item.Stats.Damage = one hit; mutations
	-- and traits apply, turret buffs don't). Kills pay like turret kills. Lists are by tier order (Common .. Infinite).
	-- Only the solid parts block monsters (the legs, the pylons, the stand); none of them pulls monsters in.
	Traps = {
		-- Kind "AxeArch": monsters walk under the arch; a heavy axe swings across the opening on a fixed clock (server
		-- time, so every client sees the same swing) and chops each ground monster it passes, once a pass. Two blades a
		-- quarter swing apart from Mythic. The opening is as wide as the swing needs (Util.TrapRules).
		AxeArch = {
			TickSeconds = 0.25,
			DpsFrac = 0.8,
			Arm = { 9, 9.5, 10, 10.8, 11.6, 12.6, 13.8, 15, 16.4, 18 },       -- pivot to the edge (studs)
			Swing = { 35, 35, 34, 34, 33, 33, 32, 31, 30, 30 },               -- degrees either side of straight down
			SwingSeconds = { 1.1, 1.05, 1, 0.95, 0.9, 0.9, 0.85, 0.85, 0.8, 0.8 }, -- one pass from side to side
			Leg = { 2.4, 2.5, 2.6, 2.8, 3, 3.2, 3.4, 3.6, 3.8, 4 },          -- each leg's width (studs)
			Depth = { 4, 4.2, 4.4, 4.8, 5.2, 5.6, 6, 6.4, 6.8, 7.2 },
			Blades = { 1, 1, 1, 1, 1, 2, 2, 2, 2, 2 },
			MaxTargets = 5, MaxTargetsPerTier = 1, -- monsters one blade hits in a pass
			BladeGap = 1.1,    -- the edge's lowest point above the ground (studs)
			EdgeMargin = 0.35, -- the head stays this far from the legs at the end of a swing
			Reach = 1.4,       -- monsters whose edge is within this of the blade's plane are in its way (studs)
			FxPoints = 4,      -- hit points sent to clients per tick (sparks + a chop sound)
			LogSeconds = 5,    -- Studio only: each one prints its damage per second and kills this often (0 = off)
		},
		-- Kind "ShockFence": two pylons with arcs between them; a monster crossing the line between them (or standing
		-- on it) is zapped, and the zap jumps on to Chains more monsters near it. The arcs run from knee height to
		-- under the pylon caps, where fliers fly, so it zaps fliers too (the other traps only hurt monsters on foot).
		ShockFence = {
			TickSeconds = 0.25,
			DpsFrac = 0.6,
			Length = { 18, 20, 22, 24, 26, 28, 31, 34, 37, 40 },              -- pylon to pylon, outside to outside
			Pylon = { 2.4, 2.5, 2.6, 2.8, 3, 3.2, 3.4, 3.6, 3.8, 4 },        -- square pylons (studs)
			Height = { 12, 12.4, 12.8, 13.2, 13.6, 14.4, 15.2, 16, 16.8, 17.6 },
			Wires = { 2, 2, 3, 3, 3, 4, 4, 4, 5, 5 },                       -- arcs, from WireLow to TopGap under the top
			ZapSeconds = { 1, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.65, 0.6, 0.55 }, -- before the same monster is zapped again
			Chains = { 0, 1, 1, 1, 2, 2, 2, 3, 3, 4 },                      -- each zap jumps on to this many more
			ChainRange = 12, ChainFalloff = 0.7, -- studs per jump; each jump hits for this share of the one before
			MaxZaps = 4, MaxZapsPerTier = 1,     -- zaps in one tick (not counting the jumps)
			WireLow = 1.6, TopGap = 1.6,
			Reach = 0.8,       -- monsters whose edge is within this of the line are touching it (studs)
			FxPoints = 4,
			LogSeconds = 5,
		},
		-- Kind "Brazier": when a monster on foot is within Radius, it bursts and a ring of fire runs out over the ground
		-- to Radius, hurting each monster it passes once; then it cools down for BurstSeconds. A second ring follows
		-- from Mythic. It doesn't pull monsters in: the spiked rings do that, a brazier its own fire reaches past
		-- doesn't need to, and one the whole horde ran at would be torn down at once.
		Brazier = {
			TickSeconds = 0.25,
			DpsFrac = 0.3,
			Stand = { 4.6, 4.9, 5.2, 5.6, 6, 6.4, 6.8, 7.2, 7.6, 8 },           -- the stand's width (round to monsters)
			Height = { 5.4, 5.7, 6, 6.4, 6.8, 7.2, 7.6, 8, 8.4, 8.8 },          -- the bowl's rim above the ground
			Radius = { 12, 13, 14, 15, 17, 19, 21, 23, 25, 28 },              -- how far the fire runs (from the middle)
			BurstSeconds = { 4, 3.8, 3.6, 3.4, 3.2, 3, 2.8, 2.6, 2.4, 2.2 },
			Rings = { 1, 1, 1, 1, 1, 2, 2, 2, 2, 2 },
			SecondDelay = 0.35, SecondFrac = 0.5, -- the second ring runs out this much later and hits for this share
			RingSeconds = 0.55,   -- the ring takes this long to reach Radius
			MaxTargets = 6, MaxTargetsPerTier = 1, -- monsters one ring hits
			Below = 3, Above = 3, -- the fire reaches monsters whose feet are within this of the brazier's foot (studs)
			LogSeconds = 5,
		},
	},

	-- Lobby and parties (Phase 8)
	Lobby = {
		MaxPartySize = 4,
		StartCountdown = 5,       -- seconds after the leader presses Start
		ArrivalTimeout = 25,      -- run servers start once the whole party arrived, or after this many seconds
	},
	Coop = {
		TerminalRange = 18,       -- studs from the roll station (the co-op base terminal) to roll
	},

	-- The play log (Services.PlayLog): one row a wave of every real run, for the balance model (user 2026-12-18,
	-- "the game is still way too easy ... what kind of stats can i collect for u to balance change this stuff").
	-- It writes to the Output and ServerStorage.PlayLog; nothing is saved or sent anywhere.
	PlayLog = {
		Studio = true,            -- on in Studio playtests
		Live = false,             -- on in live servers too
		NearRadius = 12,          -- studs: a monster this close to you counts as one that reached you
		Sample = 0.25,            -- seconds between looks at where the monsters are
		MaxRows = 4000,           -- rows kept in ServerStorage.PlayLog (oldest dropped)
		Readable = true,          -- also a short line a wave in plain words
	},
}
