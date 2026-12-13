-- RunManager: the run state machine. Idle -> Intermission <-> Wave -> GameOver / Cleared.
-- Spawns each wave (boss every 10 waves), tracks the Core, handles run requests and
-- the Studio-only debug commands. All state is mirrored on ReplicatedStorage.RunState.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Enemies = require(Data:WaitForChild("Enemies"))
local WaveMath = require(RS.Shared.Util:WaitForChild("WaveMath"))

local CoreService = require(script.Parent.CoreService)
local EnemyService = require(script.Parent.EnemyService)
local DayNightService = require(script.Parent.DayNightService)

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
		Speed = enemy.Speed * DayNightService:SpeedMult(),
	})
end

-- Returns false if the run ended or a skip was requested.
local function runWave(id)
	set("State", "Wave")
	set("NextWaveAt", 0)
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
	for _ = 1, WaveMath.EnemyCount(world, wave) do
		if not current(id) or skipTo then return false end
		spawnEnemy(WaveMath.PickEnemy(world, wave, rng), spawns)
		task.wait(world.Waves.SpawnInterval)
	end
	-- Wait for the wave to be cleared (or time out, except on the final wave).
	local isFinal = wave >= GameConfig.Run.WavesToClear
	while EnemyService:Count() > 0 do
		if not current(id) or skipTo then return false end
		if not isFinal and os.clock() - started > (world.Waves.MaxWaveSeconds or 90) then break end
		task.wait(0.25)
	end
	return current(id)
end

local function intermission(id, seconds)
	set("State", "Intermission")
	set("NextWaveAt", now() + seconds)
	while now() < RunState:GetAttribute("NextWaveAt") do
		if not current(id) or skipTo then return end
		task.wait(0.2)
	end
end

local function endRun(state)
	runId += 1
	DayNightService:Stop()
	set("State", state)
	set("NextWaveAt", 0)
	Announce:FireAllClients(state, { Wave = wave })
	task.delay(2, function()
		if RunState:GetAttribute("State") == state then EnemyService:ClearAll() end
	end)
end

local function runLoop(id)
	intermission(id, GameConfig.Run.FirstWaveDelay)
	while current(id) do
		if skipTo then
			EnemyService:ClearAll()
			wave = skipTo - 1
			skipTo = nil
		end
		wave += 1
		set("Wave", wave)
		local cleared = runWave(id)
		if not current(id) then return end
		if cleared and wave >= GameConfig.Run.WavesToClear and EnemyService:Count() == 0 then
			endRun("Cleared")
			return
		end
		if not skipTo then
			intermission(id, world.Waves.BreakSeconds)
		end
	end
end

function RunManager:StartRun()
	local state = RunState:GetAttribute("State")
	if state ~= "Idle" and state ~= "GameOver" and state ~= "Cleared" then return end
	runId += 1
	local id = runId
	wave = 0
	skipTo = nil
	playerCount = math.max(1, #Players:GetPlayers())
	EnemyService:ClearAll()
	EnemyService:PrecomputePaths()
	CoreService:Reset(world.CoreHealth)
	DayNightService:Start(world)
	set("WorldName", world.Name)
	set("WorldOrder", world.Order)
	set("Wave", 0)
	set("Players", playerCount)
	print(("[RunManager] Run started: %s, %d player(s)"):format(world.Name, playerCount))
	task.spawn(runLoop, id)
end

-- Debug helpers ------------------------------------------------------------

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
	DamageCore = function(fraction)
		CoreService:Damage((RunState:GetAttribute("CoreMaxHealth") or 0) * math.clamp(tonumber(fraction) or 0.25, 0, 1))
	end,
	ToggleNight = function() DayNightService:Toggle() end,
}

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

	CoreService.Destroyed.Event:Connect(function()
		endRun("GameOver")
	end)

	Remotes.RunRequest.OnServerEvent:Connect(function(player, action)
		if rateLimited(player) or type(action) ~= "string" then return end
		local state = RunState:GetAttribute("State")
		if action == "StartSolo" and state == "Idle" and IS_STUDIO then
			self:StartRun()
		elseif action == "Restart" and (state == "GameOver" or state == "Cleared") then
			self:StartRun()
		end
	end)

	Remotes.DebugRequest.OnServerEvent:Connect(function(player, action, arg)
		if not IS_STUDIO or rateLimited(player) or type(action) ~= "string" then return end
		local fn = DEBUG[action]
		if fn then fn(arg) end
	end)

	Players.PlayerAdded:Connect(function()
		set("Players", #Players:GetPlayers())
		if not IS_STUDIO and GameConfig.Run.AutoStartOutsideStudio and RunState:GetAttribute("State") == "Idle" then
			task.delay(3, function() self:StartRun() end)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastRequest[p] = nil
		task.defer(function() set("Players", #Players:GetPlayers()) end)
	end)
end

return RunManager
