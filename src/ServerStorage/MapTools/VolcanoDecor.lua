-- MapTools.VolcanoDecor (edit-time): hand-placed Volcano arena (docs/design-review/volcano-arena/PLAN.md).
-- Run with the Volcano map restored in Edit, the kit built (ArtKit.Volcano.Build) and the enemy routes stored in
-- ServerStorage._ArtRoutes. Every function places one area into workspace.Map.Decor.Cell_x_z via ArtKit.Place
-- (collidable props are refused in the lanes and the build area; see Place.Skipped):
--   local D = require(fresh clone); D.Init(); D.Backup(); D.Clear(); D.Terrain(); D.Ground(); D.Rim(); D.Roads();
--   D.Forge(); D.Springs(); D.Temple(); D.Graveyard(); D.Clusters(); D.Edges(); D.Finish()
-- Roads run east-north-east (Spawn1, -30 deg), south-south-east (Spawn2, 60), west-south-west (Spawn3, 150) and
-- north-north-west (Spawn4, 240). Scenes sit in the sectors between them: east the Great Forge on a lava lake,
-- south the sulphur springs, west the fire temple on its plateau, north the dragon graveyard in a charred hollow.
local SS = game:GetService("ServerStorage")
local D = {}
local P
local SPAWNS = { "Spawn1", "Spawn2", "Spawn3", "Spawn4" }
local MAT = Enum.Material
local rgb = Color3.fromRGB

local function polar(deg, r, cx, cz)
	local a = math.rad(deg)
	return (cx or 0) + math.cos(a) * r, (cz or 0) + math.sin(a) * r
end
local function v2(deg, r) return Vector2.new(polar(deg, r)) end
-- yaw (deg) that turns a model's local -Z (its front) toward (tx, tz) from (x, z)
local function face(x, z, tx, tz)
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end
-- yaw (deg) that turns local +X toward direction (dx, dz)
local function xTo(dx, dz)
	return math.deg(math.atan2(-dz, dx))
end
local function put(name, x, z, o)
	return P.put(name, x, z, o)
end
local function putP(name, deg, r, o)
	local x, z = polar(deg, r)
	return P.put(name, x, z, o)
end
local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function D.Init()
	P = require(SS.MapTools.ArtKit.Place:Clone())
	P.Init("Volcano")
	D.P = P
	return P
end

-- keeps the old decor and terrain once (ServerStorage.VolcanoDecorBackup / VolcanoTerrainBackup), so the pass can be
-- undone
function D.Backup()
	if not SS:FindFirstChild("VolcanoDecorBackup") then
		local b = workspace.Map.Decor:Clone()
		b.Name = "VolcanoDecorBackup"
		b.Parent = SS
	end
	if not SS:FindFirstChild("VolcanoTerrainBackup") then
		-- voxel units (4 studs): x and z -608..607, y -64..255 (the edge mountains reach ~260)
		local t = workspace.Terrain:CopyRegion(Region3int16.new(Vector3int16.new(-152, -16, -152), Vector3int16.new(151, 63, 151)))
		t.Name = "VolcanoTerrainBackup"
		t.Parent = SS
	end
end

function D.Clear()
	for _, c in ipairs(workspace.Map.Decor:GetChildren()) do c:Destroy() end
end

