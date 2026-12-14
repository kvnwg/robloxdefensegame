--[[
TurretRoles: what makes each turret play differently. Every turret in Data.Turrets has a Role.
The role decides Range, FireRate, Targeting and the special effect (Splash, Chains, Slow).
Damage comes from rarity: DPS = Balance.BaseDps * Chance ^ Balance.Exponent * role DpsMult,
Damage per shot = DPS / FireRate. Area / chain / slow roles get a lower DpsMult because they hit many enemies.
Balance.FireRateMult then multiplies every fire rate and Balance.DamageMult every shot (DPS x both).
Rarer tiers widen splash (SplashPerTier studs per tier above Common) and add chain jumps (one per ChainEvery tiers),
but DPS for a given rarity stays the same. ItemCatalog fills these into each item at load, so balancing is data only.
Optional per-item tweaks in Data.Turrets: RangeMult, FireRateMult (DPS is kept; damage per shot adjusts).
]]
return {
	Balance = {
		BaseDps = 11,     -- DPS of a 1-in-1 item with DpsMult 1
		Exponent = 0.45,  -- how fast DPS grows with rarity (Chance ^ Exponent)
		-- Global turret buff (user request 2026-12-14: "make the turrets shoot 2x faster and hit 1.5x stronger"):
		-- every role's FireRate x FireRateMult, every shot's damage x DamageMult, so DPS x 3.
		FireRateMult = 2,
		DamageMult = 1.5,
	},

	-- Projectile -> role, used only when an item has no Role.
	Default = {
		Bullet = "Blaster", Arrow = "Archer", Cannonball = "Cannon", Rocket = "Rocket",
		Lightning = "Tesla", Frost = "Frost", Beam = "Beam", Laser = "Sniper",
	},

	Roles = {
		Gatling  = { Label = "Gatling",  Blurb = "Short range, very fast fire",      Range = 28, FireRate = 5,    DpsMult = 1.1,  Targeting = "First" },
		Blaster  = { Label = "Blaster",  Blurb = "All-rounder",                      Range = 36, FireRate = 2,    DpsMult = 1.0,  Targeting = "First" },
		Archer   = { Label = "Archer",   Blurb = "Long reach, steady shots",         Range = 52, FireRate = 1.2,  DpsMult = 0.95, Targeting = "First" },
		Ballista = { Label = "Ballista", Blurb = "Heavy bolts at the toughest foe",  Range = 70, FireRate = 0.6,  DpsMult = 1.0,  Targeting = "Strongest" },
		Sniper   = { Label = "Sniper",   Blurb = "Huge range, slow, big hits",       Range = 95, FireRate = 0.3,  DpsMult = 1.05, Targeting = "Strongest" },
		Laser    = { Label = "Laser",    Blurb = "Fast precise beams, long range",   Range = 60, FireRate = 3,    DpsMult = 0.9,  Targeting = "First" },
		Beam     = { Label = "Beam",     Blurb = "Very short range, highest DPS",    Range = 26, FireRate = 4,    DpsMult = 1.25, Targeting = "Closest" },
		Cannon   = { Label = "Cannon",   Blurb = "Area damage on impact",            Range = 40, FireRate = 0.6,  DpsMult = 0.6,  Targeting = "Closest",
			Splash = 7, SplashPerTier = 0.6 },
		Rocket   = { Label = "Rocket",   Blurb = "Mid range, explosive",             Range = 58, FireRate = 0.8,  DpsMult = 0.7,  Targeting = "First",
			Splash = 6, SplashPerTier = 0.5 },
		Mortar   = { Label = "Mortar",   Blurb = "Long range, slow, wide blasts",    Range = 75, FireRate = 0.35, DpsMult = 0.5,  Targeting = "First",
			Splash = 11, SplashPerTier = 0.9 },
		Tesla    = { Label = "Tesla",    Blurb = "Lightning arcs between enemies",   Range = 36, FireRate = 1,    DpsMult = 0.6,  Targeting = "Closest",
			Chains = 3, ChainEvery = 3 },
		Frost    = { Label = "Frost",    Blurb = "Chills an area, slowing enemies",  Range = 32, FireRate = 1,    DpsMult = 0.35, Targeting = "Closest",
			Splash = 6, SplashPerTier = 0.3, Slow = { Factor = 0.55, Duration = 2 } },
	},
}
