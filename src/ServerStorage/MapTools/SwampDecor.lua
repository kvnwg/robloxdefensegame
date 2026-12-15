-- MapTools.SwampDecor (edit-time): hand-placed Swamp arena (docs/design-review/swamp-arena/PLAN.md).
-- Run with the Swamp map restored in Edit, the kit built (ArtKit.Swamp.Build) and the enemy routes stored in
-- ServerStorage._ArtRoutes. Every function places one area into workspace.Map.Decor.Cell_x_z via ArtKit.Place
-- (collidable props are refused in the lanes and the build area; see Place.Skipped):
--   local D = require(fresh clone); D.Init(); D.Backup(); D.Clear(); D.Terrain(); D.Rim(); D.Roads(); D.Village();
--   D.Grove(); D.Hollow(); D.Temple(); D.Ponds(); D.Clusters(); D.Edges(); D.Finish()
-- Roads run north-east (Spawn1, -60 deg), south-east (Spawn2, 30), south-west (Spawn3, 120) and north-west
-- (Spawn4, -150). Scenes sit in the sectors between them: east stilt village on a dug lagoon, south glow-shroom
-- grove, west witch's hollow on a lily pond, north sunken temple in its pond with the frog idol.
local SS = game:GetService("ServerStorage")
local D = {}
local P
local SPAWNS = { "Spawn1", "Spawn2", "Spawn3", "Spawn4" }
local MAT = Enum.Material

local function polar(deg, r, cx, cz)
	local a = math.rad(deg)
	return (cx or 0) + math.cos(a) * r, (cz or 0) + math.sin(a) * r
end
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
local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function D.Init()
	P = require(SS.MapTools.ArtKit.Place:Clone())
	P.Init("Swamp")
	D.P = P
	return P
end

-- keeps the old decor and terrain once (ServerStorage.SwampDecorBackup / SwampTerrainBackup), so the pass can be undone
function D.Backup()
	if not SS:FindFirstChild("SwampDecorBackup") then
		local b = workspace.Map.Decor:Clone()
		b.Name = "SwampDecorBackup"
		b.Parent = SS
	end
	if not SS:FindFirstChild("SwampTerrainBackup") then
		-- voxel units (4 studs): x and z -608..607, y -64..127
		local t = workspace.Terrain:CopyRegion(Region3int16.new(Vector3int16.new(-152, -16, -152), Vector3int16.new(151, 31, 151)))
		t.Name = "SwampTerrainBackup"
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
	local reg = Region3.new(Vector3.new(cx - R, -64, cz - R), Vector3.new(cx + R, 64, cz + R)):ExpandToGrid(4)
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
							if mat and y0 + 8 > newTop then mats[i][j][k] = mat end
						elseif y0 < newTop then
							occ[i][j][k] = (newTop - y0) / 4
							mats[i][j][k] = surf
						else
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
	local reg = Region3.new(Vector3.new(cx - R, -32, cz - R), Vector3.new(cx + R, 16, cz + R)):ExpandToGrid(4)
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
					-- only empty voxels become water: a partly filled solid voxel stays the shore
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

-- a basin: an ellipse (rx along the yaw `deg` direction, rz across) dug to `bottom`, its shore easing back up over
-- `band` (fraction of the radius), filled with water to `level`
local function basin(cx, cz, rx, rz, deg, bottom, level, band)
	band = band or 0.45
	local a = math.rad(deg or 0)
	local ux, uz, vx, vz = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
	local function e(x, z)
		local dx, dz = x - cx, z - cz
		local u = (dx * ux + dz * uz) / rx
		local v = (dx * vx + dz * vz) / rz
		return math.sqrt(u * u + v * v)
	end
	local R = math.max(rx, rz) * (1 + band) + 8
	local shore = level - 0.7
	reshape(cx, cz, R, function(x, z, top)
		local k = e(x, z)
		if k < 1 then
			return shore + (bottom - shore) * smooth((1 - k) / 0.6), MAT.Mud
		elseif k < 1 + band then
			local t = smooth((k - 1) / band)
			return shore + (math.max(top, level + 0.4) - shore) * t, (t < 0.6) and MAT.Mud or nil
		end
	end)
	flood(cx, cz, R, level, function(x, z) return e(x, z) < 1 + band * 0.8 end)
end
D.basin = basin

D.LEVEL = -1.8                                        -- water surface of the dug ponds
D.LAGOON = { X = 272, Z = -73, RX = 64, RZ = 44, Deg = -15 }
D.TEMPLE = { X = -76, Z = -282, R = 50 }
D.HOLLOW = { X = -268, Z = 72, R = 36 }
D.GROVE = Vector2.new(72, 274)

