-- TurretActRules: the numbers every new turret shares (docs/design-review/castle/TURRET-BUILD.md). User requests 2026-12-31:
-- "keep in mind some should be commons and other swill be mythics right ... some need to do less damage than others, but i
-- see some of the options here just isntakill any mob" and "every turret needs a dps as well".
return {
	-- DPS: one number per turret, from its odds. It is ALL the damage it does a second, added up over every monster it hits
	-- (not per monster), so the cards can be compared as they are and a rarer turret always has more:
	--   DPS = Balance.BaseDps x Chance ^ Exponent x TierDpsMult x FireRateMult x DamageMult (Data.TurretRoles.Balance, as
	--         before) x Crowd[tier] x Soft
	Dps = {
		-- what the old turrets of each tier did in a crowd over their single-target DPS (tools/turrets/dps_table.luau old),
		-- smoothed, so the game's balance stays where it was
		Crowd = { Common = 1.3, Uncommon = 1.5, Rare = 1.7, Epic = 3, Legendary = 3, Mythic = 3.3, Divine = 4.5,
			Celestial = 4.7, Cosmic = 5, Infinite = 7 },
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

	-- No instant kills: one hit never does more than this many seconds of the turret's DPS to one monster, whatever it looks
	-- like (eaten, crushed, dropped, in the bin). Only running out of health kills. A monster that was taken away (eaten,
	-- lifted, abducted) and has health left comes back out, hurt, within MaxGone seconds; that time is paid from its Grit.
	Hit = { Normal = 1.5, Elite = 3, Boss = 6, MaxGone = 2 },

	-- Growers (Act.Grow): share of the DPS they start with and the most they can reach; the card shows the DPS of the moment
	Grow = { From = 0.8, To = 1.25 },
}
