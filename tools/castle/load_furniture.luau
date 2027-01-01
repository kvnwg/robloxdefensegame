--!nocheck
-- load_furniture.luau: loads Util.CastleFurniture with its data and pieces (src/) outside Studio, for the tests, the pictures
-- and the bake simulation in this folder. Run those from the repo root.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local ROOT = "src/ReplicatedStorage/Shared"
local M = {}

function M.load() -- -> Util.CastleFurniture, Data.CastleFurniture, Data.CastleParts, Furniture.Canvas, Util.CastleParts
	local cache, node = {}, nil
	local function run(inst)
		local path = inst.Path .. ".lua"
		if cache[path] == nil then
			local env = setmetatable({
				script = inst, require = run, Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
			}, { __index = _G })
			cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = env })()
		end
		return cache[path]
	end
	function node(path, parent)
		return setmetatable({ Path = path, WaitForChild = function(self, name) return node(self.Path .. "/" .. name, self) end }, {
			__index = function(self, name) return name == "Parent" and parent or name ~= "Parent" and node(self.Path .. "/" .. name, self) or nil end, -- (Shared.Data too)
		})
	end
	local shared = node(ROOT)
	local function get(folder, name) return run(shared:WaitForChild(folder):WaitForChild(name)) end
	return get("Util", "CastleFurniture"), get("Data", "CastleFurniture"), get("Data", "CastleParts"), get("Furniture", "Canvas"), get("Util", "CastleParts")
end

return M
