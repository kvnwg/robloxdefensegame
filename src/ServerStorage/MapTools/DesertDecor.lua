-- MapTools.DesertDecor (edit-time): hand-placed Desert arena (docs/design-review/desert-arena/PLAN.md).
-- Run with the Desert map restored in Edit, the kit built (ArtKit.Desert.Build) and the enemy routes stored
-- in ServerStorage._ArtRoutes. Every function places one area into workspace.Map.Decor.Cell_x_z via ArtKit.Place
-- (collidable props are refused in the lanes and the build area; see Place.Skipped):
--   local D = require(fresh clone); D.Init(); D.Clear(); D.Rim(); D.Roads(); D.Oasis(); D.Camp(); D.Temple();
--   D.Canyon(); D.Clusters(); D.Edges(); D.Finish()
-- Roads are the diagonals: Spawn1 (+x,-z), Spawn2 (+x,+z), Spawn3 (-x,+z), Spawn4 (-x,-z). Scenes sit in the
-- sectors between them: East oasis, South caravan camp, West temple on the ridge, North mesa canyon.
local SS = game:GetService("ServerStorage")
local D = {}
local P
local SPAWNS = { "Spawn1", "Spawn2", "Spawn3", "Spawn4" }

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

function D.Init()
	P = require(SS.MapTools.ArtKit.Place:Clone())
	P.Init("Desert")
	D.P = P
	return P
end

function D.Clear()
	for _, c in ipairs(workspace.Map.Decor:GetChildren()) do c:Destroy() end
end

