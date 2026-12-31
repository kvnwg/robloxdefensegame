-- TurretActRules: the numbers every new turret shares (docs/design-review/castle/TURRET-BUILD.md). User requests 2026-12-31:
-- "keep in mind some should be commons and other swill be mythics right ... some need to do less damage than others, but i
-- see some of the options here just isntakill any mob" and "every turret needs a dps as well".
return {
	-- DPS: one number per turret, from its odds. It is ALL the damage it does a second, added up over every monster it hits
	-- (not per monster), so the cards can be compared as they are and a rarer turret always has more:
	--   DPS = Balance.BaseDps x Chance ^ Exponent x TierDpsMult x FireRateMult x DamageMult (Data.TurretRoles.Balance, as
	--         before) x Crowd[tier] x Soft
	Dps = {
		-- fitted (tools/balance/act_fit.py; nobody edits them by hand): the best new turrets of a bag do as much to a horde as
		-- the best old ones did by the balance model's count, and a rarer turret always has more DPS
		Crowd = { Common = 1.9, Uncommon = 2.2, Rare = 2.5, Epic = 4.1, Legendary = 4.2, Mythic = 4.9, Divine = 5.6,
			Celestial = 6.2, Cosmic = 6.2, Infinite = 6.2 },
		Soft = { Hold = 0.75, Move = 0.9 }, -- turrets that hold or move monsters (Act.Tags) hit softer
	},

	-- The purse: how a turret keeps to its DPS whatever its act does. It fills with 1 second of DPS a second while monsters
	-- are in reach (at most Act.Bank seconds: slow big acts save up), and every hit is paid from it. An act says how many
	-- seconds it spends; the engine shares them out over the monsters hit. More monsters hit = less for each of them.
	Purse = {
		Bank = 3,          -- seconds a turret can save up; an act may ask for more (Act.Bank), at most MaxBank
		MaxBank = 20,
		StartShare = 0.5,  -- how full it is when a wave starts
		-- a well-placed turret is worth a little more: an act that hits Act.Full monsters or more deals High x what it
		-- spends, one that hits a single monster Low x
		Low = 0.8, High = 1.25,
	},

	-- The show (clients, Controllers.TurretShowController): how much a turret of each tier may put on the screen, so a Common
	-- can't get a Mythic's show by accident. Shows ask for what they like; the stage gives them at most this.
	--   Cubes  = loose cubes in the air at once, for one turret (Settings > Performance: TurretShow.LowShare of it)
	--   Volume = its sounds' loudness, Reach = studs from which they are heard (and its shake felt)
	--   Shake  = how hard it may shake the camera (0: never; only your own turrets shake it at all)
	--   Screen = may it draw over the whole screen
	ShowByTier = {
		Common    = { Cubes = 10,  Volume = 0.45, Reach = 90,  Shake = 0, Screen = false },
		Uncommon  = { Cubes = 16,  Volume = 0.5,  Reach = 100, Shake = 0, Screen = false },
		Rare      = { Cubes = 26,  Volume = 0.6,  Reach = 120, Shake = 0, Screen = false },
		Epic      = { Cubes = 40,  Volume = 0.7,  Reach = 140, Shake = 0, Screen = false },
		Legendary = { Cubes = 60,  Volume = 0.8,  Reach = 160, Shake = 0, Screen = false },
		Mythic    = { Cubes = 80,  Volume = 0.9,  Reach = 180, Shake = 0.35, Screen = false },
		Divine    = { Cubes = 95,  Volume = 0.95, Reach = 200, Shake = 0.45, Screen = false },
		Celestial = { Cubes = 110, Volume = 1,    Reach = 210, Shake = 0.55, Screen = false },
		Cosmic    = { Cubes = 125, Volume = 1,    Reach = 220, Shake = 0.65, Screen = false },
		Infinite  = { Cubes = 140, Volume = 1,    Reach = 220, Shake = 0.8, Screen = true },
	},

	-- No instant kills: one hit never does more than this many seconds of the turret's DPS to one monster, whatever it looks
	-- like (eaten, crushed, dropped, in the bin). Only running out of health kills. A monster that was taken away (eaten,
	-- lifted, abducted) and has health left comes back out, hurt, within MaxGone seconds; that time is paid from its Grit, and
	-- nothing takes it again for TakeAgain seconds.
	Hit = { Normal = 1.5, Elite = 3, Boss = 6, MaxGone = 2, TakeAgain = 3 },

	-- Growers (Act.Grow): share of the DPS they start with and the most they can reach; the card shows the DPS of the moment
	-- (model attribute DpsFactor). "Higher = harder" (Act.Height) is the same: From on the ground, To from Height studs up.
	Grow = { From = 0.8, To = 1.25, Height = 24 },

	-- model and hitbox size by rarity (ItemCatalog ModelScale; the old turrets' sizes are in Data.TurretDesigns)
	Size = { Common = 1, Uncommon = 1.1, Rare = 1.2, Epic = 1.35, Legendary = 1.5, Mythic = 1.65, Divine = 1.8,
		Celestial = 2, Cosmic = 2.2, Infinite = 2.4 },

	-- health = Base x Chance ^ Exponent, as the old turrets', when a turret's data gives none (Stats.Health)
	Health = { Base = 100, Exponent = 0.45 },

	-- the engine's clocks (Services.TurretActs)
	Tick = 1 / 30,      -- seconds between steps
	Look = 0.2,         -- how often a turret looks which monsters it can reach (range, sight, its DPS of the moment)
	Idle = 0.25,        -- an act that had nothing to do (Act returned nil) is asked again after this
	PlacedPurse = 1,    -- seconds of DPS a turret has just after it is placed or moved (so moving one never refills it)

	-- fire: damage every Tick seconds, paid from the turret's purse when it is lit
	Burn = { Tick = 0.5, Min = 1, Max = 8 }, -- (Min / Max: seconds a fire may last)

	-- what a hit's Kind does besides hurting (opts.Kind: "Fire", "Lightning", "Snow", "Water", "Ice", ...)
	Kinds = {
		Fire = { NotSoaked = true },   -- can't set a soaked monster on fire
		Lightning = { Soaked = 2 },    -- hits a soaked monster this many times as hard (still under Hit's limits)
		Snow = { PutsOut = true },     -- puts a burning monster out
		Water = { PutsOut = true },
		Ice = { PutsOut = true },
	},

	-- extra Coins (t:Coins): a turret counts in monsters' worth (1 = what an average monster of the wave pays); all turrets of
	-- one kind of a player together pay at most this share of the wave's kill Coins
	Coins = { WaveShare = 0.1 },

	-- what a player's full bag deleted (t:Junk, the junk cannon): so many are kept for it, newest first in, oldest first out
	Junk = { Keep = 12 },

	-- what comes out of a turret on its own feet (Services.TurretHelpers: chickens, gnomes)
	Helpers = {
		Cost = 0.5,         -- one counts as this much of a soldier in the soldiers' caps (Data.Barracks MaxPerPlayer / MaxPerServer)
		Least = 2,          -- a turret may always have this many out, whatever the caps say
		PerTurret = 8,      -- and never more than this
		Apart = 12,         -- a monster another helper goes for counts as this many studs farther away
		Touch = 1.2,        -- a monster within this many studs hurts one that has Hearts...
		Feel = 0.25,        -- ...counted this often (seconds)
		Boss = 4,           -- a boss counts as this many monsters
		Ask = 0.35,         -- seconds between looking for a monster when there is none
		HomeSeconds = 4,    -- clients take a helper away this long after its time, should the last message get lost
	},
	-- is anybody looking (Services.Onlookers, LookController)
	Eyes = {
		Hz = 5,             -- reports a second from a moving camera
		Fresh = 2,          -- a report counts for this long, then the character's face does
		Forget = 10,        -- nobody asked for this long: clients stop sending
		FromHead = 140,     -- studs a camera can be from its character
		Far = 220,          -- farther off nobody sees whether a gnome moves
		HalfMin = 30, HalfMax = 65, -- degrees from the middle of the view to its edge
		Facing = 60,        -- the same for a character's face
	},

	-- show messages (Remotes.TurretShow; format in TURRET-BUILD.md "Show messages")
	Show = {
		BytesPerFrame = 800,  -- for one player (an unreliable event holds under 1000)
		MaxWait = 0.25,       -- seconds a message waits for room, then it is dropped
		PerTurret = 15,       -- messages a second from one turret
		Distance = 600,       -- studs from the player to the turret
		MaxList = 12,         -- entries in one list argument
	},
}
