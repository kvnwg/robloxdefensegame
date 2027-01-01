-- WaveMath: pure formulas for waves. Numbers come from Worlds/Enemies/GameConfig data.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Enemies = require(Data:WaitForChild("Enemies"))
local MonsterPowers = require(Data:WaitForChild("MonsterPowers"))
local WaveTwists = require(Data:WaitForChild("WaveTwists"))
local Elites = require(Data:WaitForChild("Elites"))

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

-- The bosses of a boss wave, as a list of { EnemyId, HealthMult } (falls back to the last Bosses entry that started
-- before it). A Bosses entry is { EnemyId = "A", Waves = { n } } or a pair { EnemyIds = { "A", "B" }, Waves = { n },
-- HealthMult = 0.6 }: each boss of a pair comes with HealthMult of its health (RunManager).
function WaveMath.BossesFor(world, wave: number): { { EnemyId: string, HealthMult: number } }
	local function list(b)
		local out = {}
		for _, id in ipairs(b.EnemyIds or { b.EnemyId }) do
			table.insert(out, { EnemyId = id, HealthMult = b.HealthMult or 1 })
		end
		return out
	end
	local fallback
	for _, b in ipairs(world.Bosses or {}) do
		if table.find(b.Waves, wave) then return list(b) end
		if b.Waves[1] <= wave then fallback = b end
	end
	return fallback and list(fallback) or {}
end

-- Boss enemy Id for a boss wave (the first one of a pair; falls back to the last boss that started before it).
function WaveMath.BossFor(world, wave: number): string?
	local first = WaveMath.BossesFor(world, wave)[1]
	return first and first.EnemyId or nil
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

