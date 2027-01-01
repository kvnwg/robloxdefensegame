--!nocheck
-- run_world.luau: a whole run on the test bench, for gamble_tests.luau and sides_tests.luau. On top of the turret bench
-- (tools/turrets/harness.luau: the game's own EnemyService on flat ground) it runs the game's own RunManager,
-- WaveGamble, WaveClock, CombatService, ProgressionService, LuckService, Wallet and Stats; what isn't about the run's
-- flow (maps, weather, rolls, the bag, placing) is a stand-in below. One player whose character can die and come back.
local H = require("../turrets/harness")
local rbx = H.rbx
local V3, CFrame = rbx.Vector3.new, rbx.CFrame
local R = { rbx = rbx, DT = 1 / 20 }

-- o = { Seed, Wave (the last wave cleared: the run opens in the break after it), Continue = true, Save = a profile (kept
--   between two worlds: { Checkpoints, GambleReadyAt, ... }), Spawns = { [name] = Vector3 } (else one, 240 studs north),
--   Count = monsters a wave is cut down to (default 4), Before = function(W) changes the data before the run starts,
--   NoStart = true, Powers = true: monster powers and elites as in the game (else none) }. The game without castles, whatever
--   GameConfig.Castle.On says: a run with one is tools/castle/whole_run.luau
function R.Run(o)
	o = o or {}
	local W = H.World({ Wave = 0, Seed = o.Seed, Player = V3(0, 3, 40), Castle = false })
	local game, player, state = W.Player.Parent, W.Player, W.RunState
	local RS = state.Parent
	local remotes = RS:WaitForChild("Remotes")
	local GC = W.req("ReplicatedStorage/Shared/Data/GameConfig")
	W.GC, W.RS, W.Remotes = GC, RS, remotes
	state:SetAttribute("State", "Idle")
	state:SetAttribute("WaveLive", false)
	state:SetAttribute("Mode", "Run")

	-- services the turret bench has no use for
	local old = rawget(game, "GetService")
	local extra = { Debris = { AddItem = function(_, i, s) rbx.task.delay(s or 0, function() i:Destroy() end) end } }
	rawset(game, "GetService", function(g, n) return extra[n] or old(g, n) end)
	local Players = game:GetService("Players")
	rawset(Players, "PlayerAdded", rbx.Signal())
	rawset(Players, "GetPlayerByUserId", function(_, id) return id == 1 and player or nil end)
	rawset(player, "CharacterAdded", rbx.Signal())
	rawset(player, "DisplayName", "Tester")
	for _, n in ipairs({ "Announce", "RunRequest", "DebugRequest", "ProfileUpdate", "ProfileRequest", "WorldCleared", "SettingsRequest" }) do
		if not remotes:FindFirstChild(n) then rbx.Make("RemoteEvent", n, remotes) end
	end
	for _, n in ipairs({ "ShopRequest" }) do rbx.Make("RemoteFunction", n, remotes) end

	-- the map: where a run's monsters come from, and where players stand
	local map = W.Gate.Parent.Parent
	local at = rbx.Make("Part", "PlayerSpawn", map)
	rawset(at, "CFrame", CFrame.new(V3(0, 0, 12)))
	rawset(at, "Position", V3(0, 0, 12))
	W.Gates = W.Gate.Parent -- (Map.EnemySpawns)
	if o.Spawns then
		local folder = W.Gates
		W.Gate.Parent = nil
		for name, pos in pairs(o.Spawns) do
			local p = rbx.Make("Part", name, folder)
			rawset(p, "Position", pos)
			rawset(p, "CFrame", CFrame.new(pos))
		end
	end

	-- the character
	W.Lives = 0
	local function body(pos)
		local ch = rbx.Make("Model", "Tester", map.Parent) -- (in the workspace: monsters only hunt a player who is there)
		local hum = rbx.Make("Humanoid", "Humanoid", ch)
		rawset(hum, "Health", 100)
		rawset(hum, "MaxHealth", 100)
		rawset(hum, "Died", rbx.Signal())
		rawset(hum, "TakeDamage", function(h, n) if not ch:FindFirstChild("ForceField") then W.Hurt(n) end end)
		local root = rbx.Make("Part", "HumanoidRootPart", ch)
		rawset(root, "Position", pos)
		rawset(root, "CFrame", CFrame.new(pos))
		rawset(ch, "FindFirstChildOfClass", function(_, class)
			for _, c in ipairs(ch:GetChildren()) do if c.ClassName == class then return c end end
			return nil
		end)
		rawset(ch, "PivotTo", function(_, cf) rawset(root, "CFrame", cf) rawset(root, "Position", cf.Position) end)
		W.Hum, W.Body, W.Root = hum, ch, root
		return ch
	end
	function W.Hurt(n)
		local hum = W.Hum
		if hum.Health <= 0 then return end
		hum.Health = math.max(0, hum.Health - n)
		if hum.Health == 0 then hum.Died:Fire() end
	end
	function W.Die() W.Hurt(1e12) end
	local first = rawget(player, "Character")
	first.Parent = nil
	rawset(player, "Character", body(V3(0, 3, 40)))
	rawset(player, "LoadCharacter", function()
		local old2 = rawget(player, "Character")
		if old2 then old2.Parent = nil end
		W.Lives += 1
		local ch = body(at.Position + V3(0, 4, 0))
		rawset(player, "Character", ch)
		player.CharacterAdded:Fire(ch)
	end)
	function W.Alive() return W.Hum.Health > 0 end

	-- the save
	local save = o.Save or {}
	W.Save = save
	for k, v in pairs({ Coins = 0, TotalCoinsEarned = 0, Checkpoints = {}, Stats = {}, Rebirths = 0, HighestUnlockedWorld = 8,
		HighestClearedWorld = 0, HighestSoloClearedWorld = 0, Upgrades = {}, RebirthStats = {}, OwnedDice = {}, EquippedDie = "Iron",
		Index = { Items = {}, Mutations = {}, Traits = {}, ClaimedRewards = {} }, Settings = {}, GambleReadyAt = 0 }) do
		if save[k] == nil then save[k] = v end
	end
	save.Stats.RunsPlayed = save.Stats.RunsPlayed or 0
	W.Saved = 0
	W.Stub("DataService", { GetData = function() return save end, SaveNow = function() W.Saved += 1 return true end,
		ProfileLoaded = rbx.Make("BindableEvent", "ProfileLoaded") })
	player:SetAttribute("DataLoaded", true)

	-- stand-ins; W.Log lists what the run asked of them
	W.Log = {}
	local function log(name, value) table.insert(W.Log, { name, value }) end
	function W.Logged(name)
		local out = {}
		for _, e in ipairs(W.Log) do if e[1] == name then table.insert(out, e[2]) end end
		return out
	end
	local function quiet(names)
		local t = {}
		for _, n in ipairs(names) do t[n] = function() end end
		return t
	end
	W.Stub("DayNightService", { HealthMult = function() return 1 end, SpeedMult = function() return 1 end, Start = function() end, Stop = function() end, Toggle = function() end })
	W.Stub("MapService", quiet({ "Load" }))
	local RoS = quiet({ "OpenFirstRoundBuff", "CloseFirstRoundBuff" })
	RoS.BuffHold = function() return W.Buff or 0 end
	W.Stub("RollService", RoS)
	local RSS = quiet({ "Reset", "Print", "AddCoins" })
	W.Stub("RunStatsService", RSS)
	local bag = { Inventory = {} }
	W.Bag = bag
	W.Stub("RunPlayerService", { Get = function() return bag end, ResetAll = function() table.clear(bag.Inventory) end, Sync = function() end,
		AddItem = function(_, _, e) table.insert(bag.Inventory, e) return e end, WaveCleared = function(_, n) log("WaveCleared", n) end })
	if not o.Powers then W.Stub("MonsterPowers", { PickElite = function() return nil end, MakeElite = function(_, e) return e end, Reset = function() end, SetStats = function() end,
		Log = function() end, Count = function() return 0 end, Bigger = function(e) return e end }) end
	W.Stub("ManningService", { Dismount = function(_, _, why) log("Dismount", why) end })
	W.Revives = 0
	W.Stub("MonetizationService", { ConsumeRevive = function()
		if W.Revives <= 0 then return false end
		W.Revives -= 1
		return true, player
	end })
	W.Stub("RunBuffService", { LuckMult = function() return 1 end, SpeedMult = function() return 1 end, Mult = function() return 1 end })
	local Weather = W.req("ServerScriptService/Services/WeatherService")
	Weather.Start, Weather.Stop = function() end, function() end
	local Aug = W.req("ServerScriptService/Services/AugmentService")
	Aug.Sum, Aug.Reset, Aug.Serialize, Aug.Restore = function() return 0 end, function() W.SecondWind = false end, function() return {} end, function() end
	Aug.AnyHas = function() return W.SecondWind and { Params = { Uses = 1 } } or nil end
	Aug.OfferAll = function() log("Augment", state:GetAttribute("Wave")) end
	local P = W.Place
	W.Structures = {} -- what stands: names (a checkpoint keeps a copy)
	P.Serialize = function() return table.clone(W.Structures) end
	P.Restore = function(_, _, list) W.Structures = table.clone(list) end
	P.ClearAll = function() W.Structures = {} end
	P.SyncLimits, P.FloatingTurrets = function() end, function() return {} end

	W.Stub("LuckService", nil) -- the real one: the run's slots (WaveSlots)
	local Combat = W.req("ServerScriptService/Services/CombatService")
	W.Combat = Combat
	W.Run = W.req("ServerScriptService/Services/RunManager")
	W.Gamble = W.req("ServerScriptService/Services/WaveGamble")
	W.Clock_ = W.req("ServerScriptService/Services/WaveClock")
	W.Luck = W.req("ServerScriptService/Services/LuckService")
	W.Progress = W.req("ServerScriptService/Services/ProgressionService")
	W.Rules = W.req("ReplicatedStorage/Shared/Util/WaveGambleRules")
	W.WaveMath = W.req("ReplicatedStorage/Shared/Util/WaveMath")
	if o.Count ~= false then -- (a wave of 4: these tests are about the flow, not the fight)
		local n = o.Count or 4
		W.WaveMath.WaveCount = function() return n end
	end
	if o.Before then o.Before(W) end
	Combat:Init()
	W.Gamble:Init()
	W.Run:Init()

	---------------------------------------------------------------- what a test does and reads
	W.Shown = {} -- everything the server sent on Announce: { kind, args }
	rbx.OnSend = function(name, ...) if name == "Announce" then table.insert(W.Shown, { ... }) end end
	function W.Announced(kind)
		local n = 0
		for _, a in ipairs(W.Shown) do if a[1] == kind then n += 1 end end
		return n
	end
	function W.A(name) return state:GetAttribute(name) end
	function W.Wait(seconds)
		for _ = 1, math.ceil((seconds or 0) / R.DT) do W.Step(R.DT) end
	end
	function W.Until(what, limit)
		for _ = 1, math.ceil((limit or 30) / R.DT) do
			if what() then return true end
			W.Step(R.DT)
		end
		return what() and true or false
	end
	function W.Jump()
		local res
		rbx.task.spawn(function() res = remotes.WaveGamble.OnServerInvoke(player, "Jump") end)
		W.Until(function() return res ~= nil end, 2)
		return res
	end
	function W.StartWave()
		W.Wait(0.6) -- (the server takes at most a few requests a second)
		remotes.RunRequest.OnServerEvent:Fire(player, "NextWave")
		return W.Until(function() return W.A("WaveLive") == true end, 3)
	end
	function W.Break(limit)
		return W.Until(function() return W.A("State") == "Intermission" and W.A("GambleHold") ~= true and W.A("WaveLive") ~= true and W.A("AugmentPick") ~= true and W.A("WaveWaiting") == true end, limit or 10)
	end
	-- fights the wave that is on: everything that comes is killed at once
	function W.Beat(limit)
		return W.Until(function()
			W.Enemy:KillAll()
			return W.A("WaveLive") ~= true
		end, limit or 60)
	end
	function W.Debug(action, arg) return W.Run:Debug(action, arg, player) end
	function W.Cp() return save.Checkpoints["1"] end

	if not o.NoStart then
		rbx.task.spawn(function() W.Run:StartRun({ World = o.World, Continue = o.Continue, StartWave = not o.Continue and (o.Wave or 0) + 1 or nil, Admin = true }) end)
		assert(W.Break(20), "the run's first break never opened: " .. table.concat(W.Problems(), " | "))
	end
	return W
end

return R
