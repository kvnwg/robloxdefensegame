-- MapTools.SnowDecor (edit-time): hand-placed Snow arena (docs/design-review/snow-arena/PLAN.md).
-- Run with the Snow map restored in Edit, the kit built (ArtKit.Snow.Build) and the enemy routes stored in
-- ServerStorage._ArtRoutes. Every function places one area into workspace.Map.Decor.Cell_x_z via ArtKit.Place
-- (collidable props are refused in the lanes and the build area; see Place.Skipped):
--   local D = require(fresh clone); D.Init(); D.Backup(); D.Clear(); D.Terrain(); D.Rim(); D.Roads(); D.Lake();
--   D.Hamlet(); D.Grove(); D.Shrine(); D.PineHill(); D.Clusters(); D.Edges(); D.Finish()
-- Roads run almost N, E, S and W: Spawn1 (N, -70 deg), Spawn2 (E, 20), Spawn3 (S, 110), Spawn4 (W, 200). Scenes sit
-- in the sectors between them: north-east frozen lake (in the glacier basin), south-east woodcutters' hamlet (in
-- the hollow), south-west crystal grove (under the rock peak), north-west frost shrine (on the hilltop).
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
	P.Init("Snow")
	D.P = P
	return P
end

-- keeps the old decor once (ServerStorage.SnowDecorBackup), so the pass can be undone
function D.Backup()
	if SS:FindFirstChild("SnowDecorBackup") then return false end
	local b = workspace.Map.Decor:Clone()
	b.Name = "SnowDecorBackup"
	b.Parent = SS
	return true
end

function D.Clear()
	for _, c in ipairs(workspace.Map.Decor:GetChildren()) do c:Destroy() end
end

-- ------------------------------------------------------------------ terrain shaping
-- rewrites the terrain columns within R of (cx, cz): fn(x, z, top, topMat) returns the column's new surface
-- height and optional surface material, or nil to leave it. Fractional occupancy in the surface voxel keeps the
-- drawn surface at the asked height.
local function reshape(cx, cz, R, fn)
	local T = workspace.Terrain
	local reg = Region3.new(Vector3.new(cx - R, -64, cz - R), Vector3.new(cx + R, 200, cz + R)):ExpandToGrid(4)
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
							if mats[i][j][k] == MAT.Air or occ[i][j][k] < 1 then
								occ[i][j][k] = 1
								if mats[i][j][k] == MAT.Air then mats[i][j][k] = surf end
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

-- a level pad of radius r at height y (surface mat), blending back into the ground over `band` studs
local function pad(cx, cz, r, y, band, mat)
	band = band or 8
	reshape(cx, cz, r + band + 4, function(x, z, top)
		local d = Vector2.new(x - cx, z - cz).Magnitude
		if d <= r then return y, mat or MAT.Snow end
		if d < r + band then
			return y + (top - y) * smooth((d - r) / band), nil
		end
	end)
end
D.pad = pad

D.LAKE = { X = 326, Z = 30, Y = -11, RX = 52, RZ = 34 }
D.HAMLET = Vector2.new(62, 192)
D.GROVE = Vector2.new(-132, 128)
D.SHRINE = Vector2.new(-190, -240)
D.SHRINE_Y = 72
D.PINEHILL = Vector2.new(-20, -310)

