--!nocheck
-- controller_sim.luau: runs the real CastleCubesController and its modules (the files in src/) with made-up Instances
-- and a made-up clock. From the repo root:
--   lune run tools/castle/controller_sim.luau
-- What it checks, frame by frame: a part goes from its merged mesh to cubes, crumbles with its health, holds at 1%,
-- is gone, builds itself up and is one mesh again; the same drawn in blocks when nothing can be merged; damaged parts
-- seen for the first time stand still at their state; a part removed in the middle; health that turns round half way;
-- 60 parts with 5 breaking within the caps of every quality; and that every pooled part is given back.
-- In every frame: each standing cube is drawn exactly once and where it belongs, no part is moved twice in one
-- BulkMoveTo, nothing is moved after it was destroyed, and nothing runs once nothing changes.
-- The times it prints are the controller's own in Lune with plain-Luau vectors (tools/anim/luau_math.luau), no engine
-- work in them: a guide, not the number the script profiler will show.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local L = luau.load(fs.readFile("tools/anim/luau_math.luau"), { debugName = "luau_math" })()
local Vector3, CFrame = L.Vector3, L.CFrame
local M_V = getmetatable(Vector3.new(0, 0, 0))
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
		end
		return was(m, k)
	end
	Vector3.zAxis = Vector3.new(0, 0, 1)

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
local function world(options)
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
	function I:IsA(c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "UnionOperation")) end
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
	function I:FindFirstChild(n) for kid in pairs(self.Raw.Kids) do if kid.Name == n then return kid end end return nil end
	function I:WaitForChild(n) return self:FindFirstChild(n) or error("no " .. n .. " in " .. self.Name) end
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
	W.Workspace, W.Camera = workspace, cam

	local Collection = {}
	function Collection:AddTag(m) tagged[m] = true end
	function Collection:GetTagged() local l = {} for m in pairs(tagged) do table.insert(l, m) end return l end
	function Collection:HasTag(m) return tagged[m] == true end
	function Collection:GetInstanceAddedSignal() return added end
	function Collection:GetInstanceRemovedSignal() return removed end
	W.Heartbeat = Signal()
	local player = newInstance("Player")
	W.Player = player
	if options.LowFx then player:SetAttribute("LowFx", true) end
	local geometry = {}
	function geometry:UnionAsync(first, rest, opts)
		if options.NoUnion then error("Unable to cast Instance to Union") end
		W.Unions = (W.Unions or 0) + 1
		local u = newInstance("UnionOperation")
		u.Raw.P.CFrame = CFrame.new(0, 0, 0)
		u.Raw.P.Material = first.Material
		u.Raw.P.Of = #rest + 1
		return { u }
	end
	local services = {
		CollectionService = Collection, Players = { LocalPlayer = player, GetPlayers = function() return { player } end }, RunService = { Heartbeat = W.Heartbeat },
		UserInputService = { TouchEnabled = options.Phone == true, MouseEnabled = not options.Phone },
		GeometryService = geometry, Stats = { PhysicsStepTimeMs = 1, RenderCPUFrameTime = 2, HeartbeatTimeMs = 3 },
	}
	local taskLib = {}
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
		local n = { Name = name, Load = load, Kids = {} }
		function n:WaitForChild(k) return n.Kids[k] or error("no " .. k .. " in " .. name) end
		function n:FindFirstChild(k) return n.Kids[k] end
		return n
	end
	local function under(parent, name, path)
		local n
		n = node(name, path and function()
			local e = table.clone(env) -- (Lune puts its own metatable on it)
			e.script = n
			return luau.load(fs.readFile(path), { debugName = path, environment = e })()
		end)
		n.Parent = parent
		parent.Kids[name] = n
		return n
	end
	local rs = node("ReplicatedStorage")
	local shared = under(rs, "Shared")
	local data, util = under(shared, "Data"), under(shared, "Util")
	under(data, "CastleParts", "src/ReplicatedStorage/Shared/Data/CastleParts.lua")
	under(util, "CastleParts", "src/ReplicatedStorage/Shared/Util/CastleParts.lua")
	services.ReplicatedStorage = rs
	local controllers = node("Controllers")
	local folder = under(controllers, "CastleCubes")
	for _, n in ipairs({ "Pool", "Bake", "Movers", "Fx", "Meter" }) do under(folder, n, base .. "CastleCubes/" .. n .. ".lua") end
	local main = under(controllers, "CastleCubesController", base .. "CastleCubesController.lua")
	W.Lines = {}
	local runState = newInstance("Folder")
	W.RunState = runState
	runState:SetAttribute("State", "Wave")
	rs.Kids.RunState = runState
	local serverTest = under(node("Services"), "CastleTest", "src/ServerScriptService/Services/CastleTest.lua")
	env = {
		Vector3 = Vector3, CFrame = CFrame, Color3 = roblox.Color3, Enum = setmetatable({}, { __index = function(_, k)
			return setmetatable({}, { __index = function(_, v) return k .. "." .. v end })
		end }),
		ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberRange = roblox.NumberRange,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, Vector2 = roblox.Vector2,
		Instance = { new = newInstance }, workspace = workspace, task = taskLib, require = requireNode,
		RaycastParams = { new = function() return {} end }, tostring = tostring,
		Random = { new = function()
			local r = {}
			function r:NextNumber(a, b) if a then return a + (b - a) * math.random() end return math.random() end
			return r
		end },
		UserSettings = function() return { GetService = function() return { SavedQualityLevel = { Value = options.Level or 0 } } end } end,
		game = { GetService = function(_, n) return services[n] or error("no service " .. n) end },
		typeof = function(v)
			if type(v) == "table" and getmetatable(v) == M_V then return "Vector3" end
			return typeof(v)
		end,
		print = function(t) table.insert(W.Lines, t) end,
		warn = function(t) W.Warned = t end,
	}
	W.Controller, W.Test = requireNode(main), requireNode(serverTest)
	W.Data, W.Util = requireNode(data.Kids.CastleParts), requireNode(util.Kids.CastleParts)
	W.Pool, W.Movers = requireNode(folder.Kids.Pool), requireNode(folder.Kids.Movers)

	local holder = newInstance("Folder")
	holder.Parent = workspace
	function W:Part(shape, style, seed, roof, cf, health, carry)
		local size = Vector3.new(12, 9, shape == "Wall" and 4.5 or 12)
		local m, box = newInstance("Model"), newInstance("Part")
		box.Raw.P.Size, box.Raw.P.CFrame = size, cf * CFrame.new(0, 4.5, 0)
		m.Raw.P.PrimaryPart = box
		for k, v in pairs({ Shape = shape, Style = style, Seed = seed, Roof = roof, MaxHealth = 1000, Health = 1000 * (health or 1), Carry = carry }) do m.Raw.Attr[k] = v end
		tagged[m] = true
		m.Parent = holder
		return m
	end
	function W:Remove(m)
		m.Parent = nil
		tagged[m] = nil
	end
	W.Worst, W.Spent, W.Frames = 0, 0, 0
	function W:Frame(dt)
		dt = dt or 1 / 60
		W.Now += dt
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
-- the parts drawn near a model: { solid cubes and blocks in place, merged copies }
local function drawn(W)
	local folder = W.Workspace:FindFirstChild("CastleCubes")
	local cubes, merged = {}, 0
	if folder then
		for p in pairs(folder.Raw.Kids) do
			if p.CFrame and p.CFrame.Position.Y < 6000 then
				if p.Name == "Whole" then merged += 1 else table.insert(cubes, p) end
			end
		end
	end
	return cubes, merged