-- ------------------------------------------------------------------ base rim (r 118-145)
-- shade pavilions at the four sector midpoints (Heat shelter close to the base), braziers beside them,
-- low adobe walls and agave planters between the roads, sandstone gate pillars with fire bowls at each road mouth
function D.Rim()
	local mids = { { 0, "ShadePavilion" }, { 90, "ShadePavilionTeal" }, { 180, "ShadePavilion" }, { 270, "ShadePavilionTeal" } }
	for _, mm in ipairs(mids) do
		local m = mm[1]
		local g = "Rim_" .. m
		local x, z = polar(m, 146)
		put(mm[2], x, z, { yaw = face(x, z, 0, 0), group = g })
		for _, side in ipairs({ -1, 1 }) do
			local bx, bz = polar(m + side * 6.2, 150)
			put("Brazier", bx, bz, { group = g })
			-- walls: three tangential sections, a planter at each end
			for i, da in ipairs({ 14.5, 19.2, 23.9 }) do
				local a = m + side * da
				local wx, wz = polar(a, 128)
				put("LowWall", wx, wz, { yaw = -(a + 90) + (i == 2 and 180 or 0), group = g })
			end
			for _, da in ipairs({ 10.6, 27.8 }) do
				local px, pz = polar(m + side * da, 128)
				put("Planter", px, pz, { group = g })
			end
			local tx, tz = polar(m + side * 12.5, 136)
			put("DryTuft", tx, tz, { group = g })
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
-- a lantern post every 45 studs on alternating sides, edge stones and dry tufts, then each road's own dressing
local ROADSIDE = {
	-- canyon road: hoodoos, a broken cart, a signpost
	Spawn1 = function(g)
		local function L(r, off) return P.lane("Spawn1", r, off) end
		local x, z = L(158, 21) put("Signpost", x, z, { group = g })
		x, z = L(232, 32) put("Hoodoo", x, z, { s = 1.1, group = g })
		x, z = L(244, 42) put("RockMedium", x, z, { group = g })
		x, z = L(286, -24) put("BrokenCart", x, z, { group = g })
		x, z = L(292, -30) put("Bones", x, z, { group = g })
		x, z = L(338, -36) put("HoodooTall", x, z, { group = g })
		x, z = L(352, -46) put("Hoodoo", x, z, { s = 0.8, group = g })
		x, z = L(402, 30) put("DeadTree", x, z, { group = g })
		x, z = L(410, 26) put("Bones", x, z, { group = g })
	end,
	-- palm road: palms in pairs, water jars at a stall, a well
	Spawn2 = function(g)
		local function L(r, off) return P.lane("Spawn2", r, off) end
		for i, r in ipairs({ 190, 250, 330, 410 }) do
			for _, side in ipairs({ -1, 1 }) do
				local x, z = L(r + side * 6, side * 23)
				local pal = (i + (side > 0 and 1 or 0)) % 2 == 0 and "Palm1" or "Palm2"
				put(pal, x, z, { group = g })
			end
		end
		local x, z = L(292, 30)
		put("StallTeal", x, z, { yaw = face(x, z, P.lane("Spawn2", 292, 0)), group = g })
		x, z = L(298, 40) put("Pots", x, z, { group = g })
		x, z = L(282, 41) put("Barrel", x, z, { group = g })
		x, z = L(262, -28) put("Well", x, z, { group = g })
		x, z = L(270, -34) put("Pots", x, z, { s = 0.8, group = g })
	end,
	-- pilgrim road: obelisk milestones, fallen columns, banners
	Spawn3 = function(g)
		local function L(r, off) return P.lane("Spawn3", r, off) end
		for i, r in ipairs({ 190, 290, 390 }) do
			local side = i % 2 == 0 and 1 or -1
			local x, z = L(r, side * 22)
			put("ObeliskSmall", x, z, { group = g })
		end
		local x, z = L(240, -28) put("Column", x, z, { group = g })
		x, z = L(338, 30) put("Column", x, z, { group = g, s = 1.1 })
		x, z = L(170, 21) put("BannerRed", x, z, { group = g })
		x, z = L(176, -21) put("BannerTeal", x, z, { group = g })
		x, z = L(430, -26) put("RockLarge", x, z, { group = g })
	end,
	-- bone road: dead trees, bones, a giant skull's ribcage off to one side
	Spawn4 = function(g)
		local function L(r, off) return P.lane("Spawn4", r, off) end
		local x, z = L(200, 24) put("DeadTree", x, z, { group = g })
		x, z = L(206, 20) put("Bones", x, z, { group = g })
		x, z = L(268, -26) put("DeadTree", x, z, { group = g, s = 1.2 })
		x, z = L(318, 50, nil)
		put("Ribcage", x, z, { yaw = 30, group = g })
		x, z = L(372, -30) put("Hoodoo", x, z, { group = g })
		x, z = L(384, -22) put("Bones", x, z, { group = g })
		x, z = L(430, 26) put("DeadTree", x, z, { group = g })
		x, z = L(160, -21) put("Signpost", x, z, { group = g })
	end,
}
function D.Roads()
	for si, sp in ipairs(SPAWNS) do
		local g = "Road_" .. sp
		local rng = Random.new(100 + si)
		for i, r in ipairs({ 165, 210, 255, 300, 345, 390, 435 }) do
			local side = (i % 2 == 0) and 1 or -1
			local x, z, _, _, right = P.lane(sp, r, side * 19)
			if x then put("TorchPost", x, z, { yaw = xTo(-right.X * side, -right.Y * side), group = g }) end
		end
		for r = 140, 462, 21 do
			for _, side in ipairs({ -1, 1 }) do
				local u = rng:NextNumber()
				if u < 0.2 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(18, 21))
					if x then put("RockSmall", x, z, { s = rng:NextNumber(0.45, 0.75), group = g }) end
				elseif u < 0.45 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(11, 16))
					if x then put(rng:NextNumber() < 0.5 and "DryTuft" or "DryTuft2", x, z, { group = g }) end
				elseif u < 0.52 then
					local x, z = P.lane(sp, r + rng:NextNumber(-6, 6), side * rng:NextNumber(11, 15))
					if x then put("Pebbles", x, z, { group = g }) end
				end
			end
		end
		ROADSIDE[sp]("Roadside_" .. sp)
	end
