--!nocheck
-- dump_data.luau: loads the game's real data modules (src/ReplicatedStorage/Shared) outside Studio with Lune and
-- writes them as JSON for the balance simulator. Run from the repo root:
--   lune run tools/balance/dump_data.luau > tools/balance/out/data.json
-- Roblox types (Color3, Vector3, Enum, ...) are stubbed; only numbers and strings matter here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")

local ROOT = "src/ReplicatedStorage/Shared"

-- Roblox value stubs ---------------------------------------------------------------------------------------------
local function valueStub(kind)
	return setmetatable({}, { __index = function(_, k)
		return function(...) return { __kind = kind, args = { ... } } end
	end })
end
local Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0, __kind = "Vector3" } end }
setmetatable(Vector3, { __index = function(_, k) return { X = 0, Y = 0, Z = 0 } end })
local vmeta = {
	__mul = function(a, b)
		if type(a) == "number" then a, b = b, a end
		if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
		return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
	end,
	__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
	__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
}
local rawNew = Vector3.new
Vector3.new = function(x, y, z) return setmetatable(rawNew(x, y, z), vmeta) end
local function enumProxy(path)
	return setmetatable({ __enum = path }, { __index = function(t, k)
		if k == "Name" then return path:match("[^.]+$") end
		return enumProxy(path .. "." .. tostring(k))
	end, __tostring = function() return path end })
end

local env = {
	Color3 = valueStub("Color3"), ColorSequence = valueStub("ColorSequence"), ColorSequenceKeypoint = valueStub("ColorSequenceKeypoint"),
	NumberSequence = valueStub("NumberSequence"), NumberSequenceKeypoint = valueStub("NumberSequenceKeypoint"),
	NumberRange = valueStub("NumberRange"), UDim2 = valueStub("UDim2"), UDim = valueStub("UDim"), Vector2 = valueStub("Vector2"),
	CFrame = valueStub("CFrame"), TweenInfo = valueStub("TweenInfo"), Font = valueStub("Font"), BrickColor = valueStub("BrickColor"),
	Rect = valueStub("Rect"), PhysicalProperties = valueStub("PhysicalProperties"),
	Vector3 = Vector3, Enum = enumProxy("Enum"),
	typeof = function(v) return type(v) end, warn = function() end, tick = os.clock, time = os.clock,
	task = { wait = function() end, spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end, delay = function() end },
}

-- Instance tree over the src folders (scanned up front: Lune's fs calls can't run inside a metamethod) ---------------
local DIRS, FILES = {}, {}
local function scan(path)
	DIRS[path] = true
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then scan(sub) elseif f:match("%.lua$") then FILES[sub] = fs.readFile(sub) end
	end
end
scan("src/ReplicatedStorage")
local cache = {}
local requireInst
local function node(path, name, parent)
	local isDir = DIRS[path] == true
	local inst
	inst = setmetatable({ __path = path, Name = name, Parent = parent }, { __index = function(t, k)
		if k == "WaitForChild" or k == "FindFirstChild" then
			return function(self, child) return self[child] end
		end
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
	if DIRS[path] then path = path .. "/init.lua" end
	if cache[path] ~= nil then return cache[path] end
	local src = FILES[path] or error("no module at " .. path)
	local moduleEnv = setmetatable({ script = inst, require = requireInst }, { __index = function(_, k)
		local v = env[k]
		if v ~= nil then return v end
		return _G[k]
	end })
	for k, v in pairs(env) do moduleEnv[k] = v end
	moduleEnv.script, moduleEnv.require = inst, requireInst
	local fn = luau.load(src, { debugName = path, environment = moduleEnv })
	local result = fn()
	cache[path] = result
	return result
end

local shared = node(ROOT, "Shared", node("src/ReplicatedStorage", "ReplicatedStorage", nil))
env.game = setmetatable({}, { __index = function(t, k)
	if k == "GetService" then
		return function(_, name)
			if name == "ReplicatedStorage" then return { Shared = shared, WaitForChild = function(s, c) return s[c] end } end
			return setmetatable({}, { __index = function() return function() end end })
		end
	end
end })
env.workspace = {}

-- Dump ------------------------------------------------------------------------------------------------------------
local Data, Util = shared.Data, shared.Util
local function req(x) return requireInst(x) end

local function clean(v, depth)
	depth = depth or 0
	if depth > 12 then return nil end
	local t = type(v)
	if t == "number" then
		if v ~= v then return nil end
		if v == math.huge then return 1e308 end
		if v == -math.huge then return -1e308 end
		return v
	end
	if t == "string" or t == "boolean" then return v end
	if t == "table" then
		if v.__kind == "Vector3" then return { X = v.X, Y = v.Y, Z = v.Z } end
		if v.__kind or v.__enum then return nil end
		local out, n = {}, 0
		local isArray = #v > 0
		for k, x in pairs(v) do
			if type(k) == "string" or type(k) == "number" then
				local c = clean(x, depth + 1)
				if c ~= nil then
					if isArray and type(k) == "number" then out[k] = c else out[tostring(k)] = c end
					n += 1
				end
			end
		end
		return out
	end
	return nil
end

local ItemCatalog = req(Util.ItemCatalog)
local items = {}
for _, it in ipairs(ItemCatalog.All) do
	table.insert(items, clean(it))
end
local out = {
	items = items,
	enemies = clean(req(Data.Enemies).List),
	worlds = clean(req(Data.Worlds).List),
	dice = clean(req(Data.Dice).List or req(Data.Dice)),
	upgradeTree = clean(req(Data.UpgradeTree).List or req(Data.UpgradeTree)),
	runUpgrades = clean(req(Data.RunUpgrades).List),
	rebirthStats = clean(req(Data.RebirthStats)),
	indexRewards = clean(req(Data.IndexRewards)),
	gameConfig = clean(req(Data.GameConfig)),
	mutations = clean(req(Data.Mutations).List),
	traits = clean(req(Data.Traits).List),
	rollMultipliers = clean(req(Data.RollMultipliers)),
	rarities = clean(req(Data.Rarities).List),
	turretRoles = clean(req(Data.TurretRoles)),
	augments = clean(req(Data.Augments)),
	monetization = clean(req(Data.Monetization)),
}
print(serde.encode("json", out, false))