-- ------------------------------------------------------------------ terrain shaping
-- rewrites the terrain columns within R of (cx, cz): fn(x, z, top, topMat) returns the column's new surface
-- height and optional surface material, or nil to leave it. Water in the column is cleared first.
local function reshape(cx, cz, R, fn)
	local T = workspace.Terrain
	local reg = Region3.new(Vector3.new(cx - R, -64, cz - R), Vector3.new(cx + R, 128, cz + R)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local size = mats.Size
	local min = reg.CFrame.Position - reg.Size / 2
	for i = 1, size.X do
		for k = 1, size.Z do
			local x = min.X + (i - 0.5) * 4
			local z = min.Z + (k - 0.5) * 4
			local top, topMat
			for j = size.Y, 1, -1 do
				local o = occ[i][j][k]
				local m = mats[i][j][k]
				if o > 0 and m ~= MAT.Air and m ~= MAT.Water then
					top = min.Y + (j - 1) * 4 + o * 4
					topMat = m
					break
				end
			end
			if top then
				local newTop, mat = fn(x, z, top, topMat)
				if newTop then
					local surf = mat or topMat
					for j = 1, size.Y do
						local y0 = min.Y + (j - 1) * 4
						if y0 + 4 <= newTop then
							if mats[i][j][k] == MAT.Air or mats[i][j][k] == MAT.Water or occ[i][j][k] < 1 then
								occ[i][j][k] = 1
								if mats[i][j][k] == MAT.Air or mats[i][j][k] == MAT.Water then mats[i][j][k] = surf end
							end
							-- the surface material goes 5 voxel layers deep, or the layer below shows through
							if mat and y0 + 20 > newTop then mats[i][j][k] = mat end
						elseif y0 < newTop then
							occ[i][j][k] = (newTop - y0) / 4
							mats[i][j][k] = surf
						elseif mats[i][j][k] ~= MAT.Water then
							-- above the new surface: air, but water stays (repainting a pool's floor used to drain it)
							occ[i][j][k] = 0
							mats[i][j][k] = MAT.Air
						end
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
D.reshape = reshape

-- fills water up to `level` over every column within R of (cx, cz) for which inside(x, z) is true
local function flood(cx, cz, R, level, inside)
	local T = workspace.Terrain
	local reg = Region3.new(Vector3.new(cx - R, -48, cz - R), Vector3.new(cx + R, 16, cz + R)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local size = mats.Size
	local min = reg.CFrame.Position - reg.Size / 2
	for i = 1, size.X do
		for k = 1, size.Z do
			local x = min.X + (i - 0.5) * 4
			local z = min.Z + (k - 0.5) * 4
			if inside(x, z) then
				for j = 1, size.Y do
					local y0 = min.Y + (j - 1) * 4
					if y0 < level and mats[i][j][k] == MAT.Air then
						mats[i][j][k] = MAT.Water
						occ[i][j][k] = math.min(1, (level - y0) / 4)
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
D.flood = flood

-- elliptical distance (1 = on the rim) of (x, z) from an ellipse with radius rx along yaw `deg` and rz across
local function ell(cx, cz, rx, rz, deg)
	local a = math.rad(deg or 0)
	local ux, uz, vx, vz = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
	return function(x, z)
		local dx, dz = x - cx, z - cz
		local u = (dx * ux + dz * uz) / rx
		local v = (dx * vx + dz * vz) / rz
		return math.sqrt(u * u + v * v)
	end
end

-- a dug basin: flat floor at `bottom` inside the ellipse, the shore easing back up over `band` (fraction of the
-- radius); `level` fills it with water (nil = dry, e.g. under the lava lake)
local function basin(cx, cz, rx, rz, deg, bottom, level, band, floorMat, shoreMat)
	band = band or 0.45
	local e = ell(cx, cz, rx, rz, deg)
	local R = math.max(rx, rz) * (1 + band) + 8
	-- under water the floor stays 3 studs below the surface right up to the rim: smooth terrain draws its surface about
	-- 2 studs above the filled height, so a floor just under the level showed as a dry flat round a small pool
	local shore = level and (level - 3) or (bottom + 1.3)
	reshape(cx, cz, R, function(x, z, top)
		local k = e(x, z)
		if k < 1 then
			return shore + (bottom - shore) * smooth((1 - k) / 0.5), floorMat
		elseif k < 1 + band then
			local t = smooth((k - 1) / band)
			return shore + (math.max(top, shore + 1.2) - shore) * t, (t < 0.65) and shoreMat or nil
		end
	end)
	if level then flood(cx, cz, R, level, function(x, z) return e(x, z) < 1 + band * 0.8 end) end
end
D.basin = basin

-- a level pad of radius r at height y, easing back into the ground over `band`
local function pad(cx, cz, r, y, band, mat)
	band = band or 12
	reshape(cx, cz, r + band + 4, function(x, z, top)
		local d = Vector2.new(x - cx, z - cz).Magnitude
		if d <= r then return y, mat end
		if d < r + band then
			local t = smooth((d - r) / band)
			return y + (top - y) * t, (t < 0.4) and mat or nil
		end
	end)
end
D.pad = pad

-- ------------------------------------------------------------------ the scenes
D.LAVA_Y = -3.4                                           -- surface of the lava lake
D.LAKE = { C = v2(15, 226), RX = 38, RZ = 26, Deg = 15 }   -- east, in front of the forge
D.FORGE = v2(12, 322)
D.FALL = v2(30, 368)
D.SPRING = { C = v2(105, 262), RX = 30, RZ = 22, Deg = 105, Level = -21.5 }
D.GEYSER = v2(105, 314)
D.TEMPLE = v2(195, 322)
D.TEMPLE_Y = 4
D.SKULL = v2(285, 316)
D.HOLLOW = v2(285, 276)
D.SCENES = {
	{ v2(18, 290), 112 },   -- forge, lake and lava fall
	{ v2(105, 288), 92 },   -- springs
	{ v2(195, 300), 90 },   -- temple and its avenue
	{ v2(285, 292), 88 },   -- graveyard
}

function D.Terrain()
	local L, S = D.LAKE, D.SPRING
	-- the forge yard and the lava fall stand on one levelled shelf; the lake is dug in front of them
	pad(D.FORGE.X, D.FORGE.Y, 34, 2, 30, MAT.Slate)
	pad(D.FALL.X, D.FALL.Y, 22, 2, 26, MAT.Basalt)
	-- smooth terrain draws its surface ~2 studs above the fill, so the floor is dug 5 under the lava
	basin(L.C.X, L.C.Y, L.RX, L.RZ, L.Deg, D.LAVA_Y - 5, nil, 0.35, MAT.Basalt, MAT.CrackedLava)
	-- the springs: the geyser on a terrace above a turquoise pool
	pad(D.GEYSER.X, D.GEYSER.Y, 16, -15, 26, MAT.Limestone)
	basin(S.C.X, S.C.Y, S.RX, S.RZ, S.Deg, -27, S.Level, 0.5, MAT.Limestone, MAT.Limestone)
	-- the fire temple's plateau, reached up the obelisk avenue
	pad(D.TEMPLE.X, D.TEMPLE.Y, 34, D.TEMPLE_Y, 40, MAT.Basalt)
	-- the graveyard: a shallow ash hollow in front of the hill, the skull's bed at the hill's foot
	pad(D.HOLLOW.X, D.HOLLOW.Y, 34, -3, 36, MAT.Ground)
	pad(D.SKULL.X, D.SKULL.Y, 14, -1, 14, MAT.Ground)
end

-- the open ground in tones instead of one dark texture: pale ash flats round the plaza and the rim, rust-red
-- iron oxide on the hills, cooled lava fields (CrackedLava) in the low ground, sinter and sulphur round the springs;
-- roads, water and the scenes' own pads are left alone
local function inScene(x, z, f)
	for _, sc in ipairs(D.SCENES) do
		if (Vector2.new(x, z) - sc[1]).Magnitude < sc[2] * (f or 0.8) then return true end
	end
	return false
end
function D.Ground()
	local function free(x, z, mat, clear)
		if mat == MAT.Asphalt or mat == MAT.Water then return false end
		if P.routeDist(x, z) < clear then return false end
		return not inScene(x, z, 0.75)
	end
	local DARK = { [MAT.Basalt] = true, [MAT.Slate] = true, [MAT.Rock] = true, [MAT.CrackedLava] = true }
	-- ash flats from the plaza edge over the build area and the rim (r 70-250), densest by the plaza
	reshape(0, 0, 252, function(x, z, top, mat)
		local d = math.sqrt(x * x + z * z)
		if d < 70 or d > 250 or not DARK[mat] or not free(x, z, mat, 11) then return nil end
		local n = math.noise(x / 30 + 3.7, z / 30 + 9.1) + 0.6 * (1 - math.max(0, d - 120) / 130)
		if n > 0.1 then return top, MAT.Ground end
	end)
	-- rust on the hills, cooled lava in the low ground (r 180-560)
	for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		local cx, cz = q[1] * 290, q[2] * 290
		reshape(cx, cz, 300, function(x, z, top, mat)
			local d = math.sqrt(x * x + z * z)
			if d < 180 or math.abs(x) > 560 or math.abs(z) > 560 or not DARK[mat] or not free(x, z, mat, 14) then return nil end
			local n = math.noise(x / 46 + 17.3, z / 46 + 4.2)
			if top > 26 and n > -0.05 then return top, MAT.Mud end
			if top < -14 and n > 0.05 then return top, MAT.CrackedLava end
		end)
	end
	-- sinter round the springs with sulphur-yellow patches
	local SC = v2(105, 288)
	reshape(SC.X, SC.Y, 90, function(x, z, top, mat)
		if mat == MAT.Water or mat == MAT.Asphalt or P.routeDist(x, z) < 14 then return nil end
		-- only the low ground round the pool and the geyser terrace (painting the peak behind them made a snow mountain)
		if top > -9 then return nil end
		local d = Vector2.new(x - SC.X, z - SC.Y).Magnitude
		local n = math.noise(x / 18 + 1.3, z / 18 + 7.7)
		if d < 80 and n > 0.28 then return top, MAT.Sandstone end
		if d < 74 + n * 20 then return top, MAT.Limestone end
	end)
end

-- ------------------------------------------------------------------ base rim (r 118-166)
-- basalt-column shelters with slab roofs at the four sector midpoints, braziers beside them, basalt low walls and
-- ember-bloom planters between the roads, a fire pillar either side of every road mouth
D.MIDS = { 15, 105, 195, 285 }
function D.Rim()
	for i, m in ipairs(D.MIDS) do
		local g = "Rim_" .. m
		local x, z = polar(m, 146)
		put(i % 2 == 1 and "Shelter" or "ShelterGold", x, z, { yaw = face(x, z, 0, 0), group = g })
		for _, side in ipairs({ -1, 1 }) do
			putP("Brazier", m + side * 6.8, 158, { group = g })
			for k, da in ipairs({ 14.5, 19.2, 23.9 }) do
				local a = m + side * da
				putP("LowWall", a, 128, { yaw = -(a + 90) + (k == 2 and 180 or 0), group = g })
			end
			for _, da in ipairs({ 10.6, 27.8 }) do
				putP("Planter", m + side * da, 128, { group = g })
			end
			putP("EmberGrass", m + side * 12.5, 138, { group = g })
			putP("RockSmall", m + side * 9.5, 166, { s = 0.8, yaw = -(m + side * 9), group = g })
		end
	end
	for _, sp in ipairs(SPAWNS) do
		for _, side in ipairs({ -1, 1 }) do
			local x, z = P.lane(sp, 122, side * 22)
			put("FirePillar", x, z, { yaw = face(x, z, P.lane(sp, 160, 0)), group = "RoadMouth_" .. sp })
		end
	end
end

-- ------------------------------------------------------------------ roads
-- a caged-lantern post every 45 studs on alternating sides, ember grass, ash shrubs and small rocks along the edges,
-- then each road's own dressing
local ROADSIDE = {
	-- obsidian road: glassy spires and steam vents
	Spawn1 = function(g)
		local function L(r, off) return P.lane("Spawn1", r, off) end
		local rng = Random.new(41)
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
		for i, r in ipairs({ 186, 220, 254, 288, 322, 356, 390, 424 }) do
			local side = (i % 2 == 0) and 1 or -1
			x, z = L(r + rng:NextNumber(-6, 6), side * rng:NextNumber(30, 42))
			if x then put(r % 3 == 0 and "ObsidianShards" or "ObsidianSpire", x, z, { s = rng:NextNumber(0.8, 1.3), group = g }) end
			x, z = L(r + 16, -side * rng:NextNumber(20, 26))
			if x then put("SteamVent", x, z, { group = g }) end
		end
	end,
	-- forge road: slag heaps, ore carts, crates and barrels
	Spawn2 = function(g)
		local function L(r, off) return P.lane("Spawn2", r, off) end
		local x, z = L(158, -21) put("Signpost", x, z, { group = g })
		for _, c in ipairs({ { 196, 31, "SlagHeap" }, { 238, -30, "OreCart" }, { 244, -36, "OrePile" }, { 290, 32, "SlagHeap" },
			{ 330, -30, "Crate" }, { 334, -34, "Barrel" }, { 337, -29, "Barrel" }, { 382, 33, "OreCart" }, { 420, -32, "SlagHeap" } }) do
			x, z = L(c[1], c[2])
			if x then put(c[3], x, z, { yaw = c[1] * 7, group = g }) end
		end
	end,
	-- sulphur road: yellow mounds, steam and fire crystals
	Spawn3 = function(g)
		local function L(r, off) return P.lane("Spawn3", r, off) end
		local rng = Random.new(43)
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
		for r = 190, 440, 42 do
			local side = (r % 84 < 42) and 1 or -1
			x, z = L(r + rng:NextNumber(-5, 5), side * rng:NextNumber(28, 38))
			if x then put(r % 3 == 0 and "Crystals" or "SulphurMound", x, z, { s = rng:NextNumber(0.85, 1.2), group = g }) end
			x, z = L(r + 20, -side * rng:NextNumber(20, 25))
			if x then put("SteamVent", x, z, { group = g }) end
		end
	end,
	-- burnt road: charred trees and scattered bones
	Spawn4 = function(g)
		local function L(r, off) return P.lane("Spawn4", r, off) end
		local rng = Random.new(44)
		local x, z = L(158, -21) put("Signpost", x, z, { group = g })
		local kinds = { "CharredTree", "CharredSnag", "CharredTreeTall", "CharredSnag" }
		local k = 0
		for r = 180, 446, 30 do
			for _, side in ipairs({ -1, 1 }) do
				if rng:NextNumber() < 0.7 then
					k += 1
					x, z = L(r + rng:NextNumber(-6, 6) + (side > 0 and 14 or 0), side * rng:NextNumber(28, 40))
					if x then put(kinds[k % #kinds + 1], x, z, { s = rng:NextNumber(0.85, 1.2), group = g }) end
				end
			end
			if rng:NextNumber() < 0.4 then
				x, z = L(r + 8, (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(16, 22))
				if x then put("Bones", x, z, { group = g }) end
			end
		end
	end,
}
function D.Roads()
	for si, sp in ipairs(SPAWNS) do
		local g = "Road_" .. sp
		local rng = Random.new(200 + si)
		for i, r in ipairs({ 165, 210, 255, 300, 345, 390, 435 }) do
			local side = (i % 2 == 0) and 1 or -1
			local x, z, _, _, right = P.lane(sp, r, side * 19)
			if x then put("LanternPost", x, z, { yaw = xTo(-right.X * side, -right.Y * side), group = g }) end
		end
		for r = 140, 462, 18 do
			for _, side in ipairs({ -1, 1 }) do
				local u = rng:NextNumber()
				local function at(a, b) return P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(a, b)) end
				if u < 0.14 then
					local x, z = at(18, 21)
					if x then put("RockSmall", x, z, { s = rng:NextNumber(0.45, 0.75), group = g }) end
				elseif u < 0.34 then
					local x, z = at(12, 15)
					if x then put("EmberGrass", x, z, { group = g }) end
				elseif u < 0.46 then
					local x, z = at(13, 17)
					if x then put("AshShrub", x, z, { group = g }) end
				elseif u < 0.56 then
					local x, z = at(12, 16)
					if x then put("Pebbles", x, z, { group = g }) end
				end
			end
		end
		ROADSIDE[sp]("Roadside_" .. sp)
	end
end

-- ------------------------------------------------------------------ lava parts (lake, channel)
local LAVA, LAVA_HOT, CRUST = rgb(255, 106, 30), rgb(255, 184, 80), rgb(52, 34, 32)
-- lava pools read as a deep red glow with brighter seams; a big pale-yellow neon area blooms into a flat plastic disc
local LAVA_DEEP, LAVA_SEAM, CRUST_DARK = rgb(178, 40, 16), rgb(255, 120, 36), rgb(38, 26, 26)
local function groupAt(x, z, name)
	local cell = P.cell(x, z)
	local g = cell:FindFirstChild(name)
	if not g then
		g = Instance.new("Model")
		g.Name = name
		g.Parent = cell
	end
	return g
end
local function deco(parent, name, cf, size, col, mat, sphere)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or MAT.Neon
	if sphere then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end
local function glow(parent, pos, range, brightness, boxSize, emberRate)
	local s = deco(parent, "LavaGlow", CFrame.new(pos), boxSize or Vector3.new(1, 1, 1), LAVA, MAT.SmoothPlastic)
	s.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 128, 52)
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = s
	if emberRate then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Embers"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = emberRate
		e.Lifetime = NumberRange.new(1.6, 3)
		e.Speed = NumberRange.new(2, 4.5)
		e.SpreadAngle = Vector2.new(20, 20)
		e.LightEmission = 1
		e.Acceleration = Vector3.new(0.5, 0.6, 0.2)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		e.Color = ColorSequence.new(LAVA_HOT)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = s
	end
	return s
end

-- the lava lake: overlapping glowing lenses in the dug basin, hotter cores, drifting crust plates, lights and embers
function D.LavaLake()
	local L = D.LAKE
	local g = groupAt(L.C.X, L.C.Y, "LavaLake")
	local a = math.rad(L.Deg)
	local ux, uz, vx, vz = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
	local function at(u, v, y) return Vector3.new(L.C.X + ux * u + vx * v, y, L.C.Y + uz * u + vz * v) end
	local yaw = CFrame.Angles(0, -a, 0)
	local Y = D.LAVA_Y
	-- concentric glow: a red-orange rim, a hotter ring and an orange core (one flat colour read as a plastic rug)
	for _, ring in ipairs({ { 1.08, rgb(206, 70, 26), 0 }, { 0.78, rgb(240, 98, 30), 0.04 }, { 0.46, rgb(255, 136, 42), 0.08 } }) do
		deco(g, "Lava", CFrame.new(at(L.RX * 0.04, -L.RZ * 0.03, Y - 0.35 + ring[3])) * yaw,
			Vector3.new(L.RX * 2 * ring[1], 1.2, L.RZ * 2 * ring[1]), ring[2], MAT.Neon, true)
	end
	local rng = Random.new(77)
	-- faceted chunk: a tilted low box (the kit's lava pools use the same rock language)
	local function chunk(name, pos, size, col)
		local cf = CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-12, 12)))
		return deco(g, name, cf, size, col, MAT.SmoothPlastic)
	end
	-- cooled crust: small dark rafts drifting on the lava, more of them towards the shore
	for _ = 1, 30 do
		local r, t = math.sqrt(rng:NextNumber(0.1, 0.85)), rng:NextNumber(0, math.pi * 2)
		local w = rng:NextNumber(1.6, 3.6) * (0.7 + r * 0.5)
		chunk("Crust", at(math.cos(t) * r * L.RX, math.sin(t) * r * L.RZ, Y + 0.2), Vector3.new(w, 0.5, w * rng:NextNumber(0.55, 0.9)),
			CRUST_DARK:Lerp(CRUST, rng:NextNumber(0, 1)))
	end
	-- the shore: a broken ring of basalt chunks overlapping the lava's edge
	local n = 46
	for k = 1, n do
		local t = (k + rng:NextNumber(-0.35, 0.35)) / n * math.pi * 2
		local e = rng:NextNumber(1.0, 1.1)
		local w = rng:NextNumber(2.6, 5)
		chunk("Shore", at(math.cos(t) * L.RX * e, math.sin(t) * L.RZ * e, Y + rng:NextNumber(0.3, 0.9)), Vector3.new(w * 1.3, w * rng:NextNumber(0.35, 0.6), w),
			rgb(40, 35, 40):Lerp(rgb(70, 56, 56), rng:NextNumber(0, 1)))
	end
	-- a few small hot spots in the core
	for _ = 1, 5 do
		local r, t = rng:NextNumber(0, 0.35), rng:NextNumber(0, math.pi * 2)
		deco(g, "LavaHot", CFrame.new(at(math.cos(t) * r * L.RX, math.sin(t) * r * L.RZ, Y + 0.02)), Vector3.new(rng:NextNumber(2, 4), 0.6, rng:NextNumber(1.5, 3)), LAVA_HOT, MAT.Neon, true)
	end
	for _, c in ipairs({ { -0.5, 0 }, { 0.45, 0.1 }, { 0, -0.4 } }) do
		glow(g, at(c[1] * L.RX, c[2] * L.RZ, Y + 3), 40, 1.8, Vector3.new(L.RX * 0.6, 0.5, L.RZ * 0.6), 6)
	end
end

-- a lava channel along pts (Vector2 list): a glowing ribbon with a hot centre line and dark crust banks
function D.LavaChannel(pts, width, name)
	local g = groupAt(pts[1].X, pts[1].Y, name or "LavaChannel")
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local ga, gb = P.ground(a.X, a.Y), P.ground(b.X, b.Y)
		local A = Vector3.new(a.X, ga.Y + 0.15, a.Y)
		local B = Vector3.new(b.X, gb.Y + 0.15, b.Y)
		local len = (B - A).Magnitude + width * 0.5
		local cf = CFrame.lookAt((A + B) / 2, B)
		deco(g, "Lava", cf, Vector3.new(width, 0.7, len), LAVA_DEEP)
		-- a broken seam of brighter lava, not a full-length stripe (that read as a road marking)
		local seg = len / 3
		for k = -1, 1 do
			local off = ((i + k) % 2 == 0) and 0.7 or -0.7
			deco(g, "LavaHot", cf * CFrame.new(off * width * 0.15, 0.1, k * seg), Vector3.new(width * 0.22, 0.6, seg * 0.62), LAVA_SEAM)
		end
		for _, s in ipairs({ -1, 1 }) do
			deco(g, "Crust", cf * CFrame.new(s * (width / 2 + 0.5), 0.25, 0) * CFrame.Angles(0, 0, math.rad(s * 10)), Vector3.new(2.4, 1.2, len), CRUST_DARK, MAT.SmoothPlastic)
		end
		if i % 2 == 1 then glow(g, (A + B) / 2 + Vector3.new(0, 3, 0), 22, 1.2, Vector3.new(width, 0.5, len * 0.6), 3) end
	end
end

-- ------------------------------------------------------------------ East: the Great Forge on the lava lake
function D.Forge()
	local g = "Forge"
	local F, L = D.FORGE, D.LAKE
	put("GreatForge", F.X, F.Y, { yaw = face(F.X, F.Y, 0, 0), group = g })
	put("LavaFall", D.FALL.X, D.FALL.Y, { yaw = face(D.FALL.X, D.FALL.Y, L.C.X, L.C.Y), group = g })
	D.LavaLake()
	-- (a lava channel from the fall down to the lake climbed the hill between them and stood up like a door: left out)
	-- the yard: smithy, casting trough on the flat, anvils at the furnace mouth (the crane and a second trough hung off the slope)
	local sx, sz = polar(0, 300)
	put("Smithy", sx, sz, { yaw = face(sx, sz, 0, 0), group = g })
	for _, c in ipairs({ { 9, 276 } }) do
		local x, z = polar(c[1], c[2])
		put("CastingTrough", x, z, { yaw = face(x, z, 0, 0), group = g })
	end
	putP("Anvil", 14, 298, { yaw = 30, group = g })
	putP("Anvil", 9, 300, { yaw = -20, group = g })
	for _, side in ipairs({ -1, 1 }) do putP("Brazier", 12 + side * 4.6, 302, { group = g }) end
	putP("OrePile", -4, 318, { group = g })
	putP("OreCart", -3, 327, { yaw = 80, group = g })
	for _, c in ipairs({ { -6, 296, "Crate" }, { -7, 299, "Barrel" }, { -5, 300, "Barrel" }, { 22, 326, "Crate" }, { 21, 330, "Crate" } }) do
		putP(c[3], c[1], c[2], { yaw = c[2] * 3, group = g })
	end
	putP("SlagHeap", -7, 342, { s = 1.2, group = g })
	putP("SlagHeap", 37, 334, { group = g })
	-- shore: small lava pools and a vent, basalt columns framing the yard
	putP("LavaPoolSmall", 26, 240, { group = g })
	putP("LavaPoolSmall", 4, 214, { group = g })
	putP("Vent", -2, 246, { group = g })
	putP("ColumnsTall", -9, 356, { s = 1.2, group = g })
	putP("ColumnsTall", 43, 364, { s = 1.1, group = g })
	putP("Columns", 24, 396, { group = g })
	putP("Columns", 36, 300, { s = 0.9, group = g })
	putP("RockLarge", -12, 330, { group = g })
	for _, c in ipairs({ { 28, 250 }, { 7, 205 }, { 32, 270 }, { -4, 232 }, { 18, 196 } }) do
		putP("EmberGrass", c[1], c[2], { group = g })
	end
end

-- ------------------------------------------------------------------ South: the sulphur springs
function D.Springs()
	local g = "Springs"
	local S = D.SPRING
	put("Geyser", D.GEYSER.X, D.GEYSER.Y, { group = g })
	-- (the kit's rimstone terraces read as stacked plates and its mud pots as buttons, so the pool carries the scene)
	D.PoolSteam()
	for _, c in ipairs({ { 88, 306 }, { 123, 310 }, { 97, 232, 0.8 } }) do putP("SulphurMound", c[1], c[2], { s = c[3] or 1, group = g }) end
	for _, c in ipairs({ { 92, 320 }, { 118, 326 }, { 102, 340 }, { 86, 250 }, { 124, 252 }, { 110, 226 } }) do putP("SteamVent", c[1], c[2], { group = g }) end
	putP("CrystalsLarge", 112, 340, { group = g })
	putP("Crystals", 98, 336, { group = g })
	putP("Crystals", 121, 324, { s = 0.8, group = g })
	putP("ColumnsTall", 126, 350, { group = g })
	putP("Columns", 86, 348, { group = g })
	putP("RockMedium", 130, 300, { group = g })
	putP("RockMedium", 80, 320, { s = 0.8, group = g })
end

-- steam drifting off the spring pool and a soft turquoise light from the water, so the pool reads as hot from the plaza
function D.PoolSteam()
	local S = D.SPRING
	local g = groupAt(S.C.X, S.C.Y, "PoolSteam")
	local cf = CFrame.new(S.C.X, S.Level + 0.4, S.C.Y) * CFrame.Angles(0, -math.rad(S.Deg), 0)
	local holder = deco(g, "Steam", cf, Vector3.new(S.RX * 1.5, 0.4, S.RZ * 1.5), rgb(255, 255, 255), MAT.SmoothPlastic)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(240, 236, 232))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.42), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 14) })
	e.Lifetime = NumberRange.new(5, 7.5)
	e.Rate = 9
	e.Speed = NumberRange.new(1.5, 3)
	e.RotSpeed = NumberRange.new(-12, 12)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Top
	e.LightInfluence = 1
	e.Parent = holder
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = rgb(90, 232, 212), 30, 0.9, false
	l.Parent = holder