-- moss patches (LeafyGrass) painted onto the mud around the scenes and along the banks
local function mossPaint(cx, cz, R, seed, amount)
	local rng = Random.new(seed)
	local ox, oz = rng:NextNumber(0, 100), rng:NextNumber(0, 100)
	reshape(cx, cz, R, function(x, z, top, mat)
		local d = Vector2.new(x - cx, z - cz).Magnitude
		if d > R or top < D.LEVEL + 0.2 then return nil end
		local n = math.noise((x + ox) / 34, (z + oz) / 34) + (1 - d / R) * (amount or 0.4)
		if n > 0.25 and mat == MAT.Mud then return top, MAT.LeafyGrass end
	end)
end

function D.Terrain()
	local L = D.LAGOON
	basin(L.X, L.Z, L.RX, L.RZ, L.Deg, -8, D.LEVEL, 0.4)
	basin(D.TEMPLE.X, D.TEMPLE.Z, D.TEMPLE.R, D.TEMPLE.R * 0.86, 255, -8, D.LEVEL, 0.4)
	basin(D.HOLLOW.X, D.HOLLOW.Z, D.HOLLOW.R, D.HOLLOW.R * 0.82, 165, -7, D.LEVEL, 0.5)
	mossPaint(D.GROVE.X, D.GROVE.Y, 90, 3, 0.7)
	mossPaint(D.HOLLOW.X, D.HOLLOW.Z, 80, 5, 0.4)
	mossPaint(D.TEMPLE.X, D.TEMPLE.Z, 90, 7, 0.4)
	mossPaint(L.X, L.Z, 100, 9, 0.3)
end

-- the open ground in three tones instead of one: deep moss (LeafyGrass) in patches round the base rim, olive sedge
-- meadows (Grass, which grows blades) on the open flats, dark wet mud between; roads, ponds and scenes are left alone
-- set of "x,z" keys (voxel column centres) within R of (cx, cz) that hold any water
local function wetColumns(cx, cz, R)
	local reg = Region3.new(Vector3.new(cx - R, -32, cz - R), Vector3.new(cx + R, 16, cz + R)):ExpandToGrid(4)
	local mats = workspace.Terrain:ReadVoxels(reg, 4)
	local size = mats.Size
	local min = reg.CFrame.Position - reg.Size / 2
	local wet = {}
	for i = 1, size.X do
		for k = 1, size.Z do
			for j = 1, size.Y do
				if mats[i][j][k] == MAT.Water then
					wet[(min.X + (i - 0.5) * 4) .. "," .. (min.Z + (k - 0.5) * 4)] = true
					break
				end
			end
		end
	end
	return wet
end

function D.Ground()
	local wet = wetColumns(0, 0, 560)
	local function free(x, z, top, clear)
		-- no water in or next to the column (a 4-stud margin keeps the banks muddy)
		for dx = -4, 4, 4 do
			for dz = -4, 4, 4 do
				if wet[(x + dx) .. "," .. (z + dz)] then return false end
			end
		end
		if P.routeDist(x, z) < clear then return false end
		for _, sc in ipairs(D.SCENES) do
			if (Vector2.new(x, z) - sc[1]).Magnitude < sc[2] * 0.8 then return false end
		end
		return true
	end
	-- moss from the plaza edge over the build area and the rim (r 70-230): densest by the plaza, thinning out
	reshape(0, 0, 232, function(x, z, top, mat)
		local d = math.sqrt(x * x + z * z)
		if d < 70 or d > 230 or mat ~= MAT.Mud or not free(x, z, top, 12) then return nil end
		local n = math.noise(x / 26 + 3.7, z / 26 + 9.1) + 0.45 * (1 - math.max(0, d - 112) / 118)
		if n > 0.05 then return top, MAT.LeafyGrass end
	end)
	-- sedge meadows on the flats (r 200-480), in broad soft patches
	for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		local cx, cz = q[1] * 300, q[2] * 300
		reshape(cx, cz, 300, function(x, z, top, mat)
			local d = math.sqrt(x * x + z * z)
			if d < 200 or d > 500 or (mat ~= MAT.Mud and mat ~= MAT.LeafyGrass) or not free(x, z, top, 16) then return nil end
			local n = math.noise(x / 44 + 17.3, z / 44 + 4.2)
			if n > 0.1 then return top, MAT.Grass end
		end)
	end
end

