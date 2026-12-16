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
local function playerMax(world, wave) -- as CombatService sets it, no Health upgrades
	return math.max(1, math.floor(C.PlayerMaxHealth * C.PlayerHealthGrowthPerWave ^ (wave - 1) * (world.PlayerHealthMult or 1)))
end

print("### Monster health (solo, daytime)\n")
print("| World | Monster | Wave 1 | Wave 25 | Wave 50 | Wave 99 | Boss wave 10 | Boss wave 50 | Last boss (wave 100) |")
print("|---|---|---|---|---|---|---|---|---|")
for _, w in ipairs(worlds) do
	local e = first(w)
	local h = function(n) return fmt(WaveMath.Health(w, e, n, 1, 1)) end
	local b = function(n) local x = boss(w, n); return ("%s %s"):format(x.Name, fmt(WaveMath.Health(w, x, n, 1, 1))) end
	print(("| %s | %s | %s | %s | %s | %s | %s | %s | %s |"):format(w.Name or w.Id, e.Name, h(1), h(25), h(50), h(99), b(10), b(50), b(100)))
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
