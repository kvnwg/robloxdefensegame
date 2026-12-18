--!nocheck
-- spot_check.luau: runs the game's own WaveMath on the data in src/ and prints the numbers a Studio playtest should
-- show (monster health, hits on structures and players), as markdown tables for docs/design-review/balance/BRIEF.md.
-- Run from the repo root:  lune run tools/balance/spot_check.luau
local L = require("./loader")
local shared, req = L.shared, L.require
local Data, Util = shared.Data, shared.Util
local WaveMath = req(Util.WaveMath)
local Worlds = req(Data.Worlds)
local Enemies = req(Data.Enemies)
local GameConfig = req(Data.GameConfig)
local NumberFormat = req(Util.NumberFormat)

local fmt = NumberFormat.Short
local C = GameConfig.Combat

local worlds = {}
for _, w in ipairs(Worlds.List) do table.insert(worlds, w) end
table.sort(worlds, function(a, b) return (a.Order or 0) < (b.Order or 0) end)

local function first(world)
	local best
	for _, r in ipairs(world.Roster) do
		if not best or r.FirstWave < best.FirstWave then best = r end
	end
	return Enemies.ById[best.EnemyId]
end
local function boss(world, wave) return Enemies.ById[WaveMath.BossFor(world, wave)] end
-- the average regular monster of a wave's cast (its act or twist, as the game picks them)
local function castHealth(world, wave)
	local h = 0
	for _, x in ipairs(WaveMath.MixShares(world, wave) or {}) do
		h += x.Share * WaveMath.Health(world, x.Enemy, wave, 1, 1)
	end
	return h
end
-- a boss wave's bosses: "Name health" each, a pair joined with " + "
local function bossCell(world, wave)
	local out = {}
	for _, b in ipairs(WaveMath.BossesFor(world, wave)) do
		local e = Enemies.ById[b.EnemyId]
		table.insert(out, ("%s %s"):format(e.Name, fmt(WaveMath.Health(world, e, wave, 1, 1) * (b.HealthMult or 1))))
	end
	return table.concat(out, " + ")
end
local function playerMax(world, wave) -- as CombatService sets it, no Health upgrades
	return math.max(1, math.floor(C.PlayerMaxHealth * C.PlayerHealthGrowthPerWave ^ (wave - 1) * (world.PlayerHealthMult or 1)))
end

print("### Monster health (solo, daytime)\n")
print("The first monster of each world at wave 1, then the average monster of the wave's cast (as the game mixes it).\n")
print("| World | Wave 1 | Wave 25 | Wave 50 | Wave 99 | Boss wave 10 | Boss wave 50 | Boss wave 90 | Last boss (wave 100) |")
print("|---|---|---|---|---|---|---|---|---|")
for _, w in ipairs(worlds) do
	local e = first(w)
	local h = function(n) return fmt(castHealth(w, n)) end
	print(("| %s | %s %s | %s | %s | %s | %s | %s | %s | %s |"):format(w.Name or w.Id, e.Name, fmt(WaveMath.Health(w, e, 1, 1, 1)),
		h(25), h(50), h(99), bossCell(w, 10), bossCell(w, 50), bossCell(w, 90), bossCell(w, 100)))
end

print("\n### Hits (solo)\n")
print("| World | Monster hit on a structure, wave 1 / 50 / 99 | Last boss hit on a structure | Monster hit on you, wave 50 | Last boss hit on you (hits to kill you) | Your max health, wave 100 |")
print("|---|---|---|---|---|---|")
for _, w in ipairs(worlds) do
	local e, last = first(w), boss(w, 100)
	local sd = function(n) return fmt(WaveMath.StructureDamage(w, e, n)) end
	local hitYou = WaveMath.Damage(w, e, 50) * WaveMath.PlayerHitMult(e, 50)
	local bossYou = WaveMath.Damage(w, last, 100) * WaveMath.PlayerHitMult(last, 100)
	local hits = math.ceil(playerMax(w, 100) / bossYou)
	print(("| %s | %s / %s / %s | %s | %s | %s (%d hit%s) | %s |"):format(w.Name or w.Id, sd(1), sd(50), sd(99),
		fmt(WaveMath.StructureDamage(w, last, 100)), fmt(hitYou), fmt(bossYou), hits, hits == 1 and "" or "s",
		fmt(playerMax(w, 100))))
end
