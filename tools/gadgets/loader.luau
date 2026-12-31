--!nocheck
-- loader.luau: loads the game's shared modules (src/ReplicatedStorage) outside Studio with Lune's real Roblox types,
-- for tools/gadgets/harness.luau and tests.luau. Paths are read from the current folder: run those from the repo root.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

roblox.implementMethod("Model", "ScaleTo", function(self, s) end)
roblox.implementMethod("Model", "GetPivot", function(self) return self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new() end)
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
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local pivot = self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new()
	local rel = cf * pivot:Inverse()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = rel * d.CFrame end
	end
end)

local env = {
	Color3 = roblox.Color3, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange, UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Enum = roblox.Enum, Instance = roblox.Instance,
	BrickColor = roblox.BrickColor, Rect = roblox.Rect, Font = roblox.Font, PhysicalProperties = roblox.PhysicalProperties,
	TweenInfo = setmetatable({}, { __index = function() return function() return {} end end }),
	typeof = roblox.typeof or typeof, warn = function(...) print("WARN", ...) end, tick = os.clock, time = os.clock,
	task = { wait = function() end, spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end, delay = function() end },
}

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
local patch = {} -- [part of a path] = function(source) -> source: a test's own changes to a module before it loads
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
	local path = inst.__path
	if cache[path] ~= nil then return cache[path] end
	local src = FILES[path] or error("no module at " .. path)
	-- (Lune has no Attachment.WorldCFrame: the fortress builder reads it for its roof slots)
	if string.find(path, "ItemModels.lua", 1, true) then src = string.gsub(src, "a%.WorldCFrame", "(a.Parent.CFrame * a.CFrame)") end
	for name, fix in pairs(patch) do
		if string.find(path, name, 1, true) then src = fix(src) end
	end
	local moduleEnv = setmetatable({}, { __index = function(_, k) local v = env[k] if v ~= nil then return v end return _G[k] end })
	for k, v in pairs(env) do moduleEnv[k] = v end
	moduleEnv.script, moduleEnv.require = inst, requireInst
	local fn = luau.load(src, { debugName = path, environment = moduleEnv })
	local result = fn()
	cache[path] = result
	return result
end
local shared = node("src/ReplicatedStorage/Shared", "Shared", node("src/ReplicatedStorage", "ReplicatedStorage", nil))
env.game = setmetatable({}, { __index = function(t, k)
	if k == "GetService" then
		return function(_, name)
			if name == "ReplicatedStorage" then return { Shared = shared, WaitForChild = function(s, c) return s[c] end } end
			return setmetatable({}, { __index = function() return function() end end })
		end
	end
end })
env.workspace = {}

return { requireInst = requireInst, shared = shared, env = env, roblox = roblox, luau = luau, fs = fs, patch = patch,
	files = FILES, -- [path] = source; a test may add a module here before it is asked for
	reset = function() table.clear(cache) end } -- every module loads anew: a fresh server (switch_tests.luau)
