--!nocheck
-- crowd.luau: many turrets at once for replay.luau, in front of a wave 90 horde: who stands where, for crowd_of_shows.luau (what it
-- costs), show_tests.luau (the budget) and film.luau (CROWD=b).
--   local id, options = Crowd.Fight(W, "b", { Alive = 300 })
--   step, R = Replay(W, id, options)
--   Crowd.EYE[name] = where the camera stands, Crowd.AT = what it looks at (70 degrees wide)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3.new, roblox.CFrame.new

local Crowd = {}
-- (x, z of six turrets on the wall, 9 studs up; the lane is in front of it, Z < 0)
Crowd.MINE = { { -6, 5 }, { 6, 5 }, { -18, 5 }, { 18, 5 }, { -30, 5 }, { 30, 5 } }
local BEHIND = { { -30, 19 }, { -18, 19 }, { -6, 19 }, { 6, 19 }, { 18, 19 }, { 30, 19 } }
-- (the castle's two wings stand forward on both sides of the lane, their turrets look across it: { x, z, yaw })
local LEFT = { { -42, -10, -50 }, { -42, -24, -70 }, { -42, -38, -90 }, { -55, -10, -50 }, { -55, -24, -70 }, { -55, -38, -90 } }
local RIGHT = { { 42, -10, 50 }, { 42, -24, 70 }, { 42, -38, 90 }, { 55, -10, 50 }, { 55, -24, 70 }, { 55, -38, 90 } }
-- whose they are (7 = you), where, and which
Crowd.List = {
	-- the 6 heaviest shows, all yours
	a = { { 7, Crowd.MINE, { "BabyVolcano", "HornetHive", "HauntedOrgan", "Playtime", "MoonWinch", "StarBear" } } },
	-- 4 players with 6 each, mixed; the organ twice
	b = {
		{ 7, Crowd.MINE, { "BabyVolcano", "GenieLamp", "HauntedOrgan", "Playtime", "MoonWinch", "GiantCat" } },
		{ 8, BEHIND, { "LandWhale", "StarBear", "SnowGlobe", "HauntedOrgan", "PopUpBook", "TornadoJar" } },
		{ 9, LEFT, { "HungryChest", "HotPotato", "HornetHive", "ChessMaster", "FlyingSaucer", "RockGoat" } },
		{ 10, RIGHT, { "GraveDigger", "PartyCake", "GhostTrain", "CastleGiant", "PopcornPot", "SnowballRoller" } },
	},
}
Crowd.EYE = { a = V(9, 19, 27), b = V(9, 24, 45), -- 24 studs behind your own turrets, on the wall
	edge = V(9, 19, 13) } -- where you go to look at the lane: at the front of the wall, the camera 13 studs behind you
Crowd.AT = V(0, 4, -28)
Crowd.LANE = { a = 2, b = 3 }
Crowd.HEALTH = 0.5 -- of each monster, in seconds of the strongest turret's DPS: a crowd that presses on, so every turret has work all the time

local function dps(W, id)
	local st = W.Shared("Util", "ItemCatalog").ById[id].Stats
	return st.Damage * st.FireRate
end

-- name = one of Crowd.EYE (EYE=edge in the environment comes first)
function Crowd.Camera(W, name)
	W.Camera.CFrame = roblox.CFrame.lookAt(Crowd.EYE[process.env.EYE or name], Crowd.AT)
	W.Camera.FieldOfView = 70
end

-- who = a name of Crowd.List or such a list. o = { Alive = most monsters at once (300), Lane }
function Crowd.Fight(W, who, o)
	o = o or {}
	local first, with, strongest = nil, {}, 0
	for _, p in ipairs(Crowd.List[who] or who) do
		for i, id in ipairs(p[3]) do
			strongest = math.max(strongest, dps(W, id))
			local at = p[2][i]
			if first then table.insert(with, { id, at[1], 9, at[2], at[3] or 0, p[1] }) else first = { id, { at[1], 9, at[2], 0 } } end
		end
	end
	return first[1], { Wave = 90, Height = 9, Tower = { -76, 76, 9, 0, 40 }, At = first[2], With = with, From = -110, Lane = o.Lane or Crowd.LANE[who] or 1, Speed = 11,
		Mobs = 1e5, Alive = o.Alive or 300, Gap = 1 / 15, Health = Crowd.HEALTH * strongest / dps(W, first[1]) }
end

return Crowd
