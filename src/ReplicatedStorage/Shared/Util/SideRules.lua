-- SideRules: which sides of the map monsters come from, and when (user request 2026-12-31: "right now the monsters just rush
-- in from 4 different poihnts on the map, but i feel like it's just kind of brain dead with no strategy"; GameConfig.Sides).
-- A run starts with one side; the others open one by one and stay open. Shared: Services.SpawnSides runs it, the clients
-- (Controllers.SideMarkerController, WaveCameraController, TierVfxController) read it from RunState:
--   SideOrder  the map's sides in the order they open: names of Map.EnemySpawns, "Spawn3,Spawn4,Spawn2,Spawn1"
--   SidesOpen  how many of them are open (0: no run)
--   Side1At .. Side4At  where each open side's rift is (Vector3, in the order of SideOrder; nil while it is closed)
local GameConfig = require(script.Parent.Parent.Data.GameConfig)

local SideRules = {}

-- the waves the sides open with, first side first: the world's own (Worlds.<w>.Waves.SidesOpenAt) or GameConfig.Sides.OpenAt
function SideRules.OpenAt(world): { number }
	local own = world and world.Waves and world.Waves.SidesOpenAt
	return own or (GameConfig.Sides and GameConfig.Sides.OpenAt) or { 1 }
end

-- how many of a map's `total` sides monsters use on `wave` (always at least one)
function SideRules.CountFor(world, wave: number, total: number): number
	local n = 0
	for _, from in ipairs(SideRules.OpenAt(world)) do
		if wave >= from then n += 1 end
	end
	return math.clamp(n, math.min(1, total), total)
end

-- The order the sides open in. spawns = { { Name, Position } }. The first is drawn at random; each next one is a neighbour of
-- the open ones (its left or right, at random), so the open sides are always one stretch of the map's edge: the second side
-- comes in beside the first, never behind you, and every run is as hard as the next.
function SideRules.Order(spawns, rng): { string }
	local around = {}
	for _, s in ipairs(spawns) do
		table.insert(around, { Name = s.Name, A = math.atan2(s.Position.X, -s.Position.Z) })
	end
	table.sort(around, function(a, b)
		if a.A ~= b.A then return a.A < b.A end
		return a.Name < b.Name
	end)
	local n = #around
	if n == 0 then return {} end
	local first = rng:NextInteger(1, n)
	local order = { around[first].Name }
	local left, right = 1, 1 -- how far the open stretch has grown each way
	while #order < n do
		if rng:NextInteger(0, 1) == 0 then
			table.insert(order, around[(first - 1 - left) % n + 1].Name)
			left += 1
		else
			table.insert(order, around[(first - 1 + right) % n + 1].Name)
			right += 1
		end
	end
	return order
end

function SideRules.Encode(order): string
	return table.concat(order, ",")
end

function SideRules.Decode(text): { string }
	if type(text) ~= "string" or text == "" then return {} end
	return string.split(text, ",")
end

-- A saved order (a checkpoint's) for this map: names the map doesn't have are dropped, sides it doesn't name come last. nil
-- when nothing of it is left.
function SideRules.Fix(text, spawns, rng): { string }?
	local here, out = {}, {}
	for _, s in ipairs(spawns) do here[s.Name] = true end
	for _, name in ipairs(SideRules.Decode(text)) do
		if here[name] then
			here[name] = nil
			table.insert(out, name)
		end
	end
	if #out == 0 then return nil end
	for _, name in ipairs(SideRules.Order(spawns, rng)) do
		if here[name] then table.insert(out, name) end
	end
	return out
end

-- the open sides' names (from RunState), first opened first; {} outside runs
function SideRules.OpenNames(runState): { string }
	local order = SideRules.Decode(runState:GetAttribute("SideOrder"))
	local open = tonumber(runState:GetAttribute("SidesOpen")) or 0
	local out = {}
	for i = 1, math.min(open, #order) do out[i] = order[i] end
	return out
end

-- where side i's rift is, nil while it is closed
function SideRules.SpotOf(runState, i: number): Vector3?
	local at = runState:GetAttribute("Side" .. i .. "At")
	return typeof(at) == "Vector3" and at or nil
end

-- Where on the screen a pin for a rift goes, and which way it points (SideMarkerController). lo, hi: the corners of the part of
-- the screen it may use; x, y: the rift on the screen; front: it is ahead of the camera; bearing: its angle from where the
-- camera looks (radians, clockwise, 0 = ahead). Returns the pin's x, y and the unit vector it points along. In view: over it, pointing down. Else on an oval inside lo..hi, on the side it is on:
-- towards where it would be on the screen while it is ahead, by its bearing (down = behind you) when it isn't.
function SideRules.Pin(lo, hi, x: number, y: number, front: boolean, bearing: number): (number, number, number, number)
	if front and x >= lo.X and x <= hi.X and y >= lo.Y and y <= hi.Y then return x, y, 0, 1 end
	local mx, my = (lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2
	local hx, hy = math.max((hi.X - lo.X) / 2, 1), math.max((hi.Y - lo.Y) / 2, 1)
	local dx, dy = math.sin(bearing), -math.cos(bearing)
	if front then
		local n = math.sqrt((x - mx) ^ 2 + (y - my) ^ 2)
		if n > 1e-3 then dx, dy = (x - mx) / n, (y - my) / n end
	end
	return mx + dx * hx, my + dy * hy, dx, dy -- (the oval by its angle, not along the ray: on wide screens the pin stays out at the side)
end

return SideRules