end

-- ------------------------------------------------------------------ West: the fire temple on its plateau
function D.Temple()
	local g = "Temple"
	local T = D.TEMPLE
	put("FireTemple", T.X, T.Y, { yaw = face(T.X, T.Y, 0, 0), group = g })
	-- the avenue down the ramp toward the base: obelisk pairs, banners, guardian statues at the top
	local out = Vector2.new(math.cos(math.rad(195)), math.sin(math.rad(195)))
	local side = Vector2.new(-out.Y, out.X)
	local function av(r, off) local p = out * r + side * off return p.X, p.Y end
	for i, r in ipairs({ 236, 258, 280 }) do
		for _, s in ipairs({ -1, 1 }) do
			local x, z = av(r, s * 13)
			put((i == 2 and s == 1) and "ObeliskBroken" or "Obelisk", x, z, { yaw = face(x, z, 0, 0), group = g })
		end
	end
	for _, r in ipairs({ 247, 269 }) do
		for _, s in ipairs({ -1, 1 }) do
			local x, z = av(r, s * 16)
			put("Banner", x, z, { yaw = face(x, z, 0, 0), group = g })
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		local x, z = av(296, s * 10)
		put("DragonStatue", x, z, { yaw = face(x, z, 0, 0), group = g })
		x, z = av(224, s * 9)
		put("Brazier", x, z, { group = g })
	end
	-- plateau dressing: column clusters on its shoulders, fire crystals and a lava pool behind the temple
	putP("ColumnsTall", 181, 334, { s = 1.1, group = g })
	putP("ColumnsTall", 209, 338, { group = g })
	putP("Columns", 173, 300, { group = g })
	putP("Columns", 217, 304, { s = 0.9, group = g })
	putP("CrystalsLarge", 190, 362, { group = g })
	putP("LavaPool", 202, 360, { group = g })
	putP("Crystals", 182, 356, { s = 0.9, group = g })
	putP("RockLarge", 168, 342, { group = g })
	for _, c in ipairs({ { 189, 244 }, { 201, 270 }, { 186, 290 }, { 204, 230 } }) do putP("EmberBloom", c[1], c[2], { group = g }) end
