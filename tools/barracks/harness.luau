--!nocheck
-- harness.luau: builds the Barracks buildings (Util.BarracksModels through ItemModels.Build) and the soldiers
-- (Services.SoldierModels) outside Studio with Lune's real Roblox types, and dumps their parts as JSON for
-- tools/barracks/render.py. Run from the repo root:
--   lune run tools/barracks/harness.luau barracks [Mutation] > parts.json
--   lune run tools/barracks/harness.luau soldiers [Mutation] > parts.json
--   lune run tools/barracks/harness.luau items <Id,Id,...> [Mutation] > parts.json   (any structures, for scale)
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
end

print(serde.encode("json", result))