-- the frozen lake sheet in the glacier basin, building pads in the hamlet and the shrine's hilltop plateau
function D.Terrain()
	-- the stray grass patch beside the plaza becomes snow
	local T = workspace.Terrain
	for x = -608, 600, 152 do
		for z = -608, 600, 152 do
			local r = Region3.new(Vector3.new(x, -96, z), Vector3.new(x + 152, 160, z + 152)):ExpandToGrid(4)
			T:ReplaceMaterial(r, 4, MAT.Grass, MAT.Snow)
			T:ReplaceMaterial(r, 4, MAT.LeafyGrass, MAT.Snow)
		end
	end
	local L = D.LAKE
	reshape(L.X, L.Z, math.max(L.RX, L.RZ) * 1.6, function(x, z, top)
		local u, v = (x - L.X) / L.RX, (z - L.Z) / L.RZ
		local e = math.sqrt(u * u + v * v)
		if e < 1 then return L.Y, MAT.Ice end
		if e < 1.5 then return L.Y + (top - L.Y) * smooth((e - 1) / 0.5), nil end
	end)
	-- hamlet: the lodge on the hollow floor, cabins on terraces around it
	for _, b in ipairs(D.HAMLET_PADS) do
		pad(b[1], b[2], b[3], b[4], 7)
	end
	-- shrine: a small level top on the hill, its shoulders eased into a snowy dome (no cut rock edge)
	local S, top = D.SHRINE, D.SHRINE_Y
	reshape(S.X, S.Y, 60, function(x, z, h)
		local d = Vector2.new(x - S.X, z - S.Y).Magnitude
		if d <= 15 then return top, MAT.Snow end
		if d < 52 then
			local t = smooth((d - 15) / 37)
			return top + (h - top) * t, (t < 0.7) and MAT.Snow or nil
		end
	end)
end

-- ------------------------------------------------------------------ base rim (r 118-150)
-- warming huts at the four sector midpoints (Frost thaws under them), braziers beside them, low stone walls and
-- juniper planters between the roads, stone gate pillars with fire bowls at each road mouth
D.MIDS = { -25, 65, 155, 245 }
function D.Rim()
	for i, m in ipairs(D.MIDS) do
		local g = "Rim_" .. m
		local x, z = polar(m, 146)
		put(i % 2 == 1 and "WarmingHut" or "WarmingHutBlue", x, z, { yaw = face(x, z, 0, 0), group = g })
		for _, side in ipairs({ -1, 1 }) do
			local bx, bz = polar(m + side * 6.4, 152)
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
			local tx, tz = polar(m + side * 12.5, 137)
			put("FrostTuft", tx, tz, { group = g })
			local dx, dz = polar(m + side * 9, 160)
			put("SnowDrift", dx, dz, { yaw = -(m + side * 9), group = g })
		end
	end
	for _, sp in ipairs(SPAWNS) do
		for _, side in ipairs({ -1, 1 }) do
			local x, z = P.lane(sp, 122, side * 19)
			put("GatePillar", x, z, { yaw = 0, group = "RoadMouth_" .. sp })
		end
	end
end

