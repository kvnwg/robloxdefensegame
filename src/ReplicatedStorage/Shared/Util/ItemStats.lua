-- ItemStats: an item's final stats with its mutation and trait applied.
-- Mutation multiplies Damage, Health and Regen; trait modifiers multiply their stat.
local Data = script.Parent.Parent:WaitForChild("Data")
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local GameConfig = require(Data:WaitForChild("GameConfig"))

local ItemStats = {}

local MUTATED = { Damage = true, Health = true, Regen = true }

function ItemStats.Compute(item, mutationId: string?, traitId: string?)
	local out = {}
	for k, v in pairs(item.Stats or {}) do out[k] = v end
	out.Splash = item.Splash or 0
	out.CoinBonus = 1
	local trait = traitId and Traits.ById[traitId]
	if trait and trait.Modifiers.Regen and (out.Regen or 0) == 0 and out.Health then
		out.Regen = out.Health * GameConfig.Placement.MendingRegenFraction
	end
	local mutation = mutationId and Mutations.ById[mutationId]
	if mutation then
		for k in pairs(MUTATED) do
			if out[k] then out[k] *= mutation.Multiplier end
		end
	end
	if trait then
		for k, mult in pairs(trait.Modifiers) do
			if out[k] then out[k] *= mult end
		end
	end
	return out
end

return ItemStats
