--!nocheck
-- load.luau: loads Data.CastleParts, Util.CastleParts and what it is made of (src/) outside Studio, for the tests and the
-- pictures in this folder. Run those from the repo root.
--   load(vector3?) -> CastleParts, Data, Masonry, Shapes, Grid, Lay      vector3 = plain Luau Vector3 (tools/castle/plain_math.luau) for timing
--   module(path, need, vector3?) -> one more module of src/: need[name] = what its require of <...>.name gives
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local M = {}
M.Data = "src/ReplicatedStorage/Shared/Data/CastleParts.lua"
M.Trims = "src/ReplicatedStorage/Shared/Data/CastleTrims.lua"
M.Folder = "src/ReplicatedStorage/Shared/Util/"
M.Order = { "CastleLay", "CastleGrid", "CastleMasonry", "CastleShapes", "CastleParts" } -- each needs only those before it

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
	local need = { CastleParts = run(M.Data, {}, vector3), CastleTrims = run(M.Trims, {}, vector3) } -- (Data.CastleParts and Util.CastleParts: nobody here needs the second)
	for _, name in ipairs(M.Order) do
		local got = M.module(M.Folder .. name .. ".lua", need, vector3)
		if name == "CastleParts" then return got, need.CastleParts, need.CastleMasonry, need.CastleShapes, need.CastleGrid, need.CastleLay end
		need[name] = got
	end
end

return M
