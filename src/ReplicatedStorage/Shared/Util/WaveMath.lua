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

-- Coins a kill of this enemy is worth, as a multiplier (hordes: each mob is worth less)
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

-- Monster strength of a world (balance model, tools/balance and docs/design-review/balance/REPORT.md):
-- Waves.HealthMult scales every monster of the world, HealthGrowthPerWave how fast they grow wave to wave,
-- BossHealthMult the bosses (every BossEvery waves), FinalBossMult the last boss on top (wave WavesToClear).
-- Optional late growth: after wave LateGrowthFrom monsters grow by LateGrowthPerWave a wave instead (Grasslands since
-- 2026-12-18: the first waves stay as they were, the rest climb; user, "the game is still way too easy").
local function strength(world, wave: number): number
	local W = world.Waves
	local from, late = W.LateGrowthFrom, W.LateGrowthPerWave
	if from and late and wave > from then
		return (W.HealthMult or 1) * W.HealthGrowthPerWave ^ (from - 1) * late ^ (wave - from)
	end
	return (W.HealthMult or 1) * W.HealthGrowthPerWave ^ (wave - 1)
end

function WaveMath.Health(world, enemy, wave: number, players: number, nightMult: number): number
	local W = world.Waves
	local h = enemy.Health * strength(world, wave) * WaveMath.DifficultyMult(players) * (nightMult or 1)
	if enemy.IsBoss then
		h *= W.BossHealthMult
		if wave >= GameConfig.Run.WavesToClear then h *= W.FinalBossMult or 1 end
	end
	h *= GameConfig.EnemyHealthMult or 1
	if not enemy.IsBoss and GameConfig.Horde then h *= GameConfig.Horde.HealthMult or 1 end -- hordes of weaker mobs
	return math.max(1, math.floor(h))
end

-- A monster's hit on a player (CombatService then applies WaveMath.PlayerHitMult).
function WaveMath.Damage(world, enemy, wave: number): number
	local d = enemy.Damage * (world.Waves.DamageGrowthPerWave or 1) ^ (wave - 1) * (GameConfig.EnemyDamageMult or 1)
	if not enemy.IsBoss and GameConfig.Horde then d *= GameConfig.Horde.DamageMult or 1 end
	return d
end

-- The share of WaveMath.Damage a player takes (before Iron Skin): monsters DamageTakenMult, bosses BossDamageTakenMult,
-- and the last boss of a world (wave WavesToClear) FinalBossDamageTakenMult, so it takes 2 hits to kill a player with
-- no Health upgrades in every world (user request 2026-12-16; picked by the balance model, targets FinalBossHits).
function WaveMath.PlayerHitMult(enemy, wave: number): number
	local C = GameConfig.Combat
	if not enemy.IsBoss then return C.DamageTakenMult end
	if wave >= GameConfig.Run.WavesToClear and C.FinalBossDamageTakenMult then return C.FinalBossDamageTakenMult end
	return C.BossDamageTakenMult
end

-- A monster's hit on a placed structure or turret: it grows with the world's monster strength (as health does), so
-- a structure as rare as your turrets lasts about as long in every world (GameConfig.Combat.StructureDamageMult).
-- Never less than the hit before the balance model (WaveMath.Damage), so the first waves of Grasslands stay as they were.
function WaveMath.StructureDamage(world, enemy, wave: number): number
	local d = enemy.Damage * strength(world, wave) * (GameConfig.EnemyDamageMult or 1)
	if not enemy.IsBoss and GameConfig.Horde then d *= GameConfig.Horde.DamageMult or 1 end
	d *= (GameConfig.Combat and GameConfig.Combat.StructureDamageMult) or 1
	return math.max(d, WaveMath.Damage(world, enemy, wave))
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