-- ------------------------------------------------------------------ base rim (r 118-160)
-- reed-thatched stilt shelters at the four sector midpoints (poison fog can't reach you under them), lantern posts
-- beside them, mossy low walls and fern planters between the roads, carved totems with lime flames at each road
D.MIDS = { -15, 75, 165, 255 }
function D.Rim()
	for i, m in ipairs(D.MIDS) do
		local g = "Rim_" .. m
		local x, z = polar(m, 146)
		put(i % 2 == 1 and "Shelter" or "ShelterPurple", x, z, { yaw = face(x, z, 0, 0), group = g })
		for _, side in ipairs({ -1, 1 }) do
			local bx, bz = polar(m + side * 6.6, 156)
			put("Brazier", bx, bz, { group = g })
			for k, da in ipairs({ 14.5, 19.2, 23.9 }) do
				local a = m + side * da
				local wx, wz = polar(a, 128)
				put("LowWall", wx, wz, { yaw = -(a + 90) + (k == 2 and 180 or 0), group = g })
			end
			for _, da in ipairs({ 10.6, 27.8 }) do
				local px, pz = polar(m + side * da, 128)
				put("Planter", px, pz, { group = g })
			end
			local tx, tz = polar(m + side * 12.5, 138)
			put("Fern", tx, tz, { group = g })
			local hx, hz = polar(m + side * 9.5, 164)
			put("Hummock", hx, hz, { yaw = -(m + side * 9), group = g })
		end
	end
	for _, sp in ipairs(SPAWNS) do
		for _, side in ipairs({ -1, 1 }) do
			local x, z = P.lane(sp, 122, side * 22)
			put("Totem", x, z, { yaw = face(x, z, P.lane(sp, 160, 0)), group = "RoadMouth_" .. sp })
		end
	end
end

-- ------------------------------------------------------------------ roads
-- a lantern post every 45 studs on alternating sides, tufts, ferns and small rocks along the edges, then each
-- road's own dressing
local ROADSIDE = {
	-- cypress avenue: bald cypresses with knees close in on both sides, a signpost at the mouth
	Spawn1 = function(g)
		local function L(r, off) return P.lane("Spawn1", r, off) end
		local rng = Random.new(41)
		local kinds = { "Cypress", "CypressSmall", "CypressTall", "CypressSmall" }
		local k = 0
		for r = 178, 446, 24 do
			for _, side in ipairs({ -1, 1 }) do
				if rng:NextNumber() < 0.85 then
					k += 1
					local x, z = L(r + rng:NextNumber(-5, 5) + (side > 0 and 12 or 0), side * rng:NextNumber(27, 38))
					if x then put(kinds[k % #kinds + 1], x, z, { s = rng:NextNumber(0.9, 1.15), group = g }) end
				end
			end
		end
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
	end,
	-- fishing road: drying nets, barrels and crates, a beached pirogue, a signpost
	Spawn2 = function(g)
		local function L(r, off) return P.lane("Spawn2", r, off) end
		local x, z = L(158, -21) put("Signpost", x, z, { group = g })
		for _, c in ipairs({ { 196, 30 }, { 286, -32 }, { 376, 31 } }) do
			x, z = L(c[1], c[2])
			if x then put("NetRack", x, z, { yaw = face(x, z, L(c[1], 0)) + 90, group = g }) end
		end
		for _, c in ipairs({ { 230, -28, "Barrel" }, { 234, -33, "Barrel" }, { 238, -27, "Crate" }, { 322, 30, "Crate" }, { 327, 35, "Barrel" }, { 410, -30, "Crate" } }) do
			x, z = L(c[1], c[2])
			if x then put(c[3], x, z, { yaw = c[1] * 7, group = g }) end
		end
		x, z = L(262, 34) put("Boat", x, z, { yaw = 60, tilt = 6, group = g })
		x, z = L(346, -36) put("Boat", x, z, { yaw = -20, tilt = 6, group = g })
		local rng = Random.new(42)
		for r = 210, 440, 46 do
			x, z = L(r + 20, (r % 2 == 0 and 1 or -1) * rng:NextNumber(36, 46))
			if x then put(r % 3 == 0 and "Willow" or "Mangrove", x, z, { s = rng:NextNumber(0.85, 1.05), group = g }) end
		end
	end,
	-- glow road: small glowing mushroom clusters in all three colours and drifting fireflies
	Spawn3 = function(g)
		local function L(r, off) return P.lane("Spawn3", r, off) end
		local rng = Random.new(43)
		local kinds = { "GlowShrooms", "GlowShroomsViolet", "GlowShroomsTeal" }
		for i, r in ipairs({ 176, 208, 240, 272, 304, 336, 368, 400, 432 }) do
			local side = i % 2 == 0 and 1 or -1
			local x, z = L(r, side * rng:NextNumber(17, 24))
			if x then put(kinds[i % 3 + 1], x, z, { s = rng:NextNumber(0.9, 1.3), group = g }) end
			if i % 3 == 0 then
				x, z = L(r + 12, -side * rng:NextNumber(26, 34))
				if x then put("GiantShroomLime", x, z, { s = rng:NextNumber(0.6, 0.8), group = g }) end
			end
			if i % 2 == 1 then
				x, z = L(r, 0)
				if x then put("Fireflies", x, z, { group = g }) end
			end
		end
	end,
	-- totem road: carved totems stepping along the road and broken temple columns, a signpost
	Spawn4 = function(g)
		local function L(r, off) return P.lane("Spawn4", r, off) end
		for i, r in ipairs({ 200, 268, 336, 404 }) do
			local side = i % 2 == 0 and 1 or -1
			local x, z = L(r, side * 22)
			if x then put("Totem", x, z, { yaw = face(x, z, L(r, 0)), s = 0.9, group = g }) end
			x, z = L(r + 30, -side * 27)
			if x then put(i % 2 == 0 and "Column" or "Column2", x, z, { group = g }) end
		end
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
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
		for r = 140, 462, 17 do
			for _, side in ipairs({ -1, 1 }) do
				local u = rng:NextNumber()
				if u < 0.16 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(18, 21))
					if x then put("RockSmall", x, z, { s = rng:NextNumber(0.45, 0.75), group = g }) end
				elseif u < 0.46 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(11, 15))
					if x then put("Tuft", x, z, { s = rng:NextNumber(0.9, 1.3), group = g }) end
				elseif u < 0.6 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(13, 17))
					if x then put("Fern", x, z, { group = g }) end
				elseif u < 0.68 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(12, 16))
					if x then put("Reeds", x, z, { group = g }) end
				end
			end
		end
		ROADSIDE[sp]("Roadside_" .. sp)
	end
