-- TurretRules: the shared maths of the new turrets (Data.TurretActRules; docs/design-review/castle/TURRET-BUILD.md "Damage"),
-- used by ItemCatalog (the numbers on the cards), Services.TurretActs (what they really do) and tools/turrets. Pure.
-- User, 2026-12-31: "every turret needs a dps as well", "some need to do less damage than others", "some of the options here
-- just isntakill any mob".
local Data = script.Parent.Parent:WaitForChild("Data")
local Rules = require(Data:WaitForChild("TurretActRules"))
local Balance = require(Data:WaitForChild("TurretRoles")).Balance

local TurretRules = {}
TurretRules.Data = Rules

-- the DPS of these odds against one monster, as the old turrets (D8): BaseDps x Chance ^ Exponent x the buffs
function TurretRules.Base(chance: number, rarityId: string): number
	return Balance.BaseDps * chance ^ Balance.Exponent * ((Balance.TierDpsMult or {})[rarityId] or 1) * Balance.FireRateMult * Balance.DamageMult
end

-- A new turret's DPS: all the damage it does a second, over everything it hits. holds / moves: it holds or moves monsters.
function TurretRules.Dps(chance: number, rarityId: string, holds: boolean?, moves: boolean?): number
	local D = Rules.Dps
	return TurretRules.Base(chance, rarityId) * D.Crowd[rarityId] * (holds and D.Soft.Hold or 1) * (moves and D.Soft.Move or 1)
end

-- does it hold, does it move monsters? From Act.Tags: a tag with the Key "Hold" / "Move"
function TurretRules.Marks(act): (boolean, boolean)
	local holds, moves = false, false
	for _, tag in ipairs(act.Tags or {}) do
		if tag.Key == "Hold" then holds = true elseif tag.Key == "Move" then moves = true end
	end
	return holds, moves
end

-- Fills a new turret's item in, so everything that reads items shows it like the old ones: Stats.Damage x Stats.FireRate is its
-- DPS, exactly (Damage = one act every Act.Every seconds).
function TurretRules.Apply(item, rarity)
	local act = item.Act
	local tier = (rarity.Order or 1) - 1
	item.Stats = item.Stats or {}
	item.Stats.Health = item.Stats.Health or math.floor(Rules.Health.Base * item.Chance ^ Rules.Health.Exponent + 0.5)
	local rate = 1 / act.Every
	item.Stats.FireRate = rate
	item.Stats.Damage = TurretRules.Dps(item.Chance, rarity.Id, TurretRules.Marks(act)) / rate
	item.Stats.Range = math.floor(act.Range * (1 + (act.RangePerTier or 0) * tier) + 0.5)
	item.Lob = act.Lob == true or nil -- throws, rolls or flies over walls (D38: the others need a clear line)
	item.RoleLabel = act.Label or (act.Tags and act.Tags[1] and act.Tags[1].Label) or "Turret"
	item.RoleBlurb = act.Blurb or item.Description
	item.Splash, item.PrimaryMult = 0, 1
	-- overkill hops on to the next monsters (D8 Spill), more of them for a rarer turret
	item.Spill = math.floor(((Balance.Spill and Balance.Spill.PerTier) or 0) * tier)
	item.ModelScale = Rules.Size[rarity.Id] or 1
end

-- A turret that becomes another one (the Copycat): `item` as `host` does it. What it does, how far it reaches and what it looks
-- like are item's; its DPS, its overkill and the size and trim of its rarity are host's. A copy of a turret that holds or moves
-- monsters hits softer, as that one does (copy.Soft = the share it keeps): a copy is never the better one.
function TurretRules.CopyOf(item, host)
	local copy = table.clone(item)
	local holds, moves = TurretRules.Marks(item.Act)
	copy.Soft = (holds and Rules.Dps.Soft.Hold or 1) * (moves and Rules.Dps.Soft.Move or 1)
	copy.Stats = table.clone(item.Stats)
	copy.Stats.Health = host.Stats.Health
	copy.Stats.Damage = host.Stats.Damage * host.Stats.FireRate / item.Stats.FireRate * copy.Soft
	copy.Rarity, copy.ModelScale, copy.Spill = host.Rarity, host.ModelScale, host.Spill
	return copy
end

-- An act that hits n different monsters deals this times the seconds it spends: Low for one, High from Act.Full on. most: never more
-- than this (a turret that is piloted, Act.Pilot.Crowd).
function TurretRules.Factor(n: number, full: number?, most: number?): number
	local P = Rules.Purse
	local f = P.High
	if full and full > 1 then f = P.Low + (P.High - P.Low) * math.clamp((n - 1) / (full - 1), 0, 1) end
	return most and math.min(f, most) or f
end

-- The same for something that hits its monsters one after another (a rolling boulder): what the n-th one gets, so that after
-- any number of equal hits their sum is n x Factor(n).
function TurretRules.NextFactor(n: number, full: number?, most: number?): number
	return n * TurretRules.Factor(n, full, most) - (n - 1) * TurretRules.Factor(n - 1, full, most)
end

-- the most one hit may do to one monster, in seconds of the turret's DPS
function TurretRules.Cap(isBoss: boolean?, isElite: boolean?): number
	local H = Rules.Hit
	return isBoss and H.Boss or isElite and H.Elite or H.Normal
end

-- "higher = harder" and growers: k 0..1 -> share of the DPS
function TurretRules.Grown(k: number): number
	local G = Rules.Grow
	return G.From + (G.To - G.From) * math.clamp(k, 0, 1)
end
function TurretRules.Height(studs: number): number
	return TurretRules.Grown(studs / Rules.Grow.Height)
end

return TurretRules
