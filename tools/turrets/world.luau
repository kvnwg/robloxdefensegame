--!nocheck
-- world.luau: a small pretend client, so the shows of the new turrets (Controllers.TurretShowController, TurretFx, TurretShows)
-- and the held monsters (TurretFx.Held with the real EnemyAnimController) run outside Studio. Used by film.luau and
-- show_tests.luau, from the repo root. Real: every script it loads, all the maths. Pretend: Instances (tables with signals and
-- attributes), the clock, sound, camera shake, a flat floor. Particles are counted and drawn as puffs.
--   W.Now, W.Step(dt), W.Place(id, cf) -> placed model, W.Monster(pos, facing, o) -> model, W.Send(model, name, args...)
--   W.Made (Instances made so far), W.Sounds, W.Shakes, W.Puffs, W.Warns
--   W.Combos = true before W.Start: with coats and set-offs (GameConfig.Combos)
--   W.Castle() before W.Start: with a castle's special rooms (Controllers.CastleRoomsController)   W.Tag(inst, tag)
--   W.OnWrite(inst, property, value), W.OnBulk(parts, cframes): called with every write and every BulkMoveTo
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local L = require("../gadgets/loader")
local Stub = require("./stub")
local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local W = { Now = 1000, Made = 0, Sounds = {}, Shakes = {}, Puffs = {}, Warns = {}, Bulk = 0, Moved = 0, FloorY = 0, Boxes = {} }

---------------------------------------------------------------- signals and Instances
local function Signal()
	local s = { Fns = {} }
	function s:Connect(fn)
		local c = { Fn = fn }
		function c:Disconnect() c.Fn = nil end
		table.insert(s.Fns, c)
		return c
	end
	function s:Fire(...)
		for _, c in ipairs(table.clone(s.Fns)) do if c.Fn then c.Fn(...) end end
	end
	return s
end
W.Signal = Signal

local ISA = {
	Part = { "BasePart" }, WedgePart = { "BasePart" }, UnionOperation = { "BasePart" }, PointLight = { "Light" }, SpotLight = { "Light" },
	Model = { "PVInstance" }, Motor6D = { "JointInstance" }, Weld = { "JointInstance" }, Frame = { "GuiObject" }, TextLabel = { "GuiObject" }, ImageLabel = { "GuiObject" },
	TextButton = { "GuiObject", "GuiButton" }, UIListLayout = { "UIGridStyleLayout" },
}
local PART = { Size = Vector3.new(4, 1, 2), CFrame = CFrame.new(), Transparency = 0, LocalTransparencyModifier = 0, Color = Color3.new(0.6, 0.6, 0.6),
	Material = Enum.Material.Plastic, Shape = Enum.PartType.Block, Reflectance = 0 }
local DEFAULT = {
	Part = PART, WedgePart = PART, UnionOperation = PART,
	Attachment = { CFrame = CFrame.new() }, Motor6D = { C0 = CFrame.new(), C1 = CFrame.new(), Transform = CFrame.new() },
	Beam = { Enabled = true, Width0 = 1, Width1 = 1 }, ParticleEmitter = { Enabled = true }, Weld = { C0 = CFrame.new(), C1 = CFrame.new() },
}
local EVENTS = {}
for _, k in ipairs({ "AttributeChanged", "ChildAdded", "ChildRemoved", "OnClientEvent", "AncestryChanged", "MouseButton1Down", "Activated", "MouseEnter", "MouseLeave",
	"InputBegan", "Triggered", "DescendantAdded", "DescendantRemoving" }) do EVENTS[k] = true end
local M = {} -- methods
local GUI = { Frame = true, TextLabel = true, TextButton = true, ImageLabel = true }
local Mock = {}
local raw = setmetatable({}, { __mode = "k" }) -- instance -> its table

Mock.__index = function(self, k)
	local d = raw[self]
	if M[k] then return M[k] end
	local v = d.Props[k]
	if v ~= nil then return v end
	if k == "Position" and d.Props.CFrame then return d.Props.CFrame.Position end
	if EVENTS[k] then
		d.Signals[k] = d.Signals[k] or Signal()
		return d.Signals[k]
	end
	for _, c in ipairs(d.Kids) do if raw[c].Props.Name == k then return c end end
	local def = DEFAULT[d.Class]
	return def and def[k]