end

-- local frame of the lagoon: a along its long axis (outward from the base), b across it
local function lag(a, b)
	local L = D.LAGOON
	local r = math.rad(L.Deg)
	return L.X + math.cos(r) * a - math.sin(r) * b, L.Z + math.sin(r) * a + math.cos(r) * b
end
D.lag = lag

-- ------------------------------------------------------------------ East: the stilt village on the lagoon
function D.Village()
	local g = "StiltVillage"
	local L = D.LAGOON
	local rng = Random.new(11)
	local W = D.LEVEL
	-- the trading post on the inner shore, its lantern tower beside it, both facing the base
	local x, z = lag(-60, -6)
	put("StiltHouseLarge", x, z, { yaw = face(x, z, 0, 0), group = g })
	x, z = lag(-60, 20)
	put("LanternTower", x, z, { yaw = face(x, z, 0, 0), group = g })
	-- stilt houses out on the water, each turned to the boardwalk spine
	for _, h in ipairs({ { "StiltHouse", -22, -30 }, { "StiltHouseThatch", 4, 30 }, { "StiltHouse", 30, -28 }, { "StiltHouseThatch", 52, 12 }, { "StiltHouse", -30, 32 } }) do
		local hx, hz = lag(h[2], h[3])
		local tx, tz = lag(h[2], 0)
		put(h[1], hx, hz, { yaw = face(hx, hz, tx, tz), y = W, force = true, group = g })
	end
	-- the boardwalk spine across the lagoon and a short branch to each house
	local ax, az = lag(-40, 0)
	local bx, bz = lag(40, 0)
	local spineYaw = face(ax, az, bx, bz)
	for a = -44, 48, 16 do
		local sx, sz = lag(a, 0)
		put("Boardwalk", sx, sz, { yaw = spineYaw, y = W, force = true, group = g })
	end
	for _, br in ipairs({ { -22, -1 }, { 4, 1 }, { 30, -1 }, { -30, 1 } }) do
		local sx, sz = lag(br[1], br[2] * 12)
		put("BoardwalkShort", sx, sz, { yaw = spineYaw + 90, y = W, force = true, group = g })
	end
	local sx, sz = lag(52, 0)
	put("BoardwalkShort", sx, sz, { yaw = spineYaw + 90, y = W, force = true, group = g })
	-- pirogues tied along the spine and floating near the houses
	for _, b in ipairs({ { -8, 6, 0 }, { 18, -6, 10 }, { 40, 8, -20 }, { -40, -20, 30 } }) do
		local px, pz = lag(b[1], b[2])
		put("Boat", px, pz, { yaw = spineYaw + b[3], y = W - 0.1, group = g })
	end
	-- the shore landing at the trading post: nets, barrels, crates, a cauldron of swamp stew, a signpost
	for _, c in ipairs({ { "NetRack", -76, -22, 70 }, { "Barrel", -72, 8, 0 }, { "Barrel", -74, 11, 0 }, { "Crate", -70, 12, 20 }, { "Crate", -78, -6, 40 }, { "Cauldron", -80, 30, 0 }, { "Signpost", -84, -2, 0 } }) do
		local px, pz = lag(c[2], c[3])
		put(c[1], px, pz, { yaw = c[4] ~= 0 and spineYaw + c[4] or face(px, pz, 0, 0), group = g })
	end
	-- banks: mangroves standing in the shallows, cypress behind, reeds round the edge, lily pads on the water
	for k = 0, 23 do
		local t = k / 24 * math.pi * 2 + rng:NextNumber(-0.08, 0.08)
		local e = rng:NextNumber(0.96, 1.08)
		local px, pz = lag(math.cos(t) * L.RX * e, math.sin(t) * L.RZ * e)
		if not (math.cos(t) < -0.8) then -- keep the landing open
			put(k % 2 == 0 and "ReedsTall" or "Reeds", px, pz, { group = g })
		end
	end
	for _, c in ipairs({ { 70, -18, "Mangrove" }, { 58, -38, "Mangrove2" }, { 26, 46, "Mangrove" }, { -6, -48, "Mangrove2" }, { 74, 24, "CypressTall" }, { 44, -52, "Cypress" }, { -36, 52, "Cypress" }, { 52, 46, "Willow" }, { 92, -4, "CypressTall" }, { -12, 60, "CypressSmall" } }) do
		local px, pz = lag(c[1], c[2])
		put(c[3], px, pz, { s = rng:NextNumber(0.95, 1.15), group = g })
	end
	for _ = 1, 14 do
		local t = rng:NextNumber(0, 6.28)
		local e = rng:NextNumber(0.3, 0.85)
		local b = math.sin(t) * L.RZ * e
		local px, pz = lag(math.cos(t) * L.RX * e, b)
		if math.abs(b) > 7 then -- off the boardwalk
			put("LilyPads", px, pz, { y = W + 0.02, s = rng:NextNumber(0.8, 1.3), group = g })
		end
	end
	for _, c in ipairs({ { -20, 0 }, { 30, 0 }, { 64, 30 } }) do
		local px, pz = lag(c[1], c[2])
		put("Fireflies", px, pz, { y = W, group = g })
	end
