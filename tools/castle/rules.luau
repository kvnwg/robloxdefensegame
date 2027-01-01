--!nocheck
-- rules.luau: the castle's rule modules (src/ReplicatedStorage/Shared/Util/Castle{Grid,Graph,Join,Ways,State,Body,Nav,Plan}) loaded outside
-- Studio, for the tests and the picture of castle step 1. They are plain maths, so nothing of Roblox is made up here.
--   local R = require("./rules")   R.Data, R.Build, R.Config (GameConfig.Castle), R.Grid, R.Graph, R.Join, R.Ways, R.State, R.Body, R.Nav, R.Plan, R.History, R.Preview,
--   R.Screen (Data.CastleBuild)
--   R.Checker(name) -> check(ok, text), done()   counts, prints the first failures, exits 1 if there were any
local fs = require("@lune/fs")
local process = require("@lune/process")
local loader = require("./load")

local R = { V3 = require("@lune/roblox").Vector3.new }
R.Data = loader.module(loader.Data, {})
R.Build = R.Data.Build
R.Game = loader.module("src/ReplicatedStorage/Shared/Data/GameConfig.lua", {})
R.Config = R.Game.Castle

local UTIL = "src/ReplicatedStorage/Shared/Util/%s.lua"
R.Screen = loader.module("src/ReplicatedStorage/Shared/Data/CastleBuild.lua", {})
local got = { CastleParts = R.Data, GameConfig = R.Game, CastleBuild = R.Screen }
-- the special rooms: their data, and the real items (loaded when first asked for)
for _, name in ipairs({ "Rarities", "Combos", "CastleRooms", "CastleTrims" }) do
	got[name] = loader.module(("src/ReplicatedStorage/Shared/Data/%s.lua"):format(name), got)
end
R.RoomData, R.Combos, R.Trims = got.CastleRooms, got.Combos, got.CastleTrims
local catalog
got.ItemCatalog = setmetatable({}, { __index = function(_, key)
	if not catalog then
		local L = require("../gadgets/loader")
		catalog = L.requireInst(L.shared.Util.ItemCatalog)
	end
	return catalog[key]
end })
for _, name in ipairs({ "CastleStyle", "CastleTrim", "CastleGrid", "CastleGraph", "CastleLook", "CastleJoin", "CastleWays", "CastleState", "CastleBody", "CastleNav", "RoomRules", "CastlePlan", "CastleSeams", "CastleHistory", "CastleHand", "MountMath", "CastlePreview", "CastleSketch", "RoomModels" }) do
	local path = UTIL:format(name)
	if fs.isFile(path) then
		got[name] = loader.module(path, got)
		R[name:match("^Castle(.+)$") or name] = got[name]
	end
end

function R.Checker(name)
	local checks, failed = 0, 0
	local function check(ok, text)
		checks += 1
		if not ok then
			failed += 1
			if failed <= 25 then print("FAIL " .. (type(text) == "function" and text() or tostring(text))) end
		end
		return ok
	end
	local function done()
		print(("%s: %d checks, %d failed"):format(name, checks, failed))
		if failed > 0 then process.exit(1) end
	end
	return check, done
end

-- is the point (cells) inside this solid box?
function R.InBox(b, x, y, z)
	if y < b[2] or y >= b[5] then return false end
	if b.Yaw then
		local mx, mz = (b[1] + b[4]) / 2, (b[3] + b[6]) / 2
		local dx, dz = x - mx, z - mz
		local c, s = math.cos(b.Yaw), math.sin(b.Yaw)
		x, z = mx + dx * c - dz * s, mz + dx * s + dz * c -- (the turn undone)
	end
	if x < b[1] or x >= b[4] or z < b[3] or z >= b[6] then return false end
	if b.Ramp then return y - b[2] < (z - b[3]) / (b[6] - b[3]) * (b[5] - b[2]) end
	return true
end

return R