end
-- how many of a part's cubes are drawn as a single cube in (or a hair off) its place, and how many are drawn twice
local function inPlace(W, m)
	local cubes = W.Util.Cubes(m:GetAttribute("Shape"), m:GetAttribute("Style"), m:GetAttribute("Seed"), m:GetAttribute("Roof"))
	local parts = drawn(W)
	local at = {}
	for _, p in ipairs(parts) do
		local c = p.CFrame.Position
		local k = math.floor(c.X * 2 + 0.5) .. "," .. math.floor(c.Y * 2 + 0.5) .. "," .. math.floor(c.Z * 2 + 0.5)
		at[k] = at[k] or {}
		table.insert(at[k], p)
	end
	local n, twice = 0, 0
	for i in ipairs(cubes) do
		local x, y, z, sx, sy, sz = W.Util.CubeFrame(cubes, i)
		local want = (m.PrimaryPart.CFrame * CFrame.new(x, y, z)).Position
		local found = 0
		for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
			local list = at[(math.floor(want.X * 2 + 0.5) + dx) .. "," .. (math.floor(want.Y * 2 + 0.5) + dy) .. "," .. (math.floor(want.Z * 2 + 0.5) + dz)]
			for _, p in ipairs(list or {}) do
				local s = p.Size
				if (p.CFrame.Position - want).Magnitude < 0.12 and math.abs(s.X - sx) + math.abs(s.Y - sy) + math.abs(s.Z - sz) < 0.01 then found += 1 end
			end
		end end end
		if found > 0 then n += 1 end
		if found > 1 then twice += 1 end
	end
	return n, twice, #cubes