end

-- ------------------------------------------------------------------ North: the dragon graveyard
function D.Graveyard()
	local g = "Graveyard"
	local K = D.SKULL
	-- turned 42 degrees so the plaza sees its profile (head-on it read as a box with horns)
	put("DragonSkull", K.X, K.Y, { s = 2.6, sink = 5.5, yaw = face(K.X, K.Y, 0, 0) - 42, group = g })
	-- the spine runs from the skull toward the base, the ribcages arch out on both sides of it
	for i, c in ipairs({ { 285, 290 }, { 286.5, 270 }, { 284, 250 } }) do
		local x, z = polar(c[1], c[2])
		put("Vertebrae", x, z, { s = 1.3 - i * 0.1, sink = 0.6, yaw = face(x, z, 0, 0) + 90, group = g })
	end
	putP("DragonRibs", 276, 278, { s = 1.35, sink = 0.8, yaw = -(276 + 90), group = g })
	putP("DragonRibs", 294, 280, { s = 1.2, sink = 0.8, yaw = -(294 + 90) + 180, group = g })
	-- charred trees ring the hollow
	local rng = Random.new(66)
	local kinds = { "CharredTreeTall", "CharredTree", "CharredSnag", "CharredTree" }
	for i, c in ipairs({ { 262, 300 }, { 266, 334 }, { 274, 352 }, { 298, 352 }, { 306, 330 }, { 310, 298 }, { 268, 250 }, { 303, 254 }, { 258, 270 }, { 312, 276 } }) do
		putP(kinds[i % #kinds + 1], c[1], c[2], { s = rng:NextNumber(0.9, 1.25), group = g })
	end
	for _, c in ipairs({ { 280, 236 }, { 292, 262 }, { 272, 300 }, { 298, 306 }, { 288, 330 }, { 266, 286 } }) do putP("Bones", c[1], c[2], { yaw = c[2], group = g }) end
	for _, c in ipairs({ { 278, 258 }, { 296, 240 }, { 270, 316 }, { 302, 290 } }) do putP("AshDrift", c[1], c[2], { yaw = c[2] * 2, group = g }) end
	for _, c in ipairs({ { 282, 300 }, { 291, 245 }, { 276, 230 } }) do putP("EmberBloom", c[1], c[2], { group = g }) end
	for _, c in ipairs({ { 264, 318 }, { 300, 318 }, { 270, 240 }, { 306, 270 } }) do putP("AshShrub", c[1], c[2], { group = g }) end
end

-- ------------------------------------------------------------------ clusters between the scenes
function D.Clusters()
	local rng = Random.new(61)
	local plans = {
		{ "Columns", "ColumnsSmall", "RockMedium", "EmberGrass", "Pebbles" },
		{ "ColumnsTall", "RockSmall", "AshShrub", "CrackedSlab" },
		{ "LavaPool", "RockMedium", "Vent", "EmberGrass" },
		{ "ObsidianSpire", "ObsidianShards", "RockSmall", "AshDrift" },
		{ "CharredTree", "CharredSnag", "AshShrub", "Bones" },
		{ "VentLarge", "LavaPoolSmall", "RockSmall", "CrackedSlab" },
		{ "RockLarge", "Columns", "Crystals", "Pebbles" },
	}
	local i = 0
	for _, m in ipairs(D.MIDS) do
		for _, c in ipairs({ { 24, 196 }, { -23, 238 }, { 20, 330 }, { -25, 420 }, { 0, 280 }, { 14, 380 }, { -12, 470 }, { 28, 450 } }) do
			i += 1
			local cx, cz = polar(m + c[1], c[2])
			local plan = plans[i % #plans + 1]
			if inScene(cx, cz, 1) then plan = {} end
			for k, name in ipairs(plan) do
				local a = rng:NextNumber(0, 360)
				local r = k == 1 and 0 or rng:NextNumber(7, 16)
				local x, z = polar(a, r, cx, cz)
				put(name, x, z, { s = rng:NextNumber(0.9, 1.2), group = "Cluster_" .. i })
			end
		end
	end
end

-- ------------------------------------------------------------------ edges
-- near layer: basalt crags and giant column stacks against the foot of the edge mountains, a belt of charred trees
-- and obsidian in front of them; far layer: volcano cones with glowing craters and smoke beyond the boundary, the
-- great erupting volcano in the east
function D.Edges()
	local rng = Random.new(5)
	local sides = { "N", "S", "E", "W" }
	local function at(sd, t, depth)
		if sd == "N" then return t, -depth elseif sd == "S" then return t, depth elseif sd == "E" then return depth, t end
		return -depth, t
	end
	for si, sd in ipairs(sides) do
		-- near: obsidian spires and the smaller crag on the mountain wall (tall column stacks read as towers and the big
		-- crag as a stepped pyramid on the ridges; the terrain wall frames the map by itself)
		local t = -520 + rng:NextNumber(0, 30)
		local k = 0
		while t < 520 do
			k += 1
			local depth = 540 + rng:NextNumber(-8, 8)
			local x, z = at(sd, t, depth)
			-- fronts face straight in from their side
			local yaw = face(x, z, (sd == "N" or sd == "S") and x or 0, (sd == "E" or sd == "W") and z or 0)
			local kind = (k % 4 == 1) and ((k + si) % 2 == 0 and "Crag" or "Crag2") or (k % 2 == 0 and "ColumnsTall" or "ObsidianSpire")
			local s = (kind == "Crag" or kind == "Crag2") and rng:NextNumber(0.9, 1.2) or (kind == "ColumnsTall" and rng:NextNumber(2, 2.6) or rng:NextNumber(2.4, 3.4))
			if kind == "Crag2" or kind == "ObsidianSpire" then
				put(kind, x, z, { yaw = yaw + rng:NextNumber(-25, 25), s = s, force = true, sink = 3, group = "Edge_Near" })
			end
			t += (kind == "Crag" or kind == "Crag2") and rng:NextNumber(95, 120) or rng:NextNumber(55, 75)
		end
		-- the charred belt
		t = -510
		while t < 510 do
			local depth = rng:NextNumber(470, 512)
			local x, z = at(sd, t, depth)
			local u = rng:NextNumber()
			local kind = u < 0.62 and "CharredEdge" or (u < 0.8 and "ObsidianShards" or "RockMedium")
			put(kind, x, z, { s = rng:NextNumber(1, 1.5), yaw = rng:NextNumber(0, 360), group = "Edge_Belt" })
			t += rng:NextNumber(34, 52)
		end
	end
	-- far layer: always streamed (900+ studs out), scaled so the cones clear the mountain wall (its ridge rises about
	-- 0.3 studs per stud from the plaza); the far plugs read as pyramids beside the volcanoes and were left out
	local far = {
		{ "FarVolcanoGreat", 15, 1000, -40, 1.75 },
		{ "FarVolcano", 105, 920, -30, 2.4 }, { "FarVolcano", 200, 940, -30, 2.4 }, { "FarVolcano", 290, 900, -30, 2.4 },
		{ "FarVolcano", 50, 1040, -30, 2.4 },
	}
	for _, f in ipairs(far) do
		local x, z = polar(f[2], f[3])
		local b = put(f[1], x, z, { yaw = rng:NextNumber(0, 360), s = rng:NextNumber(0.9, 1.1) * f[5], force = true, y = f[4], group = "Edge_Far" })
		if b then b.Parent.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
	end
end

-- removes one area's group models (e.g. "Edge_Near") from every cell, to rebuild it
function D.ClearGroup(name)
	for _, c in ipairs(workspace.Map.Decor:GetChildren()) do
		for _, g in ipairs(c:GetChildren()) do
			if g.Name == name then g:Destroy() end
		end
	end
end

-- tilts each low wall so both ends sit on the ground; drops the ones on slopes too steep for a wall
function D.settleWalls()
	local n, gone = 0, 0
	for _, m in ipairs(workspace.Map.Decor:GetDescendants()) do
		if m:IsA("Model") and m.Name == "LowWall" and m.PrimaryPart then
			local cf = m:GetPivot()
			local half = 5.2 * m:GetScale()
			local ax = (cf.RightVector * Vector3.new(1, 0, 1)).Unit
			local a = P.ground(cf.X - ax.X * half, cf.Z - ax.Z * half)
			local b = P.ground(cf.X + ax.X * half, cf.Z + ax.Z * half)
			if math.abs(a.Y - b.Y) > 4.5 then
				m:Destroy()
				gone += 1
			else
				local a3 = Vector3.new(a.X, a.Y - 0.4, a.Z)
				local b3 = Vector3.new(b.X, b.Y - 0.4, b.Z)
				m:PivotTo(CFrame.lookAt((a3 + b3) / 2, b3) * CFrame.Angles(0, math.rad(90), 0))
				n += 1
			end
		end
	end
	return n, gone
end

function D.Finish()
	D.settleWalls()
	return P.count(), P.Skipped
end

return D