-- ------------------------------------------------------------------ roads
-- a lantern post every 45 studs on alternating sides, edge stones, drifts and tufts, then each road's own dressing
local ROADSIDE = {
	-- pine road: tall pines close in on both sides, a signpost at the mouth, a woodcutter's sled
	Spawn1 = function(g)
		local function L(r, off) return P.lane("Spawn1", r, off) end
		local rng = Random.new(41)
		local kinds = { "PineTall", "Pine", "Fir", "Pine", "PineLight" }
		local k = 0
		for r = 182, 440, 19 do
			for _, side in ipairs({ -1, 1 }) do
				if rng:NextNumber() < 0.8 then
					k += 1
					local x, z = L(r + rng:NextNumber(-5, 5) + (side > 0 and 9 or 0), side * rng:NextNumber(24, 36))
					if x then put(kinds[k % #kinds + 1], x, z, { s = rng:NextNumber(0.9, 1.25), group = g }) end
				end
			end
		end
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
		x, z = L(300, 25) put("Sled", x, z, { yaw = 30, group = g })
		x, z = L(306, 31) put("LogPile", x, z, { yaw = 80, group = g })
	end,
	-- fence road: log fences in long runs on both sides, log piles and a sled, a signpost
	Spawn2 = function(g)
		local function L(r, off) return P.lane("Spawn2", r, off) end
		for _, run in ipairs({ { 170, 230, 1 }, { 250, 330, 1 }, { 175, 250, -1 }, { 285, 360, -1 }, { 380, 440, 1 } }) do
			local a = Vector2.new(L(run[1], run[3] * 22))
			local b = Vector2.new(L(run[2], run[3] * 22))
			P.fence(a, b, { group = g })
		end
		local x, z = L(158, -21) put("Signpost", x, z, { group = g })
		x, z = L(240, 32) put("LogPile", x, z, { yaw = 10, group = g })
		x, z = L(246, 38) put("LogPile", x, z, { yaw = 100, s = 0.8, group = g })
		x, z = L(270, -31) put("Sled", x, z, { yaw = -20, group = g })
		x, z = L(372, -30) put("Barrel", x, z, { group = g })
		x, z = L(376, -35) put("Crate", x, z, { yaw = 25, group = g })
	end,
	-- ice road: small crystal clusters and ice shards, frozen puddles, rime trees
	Spawn3 = function(g)
		local function L(r, off) return P.lane("Spawn3", r, off) end
		local rng = Random.new(43)
		for i, r in ipairs({ 196, 248, 296, 344, 392, 440 }) do
			local side = i % 2 == 0 and 1 or -1
			local x, z = L(r, side * rng:NextNumber(24, 30))
			put("Crystals", x, z, { s = rng:NextNumber(0.7, 1), group = g })
			x, z = L(r + 14, -side * rng:NextNumber(14, 18))
			put("IceShards", x, z, { group = g })
		end
		for _, c in ipairs({ { 226, 30 }, { 318, -32 }, { 410, 28 } }) do
			local x, z = L(c[1], c[2])
			put("FrozenPuddle", x, z, { group = g })
		end
		for _, c in ipairs({ { 270, -34 }, { 366, 36 } }) do
			local x, z = L(c[1], c[2])
			put("RimeTree", x, z, { group = g })
		end
	end,
	-- cairn road: cairns stepping out along the road, rune stones now and then, a campfire camp off one side
	Spawn4 = function(g)
		local function L(r, off) return P.lane("Spawn4", r, off) end
		for i, r in ipairs({ 186, 232, 278, 324, 370, 416 }) do
			local side = i % 2 == 0 and 1 or -1
			local x, z = L(r, side * 21)
			put("Cairn", x, z, { group = g })
		end
		local x, z = L(255, -26) put("RuneStone", x, z, { yaw = face(x, z, P.lane("Spawn4", 255, 0)), group = g })
		x, z = L(392, 27) put("RuneStoneTall", x, z, { yaw = face(x, z, P.lane("Spawn4", 392, 0)), group = g })
		-- a hunters' camp: campfire, log benches, a lean of logs and a banner
		x, z = L(305, 46)
		put("Campfire", x, z, { yaw = face(x, z, P.lane("Spawn4", 305, 0)), group = g })
		local x2, z2 = L(316, 56) put("LogPile", x2, z2, { yaw = 40, group = g })
		x2, z2 = L(292, 58) put("BannerRed", x2, z2, { group = g })
		x2, z2 = L(300, 62) put("Sled", x2, z2, { yaw = 70, group = g })
		x2, z2 = L(158, -21) put("Signpost", x2, z2, { group = g })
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
		for r = 140, 462, 19 do
			for _, side in ipairs({ -1, 1 }) do
				local u = rng:NextNumber()
				if u < 0.18 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(18, 21))
					if x then put("RockSmall", x, z, { s = rng:NextNumber(0.45, 0.75), group = g }) end
				elseif u < 0.38 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(11, 15))
					if x then put("FrostTuft", x, z, { group = g }) end
				elseif u < 0.58 then
					local x, z, yaw = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(12, 16))
					if x then put("SnowDrift", x, z, { yaw = yaw, s = rng:NextNumber(0.8, 1.2), group = g }) end
				elseif u < 0.64 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(11, 15))
					if x then put("Pebbles", x, z, { group = g }) end
				end
			end
		end
		ROADSIDE[sp]("Roadside_" .. sp)
	end
end

