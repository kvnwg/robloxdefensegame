-- RunManager: the run state machine. Idle -> Intermission <-> Wave -> GameOver / Cleared.
-- Spawns each wave (boss every 10 waves), ends the run when every player is dead at once (D7: no
-- Core; Second Wind / banked or bought revives bring the players back), handles run requests and
-- the Studio-only debug commands. All state is mirrored on ReplicatedStorage.RunState.
-- RunState WaveLive (user request 2026-12-16, rolling only during waves): true from the moment a wave starts until its
-- last monster dies; RollService rolls only then, plus the First Round Buff before the first wave (opened in StartRun,
-- closed when the first wave starts) and for Nonstop Rolling pass owners (Shared.Util.RollGate).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Enemies = require(Data:WaitForChild("Enemies"))
local WaveMath = require(RS.Shared.Util:WaitForChild("WaveMath"))

local CombatService = require(script.Parent.CombatService)
local EnemyService = require(script.Parent.EnemyService)
local DayNightService = require(script.Parent.DayNightService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local PlacementService = require(script.Parent.PlacementService)
local ProgressionService = require(script.Parent.ProgressionService)
local AugmentService = require(script.Parent.AugmentService)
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

local function set(key, value) RunState:SetAttribute(key, value) end
local function now() return workspace:GetServerTimeNow() end
local function current(id) return id == runId end

local function spawnEnemy(enemy, spawns)
	local spawnPart = spawns[rng:NextInteger(1, #spawns)]
	EnemyService:Spawn(enemy, spawnPart, {
		Health = WaveMath.Health(world, enemy, wave, playerCount, DayNightService:HealthMult()),
		Damage = WaveMath.Damage(world, enemy, wave),
		HitMult = WaveMath.PlayerHitMult(enemy, wave), -- share of Damage a player takes (the last boss: 2 hits)
		StructureDamage = WaveMath.StructureDamage(world, enemy, wave),
		Speed = enemy.Speed * (world.Waves.EnemySpeedMult or 1) * DayNightService:SpeedMult(),
	})
end

-- Returns false if the run ended or a skip was requested.
local function runWave(id)
	set("State", "Wave")
	set("NextWaveAt", 0)
	set("WaveLive", true)
	require(script.Parent.RollService):CloseFirstRoundBuff() -- the first wave ends the First Round Buff
	local isBoss = WaveMath.IsBossWave(world, wave)
	local bossId = isBoss and WaveMath.BossFor(world, wave) or nil
	local boss = bossId and Enemies.ById[bossId]
	Announce:FireAllClients("WaveStart", { Wave = wave, IsBoss = isBoss, BossName = boss and boss.Name or "" })

	local spawns = EnemyService:GetSpawns()
	if boss then
		spawnEnemy(boss, spawns)
		Announce:FireAllClients("BossSpawn", { BossName = boss.Name })
	end
	local started = os.clock()
	local isFinal = wave >= GameConfig.Run.WavesToClear
	-- hordes (GameConfig.Horde): CountMult times the mobs in the same time, in small groups, at most MaxAlive at once
	local H = GameConfig.Horde or {}
	local mult = H.CountMult or 1
	local group = math.max(1, math.min(H.GroupSize or 1, mult))
	local total = WaveMath.EnemyCount(world, wave)
	local spawned = 0
	while spawned < total do
		if not current(id) or skipTo then return false end
		if not isFinal and os.clock() - started > (world.Waves.MaxWaveSeconds or 90) then break end
		if EnemyService:Count() < (H.MaxAlive or math.huge) then
			for _ = 1, math.min(group, total - spawned) do
				spawnEnemy(WaveMath.PickEnemy(world, wave, rng), spawns)
				spawned += 1
			end
		end
		local rush = H.Rush and EnemyService:CountWithin(H.Rush.Radius or math.huge) < (H.Rush.Below or 0) and (H.Rush.IntervalMult or 1) or 1
		task.wait(world.Waves.SpawnInterval * group / mult * rush)
	end
	-- The wave ends only when every enemy is dead (user request 2026-12-14). Enemies whose count stops
	-- dropping for Run.StuckSeconds are stuck somewhere: the non-boss ones are removed (no rewards).
	local lastCount, lastChange = EnemyService:Count(), os.clock()
	while EnemyService:Count() > 0 do
		if not current(id) or skipTo then return false end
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
	table.clear(waveReady)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("WaveReady", nil) end
	local autoSince = nil
	local holdUntil = holdBuff and now() + (GameConfig.AutoRoll.FirstRoundHoldMax or 120) or 0
	local RollService = require(script.Parent.RollService)
	while current(id) and not skipTo do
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

local function endRun(state)
	runId += 1
	defeatPending = false
	CombatService:SetHold(false)
	DayNightService:Stop()
	require(script.Parent.WeatherService):Stop()
	set("State", state)
	set("NextWaveAt", 0)
	set("WaveLive", false)
	require(script.Parent.RollService):CloseFirstRoundBuff()
	Announce:FireAllClients(state, { Wave = wave })
	ProgressionService:RunEnded(state, wave, playerCount >= 2) -- co-op clears don't count for rebirth steps
	task.delay(2, function()
		if RunState:GetAttribute("State") == state then EnemyService:ClearAll() end
	end)
end

local function runLoop(id)
	intermission(id, GameConfig.Run.FirstWaveDelay, true) -- the run's first break waits for the First Round Buff
	while current(id) do
		if skipTo then
			EnemyService:ClearAll()
			wave = skipTo - 1
			skipTo = nil
		end
		wave += 1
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
		if current(id) then set("WaveLive", false) end -- the last monster is dead (or a debug skip): rolling waits
		if not current(id) then return end
		ProgressionService:WavePassed(wave, playerCount >= 2)
		-- after every boss wave the run pauses while everyone picks an augment
		if WaveMath.IsBossWave(world, wave) and wave < GameConfig.Run.WavesToClear and not skipTo then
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
	secondWindsUsed = 0
	reviveUsed = false
	defeatPending = false
	set("ReviveOfferUntil", 0)
	set("AugmentPick", false)
	set("WaveLive", false)
	RunPlayerService:ResetAll()
	require(script.Parent.RollService):OpenFirstRoundBuff() -- every run (a continued one too) starts with it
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
	set("WaveLive", false)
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

local DEBUG = {
	KillAll = function() EnemyService:KillAll() end,
	SkipWaves = function(n) skipWaves(math.clamp(tonumber(n) or 1, 1, 50)) end,
	SkipToBoss = function()
		local every = world.Waves.BossEvery
		skipWaves((math.floor(wave / every) + 1) * every - wave)
	end,
	-- hurts every living player by a fraction of max health (1 = kill)
	HurtPlayers = function(fraction)
		CombatService:HurtAll(math.clamp(tonumber(fraction) or 0.25, 0, 1), debugOnly)
	end,
	ToggleNight = function() DayNightService:Toggle() end,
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
		local kit = { "MoonstoneHall", "GraniteKeep", "EternityCitadel", "EternityCitadel", "MagmaRampart", "WoodenFence",
			"SunstonePalace", "TimberShack", "PebbleShooter" }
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
	-- SpawnEnemy "id [count] [spawnName]" -> count (default 1, max 30) of that enemy at one gate (or a random one)
	SpawnEnemy = function(arg)
		if type(arg) ~= "string" then return end
		local enemyId, n, spawnName = table.unpack(string.split(arg, " "))
		local Enemies = require(game:GetService("ReplicatedStorage").Shared.Data.Enemies)
		local e
		for _, x in ipairs(Enemies.List) do
			if x.Id == enemyId then e = x break end
		end
		if not e or not world then return end
		local spawns = workspace.Map.EnemySpawns:GetChildren()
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
}

-- Runs a debug action for the admin panel's TOOLS (AdminService checks who asks): actions that touch players touch
-- only `player`. Returns false for an unknown action.
function RunManager:Debug(action, arg, player)
	local fn = type(action) == "string" and DEBUG[action]
	if not fn then return false end
	debugOnly = player
	local ok, err = pcall(fn, arg, player)
	debugOnly = nil
	if not ok then warn("[RunManager] admin tool " .. action .. " failed: " .. tostring(err)) end
	return ok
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

	-- Every player dead at the same time (D7): Second Wind, then a revive (banked or bought in the
	-- offer window), else GameOver. Respawns are held while this is decided.
	CombatService.AllDead.Event:Connect(function()
		local state = RunState:GetAttribute("State")
		if defeatPending or (state ~= "Wave" and state ~= "Intermission") then return end
		defeatPending = true
		CombatService:SetHold(true)
		local id = runId
		local revive = AugmentService:AnyHas("CoreRevive")
		if revive and secondWindsUsed < (revive.Params.Uses or 1) then
			secondWindsUsed += 1
			defeatPending = false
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
		elseif action == "NextWave" and state == "Intermission" and RunState:GetAttribute("AugmentPick") ~= true then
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
