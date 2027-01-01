--!nocheck
-- whole_run.luau: the whole server of a run, for first_run_tests.luau: every service Main.server.lua starts that a run goes through is
-- the game's own (rolling, the bag, placing, the castle, its rooms, turrets, combos, monsters and their way through a castle, checkpoints,
-- the lobby in Studio), on the turret bench's pretend Roblox (tools/turrets/rbx.luau) with both switches on. From the repo root.
--   local W = require("./whole_run").Open({ Players = 1, Seed = 1, Save = { profile, ... }, Castle = true, Combos = true })
--   (one at a time: the next Open takes the pretend Roblox over, the run before it is dead)
--   W.P[i]                      the players (W.P[1] starts the run)            W.Saves[i]   their profiles (Services.ProfileTemplate)
--   W.Solo({ Continue })        PLAY SOLO, as the lobby does it in Studio      W.StartWave(i)   START WAVE     W.Wait(s), W.Until(fn, limit)
--   W.Kill(), W.Beat()          every monster falls; until the wave is over    W.Leave(i)   that player leaves the game
--   W.Bag(i), W.Roll(i, id)     the bag; that very item as if it was rolled    W.Free()    the rest of the first round's free rolls
--   W.Ask(i, action, data)      Remotes.CastleRequest     W.Put(i, uid, spec)  Remotes.PlaceRequest     W.Call(i, remote, ...)  any other
--   W.Walk(i, x, z)             that player stands there                       W.Told(kind)   what the server told (Notify, Announce)
--   W.Problems()                errors and warnings
-- Pretend: the map (flat, four gates), paths (straight), weather, day and night, teleports, purchases, the look of monsters. Nothing is drawn.
local H = require("../turrets/harness")
local rbx = H.rbx
local V3, CF = rbx.Vector3.new, rbx.CFrame
local S = { rbx = rbx, DT = 1 / 20 }

-- what Main.server.lua starts, less what has nothing to do with a run's rules (or needs Roblox itself)
local ORDER = { "AugmentService", "EnemyService", "RunPlayerService", "CoinDropService", "RunBuffService", "PlacementService", "CastleService", "CastleHunt",
	"TurretService", "TurretActs", "CastleRooms", "StructureEffectService", "BarracksService", "CombatService", "ManningService", "MonsterPowers",
	"ProgressionService", "RunStatsService", "RunManager", "WaveGamble", "RollService", "PartyService" }

local function copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = copy(v) end
	return out
end
S.Copy = copy

---------------------------------------------------------------- what placing and building need of Instances, over what the turret bench has
local I = rbx.Methods
local PARTS = { Part = true, WedgePart = true, TrussPart = true, CornerWedgePart = true, MeshPart = true, UnionOperation = true }
local function isPart(t) return PARTS[t.ClassName] == true end
function I.IsA(t, c)
	local k = t.ClassName
	return k == c or c == "Instance" or c == "BasePart" and isPart(t) or c == "PVInstance" and (isPart(t) or k == "Model")
		or c == "JointInstance" and (k == "Weld" or k == "Motor6D") or c == "Light" and string.match(k, "Light$") ~= nil
end
function I.FindFirstChildOfClass(t, c) for _, d in ipairs(t:GetChildren()) do if d.ClassName == c then return d end end return nil end
function I.FindFirstChildWhichIsA(t, c, deep) for _, d in ipairs(deep and t:GetDescendants() or t:GetChildren()) do if d:IsA(c) then return d end end return nil end
function I.FindFirstAncestorOfClass(t, c)
	local p = t.Parent
	while p and p.ClassName ~= c do p = p.Parent end
	return p
end
function I.FindFirstAncestor(t, n)
	local p = t.Parent
	while p and p.Name ~= n do p = p.Parent end
	return p
end
function I.ClearAllChildren(t) for _, d in ipairs(t:GetChildren()) do d:Destroy() end end
local function at(p) return rawget(p, "CFrame") or CF.identity end
function I.GetPivot(t) return at(t.ClassName == "Model" and t.PrimaryPart or t) end
function I.PivotTo(t, to)
	if t.ClassName ~= "Model" then rawset(t, "CFrame", to) rawset(t, "Position", to.Position) return end
	local move = to * I.GetPivot(t):Inverse()
	for _, d in ipairs(t:GetDescendants()) do
		if isPart(d) then
			rawset(d, "CFrame", move * at(d))
			rawset(d, "Position", d.CFrame.Position)
		end
	end
	rawset(t, "CFrame", to)