-- twist (optional): the wave's twist when it isn't its own (an admin forced one; nil = the wave's own, false = none).
function WaveMath.Health(world, enemy, wave: number, players: number, nightMult: number, twist): number
	local W = world.Waves
	local h = enemy.Health * strength(world, wave) * WaveMath.DifficultyMult(players) * (nightMult or 1)
	if enemy.IsBoss then
		h *= W.BossHealthMult
		if wave >= GameConfig.Run.WavesToClear then h *= W.FinalBossMult or 1 end
	end
	h *= GameConfig.EnemyHealthMult or 1
	if not enemy.IsBoss and GameConfig.Horde then h *= GameConfig.Horde.HealthMult or 1 end -- hordes of weaker mobs
	if not enemy.IsBoss then
		h *= WaveMath.MixScale(world, wave) -- the cast's health after Waves.MixFrom
		h *= WaveMath.TwistHealthMult(world, wave, twist) -- what a twist's count clamp cut off
	end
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

-- Monster powers (Data.MonsterPowers) ------------------------------------------------------------------------------

-- The powers a monster has: a set of Data.MonsterPowers names from its Abilities (old names renamed by
-- MonsterPowers.Renamed; names with no entry there, like Thorns, are left out). The tables of Data.MonsterPowers that
-- aren't powers (Renamed, Send) never count.
local NOT_POWERS = { Renamed = true, Send = true }
local abilityCache = setmetatable({}, { __mode = "k" })
function WaveMath.Abilities(enemy): { [string]: boolean }
	local set = abilityCache[enemy]
	if set then return set end
	set = {}
	for _, a in ipairs(enemy.Abilities or {}) do
		local name = (MonsterPowers.Renamed and MonsterPowers.Renamed[a]) or a
		if type(MonsterPowers[name]) == "table" and not NOT_POWERS[name] then set[name] = true end
	end
	abilityCache[enemy] = set
	return set
end

local function overlay(out, t)
	if type(t) ~= "table" then return end
	for k, v in pairs(t) do
		if k ~= "Boss" then out[k] = v end
	end
end

-- One power's numbers for a monster, or nil when it doesn't have that power: the defaults (Data.MonsterPowers), then
-- their Boss table for a boss, then the monster's own Power.<Name>, then its own Power.<Name>.Boss. With `wave`, nil
-- too before the power's FromWave. The table is cached and shared: read it, never change it.
local powerCache = setmetatable({}, { __mode = "k" })
function WaveMath.Power(enemy, name: string, wave: number?)
	if not WaveMath.Abilities(enemy)[name] then return nil end
	local byName = powerCache[enemy]
	if not byName then
		byName = {}
		powerCache[enemy] = byName
	end
	local cfg = byName[name]
	if not cfg then
		local base = MonsterPowers[name]
		local own = enemy.Power and enemy.Power[name]
		if own == nil and enemy.Power and MonsterPowers.Renamed then
			for old, new in pairs(MonsterPowers.Renamed) do
				if new == name and enemy.Power[old] then own = enemy.Power[old] end
			end
		end
		cfg = {}
		overlay(cfg, base)
		if enemy.IsBoss then overlay(cfg, base.Boss) end
		overlay(cfg, own)
		if enemy.IsBoss and type(own) == "table" then overlay(cfg, own.Boss) end
		byName[name] = cfg
	end
	if wave and cfg.FromWave and wave < cfg.FromWave then return nil end
	return cfg
end

-- Monsters one pick of this enemy spawns: its Swarm Pack (lowest, highest), else 1, 1.
function WaveMath.Pack(enemy): (number, number)
	local sw = WaveMath.Power(enemy, "Swarm")
	local p = sw and sw.Pack
	if type(p) == "table" and tonumber(p[1]) then
		local lo = math.max(1, math.floor(tonumber(p[1])))
		local hi = math.max(lo, math.floor(tonumber(p[2]) or lo))
		return lo, hi
	end
	return 1, 1
end

-- Rosters, twists and elites (docs/design-review/monster-variety/PLAN.md) -------------------------------------------

local function collect(world, wave, ignoreLast)
	local out, sum = {}, 0
	for _, r in ipairs(world.Roster or {}) do
		local e = Enemies.ById[r.EnemyId]
		if e and not e.Minion and (r.FirstWave or 1) <= wave and (ignoreLast or r.LastWave == nil or wave <= r.LastWave) then
			local lo, hi = WaveMath.Pack(e)
			local x = { Entry = r, Enemy = e, Weight = r.Weight or 1, Pack = (lo + hi) / 2 }
			x.PickWeight = x.Weight / x.Pack
			table.insert(out, x)
			sum += x.Weight
		end
	end
	for _, x in ipairs(out) do
		x.Share = sum > 0 and x.Weight / sum or 0
	end
	return out
end

-- The roster entries in play at a wave (FirstWave <= wave <= LastWave; LastWave is optional), as a list of
-- { Entry, Enemy, Weight, PickWeight, Pack, Share }. A roster Weight is the monster's share of the monsters that come
-- (Share = Weight over the sum of them), so Swarm packs don't change the mix: Pack = monsters one pick spawns on
-- average, and PickEnemy picks a monster by PickWeight = Weight / Pack. A gap in the data (nothing in play) falls back
-- to every entry started by then, else the first.
function WaveMath.ActiveRoster(world, wave: number)
	local out = collect(world, wave, false)
	if #out == 0 then out = collect(world, wave, true) end
	if #out == 0 and world.Roster and world.Roster[1] then out = collect(world, world.Roster[1].FirstWave or 1, true) end
	return out
end

-- Does a monster fit a twist's Picks (or Extra)? Any of its tests passing is enough: Flying, Speed >= MinSpeed, or one
-- of the Abilities. No Picks: every monster fits.
local function fits(enemy, picks)
	if picks == nil then return true end
	if picks.Flying ~= nil and (enemy.Flying == true) == (picks.Flying == true) then return true end
	if picks.MinSpeed and (tonumber(enemy.Speed) or 0) >= picks.MinSpeed then return true end
	if picks.Abilities then
		local set = WaveMath.Abilities(enemy)
		for _, a in ipairs(picks.Abilities) do
			if set[a] then return true end
		end
	end
	return false
end

-- The monsters a wave picks from: the act's roster, or for a twist the part of it that fits its Picks (nil when none
-- does), plus the part that fits its Extra (nil when none does; Extra.Share of the picks come from it).
local function mix(world, wave, twist)
	local act = WaveMath.ActiveRoster(world, wave)
	if not (twist and (twist.Picks or twist.Extra)) then return act, nil end
	local main, extra = {}, {}
	for _, x in ipairs(act) do
		if fits(x.Enemy, twist.Picks) then table.insert(main, x) end
		if twist.Extra and fits(x.Enemy, twist.Extra) then table.insert(extra, x) end
	end
	if #main == 0 then return nil, nil end
	return main, #extra > 0 and extra or nil
end

-- Can this twist come at this wave? Its kind of monster has to be in the act, and an elite wave needs Elites.From.
function WaveMath.TwistFits(world, wave: number, twist): boolean
	if not twist then return false end
	if twist.EliteChance and wave < (Elites.From or 0) then return false end
	return (mix(world, wave, twist)) ~= nil
end

