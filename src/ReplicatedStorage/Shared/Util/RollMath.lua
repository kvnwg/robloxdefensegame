-- RollMath: the roll formulas (D1, D2, mutations, traits). Pure functions, shared.
-- Chance() stays exact for probabilities far below 1e-16 by rolling in stages:
-- p = 1e-8 * 1e-8 * ... * rest, each stage an independent random draw.

local Data = script.Parent.Parent:WaitForChild("Data")
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local RollMultipliers = require(Data:WaitForChild("RollMultipliers"))

local RollMath = {}

local STAGE = 1e-8

-- True with probability p.
function RollMath.Chance(p: number, rng: Random): boolean
	if p >= 1 then return true end
	if p <= 0 or p ~= p then return false end
	while p < STAGE do
		if rng:NextNumber() >= STAGE then return false end
		p = p / STAGE
	end
	return rng:NextNumber() < p
end

-- "1 in X" for an item at a given Luck (never below 1).
function RollMath.EffectiveOdds(chance: number, luck: number): number
	return math.max(1, chance / luck)
end

-- D1: rarest first; items with Chance <= Luck are skipped (would be guaranteed);
-- first success wins; otherwise a random skipped item (random Common if none skipped).
function RollMath.RollItem(pool, luck: number, rng: Random)
	local easy = {}
	for _, item in ipairs(pool) do
		if item.Chance <= luck then
			table.insert(easy, item)
		elseif RollMath.Chance(luck / item.Chance, rng) then
			return item
		end
	end
	if #easy == 0 then
		for _, item in ipairs(pool) do
			if item.Rarity == "Common" then table.insert(easy, item) end
		end
	end
	if #easy == 0 then easy = pool end
	return easy[rng:NextInteger(1, #easy)]
end

-- D2: a roll may land on a Luck multiplier instead of an item. Returns the entry or nil.
function RollMath.RollMultiplier(rng: Random)
	for _, m in ipairs(RollMultipliers.List) do
		if RollMath.Chance(1 / m.Chance, rng) then return m end
	end
	return nil
end

-- Mutation for a rolled item (rarest first). Returns the entry or nil.
function RollMath.RollMutation(rng: Random, chanceMult: number?)
	for _, m in ipairs(Mutations.List) do
		if RollMath.Chance((chanceMult or 1) / m.Chance, rng) then return m end
	end
	return nil
end

-- Weighted random trait that applies to the category.
function RollMath.RollTrait(category: string, rng: Random)
	local total = 0
	for _, t in ipairs(Traits.List) do
		if table.find(t.AppliesTo, category) then total += t.Weight end
	end
	local roll = rng:NextNumber() * total
	for _, t in ipairs(Traits.List) do
		if table.find(t.AppliesTo, category) then
			roll -= t.Weight
			if roll <= 0 then return t end
		end
	end
	return Traits.List[1]
end

return RollMath
