--!nocheck
-- controller_sim.luau: runs the real CastleCubesController and its modules (the files in src/) with made-up Instances
-- and a made-up clock. From the repo root:
--   lune run tools/castle/controller_sim.luau [k/n]       k/n = only the k-th of n shares of it (all of them together: everything)
-- What it checks: a part goes from its mesh to sections and stones, crumbles with its health, holds at 1%, is gone, builds
-- itself up and is its mesh again, in all three ways it can be drawn (baked in Studio by the real tools/castle/bake_looks.luau,
-- merged on this machine, plain boxes when nothing can be merged), with doorways on any side and hatches; damaged parts seen for the first time stand still at their
-- state; removed, moved, restyled, turned round half way; 60 parts with 5 breaking within the caps of every quality; every
-- pooled part is given back; the admin test; the furniture hook with the pieces of fake_furniture.luau and without any; the
-- real furniture (Util.CastleFurniture, baked by the real tools/castle/bake_furniture.luau) in eight rooms, towers and gates.
-- On the way: every standing cube you can see is drawn once, in its place and its colour, whatever draws it (so nothing moves
-- or changes when a section switches), no cube that has gone is, no part is moved twice in one BulkMoveTo, nothing is moved
-- after it was destroyed, and nothing runs once nothing changes.
-- The controller works only a few ms a frame and does the rest in the next ones. Its os.clock is made up as well: every look at
-- it and every property it writes costs a little time (COST), Options.Slow times as much on a slow machine. So how much it gets
-- done in a frame never depends on how busy this machine is. A check of what is drawn waits until the part has nothing left to do (right) and fails if that never comes.
-- The times it prints are the controller's own in Lune with plain-Luau vectors (tools/castle/plain_math.luau), no engine
-- work in them: a guide, not the number the script profiler will show.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local L = luau.load(fs.readFile("tools/castle/plain_math.luau"), { debugName = "plain_math" })()
local Vector3, CFrame = L.Vector3, L.CFrame
local M_V, M_C = getmetatable(Vector3.new(0, 0, 0)), getmetatable(CFrame.new(0, 0, 0))
do -- what the castle code uses and that file doesn't have
	local C = getmetatable(CFrame.new(0, 0, 0))
	local was = C.__index
	C.__index = function(m, k)
		if k == "Rotation" then
			local p = m.Position
			return CFrame.new(-p.X, -p.Y, -p.Z) * m
		elseif k == "VectorToWorldSpace" then
			return function(self, v) return self * v - self.Position end
		elseif k == "PointToObjectSpace" then
			return function(self, v)
				local d = v - self.Position
				return Vector3.new(d:Dot(self.RightVector), d:Dot(self.UpVector), -d:Dot(self.LookVector))
			end
		elseif k == "VectorToObjectSpace" then
			return function(self, v) return Vector3.new(v:Dot(self.RightVector), v:Dot(self.UpVector), -v:Dot(self.LookVector)) end
		elseif k == "Inverse" then
			return function(self)
				local r, u, l, p = self.RightVector, self.UpVector, self.LookVector, self.Position
				return CFrame.new(-p:Dot(r), -p:Dot(u), p:Dot(l), r.X, r.Y, r.Z, u.X, u.Y, u.Z, -l.X, -l.Y, -l.Z)
			end
		elseif k == "ToObjectSpace" then
			return function(self, other) return self:Inverse() * other end
		end
		return was(m, k)
	end
	Vector3.zAxis = Vector3.new(0, 0, 1)

end

local process = require("@lune/process")
local FILM = process.args[1] == "film" -- film out.json: no checks, but moments of a fight for the Ring castle as scenes for render.js
local PART, PARTS = (FILM and "1/9999" or process.args[1] or "1/1"):match("^(%d+)/(%d+)$")
PART, PARTS = tonumber(PART), tonumber(PARTS)
assert(PART and PART >= 1 and PART <= PARTS, "the argument is k/n, such as 2/4")
local turn, taken = 0, 0
local function mine() -- is the next piece of work this share's?
	turn += 1
	local yes = not FILM and turn % PARTS == PART - 1
	if yes then taken += 1 end
	return yes
end

local checks, failed = 0, 0
local function check(ok, text)
	checks += 1
	if not ok then
		failed += 1
		if failed <= 25 then print("FAIL  " .. text) end
	end
end

------------------------------------------------------------------------------------------ a made-up Roblox
local function yawOf(cf): number -- as CFrame.Angles(0, yaw, 0)
	return math.atan2(cf.LookVector.X * -1, -cf.LookVector.Z)
