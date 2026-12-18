-- CoinsByWave (D32, admin panel COINS tab; user request 2026-12-17: "let me set my gold to whatever amount fo gold i
-- wouldve earned by that level. like if im on wave 82, i should be able to set my gold to the amount i wouldve earned
-- at that level"): what a solo run of a world pays from wave 1 up to the start of wave N when every monster of every
-- wave is killed and all of its gold is picked up:
--   * every kill (RunPlayerService's Died handler): CoinReward x Coins.KillGrowthPerWave^(wave-1) x
--     Coins.WorldMultiplier^(world-1) x the horde share (WaveMath.RewardMult), x Coins.BossBounty for a boss, times
--     the player's Coin multiplier, rounded per kill. Monster variety (docs/design-review/monster-variety/): the
--     wave's monsters come in its mix's shares (WaveMath.MixShares, its twist included) and its count
--     (WaveMath.WaveCount); an elite (WaveMath.EliteChance) pays Data.Elites CoinMult; a split copy pays its Split
--     CoinFrac of its own Coins (and its copies in turn); a boss wave pays each of its bosses (a pair both, in full);
--   * every wave-clear bonus (RunPlayerService:WaveCleared): Coins.WaveClearBonus x WaveClearGrowthPerWave^(wave-1) x
--     the world scale x the Coin multiplier x the Wave Bonus.
-- Augments, the Lucky / Prosperous traits and the minions bosses summon are left out (they depend on the run). The
-- balance model counts the same numbers per wave (tools/balance/model.py wave(): total x coin_per_kill + boss_coins +
-- clear_coins; it counts the summons too), and tools/balance/check_coins_by_wave.luau compares the two.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Enemies = require(Data:WaitForChild("Enemies"))
local Elites = require(Data:WaitForChild("Elites"))
local WaveMath = require(script.Parent:WaitForChild("WaveMath"))

local CoinsByWave = {}

local REGULAR = {} -- WaveMath.RewardMult of a regular monster (a boss's copies of itself are regular monsters)

local function perKill(base, mult)
	return math.max(1, math.floor(base * mult + 0.5))
end

-- What the split copies of one kill of `enemy` pay, as Services.MonsterPowers makes them: Split Count copies, each a
-- Minion (one of the list) or, with none, itself (a regular monster that never splits again), paying CoinFrac of its
-- own Coins, and their copies in turn (depth-limited to 5, as WaveMath.SplitFactor). unit = what a kill pays per
-- CoinReward at this wave (KillGrowthPerWave and the world scale), mult = the Coin multiplier.
local function copyCoins(enemy, unit: number, mult: number, depth: number): number
	local sp = depth < 5 and WaveMath.Power(enemy, "Split")
	if not sp then return 0 end
	local ids = type(sp.Minion) == "string" and { sp.Minion } or sp.Minion
	if type(ids) ~= "table" or #ids == 0 then ids = { enemy.Id } end
	local sum, n = 0, 0
	for _, id in ipairs(ids) do
		local kid = Enemies.ById[id]
		if kid then
			local itself = id == enemy.Id
			local base = (kid.CoinReward or 0) * unit * WaveMath.RewardMult(itself and REGULAR or kid)
			sum += perKill(base * (sp.CoinFrac or 0), mult)
			if not itself then sum += copyCoins(kid, unit, mult, depth + 1) end
			n += 1
		end
	end
	return n > 0 and (sp.Count or 0) * sum / n or 0
end

-- One wave of a world: its kill Coins and its wave-clear Coins. mult = the Coin multiplier
-- (LuckService:CoinMultiplier), waveBonus = the Wave Bonus (LuckService:WaveBonusMult).
function CoinsByWave.Wave(world, wave: number, mult: number?, waveBonus: number?): (number, number)
	mult, waveBonus = mult or 1, waveBonus or 1
	local c = GameConfig.Coins
	local scale = (c.WorldMultiplier or 1) ^ (world.Order - 1)
	local unit = c.KillGrowthPerWave ^ (wave - 1) * scale
	local twist = WaveMath.TwistFor(world, wave)
	local elite = WaveMath.EliteChance(wave, twist)
	local each = 0 -- Coins a monster of the wave pays on average, its copies included
	for _, x in ipairs(WaveMath.MixShares(world, wave, twist or false) or WaveMath.MixShares(world, wave, false) or {}) do
		local e = x.Enemy
		local base = (e.CoinReward or 0) * unit * WaveMath.RewardMult(e)
		local own = (1 - elite) * perKill(base, mult) + elite * perKill(base * (Elites.CoinMult or 1), mult)
		each += x.Share * (own + copyCoins(e, unit, mult, 0))
	end
	local kills = WaveMath.WaveCount(world, wave, twist or false) * each
	if WaveMath.IsBossWave(world, wave) then
		for _, b in ipairs(WaveMath.BossesFor(world, wave)) do
			local boss = Enemies.ById[b.EnemyId]
			if boss then
				kills += perKill((boss.CoinReward or 0) * unit * WaveMath.RewardMult(boss) * (c.BossBounty or 1), mult)
				kills += copyCoins(boss, unit, mult, 0)
			end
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
