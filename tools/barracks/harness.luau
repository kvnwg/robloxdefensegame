--!nocheck
-- harness.luau: builds the Barracks buildings (Util.BarracksModels through ItemModels.Build) and the soldiers
-- (Services.SoldierModels) outside Studio with Lune's real Roblox types, and dumps their parts as JSON for
-- tools/barracks/render.py. Run from the repo root:
--   lune run tools/barracks/harness.luau barracks [Mutation] > parts.json
--   lune run tools/barracks/harness.luau soldiers [Mutation] > parts.json
--   lune run tools/barracks/harness.luau items <Id,Id,...> [Mutation] > parts.json   (any structures, for scale)
--   lune run tools/barracks/harness.luau poses [Mutation] [frame,frame] > parts.json (Util.SoldierPoses key poses)
--   lune run tools/barracks/harness.luau scene <Id,Id,...> [Mutation] > parts.json   (a barracks with its full squad
--                                                  standing guard at the rally line, as BarracksService lines them up)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

---------------------------------------------------------------- methods Lune's Instance doesn't have
roblox.implementMethod("Model", "ScaleTo", function(self, s)
	local pivot = self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			d.Size = d.Size * s
			d.CFrame = pivot * (rel - rel.Position + rel.Position * s)
		end
	end
end)
roblox.implementMethod("Model", "GetPivot", function(self) return self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new() end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local pivot = self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new()
	local rel = cf * pivot:Inverse()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = rel * d.CFrame end
	end
end)
pcall(function()
	roblox.implementProperty("Attachment", "WorldCFrame", function(self)
		local p = self.Parent
		return (p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()) * self.CFrame
	end, function(self, v)
		local p = self.Parent
		self.CFrame = (p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()):Inverse() * v
	end)
	roblox.implementProperty("Attachment", "WorldPosition", function(self)
		local p = self.Parent
		return ((p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()) * self.CFrame).Position
	end)
end)

local env = {
	Color3 = roblox.Color3, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange, UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Enum = roblox.Enum, Instance = roblox.Instance,
	BrickColor = roblox.BrickColor, Rect = roblox.Rect, Font = roblox.Font, PhysicalProperties = roblox.PhysicalProperties,
	TweenInfo = setmetatable({}, { __index = function() return function() return {} end end }),
	typeof = roblox.typeof or typeof, warn = function(...) io.stderr:write(table.concat({ "WARN", ... }, " ") .. "\n") end,
	tick = os.clock, time = os.clock,
	task = { wait = function() end, spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end, delay = function() end },
}

---------------------------------------------------------------- module tree over src/ (scanned up front)
local DIRS, FILES = {}, {}
local function scan(path)
	DIRS[path] = true
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then scan(sub) elseif f:match("%.lua$") then FILES[sub] = fs.readFile(sub) end
	end
end
scan("src/ReplicatedStorage")
scan("src/ServerScriptService/Services")
local cache = {}
local requireInst
local function node(path, name, parent)
	local isDir = DIRS[path] == true
	local inst
	inst = setmetatable({ __path = path, Name = name, Parent = parent }, { __index = function(t, k)
		if k == "WaitForChild" or k == "FindFirstChild" then return function(self, child) return self[child] end end
		if k == "GetChildren" then
			return function(self)
				local out = {}
				for p in pairs(FILES) do
					local dir, base = p:match("^(.*)/([^/]+)%.lua$")
					if dir == path then table.insert(out, self[base]) end
				end
				return out
			end
		end
		if isDir then
			local sub = path .. "/" .. k
			if DIRS[sub] or FILES[sub .. ".lua"] then
				local child = node(DIRS[sub] and sub or sub .. ".lua", k, t)
				rawset(t, k, child)
				return child
			end
		end
		return nil
	end })
	return inst
end
requireInst = function(inst)
	if type(inst) ~= "table" or not inst.__path then error("require of a non-module: " .. tostring(inst)) end
	local path = inst.__path
	if cache[path] ~= nil then return cache[path] end
	local src = FILES[path] or error("no module at " .. path)
	local moduleEnv = setmetatable({}, { __index = function(_, k) local v = env[k] if v ~= nil then return v end return _G[k] end })
	for k, v in pairs(env) do moduleEnv[k] = v end
	moduleEnv.script, moduleEnv.require = inst, requireInst
	local fn = luau.load(src, { debugName = path, environment = moduleEnv })
	local result = fn()
	cache[path] = result
	return result
end
local RS = node("src/ReplicatedStorage", "ReplicatedStorage", nil)
local shared = RS.Shared
local services = node("src/ServerScriptService/Services", "Services", node("src/ServerScriptService", "ServerScriptService", nil))
local serverStorage = setmetatable({}, { __index = function() return nil end })
env.game = setmetatable({}, { __index = function(t, k)
	if k == "GetService" then
		return function(_, name)
			if name == "ReplicatedStorage" then return RS end
			if name == "ServerStorage" then return serverStorage end
			return setmetatable({}, { __index = function() return function() end end })
		end
	end
end })
env.workspace = {}