-- ------------------------------------------------------------------ North-east: the frozen lake
function D.Lake()
	local L = D.LAKE
	local g = "FrozenLake"
	local rng = Random.new(11)
	-- the frozen waterfall spills off the peak on the east shore into the lake
	put("FrozenFalls", L.X + 74, L.Z - 4, { yaw = face(L.X + 74, L.Z - 4, L.X, L.Z), y = L.Y - 0.6, s = 1.5, force = true, group = g })
	-- ice-fishing huts out on the ice, each with its hole and stool facing the middle
	for _, h in ipairs({ { "FishingHut", -22, 10 }, { "FishingHutBlue", 10, -12 }, { "FishingHut", 18, 16 } }) do
		local x, z = L.X + h[2], L.Z + h[3]
		put(h[1], x, z, { yaw = face(x, z, L.X + 40, L.Z), y = L.Y, group = g })
	end
	-- a jetty from the west shore, a campfire and benches by it, a sled and crates
	put("Jetty", L.X - 52, L.Z + 6, { yaw = 90, y = L.Y - 0.4, force = true, group = g })
	put("Campfire", L.X - 74, L.Z - 6, { group = g })
	put("Sled", L.X - 70, L.Z + 18, { yaw = 60, group = g })
	put("Crate", L.X - 62, L.Z + 26, { yaw = 15, group = g })
	put("Barrel", L.X - 58, L.Z + 29, { group = g })
	put("Signpost", L.X - 88, L.Z + 12, { yaw = face(L.X - 88, L.Z + 12, 0, 0), group = g })
	-- shore: frost tufts and ice shards around the ice, snags and juniper on the banks
	for k = 0, 17 do
		local a = k * 20 + rng:NextNumber(-6, 6)
		local u, v = math.cos(math.rad(a)), math.sin(math.rad(a))
		local e = rng:NextNumber(1.04, 1.18)
		local x, z = L.X + u * L.RX * e, L.Z + v * L.RZ * e
		if not (a > 330 or a < 40) then -- not over the falls
			put(k % 3 == 0 and "IceShards" or "FrostTuft", x, z, { group = g })
		end
	end
	for _, t in ipairs({ { "Snag", -40, -46 }, { "Snag", 30, -44 }, { "Juniper", -58, -30 }, { "BerryBush", -48, 44 },
		{ "RockMedium", 50, -40 }, { "RockLarge", 58, 48 }, { "IceBlock", 44, 40 } }) do
		put(t[1], L.X + t[2], L.Z + t[3], { group = g })
	end
	-- pines on the north shore hill frame the lake from the base side
	for _, t in ipairs({ { "PineTall", -60, -112 }, { "Pine", -40, -104 }, { "Fir", -22, -122 }, { "Pine", -78, -96 },
		{ "PineSmall", -6, -100 }, { "PineTall", 8, -118 }, { "Pine", -94, -118 }, { "PineLight", -50, -132 } }) do
		put(t[1], L.X + t[2], L.Z + t[3], { s = 1.1, group = g })
	end
end

