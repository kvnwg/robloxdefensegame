-- CoinsByWave (D32, admin panel COINS tab; user request 2026-12-17: "let me set my gold to whatever amount fo gold i
-- wouldve earned by that level. like if im on wave 82, i should be able to set my gold to the amount i wouldve earned
-- at that level"): what a solo run of a world pays from wave 1 up to the start of wave N when every monster of every
-- wave is killed and all of its gold is picked up:
--   * every kill (RunPlayerService's Died handler): CoinReward x Coins.KillGrowthPerWave^(wave-1) x
--     Coins.WorldMultiplier^(world-1) x the horde share (WaveMath.RewardMult), x Coins.BossBounty for a boss, times
--     the player's Coin multiplier, rounded per kill; regular monsters in the roster's shares (WaveMath.PickEnemy);
--   * every wave-clear bonus (RunPlayerService:WaveCleared): Coins.WaveClearBonus x WaveClearGrowthPerWave^(wave-1) x
--     the world scale x the Coin multiplier x the Wave Bonus.
-- Augments and the Lucky / Prosperous traits are left out (they depend on the run). The balance model counts the same
-- numbers per wave (tools/balance/model.py wave(): total x coin_per_kill + boss_coins + clear_coins), and
-- tools/balance/check_coins_by_wave.luau compares the two.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Enemies = require(Data:WaitForChild("Enemies"))
local WaveMath = require(script.Parent:WaitForChild("WaveMath"))

local CoinsByWave = {}

local function perKill(base, mult)
	return math.max(1, math.floor(base * mult + 0.5))
end

-- One wave of a world: its kill Coins and its wave-clear Coins. mult = the Coin multiplier
-- (LuckService:CoinMultiplier), waveBonus = the Wave Bonus (LuckService:WaveBonusMult).
function CoinsByWave.Wave(world, wave: number, mult: number?, waveBonus: number?): (number, number)
	mult, waveBonus = mult or 1, waveBonus or 1
	local c = GameConfig.Coins
	local scale = (c.WorldMultiplier or 1) ^ (world.Order - 1)
	local kg = c.KillGrowthPerWave ^ (wave - 1)
	local weights, weighted = 0, 0
	for _, r in ipairs(world.Roster) do
		local e = Enemies.ById[r.EnemyId]
		if e and r.FirstWave <= wave then
			weights += r.Weight
			weighted += r.Weight * perKill((e.CoinReward or 0) * kg * scale * WaveMath.RewardMult(e), mult)
		end
	end
	local kills = weights > 0 and WaveMath.EnemyCount(world, wave) * weighted / weights or 0
	if WaveMath.IsBossWave(world, wave) then
		local boss = Enemies.ById[WaveMath.BossFor(world, wave) or ""]
		if boss then
			kills += perKill((boss.CoinReward or 0) * kg * scale * WaveMath.RewardMult(boss) * (c.BossBounty or 1), mult)
		end
	end
	local clear = math.floor(c.WaveClearBonus * c.WaveClearGrowthPerWave ^ (wave - 1) * scale * mult * waveBonus)
	return math.floor(kills + 0.5), clear
end

-- Waves 1 .. upTo - 1 (everything paid by the start of wave upTo): total, kill Coins, wave-clear Coins.
function CoinsByWave.Upto(world, upTo: number, mult: number?, waveBonus: number?): (number, number, number)
	local kills, clears = 0, 0
	for w = 1, math.min(math.floor(upTo) - 1, GameConfig.Run.WavesToClear) do
		local k, cl = CoinsByWave.Wave(world, w, mult, waveBonus)
		kills += k
		clears += cl
	end
	return kills + clears, kills, clears
end

-- A whole world cleared: every wave, plus the world-clear bonus (Coins.ClearBonusFrac x the run's kill Coins).
-- Returns total, kill Coins, wave-clear Coins, the clear bonus.
function CoinsByWave.Clear(world, mult: number?, waveBonus: number?): (number, number, number, number)
	local total, kills, clears = CoinsByWave.Upto(world, GameConfig.Run.WavesToClear + 1, mult, waveBonus)
	local bonus = math.floor(kills * (GameConfig.Coins.ClearBonusFrac or 0))
	return total + bonus, kills, clears, bonus
end

-- Every world before this one cleared once (the "and earlier worlds" switch): total.
function CoinsByWave.Earlier(worlds, world, mult: number?, waveBonus: number?): number
	local sum = 0
	for _, w in ipairs(worlds) do
		if w.Order < world.Order then sum += (CoinsByWave.Clear(w, mult, waveBonus)) end
	end
	return sum
end

return CoinsByWave