---------------------------------------------------------------- dump
local function partShape(p)
	if p.ClassName == "WedgePart" then return "Wedge" end
	if p.ClassName == "CornerWedgePart" then return "CornerWedge" end
	if p.ClassName == "Part" then
		local s = p.Shape
		if s == roblox.Enum.PartType.Cylinder then return "Cylinder" end
		if s == roblox.Enum.PartType.Ball then return "Ball" end
	end
	return "Block"
end

local function dumpModel(model, extra)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local shape = partShape(d)
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			if mesh and mesh.MeshType == roblox.Enum.MeshType.Sphere then shape = "Egg" end
			local c = d.Color
			table.insert(parts, {
				n = d.Name, sh = shape, s = { d.Size.X, d.Size.Y, d.Size.Z }, cf = { d.CFrame:GetComponents() },
				col = { c.R, c.G, c.B }, m = d.Material.Name, t = d.Transparency, solid = d.CanCollide,
				light = d:FindFirstChildWhichIsA("Light") ~= nil,
			})
		end
	end
	local atts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Attachment") and d.Parent and d.Parent:IsA("BasePart") then
			local w = d.Parent.CFrame * d.CFrame
			table.insert(atts, { n = d.Name, p = { w.Position.X, w.Position.Y, w.Position.Z } })
		end
	end
	local out = { parts = parts, atts = atts, attrs = {} }
	for k, v in pairs(model:GetAttributes()) do
		if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.attrs[k] = v end
	end
	for k, v in pairs(extra or {}) do out[k] = v end
	return out
end