end
local function sunk(W) -- the deepest a loose cube's middle lies under the ground while it falls (0 = the ground)
	local low = 0
	for _, p in ipairs((drawn(W))) do low = math.min(low, p.CFrame.Position.Y - math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2) end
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

------------------------------------------------------------------------------------------ 1. one part, all the way
for _, case in ipairs({ { "Wall", "Battlements" }, { "Room", "Pointed" }, { "Room", "Flat", "-6,4.5,-6,6,13.5,6" } }) do
	local W = world({})
	local label = case[1] .. " " .. case[2]
	local m = W:Part(case[1], "Stone", 1, case[2], CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 1, case[3])
	W:Run(0.1)
	local blocks, merged = drawn(W)
	check(#blocks > 15 and merged == 0, label .. ": not drawn in blocks at first")
	W:Run(1.5)
	blocks, merged = drawn(W)
	check(#blocks == 0 and merged == (case[1] == "Room" and 2 or 1), ("%s: %d parts and %d meshes once merged"):format(label, #blocks, merged))
	check(W:Idle(), label .. ": still running while nothing changes")
	local writes = W.Writes
	W:Run(1)
	check(W.Writes == writes, label .. ": writes while nothing changes")

	-- crumble over 6 s: what stands follows the health within half a second
	local cubes = W.Util.Cubes(case[1], "Stone", 1, case[2])
	local last = W.Util.Order(cubes, {}, case[3] and { { Min = Vector3.new(-6, 4.5, -6), Max = Vector3.new(6, 13.5, 6) } } or {}).Last
	local gapWorst = 0
	local low = 0
	for s = 1, 30 do
		local share = 1 - 0.99 * s / 30
		hurt(m, share, s // 3)
		W:Run(0.2, function() low = math.min(low, sunk(W)) end)
		if s % 5 == 0 then
			local n, twice = inPlace(W, m)
			local want = W.Util.Count(#cubes, last, share)
			gapWorst = math.max(gapWorst, math.abs(n - want))
			check(twice == 0, label .. ": cubes drawn twice")
			check(n >= want - 1 and n - want <= #cubes * 0.1, ("%s: %d cubes stand at %d%%, want %d"):format(label, n, share * 100, want))
		end
	end
	W:Run(3)
	check(low > -0.05, ("%s: loose cubes sink %.2f studs into the ground"):format(label, -low))
	local n = inPlace(W, m)
	check(n == last, ("%s: %d cubes left at 1%%, want the last %d"):format(label, n, last))
	check(W:Idle(), label .. ": still running during the hold")
	local _, copies = drawn(W)
	check(copies == 0, label .. ": the mesh is still there")
	m:SetAttribute("Health", 0)
	W:Run(2.2)
	check(#drawn(W) == 0, label .. ": " .. #drawn(W) .. " parts left when it is gone")
	check(W:Idle(), label .. ": still running when it is gone")
	-- back
	m:SetAttribute("Health", 1000)
	local lowest = {}
	W:Run(1.4)
	local half = inPlace(W, m)
	check(half > #cubes * 0.15 and half < #cubes * 0.8, label .. ": " .. half .. " of " .. #cubes .. " after 1.4 s of building")
	local t = 1.4
	while t < 6 do
		W:Run(0.1)
		t += 0.1
		local _, c = drawn(W)
		if c > 0 then break end
	end
	check(t > 2.4 and t < 3.8, ("%s: whole again after %.1f s"):format(label, t))
	W:Run(2)
	blocks, merged = drawn(W)
	check(#blocks == 0 and merged == (case[1] == "Room" and 2 or 1), label .. ": not one mesh again")
	local s = W.Controller.Stats()
	check(s.Singles == 0 and s.Split == 0 and s.Blocks == 0 and s.Moving == 0 and s.Used == 0, label .. ": the pool is short of " .. s.Used)
	check(W:Idle(), label .. ": still running when whole again")
	clean(W, label)
	-- the pool shrinks once it has been quiet for a while
	W:Run(W.Data.Pool.TrimAfter + 1)
	check(W.Controller.Stats().Made <= W.Data.Pool.Keep, label .. ": the pool keeps " .. W.Controller.Stats().Made)
	print(("%-18s %d cubes, last %d, off by at most %d while it crumbles, whole again in %.1f s"):format(label, #cubes, last, gapWorst, t))
end

------------------------------------------------------------------------------------------ 2. nothing can be merged: blocks
do
	local W = world({ NoUnion = true })
	local m = W:Part("Room", "Timber", 2, "Pointed", CFrame.new(0, 0, 0))
	W:Run(2)
	check(W.Warned ~= nil, "blocks: no warning")
	local s = W.Controller.Stats()
	check(s.LooksFailed == 1 and s.Blocks > 60 and s.Singles == 0, "blocks: not drawn in blocks")
	local whole = s.Blocks
	-- a cube that has gone never shows in its place again while the part only loses health
	local cubes = W.Util.Cubes("Room", "Timber", 2, "Pointed")
	local went, blinks = {}, 0
	local function watchBlink()
		local straight = {}
		for _, p in ipairs((drawn(W))) do
			if p.CFrame.UpVector.Y > 0.99999 and p.CFrame.LookVector.Z < -0.99999 and p.Color ~= W.Util.Color("Timber", "Core", 1) then table.insert(straight, p) end
		end
		for i in ipairs(cubes) do
			local x, y, z = W.Util.CubeFrame(cubes, i)
			y += 4.5
			local there = false
			for _, p in ipairs(straight) do
				local c, h = p.CFrame.Position, p.Size
				if math.abs(c.X - x) < h.X / 2 and math.abs(c.Y - y) < h.Y / 2 and math.abs(c.Z - z) < h.Z / 2 then there = true break end
			end
			if there and went[i] then blinks += 1 end
			if not there then went[i] = true end
		end
	end
	for k = 1, 30 do hurt(m, 1 - 0.99 * k / 30, k // 3) W:Run(0.2, k % 6 < 2 and watchBlink or nil) if k % 6 == 1 then table.clear(went) end end
	check(blinks == 0, "blocks: cubes blink: " .. blinks)
	W:Run(3)
	s = W.Controller.Stats()
	check(s.Singles == 0 and s.Blocks > 0 and s.Blocks < 20, "blocks: " .. s.Blocks .. " blocks at 1%")
	m:SetAttribute("Health", 0)
	W:Run(2.5)
	check(#drawn(W) == 0, "blocks: parts left when gone")
	m:SetAttribute("Health", 1000)
	W:Run(5)
	s = W.Controller.Stats()
	check(s.Blocks == whole and s.Used == s.Blocks + 7, ("blocks: %d blocks again, was %d, %d parts out"):format(s.Blocks, whole, s.Used))
	check(W:Idle(), "blocks: still running")
	clean(W, "blocks")
	print(("without merging: %d blocks whole, back to %d"):format(whole, s.Blocks))
end

------------------------------------------------------------------------------------------ 3. first seen damaged; removed; turned round
do
	local W = world({})
	local a = W:Part("Wall", "Marble", 1, "Battlements", CFrame.new(0, 0, 0), 0.5)
	local b = W:Part("Room", "Marble", 1, "Flat", CFrame.new(30, 0, 0), 0)
	W:Run(0.2)
	check(W.Movers.Count() == 0, "first seen damaged: cubes fly")
	local s = W.Controller.Stats()
	check(s.Blocks + s.Singles > 0, "first seen damaged: not drawn")
	W:Run(2)
	check(W.Movers.Count() == 0 and W:Idle(), "first seen damaged: not at rest")
	-- with its look merged, a second one comes in as cubes, exactly as many as its health says
	local c = W:Part("Wall", "Marble", 1, "Battlements", CFrame.new(60, 0, 0), 1)
	W:Run(2)
	local d = W:Part("Wall", "Marble", 1, "Battlements", CFrame.new(0, 0, 40), 0.5)
	W:Run(0.3)
	local cubes = W.Util.Cubes("Wall", "Marble", 1, "Battlements")
	local n, twice = inPlace(W, d)
	check(n == W.Util.Count(#cubes, 8, 0.5) and twice == 0 and W.Movers.Count() == 0, "first seen damaged, merged look: " .. n .. " cubes")
	-- removed in the middle of crumbling and of building
	hurt(c, 0.6, 1)
	W:Run(0.5)
	check(W.Movers.Count() > 0, "removed: nothing was flying")
	W:Remove(c)
	W:Run(0.1)
	check(inPlace(W, c) == 0, "removed: its cubes still stand")
	d:SetAttribute("Health", 1000)
	W:Run(0.8)
	W:Remove(d)
	W:Run(0.1)
	check(inPlace(W, d) == 0, "removed while building: its cubes still stand")
	W:Remove(a)
	W:Remove(b)
	W:Run(3)
	s = W.Controller.Stats()
	check(s.Parts == 0 and s.Used == 0 and s.Moving == 0 and s.Split == 0 and s.Singles == 0 and s.Blocks == 0, "removed: the pool is short of " .. s.Used)
	check(W:Idle(), "removed: still running")
	-- health that turns round while it builds, again and again
	local e = W:Part("Room", "Stone", 1, "Pointed", CFrame.new(0, 0, 0), 1)
	W:Run(2)
	math.randomseed(5)
	for k = 1, 40 do
		if math.random() < 0.6 then hurt(e, math.random() * 0.9, k) else e:SetAttribute("Health", 1000 * math.random()) end
		W:Run(math.random() * 0.7)
		local _, tw = inPlace(W, e)
		check(tw == 0, "turned round: cubes drawn twice")
	end
	hurt(e, 0.4, 1)
	W:Run(4)
	local pointed = W.Util.Cubes("Room", "Stone", 1, "Pointed")
	n = inPlace(W, e)
	check(n == W.Util.Count(#pointed, 28, 0.4), ("turned round: %d cubes at 40%%, want %d"):format(n, W.Util.Count(#pointed, 28, 0.4)))
	-- moved while damaged, another style, off screen, merged looks off and on
	e.PrimaryPart.CFrame = CFrame.new(20, 4.5, 5)
	W:Run(0.5)
	check(inPlace(W, e) == n, "moved: " .. inPlace(W, e) .. " cubes")
	W.OnScreen = false
	W.Camera.CFrame = CFrame.new(0, 12, 120)
	e:SetAttribute("Health", 0)
	W:Run(1)
	check(W.Movers.Count() == 0, "off screen: cubes fly")
	e:SetAttribute("Health", 1000)
	W:Run(5)
	local _, merged = drawn(W)
	check(merged == 2, "off screen: not whole again")
	W.Workspace:SetAttribute("CubeBake", false)
	W:Run(1)
	s = W.Controller.Stats()
	check(s.Blocks > 60 and s.Merged == 0, "merged looks off: still merged")
	W.Workspace:SetAttribute("CubeBake", true)
	W:Run(1)
	s = W.Controller.Stats()
	check(s.Blocks == 0 and s.Merged == 1 and s.Used == 0, "merged looks on: not merged")
	W:Remove(e)
	W:Run(0.2)
	-- it carries something and is hit when half of it is back: it builds up to its last row and all four posts
	W.OnScreen = true
	W.Camera.CFrame = CFrame.new(0, 12, 30)
	local f = W:Part("Room", "Stone", 1, "Flat", CFrame.new(0, 0, 0), 1, "-6,4.5,-6,6,13.5,6")
	W:Run(2)
	hurt(f, 0, 1)
	W:Run(3)
	f:SetAttribute("Health", 1000)
	W:Run(1.4)
	hurt(f, 0.01, 2)
	W:Run(4)
	check(inPlace(W, f) == 48, "hit half built, with something on top: " .. inPlace(W, f) .. " stand, want the last 48")
	W:Remove(f)
	W:Run(3)
	-- a cube called back in the middle of its flight falls from where it is, one that hasn't left just goes
	local P, M, rec = W.Pool, W.Movers, {}
	local lost, landed = 0, M.Landed
	local wasLost = M.Lost
	M.Lost = function() lost += 1 end
	local used = P.Used
	local o, late = P.Take(1.4, 1.4, 1.4, roblox.Color3.new(1, 1, 1)), P.Take(1.4, 1.4, 1.4, roblox.Color3.new(1, 1, 1))
	M.Fly(o, 0, -0.75, 0, CFrame.new(6, 8, 0), 0, rec, 1)
	M.Fly(late, 0, -0.75, 0, CFrame.new(6, 8, 0), 1, rec, 2)
	for _ = 1, 12 do M.Step(1 / 60) P.Flush() end
	local before = o.P.CFrame.Position
	check(M.Recall(rec, 2) == 2 and lost == 2, "called back: " .. lost .. " of 2")
	M.Step(1 / 60)
	P.Flush()
	check((o.P.CFrame.Position - before).Magnitude < 0.2, ("called back: it jumps %.2f studs"):format((o.P.CFrame.Position - before).Magnitude))
	check(late.P.CFrame.Position.Y > 6000 and M.Count() == 1, "called back before it left: it shows")
	local lowest = 99
	for _ = 1, 120 do
		M.Step(1 / 60)
		P.Flush()
		lowest = math.min(lowest, o.P.CFrame.Position.Y - o.P.Size.Y / 2)
	end
	check(lowest > -0.05 and M.Count() == 0 and P.Used == used, ("called back: lowest %.2f, %d parts out"):format(lowest, P.Used - used))
	M.Lost, M.Landed = wasLost, landed
	clean(W, "the odd cases")
	print("first seen damaged, removed, turned round, moved, off screen: done")
end

------------------------------------------------------------------------------------------ 4. sixty parts, five breaking
for _, q in ipairs({ { "High", { Level = 10 } }, { "Normal", {} }, { "Low", { LowFx = true } }, { "Phone", { Phone = true } }, { "Normal", { NoUnion = true } } }) do
	local W = world(q[2])
	local breaking, all = {}, {}
	W.Workspace:SetAttribute("CubeTest", "sim")
	for k = 1, 60 do
		local room = k % 5 < 3
		local m = W:Part(room and "Room" or "Wall", ({ "Stone", "Timber", "Sandstone", "Marble" })[k % 4 + 1], k,
			room and (k % 5 == 0 and "Pointed" or "Flat") or "Battlements", CFrame.new((k % 10) * 14 - 70, 0, -(k // 10) * 14))
		table.insert(all, m)
		if k <= 5 then table.insert(breaking, m) end
	end
	W:Run(12)
	local quiet = W.Controller.Stats()
	local cap = W.Data.Quality[q[1]]
	check(quiet.Quality == q[1], "quality is " .. quiet.Quality .. ", want " .. q[1])
	W.Worst, W.Spent, W.Frames, W.Writes, W.Moves, W.MaxMoves = 0, 0, 0, 0, 0, 0
	local most = { Singles = 0, Moving = 0, Split = 0, Blocks = 0, Used = 0 }
	local function watch()
		local s = W.Controller.Stats()
		for k in pairs(most) do most[k] = math.max(most[k], s[k]) end
	end
	for s = 1, 30 do
		for i, m in ipairs(breaking) do hurt(m, 1 - 0.99 * s / 30, s // 3 + i) end
		W:Run(0.2, watch)
	end
	W:Run(3, watch)
	for _, m in ipairs(breaking) do m:SetAttribute("Health", 0) end
	W:Run(2, watch)
	for _, m in ipairs(breaking) do m:SetAttribute("Health", 1000) end
	W:Run(5, watch)
	local frames, writes, worst, avg, moves = W.Frames, W.Writes, W.Worst, W.Spent / W.Frames, W.Moves
	check(most.Moving <= cap.Moving, q[1] .. ": " .. most.Moving .. " cubes in the air")
	check(most.Split <= cap.Split, q[1] .. ": " .. most.Split .. " parts in cubes")
	check(most.Singles <= cap.Singles, q[1] .. ": " .. most.Singles .. " cubes stand singly")
	local s = W.Controller.Stats()
	check(s.Blocks == quiet.Blocks and s.Merged == quiet.Merged and s.Singles == 0 and s.Used == quiet.Used, q[1] .. ": not back as it was")
	print(("60 parts, %s%s: at rest %d blocks + %d merged copies; at most %d single, %d in %d parts' cubes, %d in the air, %d pooled parts out; %.3f ms a frame (worst %.2f), %.0f moves and %.0f writes a frame, at most %d moves"):format(
		q[1], q[2].NoUnion and " (nothing merges)" or "", quiet.Blocks, quiet.Merged, most.Singles, most.Singles, most.Split, most.Moving, most.Used,
		avg * 1000, worst * 1000, moves / frames, writes / frames, W.MaxMoves))
	check(#W.Lines >= 15, q[1] .. ": the meter printed " .. #W.Lines .. " lines")
	if q[1] == "Normal" and not q[2].NoUnion then print("  " .. W.Lines[#W.Lines - 8]) end
	-- all of them at once, straight to nothing and back: a lump, still in the caps
	most.Moving = 0
	for i, m in ipairs(all) do hurt(m, 0, i) end
	W:Run(3, watch)
	check(#drawn(W) == 0, q[1] .. ": " .. #drawn(W) .. " parts left when all are gone")
	for _, m in ipairs(all) do m:SetAttribute("Health", 1000) end
	W:Run(6, watch)
	s = W.Controller.Stats()
	check(most.Moving <= cap.Moving and s.Blocks == quiet.Blocks and s.Merged == quiet.Merged and s.Used == quiet.Used, q[1] .. ": not back after all fell")
	for _, m in ipairs(all) do W:Remove(m) end
	W.Workspace:SetAttribute("CubeTest", nil)
	W:Run(3)
	s = W.Controller.Stats()
	check(s.Used == 0 and s.Moving == 0 and s.Merged == 0, q[1] .. ": the pool is short of " .. s.Used)
	check(W:Idle(), q[1] .. ": still running after the clear")
	W:Run(W.Data.Pool.TrimAfter + 1)
	check(W.Controller.Stats().Made == 0, q[1] .. ": parts kept after the clear")
	clean(W, q[1])
end

------------------------------------------------------------------------------------------ 5. the admin test itself
do
	local W = world({})
	local T = W.Data.Test
	local root = { Name = "HumanoidRootPart", Position = Vector3.new(5, 3, 20), CFrame = CFrame.new(5, 3, 20) }
	W.Player.Raw.P.Character = { FindFirstChild = function() return root end }
	W.RunState:SetAttribute("State", "Idle")
	check(W.Test.Ring(W.Player) == false, "the ring stands outside a run")
	W.RunState:SetAttribute("State", "Wave")
	check(type(W.Test.Ring(W.Player)) == "string", "the ring says nothing")
	W:Run(T.Empty + 1)
	local folder = W.Workspace:FindFirstChild(T.Folder)
	local boxes = {}
	for m in pairs(folder.Raw.Kids) do table.insert(boxes, m) end
	check(#boxes == 60, "the ring has " .. #boxes .. " parts")
	local overlaps, joined = 0, 0
	local function span(m) -- on the world's axes
		local b = m.PrimaryPart
		local h, r, l = b.Size / 2, b.CFrame.RightVector, b.CFrame.LookVector
		local x, z = math.abs(r.X) * h.X + math.abs(l.X) * h.Z, math.abs(r.Z) * h.X + math.abs(l.Z) * h.Z
		local p = b.CFrame.Position
		return p.X - x, p.X + x, p.Y - h.Y, p.Y + h.Y, p.Z - z, p.Z + z
	end
	for i, a in ipairs(boxes) do
		local ax0, ax1, ay0, ay1, az0, az1 = span(a)
		check(ay0 > -0.01, "a part is in the ground")
		local touches = 0
		for j, b in ipairs(boxes) do
			if i ~= j then
				local x0, x1, y0, y1, z0, z1 = span(b)
				local x, y, z = math.min(ax1, x1) - math.max(ax0, x0), math.min(ay1, y1) - math.max(ay0, y0), math.min(az1, z1) - math.max(az0, z0)
				if x > 0.01 and y > 0.01 and z > 0.01 then overlaps += 1 end
				if y > 0.01 and ((math.abs(x) < 0.01 and z > 1) or (math.abs(z) < 0.01 and x > 1)) then touches += 1 end
			end
		end
		if a:GetAttribute("Shape") == "Wall" and touches >= 2 then joined += 1 end
	end
	check(overlaps == 0, "the ring's parts overlap: " .. overlaps)
	check(joined == 24, "walls joined at both ends: " .. joined)
	W:Run(T.Settle + T.Crumble / 2)
	local hurtNow = 0
	for _, m in ipairs(boxes) do
		if m:GetAttribute("Health") < 1000 then
			hurtNow += 1
			local p = m.PrimaryPart.CFrame
			check(p.LookVector.Z > 0.99, "a part on the wrong side breaks") -- the player stands at +Z
			check((p * m:GetAttribute("LastHit")).Z > p.Position.Z, "hit from inside")
		end
	end
	check(hurtNow == T.Breaking, hurtNow .. " parts break")
	W:Run((T.Crumble + T.Hold + T.Gone + T.Rebuild + T.Rest) * T.Rounds + T.Settle)
	check(W.Workspace:GetAttribute("CubeTest") == nil, "the test isn't over")
	for _, m in ipairs(boxes) do check(m:GetAttribute("Health") == 1000 and m.PrimaryPart.CanCollide, "a part isn't whole after the test") end
	W.Test.One(W.Player)
	W:Run(T.Settle + T.Crumble + T.Hold + 1)
	local gone, solid = 0, 0
	for m in pairs(W.Workspace:FindFirstChild(T.Folder).Raw.Kids) do
		if m:GetAttribute("Health") == 0 then gone += 1 end
		if m.PrimaryPart.CanCollide then solid += 1 end
	end
	check(gone == 3 and solid == 0, "one wall: " .. gone .. " gone, " .. solid .. " still solid")
	W.RunState:SetAttribute("State", "GameOver")
	W:Run(3)
	local s = W.Controller.Stats()
	check(W.Workspace:FindFirstChild(T.Folder) == nil and s.Parts == 0 and s.Used == 0 and s.Merged == 0, "not cleared when the run ends")
	check(W:Idle(), "the test: still running after the clear")
	clean(W, "the test")
	print("the admin test: 60 parts joined, 5 break on the player's side, over, cleared with the run")
end

print(("%d checks, %d failed"):format(checks, failed))
if failed > 0 then require("@lune/process").exit(1) end
