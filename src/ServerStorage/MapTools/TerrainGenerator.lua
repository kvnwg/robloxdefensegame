-- TerrainGenerator (edit-time tool): builds a world's smooth Terrain from its Worlds data `Map` settings.
-- Usage from the Command Bar / MCP:
--   require(game.ServerStorage.MapTools.TerrainGenerator).Generate(require(game.ReplicatedStorage.Shared.Data.Worlds).ById.Grasslands)
-- Rules (CLAUDE.md "Map rules"): flat buildable area around the Core (top at Y = 0), hills/peaks/valleys,
-- edge mountains, flat pads at the spawn gates.

local TerrainGenerator = {}

local RES = 4
local FLOOR_Y = -64

local function smoothstep(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Spawn positions (XZ) from the map settings.
function TerrainGenerator.SpawnPoints(map)
	local pts = {}
	for _, deg in ipairs(map.SpawnAngles) do
		local a = math.rad(deg)
		table.insert(pts, Vector3.new(math.sin(a) * map.SpawnDistance, 0, -math.cos(a) * map.SpawnDistance))
	end
	return pts
end

-- Height before flattening (hills, valleys, peaks, edge mountains).
local function rawHeight(map, x, z)
	local s = map.Seed
	local h = 0
	for i, o in ipairs(map.Hills) do
		h += math.noise(x / o.Wavelength, z / o.Wavelength, s + i * 11.3) * o.Amplitude
	end
	local v = map.Valleys
	local d = math.noise(x / v.Wavelength + 50, z / v.Wavelength + 50, s + 101.7)
	if d < v.Threshold then h -= (v.Threshold - d) * v.Depth end
	local p = map.Peaks
	local pk = math.noise(x / p.Wavelength - 30, z / p.Wavelength - 30, s + 203.1)
	if pk > p.Threshold then h += (pk - p.Threshold) ^ 1.5 * p.Height end
	return h
end

function TerrainGenerator.Height(map, x, z, spawns)
	local h = rawHeight(map, x, z)
	-- flat Core area
	local r = math.sqrt(x * x + z * z)
	h *= smoothstep(map.CoreFlatRadius, map.CoreBlendRadius, r)
	-- flat spawn pads
	for _, sp in ipairs(spawns) do
		local ds = math.sqrt((x - sp.X) ^ 2 + (z - sp.Z) ^ 2)
		if ds < map.SpawnPadRadius * 2.2 then
			local padH = rawHeight(map, sp.X, sp.Z) * smoothstep(map.CoreFlatRadius, map.CoreBlendRadius, sp.Magnitude)
			h = padH + (h - padH) * smoothstep(map.SpawnPadRadius, map.SpawnPadRadius * 2.2, ds)
		end
	end
	-- edge mountains (square map)
	local e = map.EdgeMountains
	local edge = math.max(math.abs(x), math.abs(z))
	local m = smoothstep(e.Start, e.Full, edge)
	if m > 0 then
		h += m * (e.Height + math.noise(x / 70, z / 70, map.Seed + 307) * e.Variation)
	end
	return math.max(h, FLOOR_Y + 8)
end

local function pickMaterial(map, x, z, h, slope)
	local M = map.Materials
	if slope > 1.1 then return Enum.Material[M.Steep] end
	if h > 60 then return Enum.Material[M.High] end
	if h < -20 then return Enum.Material[M.Low] end
	if math.noise(x / 60, z / 60, map.Seed + 409) > 0.15 then return Enum.Material[M.Alt] end
	return Enum.Material[M.Main]
end

-- Writes one rectangular area of terrain (studs, multiples of RES).
local function writeArea(map, spawns, cx, cz, wx, wz)
	local terrain = workspace.Terrain
	local colsX, colsZ = wx / RES, wz / RES
	local heights, maxH = {}, FLOOR_Y
	for i = 1, colsX do
		heights[i] = {}
		for k = 1, colsZ do
			local h = TerrainGenerator.Height(map, cx + (i - 0.5) * RES, cz + (k - 0.5) * RES, spawns)
			heights[i][k] = h
			if h > maxH then maxH = h end
		end
	end
	local topY = math.ceil((maxH + RES) / RES) * RES
	local layers = (topY - FLOOR_Y) / RES
	local mats, occs = {}, {}
	for i = 1, colsX do
		mats[i], occs[i] = {}, {}
		for j = 1, layers do
			mats[i][j], occs[i][j] = {}, {}
		end
		for k = 1, colsZ do
			local h = heights[i][k]
			local x = cx + (i - 0.5) * RES
			local z = cz + (k - 0.5) * RES
			local hx = TerrainGenerator.Height(map, x + RES, z, spawns)
			local hz = TerrainGenerator.Height(map, x, z + RES, spawns)
			local slope = math.sqrt((hx - h) ^ 2 + (hz - h) ^ 2) / RES
			local mat = pickMaterial(map, x, z, h, slope)
			for j = 1, layers do
				local yb = FLOOR_Y + (j - 1) * RES
				-- Smooth terrain draws a full voxel's top half a voxel higher, so offset by 0.5 to put the surface at h.
				local occ = math.clamp((h - yb) / RES - 0.5, 0, 1)
				mats[i][j][k] = occ > 0 and mat or Enum.Material.Air
				occs[i][j][k] = occ
			end
		end
	end
	local region = Region3.new(Vector3.new(cx, FLOOR_Y, cz), Vector3.new(cx + wx, topY, cz + wz))
	terrain:WriteVoxels(region, RES, mats, occs)
end

function TerrainGenerator.Generate(world)
	local map = world.Map
	workspace.Terrain:Clear()
	local spawns = TerrainGenerator.SpawnPoints(map)
	local halfW, halfL = map.Width / 2, map.Length / 2
	local CHUNK = 64 -- studs per chunk side; the last chunk in each row is cut to fit the map
	local cx = -halfW
	while cx < halfW do
		local wx = math.min(CHUNK, halfW - cx)
		local cz = -halfL
		while cz < halfL do
			local wz = math.min(CHUNK, halfL - cz)
			writeArea(map, spawns, cx, cz, wx, wz)
			task.wait()
			cz += wz
		end
		cx += wx
	end
	return spawns
end

-- Fills only the given area (used to patch stored maps).
function TerrainGenerator.FillArea(world, x0, z0, x1, z1)
	local spawns = TerrainGenerator.SpawnPoints(world.Map)
	local x = x0
	while x < x1 do
		local wx = math.min(64, x1 - x)
		local z = z0
		while z < z1 do
			local wz = math.min(64, z1 - z)
			writeArea(world.Map, spawns, x, z, wx, wz)
			z += wz
		end
		x += wx
		task.wait()
	end
end

-- Paints a dirt path along a list of points (Vector3 on the ground).
function TerrainGenerator.PaintPath(world, points, width)
	local M = world.Map.Materials
	local mat = Enum.Material[M.Path]
	local terrain = workspace.Terrain
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local steps = math.max(1, math.floor((b - a).Magnitude / 3))
		for s = 0, steps do
			local p = a:Lerp(b, s / steps)
			local size = Vector3.new(width, 6, width)
			local region = Region3.new(p - size / 2, p + size / 2):ExpandToGrid(RES)
			for _, from in ipairs({ M.Main, M.Alt, M.Low }) do
				if Enum.Material[from] ~= mat then terrain:ReplaceMaterial(region, RES, Enum.Material[from], mat) end
			end
		end
		if i % 10 == 0 then task.wait() end
	end
end

return TerrainGenerator