end

-- ------------------------------------------------------------------ South: the glow-shroom grove
function D.Grove()
	local g = "ShroomGrove"
	local C = D.GROVE
	local rng = Random.new(21)
	-- the shroom king in the middle, giants around it in a loose ring, smaller giants between
	put("ShroomKing", C.X, C.Y, { yaw = 20, group = g })
	local giants = { "GiantShroom", "GiantShroomTeal", "GiantShroomLime" }
	for k = 0, 6 do
		local a = k * 360 / 7 + rng:NextNumber(-12, 12)
		local x, z = polar(a, rng:NextNumber(30, 44), C.X, C.Y)
		put(giants[k % 3 + 1], x, z, { s = rng:NextNumber(0.85, 1.2), yaw = rng:NextNumber(0, 360), group = g })
	end
	for k = 0, 8 do
		local a = k * 40 + 20 + rng:NextNumber(-10, 10)
		local x, z = polar(a, rng:NextNumber(54, 70), C.X, C.Y)
		put(giants[(k + 1) % 3 + 1], x, z, { s = rng:NextNumber(0.55, 0.8), group = g })
	end
	-- fairy rings of small glowing mushrooms
	for _, ring in ipairs({ { 18, -40, 8, "GlowShroomsViolet" }, { -26, 22, 7, "GlowShrooms" }, { 40, 34, 6, "GlowShroomsTeal" } }) do
		local cx, cz = C.X + ring[1], C.Y + ring[2]
		for k = 0, 7 do
			local x, z = polar(k * 45, ring[3], cx, cz)
			put(ring[4], x, z, { s = 0.7, group = g })
		end
		put("Fireflies", cx, cz, { group = g })
	end
	-- bog bubbles, mossy logs and stumps, ferns and hummocks on the mossy floor
	for _, c in ipairs({ { -14, -18, "BogBubbles" }, { 24, 12, "BogBubbles" }, { -40, -6, "BogBubbles" }, { 10, 52, "Log" }, { -50, -40, "Log" }, { 50, -14, "Stump" }, { -34, 48, "Stump" } }) do
		put(c[3], C.X + c[1], C.Y + c[2], { yaw = rng:NextNumber(0, 360), group = g })
	end
	for _ = 1, 22 do
		local a = rng:NextNumber(0, 360)
		local x, z = polar(a, rng:NextNumber(14, 76), C.X, C.Y)
		local u = rng:NextNumber()
		put(u < 0.4 and "Fern" or u < 0.7 and "FernLarge" or u < 0.85 and "Hummock" or "Tuft", x, z, { group = g })
	end
	put("Fireflies", C.X, C.Y, { group = g })
	put("Fireflies", C.X - 30, C.Y - 30, { group = g })
	-- the grove's edge: cypress and willows, snags
	for k = 0, 9 do
		local a = k * 36 + rng:NextNumber(-10, 10)
		local x, z = polar(a, rng:NextNumber(82, 96), C.X, C.Y)
		put(k % 4 == 0 and "Willow" or k % 4 == 2 and "Snag" or "Cypress", x, z, { s = rng:NextNumber(0.9, 1.2), group = g })
	end
