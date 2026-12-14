-- WaveMath: pure formulas for waves. Numbers come from Worlds/Enemies/GameConfig data.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Enemies = require(Data:WaitForChild("Enemies"))

local WaveMath = {}

-- 1 + 0.75 x (players - 1). Applies to enemy health only.
function WaveMath.DifficultyMult(players: number): number
	return 1 + GameConfig.Difficulty.PerExtraPlayer * (math.max(1, players) - 1)
end

function WaveMath.EnemyCount(world, wave: number): number
	local w = world.Waves
	local n = math.min(w.MaxEnemyCount, math.floor(w.BaseEnemyCount + w.CountPerWave * (wave - 1)))
	return n * ((GameConfig.Horde and GameConfig.Horde.CountMult) or 1)
end

-- Coins / Cash a kill of this enemy is worth, as a multiplier (hordes: each mob is worth less)
function WaveMath.RewardMult(enemy): number
	if enemy.IsBoss or not GameConfig.Horde then return 1 end
	return GameConfig.Horde.RewardMult or 1
end

function WaveMath.IsBossWave(world, wave: number): boolean
	return wave > 0 and wave % world.Waves.BossEvery == 0
end

-- Boss enemy Id for a boss wave (falls back to the last boss that started before it).
function WaveMath.BossFor(world, wave: number): string?
	local fallback
	for _, b in ipairs(world.Bosses) do
		if table.find(b.Waves, wave) then return b.EnemyId end
		if b.Waves[1] <= wave then fallback = b.EnemyId end
	end
	return fallback
end

function WaveMath.Health(world, enemy, wave: number, players: number, nightMult: number): number
	local h = enemy.Health * world.Waves.HealthGrowthPerWave ^ (wave - 1) * WaveMath.DifficultyMult(players) * (nightMult or 1)
	if enemy.IsBoss then h *= world.Waves.BossHealthMult end
	h *= GameConfig.EnemyHealthMult or 1
	if not enemy.IsBoss and GameConfig.Horde then h *= GameConfig.Horde.HealthMult or 1 end -- hordes of weaker mobs
	return math.max(1, math.floor(h))
end

function WaveMath.Damage(world, enemy, wave: number): number
	local d = enemy.Damage * (world.Waves.DamageGrowthPerWave or 1) ^ (wave - 1) * (GameConfig.EnemyDamageMult or 1)
	if not enemy.IsBoss and GameConfig.Horde then d *= GameConfig.Horde.DamageMult or 1 end
	return d
end

-- Weighted random regular enemy unlocked by this wave.
function WaveMath.PickEnemy(world, wave: number, rng: Random)
	local total = 0
	for _, r in ipairs(world.Roster) do
		if r.FirstWave <= wave then total += r.Weight end
	end
	local roll = rng:NextNumber() * total
	for _, r in ipairs(world.Roster) do
		if r.FirstWave <= wave then
			roll -= r.Weight
			if roll <= 0 then return Enemies.ById[r.EnemyId] end
		end
	end
	return Enemies.ById[world.Roster[1].EnemyId]
end

return WaveMath
