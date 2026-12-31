--!nocheck
-- load.luau: loads Data.CastleParts and Util.CastleParts (src/) outside Studio, for the tests and the pictures in this
-- folder. Run those from the repo root. mathOnly = plain Luau Vector3 (tools/anim/luau_math.luau) for timing.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local M = {}
M.Data = "src/ReplicatedStorage/Shared/Data/CastleParts.lua"
M.Util = "src/ReplicatedStorage/Shared/Util/CastleParts.lua"

function M.load(vector3)
	local function run(path, env)
		for k, v in pairs({ Color3 = roblox.Color3, Vector3 = vector3 or roblox.Vector3 }) do env[k] = v end
		return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
	end
	local data = run(M.Data, {})
	local node = { WaitForChild = function(self) return self end }
	node.Parent = { Parent = node }
	local util = run(M.Util, { script = node, require = function() return data end })
	return util, data
end

return M