end

-- ------------------------------------------------------------------ West: the witch's hollow
function D.Hollow()
	local g = "WitchHollow"
	local H = D.HOLLOW
	local rng = Random.new(31)
	local W = D.LEVEL
	-- the hut on its stump rising out of the pond, its door toward the base
	put("WitchHut", H.X, H.Z, { yaw = face(H.X, H.Z, 0, 0) + 30, y = W - 2.2, force = true, group = g })
	-- the shore on the base side: the cauldron, totems, lantern posts, barrels and a crate of bottles
	local sx, sz = polar(165 + 180, H.R + 10, H.X, H.Z)
	put("Cauldron", sx, sz, { group = g })
	for _, side in ipairs({ -1, 1 }) do
		local tx, tz = polar(165 + 180 + side * 28, H.R + 14, H.X, H.Z)
		put("Totem", tx, tz, { yaw = face(tx, tz, sx, sz), s = 0.85, group = g })
		local lx, lz = polar(165 + 180 + side * 52, H.R + 8, H.X, H.Z)
		put("LanternPost", lx, lz, { yaw = face(lx, lz, H.X, H.Z) + 90, group = g })
	end
	local bx, bz = polar(165 + 180 - 14, H.R + 16, H.X, H.Z)
	put("Barrel", bx, bz, { group = g })
	bx, bz = polar(165 + 180 + 14, H.R + 17, H.X, H.Z)
	put("Crate", bx, bz, { yaw = 30, group = g })
	-- lily pads and reeds in and round the pond, a pirogue
	for _ = 1, 10 do
		local a = rng:NextNumber(0, 360)
		local x, z = polar(a, rng:NextNumber(14, H.R * 0.8), H.X, H.Z)
		put("LilyPads", x, z, { y = W + 0.02, s = rng:NextNumber(0.9, 1.4), group = g })
	end
	for k = 0, 15 do
		local a = k * 22.5 + rng:NextNumber(-6, 6)
		local x, z = polar(a, H.R * rng:NextNumber(0.95, 1.12), H.X, H.Z)
		if math.abs(((a - 345 + 180) % 360) - 180) > 22 then
			put(k % 2 == 0 and "ReedsTall" or "Reeds", x, z, { group = g })
		end
	end
	local px, pz = polar(200, 20, H.X, H.Z)
	put("Boat", px, pz, { yaw = 40, y = W - 0.1, group = g })
	-- willows, snags and mangroves crowd the far banks in mixed sizes (one model in a row read as copy-paste),
	-- violet mushrooms glow among their roots
	local bank = { "Willow", "SnagTall", "Mangrove" }
	for k = 0, 8 do
		local a = 165 - 100 + k * 25 + rng:NextNumber(-6, 6)
		local x, z = polar(a, H.R + rng:NextNumber(14, 26), H.X, H.Z)
		put(bank[k % 3 + 1], x, z, { s = rng:NextNumber(0.8, 1.35), group = g })
		if k % 2 == 0 then
			local x2, z2 = polar(a + 8, H.R + rng:NextNumber(6, 10), H.X, H.Z)
			put("GlowShroomsViolet", x2, z2, { group = g })
		end
	end
	local gx, gz = polar(165, H.R + 40, H.X, H.Z)
	put("GiantShroom", gx, gz, { s = 0.9, group = g })
	put("Fireflies", H.X, H.Z, { y = W, group = g })
	put("Fireflies", sx, sz, { group = g })
end

