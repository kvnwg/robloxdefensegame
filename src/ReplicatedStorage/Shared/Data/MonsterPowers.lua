-- MonsterPowers: what each monster power does (user request 2026-12-18, "also i need more monster variance, playing
-- against the same monsters for 100 rounds is so boring"; plan and contract in docs/design-review/monster-variety/).
--
-- A monster's Abilities list (Data.Enemies) names its powers. Its own Power = { <Name> = { ... } } table overrides
-- these defaults key by key, and a power's Boss table overrides them again when the monster is a boss (a monster's
-- own Power.<Name>.Boss wins over both). FromWave = <wave>: the power only works from that wave on (named FromWave
-- because Burrow already has a From, a distance).
-- Server: Services.MonsterPowers decides everything. Clients: Controllers.MonsterFxController draws it from model
-- attributes (every telegraph a player must react to) and the Remotes.MonsterFx unreliable event (the rest).
-- Times in seconds, distances in studs, Mult = times the monster's own number, Frac = share of max health.
local MonsterPowers = {
	TickHz = 5, -- a power thinks at most this often per monster (staggered), so 300 monsters stay smooth
	ShowRadius = 160, -- clients draw power effects (bubbles, trails, rings) only this close to the camera
	MaxExtraAlive = 60, -- splits and summons stop when this many monsters past GameConfig.Horde.MaxAlive are alive
	Send = { Radius = 240, Stale = 0.5 }, -- Remotes.MonsterFx: events this close to a player; dropped when this late

	-- Stops and paws, then dashes at its target in a straight line; the first thing it hits takes a big hit.
	Charge = {
		MinRange = 12, MaxRange = 30, -- its target (structure or player) is this far ahead
		Windup = 0.55, -- stands and paws (attribute ChargeAt)
		SpeedMult = 3, Dash = 1.2, -- dash speed and longest dash
		HitMult = 2, -- the first thing it hits takes this times its hit
		HitReach = 1.5, -- it hits a player this close past the edge of its body
		Cone = 30, -- a structure counts as ahead of it within this many degrees either side of where it faces
		Daze = 0.6, -- stands dazed after the hit
		Cooldown = 5,
		Boss = { Windup = 0.9, Dash = 1.6, Plough = true }, -- bosses plough on through regular structures, hitting each
	},

	-- Jumps over what blocks it, or at a target in range, in an arc (EnemyService knock arc).
	Leap = {
		MinRange = 14, MaxRange = 40,
		Height = 10, Seconds = 0.9,
		Past = 4, -- lands this far past the structure it jumps
		Cooldown = 6,
		Boss = { Height = 14, Seconds = 1.1, LandRadius = 12 }, -- bosses land with a small slam (Slam numbers)
	},

	-- On death it splits into Count copies: its Minion (an Enemies id) or, with none, itself at SizeMult. Copies split
	-- again only when their own data has Split (a copy of itself never does).
	Split = {
		Count = 2,
		HealthFrac = 0.35, -- each copy's max health = this share of the parent's max (also with a Minion id)
		SizeMult = 0.6, -- only when it splits into itself
		CoinFrac = 0.3, -- the copies pay this share of their own Coins
		Spread = 3, -- copies land this far apart
	},

	-- Bombers: run at the nearest structure, light a fuse in reach, blow up.
	Explode = {
		TargetRadius = 90, -- picks the nearest structure this close (a player if there is none)
		Reach = 3, -- lights its fuse this close to the structure's edge (or the player)
		Fuse = 1, -- stands still this long (attribute FuseAt); killed before it ends it only pops
		Radius = 11,
		StructureMult = 6, -- each structure in the blast takes this times its structure hit
		PlayerMult = 2, -- each player in it this times its hit
	},

	-- Heals the monsters round it (not itself).
	Heal = {
		Every = 3, Radius = 18,
		Frac = 0.08, -- each healed monster gets this share of its max health
		BossTargetFrac = 0.02, -- a boss being healed gets only this share
		MaxTargets = 12,
		ShowTargets = 8, -- at most this many healed positions go to clients
	},

	-- Shields the monsters round it and itself; a shield takes damage before health and doesn't stack (a new pulse
	-- only refills it). Attribute Ward = share of the shield left (0..1).
	Ward = {
		Every = 6, Radius = 16,
		Frac = 0.4, -- shield size as a share of the warded monster's max health
		BossTargetFrac = 0.05, -- a boss being shielded gets only this share
		MaxTargets = 8,
		Self = true,
		ClearAfter = 0.5, -- a broken shield shows Ward = 0 this long (clients shatter it), then nil
		Boss = { Self = false }, -- a boss shields the monsters round it, not itself
	},

	-- Front shield: single shots from the front do less. Area hits (blasts, beams, pierce lines, lightning) and
	-- hits from the side or behind do full damage.
	Shielded = {
		Block = 0.6, -- share of a front shot it blocks
		Arc = 70, -- degrees either side of where it faces
	},

	-- Unstoppable: no hit stop (D22), launch pads can't throw it, bells can't lure it; hits structures harder.
	Tank = {
		StructureMult = 2.5,
		NoStop = true, NoFling = true, NoLure = true,
	},

	-- Stops at range and shoots; the shot lands after its travel time. Can hit players on roofs.
	Ranged = {
		Range = 34,
		LeaveMult = 1.15, -- stops shooting and walks on when the player gets this times Range away
		ProjectileSpeed = 60,
		Projectile = "Glob", -- Glob, Arrow, Shard, Spore, Fireball, Bolt, Spear (Data.MonsterFx draws each)
		ShotMult = 1, -- a shot hits for this times its hit (players) or its structure hit (a placed thing in the line)
		HitRadius = 4, -- a shot hits the players this close to where it lands
		Recheck = 1.5, -- a hill in the way: it walks on and looks again this much later
		Boss = {
			Range = 60,
			Volley = 3, -- lobbed shots at once
			Splash = 6, -- each lands as a small blast
			Spread = 8, -- shots land this far round the target
			ShotMult = 0.5,
		},
	},

	-- Packs: spawns several at once, close together. Each counts toward the wave's total.
	Swarm = {
		Pack = { 3, 4 },
		PackSpread = 4,
	},

	-- Dives and travels underground, untargetable (turrets, soldiers, bells, pads, spike rings ignore it).
	Burrow = {
		From = 140, -- dives when its target is this far or farther
		SpeedMult = 1.3,
		Until = 26, -- surfaces this close to its target
		MaxSeconds = 9,
		Once = true, -- once per life
		Boss = {
			Once = false,
			AtHealth = { 0.75, 0.4 }, -- bosses dive when their health first falls under each of these
			EruptRadius = 14, -- and erupt with a slam this big (Slam numbers)
		},
	},

	-- Bosses call minions round them.
	Summon = {
		Every = 9,
		Count = 4,
		Max = 16, -- at most this many of its minions alive
		Radius = 10,
		CoinFrac = 0.5, -- minions pay this share of their own Coins; they don't count toward the wave's total, but the
		-- wave waits for them
		-- Minion = "<Enemies id>" or { "<id>", "<id>" } (set per monster)
	},

	-- Bosses: faster and harder under half health. Attribute Enraged.
	Enrage = {
		Below = 0.5,
		SpeedMult = 1.35, AttackMult = 1.5, HitMult = 1.3,
	},

	-- Bosses: a telegraphed ground slam (attributes SlamAt, SlamPos, SlamRadius, SlamSeconds).
	Slam = {
		Every = 9,
		Trigger = 24, -- needs a player or structure this close
		RadiusPerSize = 5, -- circle radius = this x the boss's Size
		Telegraph = 1.3,
		StructureMult = 3,
		PlayerMult = 1,
	},

	-- Ghosts (worlds 7 and 8): walk through walls, as before.
	Phase = {},
}

-- Old names that no longer exist: Thorns (removed), SummonMinions (now Summon).
MonsterPowers.Renamed = { SummonMinions = "Summon" }

return MonsterPowers
