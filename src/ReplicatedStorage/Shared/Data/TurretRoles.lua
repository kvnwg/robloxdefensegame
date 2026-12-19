--[[
TurretRoles: what makes each turret play differently. Every turret in Data.Turrets has a Role.
The role decides Range, FireRate, Targeting and the special effect (Splash, Chains, Slow).
Damage comes from rarity: DPS = Balance.BaseDps * Chance ^ Balance.Exponent * role DpsMult,
Damage per shot = DPS / FireRate. Area / chain / slow roles get a lower DpsMult because they hit many enemies.
Balance.FireRateMult then multiplies every fire rate and Balance.DamageMult every shot (DPS x both).
Rarer tiers widen splash (SplashPerTier studs per tier above Common) and add chain jumps (one per ChainEvery tiers),
but DPS for a given rarity stays the same. ItemCatalog fills these into each item at load, so balancing is data only.
Optional per-item tweaks in Data.Turrets: RangeMult, FireRateMult (DPS is kept; damage per shot adjusts).

Hordes (user requests 2026-12-15: "no turrets should shoot slow", The Last Shot "should be a laser that just cuts
through things", strong turrets "should all be able to clear any round within grasslands incredibly fast", ranges
"much much larger ... some shorter range but just melt absolutely everything ... a sniper type would shoot far as fuck
but still do a ton of damage in like an aoe"). Against 20x hordes a shot that kills one goblin wastes the rest of its
damage, so every role has a way to spend it on the crowd:
  Hit = "Single" (default): the shot's leftover damage after a kill carries on to the next enemy near it (Spill), up to
        Balance.Spill.PerTier extra enemies per tier above Common, so rarer turrets cut through bigger crowds.
  Hit = "Pierce": a line through the target to the end of the range; every enemy within PierceWidth of it takes the
        full shot. With Splash, the target also explodes (Sniper: a laser that cuts its line and blasts where it lands).
  Hit = "Aura": every enemy within range takes the full shot (Beam: short range, melts everything that walks in).
  Splash / Chains roles hit groups already.
RangePerTier: range x (1 + RangePerTier x tiers above Common), so strong turrets reach much further; long-range roles
grow fastest. Balance.MinFireRate: no turret fires slower than this many shots a second (after FireRateMult).
Targeting "Pack": the enemy with the most others within the blast (bosses count extra). Pierce turrets always aim down
the line that cuts through the most enemies (TurretService linePick), whatever their Targeting says.
Lob = true (D38, user request 2026-12-19 "make it so that turrets cant shoot through walls"): every other turret needs
a clear line to a monster (Util.TurretSight); a lobbing role's shells arc over walls, so it hits what it can't see,
its range ring shows no blind spots and its quirk tags say LOBS. Clients draw its shells in a high arc (Data.Fx Lob).
]]
return {
	Balance = {
		BaseDps = 11,     -- DPS of a 1-in-1 item with DpsMult 1
		Exponent = 0.45,  -- how fast DPS grows with rarity (Chance ^ Exponent)
		-- Global turret buff (user request 2026-12-14: "make the turrets shoot 2x faster and hit 1.5x stronger"):
		-- every role's FireRate x FireRateMult, every shot's damage x DamageMult, so DPS x 3.
		FireRateMult = 2,
		DamageMult = 1.5,
		MinFireRate = 2,  -- shots a second, after FireRateMult: nothing shoots slow (DPS is kept, shots get smaller)
		-- overkill: a kill passes the shot's leftover damage on to the nearest enemy within HopRange studs of it,
		-- up to floor(PerTier x tiers above Common) extra enemies a shot (Rare 3, Legendary 6, Infinite 13)
		Spill = { PerTier = 1.5, HopRange = 22 },
		Pack = { Candidates = 40, Radius = 10, BossWeight = 25 }, -- "Pack" targeting: how many enemies to score
		-- "Closest" targeting (Cannon, Tesla, Frost) aims at a boss in range before the nearest monster; its splash, chains
		-- and slow still hit the crowd round the boss (strong-turrets rerun 2026-12-16: they shot the small monsters
		-- crowding in front of it, and a Legendary Tesla needed over 60 s to kill the Grasslands wave-100 boss)
		ClosestBossFirst = true,
		-- strong turrets (Legendary and rarer) hit this much harder, so any of them clears any Grasslands wave fast,
		-- final boss included (measured 2026-12-15: the weakest Legendaries needed 70-100 s for the wave-100 boss)
		TierDpsMult = { Legendary = 5, Mythic = 5, Divine = 5, Celestial = 5, Cosmic = 5, Infinite = 5 },
		-- area roles have a low DpsMult because they hit many; the enemy a shot is aimed at still takes the full
		-- single-target hit (x 1 / DpsMult, at most PrimaryMax), so they don't fall apart against a lone boss
		PrimaryMax = 3,
		-- strong turrets never shoot slow: at least this many shots a second (damage per shot drops to keep the DPS)
		TierMinFireRate = { Legendary = 3, Mythic = 3.5, Divine = 4, Celestial = 4.5, Cosmic = 5, Infinite = 6 },
		-- How many monsters one shot really hurts in a crowd, for ranking turrets (Shared.Util.TurretPower; user request
		-- 2026-12-19, "turrets should say their quriks, like splash damage, vs electric, stuff like that so they know
		-- why a lower dps turret is placed above a higher one"). A blast hits 1 + BlastDensity x splash^2 monsters, a
		-- pierce line 1 + LineDensity x range, an aura AuraDensity x range^2 (at least 1), each at most Cap. Measured in
		-- Studio on 2026-12-17 (Grasslands wave 10, one turret at the plaza): keep in step with
		-- tools/balance/calibration.json, which the balance model uses for the same thing.
		Crowd = { BlastDensity = 0.035, LineDensity = 0.013, AuraDensity = 0.0016, Cap = 25 },
	},

	-- Projectile -> role, used only when an item has no Role.
	Default = {
		Bullet = "Blaster", Arrow = "Archer", Cannonball = "Cannon", Rocket = "Rocket",
		Lightning = "Tesla", Frost = "Frost", Beam = "Beam", Laser = "Sniper",
	},

	-- Range / FireRate are the Common values (FireRate before Balance.FireRateMult)
	Roles = {
		Gatling  = { Label = "Gatling",  Blurb = "Short range, very fast fire; kills ricochet on",       Range = 28, RangePerTier = 0.12,
			FireRate = 5,   DpsMult = 1.1,  Targeting = "First" },
		Blaster  = { Label = "Blaster",  Blurb = "All-rounder; kills ricochet on",                       Range = 36, RangePerTier = 0.14,
			FireRate = 2,   DpsMult = 1.0,  Targeting = "First" },
		Archer   = { Label = "Archer",   Blurb = "Long reach, steady volleys",                           Range = 52, RangePerTier = 0.18,
			FireRate = 1.5, DpsMult = 0.95, Targeting = "First" },
		Ballista = { Label = "Ballista", Blurb = "Heavy bolts skewer every enemy in a line",             Range = 70, RangePerTier = 0.22,
			FireRate = 1,   DpsMult = 0.9,  Targeting = "First", Hit = "Pierce", PierceWidth = 1.5, PierceWidthPerTier = 0.2 },
		Sniper   = { Label = "Sniper",   Blurb = "Huge range laser: cuts through its line, blasts where it lands", Range = 95, RangePerTier = 0.3,
			FireRate = 1,   DpsMult = 1.0,  Targeting = "Pack", Hit = "Pierce", PierceWidth = 2, PierceWidthPerTier = 0.3,
			Splash = 5, SplashPerTier = 1.2 },
		Laser    = { Label = "Laser",    Blurb = "Fast precise beams, long range; kills ricochet on",    Range = 60, RangePerTier = 0.18,
			FireRate = 3,   DpsMult = 0.9,  Targeting = "First" },
		Beam     = { Label = "Beam",     Blurb = "Short range: melts every enemy that walks in",         Range = 26, RangePerTier = 0.1,
			FireRate = 4,   DpsMult = 1.0,  Targeting = "Closest", Hit = "Aura" },
		Cannon   = { Label = "Cannon",   Blurb = "Area damage on impact",                                Range = 40, RangePerTier = 0.14,
			FireRate = 1.2, DpsMult = 0.6,  Targeting = "Closest", Splash = 7, SplashPerTier = 0.8 },
		Rocket   = { Label = "Rocket",   Blurb = "Mid range, explosive",                                 Range = 58, RangePerTier = 0.16,
			FireRate = 1.2, DpsMult = 0.7,  Targeting = "First", Splash = 6, SplashPerTier = 0.7 },
		Mortar   = { Label = "Mortar",   Blurb = "Very long range, lobs wide blasts over walls onto the biggest pack", Range = 75, RangePerTier = 0.22,
			FireRate = 1,   DpsMult = 0.5,  Targeting = "Pack", Splash = 11, SplashPerTier = 1.1, Lob = true },
		Tesla    = { Label = "Tesla",    Blurb = "Lightning arcs between enemies",                       Range = 36, RangePerTier = 0.12,
			FireRate = 1.2, DpsMult = 0.6,  Targeting = "Closest", Chains = 3, ChainEvery = 1.5 },
		Frost    = { Label = "Frost",    Blurb = "Chills an area, slowing enemies",                      Range = 32, RangePerTier = 0.12,
			FireRate = 1.2, DpsMult = 0.35, Targeting = "Closest", Splash = 6, SplashPerTier = 0.5, Slow = { Factor = 0.55, Duration = 2 } },
	},
}