end
function I.ScaleTo(t, k)
	local by = k / (rawget(t, "ScaledTo") or 1)
	rawset(t, "ScaledTo", k)
	local base = I.GetPivot(t)
	for _, d in ipairs(t:GetDescendants()) do
		if isPart(d) then
			local rel = base:ToObjectSpace(at(d))
			rawset(d, "CFrame", base * CF.new(rel.Position * by) * (rel - rel.Position))
			if d.Size then d.Size *= by end
		end
	end
end
function I.GetScale(t) return rawget(t, "ScaledTo") or 1 end
function I.GetBoundingBox(t)
	local low, high = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	local base = I.GetPivot(t)
	for _, d in ipairs(t:GetDescendants()) do
		if isPart(d) and d.Size then
			local rel = base:ToObjectSpace(at(d))
			for i = 0, 7 do
				local c = rel * V3((i % 2 - 0.5) * d.Size.X, (i // 2 % 2 - 0.5) * d.Size.Y, (i // 4 - 0.5) * d.Size.Z)
				low = V3(math.min(low.X, c.X), math.min(low.Y, c.Y), math.min(low.Z, c.Z))
				high = V3(math.max(high.X, c.X), math.max(high.Y, c.Y), math.max(high.Z, c.Z))
			end
		end
	end
	return base * CF.new((low + high) / 2), high - low
end
function I.Clone(t)
	local function twin(a)
		local b = rbx.Make(a.ClassName, a.Name)
		for k, v in pairs(a) do
			if type(k) == "string" and k:sub(1, 1) ~= "_" and k ~= "Destroyed" and k ~= "PrimaryPart" and rbx.typeof(v) ~= "Instance" then rawset(b, k, v) end
		end
		for k, v in pairs(a:GetAttributes()) do b:SetAttribute(k, v) end
		for _, c in ipairs(a:GetChildren()) do
			local d = twin(c)
			d.Parent = b
			if rawget(a, "PrimaryPart") == c then rawset(b, "PrimaryPart", d) end
		end
		return b
	end
	return twin(t)
end
-- a part's Position is where its CFrame is, and a new one has Roblox's own values
local NEW = { Transparency = 0, Reflectance = 0, LocalTransparencyModifier = 0, AssemblyLinearVelocity = V3(0, 0, 0), Color = rbx.Color3.fromRGB(163, 162, 165) }
local meta = getmetatable(rbx.Make("Part") :: any)
local index = meta.__index
meta.__index = function(t, k)
	if k == "Position" and isPart(t) then return at(t).Position end
	local v = index(t, k)
	if v == nil and NEW[k] and isPart(t) then return NEW[k] end
	if k == "Health" and v == nil then return rawget(t, "HP") end
	return v
end
-- a player's Health: at 0 they have Died
local newindex = meta.__newindex
meta.__newindex = function(t, k, v)
	if k ~= "Health" or t.ClassName ~= "Humanoid" then return newindex(t, k, v) end
	local was = rawget(t, "HP") or 0
	rawset(t, "HP", v)
	if was > 0 and v <= 0 and rawget(t, "Died") then t.Died:Fire() end
end
-- who listens runs in a thread of its own (it may wait)
getmetatable(rbx.Signal() :: any).Fire = function(self, ...)
	for _, c in ipairs(table.clone(self.List)) do rbx.task.spawn(c.Fn, ...) end
end

local function turned(a, as, b, bs) -- do two boxes (turned about Y) meet?
	if math.abs(a.Position.Y - b.Position.Y) >= (as.Y + bs.Y) / 2 then return false end
	local d = b.Position - a.Position
	for _, way in ipairs({ a.RightVector, a.LookVector, b.RightVector, b.LookVector }) do
		local ra = as.X / 2 * math.abs(a.RightVector:Dot(way)) + as.Z / 2 * math.abs(a.LookVector:Dot(way))
		local rb = bs.X / 2 * math.abs(b.RightVector:Dot(way)) + bs.Z / 2 * math.abs(b.LookVector:Dot(way))
		if math.abs(d.X * way.X + d.Z * way.Z) >= ra + rb then return false end
	end
	return true
end

---------------------------------------------------------------- the server
function S.Open(o)
	o = o or {}
	local W = H.World({ Wave = 0, Seed = o.Seed, Castle = o.Castle ~= false })
	local game, state = W.Player.Parent, W.RunState
	local RS = state.Parent
	W.RS, W.State, W.Game = RS, state, game
	for k in pairs(state:GetAttributes()) do state:SetAttribute(k, nil) end
	state:SetAttribute("Mode", "Lobby")
	local GC = W.req("ReplicatedStorage/Shared/Data/GameConfig")
	W.GC = GC
	GC.Castle.On, GC.Combos = o.Castle ~= false, o.Combos ~= false

	rawset(game, "PrivateServerId", "")
	rawset(game, "PrivateServerOwnerId", 0)
	rawset(game, "JobId", "test")
	rawset(game, "PlaceId", 1)

	-- services
	local old = rawget(game, "GetService")
	local quietly = setmetatable({}, { __index = function() return function() end end })
	local extra = { Debris = { AddItem = function(_, i, s) rbx.task.delay(s or 0, function() i:Destroy() end) end }, TeleportService = quietly, MessagingService = quietly, TweenService = quietly,
		MarketplaceService = quietly, CollectionService = { AddTag = function() end, RemoveTag = function() end, HasTag = function() return false end, GetTagged = function() return {} end } }
	local guid = 0
	extra.HttpService = { GenerateGUID = function() guid += 1 return ("%08x-id"):format(guid) end }
	rawset(game, "GetService", function(g, n) return extra[n] or old(g, n) end)
	game:GetService("RunService").IsStudio = function() return o.Studio ~= false end
	local ws = W.Gate.Parent.Parent.Parent
	W.Workspace = ws
	for _, n in ipairs({ "ChildAdded", "ChildRemoved" }) do rawset(ws, n, rbx.Signal()) end
	rawset(ws, "GetPartBoundsInBox", function(_, cf, size, params)
		local out, roots = {}, params and params.FilterDescendantsInstances or ws:GetChildren()
		for _, root in ipairs(roots) do
			for _, m in ipairs(root.ClassName == "Folder" and root:GetChildren() or { root }) do
				for _, p in ipairs(m:GetDescendants()) do
					if isPart(p) and p.Size and p.CanQuery ~= false and turned(cf, size, at(p), p.Size) then table.insert(out, p) end
				end
			end
		end
		return out
	end)

	-- the map: four gates, 480 studs out, and where players stand
	local map = W.Gate.Parent.Parent
	local gates = W.Gate.Parent
	W.Gate.Parent = nil
	for i, p in ipairs({ V3(0, 0, -480), V3(480, 0, 0), V3(0, 0, 480), V3(-480, 0, 0) }) do
		local g = rbx.Make("Part", "Spawn" .. i, gates)
		rawset(g, "Position", p)
		rawset(g, "CFrame", CF.new(p))
	end
	local spawnAt = rbx.Make("Part", "PlayerSpawn", map)
	rawset(spawnAt, "CFrame", CF.new(0, 0, 12))
	rawset(spawnAt, "Position", V3(0, 0, 12))
	rawset(spawnAt, "Size", V3(4, 1, 4))

	-- two and more players: the roll station, 46 studs out
	local spot = rbx.Make("Part", "CoopShopSpot", map)
	rawset(spot, "CFrame", CF.new(0, 0.5, 46))
	rawset(spot, "Size", V3(1, 1, 1))
	local shop = rbx.Make("Model", "Grasslands", rbx.Make("Folder", "CoopShops", game:GetService("ServerStorage")))
	local hut = rbx.Make("Part", "Hut", shop)
	rawset(hut, "CFrame", CF.new(0, 5, 0))
	rawset(hut, "Size", V3(14, 10, 10))
	rawset(hut, "CanQuery", true)
	rawset(shop, "PrimaryPart", hut)
	local desk = rbx.Make("Attachment", "Terminal", hut)
	rawset(desk, "WorldPosition", V3(0, 4, 40))
	rawset(desk, "Position", V3(0, -1, -6))

	-- what the server says to players
	W.Said = {} -- { remote, player or nil, arguments }
	I.FireClient = function(t, p, ...) table.insert(W.Said, { t.Name, p, { ... } }) end
	I.FireAllClients = function(t, ...) table.insert(W.Said, { t.Name, nil, { ... } }) end
	for _, n in ipairs({ "Announce", "RunRequest", "DebugRequest", "ProfileUpdate", "ProfileRequest", "WorldCleared", "SettingsRequest", "RollRequest", "RollResult", "SellRequest",
		"InventoryUpdate", "PickupRequest", "SellPlacedRequest", "PartyUpdate", "AugmentOffer", "AugmentPick", "LobbyRequest", "ProgressUpdate", "PartyRequest" }) do
		if not W.Remotes:FindFirstChild(n) then rbx.Make("RemoteEvent", n, W.Remotes) end
	end
	for _, n in ipairs({ "ShopRequest", "PlaceRequest", "MetaRequest", "MonetizationRequest", "ProgressRequest" }) do rbx.Make("RemoteFunction", n, W.Remotes) end

	-- the players
	local Template = W.req("ServerScriptService/Services/ProfileTemplate")
	local players = game:GetService("Players")
	local list = {}
	W.P, W.Saves = list, {}
	rawset(players, "PlayerAdded", rbx.Signal())
	rawset(players, "GetPlayers", function() return table.clone(list) end)
	rawset(players, "GetPlayerByUserId", function(_, id) for _, p in ipairs(list) do if p.UserId == id then return p end end return nil end)
	rawset(players, "GetPlayerFromCharacter", function(_, ch) for _, p in ipairs(list) do if p.Character == ch then return p end end return nil end)
	local function body(p, pos)
		local ch = rbx.Make("Model", p.Name)
		local hum = rbx.Make("Humanoid", "Humanoid", ch)
		rawset(hum, "HP", 100)
		rawset(hum, "MaxHealth", 100)
		rawset(hum, "HipHeight", 2)
		rawset(hum, "Died", rbx.Signal())
		rawset(hum, "TakeDamage", function(_, n)
			if hum.Health <= 0 or ch:FindFirstChild("ForceField") then return end
			hum.Health = math.max(0, hum.Health - n)
		end)
		local root = rbx.Make("Part", "HumanoidRootPart", ch)
		rawset(root, "Size", V3(2, 2, 1))
		rawset(root, "CFrame", CF.new(pos))
		rawset(root, "Position", pos)
		rawset(ch, "PrimaryPart", root)
		ch.Parent = ws
		return ch
	end
	local function join(i)
		local p = i == 1 and W.Player or rbx.Make("Player", "Tester" .. i, game)
		rawset(p, "UserId", i)
		rawset(p, "DisplayName", p.Name)
		for _, n in ipairs({ "CharacterAdded", "CharacterRemoving", "AncestryChanged" }) do rawset(p, n, rbx.Signal()) end
		local was = rawget(p, "Character")
		if was then was.Parent = nil end
		rawset(p, "Character", body(p, V3(6 * (i - 1), 3, 30)))
		rawset(p, "LoadCharacter", function()
			if p.Character then p.Character.Parent = nil end
			rawset(p, "Character", body(p, spawnAt.Position + V3(0, 3, 0)))
			p.CharacterAdded:Fire(p.Character)
		end)
		W.Saves[i] = o.Save and o.Save[i] or copy(type(Template) == "table" and (Template.Template or Template) or {})
		p:SetAttribute("DataLoaded", true)
		list[i] = p
		return p
	end
	for i = 1, o.Players or 1 do join(i) end
	local number = {}
	for i, p in ipairs(list) do number[p] = i end
	W.Saved = 0
	local loaded = {}
	for i, p in ipairs(list) do loaded[p] = { Data = W.Saves[i] } end
	W.Stub("DataService", { GetData = function(_, p) return W.Saves[number[p]] end, WaitForData = function(_, p) return W.Saves[number[p]] end, SaveNow = function() W.Saved += 1 return true end,
		MarkReceipt = function() end, Profiles = loaded, ProfileLoaded = rbx.Make("BindableEvent", "ProfileLoaded") })

	-- stand-ins
	local function quiet(names)
		local t = {}
		for _, n in ipairs(names) do t[n] = function() end end
		return t
	end
	W.Stub("PlacementService", nil)
	W.Stub("LuckService", nil)
	W.Stub("AugmentService", nil)
	W.Stub("CoinDropService", nil)
	W.Stub("MapService", { Load = function(_, w) W.World_ = w end, Loaded = function() return W.World_ end })
	W.Stub("DayNightService", { HealthMult = function() return 1 end, SpeedMult = function() return 1 end, IsNight = function() return false end, Start = function() end, Stop = function() end, Toggle = function() end })
	W.Stub("WeatherService", { TurretRangeMult = function() return 1 end, Start = function() end, Stop = function() end, Active = function() return false end, IsStorm = function() return false end })
	W.Stub("MonetizationService", { ConsumeRevive = function() return false end, HasPass = function() return false end })
	W.Stub("LightingService", quiet({ "Apply", "Set" }))
	local Enemy = W.Enemy
	if o.Before then o.Before(W) end
	for _, name in ipairs(ORDER) do
		local service = W.req("ServerScriptService/Services/" .. name)
		W[name] = service
		if service.Init and name ~= "EnemyService" then service:Init() end
	end
	W.Enemy = Enemy
	W.Place, W.Castle, W.Rooms = W.PlacementService, W.CastleService, W.CastleRooms

	---------------------------------------------------------------- what a test does and reads
	function W.A(name) return state:GetAttribute(name) end
	function W.Wait(seconds) for _ = 1, math.max(1, math.ceil((seconds or 0) / S.DT)) do W.Step(S.DT) end end
	function W.Until(what, limit)
		for _ = 1, math.ceil((limit or 30) / S.DT) do
			if what() then return true end
			W.Step(S.DT)
		end
		return what() and true or false
	end
	-- a RemoteFunction, as a client calls it
	function W.Call(i, remote, ...)
		local args, out = table.pack(...), nil
		local fn = assert(W.Remotes:FindFirstChild(remote), "no remote " .. remote).OnServerInvoke
		assert(fn, remote .. " isn't answered")
		rbx.task.spawn(function() out = table.pack(fn(list[i], table.unpack(args, 1, args.n))) end)
		assert(W.Until(function() return out ~= nil end, 10), remote .. " never answered: " .. table.concat(W.Problems(), " | "))
		return table.unpack(out, 1, out.n)
	end
	function W.Ask(i, action, data) W.Wait(0.3) return W.Call(i, "CastleRequest", action, data or {}) end
	function W.Put(i, uid, spec) W.Wait(0.3) return W.Call(i, "PlaceRequest", uid, spec) end
	function W.Fire(i, remote, ...) W.Remotes[remote].OnServerEvent:Fire(list[i], ...) end
	function W.Told(kind, i, from)
		local out = {}
		for n = from or 1, #W.Said do
			local e = W.Said[n]
			if e[1] == kind and (not i or not e[2] or e[2] == list[i]) then table.insert(out, e[3]) end
		end
		return out
	end
	function W.Leave(i) -- that player leaves the game
		local p = table.remove(list, i)
		players.PlayerRemoving:Fire(p)
		if p.Character then p.Character.Parent = nil end
		p.Parent = nil
	end
	function W.Walk(i, x, z, y) I.PivotTo(list[i].Character, CF.new(x, y or 3, z)) end
	function W.Bag(i) local s = W.RunPlayerService:Get(list[i]) return s and s.Inventory or {} end
	function W.Roll(i, id) -- that very item, through RollService:GiveItem
		local s = W.RunPlayerService:Get(list[i])
		local item = assert(W.Catalog.Get(id), "no item " .. id)
		local before = #s.Inventory
		W.RollService:GiveItem(list[i], s, item, 1, false)
		return #s.Inventory > before and s.Inventory[#s.Inventory] or nil
	end
	function W.Solo(opts)
		W.Wait(0.5)
		W.Fire(1, "RunRequest", "StartSolo", opts or {})
		return W.Until(function() return W.A("State") == "Intermission" and W.A("Mode") == "Run" end, 15)
	end
	function W.Free(limit) -- until the first round's free rolls are used
		return W.Until(function() return (W.A("BuffHold") or 0) == 0 and (list[1]:GetAttribute("FirstRoundRolls") or 0) == 0 end, limit or 200)
	end
	function W.StartWave(i)
		W.Wait(0.6)
		for n = 1, #list do if not i or i == n then W.Fire(n, "RunRequest", "NextWave") end end
		return W.Until(function() return W.A("WaveLive") == true end, 5)
	end
	function W.Break(limit)
		return W.Until(function() return W.A("State") == "Intermission" and W.A("WaveLive") ~= true and W.A("WaveWaiting") == true end, limit or 200)
	end
	function W.Kill() W.Enemy:KillAll() end
	function W.Beat(limit) return W.Until(function() W.Kill() return W.A("WaveLive") ~= true end, limit or 90) end
	return W
end

return S