end

-- ------------------------------------------------------------------ East: the oasis
D.OASIS = Vector3.new(220, -14, 60) -- pond centre (x, water level, z)
function D.Water()
	local T = workspace.Terrain
	local W, A, SAND = Enum.Material.Water, Enum.Material.Air, Enum.Material.Sand
	local function edit(c, half, fn)
		local reg = Region3.new(c - half, c + half):ExpandToGrid(4)
		local mats, occ = T:ReadVoxels(reg, 4)
		local min = reg.CFrame.Position - reg.Size / 2
		for i = 1, #mats do
			for j = 1, #mats[i] do
				for k = 1, #mats[i][j] do
					local p = min + Vector3.new(i - 0.5, j - 0.5, k - 0.5) * 4
					local m2, o2 = fn(p, mats[i][j][k], occ[i][j][k])
					mats[i][j][k], occ[i][j][k] = m2, o2
				end
			end
		end
		T:WriteVoxels(reg, 4, mats, occ)
	end
	-- the old stray ponds go
	for _, c in ipairs({ Vector3.new(360, -10, 120), Vector3.new(-360, -10, -80) }) do
		edit(c, Vector3.new(48, 30, 48), function(_, m, o)
			if m == W then return A, 0 end
			return m, o
		end)
	end
	-- the oasis pool: a bowl dug down from the water level, filled to it, sand banks around
	local o, R = D.OASIS, 26
	edit(Vector3.new(o.X, o.Y, o.Z), Vector3.new(R + 12, 16, R + 12), function(p, m, oc)
		local d = Vector2.new(p.X - o.X, p.Z - o.Z).Magnitude
		if d < R then
			local depth = 7 * (1 - (d / R) ^ 2)
			if p.Y < o.Y and p.Y > o.Y - depth then return W, 1 end
		end
		if d < R + 10 and m ~= A and m ~= W then return SAND, oc end
		return m, oc
	end)
end
function D.Oasis()
	local o = D.OASIS
	local g = "Oasis"
	local rng = Random.new(7)
	for k = 0, 11 do
		local a = k * 30 + rng:NextNumber(-8, 8)
		local x, z = polar(a, rng:NextNumber(29, 37), o.X, o.Z)
		put(k % 2 == 0 and "Palm1" or "Palm2", x, z, { yaw = xTo(o.X - x, o.Z - z), s = rng:NextNumber(0.9, 1.2), group = g })
	end
	for k = 0, 13 do
		local a = k * 26 + rng:NextNumber(-6, 6)
		local x, z = polar(a, rng:NextNumber(23, 26.5), o.X, o.Z)
		put("Reeds", x, z, { group = g })
	end
	local x, z = polar(205, 50, o.X, o.Z)
	put("Pergola", x, z, { yaw = face(x, z, o.X, o.Z), group = g })
	x, z = polar(212, 56, o.X, o.Z) put("Rug", x, z, { yaw = face(x, z, o.X, o.Z), group = g })
	x, z = polar(120, 50, o.X, o.Z) put("Well", x, z, { group = g })
	x, z = polar(128, 55, o.X, o.Z) put("Pots", x, z, { group = g })
	x, z = polar(55, 60, o.X, o.Z) put("TentTeal", x, z, { yaw = face(x, z, o.X, o.Z), group = g })
	x, z = polar(68, 68, o.X, o.Z) put("Crate", x, z, { group = g })
	x, z = polar(-35, 58, o.X, o.Z) put("TentRed", x, z, { yaw = face(x, z, o.X, o.Z), group = g })
	x, z = polar(-48, 64, o.X, o.Z) put("Barrel", x, z, { group = g })
	x, z = polar(-28, 66, o.X, o.Z) put("Pots", x, z, { s = 0.8, group = g })
	x, z = polar(165, 62, o.X, o.Z) put("BannerTeal", x, z, { group = g })
	-- dry edge of the oasis: agaves and barrel cactus where the green gives out
	for k, a in ipairs({ 10, 85, 150, 240, 300 }) do
		x, z = polar(a, rng:NextNumber(70, 82), o.X, o.Z)
		put(k % 2 == 0 and "BarrelCactus" or "Agave", x, z, { group = g })
		x, z = polar(a + 8, rng:NextNumber(66, 76), o.X, o.Z)
		put("DryTuft", x, z, { group = g })
	end