-- ------------------------------------------------------------------ South-east: the woodcutters' hamlet
-- {x, z, pad radius, pad height, model, yaw target}
D.HAMLET_PADS = {
	{ 72, 204, 19, -18.5 },  -- lodge
	{ 26, 170, 9, -15 },     -- cabin by the road
	{ 112, 160, 8, -12 },    -- small cabin
	{ 30, 226, 9, -9 },      -- cabin on the south terrace
	{ 120, 214, 7, -9 },     -- small cabin on the east slope
}
function D.Hamlet()
	local g = "Hamlet"
	local H = D.HAMLET
	local pads = D.HAMLET_PADS
	put("Lodge", pads[1][1], pads[1][2], { yaw = face(pads[1][1], pads[1][2], 0, 0), y = pads[1][4] - 0.1, group = g })
	put("Cabin", pads[2][1], pads[2][2], { yaw = face(pads[2][1], pads[2][2], -20, 160), y = pads[2][4] - 0.1, group = g }) -- faces the road
	put("CabinSmall", pads[3][1], pads[3][2], { yaw = face(pads[3][1], pads[3][2], H.X, H.Y), y = pads[3][4] - 0.1, group = g })
	put("Cabin", pads[4][1], pads[4][2], { yaw = face(pads[4][1], pads[4][2], H.X, H.Y), y = pads[4][4] - 0.1, group = g })
	put("CabinSmall", pads[5][1], pads[5][2], { yaw = face(pads[5][1], pads[5][2], H.X, H.Y), y = pads[5][4] - 0.1, group = g })
	-- the square: a well, a brazier, banners at the lodge porch
	put("Well", H.X - 14, H.Y - 18, { group = g })
	put("Brazier", H.X + 6, H.Y - 26, { group = g })
	local lx, lz = pads[1][1], pads[1][2]
	local fy = face(lx, lz, 0, 0)
	local f = CFrame.Angles(0, math.rad(fy), 0)
	for _, sd in ipairs({ -1, 1 }) do
		local p = Vector3.new(lx, 0, lz) + f:VectorToWorldSpace(Vector3.new(sd * 9, 0, -14))
		put(sd < 0 and "BannerBlue" or "BannerRed", p.X, p.Z, { yaw = fy, group = g })
	end
	-- woodcutters' yard: log piles, a sled, crates and barrels, a fenced pen
	for _, c in ipairs({ { "LogPile", 0, 196, 20 }, { "LogPile", 6, 204, 110 }, { "LogPile", 92, 236, 60 }, { "Sled", 46, 160, 30 },
		{ "Crate", 98, 186, 10 }, { "Crate", 101, 190, 40 }, { "Barrel", 95, 192, 0 }, { "Barrel", 44, 238, 0 }, { "Crate", 140, 196, 20 } }) do
		put(c[1], c[2], c[3], { yaw = c[4], group = g })
	end
	P.fence(Vector2.new(84, 148), Vector2.new(84, 130), { group = g })
	P.fence(Vector2.new(84, 130), Vector2.new(60, 126), { group = g })
	-- a lantern path in from the south road
	for _, l in ipairs({ { 14, 150 }, { 34, 156 }, { 54, 166 } }) do
		put("LanternPost", l[1], l[2], { yaw = xTo(H.X - l[1], H.Y - l[2]), group = g })
	end
	-- pines and snags on the slopes around the hollow; the peak behind the lodge stays bare
	for _, t in ipairs({ { "Pine", 132, 140 }, { "PineTall", 148, 162 }, { "Fir", 150, 236 }, { "Pine", 134, 252 }, { "PineSmall", 96, 266 },
		{ "Pine", 6, 252 }, { "PineTall", -10, 230 }, { "Snag", 160, 190 }, { "Juniper", 70, 150 }, { "BerryBush", 10, 214 },
		{ "Pine", 114, 120 }, { "PineLight", 78, 270 } }) do
		put(t[1], t[2], t[3], { s = 1.05, group = g })
	end
end

-- ------------------------------------------------------------------ South-west: the crystal grove
function D.Grove()
	local g = "CrystalGrove"
	local C = D.GROVE
	put("IceSpire", C.X, C.Y, { yaw = face(C.X, C.Y, 0, 0), s = 1.35, sink = 0.6, group = g })
	local rng = Random.new(21)
	-- a ring of clusters around the spire, the big lit ones nearest
	for k = 0, 8 do
		local a = k * 40 + rng:NextNumber(-12, 12)
		local r = rng:NextNumber(22, 34)
		local x, z = polar(a, r, C.X, C.Y)
		put(k % 3 == 0 and "CrystalsLarge" or "Crystals", x, z, { s = rng:NextNumber(0.9, 1.3), tilt = 6, sink = 0.4, group = g })
	end
	-- crystals climbing the rock peak's flank toward the summit
	for _, c in ipairs({ { -168, 92, 1.4 }, { -182, 76, 1.1 }, { -176, 108, 0.9 }, { -194, 96, 1.6 }, { -160, 64, 1 }, { -150, 50, 0.8 } }) do
		put(c[3] > 1.2 and "CrystalsLarge" or "Crystals", c[1], c[2], { s = c[3], tilt = 12, sink = 1.5, group = g })
	end
	for _, c in ipairs({ { "IceBlock", -100, 150 }, { "IceBlock", -168, 140 }, { "IceShards", -110, 108 }, { "IceShards", -150, 160 },
		{ "IceShards", -96, 128 }, { "FrozenPuddle", -118, 156 }, { "FrozenPuddle", -150, 116 }, { "RimeTree", -88, 160 },
		{ "RimeTree", -176, 164 }, { "RimeTree", -110, 180 }, { "RockMedium", -84, 104 }, { "RockLarge", -190, 150 } }) do
		put(c[1], c[2], c[3], { group = g })
	end
