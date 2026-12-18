--!nocheck
-- hit_share.luau: how many turret hits leave the monster alive (only those flash white and stop it, D22; a killing hit
-- goes straight to the ragdoll). Per tier of turret, against Grasslands' roster at a few waves, solo, daytime, base
-- turret (no mutation, trait or manning). Run from the repo root:  lune run tools/balance/hit_share.luau
local L = require("./loader")
local shared, req = L.shared, L.require
local WaveMath = req(shared.Util.WaveMath)
local Worlds = req(shared.Data.Worlds)
local Enemies = req(shared.Data.Enemies)
local Rarities = req(shared.Data.Rarities)
local ItemCatalog = req(shared.Util.ItemCatalog)

local worldId = (...) or "Grasslands"
local world
for _, w in ipairs(Worlds.List) do if w.Id == worldId or w.Name == worldId then world = w end end
assert(world, "no world " .. tostring(worldId))

local waves = { 1, 5, 10, 20, 30, 50, 75, 99 }
-- roster mix at a wave (weights of the monsters that have come in by then)
local function mix(wave)
	local list, total = {}, 0
	for _, r in ipairs(world.Roster) do
		if r.FirstWave <= wave then
			local e = Enemies.ById[r.EnemyId]
			list[#list + 1] = { e = e, w = r.Weight }
			total += r.Weight
		end
	end
	return list, total
end
-- share of hits that don't kill: a monster that takes n hits to die shows n - 1 surviving hits out of n
local function survive(hp, dmg)
	local n = math.max(1, math.ceil(hp / dmg))
	return (n - 1) / n, n
end

local tiers = {}
for _, r in ipairs(Rarities.List) do tiers[r.Order] = r.Id end
local byTier = {}
for _, it in ipairs(ItemCatalog.All) do
	if it.Category == "Turret" and it.Stats and it.Stats.Damage then
		byTier[it.Rarity] = byTier[it.Rarity] or {}
		table.insert(byTier[it.Rarity], it)
	end
end

local head = { "| Turret tier |" }
for _, w in ipairs(waves) do head[#head + 1] = (" wave %d |"):format(w) end
print(("Share of turret hits that leave the monster alive (%s, solo, base turrets; the rest kill)\n"):format(world.Name or world.Id))
print(table.concat(head))
print("|---" .. string.rep("|---", #waves) .. "|")
for o = 1, #tiers do
	local list = byTier[tiers[o]]
	if list then
		local row = { ("| %s (%d) |"):format(tiers[o], #list) }
		for _, wave in ipairs(waves) do
			local m, total = mix(wave)
			local sum = 0
			for _, it in ipairs(list) do
				for _, x in ipairs(m) do
					local hp = WaveMath.Health(world, x.e, wave, 1, 1)
					sum += survive(hp, it.Stats.Damage) * x.w / total
				end
			end
			row[#row + 1] = (" %d%% |"):format(math.floor(sum / #list * 100 + 0.5))
		end
		print(table.concat(row))
	end
end
