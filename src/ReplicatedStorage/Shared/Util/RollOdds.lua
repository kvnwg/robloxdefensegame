-- RollOdds: the exact chance of every outcome of a roll, as percentages that add up to 100 (Roblox's paid random items
-- rules: Robux luck boosts, jackpots, rerolls must show every outcome's numerical odds before purchase).
-- Follows RollMath step by step: a normal roll first may land a Luck badge (D2, rarest first, first success wins),
-- else an item (D1: rarest first, items Luck already guarantees are skipped and shared out if nothing hits).
-- Pure functions, shared by the shop's ODDS view and any test.

local Data = script.Parent.Parent:WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local RollMultipliers = require(Data:WaitForChild("RollMultipliers"))
local GameConfig = require(Data:WaitForChild("GameConfig"))

local RollOdds = {}

-- item -> chance of that item in one item roll at `luck` (the pool in RollMath.RollItem's order)
function RollOdds.ItemProbs(pool, luck: number)
	local probs = {}
	local rest = 1 -- chance that no item before this one has hit
	local easy = {}
	for _, item in ipairs(pool) do
		if item.Chance <= luck then
			table.insert(easy, item)
		else
			local p = luck / item.Chance
			probs[item] = (probs[item] or 0) + rest * p
			rest *= (1 - p)
		end
	end
	if #easy == 0 then
		for _, item in ipairs(pool) do
			if item.Rarity == "Common" then table.insert(easy, item) end
		end
	end
	if #easy == 0 then easy = pool end
	for _, item in ipairs(easy) do
		probs[item] = (probs[item] or 0) + rest / #easy
	end
	return probs
end

-- { { Id = tier, P = chance }, ... } in tier order (Common first), every tier of the pool, for one item roll
function RollOdds.TierProbs(pool, luck: number)
	local byTier = {}
	for item, p in pairs(RollOdds.ItemProbs(pool, luck)) do
		byTier[item.Rarity] = (byTier[item.Rarity] or 0) + p
	end
	local list = {}
	for _, r in ipairs(Rarities.List) do
		if byTier[r.Id] then table.insert(list, { Id = r.Id, P = byTier[r.Id] }) end
	end
	return list
end

-- chance that a normal roll lands a Luck badge instead of an item, and each badge's share
function RollOdds.BadgeProbs()
	local rest, list = 1, {}
	for _, m in ipairs(RollMultipliers.List) do
		local p = 1 / m.Chance
		table.insert(list, { Id = m.Id, Multiplier = m.Multiplier, P = rest * p })
		rest *= (1 - p)
	end
	return 1 - rest, list
end

-- every outcome of one normal roll: each Luck badge (Kind "Badge", most common first) and each item tier, summing to 1
function RollOdds.NormalRoll(pool, luck: number)
	local badge, badges = RollOdds.BadgeProbs()
	local list = {}
	for i = #badges, 1, -1 do
		local b = badges[i]
		table.insert(list, { Id = b.Id, Kind = "Badge", Multiplier = b.Multiplier, P = b.P })
	end
	for _, t in ipairs(RollOdds.TierProbs(pool, luck)) do
		table.insert(list, { Id = t.Id, P = t.P * (1 - badge) })
	end
	return list
end

-- mutation on each rolled item (rarest first), plus "None"
function RollOdds.MutationProbs(chanceMult: number?)
	local rest, list = 1, {}
	for _, m in ipairs(Mutations.List) do
		local p = math.min(1, (chanceMult or 1) / m.Chance)
		table.insert(list, { Id = m.Id, Name = m.Name, P = rest * p })
		rest *= (1 - p)
	end
	table.insert(list, { Id = "None", Name = "None", P = rest })
	return list
end

-- traits for an item category (a Trait Reroll picks one of these, the same trait can come again)
function RollOdds.TraitProbs(category: string)
	local total, list = 0, {}
	for _, t in ipairs(Traits.List) do
		if table.find(t.AppliesTo, category) then total += t.Weight end
	end
	for _, t in ipairs(Traits.List) do
		if table.find(t.AppliesTo, category) then
			-- a structure's list shows its structure text (structures don't heal: Traits.DescriptionFor), the new turrets' theirs
			local text = (category == "Structure" and t.StructureDescription)
				or (category == "Turret" and GameConfig.NewTurrets and t.Act and t.Act.Description) or t.Description
			table.insert(list, { Id = t.Id, Name = t.Name, Description = text, P = t.Weight / total })
		end
	end
	return list
end

-- "12.34%", "0.0123%", "0.00000001234%": at least 4 significant digits below the first non-zero one; tiny chances
-- (under 1e-12 %) as "1.234e-20%"
function RollOdds.Percent(p: number): string
	local pct = p * 100
	if pct >= 100 - 1e-9 then return "100%" end
	if pct <= 0 then return "0%" end
	local text
	if pct >= 1 then
		text = string.format("%.2f", pct)
	elseif pct < 1e-6 then -- tiny odds: 8.61e-12% rather than a row of zeros
		local m, e = string.match(string.format("%.3e", pct), "^([%d%.]+)e([-+]%d+)$")
		m = string.gsub(string.gsub(m, "0+$", ""), "%.$", "")
		return m .. "e" .. tostring(tonumber(e)) .. "%"
	else
		local digits = math.clamp(-math.floor(math.log10(pct)) + 3, 2, 16)
		text = string.format("%." .. digits .. "f", pct)
	end
	text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "") -- 0.10000 -> 0.1
	return text .. "%"
end

return RollOdds