end

-- ------------------------------------------------------------------ South: the caravan camp
function D.Camp()
	local g = "CaravanCamp"
	local cx, cz = 0, 335
	put("Windcatcher", 18, 404, { yaw = 0, s = 1.5, group = g })
	put("Brazier", cx, cz, { group = g })
	put("Rug", cx + 8, cz + 6, { yaw = 20, group = g })
	put("Rug", cx - 9, cz - 5, { yaw = -30, group = g })
	-- tents around the fire, fronts facing it
	for _, t in ipairs({ { "TentRed", -42, 322 }, { "TentTeal", 42, 318 }, { "TentRed", -30, 368 }, { "TentTeal", 34, 364 } }) do
		put(t[1], t[2], t[3], { yaw = face(t[2], t[3], cx, cz), s = 1.3, group = g })
	end
	-- a short market street at the camp entrance, awnings facing the base
	for _, s in ipairs({ { "StallTeal", -62, 276 }, { "StallRed", -36, 270 }, { "StallRed", 36, 270 }, { "StallTeal", 62, 276 } }) do
		put(s[1], s[2], s[3], { yaw = 0, s = 1.15, group = g })
	end
	put("BannerRed", -16, 258, { group = g })
	put("BannerTeal", 16, 258, { group = g })
	put("TorchPost", -22, 262, { yaw = 0, group = g })
	put("TorchPost", 22, 262, { yaw = 180, group = g })
	for _, c in ipairs({ { "Crate", -76, 286 }, { "Crate", -79, 292 }, { "Barrel", -72, 294 }, { "Pots", 76, 288 }, { "Barrel", 80, 282 },
		{ "Pots", -54, 336 }, { "Crate", 58, 334 }, { "Barrel", 61, 340 }, { "Cart", 84, 336 }, { "Cart", -78, 352 } }) do
		put(c[1], c[2], c[3], { yaw = (c[2] * 7 + c[3]) % 360, group = g })
	end
	-- rope corral east of the camp
	P.fence(Vector2.new(70, 370), Vector2.new(110, 370), { group = g })
	P.fence(Vector2.new(110, 370), Vector2.new(110, 402), { group = g })
	P.fence(Vector2.new(110, 402), Vector2.new(70, 402), { group = g })
	put("Pots", 102, 380, { s = 0.7, group = g })
	put("BrokenCart", -58, 404, { yaw = 30, group = g })
	put("Saguaro2", -96, 318, { group = g })
	put("Saguaro3", 98, 312, { group = g })
	put("PricklyPear", -92, 340, { group = g })
end