-- ------------------------------------------------------------------ North: the sunken temple
function D.Temple()
	local g = "SunkenTemple"
	local T = D.TEMPLE
	local rng = Random.new(41)
	local W = D.LEVEL
	-- the temple sunk to its first tier, its stairs toward the base
	put("SunkenTemple", T.X, T.Z, { yaw = face(T.X, T.Z, 0, 0), y = W - 4.6, force = true, group = g })
	-- the frog idol on the near shore, gazing at the base
	local fx, fz = polar(255 + 180, T.R + 20, T.X, T.Z)
	put("FrogIdol", fx, fz, { yaw = face(fx, fz, 0, 0), s = 1.2, group = g })
	for _, side in ipairs({ -1, 1 }) do
		local bx, bz = polar(255 + 180 + side * 16, T.R + 26, T.X, T.Z)
		put("Brazier", bx, bz, { group = g })
	end
	-- broken columns standing in the water and around the shore, a few fallen in
	for k = 0, 7 do
		local a = k * 45 + 22 + rng:NextNumber(-8, 8)
		local inWater = k % 2 == 0
		local x, z = polar(a, inWater and rng:NextNumber(32, 40) or T.R + rng:NextNumber(8, 14), T.X, T.Z)
		put(k % 3 == 0 and "Column2" or "Column", x, z, { y = inWater and W - 2.4 or nil, force = inWater, group = g })
	end
	-- lily pads, reeds, willows and cypress round the pond
	for _ = 1, 12 do
		local a = rng:NextNumber(0, 360)
		local x, z = polar(a, rng:NextNumber(24, T.R * 0.85), T.X, T.Z)
		put("LilyPads", x, z, { y = W + 0.02, s = rng:NextNumber(0.9, 1.4), group = g })
	end
	for k = 0, 17 do
		local a = k * 20 + rng:NextNumber(-6, 6)
		local x, z = polar(a, T.R * rng:NextNumber(0.95, 1.1), T.X, T.Z)
		if math.abs(((a - 75 + 180) % 360) - 180) > 20 then
			put(k % 2 == 0 and "ReedsTall" or "Reeds", x, z, { group = g })
		end
	end
	for k = 0, 7 do
		local a = 255 - 80 + k * 23 + rng:NextNumber(-6, 6)
		local x, z = polar(a, T.R + rng:NextNumber(18, 30), T.X, T.Z)
		put(k % 3 == 0 and "Willow" or k % 3 == 1 and "CypressTall" or "Mangrove", x, z, { s = rng:NextNumber(0.95, 1.2), group = g })
	end
	put("Fireflies", T.X, T.Z, { y = W, group = g })
	put("Fireflies", fx, fz, { group = g })
end

-- ------------------------------------------------------------------ the old small ponds
-- each old pond off the lanes gets a fringe of reeds, a few lily pads and a tree or two on its bank
D.OLD_PONDS = {
	{ -457, -39, 20 }, { -420, -463, 12 }, { -391, 466, 26 }, { -380, -34, 26 }, { -374, 97, 18 }, { -326, 270, 20 },
	{ -218, -402, 20 }, { -145, -174, 22 }, { -106, 347, 28 }, { 23, 476, 20 }, { 194, -6, 8 }, { 242, -158, 24 },
	{ 302, 124, 12 }, { 314, -386, 18 }, { 336, -324, 16 }, { 408, -299, 26 }, { 430, -248, 20 }, { 456, -36, 12 },
	{ 460, -287, 12 },
}
function D.Ponds()
	local rng = Random.new(51)
	for i, pd in ipairs(D.OLD_PONDS) do
		local g = "Pond_" .. i
		local cx, cz, r = pd[1], pd[2], pd[3]
		local n = math.clamp(math.floor(r / 3), 4, 9)
		for k = 0, n - 1 do
			local a = k * 360 / n + rng:NextNumber(-10, 10)
			local x, z = polar(a, r * rng:NextNumber(0.9, 1.15), cx, cz)
			put(k % 3 == 0 and "ReedsTall" or "Reeds", x, z, { group = g })
		end
		for _ = 1, math.max(1, math.floor(r / 9)) do
			local x, z = polar(rng:NextNumber(0, 360), rng:NextNumber(0, r * 0.5), cx, cz)
			put("LilyPads", x, z, { group = g })
		end
		local x, z = polar(rng:NextNumber(0, 360), r + rng:NextNumber(8, 14), cx, cz)
		put(i % 3 == 0 and "Willow" or i % 3 == 1 and "Mangrove" or "Cypress", x, z, { s = rng:NextNumber(0.9, 1.15), group = g })
	end
end