end
local COST = { Look = 0.03, Write = 0.002, Move = 0.0005 } -- ms
local UNION = { Base = 5, Box = 0.15, Phone = 3 } -- ms, ms a box, times that on a phone
local function world(options)
	local looks, slow = 0, options.Slow or 1
	local W = { Now = 0, Moves = 0, Writes = 0, MaxMoves = 0 }
	local tasks = {}
	local function Signal()
		local s = { F = {} }
		function s:Connect(fn)
			local c = { Connected = true }
			function c:Disconnect() c.Connected = false s.F[c] = nil end
			s.F[c] = fn
			return c
		end
		function s:Fire(...)
			local list = {}
			for _, fn in pairs(s.F) do table.insert(list, fn) end
			for _, fn in ipairs(list) do fn(...) end
		end
		function s:Any() return next(s.F) ~= nil end
		return s
	end

	local added, removed, tagged = Signal(), Signal(), {}
	local I = {} -- instances
	local function newInstance(class)
		local self = { ClassName = class, Name = class, Attr = {}, Kids = {}, Sig = {}, P = {}, AttributeChanged = Signal() }
		local proxy = setmetatable({}, {
			__index = function(_, k)
				if k == "Raw" then return self end
				if I[k] then return I[k] end
				if k == "AttributeChanged" then return self.AttributeChanged end
				if k == "ClassName" or k == "Name" then return self[k] end
				if self.P[k] ~= nil then return self.P[k] end
				for kid in pairs(self.Kids) do if kid.Name == k then return kid end end
				return nil
			end,
			__newindex = function(p, k, v)
				if self.Dead then error("wrote " .. k .. " on a destroyed " .. self.Name) end
				if k == "Name" then self.Name = v return end
				if k == "Parent" then
					local old = self.P.Parent
					if old then old.Raw.Kids[p] = nil end
					self.P.Parent = v
					if v then v.Raw.Kids[p] = true end
					if tagged[p] then (v and added or removed):Fire(p) end
					return
				end
				self.P[k] = v
				W.Writes += 1
				if self.Sig[k] then self.Sig[k]:Fire() end
			end,
		})
		self.Proxy = proxy
		return proxy
	end
	function I:IsA(c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "UnionOperation" or self.ClassName == "WedgePart" or self.ClassName == "TrussPart")) end
	function I:GetAttribute(k) return self.Raw.Attr[k] end
	function I:SetAttribute(k, v)
		if self.Raw.Attr[k] == v then return end
		self.Raw.Attr[k] = v
		self.Raw.AttributeChanged:Fire(k)
		local s = self.Raw.Sig["@" .. k]
		if s then s:Fire() end
	end
	function I:GetPropertyChangedSignal(k) self.Raw.Sig[k] = self.Raw.Sig[k] or Signal() return self.Raw.Sig[k] end
	function I:GetAttributeChangedSignal(k) k = "@" .. k self.Raw.Sig[k] = self.Raw.Sig[k] or Signal() return self.Raw.Sig[k] end
	function I:IsDescendantOf(other)
		local p = self.Parent
		while p do if p == other then return true end p = p.Parent end
		return false
	end
	function I:PivotTo() error("PivotTo") end
	function I:FindFirstChild(n) for kid in pairs(self.Raw.Kids) do if kid.Name == n then return kid end end return nil end
	function I:WaitForChild(n) return self:FindFirstChild(n) or error("no " .. n .. " in " .. self.Name) end
	function I:GetChildren() local l = {} for kid in pairs(self.Raw.Kids) do table.insert(l, kid) end return l end
	function I:Clone()
		local c = newInstance(self.ClassName)
		c.Raw.Name = self.Name
		for k, v in pairs(self.Raw.P) do if k ~= "Parent" then c.Raw.P[k] = v end end
		return c
	end
	function I:Destroy()
		for kid in pairs(table.clone(self.Raw.Kids)) do kid:Destroy() end
		self.Parent = nil
		self.Raw.Dead = true
	end
	function I:Emit() end

	local workspace = newInstance("Workspace")
	workspace.Raw.P.Terrain = newInstance("Terrain")
	workspace.Raw.P.Terrain.Raw.P.Parent = workspace
	local cam = newInstance("Camera")
	cam.Raw.P.CFrame = CFrame.new(0, 12, 30)
	W.OnScreen = true
	cam.Raw.P.WorldToViewportPoint = function() return Vector3.new(0, 0, 1), W.OnScreen end
	workspace.Raw.P.CurrentCamera = cam
	workspace.Raw.P.Raycast = function(_, from) return { Position = Vector3.new(from.X, 0, from.Z) } end
	workspace.Raw.P.BulkMoveTo = function(_, list, cfs)
		check(#list == #cfs, "BulkMoveTo: " .. #list .. " parts, " .. #cfs .. " places")
		local once = {}
		for k, p in ipairs(list) do
			if once[p] then W.Twice = (W.Twice or 0) + 1 end
			once[p] = true
			if p.Raw.Dead then W.DeadMoves = (W.DeadMoves or 0) + 1 end
			p.Raw.P.CFrame = cfs[k]
		end
		W.Moves += #list
		W.MaxMoves = math.max(W.MaxMoves, #list)
		W.LastMoves = #list
		W.Bulks = (W.Bulks or 0) + 1
	end
	workspace.Raw.P.GetServerTimeNow = function() return W.Now end
	W.Workspace, W.Camera, W.New = workspace, cam, newInstance

	local Collection = {}
	function Collection:AddTag(m) tagged[m] = true end
	function Collection:GetTagged() local l = {} for m in pairs(tagged) do table.insert(l, m) end return l end
	function Collection:HasTag(m) return tagged[m] == true end
	function Collection:GetInstanceAddedSignal() return added end
	function Collection:GetInstanceRemovedSignal() return removed end
	W.Heartbeat = Signal()
	local player = newInstance("Player")
	W.Player = player
	player.Raw.P.UserId = 1
	if options.LowFx then player:SetAttribute("LowFx", true) end
	local geometry, taskLib = {}, {}
	function geometry:UnionAsync(first, rest, opts) -- what it gives remembers its boxes, from its own CFrame
		if options.NoUnion then error("Unable to cast Instance to Union") end
		W.Unions = (W.Unions or 0) + 1
		local y = first.Size and first.Size.Y / 0.375
		if y and math.abs(y - math.floor(y + 0.5)) < 1e-3 then W.PieceUnions = (W.PieceUnions or 0) + 1 end -- (whole furniture cubes: a stone is a joint smaller)
		if options.FailUnion and options.FailUnion(W.Unions) then error("made to fail") end
		local u, boxes = newInstance("UnionOperation"), {}
		local at = first.CFrame
		local list = table.clone(rest)
		table.insert(list, 1, first)
		for _, p in ipairs(list) do
			local off, turn = at:PointToObjectSpace(p.CFrame.Position), yawOf(p.CFrame) - yawOf(at)
			local c, s = math.cos(turn), math.sin(turn)
			for _, b in ipairs(p.Boxes or { { 0, 0, 0, p.Size.X, p.Size.Y, p.Size.Z, p.Color } }) do
				table.insert(boxes, { b[1] * c + b[3] * s + off.X, b[2] + off.Y, b[3] * c - b[1] * s + off.Z, b[4], b[5], b[6], b[7], nil, (b[9] or 0) + turn })
			end
		end
		u.Raw.P.CFrame, u.Raw.P.Material, u.Raw.P.Boxes, u.Raw.P.TriangleCount = at, first.Material, boxes, #boxes * 12
		-- how long that takes: a guess until it is measured in Studio (the meter says it: "merges of .. ms")
		local ms = (UNION.Base + UNION.Box * #boxes) * (options.Phone and UNION.Phone or 1) * slow
		W.UnionMs = (W.UnionMs or 0) + ms
		W.UnionTill = math.max(W.UnionTill or 0, W.Now) + ms / 1000 -- (one after the other, however many are asked for at once)
		if not W.Swift then taskLib.wait(W.UnionTill - W.Now) end
		return { u }
	end
	local services = {
		CollectionService = Collection, Players = { LocalPlayer = player, GetPlayers = function() return { player } end }, RunService = { Heartbeat = W.Heartbeat },
		UserInputService = { TouchEnabled = options.Phone == true, MouseEnabled = not options.Phone },
		GeometryService = geometry, Stats = { PhysicsStepTimeMs = 1, RenderCPUFrameTime = 2, HeartbeatTimeMs = 3 },
	}
	local function resume(co, ...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then error("task: " .. tostring(err)) end
	end
	function taskLib.spawn(fn, ...) local co = coroutine.create(fn) resume(co, ...) return co end
	function taskLib.delay(s, fn) table.insert(tasks, { W.Now + s, coroutine.create(fn) }) end
	function taskLib.wait(s) table.insert(tasks, { W.Now + (s or 0), coroutine.running() }) coroutine.yield() return s or 0 end

	-- modules by path, as the game's tree
	local base = "src/StarterPlayer/StarterPlayerScripts/Controllers/"
	local loaded = {}
	local env
	local function requireNode(node)
		if loaded[node] == nil then loaded[node] = node.Load() end
		return loaded[node]
	end
	local function node(name, load)
		local n = setmetatable({ Name = name, Load = load, Kids = {} }, { __index = function(t, k) return rawget(t, "Kids")[k] end }) -- (Data.CastleParts)
		function n:WaitForChild(k) return n.Kids[k] or error("no " .. k .. " in " .. name) end
		function n:FindFirstChild(k) return n.Kids[k] end
		function n:Destroy() end
		function n:Clone()
			local c
			c = setmetatable({ Name = name, Kids = {}, Destroy = n.Destroy, Load = function() return n.LoadAs(c) end }, { __newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Parent" then v.Raw.Kids[t] = true end
			end })
			return c
		end
		return n
	end
	local function under(parent, name, path)
		local n
		local function load(as)
			local e = table.clone(env) -- (Lune puts its own metatable on it)
			e.script = as
			return luau.load(fs.readFile(path), { debugName = path, environment = e })()
		end
		n = node(name, function() return load(n) end)
		n.LoadAs = load
		n.Parent = parent
		parent.Kids[name] = n
		return n
	end
	local rs = newInstance("ReplicatedStorage")
	local shared = node("Shared")
	rs.Raw.Kids[shared] = true
	local data, util = under(shared, "Data"), under(shared, "Util")
	for _, name in ipairs({ "CastleParts", "CastleRooms", "CastleTrims", "GameConfig" }) do under(data, name, "src/ReplicatedStorage/Shared/Data/" .. name .. ".lua") end
	for _, name in ipairs({ "CastleParts", "CastleStyle", "CastleTrim", "CastleMasonry", "CastleLay", "CastleGrid", "CastleGraph", "CastleShapes", "CastleSeams", "CastleBody", "CastleWays", "CastleJoin", "CastleState", "MountMath", "RoomModels" }) do
		under(util, name, "src/ReplicatedStorage/Shared/Util/" .. name .. ".lua")
	end
	if options.Furniture then under(util, "CastleFurniture", options.Furniture) end
	if options.Furniture and not options.Furniture:find("fake") then
		under(data, "CastleFurniture", "src/ReplicatedStorage/Shared/Data/CastleFurniture.lua")
		local kits = under(shared, "Furniture")
		for _, file in ipairs(fs.readDir("src/ReplicatedStorage/Shared/Furniture")) do
			under(kits, (file:gsub("%.lua$", "")), "src/ReplicatedStorage/Shared/Furniture/" .. file)
		end
	end
	services.ReplicatedStorage = rs
	local controllers = node("Controllers")
	local folder = under(controllers, "CastleCubes")
	for _, n in ipairs({ "Pool", "Bake", "Draw", "Bars", "Decor", "Movers", "Fx", "Meter" }) do under(folder, n, base .. "CastleCubes/" .. n .. ".lua") end
	local main = under(controllers, "CastleCubesController", base .. "CastleCubesController.lua")
	W.Lines = {}
	local runState = newInstance("Folder")
	W.RunState = runState
	runState:SetAttribute("State", "Wave")
	runState:SetAttribute("WaveLive", true) -- (the grates are down)
	runState.Name = "RunState"
	runState.Parent = rs
	local serverTest = under(node("Services"), "CastleTest", "src/ServerScriptService/Services/CastleTest.lua")
	env = {
		Vector3 = Vector3, CFrame = CFrame, Color3 = roblox.Color3, Enum = setmetatable({}, { __index = function(_, k)
			return setmetatable({}, { __index = function(_, v) return k .. "." .. v end })
		end }),
		ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberRange = roblox.NumberRange,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, Vector2 = roblox.Vector2,
		Instance = { new = newInstance }, workspace = workspace, task = taskLib,
		os = { clock = function()
			looks += 1
			if options.Real then return W.Now + os.clock() - (W.Began or os.clock()) end -- (what it really takes here, for probes)
			return W.Now + (looks * COST.Look + W.Writes * COST.Write + W.Moves * COST.Move) * slow / 1000
		end }, require = requireNode,
		RaycastParams = { new = function() return {} end }, tostring = tostring,
		Random = { new = function()
			local r = {}
			function r:NextInteger(a, b) return math.random(a, b) end
			function r:NextNumber(a, b) if a then return a + (b - a) * math.random() end return math.random() end
			return r
		end },
		UserSettings = function() return { GetService = function() return { SavedQualityLevel = { Value = options.Level or 0 } } end } end,
		game = { GetService = function(_, n) return services[n] or error("no service " .. n) end },
		typeof = function(v)
			if type(v) == "table" and getmetatable(v) == M_V then return "Vector3" end
			if type(v) == "table" and getmetatable(v) == M_C then return "CFrame" end
			return typeof(v)
		end,
		print = function(t) table.insert(W.Lines, t) end,
		warn = function(t) W.Warned = t end,
	}
	if options.Baked then -- the real tool, in this world
		env.print, env.tostring = function() end, tostring
		local co = coroutine.create(luau.load((fs.readFile("tools/castle/bake_looks.luau"):gsub("SECTIONS = %a+", "SECTIONS = " .. tostring(options.Sections == true)):gsub("STYLES = nil", "STYLES = " .. (options.Styles or "nil"))), { debugName = "bake_looks", environment = table.clone(env) }))
		repeat -- (its waits take no time here)
			local ok, report = coroutine.resume(co)
			if not ok then error("bake_looks: " .. tostring(report)) end
			W.Report = report
			table.clear(tasks)
		until coroutine.status(co) == "dead"
		env.print = function(t) table.insert(W.Lines, t) end
		W.Unions, W.UnionMs, W.UnionTill, W.PieceUnions = 0, 0, 0, nil
	end
	W.Storage = rs
	local Decor = requireNode(folder.Kids.Decor)
	W.Recs, W.Decor = {}, Decor
	local set = Decor.Set
	Decor.Set = function(rec) -- (so the checks below can look at what the controller thinks)
		W.Recs[rec.Model] = rec
		set(rec)
	end
	W.Controller, W.Test = requireNode(main), requireNode(serverTest)
	W.Data, W.Util = requireNode(data.Kids.CastleParts), requireNode(util.Kids.CastleParts)
	W.Pool, W.Movers, W.Draw, W.Bake = requireNode(folder.Kids.Pool), requireNode(folder.Kids.Movers), requireNode(folder.Kids.Draw), requireNode(folder.Kids.Bake)
	W.Air = {} -- [part] = a cube in the air
	local fall, fly, landed, give = W.Movers.Fall, W.Movers.Fly, W.Movers.Landed, W.Pool.Give
	W.Movers.Fall = function(o, ...) W.Air[o.P] = true return fall(o, ...) end
	W.Movers.Fly = function(o, ...) W.Air[o.P] = true return fly(o, ...) end
	W.Movers.Landed = function(rec, i, o, to) W.Air[o.P] = nil return landed(rec, i, o, to) end
	W.Pool.Give = function(o) W.Air[o.P] = nil return give(o) end
	W.Furniture = util.Kids.CastleFurniture and requireNode(util.Kids.CastleFurniture)
	if options.BakeFurniture then -- the real tool
		local e = table.clone(env)
		local storage = { Raw = rs.Raw, FindFirstChild = function(_, name) return rs:FindFirstChild(name) end }
		storage.Shared = { Clone = function() return { Util = util.Kids, Data = data.Kids, Destroy = function() end } end }
		e.game = { GetService = function(_, name) return name == "ReplicatedStorage" and storage or services[name] end }
		e.print = function(t) W.FurnitureReport = t end
		local co = coroutine.create(luau.load(fs.readFile("tools/castle/bake_furniture.luau"), { debugName = "bake_furniture", environment = e }))
		repeat
			local ok, why = coroutine.resume(co)
			if not ok then error("bake_furniture: " .. tostring(why)) end
			table.clear(tasks)
		until coroutine.status(co) == "dead"
		W.Unions, W.UnionMs, W.UnionTill, W.PieceUnions = 0, 0, 0, nil
	end

	local holder = newInstance("Folder")
	holder.Parent = workspace
	function W:Part(shape, style, seed, roof, cf, health, carry, ways, more) -- ways = { open sides, hatch, hole in the floor }, more = other attributes
		local n, cube = W.Data.Build.Shapes[shape].Cells, W.Data.Cube
		local size = Vector3.new(n[1] * cube, n[2] * cube, n[3] * cube)
		local m, box = newInstance("Model"), newInstance("Part")
		box.Raw.P.Size, box.Raw.P.CFrame = size, cf * CFrame.new(0, size.Y / 2, 0)
		m.Raw.P.PrimaryPart = box
		for k, v in pairs({ Shape = shape, Style = style, Seed = seed, Roof = roof, MaxHealth = 1000, Health = 1000 * (health or 1), Carry = carry, Open = ways and ways[1], Hatch = ways and ways[2], HatchBelow = ways and ways[3] }) do m.Raw.Attr[k] = v end
		for k, v in pairs(more or {}) do m.Raw.Attr[k] = v end
		tagged[m] = true
		m.Parent = holder
		return m
	end
	-- a whole castle as the server puts it up: rows = as Data.CastleParts.Samples -> its models, in that order
	function W:Castle(rows, styles)
		local U = util.Kids
		local Graph, Ways, Seams, Body = requireNode(U.CastleGraph), requireNode(U.CastleWays), requireNode(U.CastleSeams), requireNode(U.CastleBody)
		local list, open, models = {}, {}, {}
		for i, q in ipairs(rows) do list[i] = { Id = i, Shape = q[1], X = q[2], Z = q[3], Level = q[4] or 0, Turn = q[5] or 0, Roof = q[7] or "Battlements" } end
		for _, way in ipairs(rows.Open or {}) do open[way] = true end
		local ix = Graph.Index(list)
		local through = Ways.Of(ix, { Open = open })
		for i, q in ipairs(list) do
			local cf = Body.Cells(q)
			models[i] = self:Part(q.Shape, styles and styles[(i - 1) % #styles + 1] or rows[i][6] or "Stone", i, q.Roof, cf * CFrame.new(0, -6, 0), 1,
				nil, nil, Seams.Drawn(ix, through, i, nil, ix))
		end
		return models, list, ix, through
	end
	function W:Remove(m)
		m.Parent = nil
		tagged[m] = nil
	end
	W.Worst, W.Spent, W.Frames = 0, 0, 0
	function W:Frame(dt)
		dt = dt or 1 / 60
		W.Now += dt
		W.Began = os.clock()
		local due = {}
		for i = #tasks, 1, -1 do
			if tasks[i][1] <= W.Now then table.insert(due, 1, table.remove(tasks, i)) end
		end
		for _, t in ipairs(due) do resume(t[2]) end
		local t0 = os.clock()
		W.Heartbeat:Fire(dt)
		local t = os.clock() - t0
		W.Spent += t
		W.Frames += 1
		W.Worst = math.max(W.Worst, t)
	end
	function W:Run(seconds, each)
		for _ = 1, math.floor(seconds * 60 + 0.5) do
			W:Frame()
			if each then each() end
		end
	end
	function W:Idle() return not W.Heartbeat:Any() end
	W.Controller:Start()
	return W
end

------------------------------------------------------------------------------------------ what is on the screen
local AWAY = 6000
-- every box drawn near a castle part that stands upright (but cubes in the air: they may go through a wall), in the part's space, sorted into its cells:
-- { x, y, z, half sizes, color, cosine and sine of its turn }
local function boxesOf(W, rec)
	local cube, n = W.Data.Cube, rec.Plan.Cells
	local cells = {}
	local folder = W.Workspace:FindFirstChild("CastleCubes")
	if not folder then return cells end
	local up, own = rec.CF.UpVector, yawOf(rec.CF)
	for p in pairs(folder.Raw.Kids) do
		local cf = p.CFrame
		if cf and not W.Air[p] and p.Name ~= "RoomLight" and cf.Position.Y < AWAY and cf.UpVector:Dot(up) > 0.99999 then
			local at = rec.CF:PointToObjectSpace(cf.Position)
			if math.abs(at.X) < 20 and math.abs(at.Z) < 20 and math.abs(at.Y) < 40 then -- (a flag on a spire is high up)
				local yaw = yawOf(cf) - own
				local rc, rs = math.cos(yaw), math.sin(yaw)
				for _, b in ipairs(p.Boxes or { { 0, 0, 0, p.Size.X, p.Size.Y, p.Size.Z, p.Color } }) do
					local x, y, z = at.X + b[1] * rc + b[3] * rs, at.Y + b[2], at.Z + b[3] * rc - b[1] * rs
					local c, s = math.cos(yaw + (b[9] or 0)), math.sin(yaw + (b[9] or 0))
					local box = { x, y, z, b[4] / 2, b[5] / 2, b[6] / 2, b[7], c, s }
					local ex, ez = math.abs(c) * box[4] + math.abs(s) * box[6], math.abs(s) * box[4] + math.abs(c) * box[6]
					for cx = math.floor((x - ex) / cube + n[1] / 2), math.floor((x + ex) / cube + n[1] / 2) do
						for cy = math.floor((y - box[5]) / cube + n[2] / 2), math.floor((y + box[5]) / cube + n[2] / 2) do
							for cz = math.floor((z - ez) / cube + n[3] / 2), math.floor((z + ez) / cube + n[3] / 2) do
								local k = (cx + 8) + (cy + 8) * 64 + (cz + 8) * 4096
								local list = cells[k]
								if list then list[#list + 1] = box else cells[k] = { box } end
							end
						end
					end
				end
			end
		end
	end
	return cells
end

local WAYS = { { -1, 0, 0 }, { 1, 0, 0 }, { 0, -1, 0 }, { 0, 1, 0 }, { 0, 0, -1 }, { 0, 0, 1 } }
-- Each standing cube that can be seen: one box of its own colour with its face exactly where the cube's face is (in rough boxes:
-- any box round its middle). No cube that has gone is drawn. -> { missing, doubled, ghosts, rough = cubes in rough boxes }
local function look(W, m, colours)
	local rec = W.Recs[m]
	local cubes = rec.Cubes or W.Util.Fill(rec.Plan) -- (a whole part has none in memory)
	local cells, cube, n = boxesOf(W, rec), W.Data.Cube, cubes.Cells
	local found = { Missing = 0, Doubled = 0, Ghosts = 0, Rough = 0, Seen = 0 }
	local still = W.Movers.Count() == 0 and not rec.Leaving
	for other in pairs(still and rec.Cubes and W.Recs or {}) do -- (what fell into the place of a part that is gone isn't a ghost of it)
		if other ~= m and (other.PrimaryPart.CFrame.Position - m.PrimaryPart.CFrame.Position).Magnitude < 3 then still = false end
	end
	-- boxes round the point p (studs, in the part's space), of that colour, whose side that looks along `out` lies at `face`
	local function hits(px, py, pz, color, out, face, slack, yaw) -- yaw: only boxes turned like that (0 = along the part's sides)
		local c, e = 0, slack or 1e-4
		local cx, cy, cz = math.floor(px / cube + n[1] / 2), math.floor(py / cube + n[2] / 2), math.floor(pz / cube + n[3] / 2)
		for _, b in ipairs(cells[(cx + 8) + (cy + 8) * 64 + (cz + 8) * 4096] or {}) do
			local dx, dz = px - b[1], pz - b[3]
			if math.abs(b[2] - py) < b[5] + e and math.abs(dx * b[8] - dz * b[9]) < b[4] + e and math.abs(dx * b[9] + dz * b[8]) < b[6] + e
				and (not color or b[7] == color) and (not yaw or math.abs(math.sin(2 * (math.atan2(b[9], b[8]) - yaw))) < 1e-3) then
				local ok = true
				if out then
					local lx, lz = math.abs(out[1] * b[8] - out[3] * b[9]), math.abs(out[1] * b[9] + out[3] * b[8])
					local half = out[2] ~= 0 and b[5] or lx > lz and b[4] or b[6]
					ok = (out[2] ~= 0 or math.max(lx, lz) > 0.9999) and math.abs(b[1] * out[1] + b[2] * out[2] + b[3] * out[3] + half - face) < 2e-3
				end
				if ok then c += 1 end
			end
		end
		return c
	end
	-- the cells a raised grate is in now: seen through a hole in the wall before it, that is no ghost (and a bar that is gone
	-- would be in the middle of that wall)
	local slid = {}
	for i = 1, rec.Raised > 0 and still and cubes.N or 0 do
		local lift = cubes.Looks[cubes.Sections[cubes.SectionOf[cubes.Of[i]]].Look].Lift
		if lift and (not rec.Cubes or rec.Present[i]) then
			local y = cubes.Y[i] + math.min(rec.Raised, lift)
			for _, cy in ipairs({ math.floor(y), math.ceil(y) }) do slid[cubes.X[i] .. "," .. cy .. "," .. cubes.Z[i]] = true end
		end
	end
	local under = {} -- the sections whose old mesh lies under what a part that builds itself up has got since: the same stones twice
	for _, set in ipairs(rec.Rising and rec.Old or {}) do
		for k in pairs(set.In) do under[k] = true end
	end
	for i = 1, cubes.N do
		local s = cubes.Of[i]
		local st = cubes.Stones[s]
		local x, y, z, sx, sy, sz, yaw = W.Util.CubeFrame(cubes, i)
		local cx, cy, cz = cubes.X[i], cubes.Y[i], cubes.Z[i]
		local k = cubes.SectionOf[s]
		local l = cubes.Sections[k].Look
		if cubes.Looks[l].Lift then y += math.min(rec.Raised, cubes.Looks[l].Lift) * cube end
		if rec.Cubes and not rec.Present[i] then
			if still and not (rec.Raised > 0 and cubes.Looks[l].Lift) and not slid[cx .. "," .. cy .. "," .. cz] and hits(x, y, z, nil, nil, nil, nil, yaw or 0) > 0 then -- (a round tower's walls reach a little into its floor)
				found.Ghosts += 1
				found.Ghost = found.Ghost or ("%s at %d,%d,%d"):format(st.Role, cx, cy, cz)
			end
		elseif (not st.Hidden or rec.Shown[s]) and not rec.Crooked[i] then
			found.Seen += 1
			local whole = rec.Copy[l]
			if rec.One[i] == nil and ((whole and whole.Rough) or rec.Sec[k].Mode == "rough" or (st.Hidden and rec.Sec[k].Laid)) then
				found.Rough += 1
				if hits(x, y, z, nil, nil, nil, 0.1) == 0 then -- (rough boxes lie back at most 0.4)
					found.Missing += 1
					found.First = found.First or ("%s at %d,%d,%d (rough)"):format(st.Role, cx, cy, cz)
				end
			else
				local px, py, pz, out, face = x, y, z, nil, nil
				for w = 1, 6 do
					local d = WAYS[w]
					if st.Out // 2 ^ (w - 1) % 2 == 1 and not cubes.At(cx + d[1], cy + d[2], cz + d[3], st.F) then
						local half = (w <= 2 and sx or w <= 4 and sy or sz) / 2
						local c, t = math.cos(yaw or 0), math.sin(yaw or 0)
						out = { d[1] * c + d[3] * t, d[2], d[3] * c - d[1] * t }
						px, py, pz = x + out[1] * (half - 0.02), y + out[2] * (half - 0.02), z + out[3] * (half - 0.02)
						face = x * out[1] + y * out[2] + z * out[3] + half
						break
					end
				end
				local one = rec.One[i]
				-- (nothing of it shows and it is in a mesh: the mesh leaves out what is behind the mortar)
				local c = not out and (whole or under[k] or rec.Sec[k].Mode == "set" or rec.Sec[k].Mode == "mesh") and 1 or hits(px, py, pz, colours and not (one and one.Flash) and W.Util.StoneColor(cubes, s) or nil, out, face)
				if c == 0 then
					found.Missing += 1
					found.First = found.First or ("%s at %d,%d,%d%s (%s)"):format(st.Role, cx, cy, cz, st.F and " of grid " .. st.F or "", tostring(rec.Sec[k].Mode))
				elseif c > (under[k] and 2 or 1) then
					found.Doubled += 1
					found.Twice = found.Twice or ("%s at %d,%d,%d (%s%s)"):format(st.Role, cx, cy, cz, tostring(rec.Sec[k].Mode), one and ", a cube of its own" or "")
				end
			end
		end
	end
	return found
end
-- Is what this part should look like on the screen? (What there is no time for in a frame is drawn in the next ones, the
-- longest waiting first.)
local function done(rec)
	return not rec.More and not rec.Queued and not rec.New and not rec.Hungry and next(rec.DirtySec) == nil and next(rec.DirtyStone) == nil
		and (rec.Cubes ~= nil or rec.Model:GetAttribute("Health") == rec.Model:GetAttribute("MaxHealth"))
end
local PATIENCE = 60 -- seconds of the game
local longest = 0 -- the longest wait
local function right(W, m, label, colours)
	local t = 0
	while t < PATIENCE and not done(W.Recs[m]) do
		W:Frame()
		t += 1 / 60
	end
	longest = math.max(longest, t)
	check(done(W.Recs[m]), label .. ": still not drawn after " .. PATIENCE .. " s")
	local f = look(W, m, colours)
	check(f.Missing == 0, ("%s: %d standing cubes aren't drawn right, first %s"):format(label, f.Missing, tostring(f.First)))
	check(f.Doubled == 0, ("%s: %d cubes drawn twice, first %s"):format(label, f.Doubled, tostring(f.Twice)))
	check(f.Ghosts == 0, ("%s: %d cubes drawn that have gone, first %s"):format(label, f.Ghosts, tostring(f.Ghost)))
	local rec = W.Recs[m]
	check(rec.Rising or not rec.Old or #rec.Old == 0, label .. ": the mesh of what it was is still there")
	return f
end
local function drawn(W) -- parts on the screen
	local n = 0
	local folder = W.Workspace:FindFirstChild("CastleCubes")
	for p in pairs(folder and folder.Raw.Kids or {}) do
		if p.CFrame and p.CFrame.Position.Y < AWAY and p.Transparency ~= 1 and p.ClassName ~= "Folder" then n += 1 end
	end
	return n
end
local function sunk(W) -- how deep the lowest loose cube lies in the ground (0 = the ground)
	local low = 0
	local folder = W.Workspace:FindFirstChild("CastleCubes")
	for p in pairs(folder and folder.Raw.Kids or {}) do
		if p.CFrame and p.Size and not p.Boxes then low = math.min(low, p.CFrame.Position.Y - math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2) end
	end
	return low
end
local function clean(W, label)
	check((W.Twice or 0) == 0, label .. ": " .. tostring(W.Twice) .. " parts moved twice in one frame")
	check((W.DeadMoves or 0) == 0, label .. ": destroyed parts moved")
end
local function hurt(m, share, k)
	local size = m.PrimaryPart.Size
	m:SetAttribute("LastHit", Vector3.new(({ -2, 1.5, -0.6, 2.6 })[(k or 0) % 4 + 1], -1.5, -size.Z / 2))
	m:SetAttribute("Health", 1000 * share)
end
local function until_(W, most, fn) -- runs until fn() or `most` seconds; -> seconds
	local t = 0
	while t < most and not fn() do
		W:Frame()
		t += 1 / 60
	end
	return t
end
local function atRest(W) local s = W.Controller.Stats() return s.LooksWaiting == 0 and s.SetsWaiting == 0 and W:Idle() end

------------------------------------------------------------------------------------------ 1. one part, all the way
local ABOVE = "-9,6,-9,9,18,9" -- the box of a room that stands on a room
local ABOVE_BOX = { { Min = Vector3.new(-9, 6, -9), Max = Vector3.new(9, 18, 9) } }
local WAYS_TO_DRAW = {
	{ Name = "baked", Baked = true }, { Name = "merged here", Level = 10 }, { Name = "boxes", NoUnion = true },
}
for _, how in ipairs(WAYS_TO_DRAW) do
	for _, case in ipairs({ { "Wall", "Stone", "Battlements" }, { "Room", "Timber", "Pointed", nil, { "", false, true } }, { "Room", "Sandstone", "Flat", ABOVE, { "1,2,4", true, false } },
		{ "SlantWall", "Marble", "Battlements" }, { "Gate", "Stone", "Battlements" }, { "TowerRound", "Timber", "Pointed" }, { "TowerSquare", "Sandstone", "Battlements" },
		{ "Bridge", "Marble", "Battlements" }, { "Stairs", "Timber", "Battlements" } }) do
		if not mine() then continue end
		how.Styles = ('{ "%s" }'):format(case[2])
		local W = world(how)
		if how.Baked and case[1] == "Wall" then
			print(W.Report:match("[^\n]*looks:[^\n]*"))
			check(W.Report:find("all baked") ~= nil, "the bake tool isn't done: " .. W.Report:sub(-200))
			local none = 0
			for f in pairs(W.Storage:FindFirstChild("CastleLooks").Raw.Kids) do if not f:FindFirstChild("Whole") then none += 1 end end
			check(none == 0, none .. " baked looks without a whole mesh")
		end
		local label = how.Name .. ", " .. case[1] .. " " .. case[2] .. " " .. case[3] .. (case[5] and " open " .. case[5][1] or "")
		local m = W:Part(case[1], case[2], 1, case[3], CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 1, case[4], case[5])
		until_(W, 1, function() return W.Recs[m] ~= nil and not W.Recs[m].More end)
		right(W, m, label .. ", just there", true)
		until_(W, 20, function() return atRest(W) end)
		local s = W.Controller.Stats()
		local rec = W.Recs[m]
		check(rec.Cubes == nil, label .. ": its cubes are in memory while it is whole")
		local cubes = W.Util.Fill(rec.Plan)
		local f = right(W, m, label .. ", whole", true)
		check((f.Rough > 0) == (how.NoUnion == true), label .. ": " .. f.Rough .. " cubes in rough boxes")
		check(W:Idle(), label .. ": still running while nothing changes")
		if how.Baked then
			check((W.Unions or 0) == 0, label .. ": merges although it is baked")
			check(s.Merged <= 40 and s.Merged == drawn(W), ("%s: %d copies, %d parts drawn"):format(label, s.Merged, drawn(W)))
		end
		local whole = { s.Merged, s.Blocks, drawn(W) }
		local writes = W.Writes
		W:Run(1)
		check(W.Writes == writes, label .. ": writes while nothing changes")

		-- crumble over 6 s: what stands follows the health
		local last = W.Util.Order(cubes, {}, case[4] and ABOVE_BOX or {}).Last
		local gapWorst, low, single, stood = 0, 0, 0, {}
		for step = 1, 30 do
			local share = 1 - 0.99 * step / 30
			hurt(m, share, step // 3)
			W:Run(0.2, function()
				low = math.min(low, sunk(W))
				single = math.max(single, W.Controller.Stats().Singles)
			end)
			local want = W.Util.Count(cubes.N, last, share)
			gapWorst = math.max(gapWorst, math.abs(rec.Count - want))
			check(rec.Count >= want and rec.Count - want <= cubes.N * 0.08, ("%s: %d cubes stand at %d%%, want %d"):format(label, rec.Count, share * 100, want))
			if step % 5 == 0 then right(W, m, ("%s at %d%%"):format(label, share * 100), true) end
			if step % 10 == 0 then
				local n = 0
				for _ in pairs(rec.Present) do n += 1 end
				check(n == rec.Count, label .. ": the count is off by " .. (n - rec.Count))
			end
		end
		W:Run(3)
		check(low > -0.05, ("%s: loose cubes sink %.2f studs into the ground"):format(label, -low))
		check(rec.Count == last, ("%s: %d cubes left at 1%%, want the last %d"):format(label, rec.Count, last))
		right(W, m, label .. " at 1%", true)
		check(W:Idle(), label .. ": still running during the hold")
		m:SetAttribute("Health", 0)
		W:Run(2.6)
		check(drawn(W) == 0, label .. ": " .. drawn(W) .. " parts left when it is gone")
		check(W:Idle(), label .. ": still running when it is gone")
		-- back up
		m:SetAttribute("Health", 1000)
		W:Run(1.4)
		check(rec.Count > cubes.N * 0.1 and rec.Count < cubes.N * 0.85, label .. ": " .. rec.Count .. " of " .. cubes.N .. " after 1.4 s of building")
		right(W, m, label .. ", half built", true)
		local t = 1.4 + until_(W, 6, function() return rec.Count == cubes.N end)
		check(t > 2.4 and t < 3.8, ("%s: whole again after %.1f s"):format(label, t))
		W:Run(2)
		right(W, m, label .. ", whole again", true)
		s = W.Controller.Stats()
		check(s.Merged == whole[1] and s.Blocks == whole[2] and drawn(W) == whole[3], label .. ": not drawn as before")
		check(s.Singles == 0 and s.Split == 0 and s.Moving == 0 and s.Used == s.Blocks, label .. ": the pool is short of " .. s.Used)
		check(W:Idle(), label .. ": still running when whole again")
		clean(W, label)
		W:Run(W.Data.Pool.TrimAfter + 1) -- the pool shrinks once it has been quiet for a while, and its cubes are forgotten
		check(rec.Cubes == nil, label .. ": its cubes are still in memory")
		check(W.Controller.Stats().Free <= W.Data.Pool.Keep, label .. ": the pool keeps " .. W.Controller.Stats().Free)
		print(("%-46s %d cubes, whole in %d parts; last %d; at most %d parts in broken sections, off by at most %d; whole again in %.1f s"):format(
			label, cubes.N, whole[3], last, single, gapWorst, t))
	end
end

------------------------------------------------------------------------------------------ 2. meshes that come late or never
if mine() then
	-- hit while its sections are still being merged: rough boxes until they are all there, then stones, right all the time
	local W = world({ Level = 10 })
	local m = W:Part("Room", "Stone", 1, "Battlements", CFrame.new(0, 0, 0))
	W:Run(0.1)
	hurt(m, 0.7, 1)
	W:Run(0.1)
	check(W.Controller.Stats().LooksWaiting > 0, "late: the meshes are there already")
	check(W.Controller.Stats().Blocks > 0, "late: not in rough boxes")
	right(W, m, "late: broken before the meshes", true)
	until_(W, 20, function() return atRest(W) end)
	local f = right(W, m, "late: once they are there", true)
	check(f.Rough == 0 and W.Controller.Stats().Blocks == 0, "late: " .. f.Rough .. " cubes still in rough boxes")
	-- one look can't be merged: it stays in rough boxes all over, the others are meshes. Later on now and then a section or what is
	-- left of a broken one
	local V = world({ Level = 10, FailUnion = function(n) return n == 5 or n > 20 and n % 4 == 0 end })
	local v = V:Part("Room", "Stone", 1, "Battlements", CFrame.new(0, 0, 0))
	until_(V, 20, function() return atRest(V) end)
	local s = V.Controller.Stats()
	local names = {}
	for _, own in ipairs(V.Recs[v].Plan.Looks) do names[own.Name] = true end
	local different = 0
	for _ in pairs(names) do different += 1 end
	check(s.LooksFailed == 1 and s.LooksReady >= different - 1 and V.Warned ~= nil, "one failed: " .. s.LooksFailed .. " failed, " .. s.LooksReady .. " ready of " .. different)
	f = right(V, v, "one failed", true)
	check(f.Rough < 2500 and s.Merged > 0, "one failed: " .. f.Rough .. " cubes in rough boxes")
	for step = 1, 12 do hurt(v, 1 - step / 14, step) V:Run(0.3) if step % 4 == 0 then right(V, v, "one failed, breaking", true) end end
	V:Run(4)
	right(V, v, "one failed, quiet", true)
	check(V.Controller.Stats().LooksFailed > 1, "one failed: nothing else did")
	clean(W, "late")
	clean(V, "one failed")
	-- one of the baked looks is missing: merged here, and only that one
	local U = world({ Baked = true, Level = 10, Styles = '{ "Stone" }' })
	local looks = U.Storage:FindFirstChild("CastleLooks")
	local wall, room = U:Part("Wall", "Stone", 1, "Battlements", CFrame.new(0, 0, 0)), U:Part("Room", "Stone", 1, "Flat", CFrame.new(30, 0, 0))
	looks:FindFirstChild("WallFF_Stone_1"):FindFirstChild("Whole"):Destroy()
	until_(U, 20, function() return atRest(U) end)
	check(U.Unions > 1 and U.Unions < 12 and not U.Warned, "a piece missing: " .. U.Unions .. " merges")
	hurt(wall, 0.8, 1)
	hurt(room, 0.8, 1)
	U:Run(2)
	right(U, wall, "a piece missing", true)
	right(U, room, "all there", true)
	-- they were made from another version of the maths: none is used, and the Output says so
	local O = world({ Baked = true, Level = 10, Styles = '{ "Stone" }' })
	O.Storage:FindFirstChild("CastleLooks"):SetAttribute("Version", -1)
	wall = O:Part("Wall", "Stone", 1, "Battlements", CFrame.new(0, 0, 0))
	until_(O, 20, function() return atRest(O) end)
	check(O.Warned and O.Warned:find("out of date") ~= nil and O.Unions > 4, "out of date: no word about it, " .. O.Unions .. " merges")
	right(O, wall, "out of date", true)
	-- (the sections of a part that is hit are merged here)
	local Q = world({ Baked = true, Level = 10, Styles = '{ "Stone" }' })
	wall, room = Q:Part("Wall", "Stone", 1, "Battlements", CFrame.new(0, 0, 0)), Q:Part("TowerRound", "Stone", 1, "Pointed", CFrame.new(30, 0, 0))
	Q:Run(0.4)
	check(Q.Controller.Stats().Blocks == 0, "wholes only: rough boxes")
	hurt(room, 0.9, 1)
	until_(Q, 5, function() return Q.Recs[room].Cubes ~= nil end)
	Q:Run(0.4)
	right(Q, room, "wholes only, hit", true)
	local first = Q.Controller.Stats().Singles
	until_(Q, 20, function() return atRest(Q) end)
	right(Q, room, "wholes only, sections there", true)
	check(Q.Controller.Stats().Singles < first * 0.6, "wholes only: " .. first .. " parts in stones, then " .. Q.Controller.Stats().Singles)
	clean(U, "a piece missing")
	clean(O, "out of date")
	clean(Q, "wholes only")
	print("meshes that come late, fail, are out of date or missing: done")
end

------------------------------------------------------------------------------------------ 3. first seen damaged; removed; turned round
if mine() then
	local W = world({ Baked = true, Styles = '{ "Stone", "Marble" }' })
	local a = W:Part("Wall", "Marble", 1, "Battlements", CFrame.new(0, 0, 0), 0.5)
	local b = W:Part("Room", "Marble", 1, "Flat", CFrame.new(30, 0, 0), 0)
	W:Run(0.6)
	check(W.Movers.Count() == 0, "first seen damaged: cubes fly")
	local cubes = W.Recs[a].Cubes
	check(W.Recs[a].Count == W.Util.Count(cubes.N, cubes.Stay, 0.5) and W.Recs[b].Count == 0, "first seen damaged: " .. W.Recs[a].Count .. " cubes")
	right(W, a, "first seen damaged", true)
	W:Run(2)
	check(W.Movers.Count() == 0 and W:Idle(), "first seen damaged: not at rest")
	-- removed in the middle of crumbling and of building
	local c = W:Part("Wall", "Marble", 1, "Battlements", CFrame.new(60, 0, 0), 1)
	local d = W:Part("Room", "Timber", 2, "Pointed", CFrame.new(0, 0, 40), 0.4)
	W:Run(1)
	hurt(c, 0.6, 1)
	W:Run(0.35)
	check(W.Movers.Count() > 0, "removed: nothing was flying")
	W:Remove(c)
	W:Run(0.1)
	check(next(boxesOf(W, W.Recs[c])) == nil or W.Movers.Count() > 0, "removed: its cubes still stand")
	d:SetAttribute("Health", 1000)
	W:Run(0.8)
	W:Remove(d)
	W:Remove(a)
	W:Remove(b)
	W:Run(3)
	local s = W.Controller.Stats()
	check(s.Parts == 0 and s.Used == 0 and s.Moving == 0 and s.Split == 0 and s.Singles == 0 and s.Blocks == 0 and s.Merged == 0,
		("removed: %d pooled parts and %d copies still out"):format(s.Used, s.Merged))
	check(W:Idle(), "removed: still running")
	-- removed before it was ever drawn, while its look is worked out: the next one still gets its own look
	local g = W:Part("Room", "Sandstone", 2, "Pointed", CFrame.new(0, 0, 0))
	local h = W:Part("Wall", "Timber", 2, "Battlements", CFrame.new(30, 0, 0))
	W:Frame()
	W:Remove(g)
	W:Run(1)
	check(W.Recs[h] and W.Recs[h].Plan.Style == "Timber" and W.Recs[h].Plan.Shape == "Wall", "removed while its look was worked out: the next one has the wrong look")
	W:Remove(h)
	-- health that turns round while it builds, again and again
	local e = W:Part("Room", "Stone", 1, "Pointed", CFrame.new(0, 0, 0), 1)
	W:Run(1)
	math.randomseed(5)
	for k = 1, 60 do
		if math.random() < 0.6 then hurt(e, math.random() * 0.9, k) else e:SetAttribute("Health", 1000 * math.random()) end
		W:Run(math.random() * 0.7)
		if k % 3 == 0 then right(W, e, "turned round " .. k, true) end
	end
	-- health back just when cubes are picked but haven't gone yet: they stay, none falls out of a whole wall
	for k = 1, 12 do
		e:SetAttribute("Health", 1000)
		until_(W, 8, function() return atRest(W) and W.Movers.Count() == 0 end)
		hurt(e, 0.9 - k * 0.02, k)
		until_(W, 1, function() return W.Recs[e].Leaving ~= nil end)
		local picked, there = #(W.Recs[e].Leaving or {}), W.Recs[e].Count
		e:SetAttribute("Health", 1000)
		until_(W, 0.5, function() return W.Recs[e].Leaving == nil end)
		check(picked > 0 and W.Recs[e].Count >= there + picked, ("back in time %d: %d picked, %d of them stay"):format(k, picked, W.Recs[e].Count - there))
		right(W, e, "back in time " .. k, true)
	end
	hurt(e, 0.4, 1)
	W:Run(4)
	local rec = W.Recs[e]
	local want = W.Util.Count(rec.N, rec.Cubes.Stay, 0.4)
	check(rec.Count == want, ("turned round: %d cubes at 40%%, want %d"):format(rec.Count, want))
	right(W, e, "turned round, at rest", true)
	-- moved while damaged, another style, off screen, the three ways to draw
	e.PrimaryPart.CFrame = CFrame.new(20, 6, 5)
	W:Run(0.6)
	check(W.Recs[e].Count == want, "moved: " .. W.Recs[e].Count .. " cubes")
	right(W, e, "moved", true)
	e:SetAttribute("Style", "Marble")
	W:Run(0.6)
	check(W.Recs[e].Plan.Style == "Marble", "another style: it is still " .. W.Recs[e].Plan.Style)
	right(W, e, "another style", true)
	W.OnScreen = false
	W.Camera.CFrame = CFrame.new(0, 12, 120)
	e:SetAttribute("Health", 0)
	W:Run(1)
	check(W.Movers.Count() == 0, "off screen: cubes fly")
	e:SetAttribute("Health", 1000)
	W:Run(5)
	right(W, e, "off screen, whole again", true)
	s = W.Controller.Stats()
	local copies = s.Merged
	check(copies > 9 and copies < 30, "off screen: " .. copies .. " copies")
	check(W.Test.Merged():find("merged on this machine") ~= nil and W.Workspace:GetAttribute("CubeBake") == "Merge", "the switch: not merged here")
	until_(W, 20, function() return atRest(W) end)
	s = W.Controller.Stats()
	check(s.Merged >= copies and s.Blocks == 0, "the switch: " .. s.Merged .. " copies, " .. s.Blocks .. " boxes when merged here")
	right(W, e, "the switch, merged here", true)
	check(W.Test.Merged():find("plain boxes") ~= nil and W.Workspace:GetAttribute("CubeBake") == "Boxes", "the switch: not boxes")
	W:Run(1)
	s = W.Controller.Stats()
	check(s.Merged == 0 and s.Blocks > 100, "the switch: " .. s.Merged .. " copies left in boxes")
	right(W, e, "the switch, boxes", true)
	check(W.Test.Merged():find("baked") ~= nil and W.Workspace:GetAttribute("CubeBake") == nil, "the switch: not back to baked")
	W:Run(1)
	s = W.Controller.Stats()
	check(s.Merged == copies and s.Blocks == 0 and s.Used == 0, "the switch: not as before")
	right(W, e, "the switch, baked again", true)
	W:Remove(e)
	W:Run(0.2)
	-- it carries something and is hit when half of it is back: it builds up to its last rows and all four posts
	W.OnScreen = true
	W.Camera.CFrame = CFrame.new(0, 12, 30)
	local f = W:Part("Room", "Stone", 1, "Flat", CFrame.new(0, 0, 0), 1, ABOVE)
	W:Run(1)
	hurt(f, 0, 1)
	W:Run(3)
	f:SetAttribute("Health", 1000)
	W:Run(1.4)
	hurt(f, 0.01, 2)
	W:Run(4)
	local stay = W.Util.Order(W.Recs[f].Cubes, {}, ABOVE_BOX).Last
	check(W.Recs[f].Count == stay, "hit half built, with something on top: " .. W.Recs[f].Count .. " stand, want the last " .. stay)
	W:Remove(f)
	W:Run(3)
	-- far away what is left becomes a mesh with every hit. A section that is one box needs no merge and is
	-- done at once (here all of them are), and the part must not wait for it then
	W.Swift = true
	W.Camera.CFrame = CFrame.new(0, 12, 260)
	f = W:Part("TowerRound", "Stone", 3, "Flat", CFrame.new(0, 0, 0), 0.6)
	W:Run(1)
	local was = W.Controller.Stats().Merges
	for k = 1, 16 do
		hurt(f, 0.6 - k * 0.02, k)
		W:Run(0.7)
		right(W, f, "far away, hit " .. k, true)
	end
	check(W.Recs[f].Dull and W.Controller.Stats().Merges > was + 16, ("far away: %d merges"):format(W.Controller.Stats().Merges - was))
	W:Remove(f)
	W.Swift = nil
	W.Camera.CFrame = CFrame.new(0, 12, 30)
	W:Run(3)
	-- What is left of a broken part is merged when it is quiet, whatever comes in between: the merge is overtaken by a change, before
	-- or after the part is looked at again, or the part is still being drawn when its turn comes (loose cubes lay there for good)
	f = W:Part("TowerRound", "Stone", 3, "Flat", CFrame.new(0, 0, 0), 0.9)
	W:Run(3)
	local r = W.Recs[f]
	local function wakeUp() -- (the way a mesh that is ready does)
		for l, own in ipairs(r.Plan.Looks) do if r.Copy[l] == nil then W.Bake.Ready(own.Name) end end
	end
	local function loose()
		local n = 0
		for _, list in pairs(r.Stone) do n += #list end
		return n
	end
	local function calmAgain(what, share, disturb)
		hurt(f, share, 2)
		local before = disturb()
		W:Run(6)
		check(loose() < 30 and next(r.Jobs) == nil, ("%s: %d loose parts are never merged"):format(what, loose()))
		check(not before or before >= 30, ("%s: only %d parts were loose, that shows nothing"):format(what, before or 0))
	end
	local function overtake(job) for k in pairs(job.In) do r.Ver[k] += 1 r.DirtySec[k] = true end end
	local function quiet() -- until it is at rest, and its last merge still to come
		until_(W, 10, function() return r.SetMark == r.Mark and next(r.Jobs) == nil end)
		return loose()
	end
	calmAgain("left alone", 0.8, function() end)
	calmAgain("merges are overtaken before they begin", 0.7, function()
		local n, set, at, lost = quiet(), W.Bake.Set, nil, 0
		W.Bake.Set = function(job)
			at = at or W.Now
			if W.Now < at + 0.01 then -- (all that are asked for at once)
				local boxes = job.Boxes
				job.Boxes = function(pause)
					lost += 1
					overtake(job)
					return boxes(pause)
				end
			end
			return set(job)
		end
		W:Run(3)
		W.Bake.Set = set
		check(lost > 0, "merges are overtaken before they begin: there were none")
		return n
	end)
	calmAgain("merges are overtaken, then the part is looked at", 0.6, function()
		until_(W, 10, function() return r.SetMark == r.Mark and next(r.Jobs) ~= nil end)
		local n = loose()
		for job in pairs(r.Jobs) do overtake(job) end
		wakeUp()
		return n
	end)
	calmAgain("still being drawn when its turn comes", 0.5, function()
		local n, q = quiet(), W.Data.Quality[W.Controller.Stats().Quality]
		local setup = q.Setup
		W.Draw.Ready(r)
		r.SetMark, r.More, r.DirtyStone[next(r.Stone)], q.Setup = r.Mark, true, true, 0 -- (no room to draw the last of it)
		W:Run(W.Data.Break.Quiet + 0.5)
		q.Setup = setup
		return n
	end)
	W:Remove(f)
	-- a cube called back in the middle of its flight falls from where it is, one that hasn't left just goes
	local P, M, rec2 = W.Pool, W.Movers, {}
	local lost = 0
	local wasLost = M.Lost
	M.Lost = function() lost += 1 end
	local used = P.Used
	local o, late = P.Take(0.7, 0.7, 0.7, roblox.Color3.new(1, 1, 1)), P.Take(0.7, 0.7, 0.7, roblox.Color3.new(1, 1, 1))
	M.Fly(o, 0, -0.4, 0, CFrame.new(6, 8, 0), 0, rec2, 1)
	M.Fly(late, 0, -0.4, 0, CFrame.new(6, 8, 0), 1, rec2, 2)
	for _ = 1, 12 do M.Step(1 / 60) P.Flush() end
	local before = o.P.CFrame.Position
	check(M.Recall(rec2, 2) == 2 and lost == 2, "called back: " .. lost .. " of 2")
	M.Step(1 / 60)
	P.Flush()
	check((o.P.CFrame.Position - before).Magnitude < 0.2, ("called back: it jumps %.2f studs"):format((o.P.CFrame.Position - before).Magnitude))
	check(late.P.CFrame.Position.Y > AWAY and M.Count() == 1, "called back before it left: it shows")
	local lowest = 99
	for _ = 1, 120 do
		M.Step(1 / 60)
		P.Flush()
		lowest = math.min(lowest, o.P.CFrame.Position.Y - o.P.Size.Y / 2)
	end
	check(lowest > -0.05 and M.Count() == 0 and P.Used == used, ("called back: lowest %.2f, %d parts out"):format(lowest, P.Used - used))
	M.Lost = wasLost
	clean(W, "the odd cases")
	print("first seen damaged, removed, turned round, moved, restyled, off screen, the switch: done")
end

------------------------------------------------------------------------------------------ 4. sixty parts, five breaking
-- Parts on the screen (what flies counted) with a third of the sixty half broken, at most: while six of them are being hit, and
-- at rest; not where nothing can be merged
local AIM = { High = { 2500, 900 }, Normal = { 2000, 900 }, Phone = { 1100, 800 }, Low = { 800, 700 } }
-- Seconds a part that builds itself up shows nothing new at most, when all that is broken does so at once
local GROWS = { High = 0.8, Normal = 0.8, Phone = 1.2, Low = 1.5 }
for _, q in ipairs({
	{ "High", { Level = 10, Baked = true } }, { "Normal", { Baked = true } }, { "Low", { LowFx = true, Baked = true } }, { "Phone", { Phone = true, Baked = true } },
	{ "Normal", {}, "merged here" }, { "Normal", { NoUnion = true }, "boxes" }, { "Phone", { Phone = true, NoUnion = true }, "boxes" },
	{ "Phone", { Phone = true, NoUnion = true, Slow = 5 }, "boxes, slow" }, { "Normal", { Baked = true, Slow = 5 }, "baked, slow" },
}) do
	if not mine() then continue end
	q[2].Styles = '{ "Stone", "Marble", "Timber" }'
	local W = world(q[2])
	local label = q[1] .. ", " .. (q[3] or "baked")
	local breaking, all = {}, {}
	W.Workspace:SetAttribute("CubeTest", "sim")
	all = W:Castle(W.Data.Samples.Summit)
	for k = 1, 5 do breaking[k] = all[({ 4, 3, 5, 1, 29 })[k]] end -- the gate, a tower on either side, a round one, a room of the palace
	local most = { Singles = 0, Moving = 0, Split = 0, Blocks = 0, Used = 0, All = 0 }
	local function watch()
		local s = W.Controller.Stats()
		s.All = s.Merged + s.Blocks + s.Singles + s.Moving
		for k in pairs(most) do most[k] = math.max(most[k], s[k]) end
	end
	-- how long a part that is hit shows nothing of it at most
	local owed, behind = {}, 0
	-- [rec] = { when one that builds itself up last showed more of itself, how much, has it begun }; the longest that took once it
	-- had begun; the longest until it did; the longest that nothing of the castle grew
	local grows, stood, began, still, grewAt = {}, 0, 0, 0, 0
	local show = W.Draw.Show
	W.Draw.Show = function(rec)
		local own = grows[rec]
		if own and rec.Count > own[2] then
			if own[3] then stood = math.max(stood, W.Now - own[1]) else began = math.max(began, W.Now - own[1]) end
			still, grewAt = math.max(still, W.Now - grewAt), W.Now
			grows[rec] = rec.Count < rec.N and { W.Now, rec.Count, true } or nil
		end
		if owed[rec] then behind = math.max(behind, W.Now - owed[rec]) end
		owed[rec] = nil
		return show(rec)
	end
	local function hit(m, share, k)
		hurt(m, share, k)
		owed[W.Recs[m]] = owed[W.Recs[m]] or W.Now
	end
	-- until the controller has nothing left to do and nothing flies (on a slow machine that takes longer, but it always comes)
	local function settled(what, least)
		W:Run(least, watch)
		local t = until_(W, PATIENCE * 4, function() watch() local s = W.Controller.Stats() return s.Busy == 0 and s.Moving == 0 and s.LooksWaiting == 0 end)
		local s = W.Controller.Stats()
		check(s.Busy == 0 and s.Moving == 0, ("%s, %s: after %d s %d parts still change, %d cubes in the air"):format(label, what, t, s.Busy, s.Moving))
		return t
	end
	local ready = settled("set up", 0.1)
	until_(W, 90, function() return W.Controller.Stats().SetsWaiting == 0 end)
	W:Run(1)
	local setup = { W.Worst * 1000, ready }
	local quiet = W.Controller.Stats()
	local cap = W.Data.Quality[q[1]]
	check(quiet.Quality == q[1], "quality is " .. quiet.Quality .. ", want " .. q[1])
	local cubesOf = 0
	for _, m in ipairs(all) do cubesOf += W.Recs[m].N end
	W.Worst, W.Spent, W.Frames, W.Writes, W.Moves, W.MaxMoves = 0, 0, 0, 0, 0, 0
	for k in pairs(most) do most[k] = 0 end
	for s = 1, 30 do
		for i, m in ipairs(breaking) do hurt(m, 1 - 0.99 * s / 30, s // 3 + i) end
		W:Run(0.2, watch)
		if s % 10 == 0 then for i, m in ipairs(breaking) do right(W, m, label .. ", breaking part " .. i, true) end end
	end
	W:Run(3, watch)
	for _, m in ipairs(breaking) do m:SetAttribute("Health", 0) end
	W:Run(2, watch)
	for _, m in ipairs(breaking) do m:SetAttribute("Health", 1000) end
	settled("five back up", 5)
	local frames, writes, worst, avg, moves = W.Frames, W.Writes, W.Worst, W.Spent / W.Frames, W.Moves
	check(most.Moving <= cap.Moving, label .. ": " .. most.Moving .. " cubes in the air")
	check(most.Singles <= cap.Singles * W.Data.Break.Rising * 1.05, label .. ": " .. most.Singles .. " parts in broken sections, the cap is " .. cap.Singles)
	local s = W.Controller.Stats()
	check(s.Blocks == quiet.Blocks and s.Merged == quiet.Merged and s.Singles == 0 and s.Used == quiet.Used, label .. ": not back as it was")
	print(("60 parts, %s: ready after %.1f s (worst frame %.1f ms); at rest %d copies + %d boxes; at most %d parts in broken sections of %d, %d in the air, %d pooled parts out; %.2f ms a frame (worst %.1f), %.0f moves and %.0f writes a frame, at most %d moves"):format(
		label, setup[2], setup[1], quiet.Merged, quiet.Blocks, most.Singles, most.Split, most.Moving, most.Used, avg * 1000, worst * 1000, moves / frames, writes / frames, W.MaxMoves))
	check(#W.Lines >= 15, label .. ": the meter printed " .. #W.Lines .. " lines")
	if q[1] == "Normal" and not q[3] then print("  " .. W.Lines[#W.Lines - 8]) end
	-- a third of them half broken, bit by bit: what a hard wave looks like
	for k in pairs(most) do most[k] = 0 end
	W.Worst, W.Spent, W.Frames, W.Writes, W.Moves, W.MaxMoves = 0, 0, 0, 0, 0, 0
	for t = 1, 20 do
		for i = 3, 60, 3 do hit(all[i], 1 - 0.5 * t / 20, t // 3 + i) end
		W:Run(0.2, watch)
	end
	check(most.Singles <= cap.Singles * 1.05, label .. ", a third is hit: " .. most.Singles .. " parts in broken sections, the cap is " .. cap.Singles)
	local during, wait = most.All, behind
	W:Run(2, watch)
	settled("a third half broken", 0.1)
	local calm = until_(W, 90, function() return W.Controller.Stats().SetsWaiting == 0 end)
	W:Run(2)
	s = W.Controller.Stats()
	local rest = s.Merged + s.Blocks + s.Singles
	print(("  a third half broken (%d cubes in all), all twenty hit for 4 s: at most %d parts, %d in the air, each shows a change every %.1f s or sooner; %.0f moves and %.0f writes a frame, at most %d moves"):format(
		cubesOf, during, most.Moving, wait, W.Moves / W.Frames, W.Writes / W.Frames, W.MaxMoves))
	print(("  at rest, %.1f s later: %d copies (%d of what is left of broken ones) + %d boxes + %d parts in broken sections = %d parts; %d merges so far"):format(
		calm, s.Merged, s.Sets, s.Blocks, s.Singles, rest, s.Merges))
	local aim = AIM[q[1]]
	local plus = q[2].Baked and 0 or 300 -- (merged on this machine, a whole look is in more pieces than baked)
	if not q[2].NoUnion then check(rest <= aim[2] + plus, ("%s, a third half broken, at rest: %d parts, the aim is %d"):format(label, rest, aim[2] + plus)) end
	for k in pairs(most) do most[k] = 0 end
	W.Worst, W.Spent, W.Frames, W.Writes, W.Moves, behind = 0, 0, 0, 0, 0, 0
	table.clear(owed)
	local sum, n = 0, 0
	for t = 1, 40 do
		for k = 1, 6 do hit(all[k * 3], 0.5 - 0.4 * t / 40, t // 5 + k) end
		W:Run(0.25, function()
			watch()
			local now = W.Controller.Stats()
			sum, n = sum + now.Merged + now.Blocks + now.Singles + now.Moving, n + 1
		end)
	end
	print(("  six of these are hit: %.0f parts, at most %d; each shows a change every %.1f s or sooner; %.0f moves and %.0f writes, %.2f ms a frame"):format(
		sum / n, most.All, behind, W.Moves / W.Frames, W.Writes / W.Frames, W.Spent / W.Frames * 1000))
	if not q[2].NoUnion then check(most.All <= aim[1] + plus, ("%s, six hit: %d parts, the aim is %d"):format(label, most.All, aim[1] + plus)) end
	check(most.Singles <= cap.Singles * 1.05, label .. ", six hit: " .. most.Singles .. " parts in broken sections, the cap is " .. cap.Singles)
	W:Run(1)
	settled("six more broken", 0.1)
	for k = 3, 60, 9 do right(W, all[k], label .. ", a third half broken " .. k, true) end
	-- the wave is over: all that is broken builds itself up at once, and one sees every part of it grow
	most.Singles, most.All = 0, 0
	local merged = W.Controller.Stats().Merges
	for k = 3, 60, 3 do
		all[k]:SetAttribute("Health", 1000)
		grows[W.Recs[all[k]]] = { W.Now, W.Recs[all[k]].Count }
	end
	grewAt = W.Now
	W.Worst, W.Spent, W.Frames = 0, 0, 0
	local up = until_(W, 30, function() watch() return next(grows) == nil end)
	print(("  the wave is over, twenty build themselves up: whole after %.1f s; the last begins after %.1f s, from then on each shows more of itself every %.1f s or sooner, and something of the castle every %.1f s; at most %d parts, %d of them in broken sections; %d merges, %.2f ms a frame"):format(
		up, began, stood, still, most.All, most.Singles, W.Controller.Stats().Merges - merged, W.Spent / W.Frames * 1000))
	local times = q[2].Slow and 3 or 1
	check(stood <= GROWS[q[1]] * times, ("%s, twenty build themselves up: one stands still for %.1f s"):format(label, stood))
	check(still <= 0.5 * times and began <= 2.5 * times and up <= 5 * times, ("%s, twenty build themselves up: nothing grows for %.1f s, the last begins after %.1f s, whole after %.1f s"):format(label, still, began, up))
	check(most.Singles <= cap.Singles * W.Data.Break.Rising * 1.05, label .. ", twenty build themselves up: " .. most.Singles .. " parts in broken sections")
	settled("twenty whole again", 0.1)
	-- all of them at once, straight to nothing and back: a lump, still in the caps
	most.Moving, most.Singles, most.Blocks = 0, 0, 0
	for i, m in ipairs(all) do hurt(m, 0, i) end
	local slow = settled("all gone", 4)
	check(drawn(W) == 0, label .. ": " .. drawn(W) .. " parts left when all are gone")
	for _, m in ipairs(all) do m:SetAttribute("Health", 1000) end
	W:Run(1.5, watch)
	-- half way they are told to stop: at rest everything is drawn exactly
	for _, m in ipairs(all) do m:SetAttribute("Health", 500) end
	slow = math.max(slow, settled("half back", 5))
	for k = 1, 60, 7 do right(W, all[k], label .. ", half back " .. k, true) end
	for _, m in ipairs(all) do m:SetAttribute("Health", 1000) end
	slow = math.max(slow, settled("all back up", 8))
	s = W.Controller.Stats()
	print(("  all 60 at once: at most %d parts in broken sections, %d rough boxes, %d in the air; behind by at most %.1f s"):format(most.Singles, most.Blocks - quiet.Blocks, most.Moving, slow))
	check(most.Moving <= cap.Moving and s.Blocks == quiet.Blocks and s.Merged == quiet.Merged and s.Used == quiet.Used,
		("%s: not back after all fell: %d air, blocks %d / %d, merged %d / %d, used %d / %d"):format(label, most.Moving, s.Blocks, quiet.Blocks, s.Merged, quiet.Merged, s.Used, quiet.Used))
	-- (what a break lays open is drawn whatever the cap says, or you would look into a hollow wall: with sixty parts at once that is some)
	check(most.Singles <= cap.Singles * W.Data.Break.Rising + 400, label .. ", all at once: " .. most.Singles .. " parts in broken sections")
	for _, m in ipairs(all) do W:Remove(m) end
	W.Workspace:SetAttribute("CubeTest", nil)
	W:Run(3)
	s = W.Controller.Stats()
	check(s.Used == 0 and s.Moving == 0 and s.Merged == 0, label .. ": the pool is short of " .. s.Used)
	check(W:Idle(), label .. ": still running after the clear")
	W:Run(W.Data.Pool.TrimAfter + 1)
	check(W.Controller.Stats().Made == 0, label .. ": parts kept after the clear")
	clean(W, label)
end

------------------------------------------------------------------------------------------ 4b. what one sees in between
-- On a machine 5 times slower a change takes many frames. Until it is ready the part must look as it did: none of what it is
-- drawn with goes, comes, moves or changes its colour, but for cubes that fall and cubes that land. Then all of it is there at
-- once: each standing cube is drawn once, none is missing (one would look through the wall), none is there twice (it would
-- flicker).
local function lying(W, m, loose, one) -- everything drawn at this part that isn't in the air or a cube of its own: [part] = { cframe, size, color }
	local rec, all = W.Recs[m], {}
	for _, o in pairs(rec.One) do one[o.P] = true end
	for p in pairs(W.Workspace:FindFirstChild("CastleCubes").Raw.Kids) do
		if p.CFrame and p.CFrame.Position.Y < AWAY and not one[p] and not loose[p] then
			local at = rec.CF:PointToObjectSpace(p.CFrame.Position)
			if math.abs(at.X) < 12 and math.abs(at.Z) < 16 then all[p] = { p.CFrame, p.Size, p.Color } end
		end
	end
	return all
end
for _, q in ipairs({ { "baked", { Baked = true, Slow = 5 } }, { "boxes", { NoUnion = true, Slow = 5 } }, { "baked, phone", { Baked = true, Slow = 5, Phone = true } }, { "baked, performance", { Baked = true, Slow = 5, LowFx = true } } }) do
	if not mine() then continue end
	local W = world(q[2])
	local loose = W.Air
	local fresh, show = {}, W.Draw.Show -- [rec] = what was ready has just been shown
	W.Draw.Show = function(rec) fresh[rec] = true return show(rec) end
	local all = {}
	for k = 1, 6 do
		local room = k % 5 < 3
		table.insert(all, W:Part(room and "Room" or ({ "Gate", "TowerRound" })[k - 2], ({ "Stone", "Timber", "Sandstone", "Marble" })[k % 4 + 1], k,
			room and (k % 5 == 0 and "Pointed" or "Flat") or "Battlements", CFrame.new(k * 24 - 84, 0, 0), 1, nil, room and { ({ "", "1", "1,3", "1,2,4" })[k % 4 + 1], k % 5 == 1, k % 4 == 3 } or nil))
	end
	until_(W, 120, function() local s = W.Controller.Stats() return s.Parts == 6 and s.Busy == 0 and s.LooksWaiting == 0 end)
	local was, ones, since, longestWait, shown, held, bad = {}, {}, {}, 0, 0, 0, {} -- ones[m] = the cubes of their own since it was last shown
	local function wrong(what, m, at, p)
		if p then at = ("%s, size %s, at %s"):format(p.Name, tostring(p.Size), tostring(W.Recs[m].CF:PointToObjectSpace(p.CFrame.Position))) end
		bad[what] = bad[what] or { N = 0, First = tostring(at) }
		bad[what].N += 1
	end
	local n = 0
	local function every()
		n += 1
		for k, m in ipairs(all) do
			local rec = W.Recs[m]
			if not done(rec) then
				held += 1
				since[m] = since[m] or W.Now
				longestWait = math.max(longestWait, W.Now - since[m])
				if fresh[rec] then was[m] = nil end -- (and the next change has begun in the same frame)
				if was[m] then
					local now = lying(W, m, loose, ones[m])
					for p, b in pairs(was[m]) do
						local c = now[p]
						if not c then wrong("gone before the rest was ready", m, nil, p)
						elseif c[1] ~= b[1] or c[2] ~= b[2] or c[3] ~= b[3] then wrong("changed before the rest was ready", m, nil, p) end
					end
					for p in pairs(now) do if not was[m][p] then wrong("there before the rest was ready", m, nil, p) end end
				end
			elseif since[m] or (n + k) % 20 == 0 then -- it has just changed (and now and then one that hasn't)
				since[m] = nil
				shown += 1
				local f = look(W, m, true)
				if f.Missing > 0 then wrong("cubes missing", m, f.First) end
				if f.Doubled > 0 then wrong("cubes twice", m, f.Doubled .. ", " .. f.Twice) end
				if f.Ghosts > 0 then wrong("cubes that have gone", m, f.Ghosts) end
			end
			if done(rec) or fresh[rec] then
				fresh[rec], ones[m] = nil, {}
				was[m] = lying(W, m, loose, ones[m])
			end
		end
	end
	for s = 1, 6 do
		for i, m in ipairs(all) do hurt(m, 1 - 0.15 * s, s // 2 + i) end
		W:Run(0.2, every)
	end
	for _, m in ipairs(all) do m:SetAttribute("Health", 1000) end
	W:Run(1.2, every)
	for i, m in ipairs(all) do hurt(m, 0.4, i) end
	W:Run(1, every)
	for i, m in ipairs(all) do -- (another doorway, half broken: the old look stays until the new one is ready)
		if i % 5 < 3 then m:SetAttribute("Open", "1,4") end
	end
	W:Run(1, every)
	for _, m in ipairs(all) do m:SetAttribute("Health", 1000) end
	W:Run(4, every)
	for _, what in ipairs({ "gone before the rest was ready", "changed before the rest was ready", "there before the rest was ready", "cubes missing", "cubes twice", "cubes that have gone" }) do
		check(bad[what] == nil, ("5 times slower, %s, in between: %s, %d times, first %s"):format(q[1], what, bad[what] and bad[what].N or 0, bad[what] and bad[what].First or ""))
	end
	check(held > 150, "5 times slower, " .. q[1] .. ": hardly ever behind (" .. held .. "), this shows nothing")
	print(("5 times slower, %s, 6 parts at once: a change was up to %.2f s in the making; looked %d times while one was, %d times when it was there"):format(q[1], longestWait, held, shown))
end

------------------------------------------------------------------------------------------ 5. the admin test itself
local function person(W, x, y, z) -- the player's character stands there
	local root = { Name = "HumanoidRootPart", Position = Vector3.new(x, y, z), CFrame = CFrame.new(x, y, z) }
	W.Player.Raw.P.Character = { FindFirstChild = function() return root end }
	return root
end
local function kids(m, name)
	local list = {}
	for p in pairs(m.Raw.Kids) do if p.Name == name then table.insert(list, p) end end
	return list
end
-- what one sees and what stops one, in the space of a part: how many of its cubes lie more than a cube (0.75 studs) outside
-- everything solid, by role, and how many cells solid things fill with no cube in them or beside them
local function covered(W, m)
	local rec = W.Recs[m]
	local cubes, box = rec.Cubes or W.Util.Fill(rec.Plan), m.PrimaryPart.CFrame
	local n, C, things = cubes.Cells, W.Data.Cube, {}
	for p in pairs(m.Raw.Kids) do
		if p.Name == "Solid" or p.Name == "Wedge" then table.insert(things, { p.CFrame:Inverse() * box, p.Size / 2, p.Name == "Wedge" }) end
	end
	local function inside(x, y, z, slack)
		local v = Vector3.new(x, y, z)
		for _, t in ipairs(things) do
			local a, h = t[1] * v, t[2]
			if math.abs(a.X) < h.X + slack and math.abs(a.Y) < h.Y + slack and math.abs(a.Z) < h.Z + slack
				and (not t[3] or a.Y / h.Y <= a.Z / h.Z + slack / h.Y * 2) then return true end
		end
		return false
	end
	local loose, by, there = 0, {}, {}
	for i = 1, cubes.N do
		local x, y, z = W.Util.CubeFrame(cubes, i)
		there[math.floor(x / C + n[1] / 2) + math.floor(y / C + n[2] / 2) * 100 + math.floor(z / C + n[3] / 2) * 10000] = true
		if y / C + n[2] / 2 < 16 and not inside(x, y, z, C) then
			local role = cubes.Stones[cubes.Of[i]].Role
			loose += 1
			by[role] = (by[role] or 0) + 1
		end
	end
	local filled = 0
	for x = 0, n[1] - 1 do for y = 0, 15 do for z = 0, n[3] - 1 do
		local near = false
		for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do near = near or there[x + dx + (y + dy) * 100 + (z + dz) * 10000] end end end
		if not near and inside((x + 0.5 - n[1] / 2) * C, (y + 0.5 - n[2] / 2) * C, (z + 0.5 - n[3] / 2) * C, -0.1) then filled += 1 end
	end end end
	return loose / cubes.N, filled, by, cubes.N
end
if mine() then
	local W = world({ Baked = true, Styles = '{ "Stone", "Marble", "Timber" }' })
	local T = W.Data.Test
	local rows = W.Data.Samples[T.Castle]
	person(W, 0, 3, -75) -- (outside, before the gate)
	W.RunState:SetAttribute("State", "Idle")
	check(W.Test.Ring(W.Player) == false, "the castle stands outside a run")
	W.RunState:SetAttribute("State", "Wave")
	check(type(W.Test.Ring(W.Player)) == "string", "the castle says nothing")
	W:Run(T.Empty + 1)
	local list, places = {}, {}
	for m in pairs(W.Workspace:FindFirstChild(T.Folder).Raw.Kids) do
		list[m:GetAttribute("Seed")] = m
		places[m] = m.PrimaryPart.CFrame
	end
	check(#list == #rows and #rows == 60, "the castle has " .. #list .. " parts")
	W:Run(T.Settle - 2)
	local rest = W.Controller.Stats()
	W:Run(2 + T.Crumble / 2)
	local hurtNow = {}
	for _, m in ipairs(list) do if m:GetAttribute("Health") < m:GetAttribute("MaxHealth") then table.insert(hurtNow, m) end end
	check(#hurtNow == T.Breaking, #hurtNow .. " parts break")
	for _, m in ipairs(hurtNow) do
		local p, at = m.PrimaryPart.CFrame, m:GetAttribute("LastHit")
		local side = math.abs(at.X) > m.PrimaryPart.Size.X / 2 - 0.01 and Vector3.new(at.X, 0, 0) or Vector3.new(0, 0, at.Z) -- (the middle of the side it is on)
		check(p.Position.Y < 7 and ((p * side) * Vector3.new(1, 0, 1)).Magnitude > (p.Position * Vector3.new(1, 0, 1)).Magnitude, "not hit from outside, on the ground")
		right(W, m, "the castle, crumbling", true)
	end
	-- down: what stood only on them falls (it is drawn falling, and lies right after it)
	W:Run(T.Crumble / 2 + T.Hold + 1)
	local fell, gone = 0, 0
	for _, m in ipairs(list) do
		if m:GetAttribute("Health") == 0 then gone += 1 end
		if m:GetAttribute("FallAt") then
			fell += 1
			check((m:GetAttribute("FallDrop") or 0) > 0 and places[m].Position.Y - m.PrimaryPart.CFrame.Position.Y > 1, "a part falls, but not down")
		end
	end
	check(gone >= T.Breaking and fell > 0, ("%d gone, %d fell"):format(gone, fell))
	W:Run(0.4)
	for k, m in ipairs(list) do right(W, m, "the castle, some gone " .. k, true) end
	W:Run(T.Gone - 1 + T.Rebuild)
	for k, m in ipairs(list) do
		check((m.PrimaryPart.CFrame.Position - places[m].Position).Magnitude < 1e-3, "a part isn't back in its place")
		right(W, m, "the castle, back " .. k, true)
	end
	-- the other rounds, then a third half broken
	local halves = 0
	for _ = 1, 400 do
		W:Run(0.25)
		local phase = W.Workspace:GetAttribute("CubeTest")
		if phase and phase:find("half broken, at rest") and halves == 0 then
			W:Run(2)
			for _, m in ipairs(list) do if m:GetAttribute("Health") < m:GetAttribute("MaxHealth") * 0.51 then halves += 1 end end
			for k = 3, 60, 6 do right(W, list[k], "the castle, a third half broken " .. k, true) end
		end
		if not phase then break end
	end
	check(halves == 20, halves .. " parts half broken")
	check(W.Workspace:GetAttribute("CubeTest") == nil, "the test isn't over")
	until_(W, 5, function() return atRest(W) end)
	for _, m in ipairs(list) do
		check(m:GetAttribute("Health") == m:GetAttribute("MaxHealth") and (m.PrimaryPart.CFrame.Position - places[m].Position).Magnitude < 1e-3, "a part isn't whole after the test")
		check(m.PrimaryPart.CanCollide == false, "a part's box is solid: nobody could walk in")
		for p in pairs(m.Raw.Kids) do check(p.Name == "Box" or p.CanCollide == true, "a part isn't solid again") end
	end
	local after = W.Controller.Stats()
	check(after.Merged == rest.Merged and after.Blocks == 0, "the castle at rest: " .. rest.Merged .. " and " .. after.Merged .. " copies")
	print("the castle of 60 parts at rest: " .. rest.Merged .. " copies of meshes; " .. fell .. " parts fell")
	-- a gate, a wall and a tower: the ground floor goes, the tower's two upper rooms come down
	check(W.Test.One(W.Player) ~= false, "one of each: no")
	W:Run(T.Settle + T.Crumble + T.Hold + 2.5)
	gone, fell = 0, 0
	for m in pairs(W.Workspace:FindFirstChild(T.Folder).Raw.Kids) do
		local none = m:GetAttribute("Health") == 0
		if none then gone += 1 end
		if m:GetAttribute("FallAt") then fell += 1 end
		for p in pairs(m.Raw.Kids) do check(p.Name == "Box" or p.CanCollide == not none, "one of each: solid while it is gone, or the other way round") end
		right(W, m, "one of each", true)
	end
	check(gone == 3 and fell == 2, "one of each: " .. gone .. " gone, " .. fell .. " fell")
	-- rooms to walk through: what one sees is what stops one
	check(type(W.Test.Rooms(W.Player)) == "string", "the rooms: no")
	W:Run(3)
	local seen, styles = 0, {}
	for m in pairs(W.Workspace:FindFirstChild(T.Folder).Raw.Kids) do
		seen += 1
		styles[m:GetAttribute("Style")] = true
		local loose, filled, by, n = covered(W, m)
		local text = {}
		for role, k in pairs(by) do table.insert(text, role .. " " .. k) end
		check(loose < 0.02, ("the rooms: %s: %.0f%% of %d cubes stop nobody (%s)"):format(m:GetAttribute("Shape"), loose * 100, n, table.concat(text, ", ")))
		check(filled < 100, ("the rooms: %s: solid things fill %d empty cells"):format(m:GetAttribute("Shape"), filled))
	end
	check(seen == #T.Rooms and styles.Stone and styles.Timber and styles.Sandstone and styles.Marble, "the rooms: " .. seen)
	W.RunState:SetAttribute("State", "GameOver")
	W:Run(3)
	local s = W.Controller.Stats()
	check(W.Workspace:FindFirstChild(T.Folder) == nil and s.Parts == 0 and s.Used == 0 and s.Merged == 0, "not cleared when the run ends")
	check(W:Idle(), "the test: still running after the clear")
	clean(W, "the test")
	print("the admin test: a castle of 60 parts, 5 break on the player's side, what stood on them falls, a third half broken; one of each; rooms; cleared with the run")
end

------------------------------------------------------------------------------------------ 6. what stands in the rooms
for _, how in ipairs({ { Name = "merged pieces", Baked = true }, { Name = "pieces in boxes", NoUnion = true } }) do
	if not mine() then continue end
	how.Furniture = "tools/castle/fake_furniture.luau"
	local W = world(how)
	local F, name = W.Furniture, "furniture, " .. how.Name
	local PIECES = { "Rug", "Chest", "Banner", "Lamp" }
	local function folder() return W.Workspace:FindFirstChild("CastleCubes") end
	-- every box of a piece at its place, once -> how many aren't
	local function off(m)
		local rec, bad = W.Recs[m], 0
		local list = F.Room({ Size = Vector3.new(18, 12, 18), Wall = 0, Floor = 0, Style = "", Tier = 1 }, "", 0) -- (keeps the log honest: this one asks for nothing)
		table.remove(F.Asked)
		local asked
		for _, a in ipairs(F.Asked) do if a[3] == m:GetAttribute("Seed") then asked = a end end
		list = F.Room(asked[1], asked[2], asked[3])
		table.remove(F.Asked)
		for _, r in ipairs(list) do
			for _, b in ipairs(F.Piece(r.Id).Boxes) do
				local want, n = (rec.CF * r.CF * CFrame.new(b[1], b[2], b[3])).Position, 0
				for p in pairs(folder().Raw.Kids) do
					if p.CFrame and (p.Boxes or p.Size) and p.CFrame.UpVector.Y > 0.99999 then
						for _, q in ipairs(p.Boxes or { { 0, 0, 0, p.Size.X, p.Size.Y, p.Size.Z, p.Color } }) do
							if q[7] == b[7] and math.abs(q[4] - b[4]) < 1e-6 and (p.CFrame * Vector3.new(q[1], q[2], q[3]) - want).Magnitude < 1e-3 then n += 1 end
						end
					end
				end
				if n ~= 1 then bad += 1 end
			end
		end
		return bad
	end
	local function lights()
		local on = 0
		for _, p in ipairs(kids(folder(), "RoomLight")) do for l in pairs(p.Raw.Kids) do if l.Enabled ~= false then on += 1 end end end
		return on
	end
	person(W, 40, 3, 60)
	local near = W:Part("Room", "Stone", 1, "Flat", CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0))
	local far = W:Part("Room", "Timber", 2, "Flat", CFrame.new(200, 0, 0))
	local wall = W:Part("Wall", "Stone", 3, "Battlements", CFrame.new(20, 0, 0))
	near:SetAttribute("Theme", "Hall")
	near:SetAttribute("Tier", 7)
	until_(W, 12, function() return atRest(W) and W.Decor.Count() == 4 end)
	W:Run(0.5)
	check(W.Decor.Count() == 4 and #F.Asked == 1, ("%s: %d pieces, %d rooms asked for"):format(name, W.Decor.Count(), #F.Asked))
	local a = F.Asked[1]
	check(a[2] == "Hall" and a[3] == 1 and a[1].Tier == 7 and a[1].Style == "Stone" and a[1].Size == Vector3.new(18, 12, 18) and a[1].Ground == 0.75 and #a[1].Openings[1].Doors == 1,
		name .. ": the room is described wrong")
	check(off(near) == 0, name .. ": " .. off(near) .. " boxes aren't in their places")
	check(#kids(folder(), "FurnitureSolid") == 1, name .. ": the chest isn't solid")
	check(kids(folder(), "FurnitureSolid")[1].CanCollide == true and lights() == 0, name .. ": solid or light wrong")
	check(W:Idle(), name .. ": still running while nothing changes")
	check((W.Controller.Stats().Used == 0) == (how.NoUnion == nil), name .. ": " .. W.Controller.Stats().Used .. " single boxes at rest")
	local writes = W.Writes
	W:Run(1)
	check(W.Writes == writes, name .. ": writes while nothing changes")
	person(W, 0, 3, 0)
	W:Run(0.5)
	check(lights() == 1, name .. ": no light in the room the player stands in")
	-- hit: what hangs swings and comes to rest where it was
	hurt(near, 0.97, 1)
	local moved = 0
	W:Run(0.6, function() moved = math.max(moved, off(near)) end)
	check(moved >= 3, name .. ": nothing swings")
	W:Run(3)
	check(W.Decor.Count() == 4 and off(near) == 0, name .. ": it doesn't hang straight again")
	-- down: pieces go one by one, never fewer than the cubes under them ask for
	local counts, alone = {}, 0
	for step = 1, 20 do
		hurt(near, 0.97 - 0.96 * step / 20, step // 3)
		W:Run(0.3)
		table.insert(counts, W.Decor.Count())
	end
	check(counts[1] == 4 and counts[20] < 4, name .. ": " .. table.concat(counts, " ") .. " pieces on the way down")
	near:SetAttribute("Health", 0)
	W:Run(3)
	local s = W.Controller.Stats()
	check(W.Decor.Count() == 0 and #kids(folder(), "FurnitureSolid") == 0 and lights() == 0 and s.Moving == 0, name .. ": something is left when the room is gone")
	-- up again: last of all, each into its place; not solid where the player stands
	near:SetAttribute("Health", 1000)
	local rec, early = W.Recs[near], 0
	person(W, 2.5, 2, -4) -- (the chest's place in the world? found below)
	local at
	for _, r in ipairs(F.Room(F.Asked[1][1], "Hall", 1)) do if r.Id == "Chest" then at = (rec.CF * r.CF).Position end end
	table.remove(F.Asked)
	person(W, at.X, at.Y + 2, at.Z)
	local t = until_(W, 8, function()
		if rec.Count < rec.N and W.Decor.Count() > 0 then early += 1 end
		return W.Decor.Count() == 4
	end)
	check(early == 0 and t < 6, ("%s: back after %.1f s, %d frames too early"):format(name, t, early))
	W:Run(1.5)
	check(off(near) == 0, name .. ": " .. off(near) .. " boxes aren't back in their places")
	check(#kids(folder(), "FurnitureSolid") == 0, name .. ": solid where the player stands")
	person(W, 0, 3, 40)
	W:Run(0.5)
	check(#kids(folder(), "FurnitureSolid") == 1, name .. ": not solid once the player has gone")
	check(W:Idle(), name .. ": still running when whole again")
	-- turned round while pieces fall and drop
	math.randomseed(7)
	for k = 1, 25 do
		if math.random() < 0.6 then hurt(near, math.random() * 0.9, k) else near:SetAttribute("Health", 1000) end
		W:Run(math.random() * 1.2)
	end
	near:SetAttribute("Health", 1000)
	W:Run(7)
	check(W.Decor.Count() == 4 and off(near) == 0, name .. ", turned round: " .. W.Decor.Count() .. " pieces")
	-- far off, near again; another theme, none, one that fails (one word about it, the room is empty)
	W.Camera.CFrame = CFrame.new(100, 12, 90)
	W:Run(1)
	check(W.Decor.Count() == 0 and #kids(folder(), "FurnitureSolid") == 0, name .. ": drawn far off")
	W.Camera.CFrame = CFrame.new(0, 12, 30)
	W:Run(1)
	check(W.Decor.Count() == 4 and off(near) == 0, name .. ": not back when near again")
	near:SetAttribute("Theme", "")
	W:Run(1)
	check(W.Decor.Count() == 0, name .. ": furnished without a theme")
	check(W.Warned == nil or how.NoUnion, name .. ": a warning: " .. tostring(W.Warned))
	W.Warned = nil
	near:SetAttribute("Theme", "Broken")
	W:Run(1)
	check(W.Decor.Count() == 0 and W.Warned and W.Warned:find("stays empty") ~= nil, name .. ": a broken theme goes unsaid")
	W.Warned = nil
	near:SetAttribute("Tier", 8)
	W:Run(1)
	check(W.Warned == nil, name .. ": it complains twice")
	near:SetAttribute("Theme", "Store")
	W:Run(1)
	check(W.Decor.Count() == 4, name .. ": not furnished after a broken theme")
	-- first seen damaged: what lost its hold isn't there, nothing falls. Removed while things fall
	W:Remove(near)
	W:Run(1)
	check(W.Decor.Count() == 0 and #kids(folder(), "FurnitureSolid") == 0, name .. ": left behind by a removed room")
	local low = W:Part("Room", "Stone", 5, "Flat", CFrame.new(0, 0, 0), 0.3)
	W:Run(1.5)
	local n = W.Decor.Count()
	check(n < 4 and W.Controller.Stats().Moving == 0, name .. ": first seen damaged, " .. n .. " pieces")
	low:SetAttribute("Health", 1000)
	W:Run(6)
	check(W.Decor.Count() == 4 and off(low) == 0, name .. ": damaged at first, not whole later")
	low:SetAttribute("Health", 0)
	W:Run(0.25)
	W:Remove(low)
	W:Remove(far)
	W:Remove(wall)
	W:Run(3)
	s = W.Controller.Stats()
	check(s.Used == 0 and s.Merged == 0 and s.Decor == 0 and s.Moving == 0 and lights() == 0, ("%s: %d parts, %d copies still out"):format(name, s.Used, s.Merged))
	check(W:Idle(), name .. ": still running at the end")
	clean(W, name)
end
if mine() then -- many rooms: only so many at once, the nearest ones
	local W = world({ Baked = true, Phone = true, Furniture = "tools/castle/fake_furniture.luau" })
	person(W, 0, 3, 40)
	for k = 1, 12 do W:Part("Room", "Stone", k, "Flat", CFrame.new(-27 + (k - 1) % 4 * 18, (k - 1) // 4 * 12, 0)) end
	W:Run(3)
	check(W.Decor.Count() == 4 * W.Data.Quality.Phone.Rooms, "many rooms: " .. W.Decor.Count() .. " pieces on a phone")
	check(W.Controller.Stats().Decor == W.Decor.Count(), "many rooms: the meter says " .. W.Controller.Stats().Decor)
	-- no furniture module: empty rooms, no word about it, the light still there
	local V = world({ Baked = true })
	person(V, 0, 3, 0)
	local m = V:Part("Room", "Stone", 1, "Flat", CFrame.new(0, 0, 0))
	m:SetAttribute("Theme", "Hall")
	V:Run(1)
	hurt(m, 0.5, 1)
	V:Run(3)
	check(V.Decor.Count() == 0 and V.Warned == nil, "no furniture module: " .. V.Decor.Count() .. " pieces, " .. tostring(V.Warned))
	right(V, m, "no furniture module", true)
	print("furniture: near rooms only, swings, falls, comes back last, solid for the player, a light, themes, none")
end

------------------------------------------------------------------------------------------ 7. the real furniture in real rooms, towers and gates
local function sides(text) -- "1,3" -> { [1] = true, [3] = true }
	local list = {}
	for n in text:gmatch("%d") do list[tonumber(n)] = true end
	return list
end
for _, how in ipairs({ { Name = "baked", Baked = true, BakeFurniture = true, Level = 10 }, { Name = "merged here", Baked = true, Level = 10 }, { Name = "boxes", NoUnion = true, Level = 10 } }) do
	if not mine() then continue end
	how.Furniture = "src/ReplicatedStorage/Shared/Util/CastleFurniture.lua"
	local W = world(how)
	local F, name = W.Furniture, "real furniture, " .. how.Name
	if how.BakeFurniture then check(W.FurnitureReport == "[Furniture] all baked", name .. ": " .. tostring(W.FurnitureReport)) end
	local function folder() return W.Workspace:FindFirstChild("CastleCubes") end
	person(W, 0, 3, 60)
	local rooms, STYLES = {}, { "Timber", "Stone", "Sandstone", "Marble" }
	local OTHER = { -- [k] = { shape, what lies round it (Util.CastleSeams) }; the others are rooms with doors in the middle
		[2] = { "TowerRound", "D1.9,3.9;U13.13" }, [3] = { "TowerSquare", "D1.6,2.6" }, [4] = { "Gate", "D2.3" }, [6] = { "TowerRound", "D1.7,2.11;U5.5" }, [7] = { "TowerSquare", "D3.2,4.10;U10.2" },
	}
	for k = 1, 8 do
		local o = OTHER[k]
		local m = W:Part(o and o[1] or "Room", STYLES[k % 4 + 1], k, "Flat", CFrame.new(-27 + (k - 1) % 4 * 18, 0, (k - 1) // 4 * -18) * CFrame.Angles(0, k * math.pi / 2, 0), 1, nil,
			not o and { ({ "1", "1,3", "1,2", "1,2,4" })[(k - 1) % 4 + 1], k % 3 == 0, k % 4 == 0 } or nil, o and { Seams = o[2] } or nil)
		m:SetAttribute("Tier", ({ 1, 4, 7, 10, 2, 5, 8, 3 })[k])
		table.insert(rooms, m)
	end
	until_(W, 5, function()
		for _, m in ipairs(rooms) do if not W.Recs[m] then return false end end
		return true
	end)
	local want = {} -- what has to stand in a room: { pieces, boxes, solid ones }
	for _, m in ipairs(rooms) do
		local room = table.clone(W.Util.Inside(m:GetAttribute("Shape"), m:GetAttribute("Style"), m:GetAttribute("Seed"), W.Recs[m].Ways))
		room.Style, room.Tier = m:GetAttribute("Style"), m:GetAttribute("Tier")
		local list = F.Room(room, nil, m:GetAttribute("Seed"))
		local solids, boxes = 0, {}
		for _, r in ipairs(list) do
			local p = F.Piece(r.Id, r.Style, r.Tier)
			if p.Solid and not r.Soft then solids += 1 end
			for _, b in ipairs(p.Boxes) do table.insert(boxes, { m.PrimaryPart.CFrame * r.CF * CFrame.new(b[1], b[2], b[3]), b[4], b[5], b[6], b[7], b[8] == true }) end
		end
		want[m] = { #list, boxes, solids }
	end
	local function key(at, y, color, neon, dx, dy, dz)
		local function n(v, d) return math.floor(v / 0.0125 + 0.5) + (d or 0) end
		return ("%d %d %d %d %d %s"):format(n(at.X, dx), n(at.Y, dy), n(at.Z, dz), n(y), math.floor(color.R * 255 + 0.5) * 65536 + math.floor(color.G * 255 + 0.5) * 256 + math.floor(color.B * 255 + 0.5), neon and "glows" or "")
	end
	local function off(m) -- places where its boxes aren't drawn as often as they should be, in their colour and material
		local seen, bad = {}, 0
		for p in pairs(folder().Raw.Kids) do
			if p.CFrame and (p.Boxes or p.Size) and p.CFrame.UpVector.Y > 0.99999 and p.CFrame.Position.Y < AWAY then
				for _, q in ipairs(p.Boxes or { { 0, 0, 0, p.Size.X, p.Size.Y, p.Size.Z, p.Color } }) do
					if q[7] then -- (a solid box or the light's holder has no colour)
						local k = key(p.CFrame * Vector3.new(q[1], q[2], q[3]), q[5], q[7], p.Material == "Material.Neon")
						seen[k] = (seen[k] or 0) + 1
					end
				end
			end
		end
		local ask = {} -- (round things are made of crossed boxes round the same middle)
		for _, b in ipairs(want[m][2]) do
			local k = key(b[1].Position, b[3], b[5], b[6])
			ask[k] = (ask[k] or 0) + 1
		end
		local near = {} -- (a place on the edge of two steps, in a round tower: the one beside it counts too)
		for _, b in ipairs(want[m][2]) do
			local k = key(b[1].Position, b[3], b[5], b[6])
			if seen[k] ~= ask[k] and not near[k] then
				near[k] = 0
				for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do near[k] += seen[key(b[1].Position, b[3], b[5], b[6], x, y, z)] or 0 end end end
			end
		end
		for k, n in pairs(ask) do
			if seen[k] ~= n and near[k] ~= n then bad += 1 end
		end
		return bad
	end
	local all, solids = 0, 0
	for _, m in ipairs(rooms) do all, solids = all + want[m][1], solids + want[m][3] end
	local worst, frames, came = 0, 0, nil
	local function frame()
		local t0 = os.clock()
		W:Frame()
		return (os.clock() - t0) * 1000
	end
	until_(W, 20, function()
		local before = W.Decor.Count()
		if before == all then return atRest(W) end
		frames += 1
		return false
	end)
	W:Run(0.5)
	check(W.Decor.Count() == all, ("%s: %d pieces, want %d"):format(name, W.Decor.Count(), all))
	for _, m in ipairs(rooms) do check(off(m) == 0, ("%s: %d of %d boxes in the %s %s aren't right"):format(name, off(m), #want[m][2], m:GetAttribute("Style"), m:GetAttribute("Shape"))) end
	check(#kids(folder(), "FurnitureSolid") == solids, ("%s: %d solid, want %d"):format(name, #kids(folder(), "FurnitureSolid"), solids))
	check(W:Idle() and W.Warned == nil or how.NoUnion, name .. ": still running, or a warning: " .. tostring(W.Warned))
	check(how.NoUnion or (W.PieceUnions ~= nil) == (how.BakeFurniture == nil), name .. ": merges " .. tostring(W.PieceUnions) .. " pieces of furniture")
	-- in through one doorway and out through every other one, and to the ladder: nothing solid in the way of a character (2.4
	-- wide, 5 high). (Towers and gates: inside_tests.luau)
	for _, m in ipairs(rooms) do
		if m:GetAttribute("Shape") ~= "Room" then continue end
		local list = {}
		for _, p in ipairs(kids(folder(), "FurnitureSolid")) do
			local at = m.PrimaryPart.CFrame:PointToObjectSpace(p.CFrame.Position)
			local turned = math.abs(p.CFrame.RightVector:Dot(m.PrimaryPart.CFrame.RightVector)) < 0.5
			local hx, hz = (turned and p.Size.Z or p.Size.X) / 2, (turned and p.Size.X or p.Size.Z) / 2
			if math.abs(at.X) < 9 and math.abs(at.Z) < 9 and at.Y - p.Size.Y / 2 < -5.25 + 5 then table.insert(list, { at.X, at.Z, hx + 1.2, hz + 1.2 }) end
		end
		local been, queue = {}, {}
		local function go(x, z)
			local k = x * 100 + z
			if been[k] or math.abs(x) > 6.25 and math.abs(z) > 1 or math.abs(z) > 6.25 and math.abs(x) > 1 or math.abs(x) > 9 or math.abs(z) > 9 then return end
			for _, w in ipairs(list) do if math.abs(w[1] - x) < w[3] and math.abs(w[2] - z) < w[4] then return end end
			been[k] = true
			table.insert(queue, { x, z })
		end
		local open, first = sides(m:GetAttribute("Open")), nil
		local at = { { 0, -8.5 }, { 8.5, 0 }, { 0, 8.5 }, { -8.5, 0 } }
		for side = 1, 4 do if open[side] and not first then first = at[side] go(first[1], first[2]) end end
		while #queue > 0 do
			local p = table.remove(queue)
			for _, d in ipairs({ { 0.25, 0 }, { -0.25, 0 }, { 0, 0.25 }, { 0, -0.25 } }) do go(p[1] + d[1], p[2] + d[2]) end
		end
		for side = 1, 4 do
			if open[side] then check(been[at[side][1] * 100 + at[side][2]], ("%s: no way to side %d of the %s"):format(name, side, m:GetAttribute("Style"))) end
		end
		if m:GetAttribute("Hatch") then check(been[525 + 5.25], name .. ": no way to the ladder in the " .. m:GetAttribute("Style")) end
	end
	local parts = 0
	for p in pairs(folder().Raw.Kids) do
		if p.CFrame and p.CFrame.Position.Y < AWAY and p.Name ~= "FurnitureSolid" and p.Transparency ~= 1 then parts += 1 end
	end
	-- broken and built up again: each room by itself, then all of them at once
	for k, m in ipairs(rooms) do
		local last, up = W.Decor.Count(), 0
		for step = 1, 12 do
			hurt(m, 1 - step / 12, step // 3)
			W:Run(0.25, function()
				if W.Decor.Count() > last then up += 1 end
				last = W.Decor.Count()
			end)
		end
		W:Run(2.5)
		check(up == 0, name .. ": pieces come back while the room breaks")
		check(W.Decor.Count() == all - want[m][1], ("%s: %d pieces with room %d gone, want %d"):format(name, W.Decor.Count(), k, all - want[m][1]))
		m:SetAttribute("Health", 1000)
	end
	W:Run(8)
	for k = 1, 10 do
		for n, m in ipairs(rooms) do hurt(m, 1 - k / 10, k + n) end
		W:Run(0.25)
	end
	W:Run(3)
	check(W.Decor.Count() == 0 and #kids(folder(), "FurnitureSolid") == 0, name .. ": left when all is gone: " .. W.Decor.Count())
	for _, m in ipairs(rooms) do m:SetAttribute("Health", 1000) end
	until_(W, 15, function() return W.Decor.Count() == all and atRest(W) end)
	W:Run(1)
	check(W.Decor.Count() == all, ("%s: %d pieces came back, want %d"):format(name, W.Decor.Count(), all))
	for _, m in ipairs(rooms) do check(off(m) == 0, ("%s: %d boxes in the %s aren't back in place"):format(name, off(m), m:GetAttribute("Style"))) end
	-- how long a room takes to furnish, the first time a player comes near
	W.Camera.CFrame = CFrame.new(0, 12, 400)
	W:Run(1)
	check(W.Decor.Count() == 0, name .. ": drawn far off")
	local V = world({ Baked = true, Level = 10, Furniture = how.Furniture })
	person(V, 0, 3, 40)
	for k = 1, 4 do
		V:Part(({ "Room", "TowerRound", "Gate", "TowerSquare" })[k], STYLES[k], k + 20, "Flat", CFrame.new(-27 + k * 18, 0, 0), 1, nil, nil, k > 1 and { Seams = "D2.3" } or nil):SetAttribute("Tier", k * 2)
	end
	V.Camera.CFrame = CFrame.new(0, 12, 400)
	until_(V, 5, function() return atRest(V) end)
	V.Camera.CFrame = CFrame.new(0, 12, 30)
	W, came = V, 0
	for n = 1, 120 do
		worst = math.max(worst, frame())
		if came == 0 and V.Decor.Count() > 0 then came = n end
	end
	for _, m in ipairs(rooms) do m.Parent = nil end
	print(("%-28s 8 rooms, towers and gates, %d pieces in %d parts (walls and all), %d solid; worst frame while 4 new rooms are furnished %.1f ms"):format(name, all, parts, solids, worst))
end

------------------------------------------------------------------------------------------ 8. grates, bars and lids
for _, how in ipairs({ { Name = "baked", Baked = true, Level = 10 }, { Name = "merged here", Level = 10 }, { Name = "boxes", NoUnion = true, Level = 10 } }) do
	if not mine() then continue end
	local W = world(how)
	local name = "grates and bars, " .. how.Name
	local root = person(W, 0, 3, 60)
	local function stand(x, z) root.Position, root.CFrame = Vector3.new(x, 3, z), CFrame.new(x, 3, z) end
	local enemies, monster = W.New("Folder"), W.New("Model")
	enemies.Name, enemies.Parent, monster.Parent = "Enemies", W.Workspace, enemies
	monster.PrimaryPart = W.New("Part")
	monster.PrimaryPart.Position = Vector3.new(0, 3, 500)
	-- things on the screen with their middle in a box of a part's own space
	local function inside(m, a, b)
		local n = 0
		for p in pairs(W.Workspace:FindFirstChild("CastleCubes").Raw.Kids) do
			if p.CFrame and p.ClassName ~= "Folder" and p.Transparency ~= 1 then
				local cf = m.PrimaryPart.CFrame:Inverse() * p.CFrame
				for _, q in ipairs(p.Boxes or { { 0, 0, 0 } }) do
					local at = cf * Vector3.new(q[1], q[2], q[3])
					if at.X > a.X and at.Y > a.Y and at.Z > a.Z and at.X < b.X and at.Y < b.Y and at.Z < b.Z then n += 1 end
				end
			end
		end
		return n
	end
	-- a gate: down in a wave, up for a player beside it, down again when a monster comes near, up after the wave
	local gate = W:Part("Gate", "Stone", 1, "Battlements", CFrame.new(0, 0, 0))
	until_(W, 20, function() return atRest(W) end)
	W:Run(0.3)
	local rec = W.Recs[gate]
	local rows = 0
	for _, l in ipairs(rec.Plan.Looks) do rows = math.max(rows, l.Lift or 0) end
	local way = { Vector3.new(-3, -5.9, -5), Vector3.new(3, 1.4, 5) }
	check(rows > 0 and rec.Raised == 0, name .. ": the grate isn't down in a wave")
	check(inside(gate, way[1], way[2]) > 0, name .. ": nobody sees the grate")
	right(W, gate, name .. ": grate down", true)
	local function up(want, label)
		W:Run(1)
		check(rec.Raised == (want and rows or 0), ("%s: %s: raised %.1f of %d"):format(name, label, rec.Raised, rows))
		check((inside(gate, way[1], way[2]) == 0) == want, ("%s: %s: %d boxes in the way"):format(name, label, inside(gate, way[1], way[2])))
		right(W, gate, name .. ": " .. label, true)
	end
	stand(0, 8)
	up(true, "a player beside it")
	monster.PrimaryPart.Position = Vector3.new(0, 3, -12)
	up(false, "a monster near")
	monster.PrimaryPart.Position = Vector3.new(0, 3, 500)
	stand(0, 60)
	up(false, "nobody near")
	W.RunState:SetAttribute("WaveLive", false)
	up(true, "after the wave")
	-- broken with the grate up, down again while it is broken, whole again
	hurt(gate, 0.45, 1)
	W:Run(3)
	up(true, "half broken")
	W.RunState:SetAttribute("WaveLive", true)
	W:Run(1)
	check(rec.Raised == 0, name .. ": it stays up when it is broken")
	right(W, gate, name .. ": half broken, grate down", true)
	hurt(gate, 0.2, 2)
	W:Run(0.3)
	W.RunState:SetAttribute("WaveLive", false)
	W:Run(2.5)
	right(W, gate, name .. ": broken while it moves", true)
	gate:SetAttribute("Health", 1000)
	W:Run(6)
	up(true, "whole again")
	W:Remove(gate)
	W:Run(1)
	-- a room whose neighbours are down: bars in two doorways (a player may pass the first), a lid on the hole in its floor
	W.RunState:SetAttribute("WaveLive", true)
	stand(0, 60)
	local room = W:Part("Room", "Marble", 1, "Flat", CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 1, nil, { "2,4", false, true })
	until_(W, 20, function() return atRest(W) end)
	W:Run(0.3)
	local doors = { [2] = { Vector3.new(7.6, -5, -2.2), Vector3.new(8.9, 2, 2.2) }, [4] = { Vector3.new(-8.9, -5, -2.2), Vector3.new(-7.6, 2, 2.2) } }
	local hole = { Vector3.new(3.1, -5.9, 3.1), Vector3.new(7.4, -4.8, 7.4) }
	local before, bare = drawn(W), inside(room, hole[1], hole[2])
	for side, d in pairs(doors) do check(inside(room, d[1], d[2]) == 0, name .. ": something in doorway " .. side) end
	room:SetAttribute("Bars", "2:9:1;4:9:0")
	room:SetAttribute("Lids", "16,16")
	W:Run(1)
	for side, d in pairs(doors) do check(inside(room, d[1], d[2]) >= 12, ("%s: %d bars in doorway %d"):format(name, inside(room, d[1], d[2]), side)) end
	check(inside(room, hole[1], hole[2]) > bare, name .. ": no lid")
	check(W:Idle(), name .. ": bars keep it running")
	stand(0, -9) -- (its side 2, turned: a player beside it)
	W:Run(1)
	check(inside(room, doors[2][1], doors[2][2]) == 0, name .. ": the bars don't open for a player")
	stand(0, 9)
	W:Run(1)
	check(inside(room, doors[2][1], doors[2][2]) >= 12 and inside(room, doors[4][1], doors[4][2]) >= 12, name .. ": bars nobody may pass open")
	-- the part is hidden, broken, moved: they go along
	hurt(room, 0.3, 1)
	W:Run(3)
	right(W, room, name .. ": a broken room with bars", true)
	room:SetAttribute("Health", 1000)
	W:Run(6)
	room:SetAttribute("Bars", nil)
	room:SetAttribute("Lids", nil)
	W:Run(1.5)
	for side, d in pairs(doors) do check(inside(room, d[1], d[2]) == 0, name .. ": bars left in doorway " .. side) end
	until_(W, 20, function() return atRest(W) end)
	right(W, room, name .. ": bars gone", true)
	check(drawn(W) == before, ("%s: %d things on the screen, %d before the bars"):format(name, drawn(W), before))
	room:SetAttribute("Bars", "2:9:1;4:9:0")
	W:Run(0.2)
	W:Remove(room)
	W:Run(2)
	check(drawn(W) == 0 and W:Idle(), ("%s: %d things left at the end"):format(name, drawn(W)))
	clean(W, name)
	print(name .. ": a grate and bars go up and down, whole and broken; lids; nothing left")
end

if FILM then
	local W = world({ Level = 10 })
	W.OnScreen = true
	W.Camera.CFrame = CFrame.new(0, 42, 100)
	local rows, scenes = W.Data.Samples[process.args[3] or "Ring"], {}
	local own = {}
	for i, q in ipairs(rows) do own[i] = { table.unpack(q, 1, 7) } end
	own.Open = rows.Open
	for _, i in ipairs({ 20, 21, 22, 23 }) do if process.args[3] == nil then own[i][7] = "Pointed" end end
	local models = W:Castle(own)
	until_(W, 60, function() return atRest(W) end)
	local function shot(name)
		local out = {}
		for p in pairs(W.Workspace:FindFirstChild("CastleCubes").Raw.Kids) do
			local cf = p.CFrame
			if cf and p.Name ~= "RoomLight" and p.ClassName ~= "Folder" and p.Transparency ~= 1 and cf.Position.Y < AWAY then
				local right, up, back = cf.RightVector, cf.UpVector, -cf.LookVector
				local x, y, z = math.asin(math.clamp(-back.Y, -1, 1)), math.atan2(back.X, back.Z), math.atan2(right.Y, up.Y)
				if math.abs(x) + math.abs(z) < 1e-4 then x, z = nil, nil end
				for _, b in ipairs(p.Boxes or { { 0, 0, 0, p.Size.X, p.Size.Y, p.Size.Z, p.Color } }) do
					local at = cf * Vector3.new(b[1], b[2], b[3])
					local c = b[7]
					table.insert(out, { at.X, at.Y, at.Z, b[4], b[5], b[6], ("#%02x%02x%02x"):format(c.R * 255 + 0.5, c.G * 255 + 0.5, c.B * 255 + 0.5), p.Material == W.Pool.Glow, y + (b[9] or 0), x, z })
				end
			end
		end
		scenes[name] = out
		print(name, #out)
	end
	shot("Whole")
	if not process.args[3] then -- the room on the gate and the keep, with the parts beside it and below it down: bars, a lid
		local over, keep = models[23], models[18]
		over:SetAttribute("Bars", "2:9:1;4:9:0")
		keep:SetAttribute("Lids", "16,16")
		W:Run(2)
		shot("Barred")
		over:SetAttribute("Bars", nil)
		keep:SetAttribute("Lids", nil)
		W:Run(2)
	end
	local hit = { 1, 2, 3, 4, 5, 22, 23 }
	for k, i in ipairs(hit) do hurt(models[i], ({ 0.5, 0.35, 0.6, 0.2, 0.45, 0.6, 0.5 })[k], k) end
	W:Run(0.3)
	shot("Hit")
	W:Run(0.35)
	shot("Hit2")
	W:Run(4)
	shot("Broken")
	models[2]:SetAttribute("Health", 10)
	W:Run(4)
	shot("Bit")
	-- the tower's lower half breaks, and what stands on it comes down
	hurt(models[1], 0, 1)
	W:Run(0.55)
	shot("Topple")
	local up = models[21]
	up:SetAttribute("FallDrop", 12)
	up:SetAttribute("FallAt", W.Workspace:GetServerTimeNow())
	up.PrimaryPart.CFrame *= CFrame.new(0, -12, 0)
	W:Run(0.32)
	shot("Fall")
	W:Run(0.3)
	shot("Land")
	W:Run(4)
	shot("Down")
	up:SetAttribute("FallDrop", -12)
	up:SetAttribute("FallAt", W.Workspace:GetServerTimeNow())
	up.PrimaryPart.CFrame *= CFrame.new(0, 12, 0)
	for _, i in ipairs(hit) do models[i]:SetAttribute("Health", 1000) end
	W:Run(0.6)
	shot("Back1")
	W:Run(0.8)
	shot("Back2")
	W:Run(0.8)
	shot("Back3")
	W:Run(6)
	shot("Again")
	require("@lune/fs").writeFile(process.args[2], require("@lune/serde").encode("json", scenes))
	process.exit(0)
end

------------------------------------------------------------------------------------------ 9. what the build screen does to parts
for _, how in ipairs({ { Name = "baked", Baked = true, Level = 10 }, { Name = "boxes", NoUnion = true, Level = 10 } }) do
	if not mine() then continue end
	how.Furniture = "tools/castle/fake_furniture.luau"
	local W = world(how)
	local name = "held, faded, lit, " .. how.Name
	person(W, 0, 3, 14)
	local room = W:Part("Room", "Timber", 1, "Battlements", CFrame.new(0, 0, 0))
	until_(W, 20, function() return atRest(W) end)
	W:Run(1)
	local rec, all = W.Recs[room], drawn(W)
	check(W.Decor.Count() > 0 and all > 0, name .. ": nothing there")
	local function things(fn) -- how many of the things it is drawn with aren't as fn wants them
		local n = 0
		for o in pairs(rec.On) do if not fn(o.P) then n += 1 end end
		return n
	end
	-- hidden: nothing of it shows, also when it changes meanwhile
	room:SetAttribute("Held", true)
	W:Run(0.1)
	check(drawn(W) == 0, ("%s: %d things of a hidden part on the screen"):format(name, drawn(W)))
	hurt(room, 0.6, 1)
	W:Run(3)
	check(drawn(W) == 0, ("%s: %d things of a hidden part on the screen once it is broken"):format(name, drawn(W)))
	room:SetAttribute("Held", nil)
	W:Run(1)
	right(W, room, name .. ": shown again", true)
	-- see-through: all of it, what is drawn later too; its furniture doesn't show
	room:SetAttribute("Fade", 0.6)
	W:Run(0.1)
	check(things(function(p) return p.LocalTransparencyModifier == 0.6 end) == 0, name .. ": not all of it is see-through")
	hurt(room, 0.3, 2)
	W:Run(3)
	check(things(function(p) return p.LocalTransparencyModifier == 0.6 end) == 0, name .. ": what came later isn't see-through")
	right(W, room, name .. ": see-through and broken", true)
	room:SetAttribute("Health", 1000)
	W:Run(6)
	room:SetAttribute("Fade", nil)
	until_(W, 20, function() return atRest(W) end)
	W:Run(1)
	check(things(function(p) return (p.LocalTransparencyModifier or 0) == 0 end) == 0, name .. ": it stays see-through")
	check(drawn(W) == all, ("%s: %d things after it, %d before"):format(name, drawn(W), all))
	-- lit: all of it hangs in one Model for as long as somebody wants that
	local holder = W.Controller.Hold(room, "Point1")
	check(holder ~= nil and W.Controller.Hold(room, "Down2") == holder, name .. ": two models")
	W:Run(0.1)
	check(things(function(p) return p.Parent == holder end) == 0, name .. ": not all of it is in its model")
	hurt(room, 0.5, 1)
	W:Run(2.5)
	check(things(function(p) return p.Parent == holder end) == 0, name .. ": what came later isn't in its model")
	W.Controller.Release(room, "Point1")
	check(rec.Holder == holder, name .. ": let go too early")
	W.Controller.Release(room, "Down2")
	W:Run(0.1)
	check(rec.Holder == nil and things(function(p) return p.Parent == W.Workspace:FindFirstChild("CastleCubes") end) == 0, name .. ": left in its model")
	right(W, room, name .. ": let go", true)
	-- gone while it is lit and see-through: what drew it is used again for the next one
	W.Controller.Hold(room, "Point1")
	room:SetAttribute("Fade", 0.4)
	W:Run(0.2)
	W:Remove(room)
	W:Run(1)
	check(drawn(W) == 0, ("%s: %d things left"):format(name, drawn(W)))
	local next_ = W:Part("Room", "Timber", 1, "Battlements", CFrame.new(0, 0, 0), 0.6)
	until_(W, 20, function() return atRest(W) end)
	rec = W.Recs[next_]
	right(W, next_, name .. ": the next one", true)
	check(things(function(p) return (p.LocalTransparencyModifier or 0) == 0 and p.Parent == W.Workspace:FindFirstChild("CastleCubes") end) == 0, name .. ": the next one is see-through")
	clean(W, name)
	print(name .. ": done")
end

------------------------------------------------------------------------------------------ what a player chose it to look like (LOOK on the build screen)
for _, e in ipairs({ { "TowerSquare", "Pointed", "Timber" }, { "TowerRound", "Pointed", "Marble" }, { "Room", "Battlements", "Stone" }, { "Wall", "Battlements", "Sandstone" } }) do
	if not mine() then continue end
	local W = world({})
	local name = "worn " .. e[1]
	local m = W:Part(e[1], e[3], 2, e[2], CFrame.new(0, 0, 0), 1, nil, nil, { Trim = e[2] == "Pointed" and "Dome/Violet/Black/Star" or "Horns//Black/Star" })
	W:Run(1)
	right(W, m, name .. ", whole", true)
	local function wears(text) -- is a look with that in its name drawn?
		for _, look in ipairs(W.Recs[m].Plan.Looks) do if look.Name:find(text, 1, true) then return true end end
		return false
	end
	check(wears("_Black"), name .. ": nothing black on it")
	hurt(m, 0.5, 1)
	W:Run(0.4)
	local function put(attributes, label, text) -- another one while it crumbles, while it builds, at rest
		local stand = W.Recs[m].Count
		for k, v in pairs(attributes) do m:SetAttribute(k, v or nil) end
		W:Run(0.3)
		right(W, m, name .. ", " .. label, true)
		check(text == nil or wears(text), name .. ", " .. label .. ": it doesn't wear " .. tostring(text))
		return stand
	end
	put({ Trim = e[2] == "Pointed" and "Spire/Red/White/Heart" or "Balls//White/Heart" }, "another trim while it crumbles", "White")
	W:Run(3)
	right(W, m, name .. ", at rest", true)
	local share = W.Recs[m].Count / W.Recs[m].N
	put({ Trim = "//Teal" }, "its own top again, teal cloth", "Teal")
	check(math.abs(W.Recs[m].Count / W.Recs[m].N - share) < 0.06, ("%s: another look, and %.2f of it stands instead of %.2f"):format(name, W.Recs[m].Count / W.Recs[m].N, share))
	m:SetAttribute("Health", 1000)
	W:Run(0.7)
	put({ Style = "Marble", Look = "MarbleFortress", Trim = false }, "a rolled one's while it builds up", "Violet")
	check(W.Recs[m].Plan.Style == "Marble", name .. ": the rolled one's walls are " .. W.Recs[m].Plan.Style)
	put({ Style = e[3], Look = false }, "its own walls again")
	check(W.Recs[m].Plan.Style == e[3], name .. ": back in " .. W.Recs[m].Plan.Style)
	until_(W, 20, function() return atRest(W) end)
	right(W, m, name .. ", whole again", true)
	local copies = W.Controller.Stats().Merged
	for _, flag in ipairs({ "Red", "Blue", "Gold", "Green" }) do -- tapping through the colours: nothing of the old ones stays
		m:SetAttribute("Trim", "//" .. flag .. "/Sun")
		W:Run(0.5)
	end
	until_(W, 20, function() return atRest(W) end)
	right(W, m, name .. ", after four colours", true)
	check(W.Controller.Stats().Merged <= copies + 16, ("%s: %d copies after four colours, %d before"):format(name, W.Controller.Stats().Merged, copies))
	W:Remove(m)
	W:Run(2)
	check(drawn(W) == 0 and W:Idle(), ("%s: %d things left"):format(name, drawn(W)))
	clean(W, name)
	print(name .. ": done")
end

print(("a part was drawn as it should be at most %.1f s after the test asked"):format(longest))
print(("part %d of %d, %d pieces of work: %d checks, %d failed"):format(PART, PARTS, taken, checks, failed))
if failed > 0 then process.exit(1) end