-- ------------------------------------------------------------------ West: the temple on the ridge
D.TEMPLE = Vector2.new(-300, 70)
function D.Temple()
	local g = "TempleRuins"
	local t = D.TEMPLE
	put("Temple", t.X, t.Y, { yaw = face(t.X, t.Y, 0, 0), s = 1.5, group = g })
	-- an avenue of obelisks running from the temple steps toward the base
	local dir = (-t).Unit
	local side = Vector2.new(-dir.Y, dir.X)
	for i, d in ipairs({ 58, 88, 118 }) do
		for _, sd in ipairs({ -1, 1 }) do
			local p = t + dir * d + side * sd * 15
			put(i == 1 and "Obelisk" or "ObeliskSmall", p.X, p.Y, { yaw = face(p.X, p.Y, 0, 0), group = g })
		end
	end
	put("Brazier", (t + dir * 40 + side * 12).X, (t + dir * 40 + side * 12).Y, { group = g })
	put("Brazier", (t + dir * 40 - side * 12).X, (t + dir * 40 - side * 12).Y, { group = g })
	-- the fallen colossus off one side of the temple, looking toward the base
	local f = t - side * 62 + dir * 10
	put("StoneFeet", f.X, f.Y, { yaw = face(f.X, f.Y, 0, 0), s = 1.4, group = g })
	for _, c in ipairs({ { 30, 40 }, { -20, -48 }, { 78, -36 }, { 96, 30 } }) do
		local q = t + dir * c[1] + side * c[2]
		put("Column", q.X, q.Y, { s = 0.9 + (c[1] % 3) * 0.15, group = g })
	end
	for _, c in ipairs({ { "RockLarge", -40, 52 }, { "RockMedium", -30, -60 }, { "RockMedium", 20, 70 }, { "Saguaro1", 60, 48 },
		{ "Saguaro2", -24, 80 }, { "Agave", 104, -30 }, { "BarrelCactus", 40, -58 }, { "DryTuft", 70, -24 }, { "DryTuft2", 50, 26 } }) do
		local q = t + dir * c[2] + side * c[3]
		put(c[1], q.X, q.Y, { group = g })
	end
end

-- ------------------------------------------------------------------ North: the mesa canyon
function D.Canyon()
	local g = "MesaCanyon"
	put("RockArch", 6, -250, { yaw = 0, s = 1.3, group = g })
	put("Mesa", -74, -362, { yaw = 15, s = 1.25, group = g })
	put("MesaSmall", 86, -340, { yaw = -20, s = 1.25, group = g })
	put("Mesa", 14, -468, { yaw = 4, s = 1.5, group = g })
	put("MesaSmall", -136, -262, { yaw = 40, s = 1.1, group = g })
	put("Ribcage", 0, -322, { yaw = 75, group = g })
	for _, h in ipairs({ { "Hoodoo", 58, -212 }, { "HoodooTall", 74, -228 }, { "Hoodoo", 66, -244, 0.8 }, { "HoodooTall", -52, -226 },
		{ "Hoodoo", -40, -290, 0.9 }, { "Hoodoo", 128, -290 }, { "HoodooTall", 140, -380 } }) do
		put(h[1], h[2], h[3], { s = h[4] or 1, group = g })
	end
	for _, t in ipairs({ { -24, -284 }, { 40, -300 }, { 104, -248 }, { -96, -300 } }) do
		put("DeadTree", t[1], t[2], { group = g })
	end
	for _, b in ipairs({ { 30, -270 }, { -18, -300 }, { 92, -296 } }) do
		put("Bones", b[1], b[2], { group = g })
	end
	for _, r in ipairs({ { "RockLarge", -30, -212 }, { "RockMedium", 32, -206 }, { "RockMedium", 112, -212 }, { "RockLarge", -110, -330 }, { "RockMedium", 50, -400 } }) do
		put(r[1], r[2], r[3], { group = g })
	end
end

