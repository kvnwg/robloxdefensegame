--!nocheck
-- harness.luau: the game's own EnemyService, TurretService, TurretActs, acts, Grit and data running outside Studio, for
-- tools/turrets/bench.luau and grit_tests.luau. Real: every module those need under src/. Made up here: the map (flat
-- ground, one lane), pathfinding (straight lines), placed structures (boxes, with the real Util.TurretSight), players
-- (one, who can't die), augments, luck and weather (none).
--   local H = require("./harness")
--   local W = H.World({ Wave = 25, Seed = 1, Player = Vector3, Turrets = { test-only items }, GameConfig = { changes } })   a fresh server
--   W.Enemy, W.Turret, W.Acts, W.Place, W.Catalog, W.req("ReplicatedStorage/Shared/Util/Grit"), W.V3
--   W.Step(dt)                     one frame      W.Stub(name, table)   a stand-in for a module it doesn't run
--   W.Spawn({ Health, Speed, Size, Boss, Elite, Flying, At, ... }) -> state
--   W.Wall({ X, Z, W, H, D, BaseY }) -> placed structure      W.Turret1(id, { X, Z, Y, Host, Yaw, Mutation }) -> placed turret
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("./rbx")

local H = { rbx = rbx }

---------------------------------------------------------------- the src tree
local TREE, SRC, CODE = {}, {}, {}
local function scan(path)
	local node = { Path = path, Kids = {} }
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then
			table.insert(node.Kids, { Name = f, Dir = scan(sub) })
		elseif f:match("%.lua$") and not f:match("%.client%.lua$") and not f:match("%.server%.lua$") then
			SRC[sub] = fs.readFile(sub)
			table.insert(node.Kids, { Name = f:gsub("%.lua$", ""), File = sub })
		end
	end
	return node
end
TREE.ReplicatedStorage = scan("src/ReplicatedStorage")
TREE.ServerScriptService = scan("src/ServerScriptService")

-- modules get the made-up globals as locals on their own first line (faster than an environment, line numbers stay)
local NAMES = { "game", "workspace", "script", "require", "Vector3", "CFrame", "Instance", "Random", "RaycastParams", "OverlapParams",
	"Enum", "Color3", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "UDim2",
	"UDim", "Vector2", "TweenInfo", "Font", "BrickColor", "Rect", "PhysicalProperties", "task", "typeof", "os", "warn", "print" }
local PREFIX = "local " .. table.concat(NAMES, ",") .. "=...; "
local function chunk(path)
	if not CODE[path] then
		CODE[path] = luau.compile(PREFIX .. SRC[path], { optimizationLevel = 2, debugLevel = 1 })
	end
	return luau.load(CODE[path], { debugName = path, codegenEnabled = true })
end

---------------------------------------------------------------- a fresh server
function H.World(o)
	o = o or {}
	rbx.Reset()
	table.clear(rbx.Sent)
	rbx.Seed = o.Seed or 1
	local Vector3, CFrame, make = rbx.Vector3, rbx.CFrame, rbx.Make
	local V3 = Vector3.new
	local W = { V3 = V3, CFrame = CFrame, Warnings = {}, rbx = rbx }

	-- the place
	local game = make("DataModel", "game")
	local services = {}
	local function mount(node, parent)
		for _, k in ipairs(node.Kids) do
			if k.Dir then mount(k.Dir, make("Folder", k.Name, parent)) else
				local m = make("ModuleScript", k.Name, parent)
				rawset(m, "File", k.File)
			end
		end
	end
	for _, name in ipairs({ "ReplicatedStorage", "ServerScriptService" }) do
		services[name] = make("Folder", name, game)
		mount(TREE[name], services[name])
	end
	local RS, SSS = services.ReplicatedStorage, services.ServerScriptService
	services.ServerStorage = make("Folder", "ServerStorage", game)
	local remotes = make("Folder", "Remotes", RS)
	W.Remotes = remotes
	for _, n in ipairs({ "TurretFx", "DamageFx", "MonsterFx", "Notify" }) do make("RemoteEvent", n, remotes) end
	local runState = make("Folder", "RunState", RS)
	for k, v in pairs({ Wave = o.Wave or 1, State = "Wave", WaveLive = true, Mode = "Run", World = 1, PlayersInRun = 1 }) do runState:SetAttribute(k, v) end
	W.RunState = runState

	-- one player, behind the wall
	local player = make("Player", "Tester")
	rawset(player, "UserId", 1)
	local char = make("Model", "Tester")
	local hrp = make("Part", "HumanoidRootPart", char)
	-- (o.Look: the point his character faces; W.Look(from, to) is a report of his camera)
	rawset(hrp, "CFrame", CFrame.lookAt(o.Player or V3(0, 3, 40), o.Look or V3(0, 3, 1000)))
	rawset(hrp, "Position", o.Player or V3(0, 3, 40))
	rawset(player, "Character", char)
	char.Parent = game
	rawset(player, "Parent", game)
	W.Player, W.Root = player, hrp
	local players = make("Folder", "Players", game)
	rawset(players, "GetPlayers", function() return { player } end)
	rawset(players, "PlayerRemoving", rbx.Signal())
	services.Players = players
	local heartbeat = rbx.Signal()
	services.RunService = { Heartbeat = heartbeat, IsStudio = function() return false end, IsServer = function() return true end }
	services.PathfindingService = { CreatePath = function()
		return { Status = rbx.Enum.PathStatus.Success, Pts = nil,
			ComputeAsync = function(self, a, b) self.Pts = { a, b } end,
			GetWaypoints = function(self)
				local a, b = self.Pts[1], self.Pts[2]
				local n, out = math.max(1, math.ceil((b - a).Magnitude / 8)), {}
				for i = 0, n do out[i + 1] = { Position = a:Lerp(b, i / n) } end
				return out
			end }
	end }
	services.PhysicsService = { IsCollisionGroupRegistered = function() return true end, CollisionGroupSetCollidable = function() end }
	services.HttpService = { GenerateGUID = function() return tostring(rbx.Clock()) end }
	rawset(game, "GetService", function(_, n) return services[n] or error("harness: no service " .. n) end)

	local workspace = make("Workspace", "Workspace")
	rawset(workspace, "Terrain", make("Terrain", "Terrain"))
	rawset(workspace, "GetServerTimeNow", function() return rbx.Clock() + 1e6 end)
	rawset(workspace, "BulkMoveTo", function(_, parts, cfs) for i, p in ipairs(parts) do rawset(p, "CFrame", cfs[i]) end end)
	-- flat ground at Y = 0; nothing else to hit
	rawset(workspace, "Raycast", function(_, from, dir)
		if dir.Y < -1e-6 and from.Y >= 0 then
			local k = from.Y / -dir.Y
			if k <= 1 then return { Position = from + dir * k, Normal = V3(0, 1, 0) } end
		end
		return nil
	end)
	local map = make("Folder", "Map", workspace)
	make("Folder", "Plaza", map)
	local spawns = make("Folder", "EnemySpawns", map)
	local gate = make("Part", "Gate", spawns)
	rawset(gate, "Position", o.Gate or V3(0, 0, -240))
	W.Gate = gate

	-- require, with stand-ins for what isn't tested
	local cache, stubs = {}, {}
	local fakeOs = { clock = rbx.Clock, time = function() return math.floor(rbx.Clock()) + 1e6 end, date = os.date }
	local function warnTo(...)
		local t = table.pack(...)
		for i = 1, t.n do t[i] = tostring(t[i]) end
		local s = table.concat(t, " ", 1, t.n)
		W.Warnings[s] = (W.Warnings[s] or 0) + 1
	end
	local values = { game = game, workspace = workspace, Vector3 = Vector3, Vector2 = rbx.Vector2, CFrame = CFrame, Instance = rbx.Instance, Random = rbx.Random,
		RaycastParams = rbx.RaycastParams, OverlapParams = rbx.OverlapParams, Enum = rbx.Enum, Color3 = rbx.Color3,
		task = rbx.task, typeof = rbx.typeof, os = fakeOs, warn = warnTo, print = function() end }
	for _, n in ipairs(NAMES) do values[n] = values[n] or (n ~= "script" and n ~= "require") and rbx.Any(n) or nil end
	local function requireMod(m)
		local file = rawget(m, "File")
		assert(file, "harness: not a module: " .. tostring(m))
		if cache[file] ~= nil then return cache[file] end
		if stubs[m.Name] then cache[file] = stubs[m.Name] return stubs[m.Name] end
		values.script, values.require = m, requireMod
		local args = {}
		for i, n in ipairs(NAMES) do args[i] = values[n] end
		local out = chunk(file)(table.unpack(args, 1, #NAMES))
		cache[file] = out
		return out
	end
	W.requireMod = requireMod
	function W.req(path)
		local at = game
		for part in path:gmatch("[^/]+") do at = at:WaitForChild(part) end
		return requireMod(at)
	end
	-- a module that isn't in the repo (the tests' own acts and turrets): W.Module("ServerScriptService/Services/Acts", "Eater", table)
	function W.Module(folderPath, name, value)
		local at = game
		for part in folderPath:gmatch("[^/]+") do at = at:WaitForChild(part) end
		local m = make("ModuleScript", name, at)
		rawset(m, "File", folderPath .. "/" .. name)
		cache[folderPath .. "/" .. name] = value
	end

	-- a stand-in for a module the harness doesn't run, by its name (before anything needs it)
	function W.Stub(name, value) stubs[name] = value end

	-- stand-ins
	stubs.EnemyModels = {
		Create = function(e)
			local model = make("Model", e.Id)
			local root = make("Part", "Root", model)
			rawset(model, "PrimaryPart", root)
			local bar = make("Folder", "HealthBar", root)
			make("Frame", "Fill", make("Frame", "Back", bar))
			if e.IsBoss then model:SetAttribute("IsBoss", true) end
			return model
		end,
		RootHeight = function(e) return e.Flying and 8 + 2 * e.Size or 2.4 * e.Size end,
		Radius = function(e) return 1.3 * e.Size end,
	}
	stubs.DataService = { GetData = function() return W.Profile end } -- (nobody's, unless a test sets it)
	stubs.SpawnRifts = { Place = function() end, Burst = function() end, Clear = function() end }
	stubs.AugmentService = { Mult = function() return 1 end, Has = function() return nil end, ParamMult = function() return 1 end }
	stubs.LuckService = { UpgradeValue = function() return 0 end, RebirthStat = function() return 0 end, CoinMultiplier = function() return 1 end }
	stubs.WeatherService = { TurretRangeMult = function() return 1 end }
	W.Coins = {}
	stubs.CoinDropService = { Drop = function(_, p, pos, n, fromKill) table.insert(W.Coins, { Player = p, Pos = pos, Amount = n, FromKill = fromKill }) end }

	-- placed things: boxes, the real sight maths
	local Place, placed, version = {}, {}, 0
	W.Place, W.Placed = Place, placed
	local added, removed = {}, {}
	function Place:OnAdded(fn) table.insert(added, fn) end
	function Place:OnRemoved(fn) table.insert(removed, fn) end
	function Place:GetAll() return placed end
	function Place:Get(id) for _, o in pairs(placed) do if o.Id == id then return o end end return nil end
	function Place:SightVersion() return version end
	local pieces
	function Place:SightPieces()
		if not pieces or pieces.Ver ~= version then
			local TS = W.req("ReplicatedStorage/Shared/Util/TurretSight")
			pieces = { Ver = version, List = {}, By = {} }
			for _, p in ipairs(placed) do
				if p.Category == "Structure" then
					local piece = TS.Piece(p.Id, p.CFrame, p.Size, p.Item, p.Kind, p.Cells)
					table.insert(pieces.List, piece)
					pieces.By[p] = piece
				end
			end
		end
		return pieces.List, pieces.By
	end
	function Place:SightSkip(obj)
		if not obj.Host then return nil end
		local list, by = self:SightPieces()
		return W.req("ReplicatedStorage/Shared/Util/TurretSight").Chain(list, by[obj.Host], obj.CFrame.Y + 1)
	end
	stubs.PlacementService = Place
	local function add(obj)
		table.insert(placed, obj)
		version += 1
		for _, fn in ipairs(added) do rbx.task.spawn(fn, obj) end
		return obj
	end
	function W.Remove(obj)
		local i = table.find(placed, obj)
		if i then table.remove(placed, i) end
		obj.Dead = true
		version += 1
		for _, fn in ipairs(removed) do rbx.task.spawn(fn, obj) end
		obj.Model:Destroy()
	end
	local nextId = 0
	function W.Wall(w)
		nextId += 1
		local size = V3(w.W, w.H, w.D)
		local item = { Id = "TestWall", Name = "Test Wall", Category = "Structure", Kind = "Wall", Stats = { Health = 1e9 } }
		return add({ Id = "w" .. nextId, Model = make("Model", "TestWall", workspace), Item = item, Entry = { ItemId = item.Id }, Stats = item.Stats,
			Category = "Structure", Kind = "Wall", Owner = player, CFrame = CFrame.new(w.X or 0, (w.BaseY or 0) + w.H / 2, w.Z or 0), Size = size,
			Children = {}, Health = 1e9, MaxHealth = 1e9, Kills = 0 })
	end
	-- t = { X, Z, Y (its foot), Yaw (degrees, 0 looks to -Z, where the lane is), Host, Mount, Mutation, Trait, Size, Dps }
	function W.Turret1(id, t)
		nextId += 1
		local item = assert(W.Catalog.Get(id), "no turret " .. id)
		local stats = W.req("ReplicatedStorage/Shared/Util/ItemStats").Compute(item, t.Mutation, t.Trait)
		if t.Dps then stats.Damage = t.Dps / stats.FireRate end -- (films: turrets of very different odds side by side)
		local s = item.ModelScale or 1
		local size = V3(4 * s, 5 * s, 4 * s)
		local model = make("Model", id, workspace)
		return add({ Id = "t" .. nextId, Model = model, Item = item, Entry = t.Entry or { ItemId = id, Mutation = t.Mutation, Trait = t.Trait }, Stats = stats,
			Category = "Turret", Kind = "Turret", Owner = player, Size = size, Children = {}, Host = t.Host, Mount = t.Mount, Slot = t.Slot,
			CFrame = CFrame.new(t.X or 0, (t.Y or 0) + size.Y / 2, t.Z or 0) * CFrame.Angles(0, math.rad(t.Yaw or 0), 0),
			Health = stats.Health or 1, MaxHealth = stats.Health or 1, Kills = 0, RunStat = { Damage = 0, Kills = 0 } })
	end

	-- the services under test
	for k, v in pairs(o.GameConfig or {}) do W.req("ReplicatedStorage/Shared/Data/GameConfig")[k] = v end
	if o.Castle ~= nil then W.req("ReplicatedStorage/Shared/Data/GameConfig").Castle.On = o.Castle end -- (before Data.Worlds reads it)
	for _, item in ipairs(o.Turrets or {}) do W.Module("ReplicatedStorage/Shared/Turrets", item.Id, item) end
	W.Catalog = W.req("ReplicatedStorage/Shared/Util/ItemCatalog")
	local Enemy = W.req("ServerScriptService/Services/EnemyService")
	W.Enemy = Enemy
	Enemy:Init()

	-- structures monsters walk into and attack (nobody takes damage here)
	local function solids()
		local out = {}
		for _, p in ipairs(placed) do
			if p.Category == "Structure" and p.CFrame.Y - p.Size.Y / 2 < 2 then
				local hx, hz = p.Size.X / 2, p.Size.Z / 2
				table.insert(out, { CF = p.CFrame, X = p.CFrame.X, Z = p.CFrame.Z, HX = hx, HZ = hz, Reach = math.sqrt(hx * hx + hz * hz), Obj = p })
			end
		end
		return out
	end
	local solidCache, solidVer = {}, -1
	local function near(p, g)
		local lp = p.CFrame:PointToObjectSpace(V3(g.X, p.CFrame.Y, g.Z))
		local hx, hz = p.Size.X / 2, p.Size.Z / 2
		return p.CFrame:PointToWorldSpace(V3(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz)))
	end
	W.Hits = 0 -- blows monsters landed on structures
	local TP = {
		SkipFlying = true,
		Find = function(s)
			if s.LureObj and rbx.Clock() < (s.LureUntil or 0) and not s.LureObj.Dead then return s.LureObj end
			for _, p in ipairs(placed) do
				if p.Category == "Structure" and (near(p, s.Ground) - V3(s.Ground.X, p.CFrame.Y, s.Ground.Z)).Magnitude < s.Radius + 3 then return p end
			end
			return nil
		end,
		Distance = function(p, g) return (near(p, g) - V3(g.X, p.CFrame.Y, g.Z)).Magnitude end,
		ClosestPoint = function(p, g) local q = near(p, g) return V3(q.X, g.Y, q.Z) end,
		Damage = function() W.Hits += 1 end,
		Alive = function(p) return not p.Dead end,
	}
	Enemy:SetSolidProvider({ TP = TP, Solids = function()
		if solidVer ~= version then solidVer, solidCache = version, solids() end
		return solidCache
	end })
	Enemy:AddTargetProvider(TP)
	Enemy:SetHuntProvider({
		Nearest = function(g, maxDist)
			local d = hrp.Position - g
			if maxDist and V3(d.X, 0, d.Z).Magnitude > maxDist then return nil end
			return hrp
		end,
		Alive = function() return true end,
	})

	-- monsters: made-up ones (Health etc. given), on the lane from the gate
	function W.Spawn(m)
		local data = { Id = m.Id or (m.Boss and "Boss" or "Mob"), Name = "Mob", Size = m.Size or 1, AttackRate = 1, IsBoss = m.Boss or nil,
			Flying = m.Flying, Abilities = m.Abilities, CoinReward = 1 }
		local s = Enemy:Spawn(data, gate, { Health = m.Health or 100, Damage = 1, HitMult = 1, StructureDamage = 1, Speed = m.Speed or 12,
			Elite = m.Elite, At = m.At, Offset = m.Offset })
		if m.NoStop then s.NoStop, s.NoFling, s.NoLure = true, true, true end
		return s
	end
	function W.Look(from, to, half, who)
		remotes:WaitForChild("LookAt").OnServerEvent:Fire(who or player, from, (to - from).Unit, half or 50)
	end
	function W.LookRaw(...) remotes:WaitForChild("LookAt").OnServerEvent:Fire(player, ...) end
	function W.Step(dt)
		rbx.Advance(dt)
		heartbeat:Fire(dt)
	end
	function W.StartTurrets()
		W.Turret = W.req("ServerScriptService/Services/TurretService")
		W.Turret:Init()
		if SSS.Services:FindFirstChild("TurretActs") then
			W.Acts = W.req("ServerScriptService/Services/TurretActs")
			W.Acts:Init()
		end
	end
	function W.Clock() return rbx.Clock() end
	-- everything that went wrong (errors in tasks and handlers, warnings)
	function W.Problems()
		local out = {}
		for e, n in pairs(rbx.Errors) do table.insert(out, n .. "x " .. e) end
		for e, n in pairs(W.Warnings) do table.insert(out, n .. "x warn: " .. e) end
		return out
	end
	return W
end

return H