end

-- ------------------------------------------------------------------ North-west: the frost shrine on the hill
function D.Shrine()
	local g = "FrostShrine"
	local S, y = D.SHRINE, D.SHRINE_Y
	local fy = face(S.X, S.Y, 0, 0)
	put("Monolith", S.X, S.Y, { yaw = fy, y = y - 0.4, s = 1.5, group = g })
	-- a ring of rune stones facing the monolith, braziers on the base side
	for k = 0, 6 do
		local a = fy + 90 + k * (360 / 7) + 25
		local x, z = polar(-a, 17, S.X, S.Y)
		put("RuneStoneTall", x, z, { yaw = face(x, z, S.X, S.Y), s = k % 2 == 0 and 1.3 or 1.05, sink = 0.8, group = g })
	end
	local toBase = (Vector2.zero - S).Unit
	local side = Vector2.new(-toBase.Y, toBase.X)
	for _, sd in ipairs({ -1, 1 }) do
		local p = S + toBase * 22 + side * sd * 7
		put("Brazier", p.X, p.Y, { group = g })
	end
	-- a cairn path up the slope from the base side, and the dolmen at its foot
	for i, d in ipairs({ 36, 52, 68, 84 }) do
		local p = S + toBase * d + side * (i % 2 == 0 and 7 or -7)
		put("Cairn", p.X, p.Y, { s = 0.9 + i * 0.05, group = g })
	end
	local dp = S + toBase * 98 + side * 18
	put("Dolmen", dp.X, dp.Y, { yaw = face(dp.X, dp.Y, 0, 0), s = 1.2, group = g })
	for _, c in ipairs({ { "RockLarge", 30, -34, 1.3 }, { "RockLarge", -34, 26, 1.2 }, { "RockLarge", 6, 38, 1.1 }, { "RockMedium", 32, 14, 1.2 },
		{ "RockLarge", -28, -24, 1.1 }, { "Spire", -40, -2, 0.9 }, { "Snag", 40, 22, 1 }, { "Snag", -30, -40, 1 }, { "Juniper", 36, -6, 1 },
		{ "PineTall", -52, -22, 1.1 }, { "Pine", -44, -46, 1.1 }, { "Fir", -62, 6, 1.1 }, { "Pine", 50, -40, 1 }, { "PineTall", 46, 40, 1.1 } }) do
		local p = S + Vector2.new(c[2], c[3])
		put(c[1], p.X, p.Y, { s = c[4], sink = 1.5, tilt = 6, group = g })
	end
end