-- ------------------------------------------------------------------ natural clusters between scenes and roads
D.SCENES = {
	{ Vector2.new(220, 60), 95 },   -- oasis
	{ Vector2.new(0, 335), 110 },   -- caravan camp
	{ Vector2.new(-300, 70), 120 }, -- temple
	{ Vector2.new(10, -330), 150 }, -- canyon
}
function D.Clusters()
	local rng = Random.new(31)
	local plans = {
		{ "Saguaro1", "BarrelCactus", "RockMedium", "DryTuft", "DryTuft2" },
		{ "Saguaro2", "PricklyPear", "RockSmall", "DryTuft", "Pebbles" },
		{ "Saguaro3", "Agave", "RockLarge", "DryTuft2" },
		{ "Saguaro1", "Saguaro3", "RockMedium", "Pebbles", "DryTuft" },
	}
	local i = 0
	for _, m in ipairs({ 0, 90, 180, 270 }) do
		for _, c in ipairs({ { 24, 196 }, { -23, 238 }, { 20, 330 }, { -25, 420 }, { 13, 470 } }) do
			i += 1
			local cx, cz = polar(m + c[1], c[2])
			local plan = plans[i % #plans + 1]
			for _, sc in ipairs(D.SCENES) do
				if (Vector2.new(cx, cz) - sc[1]).Magnitude < sc[2] then plan = {} end
			end
			for k, name in ipairs(plan) do
				local a = rng:NextNumber(0, 360)
				local r = k == 1 and 0 or rng:NextNumber(5, 12)
				local x, z = polar(a, r, cx, cz)
				put(name, x, z, { group = "Cluster_" .. i })
			end
		end
	end
end

-- ------------------------------------------------------------------ edges
-- near layer: banded cliffs and small buttes along the terrain wall (facing in); far layer: big buttes beyond it
function D.Edges()
	local rng = Random.new(5)
	-- near layer: a canyon rim of varied pieces along each side, facing in, at varied depth and height
	local kinds = { "Cliff", "Cliff2", "Cliff3", "Cliff", "Cliff2", "MesaSmall" }
	local sides = { { "N", 180 }, { "S", 0 }, { "E", 90 }, { "W", -90 } }
	for _, sd in ipairs(sides) do
		local t = -540
		while t < 540 do
			local kind = kinds[rng:NextInteger(1, #kinds)]
			local sc = kind == "MesaSmall" and rng:NextNumber(1.6, 2.2) or rng:NextNumber(1.25, 2.3)
			local depth = 548 + rng:NextNumber(-10, 16)
			local x, z
			if sd[1] == "N" then x, z = t, -depth elseif sd[1] == "S" then x, z = t, depth elseif sd[1] == "E" then x, z = depth, t else x, z = -depth, t end
			local piece = put(kind, x, z, { yaw = sd[2] + rng:NextNumber(-14, 14), s = sc, force = true, sink = 4, group = "Edge_Near" })
			-- the foot sits in the terrain slope, so the talus isn't needed (and it reads as tents from the base)
			if piece then
				for _, d in ipairs(piece:GetDescendants()) do
					if d.Name == "Talus" then d:Destroy() end
				end
			end
			-- now and then a lone spire stands in front of the wall
			if rng:NextNumber() < 0.22 then
				local f = depth - rng:NextNumber(34, 48)
				local u = t + rng:NextNumber(-20, 20)
				local hx, hz
				if sd[1] == "N" then hx, hz = u, -f elseif sd[1] == "S" then hx, hz = u, f elseif sd[1] == "E" then hx, hz = f, u else hx, hz = -f, u end
				put("HoodooTall", hx, hz, { s = rng:NextNumber(1.3, 1.9), force = true, group = "Edge_Near" })
			end
			t += rng:NextNumber(44, 66) * (sc / 1.8)
		end
	end
	for _, c in ipairs({ { 548, 548 }, { -548, 548 }, { 548, -548 }, { -548, -548 } }) do
		put("Butte", c[1], c[2], { yaw = 45, s = 0.6, force = true, sink = 6, group = "Edge_Near" })
	end
	-- far layer: big buttes beyond the boundary, hazy, their tops clear of the rim (always streamed: 780+ studs out)
	for k = 0, 15 do
		local a = k * 22.5 + rng:NextNumber(-7, 7)
		local x, z = polar(a, rng:NextNumber(760, 860))
		local b = put("Butte", x, z, { yaw = rng:NextNumber(0, 360), s = rng:NextNumber(1.3, 1.8), force = true, y = -6, group = "Edge_FarButtes" })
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

function D.Finish()
	P.settleFences()
	return P.count(), P.Skipped
end

return D
