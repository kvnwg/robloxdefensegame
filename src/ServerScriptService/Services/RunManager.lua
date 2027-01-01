-- RunManager: the run state machine. Idle -> Intermission <-> Wave -> GameOver / Cleared.
-- Spawns each wave (boss every 10 waves), ends the run when every player is dead at once (D7: no
-- Core; Second Wind / banked or bought revives bring the players back), handles run requests and
-- the Studio-only debug commands. All state is mirrored on ReplicatedStorage.RunState.
-- RunState WaveLive (user request 2026-12-16, rolling only during waves): true from the moment a wave starts until its
-- last monster dies; RollService rolls only then, plus the First Round Buff before the first wave (opened in StartRun,
-- closed when the first wave starts) and for Nonstop Rolling pass owners (Shared.Util.RollGate).
-- Monster variety (user request 2026-12-18, "also i need more monster variance, playing against the same monsters for
-- 100 rounds is so boring"; docs/design-review/monster-variety/CONTRACT.md): each wave picks from its act's roster
-- (WaveMath.PickEnemy), a twist wave (WaveMath.TwistFor; RunState Twist) from its kind of monster, Swarm monsters come in
-- packs, regular monsters can come as elites (Data.Elites), and a boss wave can bring a pair (WaveMath.BossesFor).
-- Services.MonsterPowers runs the powers; it gets its monsters' numbers from statsFor here.
-- Wave clock (user request 2026-12-19, "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are
-- alive in red and visible through walls"; GameConfig.Run.WaveClock, Services.WaveClock): every wave has to be cleared
-- before its clock runs out. At 0:00 the stuck monsters are removed (EnemyService:ClearStuck); if any monster is still
-- alive, or still to come, the run is lost: GameOver with RunState EndReason "TimeUp" (no Second Wind, no revive offer).
-- The clock pauses while every player is down and a revive is being decided.
-- Wave gamble (user requests 2026-12-19 and 2026-12-31, "u jump ahead 5 levels, and if u lose then u go back 10";
-- Services.WaveGamble keeps the jump): a wave jumped to that is lost, by every player going down or by the wave clock,
-- doesn't end the run (loseJump below): no Second Wind, banked Revive or revive offer is used, everyone stands at the
-- spawn again and the run goes on at an earlier wave.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Enemies = require(Data:WaitForChild("Enemies"))
local WaveMath = require(RS.Shared.Util:WaitForChild("WaveMath"))
local WaveGambleRules = require(RS.Shared.Util:WaitForChild("WaveGambleRules"))
local WaveTwists = require(Data:WaitForChild("WaveTwists"))
local Elites = require(Data:WaitForChild("Elites"))
local Admin = require(Data:WaitForChild("Admin"))

local CombatService = require(script.Parent.CombatService)
local EnemyService = require(script.Parent.EnemyService)
local DayNightService = require(script.Parent.DayNightService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local PlacementService = require(script.Parent.PlacementService)
local ProgressionService = require(script.Parent.ProgressionService)
local AugmentService = require(script.Parent.AugmentService)
local MonsterPowers = require(script.Parent.MonsterPowers)
local WaveClock = require(script.Parent.WaveClock)
local WaveGamble = require(script.Parent.WaveGamble)
local SpawnSides = require(script.Parent.SpawnSides) -- the sides of the map monsters come from
local secondWindsUsed = 0 -- Second Wind augment uses this run
local reviveUsed = false -- purchased revive, once per run
local defeatPending = false -- every player is dead; deciding between revive and GameOver
local partySize = 1      -- size of the party that started this run server (set by PartyService)
local runLeader = nil    -- UserId of the party leader (only they may restart)
local DataService = require(script.Parent.DataService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")
local Announce = Remotes:WaitForChild("Announce")

local IS_STUDIO = RunService:IsStudio()

local RunManager = {}

local runId = 0          -- bumps on every start/end so old loops stop
local world = Worlds.ById.Grasslands
local wave = 0
local playerCount = 1
local skipTo = nil       -- debug: wave number to jump to
local rng = Random.new()
local waveTwist = nil    -- the wave's twist (a Data.WaveTwists entry), nil on a normal wave and between waves
local twistForced = false -- an admin forced it (admin TOOLS): WaveMath gets it explicitly
local forcedTwist = nil  -- admin TOOLS: the twist the next wave that isn't a boss wave gets
local jumpLost = nil     -- why the wave jumped to (WaveGamble) was lost: "Down", "TimeUp" or "Admin"; the loops stop on it
local jumpBeat = false   -- admin TOOLS: the wave jumped to counts as cleared now
local allSpawned = false -- every monster of the wave has come

local function set(key, value) RunState:SetAttribute(key, value) end
local function now() return workspace:GetServerTimeNow() end
local function current(id) return id == runId end

-- a monster's numbers for a spawn now: WaveMath at this wave, the night and the players (and the twist an admin forced).
-- Services.MonsterPowers uses it too, for the minions and split copies its powers make.
-- The admin MONSTERS sliders (EnemyService:AdminMults, x1 unless an admin moved them) scale health and every hit.
local function statsFor(enemy)
	local w = math.max(1, wave)
	local hm, dm = EnemyService:AdminMults()
	local health = WaveMath.Health(world, enemy, w, playerCount, DayNightService:HealthMult(),
		twistForced and (waveTwist or false) or nil)
	return {
		Health = hm == 1 and health or math.max(1, math.floor(health * hm + 0.5)),
		Damage = WaveMath.Damage(world, enemy, w) * dm,
		HitMult = WaveMath.PlayerHitMult(enemy, w), -- share of Damage a player takes (the last boss: 2 hits)
		StructureDamage = WaveMath.StructureDamage(world, enemy, w) * dm,
		Speed = enemy.Speed * (world.Waves.EnemySpeedMult or 1) * DayNightService:SpeedMult(),
	}
end

local function spawnEnemy(enemy, spawns, stats)
	local spawnPart = spawns[rng:NextInteger(1, #spawns)]
	return EnemyService:Spawn(enemy, spawnPart, stats or statsFor(enemy))
end

-- One pick of the wave's mix (WaveMath.PickEnemy with the wave's twist): a monster, or a Swarm pack of it round one
-- spot (each one counts toward the wave's total; at most `room`). A Brutes twist makes them bigger (SizeMult), and each
-- can come as an elite (WaveMath.EliteChance). Returns how many came.
local function spawnPick(spawns, room)
	local twist = waveTwist
	local enemy = WaveMath.PickEnemy(world, wave, rng, twist)
	if twist and twist.SizeMult then enemy = MonsterPowers.Bigger(enemy, twist.SizeMult) end
	local lo, hi = WaveMath.Pack(enemy)
	local n = math.max(1, math.min(rng:NextInteger(lo, hi), room))
	local spawnPart = spawns[rng:NextInteger(1, #spawns)]
	local spread = (GameConfig.Horde and GameConfig.Horde.Spread) or 0
	local center = Vector3.new(rng:NextNumber(-spread, spread), 0, rng:NextNumber(-spread, spread))
	local packSpread = n > 1 and (WaveMath.Power(enemy, "Swarm") or {}).PackSpread or 0
	local chance = WaveMath.EliteChance(wave, twist)
	for _ = 1, n do
		local stats = statsFor(enemy)
		local e = enemy
		if chance > 0 and rng:NextNumber() < chance then
			e = MonsterPowers:MakeElite(enemy, stats, MonsterPowers:PickElite(rng))
		end
		if n > 1 then -- the pack keeps together
			stats.Offset = center + Vector3.new(rng:NextNumber(-packSpread, packSpread), 0, rng:NextNumber(-packSpread, packSpread))
		end
		EnemyService:Spawn(e, spawnPart, stats)
	end
	if n > 1 then MonsterPowers:Count("Swarm") end
	return n
end

local endRun -- (below: runWave ends the run when the wave clock runs out)

-- The wave clock ran out (GameConfig.Run.WaveClock) with monsters alive, or `unspawned` still to come. Monsters stuck
-- where nothing reaches them go first (no rewards, never a boss); if that leaves none and none are still to come, the
-- wave counts as cleared (true). Otherwise the run is lost (false).
local function timeUp(id, unspawned)
	local C = GameConfig.Run.WaveClock or {}
	local alive = EnemyService:Count()
	local stuck = EnemyService:ClearStuck(C.StuckSeconds or 20)
	task.wait() -- whatever a power was about to spawn comes at the end of the frame (EnemyService:Reserve)
	if not current(id) then return false end
	local left = EnemyService:Count()
	if left == 0 and unspawned <= 0 then
		print(("[RunManager] Wave %d: the wave clock ran out with only %d stuck monster(s) left; they were removed and the"
			.. " wave counts as cleared"):format(wave, stuck))
		return true
	end
	print(("[RunManager] Wave %d: the wave clock ran out with %d monster(s) alive (%d stuck ones removed%s); the %s is lost"):format(
		wave, alive, stuck, unspawned > 0 and (", " .. unspawned .. " still to come") or "", WaveGamble:Wave() and "jump" or "run"))
	if WaveGamble:Wave() then -- the wave jumped to: the run goes back instead of ending (runLoop)
		jumpLost = jumpLost or "TimeUp"
		return false
	end
	-- (a revive offer that opened in the same moment closes: its loop stops once the run isn't current)
	endRun("GameOver", "TimeUp")
	return false
end

-- Returns false if the run ended, a skip was requested or a wave jumped to was lost (jumpLost).
local function runWave(id)
	local isBoss = WaveMath.IsBossWave(world, wave)
	local isFinal = wave >= GameConfig.Run.WavesToClear
	-- the wave's twist (never on a boss wave): its own (WaveMath.TwistFor), or the one an admin forced (TOOLS)
	waveTwist, twistForced = nil, false
	if forcedTwist and not isBoss then
		waveTwist, twistForced, forcedTwist = forcedTwist, true, nil
		if not WaveMath.TwistFits(world, wave, waveTwist) then
			print(("[RunManager] Twist %s forced on wave %d: no monster of its kind is in this act, so the wave picks from the"
				.. " whole act"):format(waveTwist.Id, wave))
		end
	elseif not isBoss then
		waveTwist = WaveMath.TwistFor(world, wave)
	end
	allSpawned, jumpBeat = false, false
	set("Twist", waveTwist and waveTwist.Id or "") -- before WaveLive: the play log reads it when the wave starts
	set("State", "Wave")
	set("NextWaveAt", 0)
	set("WaveLive", true)
	-- the wave clock starts with the wave (the last wave of a world gets longer: its monsters take ~110 s to arrive)
	local timed = WaveClock:Start(WaveClock:SecondsFor(wave))
	require(script.Parent.RollService):CloseFirstRoundBuff() -- the first wave ends the First Round Buff
	-- the bosses: one, or a pair that come together with HealthMult of their health each (WaveMath.BossesFor)
	local bosses, names = {}, {}
	if isBoss then
		for _, b in ipairs(WaveMath.BossesFor(world, wave)) do
			local e = Enemies.ById[b.EnemyId]
			if e then
				table.insert(bosses, { Enemy = e, HealthMult = b.HealthMult or 1 })
				table.insert(names, e.Name)
			end
		end
	end
	local bossName = table.concat(names, " & ")
	Announce:FireAllClients("WaveStart", {
		Wave = wave, IsBoss = isBoss, BossName = bossName, BossNames = names, Twist = waveTwist and waveTwist.Id or "",
	})

	SpawnSides:OpenFor(wave) -- (opened in the break before; an admin start in the middle of things has them now)
	local spawns = SpawnSides:Open() -- bosses, flyers and ghosts too
	for _, b in ipairs(bosses) do
		local stats = statsFor(b.Enemy)
		stats.Health = math.max(1, math.floor(stats.Health * b.HealthMult))
		spawnEnemy(b.Enemy, spawns, stats)
	end
	if #bosses > 0 then Announce:FireAllClients("BossSpawn", { BossName = bossName }) end
	local started = os.clock()
	-- hordes (GameConfig.Horde): CountMult times the mobs in the same time, in small groups, at most MaxAlive at once
	local H = GameConfig.Horde or {}
	local mult = H.CountMult or 1
	local group = math.max(1, math.min(H.GroupSize or 1, mult))
	-- a twist wave has TwistCountMult times the monsters and spawns them that much faster, in the same time
	local countMult = WaveMath.TwistCountMult(world, wave, waveTwist or false)
	local total = WaveMath.WaveCount(world, wave, waveTwist or false)
	local spawned = 0
	while spawned < total do
		if not current(id) or skipTo or jumpLost then return false end
		if jumpBeat then break end
		if timed and WaveClock:Expired() then return timeUp(id, total - spawned) end
		if not isFinal and os.clock() - started > (world.Waves.MaxWaveSeconds or 90) then break end
		local made = 0
		if EnemyService:Count() < (H.MaxAlive or math.huge) then
			for _ = 1, math.min(group, total - spawned) do
				local n = spawnPick(spawns, total - spawned)
				spawned += n
				made += n
				if spawned >= total then break end
			end
		end
		local rush = H.Rush and EnemyService:CountWithin(H.Rush.Radius or math.huge) < (H.Rush.Below or 0) and (H.Rush.IntervalMult or 1) or 1
		-- the wait follows the monsters that came (a Swarm pack waits as long as that many single spawns would)
		task.wait(world.Waves.SpawnInterval * math.max(made, group) / mult * rush / countMult)
	end
	-- The wave ends when every enemy is dead (user request 2026-12-14), or the run is lost when the wave clock runs out
	-- first (2026-12-19, timeUp). Enemies whose count stops dropping for Run.StuckSeconds are stuck somewhere: the
	-- non-boss ones are removed (no rewards).
	allSpawned = true
	if jumpBeat then EnemyService:ClearAll() end -- (admin TOOLS "Gamble: beat this wave")
	local lastCount, lastChange = EnemyService:Count(), os.clock()
	while EnemyService:Count() > 0 do
		if not current(id) or skipTo or jumpLost then return false end
		if jumpBeat then EnemyService:ClearAll() break end
		if timed and WaveClock:Expired() then return timeUp(id, 0) end
		local c = EnemyService:Count()
		if c ~= lastCount then
			lastCount, lastChange = c, os.clock()
		elseif os.clock() - lastChange > (GameConfig.Run.StuckSeconds or 90) then
			EnemyService:ClearStragglers()
			lastChange = os.clock()
		end
		task.wait(0.25)
	end
	return current(id)
end

-- Between waves (user request 2026-12-14): the next wave waits until every player pressed START WAVE
-- (RunRequest "NextWave"; READY n/m in co-op). Players with AUTO WAVE ticked count as ready; when all of
-- them are auto, the wave starts after `seconds` (NextWaveAt), and any press starts it at once.
-- RunState: WaveWaiting (waiting for presses), WaveReady / WaveReadyNeed, NextWaveAt (auto countdown).
local waveReady = {}
-- holdBuff (the run's first break): the wave waits while First Round Buff rolls are still coming
-- (RollService:BuffHold, RunState BuffHold; user request 2026-12-18, "the start of every map needs 20 rolls or else
-- how tf will someone play"): presses are refused and the AUTO WAVE countdown starts once it is 0. After
-- AutoRoll.FirstRoundHoldMax seconds the hold lifts, so a stalled roll can never stall the run.
local function intermission(id, seconds, holdBuff)
	set("State", "Intermission")
	SpawnSides:OpenFor(WaveGambleRules.NextWave(RunState)) -- a side the next wave brings opens now, where you can see it
	table.clear(waveReady)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("WaveReady", nil) end
	local autoSince = nil
	local jumped = WaveGamble:Wave() -- a jump in this break (WaveGamble) starts the AUTO WAVE countdown again
	local holdUntil = holdBuff and now() + (GameConfig.AutoRoll.FirstRoundHoldMax or 120) or 0
	local RollService = require(script.Parent.RollService)
	while current(id) and not skipTo and not jumpLost do
		if WaveGamble:Wave() ~= jumped then
			jumped = WaveGamble:Wave()
			autoSince = nil
		end
		local hold = 0
		if holdBuff then
			hold = RollService:BuffHold()
			if hold > 0 and now() >= holdUntil then
				warn(("[RunManager] First Round Buff hold lifted after %ds with %d roll(s) left"):format(
					GameConfig.AutoRoll.FirstRoundHoldMax or 120, hold))
				hold, holdBuff = 0, false
			elseif hold <= 0 then
				holdBuff = false -- used up: the break goes on as any other (it never holds again this break)
			end
		end
		set("BuffHold", hold)
		if hold > 0 then
			-- nobody can start the wave yet; presses made before the hold are dropped (refused at the request)
			table.clear(waveReady)
			for _, p in ipairs(Players:GetPlayers()) do
				if p:GetAttribute("WaveReady") ~= nil then p:SetAttribute("WaveReady", nil) end
			end
			autoSince = nil
			set("WaveReady", 0)
			set("WaveReadyNeed", #Players:GetPlayers())
			set("NextWaveAt", 0)
			set("WaveWaiting", false)
			task.wait(0.15)
			continue
		end
		local list = Players:GetPlayers()
		local nReady, anyPressed = 0, false
		for _, p in ipairs(list) do
			if waveReady[p] then
				nReady += 1
				anyPressed = true
			elseif p:GetAttribute("AutoWaveOn") == true then
				nReady += 1
			end
		end
		set("WaveReady", nReady)
		set("WaveReadyNeed", #list)
		local allReady = #list > 0 and nReady >= #list
		if allReady and anyPressed then
			break
		elseif allReady then
			autoSince = autoSince or now()
			set("NextWaveAt", autoSince + seconds)
			set("WaveWaiting", false)
			if now() >= autoSince + seconds then break end
		else
			autoSince = nil
			set("NextWaveAt", 0)
			set("WaveWaiting", true)
		end
		task.wait(0.15)
	end
	set("WaveWaiting", false)
	set("NextWaveAt", 0)
	set("BuffHold", 0)
	table.clear(waveReady)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("WaveReady", nil) end
end

-- Co-op roll station (D5, was the base shop; co-op players roll there): only in runs with 2+ players.
-- Model: ServerStorage.CoopShops.<style>.
local function placeCoopShop()
	local map = workspace:WaitForChild("Map")
	local old = map:FindFirstChild("CoopShop")
	if old then old:Destroy() end
	if playerCount < 2 then return end
	local style = world.Map and world.Map.CoopShopStyle or world.Id
	local template = game:GetService("ServerStorage"):FindFirstChild("CoopShops")
	template = template and template:FindFirstChild(style)
	local spot = map:FindFirstChild("CoopShopSpot")
	if not template or not spot then
		warn("[RunManager] Co-op shop model or spot missing for " .. tostring(style))
		return
	end
	local old = map:FindFirstChild("CoopShop")
	if old then old:Destroy() end
	local shop = template:Clone()
	shop.Name = "CoopShop"
	local base = shop.PrimaryPart
	local groundCF = spot.CFrame - Vector3.new(0, spot.Size.Y / 2, 0)
	shop:PivotTo(groundCF + Vector3.new(0, base.Size.Y / 2, 0))
	shop.Parent = map
end

-- reason: why a GameOver happened, nil for every player down (RunState EndReason; "TimeUp": the wave clock ran out,
-- GameOverController says so). (Declared above runWave.)
function endRun(state, reason)
	runId += 1
	defeatPending = false
	CombatService:SetHold(false)
	DayNightService:Stop()
	require(script.Parent.WeatherService):Stop()
	WaveClock:Reset() -- (before WaveLive: the play log reads how the clock ended when the wave closes)
	set("EndReason", reason or "") -- before State: the game over card reads it when State changes
	set("State", state)
	set("NextWaveAt", 0)
	set("WaveLive", false)
	set("Twist", "")
	waveTwist, twistForced = nil, false
	WaveGamble:Reset()
	jumpLost = nil
	require(script.Parent.RollService):CloseFirstRoundBuff()
	Announce:FireAllClients(state, { Wave = wave, Reason = reason, Limit = reason == "TimeUp" and WaveClock:SecondsFor(wave) or nil })
	ProgressionService:RunEnded(state, wave, playerCount >= 2) -- co-op clears don't count for rebirth steps
	task.delay(2, function()
		if RunState:GetAttribute("State") == state then EnemyService:ClearAll() end
	end)
end

-- A lost wave gamble (the wave jumped to, jumpLost): the run goes on at WaveGamble:Back() instead of ending. The card
-- shows it for WaveGamble.LostSeconds (RunState GambleHold: no wave can be started), then the monsters are gone and
-- everyone stands at the spawn, alive and shielded; the break before that wave follows (runLoop). Placed turrets and
-- structures stay as they are. The wave wasn't cleared: no record, no checkpoint, no augment pick, no wave Coins.
-- Returns false when the run ended meanwhile.
local function loseJump(id)
	local why = jumpLost
	jumpLost = nil
	local lostWave, back = WaveGamble:Wave() or wave, WaveGamble:Back() or 1
	set("State", "Intermission")
	set("WaveWaiting", false)
	set("NextWaveAt", 0)
	set("GambleHold", true)
	wave = back - 1
	set("Wave", wave)
	WaveGamble:Lost()
	waveTwist, twistForced = nil, false
	set("Twist", "")
	set("WaveLive", false) -- last: the play log closes the wave's row with how it went
	print(("[RunManager] Wave %d, jumped to, is lost (%s): the run goes on at wave %d"):format(lostWave, tostring(why), back))
	local seconds = GameConfig.WaveGamble.LostSeconds or 1.6
	for _, p in ipairs(Players:GetPlayers()) do CombatService:PullShield(p, seconds) end -- (alive when the clock ran out)
	task.wait(seconds)
	if not current(id) then return false end
	EnemyService:ClearAll()
	CombatService:BackToSpawn()
	set("GambleHold", false)
	return true
end

local function runLoop(id)
	intermission(id, GameConfig.Run.FirstWaveDelay, true) -- the run's first break waits for the First Round Buff
	while current(id) do
		if skipTo then
			WaveGamble:Void() -- an admin jump in the middle of a wave gamble: neither won nor lost
			jumpLost = nil
			EnemyService:ClearAll()
			wave = skipTo - 1
			skipTo = nil
			SpawnSides:SetFor(wave + 1) -- the sides that wave has in a normal run
		end
		if jumpLost then -- (everyone went down in the break before the wave jumped to)
			if not loseJump(id) then return end
			intermission(id, world.Waves.BreakSeconds)
			continue
		end
		wave = WaveGamble:Wave() or wave + 1
		set("Wave", wave)
		-- Wave Gift augment: free rolls at the start of every wave
		for _, p in ipairs(Players:GetPlayers()) do
			local st = RunPlayerService:Get(p)
			local n = AugmentService:Sum(p, "FreeRollPerWave", "Rolls")
			if st and n > 0 then
				st.FreeRolls = (st.FreeRolls or 0) + n
				p:SetAttribute("FreeRolls", st.FreeRolls)
			end
		end
		local cleared = runWave(id)
		WaveClock:Stop() -- no clock in the break (before WaveLive: the play log reads how it ended)
		if current(id) and jumpLost and not skipTo then
			if not loseJump(id) then return end
			intermission(id, world.Waves.BreakSeconds)
			continue
		end
		if cleared then WaveGamble:Beat() end -- the wave jumped to (if it was one): the run goes on from here
		waveTwist, twistForced = nil, false -- the break has no twist
		if current(id) then
			set("Twist", "")
			set("WaveLive", false) -- the last monster is dead (or a debug skip): rolling waits
		end
		if not current(id) then return end
		if WaveGamble:Wave() then continue end -- an admin jumped away from a wave jumped to: not beaten, so nothing counts
		ProgressionService:WavePassed(wave, playerCount >= 2)
		-- after every boss wave the run pauses while everyone picks an augment; once a run per boss wave, so a boss wave
		-- played again after a lost jump (Services.WaveGamble) offers none (RunState AugmentsUpTo)
		if WaveMath.IsBossWave(world, wave) and wave < GameConfig.Run.WavesToClear and not skipTo
			and wave > (tonumber(RunState:GetAttribute("AugmentsUpTo")) or 0) then
			set("AugmentsUpTo", wave)
			set("State", "Intermission")
			set("NextWaveAt", 0)
			set("AugmentPick", true)
			AugmentService:OfferAll(function() return current(id) end)
			set("AugmentPick", false)
			if not current(id) then return end
		end
		if cleared and EnemyService:Count() == 0 then RunPlayerService:WaveCleared(wave) end
		if cleared and wave >= GameConfig.Run.WavesToClear and EnemyService:Count() == 0 then
			endRun("Cleared")
			return
		end
		if not skipTo then
			intermission(id, world.Waves.BreakSeconds)
		end
	end
end

local starting = false
-- opts = { World = worldId?, Continue = boolean? } (solo continue restores the checkpoint)
-- Admin panel (D32, AdminService / PartyService:AdminStart): Admin = true starts any world (locked ones too) and
-- StartWave = n begins the run with the break before wave n (as a checkpoint at wave n - 1 would).
function RunManager:StartRun(opts)
	opts = type(opts) == "table" and opts or {}
	local state = RunState:GetAttribute("State")
	if starting or (state ~= "Idle" and state ~= "GameOver" and state ~= "Cleared") then return end
	starting = true
	runId += 1
	local id = runId
	wave = 0
	skipTo = nil
	if opts.PartySize then partySize = math.clamp(math.floor(tonumber(opts.PartySize) or 1), 1, 4) end
	if opts.Leader ~= nil then runLeader = opts.Leader end
	playerCount = math.max(1, #Players:GetPlayers(), partySize)
	-- world choice: must be enabled and unlocked by every player
	local wanted = type(opts.World) == "string" and Worlds.ById[opts.World]
	if wanted and (wanted.Enabled or opts.Admin == true) then
		local ok = true
		for _, p in ipairs(Players:GetPlayers()) do
			local d = DataService:GetData(p)
			if not d or d.HighestUnlockedWorld < wanted.Order then ok = false end
		end
		if ok or opts.Admin == true then world = wanted end
	end
	EnemyService:ClearAll()
	PlacementService:ClearAll()
	require(script.Parent.MapService):Load(world)
	placeCoopShop()
	DayNightService:Start(world)
	require(script.Parent.WeatherService):Start(world)
	set("WorldName", world.Name)
	set("WorldOrder", world.Order)
	set("Wave", 0)
	set("Players", playerCount)
	set("IsCoop", playerCount >= 2)
	PlacementService:ClearAll()
	AugmentService:Reset()
	require(script.Parent.RunStatsService):Reset() -- this run's numbers start from zero (Run Stats panel)
	MonsterPowers:Reset() -- and the power log
	waveTwist, twistForced, forcedTwist = nil, false, nil
	set("Twist", "")
	secondWindsUsed = 0
	reviveUsed = false
	defeatPending = false
	WaveClock:Reset()
	set("EndReason", "")
	set("ReviveOfferUntil", 0)
	set("AugmentPick", false)
	set("WaveLive", false)
	RunPlayerService:ResetAll()
	require(script.Parent.RollService):OpenFirstRoundBuff() -- every run (a continued one too) starts with it

	-- the wave gamble (Services.WaveGamble): the highest wave this run cleared (a lost jump keeps the run's slots, D4)
	-- and the last boss wave that offered its augment pick; a CONTINUE takes both from its checkpoint (RestoreCheckpoint)
	WaveGamble:Reset()
	jumpLost, jumpBeat, allSpawned = nil, false, false
	set("WavePeak", 0)
	set("AugmentsUpTo", 0)
	SpawnSides:Reset() -- no side yet; a CONTINUE keeps its checkpoint's (RestoreCheckpoint)
	ProgressionService:NewRun() -- (the checkpoint in the save is an older run's, unless this run continues it)
	local soloPlayer = playerCount == 1 and Players:GetPlayers()[1]
	if opts.Continue and soloPlayer and ProgressionService:GetCheckpoint(soloPlayer, world.Order) then
		wave = ProgressionService:RestoreCheckpoint(soloPlayer, world.Order)
		set("Wave", wave)
	elseif tonumber(opts.StartWave) and tonumber(opts.StartWave) > 1 then
		wave = math.clamp(math.floor(tonumber(opts.StartWave)), 1, GameConfig.Run.WavesToClear) - 1
		set("Wave", wave)
	end
	ProgressionService:RunStarted(wave)
	-- the caps a run uses (solo: your rebirths; co-op: the world's preset, D4/D5); until 2026-12-17 the HUD and the
	-- turret hotbar kept the lobby's numbers until the first placement
	for _, p in ipairs(Players:GetPlayers()) do PlacementService:SyncLimits(p) end
	CombatService:ResetRun() -- everyone alive at full health
	EnemyService:PrecomputePaths() -- yields ~1-2 s; players can already roll
	SpawnSides:Start(world, wave + 1) -- the first side opens (a CONTINUE: the ones it had)
	print(("[RunManager] Run started: %s, %d player(s)"):format(world.Name, playerCount))
	starting = false
	task.spawn(runLoop, id)
end

-- Ends the run without a result (back to the lobby in Studio in-place runs).
function RunManager:StopToIdle()
	runId += 1
	defeatPending = false
	CombatService:SetHold(false)
	DayNightService:Stop()
	require(script.Parent.WeatherService):Stop()
	EnemyService:ClearAll()
	PlacementService:ClearAll()
	AugmentService:Reset()
	RunPlayerService:ResetAll()
	require(script.Parent.RollService):CloseFirstRoundBuff()
	local map = workspace:FindFirstChild("Map")
	local shop = map and map:FindFirstChild("CoopShop")
	if shop then shop:Destroy() end
	set("IsCoop", false)
	set("Wave", 0)
	set("NextWaveAt", 0)
	WaveClock:Reset()
	set("EndReason", "")
	set("WaveLive", false)
	set("Twist", "")
	waveTwist, twistForced, forcedTwist = nil, false, nil
	WaveGamble:Reset() -- (a run stopped in the middle of a jump was left: its checkpoint waits at the loss)
	SpawnSides:Reset()
	jumpLost, jumpBeat, allSpawned = nil, false, false
	set("State", "Idle")
end

-- Debug helpers ------------------------------------------------------------

-- The players a debug action touches: everyone (the Studio debug panel), or only the admin who pressed it in the
-- admin panel's TOOLS (RunManager:Debug, D32), so a test in a live server never gives Coins or items to anyone else.
local debugOnly = nil
local function debugPlayers()
	return debugOnly and { debugOnly } or Players:GetPlayers()
end

local function skipWaves(n)
	if not RunState:GetAttribute("State"):match("^[IW]") or RunState:GetAttribute("State") == "Idle" then return end
	skipTo = math.clamp(wave + n, 1, GameConfig.Run.WavesToClear)
end

-- Monster variety tools (admin TOOLS "Monsters", docs/design-review/monster-variety/) -----------------------------
local function inRun()
	local st = RunState:GetAttribute("State")
	return st == "Wave" or st == "Intermission"
end

-- every monster: this world's roster, then its bosses, then the rest of Data.Enemies
local function monsterList()
	local list, seen = {}, {}
	local function add(e)
		if e and not seen[e] then
			seen[e] = true
			table.insert(list, e)
		end
	end
	for _, r in ipairs(world.Roster or {}) do add(Enemies.ById[r.EnemyId]) end
	for _, b in ipairs(world.Bosses or {}) do
		for _, bossId in ipairs(b.EnemyIds or { b.EnemyId }) do add(Enemies.ById[bossId]) end
	end
	for _, e in ipairs(Enemies.List) do add(e) end
	return list
end

local function describe(e)
	local powers = {}
	for name in pairs(WaveMath.Abilities(e)) do table.insert(powers, name) end
	table.sort(powers)
	return ("%s (%s%s)"):format(e.Id, e.IsBoss and "boss: " or (e.Minion and "minion: " or ""),
		#powers > 0 and table.concat(powers, ", ") or "no powers")
end

-- spawns the monsters in a row in front of the player (Admin.MonsterSpawn); they hunt at once (D7). tweak(stats, enemy)
-- may change the numbers and returns the enemy to spawn (an elite). They don't count as the wave's own (play log).
local function spawnRow(player, list, tweak)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and inRun()) then return 0 end
	local M = Admin.MonsterSpawn
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-look.Z, 0, look.X)
	for i, enemy in ipairs(list) do
		local stats = statsFor(enemy)
		local e = tweak and tweak(stats, enemy) or enemy
		stats.At = root.Position + look * M.Distance + side * ((i - (#list + 1) / 2) * M.Gap)
		stats.Extra = "Admin"
		EnemyService:Spawn(e, nil, stats)
	end
	return #list
end

local monsterCursor = 0 -- SpawnMonster: where it is in monsterList()

local DEBUG = {
	KillAll = function() EnemyService:KillAll() end,
	SkipWaves = function(n) skipWaves(math.clamp(tonumber(n) or 1, 1, 50)) end,
	-- the new turrets of the admin get n waves older (what grows, grows)
	AgeTurrets = function(n)
		for _, p in ipairs(debugPlayers()) do
			print(("[Debug] %d new turrets are %d waves older"):format(require(script.Parent.TurretActs):Age(p, math.clamp(tonumber(n) or 10, 1, 50)), n or 10))
		end
	end,
	SkipToBoss = function()
		local every = world.Waves.BossEvery
		skipWaves((math.floor(wave / every) + 1) * every - wave)
	end,
	-- hurts every living player by a fraction of max health (1 = kill)
	HurtPlayers = function(fraction)
		CombatService:HurtAll(math.clamp(tonumber(fraction) or 0.25, 0, 1), debugOnly)
	end,
	ToggleNight = function() DayNightService:Toggle() end,
	-- the castle rework's cube test (step 0, Services.CastleTest): "Ring" = 60 parts, "One" = a wall and two rooms in
	-- front of the admin, "Merged" = merged looks on / off, "Clear"
	CubeTest = function(what, player)
		local CastleTest = require(script.Parent.CastleTest)
		local fn = ({ Ring = CastleTest.Ring, One = CastleTest.One, Rooms = CastleTest.Rooms, Merged = CastleTest.Merged, Clear = CastleTest.Clear })[what]
		if not fn then return false end
		return fn(player)
	end,
	-- the castle's rules (Services.CastleService; says so while GameConfig.Castle.On is off)
	Castle = function(what, player) return require(script.Parent.CastleService):Sample(player, what) end,
	-- prints every player's numbers for this run (the Run Stats panel's numbers) to the Output
	RunStats = function() require(script.Parent.RunStatsService):Print() end,
	-- starts wave n at once (forward or back; for testing a wave again and again)
	SetWave = function(n)
		local st = RunState:GetAttribute("State")
		if st ~= "Intermission" and st ~= "Wave" then return end
		skipTo = math.clamp(math.floor(tonumber(n) or 1), 1, GameConfig.Run.WavesToClear)
	end,
	-- destroys each player's structure nearest to them (optionally only one with this ItemId), as if enemies broke it:
	-- for testing falling stacks and turrets dropping off a destroyed structure
	BreakStructure = function(itemId)
		for _, p in ipairs(debugPlayers()) do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local best, bestD
			for _, o in pairs(PlacementService:GetAll()) do
				if o.Owner == p and o.Category == "Structure" and not o.Dead and (type(itemId) ~= "string" or o.Item.Id == itemId) then
					local d = hrp and (o.CFrame.Position - hrp.Position).Magnitude or 0
					if not bestD or d < bestD then best, bestD = o, d end
				end
			end
			if best then PlacementService:Damage(best, math.huge) end
		end
	end,
	-- hits each player's structure nearest to them for a fraction of its max health, from where they stand (as an
	-- enemy there would: a fortress loses the room nearest to them first)
	HitStructure = function(frac)
		frac = math.clamp(tonumber(frac) or 0.3, 0.01, 1)
		for _, p in ipairs(debugPlayers()) do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local best, bestD
			for _, o in pairs(PlacementService:GetAll()) do
				if o.Owner == p and o.Category == "Structure" and not o.Dead then
					local d = hrp and (o.CFrame.Position - hrp.Position).Magnitude or 0
					if not bestD or d < bestD then best, bestD = o, d end
				end
			end
			if best then PlacementService:Damage(best, best.MaxHealth * frac, hrp and { Ground = hrp.Position } or nil) end
		end
	end,
	-- fortress stacking checks (docs/design-review/fortress-stacking/BRIEF.md): the structures to stack and a turret
	StackKit = function()
		local ItemCatalog = require(game:GetService("ReplicatedStorage").Shared.Util.ItemCatalog)
		local kit = { "MoonstoneHall", "GraniteKeep", "EternityCitadel", "EternityCitadel", "MagmaRampart", "ClayBrickWall",
			"SunstonePalace", "TimberShack" }
		for _, item in ipairs(ItemCatalog.PoolForWorld(1)) do -- and the commonest turret (the list is rarest first)
			if item.Category == "Turret" then kit[9] = item.Id end
		end
		for _, p in ipairs(debugPlayers()) do
			for _, id in ipairs(kit) do
				if ItemCatalog.Get(id) then RunPlayerService:AddItem(p, { ItemId = id, Trait = "Sturdy", SellValue = 1 }) end
			end
		end
	end,
	-- prints every placed structure: floor and top, what holds it up, rooms cut down to the deck or fallen, turrets
	StackReport = function()
		print("[Stacking] report:")
		for _, line in ipairs(PlacementService:StackReport()) do print("[Stacking]", line) end
	end,
	-- turrets in the air (PlacementService:FloatingTurrets): arg "report" lists them, else they drop
	FloatingTurrets = function(arg)
		local lines = PlacementService:FloatingTurrets(arg ~= "report")
		print(("[Placement] floating turrets: %d%s"):format(#lines, arg == "report" and " (listed only)" or ""))
		for _, line in ipairs(lines) do print("[Placement]", line) end
	end,
	-- a rare-pull cutscene for the player: arg = odds for the player, or { Odds, Rarity } (D18, PullMoment)
	ForcePull = function(arg, player)
		if not player then return end
		local odds, rarity = arg, nil
		if type(arg) == "table" then odds, rarity = arg.Odds, arg.Rarity end
		require(script.Parent.RollService):ForcePull(player, tonumber(odds) or 1e3, rarity)
	end,
	LuckBoost = function(mult)
		-- toggles a run Luck multiplier (for testing big reveals)
		for _, p in ipairs(debugPlayers()) do
			local st = RunPlayerService:Get(p)
			if st then
				st.LuckMult = (st.LuckMult == 1) and math.clamp(tonumber(mult) or 1e6, 1, 1e12) or 1
				RunPlayerService:Sync(p)
			end
		end
	end,
	-- potions that monsters drop (Data.PotionDrops): drop chance 100% <-> normal, or one now ("Luck" / "RollSpeed")
	-- as if the monster nearest to you dropped it
	PotionChance = function(_, player) require(script.Parent.RunBuffService):ToggleDebugChance(player) end,
	DropPotion = function(id, player) require(script.Parent.RunBuffService):DebugDrop(player, id) end,
	-- "Spawn1" -> 5 basic ground enemies at that gate (for testing structures and turrets)
	SpawnAt = function(spawnName)
		local part = type(spawnName) == "string" and workspace.Map.EnemySpawns:FindFirstChild(spawnName)
		if not part then return end
		local Enemies = require(game:GetService("ReplicatedStorage").Shared.Data.Enemies)
		for _, e in ipairs(Enemies.List) do
			if not e.Flying and not e.IsBoss then
				for _ = 1, 5 do spawnEnemy(e, { part }) end
				break
			end
		end
	end,
	-- SpawnEnemy "id [count] [spawnName]" -> count (default 1, max 30) of that enemy at one gate (or a random open one);
	-- spawnName "near": in a row in front of the player who asked (monster variety: any monster by id near you)
	SpawnEnemy = function(arg, player)
		if type(arg) ~= "string" then return end
		local enemyId, n, spawnName = table.unpack(string.split(arg, " "))
		local Enemies = require(game:GetService("ReplicatedStorage").Shared.Data.Enemies)
		local e
		for _, x in ipairs(Enemies.List) do
			if x.Id == enemyId then e = x break end
		end
		if not e or not world then return end
		if spawnName == "near" then
			if spawnRow(player, table.create(math.clamp(tonumber(n) or 1, 1, 30), e)) > 0 then
				print("[RunManager] Spawned " .. describe(e))
			end
			return
		end
		local spawns = SpawnSides:Open()
		local part = type(spawnName) == "string" and workspace.Map.EnemySpawns:FindFirstChild(spawnName)
		for _ = 1, math.clamp(tonumber(n) or 1, 1, 30) do
			spawnEnemy(e, part and { part } or spawns)
		end
	end,
	-- manning (ManningService): get on your nearest turret from wherever you stand; ManLog toggles a log of every
	-- turret's shots per second and damage per shot, on its own and manned (arg = seconds to record)
	ManNearest = function(_, player)
		if player then require(script.Parent.ManningService):DebugMountNearest(player) end
	end,
	ManLog = function(seconds, player)
		if player then require(script.Parent.ManningService):DebugLog(player, tonumber(seconds) or 30) end
	end,
	-- Barracks (BarracksService, docs/design-review/barracks/BRIEF.md): every barracks into each bag (commonest first),
	-- every squad to the Output, every soldier removed (the squads train again), and the stress test (squads x3 and one
	-- player may fill the server cap, for frame times with every barracks full; press again to stop)
	BarracksKit = function()
		local ItemCatalog = require(game:GetService("ReplicatedStorage").Shared.Util.ItemCatalog)
		local list = {}
		for _, item in ipairs(ItemCatalog.All) do
			if item.Kind == "Barracks" then table.insert(list, item) end
		end
		table.sort(list, function(a, b) return a.Chance < b.Chance end)
		for _, p in ipairs(debugPlayers()) do
			for _, item in ipairs(list) do RunPlayerService:AddItem(p, { ItemId = item.Id, Trait = "Sturdy", SellValue = 1 }) end
		end
	end,
	SoldierReport = function() require(script.Parent.BarracksService):Report() end,
	ClearSoldiers = function() require(script.Parent.BarracksService):ClearSoldiers() end,
	SoldierStress = function(k)
		local Barracks = require(script.Parent.BarracksService)
		Barracks:SetStress(Barracks:Stress() > 1 and 1 or (tonumber(k) or 3))
	end,
	GiveItem = function(itemId, mutation)
		local ItemCatalog = require(game:GetService("ReplicatedStorage").Shared.Util.ItemCatalog)
		local item = type(itemId) == "string" and ItemCatalog.Get(itemId)
		if not item then return end
		for _, p in ipairs(debugPlayers()) do
			RunPlayerService:AddItem(p, { ItemId = item.Id, Mutation = type(mutation) == "string" and mutation or nil, Trait = "Sturdy", SellValue = 1 })
		end
	end,
	-- 3 Trait Rerolls + 1 Luck Potion + 5K Coins (for testing Phase 6/7 screens)
	GiveMeta = function()
		local MetaService = require(script.Parent.MetaService)
		for _, p in ipairs(debugPlayers()) do
			MetaService:Grant(p, { Kind = "TraitRerolls", Amount = 3 })
			MetaService:Grant(p, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 })
			MetaService:Grant(p, { Kind = "Coins", Amount = 5000 })
		end
	end,
	-- unlock every enabled world for testing
	UnlockWorlds = function()
		for _, p in ipairs(debugPlayers()) do
			local d = DataService:GetData(p)
			if d then
				d.HighestUnlockedWorld = #Worlds.List
				d.HighestClearedWorld = math.max(d.HighestClearedWorld or 0, #Worlds.List) -- lets Rebirth be tested
				d.HighestSoloClearedWorld = math.max(d.HighestSoloClearedWorld or 0, #Worlds.List) -- (rebirth steps read solo records)
				d.Stats.HighestSoloWave = math.max(d.Stats.HighestSoloWave or 0, GameConfig.Run.WavesToClear)
				d.Stats.HighestWave = math.max(d.Stats.HighestWave or 0, GameConfig.Run.WavesToClear)
				d.RebirthReady = true
				require(script.Parent.Wallet).Add(p, 100000)
				ProgressionService:Send(p)
			end
		end
	end,
	-- +5 Rebirth Points (testing Rebirth Stats)
	GiveRebirthPoints = function(n)
		for _, p in ipairs(debugPlayers()) do
			local d = DataService:GetData(p)
			if d then
				d.RebirthPoints = (d.RebirthPoints or 0) + math.clamp(math.floor(tonumber(n) or 5), 1, 100)
				ProgressionService:Send(p)
			end
		end
	end,
	-- the dice of an older save (testing that the Wooden start of 2027-01-01 takes nothing from one, without a rejoin):
	-- your dice as a save from the Iron start had them (Wooden, Stone and Iron owned, Iron equipped; better dice stay
	-- owned), then the step every load runs (ProgressionService:EnsureStartDice), which must change nothing; the Output
	-- says what you have after it. Only the player who asks, from the client command bar:
	-- game.ReplicatedStorage.Remotes.DebugRequest:FireServer("OldSaveDice")
	OldSaveDice = function(_, player)
		local Dice = require(Data:WaitForChild("Dice"))
		for _, p in ipairs(player and { player } or debugPlayers()) do
			local d = DataService:GetData(p)
			if d then
				d.OwnedDice = type(d.OwnedDice) == "table" and d.OwnedDice or {}
				for _, id in ipairs({ "Wooden", "Stone", "Iron" }) do d.OwnedDice[id] = true end
				d.EquippedDie = "Iron"
				local changed = ProgressionService:EnsureStartDice(p)
				local have = {}
				for _, die in ipairs(Dice.List) do
					if d.OwnedDice[die.Id] then table.insert(have, die.Name) end
				end
				print(("[Debug] %s: old save's dice %s: %s owned, %s equipped"):format(p.Name,
					changed and "CHANGED by the load" or "kept", table.concat(have, ", "), tostring(d.EquippedDie)))
				ProgressionService:Send(p)
			end
		end
	end,
	-- Daily Rewards: make Day n the next claimable day (testing the calendar and the Day 7 free rebirth)
	DailyDay = function(n)
		n = math.clamp(math.floor(tonumber(n) or 7), 1, 7)
		for _, p in ipairs(debugPlayers()) do
			local d = DataService:GetData(p)
			if d and d.Progress and d.Progress.Daily then
				d.Progress.Daily.Streak = n - 1
				d.Progress.Daily.LastClaimDay = n > 1 and (os.time() // 86400 - 1) or -1
				require(script.Parent.ProgressService):Send(p)
			end
		end
	end,
	AddCoins = function(amount)
		for _, p in ipairs(debugPlayers()) do require(script.Parent.Wallet).Add(p, math.clamp(tonumber(amount) or 1000, 0, 1e9)) end
	end,
	-- hit stop check (Data.HitReact): logs the nearest monster's speed and stop state every frame; arg "seconds [poke] [boss]"
	WatchHitReact = function(arg, player)
		require(script.Parent.HitReactDebug).Watch(player, arg)
	end,
	-- turret losses for the balance model (day 2026-12-17 BRIEF Part 6, Studio only): one row a wave; arg nil/"on",
	-- "off", "dump" (CSV to the Output and ServerStorage.TurretLossLog), "clear"
	TurretLossLog = function(arg, player)
		require(script.Parent.TurretLossDebug).Command(player, arg)
	end,
	-- gives or takes away a game pass for the player who pressed it (default Nonstop Rolling): the shop's TEST button
	-- only grants, this also removes it, for testing rolling with and without it
	TogglePass = function(key, player)
		key = type(key) == "string" and key or "NonstopRolling"
		local Monetization = require(game:GetService("ReplicatedStorage").Shared.Data.Monetization)
		if not Monetization.GamePasses[key] then return end
		for _, p in ipairs(player and { player } or debugPlayers()) do
			local d = DataService:GetData(p)
			if d then
				d.OwnedPasses = d.OwnedPasses or {}
				d.OwnedPasses[key] = (not d.OwnedPasses[key]) or nil
				require(script.Parent.MonetizationService).Sync(p)
				RunPlayerService:Sync(p)
				print(("[RunManager] DEBUG pass %s %s for %s"):format(key, d.OwnedPasses[key] and "ON" or "OFF", p.Name))
			end
		end
	end,
	-- one Output line per roll with the wave state, plus wave starts and ends ("[RollLog] ..."); press again for off
	RollLog = function()
		require(script.Parent.RollService):SetLog()
	end,
	-- sets the First Round Buff to n rolls (default the full buff) for every player, to test its counter; like the
	-- real one it ends when the next wave starts
	FirstRoundBuff = function(n)
		local st = RunState:GetAttribute("State")
		if st ~= "Intermission" and st ~= "Wave" then return end
		require(script.Parent.RollService):SetFirstRoundRolls(tonumber(n))
	end,
	-- the wave gamble (Services.WaveGamble): ready again now; the wave jumped to is lost, or cleared, at once
	GambleReady = function(_, player)
		for _, p in ipairs(player and { player } or debugPlayers()) do WaveGamble:ClearCooldown(p) end
		return "The gamble is ready"
	end,
	GambleLose = function()
		if not WaveGamble:Wave() or jumpLost then return false, "No jump is on: press the JUMP chip in a break first" end
		jumpLost = "Admin"
		return ("Wave %d is lost: back to wave %d"):format(WaveGamble:Wave(), WaveGamble:Back())
	end,
	GambleBeat = function()
		if not WaveGamble:Wave() then return false, "No jump is on: press the JUMP chip in a break first" end
		if RunState:GetAttribute("WaveLive") ~= true then return false, "Start the wave first" end
		jumpBeat = true
		return ("Wave %d counts as beaten"):format(WaveGamble:Wave())
	end,
	-- writes the removed Run Shop's levels into this world's checkpoint, as saves from before 2026-12-16 hold them,
	-- to check that CONTINUE still loads such a checkpoint (it ignores them)
	OldCheckpoint = function(_, player)
		local cp = ProgressionService:GetCheckpoint(player, tonumber(RunState:GetAttribute("WorldOrder")) or 1)
		if not cp then print("[OldCheckpoint] no checkpoint in this world yet") return end
		cp.RunUpgrades = { TurretDamage = 3, FireRate = 2, Vitality = 2, ExtraTurret = 1, FieldRepair = 1, RollDiscount = 1 }
		print(("[OldCheckpoint] wave %s checkpoint now holds Run Shop levels"):format(tostring(cp.Wave)))
	end,
	-- upgrade tree: "Magnet 3" = own the first 3 hexes of that branch, "All 0" = every branch back to 0 (testing)
	SetUpgrade = function(arg)
		local id, n = string.match(tostring(arg), "^(%S+)%s+(%d+)$")
		local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
		if not id or (id ~= "All" and not UpgradeTree.ById[id]) then return end
		for _, p in ipairs(debugPlayers()) do
			local d = DataService:GetData(p)
			if d and type(d.Upgrades) == "table" then
				for _, b in ipairs(UpgradeTree.List) do
					if id == "All" or b.Id == id then d.Upgrades[b.Id] = math.clamp(tonumber(n), 0, #b.Hexes) end
				end
				ProgressionService:Send(p)
			end
		end
	end,
	-- gold pickup radius (Magnet): single Coins on the ground around you, 10 to 31 studs out (CoinDropService)
	GoldRing = function(_, player)
		require(script.Parent.CoinDropService):DebugRing(player)
	end,
	-- Monsters (admin TOOLS; docs/design-review/monster-variety/): step = 1 the next monster of monsterList() in front of
	-- you, -1 the one before, 0 the same again; its id and powers go to the Output
	SpawnMonster = function(step, player)
		local list = monsterList()
		if #list == 0 or not inRun() then return end
		step = math.floor(tonumber(step) or 1)
		if monsterCursor == 0 then
			monsterCursor = step < 0 and #list or 1
		else
			monsterCursor = (monsterCursor - 1 + step) % #list + 1
		end
		local e = list[monsterCursor]
		spawnRow(player, { e })
		print(("[RunManager] Monster %d/%d: %s"):format(monsterCursor, #list, describe(e)))
	end,
	-- a monster with this power (Data.MonsterPowers name) in front of you, this world's first; a Swarm monster comes
	-- as a pack, and a monster that heals or shields comes with Admin.MonsterSpawn.Company of this act to help
	PowerMonster = function(power, player)
		if type(power) ~= "string" or not inRun() then return end
		local pick
		for _, e in ipairs(monsterList()) do
			if WaveMath.Abilities(e)[power] then
				pick = e
				break
			end
		end
		if not pick then
			print("[RunManager] No monster has the power " .. power)
			return
		end
		local list = { pick }
		local lo, hi = WaveMath.Pack(pick)
		for _ = 2, rng:NextInteger(lo, hi) do table.insert(list, pick) end
		for _ = 1, (Admin.MonsterSpawn.Company or {})[power] or 0 do
			table.insert(list, WaveMath.PickEnemy(world, math.max(1, wave), rng))
		end
		spawnRow(player, list)
		print("[RunManager] " .. power .. ": " .. describe(pick))
	end,
	-- an elite of this kind (Data.Elites id) of this wave's act in front of you
	SpawnElite = function(kind, player)
		if not (type(kind) == "string" and Elites.ById[kind]) or not inRun() then return end
		local enemy = WaveMath.PickEnemy(world, math.max(1, wave), rng)
		spawnRow(player, { enemy }, function(stats, e)
			return MonsterPowers:MakeElite(e, stats, kind)
		end)
		print(("[RunManager] Elite %s: %s"):format(kind, describe(enemy)))
	end,
	-- the next wave that isn't a boss wave gets this twist (Data.WaveTwists id; anything else clears it)
	ForceTwist = function(twistId)
		forcedTwist = type(twistId) == "string" and WaveTwists.ById[twistId] or nil
		print(forcedTwist and ("[RunManager] The next wave that isn't a boss wave gets the twist " .. forcedTwist.Id)
			or "[RunManager] No forced twist")
	end,
	-- how often each monster power went off this run: "[MonsterPowers] Charge 12, Leap 4, ..."
	PowerLog = function()
		MonsterPowers:Log()
	end,
	-- the wave clock (GameConfig.Run.WaveClock, 2026-12-19) off or on for this server, nothing saved: off stops a running
	-- clock at once (and the red glow), on starts with the next wave
	WaveClock = function()
		WaveClock:SetEnabled(not WaveClock:Enabled())
		local msg = WaveClock:Enabled() and "Wave clock on: it starts with the next wave"
			or "Wave clock off for this server (until you switch it on or the server ends)"
		print("[RunManager] " .. msg)
		return msg
	end,
	-- sets the seconds left on the running wave clock: 35 shows the red glow 5 s later, 5 the time-out
	WaveClockLeft = function(n)
		local s = math.max(0, math.floor(tonumber(n) or 35))
		if not WaveClock:SetLeft(s) then return false, "No wave clock is running: start a wave first" end
		return ("Wave clock set to %d:%02d"):format(s // 60, s % 60)
	end,
}

-- Runs a debug action for the admin panel's TOOLS (AdminService checks who asks): actions that touch players touch
-- only `player`. Returns false for an unknown action. An action can return a line for the admin panel to show, or
-- false and a line when it couldn't do it.
function RunManager:Debug(action, arg, player): (boolean, string?)
	local fn = type(action) == "string" and DEBUG[action]
	if not fn then return false end
	debugOnly = player
	local ok, a, b = pcall(fn, arg, player)
	debugOnly = nil
	if not ok then
		warn("[RunManager] admin tool " .. action .. " failed: " .. tostring(a))
		return false
	end
	if a == false then return false, type(b) == "string" and b or nil end
	return true, type(a) == "string" and a or nil
end

-- Requests -------------------------------------------------------------------

local lastRequest = {}
local function rateLimited(player)
	local t = os.clock()
	if lastRequest[player] and t - lastRequest[player] < 0.3 then return true end
	lastRequest[player] = t
	return false
end

function RunManager:Init()
	set("IsStudio", IS_STUDIO)
	set("State", "Idle")
	set("Twist", "")
	MonsterPowers:SetStats(statsFor) -- the numbers of the minions and split copies powers make

	-- Every player dead at the same time (D7): Second Wind, then a revive (banked or bought in the
	-- offer window), else GameOver. Respawns are held while this is decided.
	CombatService.AllDead.Event:Connect(function()
		local state = RunState:GetAttribute("State")
		if defeatPending or (state ~= "Wave" and state ~= "Intermission") then return end
		if RunState:GetAttribute("GambleHold") == true then return end -- a lost jump is on its way back to the spawn already
		if WaveGamble:Wave() then
			-- the wave jumped to (Services.WaveGamble): lost, and the run goes back (loseJump) instead of ending. Down
			-- with the last monster already dead, it is won, and they come back as after any death.
			if state == "Wave" and allSpawned and EnemyService:Count() == 0 then return end
			CombatService:SetHold(true) -- nobody comes back before the monsters are gone (BackToSpawn lets go)
			jumpLost = jumpLost or "Down"
			return
		end
		defeatPending = true
		CombatService:SetHold(true)
		WaveClock:Pause("Revive") -- the wave clock waits while a revive is decided (the offer); endRun resets it
		local id = runId
		local revive = AugmentService:AnyHas("CoreRevive")
		if revive and secondWindsUsed < (revive.Params.Uses or 1) then
			secondWindsUsed += 1
			defeatPending = false
			WaveClock:Resume("Revive")
			CombatService:ReviveAll()
			Announce:FireAllClients("SecondWind", { Wave = wave })
			return
		end
		if reviveUsed then endRun("GameOver") return end
		local Monetization = require(RS.Shared.Data.Monetization)
		local MonetizationService = require(script.Parent.MonetizationService)
		local function tryRevive()
			local ok, who = MonetizationService:ConsumeRevive()
			if not ok then return false end
			reviveUsed = true
			defeatPending = false
			set("ReviveOfferUntil", 0)
			WaveClock:Resume("Revive")
			CombatService:ReviveAll()
			Announce:FireAllClients("Revived", { By = who and who.DisplayName or "" })
			return true
		end
		if tryRevive() then return end -- a banked revive is used right away
		set("ReviveOfferUntil", now() + Monetization.ReviveOfferSeconds)
		Announce:FireAllClients("ReviveOffer", { Seconds = Monetization.ReviveOfferSeconds })
		while now() < RunState:GetAttribute("ReviveOfferUntil") and current(id) do
			if tryRevive() then return end
			task.wait(0.25)
		end
		set("ReviveOfferUntil", 0)
		if current(id) then endRun("GameOver") end
	end)

	Remotes.RunRequest.OnServerEvent:Connect(function(player, action, opts)
		if rateLimited(player) or type(action) ~= "string" then return end
		local state = RunState:GetAttribute("State")
		if action == "StartSolo" and state == "Idle" and IS_STUDIO then
			require(script.Parent.PartyService):StartSoloInPlace(player, opts)
		elseif action == "Restart" and (state == "GameOver" or state == "Cleared") then
			local leader = runLeader and Players:GetPlayerByUserId(runLeader)
			if leader and leader ~= player then return end
			opts = type(opts) == "table" and opts or {}
			self:StartRun({ World = opts.World, Continue = opts.Continue == true })
		elseif action == "NextWave" and state == "Intermission" and RunState:GetAttribute("AugmentPick") ~= true
			and RunState:GetAttribute("GambleHold") ~= true then
			local hold = tonumber(RunState:GetAttribute("BuffHold")) or 0
			if hold > 0 then
				-- the run's first wave waits for the First Round Buff (2026-12-18)
				local mine = tonumber(player:GetAttribute("FirstRoundRolls")) or 0
				Remotes.Notify:FireClient(player, mine > 0
					and ("Your %d free roll%s come first"):format(mine, mine == 1 and "" or "s")
					or "The first wave waits for your team's free rolls", "info") -- a CONTINUE or admin start isn't wave 1
				return
			end
			waveReady[player] = true
			player:SetAttribute("WaveReady", true)
		elseif action == "ReturnToLobby" then
			require(script.Parent.PartyService):ReturnToLobby({ player })
		end
	end)

	Remotes.DebugRequest.OnServerEvent:Connect(function(player, action, arg)
		if not IS_STUDIO or rateLimited(player) or type(action) ~= "string" then return end
		local fn = DEBUG[action]
		if fn then fn(arg, player) end
	end)

	Players.PlayerAdded:Connect(function()
		set("Players", #Players:GetPlayers())
		if not IS_STUDIO and GameConfig.Run.AutoStartOutsideStudio and RunState:GetAttribute("State") == "Idle" then
			task.delay(3, function() self:StartRun() end)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastRequest[p] = nil
		waveReady[p] = nil
		task.defer(function() set("Players", #Players:GetPlayers()) end)
	end)
end

return RunManager