end
Mock.__newindex = function(self, k, v)
	local d = raw[self]
	if k == "Parent" then
		local old = d.Props.Parent
		if old == v then return end
		if old then
			local kids = raw[old].Kids
			table.remove(kids, table.find(kids, self))
		end
		d.Props.Parent = v
		if v then table.insert(raw[v].Kids, self) end
		if old and raw[old].Signals.ChildRemoved then raw[old].Signals.ChildRemoved:Fire(self) end
		if v and raw[v].Signals.ChildAdded then raw[v].Signals.ChildAdded:Fire(self) end
		return
	end
	if k == "Position" and typeof(v) ~= "UDim2" and not GUI[d.Class] then -- (a gui's is only kept)
		d.Props.CFrame = CFrame.new(v) * (self.CFrame or CFrame.new()).Rotation
		return
	end
	if W.OnWrite then W.OnWrite(self, k, v) end -- (crowd_of_shows.luau counts them)
	d.Props[k] = v
	if next(d.Signals) then
		local s = d.Signals["A_P_" .. k]
		if s then s:Fire() end
	end
end
Mock.__tostring = function(self) return raw[self].Props.Name end

local loose = {} -- (Welds: a loose cube on a monster, TurretFx.Coats)
local function new(class)
	W.Made += 1
	local self = setmetatable({}, Mock)
	if class == "Weld" then table.insert(loose, self) end
	raw[self] = { Class = class, Props = { ClassName = class, Name = class }, Kids = {}, Attrs = {}, Signals = {} }
	return self
end
function M:GetChildren() return table.clone(raw[self].Kids) end
function M:GetDescendants()
	local out = {}
	local function walk(i) for _, c in ipairs(raw[i].Kids) do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function M:FindFirstChild(name) for _, c in ipairs(raw[self].Kids) do if c.Name == name then return c end end return nil end
M.WaitForChild = function(self, name) return self[name] or error("no " .. name .. " in " .. self.Name) end
-- (Camera) a point of the world in pixels of the screen, and whether it is on it
function M:WorldToViewportPoint(at)
	local p, vp = self.CFrame:PointToObjectSpace(at), self.ViewportSize
	local k = vp.Y / 2 / math.tan(math.rad(self.FieldOfView) / 2) / math.max(-p.Z, 1e-3)
	local x, y = vp.X / 2 + p.X * k, vp.Y / 2 - p.Y * k
	return Vector3.new(x, y, -p.Z), p.Z < 0 and x >= 0 and y >= 0 and x <= vp.X and y <= vp.Y
end
function M:IsA(class)
	local own = raw[self].Class
	return own == class or class == "Instance" or (ISA[own] ~= nil and table.find(ISA[own], class) ~= nil)
end
function M:FindFirstChildWhichIsA(class) for _, c in ipairs(raw[self].Kids) do if c:IsA(class) then return c end end return nil end
M.FindFirstChildOfClass = M.FindFirstChildWhichIsA
function M:IsDescendantOf(o) local p = self.Parent while p do if p == o then return true end p = p.Parent end return false end
function M:GetAttribute(n) return raw[self].Attrs[n] end
function M:GetAttributes() return table.clone(raw[self].Attrs) end
function M:SetAttribute(n, v)
	local d = raw[self]
	if d.Attrs[n] == v then return end
	d.Attrs[n] = v
	if d.Signals["A_" .. n] then d.Signals["A_" .. n]:Fire() end
	if d.Signals.AttributeChanged then d.Signals.AttributeChanged:Fire(n) end
end
function M:GetAttributeChangedSignal(n)
	local s = raw[self].Signals
	s["A_" .. n] = s["A_" .. n] or Signal()
	return s["A_" .. n]
end
function M:GetPropertyChangedSignal(n) return M.GetAttributeChangedSignal(self, "P_" .. n) end
function M:Destroy()
	for _, c in ipairs(self:GetChildren()) do c:Destroy() end
	self.Parent = nil
end
function M:GetPivot() return self.PrimaryPart and self.PrimaryPart.CFrame or CFrame.new() end
function M:PivotTo(cf)
	local rel = cf * self:GetPivot():Inverse()
	for _, p in ipairs(self:GetDescendants()) do if p:IsA("BasePart") then p.CFrame = rel * p.CFrame end end
end
-- (as Roblox: parts, joints and where they are, about the pivot; W.Monster's welds too)
function M:GetScale() return raw[self].Scale or 1 end
function M:ScaleTo(k)
	local d = raw[self]
	local f = k / (d.Scale or 1)
	d.Scale = k
	local mid = self:GetPivot()
	local function by(cf) return cf.Rotation + cf.Position * f end
	for _, p in ipairs(self:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Size *= f
			p.CFrame = mid * by(mid:ToObjectSpace(p.CFrame))
		elseif p:IsA("Motor6D") then
			p.C0, p.C1 = by(p.C0), by(p.C1)
		end
	end
	for _, w in ipairs(d.Welds or {}) do w.Off = by(w.Off) end
end
-- (a model with joints is solved every step wherever it stands: W.Rig, and every Clone of one)
local rigs = setmetatable({}, { __mode = "k" })
function W.Rig(m, joints, welds)
	raw[m].Joints, raw[m].Welds = joints, welds
	rigs[m] = true
end
function M:Clone()
	local map = {}
	local function twin(i)
		local d = raw[i]
		local c = new(d.Class)
		map[i] = c
		local e = raw[c]
		for k, v in pairs(d.Props) do if k ~= "Parent" then e.Props[k] = v end end
		for k, v in pairs(d.Attrs) do e.Attrs[k] = v end
		e.Scale = d.Scale
		for _, kid in ipairs(d.Kids) do twin(kid).Parent = c end
		return c
	end
	local c = twin(self)
	for i, n in pairs(map) do
		for _, k in ipairs({ "PrimaryPart", "Part0", "Part1" }) do
			if map[raw[i].Props[k]] then raw[n].Props[k] = map[raw[i].Props[k]] end
		end
		if raw[i].Joints then
			local joints, welds = {}, {}
			for _, j in ipairs(raw[i].Joints) do table.insert(joints, { J = map[j.J], P0 = map[j.P0], P1 = map[j.P1] }) end
			for _, w in ipairs(raw[i].Welds) do table.insert(welds, { P = map[w.P], To = map[w.To], Off = w.Off }) end
			W.Rig(n, joints, welds)
		end
	end
	return c
end
function M:Emit(n) -- a ParticleEmitter: kept as a puff for the pictures
	table.insert(W.Puffs, { At = W.Now, Pos = self.Parent.CFrame.Position, N = n, Size = self.Size.Keypoints[1].Value, To = self.Size.Keypoints[#self.Size.Keypoints].Value,
		Life = self.Lifetime.Max, Color = self.Color.Keypoints[1].Value, Spark = self.LightEmission > 0.5 })
end
function M:GetServerTimeNow() return W.Now end
function M:BulkMoveTo(parts, cfs)
	W.Bulk += 1
	W.Moved += #parts
	if W.OnBulk then W.OnBulk(parts, cfs) end
	for i, p in ipairs(parts) do raw[p].Props.CFrame = cfs[i] end
end
-- (the floor, and W.Boxes: { x0, x1, y0, y1, z0, z1 } each)
function M:Raycast(from, dir)
	local y = W.FloorAt and W.FloorAt(from) or W.FloorY
	local first = from.Y + dir.Y < y and from.Y >= y and (from.Y - y) / -dir.Y or nil
	for _, b in ipairs(W.Boxes) do
		local a, z = 0, first or 1
		for i, e in ipairs({ { from.X, dir.X }, { from.Y, dir.Y }, { from.Z, dir.Z } }) do
			local lo, hi = b[i * 2 - 1], b[i * 2]
			if math.abs(e[2]) < 1e-9 then
				if e[1] < lo or e[1] > hi then z = -1 end
			else
				local p, q = (lo - e[1]) / e[2], (hi - e[1]) / e[2]
				a, z = math.max(a, math.min(p, q)), math.min(z, math.max(p, q))
			end
		end
		if a > 0 and a <= z then first = a end -- (from inside one: nothing, as in Roblox)
	end
	if not first then return nil end
	local floor = from.Y + dir.Y * first <= y + 1e-6
	return { Position = floor and Vector3.new(from.X + dir.X * first, y, from.Z + dir.Z * first) or from + dir * first, Distance = dir.Magnitude * first }
end
function M:FireServer(...) if W.OnServer then W.OnServer(self.Name, ...) end end
W.New = new

-- an Instance built with the real builders (Lune's), as a pretend one
local function copy(inst, scale, map)
	local m = new(inst.ClassName)
	map[inst] = m
	m.Name = inst.Name
	for k, v in pairs(inst:GetAttributes()) do m:SetAttribute(k, v) end
	if inst:IsA("BasePart") then
		for _, k in ipairs({ "Transparency", "Color", "Material", "Reflectance" }) do m[k] = inst[k] end
		if inst.ClassName == "Part" then m.Shape = inst.Shape end
		m.Size = inst.Size * scale
		m.CFrame = CFrame.new(inst.CFrame.Position * scale) * inst.CFrame.Rotation
	elseif inst.ClassName == "Attachment" then
		m.CFrame = CFrame.new(inst.CFrame.Position * scale) * inst.CFrame.Rotation
	end
	for _, c in ipairs(inst:GetChildren()) do copy(c, scale, map).Parent = m end
	return m
end
function W.Copy(inst, scale)
	local map = {}
	local m = copy(inst, scale or 1, map)
	for real, mock in pairs(map) do
		if real.ClassName == "Model" and real.PrimaryPart then mock.PrimaryPart = map[real.PrimaryPart] end
	end
	return m
end

---------------------------------------------------------------- the game's scripts
local ws, RS, remotes = new("Workspace"), new("ReplicatedStorage"), new("Folder")
W.RunState = new("Folder") -- (its attributes, as the server sets them: IsNight)
W.RunState.Name, W.RunState.Parent = "RunState", RS
ws.Name, remotes.Name, remotes.Parent = "Workspace", "Remotes", RS
W.Workspace, W.RS = ws, RS
for _, name in ipairs({ "Placed", "Enemies", "Map" }) do
	local f = new("Folder")
	f.Name, f.Parent = name, ws
end
local cam = new("Camera")
cam.CFrame, cam.FieldOfView, cam.ViewportSize = CFrame.new(0, 20, -60) * CFrame.Angles(0, math.pi, 0), 70, roblox.Vector2.new(1280, 720)
ws.CurrentCamera, ws.Terrain = cam, new("Terrain")
W.Camera = cam
local remote = new("UnreliableRemoteEvent")
remote.Name, remote.Parent = "TurretShow", remotes
W.Remote = remote
local player = new("Player")
player.UserId = 7
local gui = new("PlayerGui") -- (shows that draw over the screen: TurretFx.Crayon, Lens)
gui.Parent = player
player.PlayerGui = gui
W.Player = player
local render, beat = Signal(), Signal()

-- the shared modules once more, with pretend Instances
local fakeRoblox = setmetatable({ Instance = { new = new }, implementMethod = function() end, implementProperty = function() end }, { __index = roblox })
local mods = { ["@lune/fs"] = fs, ["@lune/luau"] = luau, ["@lune/serde"] = serde, ["@lune/process"] = process, ["@lune/roblox"] = fakeRoblox }
local C = luau.load(fs.readFile("tools/gadgets/loader.luau"), { debugName = "client loader", environment = setmetatable({ require = function(n) return mods[n] end }, { __index = getfenv and getfenv() or _G }) })()
RS.Shared = C.shared
local SERVICES = {
	ReplicatedStorage = RS, Players = { LocalPlayer = player, GetPlayers = function() return { player } end },
	RunService = { RenderStepped = render, Heartbeat = beat, IsStudio = function() return true end },
	UserInputService = { TouchEnabled = false, MouseEnabled = true, KeyboardEnabled = true }, -- (W.Touch() = a phone)
	-- (as the light of preview.js)
	CollectionService = { GetTagged = function(_, tag) return table.clone(W.Tagged[tag] or {}) end,
		GetInstanceAddedSignal = function(_, tag) return W.TagSignal(tag, "Added") end, GetInstanceRemovedSignal = function(_, tag) return W.TagSignal(tag, "Removed") end },
	Lighting = { GetSunDirection = function() return roblox.Vector3.new(14, 44, -36).Unit end, GetMoonDirection = function() return roblox.Vector3.new(14, 44, -36).Unit end },
}
W.Tagged = {}
local tags = {}
function W.TagSignal(tag, what)
	tags[tag .. what] = tags[tag .. what] or Signal()
	return tags[tag .. what]
end
function W.Tag(inst, tag)
	W.Tagged[tag] = W.Tagged[tag] or {}
	table.insert(W.Tagged[tag], inst)
	W.TagSignal(tag, "Added"):Fire(inst)
end
function W.Touch()
	local u = SERVICES.UserInputService
	u.TouchEnabled, u.MouseEnabled, u.KeyboardEnabled = true, false, false
end
local env = C.env
env.game = { GetService = function(_, n) return SERVICES[n] or error("no service " .. n) end }
env.workspace = ws
env.RaycastParams = { new = function() return {} end }
env.warn = function(...)
	table.insert(W.Warns, table.concat({ ... }, " "))
	print("WARN", ...)
end
env.os = setmetatable({ clock = function() return W.Now end }, { __index = os })
env.task = { spawn = function(f, ...) coroutine.wrap(f)(...) end, defer = function(f, ...) coroutine.wrap(f)(...) end,
	wait = function() if coroutine.isyieldable() then coroutine.yield() end end,
	delay = function(s, f, ...) table.insert(W.Later, { At = W.Now + (s or 0), Fn = f, Args = table.pack(...) }) end }
W.Later = {}

local ROOT = "src/StarterPlayer/StarterPlayerScripts/Controllers"
local STUBS = {
	TurretAimController = { Track = function() end, Untrack = function() end }, -- (nobody turns a head here)
	UIKit = {}, HitStopController = { Clock = function() return W.Now end, TimeScale = function() return 1 end },
	AudioController = { PlayAt = function(name, pos, o) table.insert(W.Sounds, { At = W.Now, Name = name, Pos = pos, Volume = o and o.Volume or 1, Speed = o and o.Speed }) end },
	CameraShakeController = { ShakeAt = function(pos, i, s, r) table.insert(W.Shakes, { At = W.Now, Pos = pos, Intensity = i, Seconds = s, Range = r }) end },
}
local controllers = new("Folder")
local cache, loading = {}, {}
local function requireAny(inst)
	if inst.__path then return C.requireInst(inst) end -- (a shared module)
	if cache[inst] ~= nil then return cache[inst] end
	local d = raw[inst]
	if d.Stub then return d.Stub end
	assert(not loading[inst], "modules require each other: " .. inst.Name)
	loading[inst] = true
	local e = {}
	for k, v in pairs(env) do e[k] = v end
	e.script, e.require = inst, requireAny
	local r = luau.load(d.Source, { debugName = d.Path, environment = setmetatable(e, { __index = _G }) })()
	cache[inst] = r
	return r
end
local function scan(folder, path, only)
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then
			local d = new("Folder")
			d.Name, d.Parent = f, folder
			scan(d, sub)
		elseif f:match("%.lua$") and (not only or only[f:match("^(%w+)")]) then
			local m = new("ModuleScript")
			m.Name, m.Parent = f:match("^(%w+)"), folder
			raw[m].Path, raw[m].Source = sub, fs.readFile(sub) -- (read now: reading later would yield)
		end
	end
end
scan(controllers, ROOT, { TurretShowController = true, EnemyAnimController = true })
for name, t in pairs(STUBS) do
	local m = new("ModuleScript")
	m.Name, m.Parent = name, controllers
	raw[m].Stub = t
end
W.Require = function(path)
	local at = controllers
	for name in path:gmatch("[^.]+") do at = at:WaitForChild(name) end
	return requireAny(at)
end
-- a show that isn't in the game (example.luau)
function W.AddShow(id, source)
	local m = new("ModuleScript")
	m.Name, m.Parent = id, controllers:WaitForChild("TurretShows")
	raw[m].Path, raw[m].Source = id, source
end
-- the real script instead of a pretend one, or one that isn't loaded here (cockpit.luau). Before W.Start.
function W.Real(name)
	local old = controllers:FindFirstChild(name)
	if old then old:Destroy() end
	local m = new("ModuleScript")
	m.Name, m.Parent = name, controllers
	raw[m].Path = ROOT .. "/" .. name .. ".lua"
	raw[m].Source = fs.readFile(raw[m].Path)
end
W.Controllers = controllers
-- the special rooms of a castle (replay.luau's o.Castle): the real CastleRoomsController; the parts themselves aren't drawn here
function W.Castle(drop)
	W.Shared("Data", "GameConfig").Castle.On = true
	local m = new("ModuleScript")
	m.Name, m.Parent = "CastleCubesController", controllers
	raw[m].Stub = { DropOf = drop or function() return 0 end }
	W.Real("CastleRoomsController")
	W.RoomsOn = true
end
W.Inside = { ISA = ISA, DEFAULT = DEFAULT, M = M, raw = raw, SERVICES = SERVICES, env = env, Beat = beat, RS = RS, Remotes = remotes }
W.Shared = function(folder, name) return C.requireInst(C.shared[folder][name]) end

---------------------------------------------------------------- turrets and monsters
local ItemModels = L.requireInst(L.shared.Util.ItemModels)
local Catalog = W.Shared("Util", "ItemCatalog")
local shows = 0

-- A placed turret (its foot on y): cf = where its foot stands and faces. o = changes to its item, o.Owner = another player's UserId.
function W.Place(id, cf, o)
	local item = table.clone(Stub.Item(id))
	for k, v in pairs(o or {}) do item[k] = v end
	Catalog.ById[id] = item
	local model = W.Copy(ItemModels.Build(item), item.ModelScale)
	model:PivotTo(cf * CFrame.new(0, model.PrimaryPart.Size.Y / 2, 0))
	shows += 1
	model:SetAttribute("Act", true)
	model:SetAttribute("ItemId", id)
	model:SetAttribute("ShowId", shows)
	model:SetAttribute("Owner", o and o.Owner or player.UserId)
	model.Parent = ws.Placed
	return model, item
end

function W.Send(model, name, ...)
	local list = { { model:GetAttribute("ShowId"), name, ... } }
	remote.OnClientEvent:Fire(W.Now, list)
end

-- A goblin with the joints of the game's kits (tools/voxel/kits.py): the real EnemyAnimController walks it.
local SKIN, CLOTH, BOOT = Color3.fromHex("6fae3c"), Color3.fromHex("7a4f2c"), Color3.fromHex("4b3524")
function W.Monster(pos, facing, o)
	o = o or {}
	local s = o.Size or 1
	local high = 1.75 * s -- (3.5 studs tall: the root is in the middle)
	local m = new("Model")
	m.Name = o.Name or "Goblin"
	local root = new("Part")
	root.Name, root.Transparency, root.Size = "Root", 1, Vector3.new(2, 2, 2) * s
	root.CFrame = CFrame.new(pos + Vector3.new(0, high, 0)) * CFrame.Angles(0, facing or 0, 0)
	root.Parent = m
	m.PrimaryPart = root
	-- part of a bone: name, bone part or nil, middle and size in the monster's own space (feet at 0), colour
	local function part(name, x, y, z, sx, sy, sz, c, look)
		local p = new("Part")
		p.Name, p.Size, p.Color, p.Material = name, Vector3.new(sx, sy, sz) * s, c, Enum.Material.SmoothPlastic
		raw[p].At = CFrame.new(Vector3.new(x, y, z) * s)
		p.Parent = m
		return p
	end
	local joints, welds = {}, {}
	local function joint(name, p0, p1, x, y, z, anim, amp, attrs)
		local j = new("Motor6D")
		j.Name = name
		local at = CFrame.new(Vector3.new(x, y, z) * s)
		local r0 = p0 == root and CFrame.new(0, high, 0) or raw[p0].At
		j.C0, j.C1 = r0:Inverse() * at, raw[p1].At:Inverse() * at
		j:SetAttribute("Anim", anim)
		j:SetAttribute("Amp", amp)
		for k, v in pairs(attrs or {}) do j:SetAttribute(k, v) end
		j.Part0, j.Part1 = p0, p1
		j.Parent = p1
		table.insert(joints, { J = j, P0 = p0, P1 = p1 })
	end
	local body = part("Body", 0, 1.55, 0, 1.5, 1.2, 1.05, CLOTH)
	local head = part("Head", 0, 2.75, 0, 1.6, 1.25, 1.35, SKIN)
	joint("Root", root, body, 0, 0, 0, "Body", 0.12 * s, { Roll = 0.09, Lean = 0.04, LungePitch = 0.1 })
	joint("Neck", body, head, 0, 2.15, 0, "Nod", 0.08)
	local function weld(p, to) table.insert(welds, { P = p, To = to, Off = raw[to].At:Inverse() * raw[p].At }) end
	for _, side in ipairs({ -1, 1 }) do
		weld(part("Ear", side * 1.1, 2.9, 0, 0.68, 0.34, 0.26, SKIN), head)
		weld(part("Eye", side * 0.38, 2.95, -0.7, 0.3, 0.3, 0.08, Color3.fromHex("ffe45c")), head)
		weld(part("Pupil", side * 0.38, 2.92, -0.75, 0.14, 0.16, 0.08, Color3.fromHex("22202a")), head)
		local arm = part("Arm", side * 0.95, 1.5, 0, 0.38, 1.1, 0.38, SKIN)
		joint(side < 0 and "LeftShoulder" or "RightShoulder", body, arm, side * 0.95, 2, 0, "Swing", 0.4, { Ph = side < 0 and math.pi or 0 })
		local leg = part("Leg", side * 0.36, 0.5, 0, 0.5, 1, 0.56, BOOT)
		joint(side < 0 and "LeftHip" or "RightHip", body, leg, side * 0.36, 1, 0, "Swing", 0.5, { Ph = side < 0 and 0 or math.pi })
	end
	weld(part("Nose", 0, 2.62, -0.75, 0.3, 0.3, 0.3, Color3.fromHex("5b9030")), head)
	for k, v in pairs({ Rig = "Walk", Scale = s, Stride = 4.5, RootHeight = high, Radius = 0.8 * s, Heavy = false, Squash = false, Clips = false, Health = 100 }) do m:SetAttribute(k, v) end
	W.Rig(m, joints, welds)
	m.Parent = ws.Enemies
	return m
end
function W.Go(m, pos, facing)
	local high = m:GetAttribute("RootHeight")
	m.PrimaryPart.CFrame = CFrame.new(pos + Vector3.new(0, high, 0)) * CFrame.Angles(0, facing or 0, 0)
end
local function solve(m) -- what Roblox does with joints
	for _, j in ipairs(raw[m].Joints) do j.P1.CFrame = j.P0.CFrame * j.J.C0 * j.J.Transform * j.J.C1:Inverse() end
	for _, w in ipairs(raw[m].Welds) do w.P.CFrame = w.To.CFrame * w.Off end
end

---------------------------------------------------------------- the clock
local Kit
local turn = 0
function W.Start(o)
	if not W.Switched then W.Shared("Data", "GameConfig").Combos = W.Combos == true end -- (Switched: whoever starts it has set the switches: tools/castle/client.luau)
	if W.Combos then -- (coats on monsters go through the real hit flash: TurretFx.Coats)
		W.Real("EnemyHitReactController")
	end
	Kit = W.Require("MonsterFx.Kit")
	W.Show = W.Require("TurretShowController")
	W.Pools = W.Require("TurretFx.Pools")
	W.Actors = W.Require("TurretFx.Actors")
	W.Held = W.Require("TurretFx.Held")
	W.Tiny = W.Require("TurretFx.Tiny")
	if not (o and o.NoMonsters) then
		local a = W.Require("EnemyAnimController")
		a.Start(a)
	end
	if W.Combos then
		local r = W.Require("EnemyHitReactController")
		r.Start(r)
	end
	if W.RoomsOn then
		local r = W.Require("CastleRoomsController")
		r.Start(r)
	end
	W.Show.Start(W.Show)
end
function W.Step(dt)
	W.Now += dt
	Kit.Frame() -- (MonsterFxController does this in the game)
	beat:Fire(dt)
	for i = #W.Later, 1, -1 do
		local e = W.Later[i]
		if e.At <= W.Now then
			table.remove(W.Later, i)
			e.Fn(table.unpack(e.Args, 1, e.Args.n))
		end
	end
	if W.Bound then W.Bound(dt) end -- (BindToRenderStep: cockpit.luau)
	render:Fire(dt)
	Kit.Step(W.Now, dt)
	turn += 1
	local i = 0
	for m in pairs(rigs) do -- (W.SolveEvery = 8: each only every eighth frame, for crowds that are counted and not looked at)
		i += 1
		if (not W.SolveEvery or i % W.SolveEvery == turn % W.SolveEvery or not raw[m].Solved) and m:IsDescendantOf(ws) then
			raw[m].Solved = true
			solve(m)
		end
	end
	for _, w in ipairs(loose) do
		local d = raw[w].Props
		if d.Part0 and d.Part1 then raw[d.Part1].Props.CFrame = d.Part0.CFrame * w.C0 end
	end
end

return W
