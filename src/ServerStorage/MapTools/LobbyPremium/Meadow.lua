-- LobbyPremium.Meadow: hand-placed details for the frosted meadow between the spawn and the fountain plaza
-- (lobby-luxury). The meadow read as an empty field; the reference hub guides the eye with glowing chevrons on its
-- paths and fills its flanks with low rounded forms. Everything here stays low (under ~5 studs) so the attractions
-- stay visible from the spawn.
--   * Chevrons: glowing cyan V shapes on the spawn path, pointing to the fountain, plus a pair at the start of the
--     Dice Shop and Item Index paths.
--   * Two vignettes on the flanks of the spawn path: mossy boulders, a cluster of glowing ice crystals, a flower bush.
-- Edit-time: require(clone)() -> workspace.Lobby.Meadow (rebuilt each run). Needs the lobby terrain (Ground).
local Kit = require(script.Parent.Kit)
local rgb, part, blob = Kit.rgb, Kit.part, Kit.blob
local SM, NEON, GLASS = Kit.SM, Enum.Material.Neon, Enum.Material.Glass

local CHEVRON = rgb(80, 210, 255)
local ROCK = { rgb(92, 90, 132), rgb(104, 100, 146), rgb(80, 78, 118) }
local FROST = rgb(214, 218, 246) -- frosted caps match the meadow (dark moss read as holes in the grass)
local ICE = { rgb(120, 200, 255), rgb(170, 140, 255), rgb(120, 240, 220) }
local FLOWERS = { rgb(255, 120, 190), rgb(255, 210, 90), rgb(190, 150, 255) }

local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 140, z), Vector3.new(0, -120, 0), params)
	return hit and hit.Position.Y or 60.9
end

-- V shape lying on the ground at (x, z), pointing along dir
local function chevron(parent, x, z, dir, size)
	size = size or 1
	local y = groundAt(x, z) + 0.06
	local base = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x, y, z) + dir)
	for _, sgn in ipairs({ -1, 1 }) do
		local arm = part(parent, "Chevron", base * CFrame.new(sgn * 0.95 * size, 0, 0.55 * size) * CFrame.Angles(0, sgn * math.rad(-38), 0),
			Vector3.new(0.8 * size, 0.12, 2.8 * size), CHEVRON, NEON)
		arm.CanCollide = false
		arm.CanQuery = false
		arm.CastShadow = false
		arm.Transparency = 0.15
	end
end

local function boulder(parent, x, z, s, rng)
	local y = groundAt(x, z)
	local col = ROCK[rng:NextInteger(1, #ROCK)]
	local rot = CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-6, 6)))
	local cf = CFrame.new(x, y + 1.2 * s, z) * rot
	blob(parent, "Boulder", cf, Vector3.new(5 * s, 3.2 * s, 4.2 * s), col, SM)
	blob(parent, "Frost", cf * CFrame.new(-0.3 * s, 1.1 * s, 0.1 * s), Vector3.new(4.0 * s, 1.3 * s, 3.3 * s), FROST, SM)
	blob(parent, "Boulder", cf * CFrame.new(2.6 * s, -0.4 * s, 1.2 * s), Vector3.new(2.6 * s, 1.8 * s, 2.2 * s), col:Lerp(rgb(140, 136, 180), 0.2), SM)
end

local function crystal(parent, x, z, len, tilt, col)
	local y = groundAt(x, z)
	local cf = CFrame.new(x, y - 0.3, z) * CFrame.Angles(0, tilt * 2.1, 0) * CFrame.Angles(math.rad(tilt * 14), 0, math.rad(tilt * -10))
	local body = part(parent, "Prism", cf * CFrame.new(0, len * 0.32, 0), Vector3.new(len * 0.26, len * 0.64, len * 0.26), col, GLASS)
	body.Transparency = 0.1
	Kit.pyramid(parent, "Tip", cf * CFrame.new(0, len * 0.64, 0), len * 0.26, len * 0.36, col:Lerp(rgb(235, 245, 255), 0.35), GLASS)
	local core = part(parent, "Core", cf * CFrame.new(0, len * 0.32, 0), Vector3.new(len * 0.1, len * 0.52, len * 0.1), col, NEON)
	core.Transparency = 0.3
	core.CastShadow = false
	return core
end

local function crystalCluster(parent, x, z, rng)
	local col = ICE[rng:NextInteger(1, #ICE)]
	local core = crystal(parent, x, z, 8, 0, col)
	crystal(parent, x + 2, z + 0.9, 5.4, 1, col)
	crystal(parent, x - 1.7, z + 1.3, 4.4, -1, col)
	crystal(parent, x + 0.5, z - 1.8, 3.4, 0.6, col)
	Kit.light(core, col, 14, 1.2, false)
end

local function flowerBush(parent, x, z, rng)
	local y = groundAt(x, z)
	local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
	for i = 1, 4 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0, 1.3)
		local k = rng:NextNumber(2.2, 3.0)
		blob(parent, "Leaf", CFrame.new(x + math.cos(a) * r, y + k * 0.3, z + math.sin(a) * r), Vector3.new(k, k * 0.8, k), rgb(56, 118, 96):Lerp(rgb(80, 146, 110), rng:NextNumber()), SM)
	end
	for i = 1, 7 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0.5, 1.6)
		local f = Kit.ball(parent, "Flower", Vector3.new(x + math.cos(a) * r, y + rng:NextNumber(1.7, 2.5), z + math.sin(a) * r), 0.5, col, NEON)
		f.CanCollide = false
		f.CastShadow = false
	end
end

return function()
	local lobby = workspace.Lobby
	local old = lobby:FindFirstChild("Meadow")
	if old then old:Destroy() end
	local root = Kit.model(lobby, "Meadow")
	local rng = Random.new(77)

	-- spawn path chevrons (spawn at z 1792, plaza edge at z ~1729), following the path's gentle curve
	local chev = Kit.model(root, "Chevrons")
	local spawn, plaza = Vector3.new(0, 0, 1786), Vector3.new(0, 0, 1736)
	local ctrl = Vector3.new(5, 0, 1760)
	local n = 5
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local p = spawn:Lerp(ctrl, t):Lerp(ctrl:Lerp(plaza, t), t)
		local ahead = spawn:Lerp(ctrl, t + 0.02):Lerp(ctrl:Lerp(plaza, t + 0.02), t + 0.02)
		chevron(chev, p.X, p.Z, (ahead - p).Unit, 1.5)
	end
	-- Dice Shop (-X) and Item Index (+X) path starts
	for _, sgn in ipairs({ -1, 1 }) do
		for k = 0, 1 do
			chevron(chev, sgn * (42 + k * 9), 1700, Vector3.new(sgn, 0, 0), 1.3)
		end
	end

	-- flank vignettes (west and east of the spawn path)
	for _, v in ipairs({
		{ side = -1, x = -27, z = 1768 },
		{ side = 1, x = 29, z = 1770 },
	}) do
		local m = Kit.model(root, v.side < 0 and "WestNook" or "EastNook")
		boulder(m, v.x, v.z, 1.8, rng)
		boulder(m, v.x + v.side * 7, v.z - 6, 1.1, rng)
		crystalCluster(m, v.x - v.side * 3.5, v.z - 4.5, rng)
		flowerBush(m, v.x + v.side * 2, v.z + 5.5, rng)
		boulder(m, v.x + v.side * 10, v.z + 6, 0.9, rng)
	end
	return "meadow built"
end