-- ------------------------------------------------------------------ clusters between the scenes
D.SCENES = {
	{ Vector2.new(D.LAGOON.X, D.LAGOON.Z), 112 },
	{ D.GROVE, 104 },
	{ Vector2.new(D.HOLLOW.X, D.HOLLOW.Z), 84 },
	{ Vector2.new(D.TEMPLE.X, D.TEMPLE.Z), 92 },
}
function D.Clusters()
	local rng = Random.new(61)
	local plans = {
		{ "Cypress", "CypressSmall", "RockMedium", "Fern", "Tuft", "Knees" },
		{ "CypressTall", "Cypress", "Stump", "Hummock", "GlowShrooms" },
		{ "Mangrove", "Reeds", "Log", "Tuft", "Fern" },
		{ "Snag", "CypressSmall", "RockSmall", "Hummock", "GlowShroomsTeal" },
		{ "Willow", "Fern", "RockMedium", "GlowShroomsViolet" },
		{ "CypressTall", "Mangrove2", "Cypress", "FernLarge", "Log" },
	}
	local i = 0
	for _, m in ipairs(D.MIDS) do
		for _, c in ipairs({ { 24, 196 }, { -23, 238 }, { 20, 330 }, { -25, 420 }, { 0, 280 }, { 14, 380 }, { -12, 470 } }) do
			i += 1
			local cx, cz = polar(m + c[1], c[2])
			local plan = plans[i % #plans + 1]
			for _, sc in ipairs(D.SCENES) do
				if (Vector2.new(cx, cz) - sc[1]).Magnitude < sc[2] then plan = {} end
			end
			for k, name in ipairs(plan) do
				if name ~= "Knees" then
					local a = rng:NextNumber(0, 360)
					local r = k == 1 and 0 or rng:NextNumber(6, 16)
					local x, z = polar(a, r, cx, cz)
					put(name, x, z, { s = rng:NextNumber(0.9, 1.2), group = "Cluster_" .. i })
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ edges
-- near layer: mossy banks at the foot of the edge rock wall and a belt of giant cypresses in front of them;
-- far layer: colossal cypress silhouettes beyond the boundary, faded by the green haze
function D.Edges()
	local rng = Random.new(5)
	local kinds = { "Bank", "Bank2" }
	local sides = { { "N", 180 }, { "S", 0 }, { "E", 90 }, { "W", -90 } }
	local function at(sd, t, depth)
		if sd == "N" then return t, -depth elseif sd == "S" then return t, depth elseif sd == "E" then return depth, t end
		return -depth, t
	end
	for _, sd in ipairs(sides) do
		local t = -540
		while t < 540 do
			local kind = kinds[rng:NextInteger(1, #kinds)]
			local sc = rng:NextNumber(0.9, 1.4)
			local depth = 546 + rng:NextNumber(-8, 10)
			local x, z = at(sd[1], t, depth)
			put(kind, x, z, { yaw = sd[2] + rng:NextNumber(-30, 30), s = sc, force = true, sink = 4, group = "Edge_Near" })
			t += rng:NextNumber(70, 105) * sc
		end
		t = -520
		while t < 520 do
			local depth = rng:NextNumber(478, 514)
			local x, z = at(sd[1], t, depth)
			-- seen from 450+ studs in the haze: fewer, bigger silhouettes (the light CypressEdge build)
			put("CypressEdge", x, z, { s = rng:NextNumber(1.3, 1.8), group = "Edge_Trees" })
			if rng:NextNumber() < 0.15 then -- a smaller one in front now and then, so the belt has depth
				local x2, z2 = at(sd[1], t + rng:NextNumber(-10, 10), depth - rng:NextNumber(22, 34))
				put("CypressEdge", x2, z2, { s = rng:NextNumber(0.9, 1.15), group = "Edge_Trees" })
			end
			t += rng:NextNumber(52, 74)
		end
	end
	for _, c in ipairs({ { 536, 536 }, { -536, 536 }, { 536, -536 }, { -536, -536 } }) do
		put("Bank", c[1], c[2], { yaw = math.deg(math.atan2(c[1], c[2])) + 180, s = 1.6, force = true, sink = 4, group = "Edge_Near" })
	end
	-- far layer: colossal trees beyond the boundary (always streamed: 760+ studs out)
	for k = 0, 17 do
		local a = k * 20 + rng:NextNumber(-6, 6)
		local x, z = polar(a, rng:NextNumber(720, 840))
		local b = put("GiantTree", x, z, { yaw = rng:NextNumber(0, 360), s = rng:NextNumber(1, 1.5), force = true, y = -12, group = "Edge_FarTrees" })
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
			local half = 5 * m:GetScale()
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
