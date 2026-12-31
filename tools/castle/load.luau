--!nocheck
-- load.luau: loads Data.CastleParts, Util.CastleMasonry and Util.CastleParts (src/) outside Studio, for the tests and the
-- pictures in this folder. Run those from the repo root.
--   load(vector3?) -> CastleParts, Data, Masonry      vector3 = plain Luau Vector3 (tools/castle/plain_math.luau) for timing
--   module(path, need, vector3?) -> one more module of src/: need[name] = what its require of <...>.name gives
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local M = {}
M.Data = "src/ReplicatedStorage/Shared/Data/CastleParts.lua"
M.Masonry = "src/ReplicatedStorage/Shared/Util/CastleMasonry.lua"
M.Util = "src/ReplicatedStorage/Shared/Util/CastleParts.lua"

local function run(path, env, vector3)
	for k, v in pairs({ Color3 = roblox.Color3, Vector3 = vector3 or roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum }) do env[k] = v end
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
end

-- a stand-in for the tree of scripts: any path leads to a node with the last name asked for
local function node(name)
	local n = { Name = name }
	n.WaitForChild = function(_, child) return node(child) end
	n.FindFirstChild = n.WaitForChild
	return setmetatable(n, { __index = function(_, key) return node(key) end })
end

function M.module(path, need, vector3)
	return run(path, { script = node("script"), require = function(n)
		local got = need[n.Name]
		assert(got ~= nil, path .. " needs " .. tostring(n.Name))
		return got
	end }, vector3)
end

function M.load(vector3)
	local data = run(M.Data, {}, vector3)
	local masonry = M.module(M.Masonry, { CastleParts = data }, vector3)
	return M.module(M.Util, { CastleParts = data, CastleMasonry = masonry }, vector3), data, masonry
end

return M
