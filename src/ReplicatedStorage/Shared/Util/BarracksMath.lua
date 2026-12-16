-- BarracksMath: the numbers of a Barracks (Data.Barracks), shared by the server (BarracksService), the clients (tags)
-- and ItemCatalog.
--   Apply(item, rarity)           at load (ItemCatalog): the building's size, the trait group and the squad's base stats
--                                 (item.Stats.Damage / FireRate / Range, item.Barracks = { ... })
--   Squad(item, mutationId, traitId) -> { Count, Health, Damage, Rate, Dps, SquadDps, Engage, Regen, CoinBonus, Train,
--                                 Speed, Look, Scale, Tier } for one placed barracks (ItemStats: the mutation multiplies
--                                 damage and health, traits their stat: Sharp damage, Swift attack rate, Sturdy health,
--                                 Keen engage radius, Lucky Coins, Mending soldier healing ...)
local Data = script.Parent.Parent:WaitForChild("Data")
local Barracks = require(Data:WaitForChild("Barracks"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local Traits = require(Data:WaitForChild("Traits"))

local BarracksMath = {}

local function sig3(x)
	if x < 1000 then return math.max(1, math.floor(x * 10 + 0.5) / 10) end
	local e = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / e + 0.5) * e
end

-- The tier row for a rarity Order (1..10).
function BarracksMath.Tier(order: number)
	return Barracks.Tiers[math.clamp(math.floor(order or 1), 1, #Barracks.Tiers)]
end

-- DPS of the whole squad before mutation and trait: DpsFrac x a single-target turret of the same Chance (D8 formula
-- with the global FireRateMult x DamageMult buff, ItemCatalog applyRole).
function BarracksMath.BaseSquadDps(chance: number, rarityId: string): number
	local B = TurretRoles.Balance
	local dps = B.BaseDps * chance ^ B.Exponent * ((B.TierDpsMult or {})[rarityId] or 1)
	return dps * (B.FireRateMult or 1) * (B.DamageMult or 1) * Barracks.DpsFrac
end

function BarracksMath.Apply(item, rarity)
	local order = rarity.Order or 1
	local T = BarracksMath.Tier(order)
	local S = Barracks.Size
	local W = T.Width
	local D = math.floor(W * S.Depth + 0.5)
	local wallH = S.Wall + W * S.WallPerWidth
	local roofH = W * S.Roof
	local porch = math.clamp(W * S.Porch, S.PorchMin, S.PorchMax)
	item.Footprint = Vector3.new(W, math.floor((S.Base + wallH + roofH) * 10 + 0.5) / 10, D)
	item.TraitGroup = "Barracks" -- its own trait list (Data.Traits AppliesTo "Barracks"): squad traits, not wall ones
	item.Shelter = false
	item.TurretSlots = { Roof = 0, Wall = 0 }
	local squadDps = BarracksMath.BaseSquadDps(item.Chance, rarity.Id)
	local rate = Barracks.AttackRate
	item.Stats = item.Stats or {}
	item.Stats.FireRate = rate
	item.Stats.Damage = sig3(squadDps / T.Soldiers / rate)
	item.Stats.Range = T.Engage
	item.Barracks = {
		Soldiers = T.Soldiers, Train = T.Train, Look = T.Look, Scale = T.Scale, Speed = T.Speed, Tier = order,
		SquadDps = sig3(squadDps), WallHeight = wallH, RoofHeight = roofH, Porch = porch, Base = S.Base,
	}
end

function BarracksMath.Squad(item, mutationId: string?, traitId: string?)
	local b = item.Barracks
	if not b then return nil end
	local ItemStats = require(script.Parent:WaitForChild("ItemStats"))
	local st = ItemStats.Compute(item, mutationId, traitId)
	local n = b.Soldiers
	local trait = traitId and Traits.ById[traitId]
	local regen = Barracks.Fight.IdleRegen * ((trait and trait.Modifiers.Regen) or 1)
	local rate = st.FireRate or Barracks.AttackRate
	local dmg = st.Damage or 0
	return {
		Count = n,
		Health = math.max(1, (st.Health or 1) * Barracks.SquadHealthFrac / n),
		Damage = dmg, Rate = rate, Dps = dmg * rate, SquadDps = dmg * rate * n,
		Engage = st.Range or 20, Regen = regen, CoinBonus = st.CoinBonus or 1,
		Train = b.Train, Speed = b.Speed, Look = b.Look, Scale = b.Scale, Tier = b.Tier,
	}
end

return BarracksMath
