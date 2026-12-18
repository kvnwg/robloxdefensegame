--!nocheck
-- hp_at.luau: one monster's health at a wave, as the game spawns it (solo, by day unless "night"), from the data in
-- src/ (WaveMath.Health and a boss's share on a two-boss wave). For TESTING.md numbers and Studio checks.
-- Run from the repo root:  lune run tools/balance/hp_at.luau <WorldId> <EnemyId> <wave> [night]
-- e.g.  lune run tools/balance/hp_at.luau Grasslands GoblinRaider 24
local process = require("@lune/process")
local L = require("./loader")
local shared, req = L.shared, L.require
local WaveMath = req(shared.Util.WaveMath)
local Worlds = req(shared.Data.Worlds)
local Enemies = req(shared.Data.Enemies)
local NumberFormat = req(shared.Util.NumberFormat)

local worldId, enemyId, wave, night = process.args[1], process.args[2], tonumber(process.args[3]), process.args[4]
local world = Worlds.ById[worldId or ""]
local enemy = Enemies.ById[enemyId or ""]
if not (world and enemy and wave) then
	print("usage: lune run tools/balance/hp_at.luau <WorldId> <EnemyId> <wave> [night]")
	process.exit(1)
end
local dn = world.Mechanics and world.Mechanics.DayNight
local nightMult = (night == "night" and dn and dn.NightEnemyHealthMult) or 1
local hp = WaveMath.Health(world, enemy, wave, 1, nightMult)
for _, b in ipairs(WaveMath.BossesFor(world, wave)) do
	if b.EnemyId == enemy.Id then hp *= b.HealthMult or 1 end -- a boss's share on a two-boss wave
end
print(("%s %s wave %d%s: %s (%s)"):format(world.Name or world.Id, enemy.Name or enemy.Id, wave,
	nightMult ~= 1 and " at night" or "", NumberFormat.Short(hp), string.format("%.0f", hp)))