-- ------------------------------------------------------------------ the pine hill by the north road
function D.PineHill()
	local g = "PineHill"
	local H = D.PINEHILL
	local rng = Random.new(61)
	local kinds = { "PineTall", "Pine", "Fir", "Pine", "PineLight", "PineSmall" }
	local n = 0
	for ring, cnt in ipairs({ 1, 6, 11, 14 }) do
		local r = (ring - 1) * 17
		for k = 1, cnt do
			local a = k / cnt * 360 + rng:NextNumber(-12, 12) + ring * 17
			local x, z = polar(a, r + rng:NextNumber(-5, 5), H.X, H.Y)
			n += 1
			put(kinds[n % #kinds + 1], x, z, { s = rng:NextNumber(1, 1.35), group = g })
		end
	end
	for _, c in ipairs({ { "RockLarge", 50, 30 }, { "RockMedium", -56, 10 }, { "Snag", 44, -30 }, { "Juniper", -30, 52 } }) do
		put(c[1], H.X + c[2], H.Y + c[3], { group = g })
	end
end

-- ------------------------------------------------------------------ natural clusters between scenes and roads
D.SCENES = {
	{ Vector2.new(326, 30), 110 },  -- lake
	{ Vector2.new(70, 196), 90 },   -- hamlet
	{ Vector2.new(-150, 100), 95 }, -- grove and the rock peak
	{ Vector2.new(-190, -240), 75 },-- shrine
	{ Vector2.new(-20, -310), 70 }, -- pine hill
}
function D.Clusters()
	local rng = Random.new(31)
	local plans = {
		{ "Pine", "PineSmall", "RockMedium", "SnowDrift", "FrostTuft", "Pine" },
		{ "PineTall", "Pine", "Juniper", "Pebbles", "PineSmall" },
		{ "Fir", "PineLight", "RockLarge", "FrostTuft", "PineSmall" },
		{ "Snag", "PineSmall", "RockSmall", "SnowDrift", "Juniper" },
		{ "RimeTree", "Juniper", "IceShards", "RockMedium" },
		{ "PineTall", "Fir", "Pine", "BerryBush", "SnowDrift" },
	}
	local i = 0
	for _, m in ipairs(D.MIDS) do
		for _, c in ipairs({ { 24, 196 }, { -23, 238 }, { 20, 330 }, { -25, 420 }, { 0, 280 } }) do
			i += 1
			local cx, cz = polar(m + c[1], c[2])
			local plan = plans[i % #plans + 1]
			for _, sc in ipairs(D.SCENES) do
				if (Vector2.new(cx, cz) - sc[1]).Magnitude < sc[2] then plan = {} end
			end
			for k, name in ipairs(plan) do
				local a = rng:NextNumber(0, 360)
				local r = k == 1 and 0 or rng:NextNumber(6, 15)
				local x, z = polar(a, r, cx, cz)
				put(name, x, z, { s = rng:NextNumber(0.9, 1.2), group = "Cluster_" .. i })
			end
		end
	end
end

-- ------------------------------------------------------------------ edges
-- near layer: slate cliffs and spires at the foot of the terrain mountains (facing in) and a pine belt in front of
-- them; far layer: big snowy peaks beyond the boundary
function D.Edges()
	local rng = Random.new(5)
	local kinds = { "Crag", "Crag2" }
	local sides = { { "N", 180 }, { "S", 0 }, { "E", 90 }, { "W", -90 } }
	local function at(sd, t, depth)
		if sd == "N" then return t, -depth elseif sd == "S" then return t, depth elseif sd == "E" then return depth, t end
		return -depth, t
	end
	for _, sd in ipairs(sides) do
		local t = -540
		while t < 540 do
			local kind = kinds[rng:NextInteger(1, #kinds)]
			local sc = rng:NextNumber(0.9, 1.5)
			local depth = 544 + rng:NextNumber(-8, 10)
			local x, z = at(sd[1], t, depth)
			put(kind, x, z, { yaw = sd[2] + rng:NextNumber(-30, 30), s = sc, force = true, sink = 8, group = "Edge_Near" })
			t += rng:NextNumber(70, 110) * sc
		end
		-- pine belt in front of the cliffs (refused near the gates and lanes)
		t = -520
		while t < 520 do
			local depth = rng:NextNumber(476, 512)
			local x, z = at(sd[1], t, depth)
			put("PineFar", x, z, { s = rng:NextNumber(1.1, 1.5), group = "Edge_Pines" })
			if rng:NextNumber() < 0.3 then
				local x2, z2 = at(sd[1], t + rng:NextNumber(-8, 8), depth - rng:NextNumber(16, 26))
				put("PineFar", x2, z2, { s = rng:NextNumber(0.8, 1.05), group = "Edge_Pines" })
			end
			t += rng:NextNumber(30, 46)
		end
	end
	for _, c in ipairs({ { 536, 536 }, { -536, 536 }, { 536, -536 }, { -536, -536 } }) do
		put("Crag", c[1], c[2], { yaw = math.deg(math.atan2(c[1], c[2])) + 180, s = 1.8, force = true, sink = 8, group = "Edge_Near" })
	end
	-- far layer: big snowy peaks beyond the boundary, faded by the haze (always streamed: 760+ studs out)
	for k = 0, 15 do
		local a = k * 22.5 + rng:NextNumber(-7, 7)
		local x, z = polar(a, rng:NextNumber(780, 880))
		local b = put("Peak", x, z, { yaw = rng:NextNumber(0, 360), s = rng:NextNumber(1.2, 1.7), force = true, y = -6, group = "Edge_FarPeaks" })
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
	P.settleFences()
	return P.count(), P.Skipped
end

return D
