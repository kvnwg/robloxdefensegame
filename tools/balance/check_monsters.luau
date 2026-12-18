--!nocheck
-- check_monsters.luau: the game's own WaveMath answers for every wave of the playable worlds, as JSON, so
-- monsters.py (the balance model's mirror of acts, twists, elites, boss pairs and MixScale) can be checked against it.
-- Run from the repo root:  python3 tools/balance/monsters.py --check   (runs this with Lune and compares)
local L = require("./loader")
local shared, req = L.shared, L.require
local WaveMath = req(shared.Util.WaveMath)
local Worlds = req(shared.Data.Worlds)
local Enemies = req(shared.Data.Enemies)
local serde = require("@lune/serde")

local out = {}
for _, w in ipairs(Worlds.List) do
	if w.Order <= 5 then
		local waves = {}
		for wave = 1, 100 do
			local twist = WaveMath.TwistFor(w, wave)
			local mix = {}
			for _, x in ipairs(WaveMath.MixShares(w, wave) or {}) do
				mix[x.Enemy.Id] = x.Share
			end
			local bosses = {}
			for _, b in ipairs(WaveMath.BossesFor(w, wave)) do
				if WaveMath.IsBossWave(w, wave) then table.insert(bosses, { b.EnemyId, b.HealthMult }) end
			end
			waves[wave] = {
				twist = twist and twist.Id or false,
				mix = mix,
				mixHealth = WaveMath.MixHealth(w, wave, false),
				mixScale = WaveMath.MixScale(w, wave),
				countMult = WaveMath.TwistCountMult(w, wave),
				twistHealth = WaveMath.TwistHealthMult and WaveMath.TwistHealthMult(w, wave) or false,
				eliteChance = WaveMath.EliteChance(wave, twist),
				bosses = bosses,
			}
		end
		out[w.Id] = waves
	end
end
local split = {}
for _, e in ipairs(Enemies.List) do
	split[e.Id] = WaveMath.SplitFactor(e)
end
print(serde.encode("json", { worlds = out, split = split }))