-- The twist of a wave (a Data.WaveTwists entry), or nil. Waves Offset, Offset + Every, ... (5, 15, ..., 95), none before
-- From (15) and never a boss wave, take the next twist of the world's Twists list (else WaveTwists.Order) in turn; one that can't come at
-- that wave (TwistFits) passes to the next in the list.
function WaveMath.TwistFor(world, wave: number)
	local T = WaveTwists
	local off, every = T.Offset or 5, T.Every or 10
	if wave < (T.From or off) or wave < off or (wave - off) % every ~= 0 or WaveMath.IsBossWave(world, wave) then return nil end
	local order = world.Twists or T.Order
	if type(order) ~= "table" or #order == 0 then return nil end
	local k = (wave - off) // every
	for i = 0, #order - 1 do
		local twist = T.ById[order[(k + i) % #order + 1]]
		if twist and WaveMath.TwistFits(world, wave, twist) then return twist end
	end
	return nil
end

-- The chance that a regular spawn comes as an elite (Data.Elites): 0 before From, then ChanceFrom rising to ChanceTo
-- at the last wave (Run.WavesToClear); a twist with its own EliteChance (ELITE WAVE) makes it that.
function WaveMath.EliteChance(wave: number, twist): number
	if type(twist) == "table" and twist.EliteChance then return twist.EliteChance end
	local E = Elites
	if wave < (E.From or math.huge) then return 0 end
	local last = (GameConfig.Run and GameConfig.Run.WavesToClear) or 100
	local k = last > E.From and math.clamp((wave - E.From) / (last - E.From), 0, 1) or 1
	return (E.ChanceFrom or 0) + ((E.ChanceTo or 0) - (E.ChanceFrom or 0)) * k
end

-- twist: nil = the wave's own (TwistFor), false = none, or a Data.WaveTwists entry
local function twistArg(world, wave, twist)
	if twist == nil then return WaveMath.TwistFor(world, wave) end
	return twist or nil
end

-- The monsters of a wave's mix and their shares of the monsters that come, as a list of { Enemy, Share } (the shares
-- sum to 1): the act's roster Weights, or a twist's part of it (its Extra brings Extra.Share of the picks). nil when
-- the twist has no monster in the act. twist: nil = the wave's own, false = none.
function WaveMath.MixShares(world, wave: number, twist)
	twist = twistArg(world, wave, twist)
	local main, extra = mix(world, wave, twist)
	if not main then return nil end
	local s = extra and math.clamp(tonumber(twist.Extra.Share) or 0, 0, 1) or 0
	local per, order = {}, {}
	local function add(list, p)
		local pw = 0
		for _, x in ipairs(list) do pw += x.PickWeight end
		if p <= 0 or pw <= 0 then return end
		for _, x in ipairs(list) do
			if per[x.Enemy] == nil then
				per[x.Enemy] = 0
				table.insert(order, x.Enemy)
			end
			per[x.Enemy] += p * x.PickWeight * x.Pack / pw -- monsters of it per pick
		end
	end
	add(main, 1 - s)
	if extra then add(extra, s) end
	local total = 0
	for _, e in ipairs(order) do total += per[e] end
	local out = {}
	for _, e in ipairs(order) do
		table.insert(out, { Enemy = e, Share = total > 0 and per[e] / total or 0 })
	end
	return out
end

-- How much health a monster brings with its split copies, as a multiple of its own: 1 without Split, else
-- 1 + Count x HealthFrac x (the mean SplitFactor of its Split Minion ids, or 1 when it splits into itself: such copies
-- never split again). Depth-limited to 5.
local splitCache = setmetatable({}, { __mode = "k" })
function WaveMath.SplitFactor(enemy, depth: number?): number
	depth = depth or 0
	if depth >= 5 then return 1 end
	if depth == 0 and splitCache[enemy] then return splitCache[enemy] end
	local f = 1
	local sp = WaveMath.Power(enemy, "Split")
	if sp then
		local ids = type(sp.Minion) == "string" and { sp.Minion } or sp.Minion
		local inner, sum, n = 1, 0, 0
		if type(ids) == "table" then
			for _, id in ipairs(ids) do
				local m = Enemies.ById[id]
				if m and id ~= enemy.Id then
					sum += WaveMath.SplitFactor(m, depth + 1)
					n += 1
				elseif m then
					sum += 1 -- into itself: its copies never split again
					n += 1
				end
			end
			if n > 0 then inner = sum / n end
		end
		f = 1 + (tonumber(sp.Count) or 0) * (tonumber(sp.HealthFrac) or 0) * inner
	end
	if depth == 0 then splitCache[enemy] = f end
	return f
end

-- Average health a monster of a wave's mix brings (MixShares): its base Health (Data.Enemies) x SplitFactor (its
-- copies' health is part of it), times 1 + EliteChance x (Elites.HealthMult - 1). nil when the twist has no monster in
-- the act. twist: nil = the wave's own, false = none.
function WaveMath.MixHealth(world, wave: number, twist): number?
	twist = twistArg(world, wave, twist)
	local shares = WaveMath.MixShares(world, wave, twist or false)
	if not shares then return nil end
	local h = 0
	for _, x in ipairs(shares) do
		h += x.Share * (tonumber(x.Enemy.Health) or 0) * WaveMath.SplitFactor(x.Enemy)
	end
	return h * (1 + WaveMath.EliteChance(wave, twist) * ((Elites.HealthMult or 1) - 1))
end

-- A change of cast doesn't make the difficulty jump: after Waves.MixFrom a regular monster's health (WaveMath.Health) is
-- scaled by MixHealth at MixFrom / MixHealth at this wave (normal mix), so a wave brings the health of the MixFrom cast
-- times the world's strength curve, whatever monsters, packs, splitters and elites make it up. 1 without MixFrom and
-- up to it. Cached per world and wave (the data doesn't change at run time).
local mixScaleCache = setmetatable({}, { __mode = "k" })
function WaveMath.MixScale(world, wave: number): number
	local from = world.Waves and world.Waves.MixFrom
	if not from or wave <= from then return 1 end
	local byWave = mixScaleCache[world]
	if not byWave then
		byWave = {}
		mixScaleCache[world] = byWave
	end
	local v = byWave[wave]
	if v == nil then
		local base, here = WaveMath.MixHealth(world, from, false), WaveMath.MixHealth(world, wave, false)
		v = (base and here and here > 0) and base / here or 1
		byWave[wave] = v
	end
	return v
end

-- The twist's count rule before the clamp: HpMult x the normal mix's MixHealth / the twist mix's. nil on a normal wave
-- (and for a twist with no monster in the act).
local function rawCountMult(world, wave, twist)
	if not twist then return nil end
	local normal, own = WaveMath.MixHealth(world, wave, false), WaveMath.MixHealth(world, wave, twist)
	if not (normal and own and own > 0) then return nil end
	return (WaveTwists.HpMult or 1) * normal / own
end

local function clampCount(raw: number): number
	return math.clamp(raw, WaveTwists.MinCountMult or 0, WaveTwists.MaxCountMult or math.huge)
end

-- How many monsters a twist wave has, as a share of a normal one (Data.WaveTwists): the count rule above, within
-- MinCountMult .. MaxCountMult. 1 on a normal wave (and for a twist with no monster in the act). What the clamp cuts
-- off goes into each monster's health (TwistHealthMult), so a twist wave carries HpMult x a normal wave's health.
-- twist: nil = the wave's own, false = none.
function WaveMath.TwistCountMult(world, wave: number, twist): number
	local raw = rawCountMult(world, wave, twistArg(world, wave, twist))
	return raw and clampCount(raw) or 1
end

-- The part of a twist's count rule the clamp cut off (raw / TwistCountMult): above 1 when the count stopped at
-- MaxCountMult (a SWARM of light pack monsters), below 1 when it stopped at MinCountMult. WaveMath.Health multiplies
-- regular monsters by it. 1 on a normal wave. Cached per world and wave for the wave's own twist.
-- twist: nil = the wave's own, false = none.
local twistHealthCache = setmetatable({}, { __mode = "k" })
function WaveMath.TwistHealthMult(world, wave: number, twist): number
	if twist == false then return 1 end
	if twist ~= nil then
		local raw = rawCountMult(world, wave, twist)
		return raw and raw / clampCount(raw) or 1
	end
	local byWave = twistHealthCache[world]
	if not byWave then
		byWave = {}
		twistHealthCache[world] = byWave
	end
	local v = byWave[wave]
	if v == nil then
		local raw = rawCountMult(world, wave, WaveMath.TwistFor(world, wave))
		v = raw and raw / clampCount(raw) or 1
		byWave[wave] = v
	end
	return v
end

-- The wave's monster count with its twist (EnemyCount x TwistCountMult; Swarm packs count each monster, summoned
-- minions and split copies don't count). twist: nil = the wave's own, false = none.
function WaveMath.WaveCount(world, wave: number, twist): number
	local n = WaveMath.EnemyCount(world, wave)
	local m = WaveMath.TwistCountMult(world, wave, twist)
	if m == 1 then return n end
	return math.max(1, math.floor(n * m + 0.5))
end

-- Weighted random regular enemy of the act (FirstWave .. LastWave), by PickWeight (ActiveRoster). twist (optional, a
-- Data.WaveTwists entry): only the monsters that fit its Picks (the act's roster when none does), Extra.Share of the
-- picks from its Extra. A Swarm monster picked here comes as a pack (WaveMath.Pack; RunManager spawns it).
function WaveMath.PickEnemy(world, wave: number, rng: Random, twist)
	local list, extra = nil, nil
	if twist then list, extra = mix(world, wave, twist) end
	if not list then list = WaveMath.ActiveRoster(world, wave) end
	if extra and rng:NextNumber() < (tonumber(twist.Extra.Share) or 0) then list = extra end
	local total = 0
	for _, x in ipairs(list) do total += x.PickWeight end
	local roll = rng:NextNumber() * total
	for _, x in ipairs(list) do
		roll -= x.PickWeight
		if roll <= 0 then return x.Enemy end
	end
	local last = list[#list]
	return last and last.Enemy or Enemies.ById[world.Roster[1].EnemyId]
end

return WaveMath