-- poses a model the way Roblox does: a Motor6D's Part1 sits at Part0 * C0 * Transform * C1:Inverse(), welded parts
-- keep their offset to the part they are welded to. Returns how many parts no joint or weld reached.
local function applyPose(model, joints)
	local rest, motors, welds = {}, {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then rest[d] = d.CFrame end
		if d:IsA("Motor6D") then table.insert(motors, d) end
		if d:IsA("WeldConstraint") then table.insert(welds, d) end
	end
	local new = { [model.PrimaryPart] = rest[model.PrimaryPart] }
	local changed = true
	while changed do
		changed = false
		for _, m in ipairs(motors) do
			if new[m.Part0] and not new[m.Part1] then
				new[m.Part1] = new[m.Part0] * m.C0 * (joints[m.Name] or roblox.CFrame.new()) * m.C1:Inverse()
				changed = true
			end
		end
		for _, w in ipairs(welds) do
			local a, b = w.Part0, w.Part1
			if a and b then
				if new[a] and not new[b] then
					new[b] = new[a] * rest[a]:ToObjectSpace(rest[b])
					changed = true
				elseif new[b] and not new[a] then
					new[a] = new[b] * rest[b]:ToObjectSpace(rest[a])
					changed = true
				end
			end
		end
	end
	for part, cf in pairs(new) do part.CFrame = cf end
	local missing = 0
	for part in pairs(rest) do if not new[part] then missing += 1 end end
	return missing
end

local mode = process.args[1] or "barracks"
local ItemCatalog = requireInst(shared.Util.ItemCatalog)
local ItemModels = requireInst(shared.Util.ItemModels)
local result = {}

if mode == "barracks" or mode == "items" then
	local mutation = mode == "barracks" and process.args[2] or process.args[3]
	if mutation == "" or mutation == "None" then mutation = nil end
	local list = {}
	if mode == "barracks" then
		for _, item in ipairs(ItemCatalog.All) do
			if item.Kind == "Barracks" then table.insert(list, item) end
		end
		table.sort(list, function(a, b) return a.Chance < b.Chance end)
	else
		for id in string.gmatch(process.args[2] or "", "[^,]+") do table.insert(list, ItemCatalog.ById[id] or error("no item " .. id)) end
	end
	for _, item in ipairs(list) do
		local model = ItemModels.Build(item, mutation)
		local fp = item.Footprint
		local count = 0
		for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then count += 1 end end
		table.insert(result, dumpModel(model, {
			id = item.Id, name = item.Name, rarity = item.Rarity, kind = item.Kind, partCount = count,
			footprint = { fp.X, fp.Y, fp.Z },
		}))
	end
elseif mode == "soldiers" then
	local mutation = process.args[2]
	if mutation == "" or mutation == "None" then mutation = nil end
	local SoldierModels = requireInst(services.SoldierModels)
	local list = {}
	for _, item in ipairs(ItemCatalog.All) do
		if item.Kind == "Barracks" and not item.World then table.insert(list, item) end
	end
	table.sort(list, function(a, b) return a.Chance < b.Chance end)
	for _, item in ipairs(list) do
		local model = SoldierModels.Create(item, mutation)
		local count = 0
		for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then count += 1 end end
		table.insert(result, dumpModel(model, { id = item.Id, name = item.Name, rarity = item.Rarity, partCount = count,
			look = item.Barracks.Look }))
	end
elseif mode == "poses" then
	-- every look in its key poses (Util.SoldierPoses), posed here the way Roblox does it: a Motor6D's Part1 sits at
	-- Part0 * C0 * Transform * C1:Inverse(), welded parts keep their offset to the part they are welded to
	local mutation = process.args[2]
	if mutation == "" or mutation == "None" then mutation = nil end
	local SoldierModels = requireInst(services.SoldierModels)
	local Poses = requireInst(shared.Util.SoldierPoses)
	local looks = {}
	for _, item in ipairs(ItemCatalog.All) do
		if item.Kind == "Barracks" and not item.World and not looks[item.Barracks.Look] then
			looks[item.Barracks.Look] = item
			table.insert(looks, item)
		end
	end
	table.sort(looks, function(a, b) return a.Chance < b.Chance end)
	local frames = {
		{ "rest", function(p) end },
		{ "walk", function(p) Poses.WalkPose(p, math.pi / 2, 1) end },
		{ "guard", function(p) Poses.Add(p, Poses.Guard, 1) end },
		{ "wind-up", function(p, kind) Poses.Attack(p, kind, Poses.Timing.Wind) end },
		{ "blow", function(p, kind) Poses.Attack(p, kind, Poses.Timing.Wind + Poses.Timing.Strike + 0.01) end },
		{ "hit taken", function(p) Poses.Add(p, Poses.Guard, 1) Poses.Add(p, Poses.Flinch.Pose, 1) end },
	}
	local only = process.args[3]
	for _, item in ipairs(looks) do
		for _, f in ipairs(frames) do
			if not only or only == "" or string.find(only, f[1], 1, true) then
				local model = SoldierModels.Create(item, mutation)
				local p = {}
				f[2](p, model:GetAttribute("Attack"))
				local missing = applyPose(model, Poses.Joints(p, model:GetAttribute("Scale") or 1))
				if missing > 0 then io.stderr:write(("%s %s: %d parts not reached by a joint or weld\n"):format(item.Id, f[1], missing)) end
				table.insert(result, dumpModel(model, { id = item.Id .. "_" .. f[1], name = item.Barracks.Look .. ": " .. f[1],
					rarity = model:GetAttribute("Attack"), partCount = 0 }))
			end
		end
	end
elseif mode == "scene" then
	-- the barracks at the origin (front = -Z) and its squad at the rally line in front of it, slot by slot as
	-- BarracksService slotPos places them (Data.Barracks Rally), in the guard pose with a little idle each
	local mutation = process.args[3]
	if mutation == "" or mutation == "None" then mutation = nil end
	local SoldierModels = requireInst(services.SoldierModels)
	local Poses = requireInst(shared.Util.SoldierPoses)
	local R = requireInst(shared.Data.Barracks).Rally
	for id in string.gmatch(process.args[2] or "", "[^,]+") do
		local item = ItemCatalog.ById[id] or error("no item " .. id)
		local building = ItemModels.Build(item, mutation)
		local fp = item.Footprint
		local groundY = -fp.Y / 2
		local n = item.Barracks.Soldiers
		local perRank = math.max(1, R.RankMax)
		local scene = roblox.Instance.new("Model")
		for _, d in ipairs(building:GetDescendants()) do
			if d:IsA("BasePart") then d.Parent = scene end
		end
		for i = 1, n do
			local rank = math.floor((i - 1) / perRank)
			local inRank = math.min(perRank, n - rank * perRank)
			local j = (i - 1) % perRank + 1
			local x = (j - (inRank + 1) / 2) * R.RankGap
			local z = -fp.Z / 2 - R.Out - rank * R.RowGap
			local soldier = SoldierModels.Create(item, mutation)
			local p = {}
			Poses.Add(p, Poses.Guard, 1)
			Poses.Idle(p, i * 0.37, i)
			applyPose(soldier, Poses.Joints(p, soldier:GetAttribute("Scale") or 1))
			local move = roblox.CFrame.new(x, groundY, z)
			for _, d in ipairs(soldier:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CFrame = move * d.CFrame
					d.Parent = scene
				end
			end
		end
		local count = 0
		for _, d in ipairs(scene:GetChildren()) do if d:IsA("BasePart") then count += 1 end end
		table.insert(result, dumpModel(scene, { id = item.Id, name = item.Name .. " and its squad", rarity = item.Rarity,
			kind = item.Kind, partCount = count, footprint = { fp.X, fp.Y, fp.Z } }))
	end
end

print(serde.encode("json", result))
