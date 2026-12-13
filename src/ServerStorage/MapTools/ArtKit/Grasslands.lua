-- ArtKit.Grasslands (edit-time builder): builds the Grasslands asset kit into ServerStorage.ArtKit.Grasslands.
-- Every model: PrimaryPart "Base" (invisible) at the ground centre, attributes Kit = "Grasslands",
-- Radius (footprint, studs) and Solid (true = has collidable parts; keep it out of lanes and the build area).
-- Style: docs/art-direction.md (chunky low-poly, bevel caps, Grasslands palette). Shapes from LobbyPremium.Kit.
--   require(fresh clone).Build()            -> folder (rebuilds every model)
--   require(fresh clone).Preview(origin)    -> preview model laid out in rows (delete after review)
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic

local P = {
	leaf = { rgb(58, 122, 70), rgb(79, 154, 90), rgb(92, 168, 96), rgb(109, 184, 106), rgb(140, 204, 122) },
	pine = { rgb(34, 88, 68), rgb(44, 104, 74), rgb(56, 120, 82), rgb(72, 138, 92) },
	birch = { rgb(96, 160, 88), rgb(116, 176, 96), rgb(146, 196, 112) },
	blossom = { rgb(236, 128, 176), rgb(255, 154, 200), rgb(255, 188, 220) },
	wood = rgb(122, 82, 54), woodDark = rgb(90, 58, 40), woodLight = rgb(160, 114, 74),
	stone = rgb(150, 146, 156), stoneDark = rgb(116, 112, 124), stoneLight = rgb(182, 178, 186),
	roof = rgb(181, 82, 59), roofDark = rgb(150, 62, 46),
	plaster = rgb(240, 228, 204),
	flowers = { rgb(255, 154, 200), rgb(255, 224, 112), rgb(250, 244, 236), rgb(200, 172, 255) },
	hay = rgb(226, 190, 100), hayDark = rgb(190, 150, 70),
	iron = rgb(46, 42, 52), glow = rgb(255, 183, 102), light = rgb(255, 186, 116),
	snow = rgb(240, 244, 255), soil = rgb(96, 70, 52),
	mushroom = rgb(220, 70, 60), mushStem = rgb(240, 230, 210),
}
local TINT = rgb(255, 248, 232)

local G = {}
G.Palette = P

-- ------------------------------------------------------------------ helpers
local function nc(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end
local function tiny(p)
	nc(p)
	p.CastShadow = false
	return p
end
local part = Kit.part
local blob = Kit.blob
-- block with a lighter inset cap on its top face (the kit's bevel)
local function bevel(m, name, cf, size, col, mat, capCol)
	local b = part(m, name, cf, size, col, mat)
	local t = math.clamp(math.min(size.X, size.Z) * 0.06, 0.12, 0.45)
	local inset = math.min(size.X, size.Z) * 0.1
	local cap = part(m, name .. "Cap", cf * CFrame.new(0, size.Y / 2 + t / 2, 0),
		Vector3.new(size.X - inset * 2, t, size.Z - inset * 2), capCol or col:Lerp(TINT, 0.2), mat)
	return b, cap
end
-- cylinder standing along cf's up axis
local function cyl(m, name, cf, h, d, col, mat)
	return part(m, name, cf * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h, d, d), col, mat, Enum.PartType.Cylinder)
end
local function wedge(m, name, cf, size, col, mat)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = col
	w.Material = mat or SM
	w.Parent = m
	return w
end
local function pyramid(m, name, cf, w, h, col, mat)
	return Kit.pyramid(m, name, cf, w, h, col, mat)
end
-- rectangular pyramid (w along X, d along Z) from 4 corner wedges, base centre at cf
local function rpyramid(m, name, cf, w, d, h, col, mat)
	for i = 0, 3 do
		local a, b = w, d
		if i % 2 == 1 then a, b = d, w end
		local cw = Instance.new("CornerWedgePart")
		cw.Name = name
		cw.Anchored = true
		cw.Size = Vector3.new(a / 2, h, b / 2)
		cw.CFrame = cf * CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(a / 4, h / 2, -b / 4) * CFrame.Angles(0, math.pi, 0)
		cw.Color = col
		cw.Material = mat or SM
		cw.Parent = m
	end
end
-- faceted boulder chunk: body block + low pyramid top (flat-shaded rock look); cf = base centre
local function facet(m, name, cf, w, h, d, col, mat, topFrac)
	topFrac = topFrac or 0.4
	local bh = h * (1 - topFrac)
	part(m, name, cf * CFrame.new(0, bh / 2, 0), Vector3.new(w, bh, d), col, mat)
	rpyramid(m, name .. "Top", cf * CFrame.new(0, bh, 0), w, d, h * topFrac, col:Lerp(TINT, 0.16), mat)
end
local function newModel(name, radius, solid)
	local m = Instance.new("Model")
	m.Name = name
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Transparency = 1
	base.Size = Vector3.new(1, 0.1, 1)
	base.CFrame = CFrame.new()
	nc(base)
	base.CastShadow = false
	base.Parent = m
	m.PrimaryPart = base
	m:SetAttribute("Kit", "Grasslands")
	m:SetAttribute("Radius", radius)
	m:SetAttribute("Solid", solid == true)
	return m
end
local function finish(m, collide)
	-- collide = set of part names that keep collision; everything else is decorative
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
			if not (collide and collide[d.Name]) then
				nc(d)
			end
			local s = d.Size
			if s.X * s.Y * s.Z < 1.2 then d.CastShadow = false end
		end
	end
	return m
end

-- ------------------------------------------------------------------ trees
local function canopy(m, top, d, shades, rng, n)
	blob(m, "Canopy", top, Vector3.new(d, d * 0.78, d), shades[2], SM)
	for _ = 1, n or rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = d * rng:NextNumber(0.28, 0.4)
		local k = rng:NextNumber(0.5, 0.7)
		blob(m, "Canopy", top * CFrame.new(math.cos(a) * r, rng:NextNumber(-0.18, 0.1) * d, math.sin(a) * r),
			Vector3.new(d * k, d * k * 0.8, d * k), shades[rng:NextInteger(1, 3)], SM)
	end
	blob(m, "CanopyTop", top * CFrame.new(rng:NextNumber(-0.1, 0.1) * d, d * 0.3, rng:NextNumber(-0.1, 0.1) * d),
		Vector3.new(d * 0.56, d * 0.42, d * 0.56), shades[#shades], SM)
end
local function roots(m, r, h, col, rng)
	for i = 1, 3 do
		local a = i * 2.09 + rng:NextNumber(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = out * (r + h * 0.35) + Vector3.new(0, h / 2, 0)
		wedge(m, "Root", CFrame.lookAt(p, p + out), Vector3.new(r * 0.7, h, h * 0.8), col, M.Wood)
	end
end

function G.Oak(name, seed, shades)
	local rng = Random.new(seed)
	shades = shades or P.leaf
	local m = newModel(name, 4, true)
	local s = 1.5
	local th = 7 * s
	cyl(m, "Trunk", CFrame.new(0, th * 0.3, 0), th * 0.6, 1.9 * s, P.wood, M.Wood)
	cyl(m, "Trunk", CFrame.new(0, th * 0.78, 0) * CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), 0, math.rad(rng:NextNumber(-6, 6))), th * 0.5, 1.35 * s, P.wood, M.Wood)
	roots(m, 0.95 * s, 1.4 * s, P.woodDark, rng)
	part(m, "Branch", CFrame.new(1.0 * s, th * 0.72, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(42)), Vector3.new(0.7 * s, 3.2 * s, 0.7 * s), P.wood, M.Wood)
	canopy(m, CFrame.new(rng:NextNumber(-0.4, 0.4), th + 3 * s, rng:NextNumber(-0.4, 0.4)), 10.5 * s, shades, rng)
	return finish(m, { Trunk = true })
end

function G.Pine(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3.5, true)
	local s = 1.45
	cyl(m, "Trunk", CFrame.new(0, 1.6 * s, 0), 3.2 * s, 1.4 * s, P.woodDark, M.Wood)
	local y = 2.4 * s
	local tiers = { { 11, 6 }, { 9.2, 5.4 }, { 7.2, 4.8 }, { 5, 4.2 } }
	for i, t in ipairs(tiers) do
		pyramid(m, "Tier", CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(45 * i + rng:NextNumber(-10, 10)), 0), t[1] * s, t[2] * s, P.pine[i], SM)
		y += t[2] * s * 0.56
	end
	return finish(m, { Trunk = true })
end

function G.Birch(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, true)
	local bark = rgb(236, 230, 216)
	cyl(m, "Trunk", CFrame.new(0, 5, 0), 10, 1.7, bark, SM)
	cyl(m, "Trunk", CFrame.new(0.2, 11.5, 0) * CFrame.Angles(0, 0, math.rad(-5)), 5, 1.2, bark, SM)
	for i = 1, 4 do
		local y = 1.5 + i * 2.4
		local a = rng:NextNumber(0, 6.28)
		tiny(part(m, "Mark", CFrame.new(math.cos(a) * 0.55, y, math.sin(a) * 0.55) * CFrame.Angles(0, -a, 0), Vector3.new(0.3, 0.25, 0.8), rgb(60, 56, 60)))
	end
	local top = CFrame.new(0, 14.5, 0)
	blob(m, "Canopy", top, Vector3.new(9, 11, 9), P.birch[2], SM)
	for _ = 1, 4 do
		local a = rng:NextNumber(0, 6.28)
		blob(m, "Canopy", top * CFrame.new(math.cos(a) * 2.6, rng:NextNumber(-3, 1.5), math.sin(a) * 2.6), Vector3.new(5, 7, 5), P.birch[rng:NextInteger(1, 2)], SM)
	end
	blob(m, "CanopyTop", top * CFrame.new(0, 3.6, 0), Vector3.new(4.6, 5.4, 4.6), P.birch[3], SM)
	return finish(m, { Trunk = true })
end

function G.Blossom(name, seed)
	return G.Oak(name, seed, { P.blossom[1], P.blossom[2], P.blossom[2], P.blossom[3] })
end

-- ------------------------------------------------------------------ bushes
function G.Bush(name, seed, flowers)
	local rng = Random.new(seed)
	local m = newModel(name, 2.6, false)
	for _ = 1, rng:NextInteger(4, 5) do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0, 1.6)
		local k = rng:NextNumber(3.2, 4.6)
		blob(m, "Leaf", CFrame.new(math.cos(a) * r, k * 0.3, math.sin(a) * r), Vector3.new(k, k * 0.8, k), P.leaf[rng:NextInteger(1, 4)], SM)
	end
	blob(m, "LeafTop", CFrame.new(0.3, 2.7, -0.2), Vector3.new(3, 2, 3), P.leaf[5], SM)
	if flowers then
		local col = P.flowers[flowers]
		for _ = 1, 6 do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(0.6, 1.7)
			tiny(Kit.ball(m, "Flower", Vector3.new(math.cos(a) * r, rng:NextNumber(2.5, 3.5), math.sin(a) * r), 0.55, col, SM))
		end
	end
	return finish(m)
end

-- ------------------------------------------------------------------ rocks
function G.Rock(name, s, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.6 * s, true)
	local c1 = P.stone:Lerp(P.stoneDark, rng:NextNumber(0.35, 0.75))
	local cf = CFrame.new(0, -0.4 * s, 0) * CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-9, 9)))
	facet(m, "Rock", cf, 5 * s, 4 * s, 4 * s, c1, M.Slate, 0.45)
	facet(m, "Rock", CFrame.new(2.6 * s, -0.3 * s, 1.1 * s) * CFrame.Angles(math.rad(14), rng:NextNumber(0, 6), math.rad(-16)), 2.8 * s, 2.6 * s, 2.4 * s, c1:Lerp(P.stoneDark, 0.35), M.Slate, 0.5)
	facet(m, "Rock", CFrame.new(-2.3 * s, -0.2 * s, -1.3 * s) * CFrame.Angles(math.rad(-10), rng:NextNumber(0, 6), math.rad(12)), 1.9 * s, 1.6 * s, 1.7 * s, c1:Lerp(P.stoneLight, 0.25), M.Slate, 0.5)
	-- moss sits on the shoulder of the main chunk
	blob(m, "Moss", cf * CFrame.new(-0.5 * s, 3.05 * s, 0.3 * s), Vector3.new(3.4, 1.1, 2.8) * s, P.leaf[2], SM)
	blob(m, "Moss", cf * CFrame.new(0.6 * s, 2.95 * s, -0.5 * s), Vector3.new(2.4, 0.9, 2) * s, P.leaf[4], SM)
	return finish(m, { Rock = true })
end

-- big cliff / edge piece (about 36 x 44 x 18 studs)
function G.Cliff(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 18, true)
	local cols = { P.stoneDark, P.stone:Lerp(P.stoneDark, 0.4), P.stone }
	-- stepped faceted crags: a wide base, two staggered upper chunks, a grassy shelf and a bush on top
	local chunks = {
		{ 0, -2, 0, 38, 22, 20, 0.42, 1 },
		{ -7, 11, 1, 22, 20, 15, 0.5, 2 },
		{ 8, 9, -1, 18, 28, 14, 0.55, 3 },
		{ 16, -2, 4, 12, 14, 10, 0.45, 2 },
		{ -17, -2, 3, 10, 11, 9, 0.45, 3 },
	}
	for _, c in ipairs(chunks) do
		local cf = CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), math.rad(rng:NextNumber(-20, 20)), math.rad(rng:NextNumber(-7, 7)))
		facet(m, "Rock", cf, c[4], c[5], c[6], cols[c[8]], M.Slate, c[7])
	end
	blob(m, "Moss", CFrame.new(-12, 14, 2), Vector3.new(9, 3, 7), P.leaf[2], SM)
	blob(m, "Moss", CFrame.new(-7, 26, 1), Vector3.new(7, 2.6, 6), P.leaf[3], SM)
	blob(m, "Moss", CFrame.new(8, 30, -1), Vector3.new(5, 2.4, 4), P.leaf[4], SM)
	blob(m, "Moss", CFrame.new(14, 9.8, 4), Vector3.new(6, 2, 5), P.leaf[3], SM)
	return finish(m, { Rock = true })
end

-- far mountain (backdrop beyond the map edge)
function G.Mountain(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 90, false)
	local w, h = 190, 165
	local rot = CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
	pyramid(m, "Peak", rot, w, h, P.stoneDark, M.Slate)
	local f = 0.3
	pyramid(m, "Snow", rot * CFrame.new(0, h * (1 - f) - 0.8, 0), w * f * 1.05, h * f * 1.02, P.snow, M.Snow)
	local side = rot * CFrame.new(rng:NextNumber(55, 70), 0, rng:NextNumber(20, 40)) * CFrame.Angles(0, math.rad(30), 0)
	pyramid(m, "Peak", side, w * 0.65, h * 0.62, P.stone:Lerp(P.stoneDark, 0.5), M.Slate)
	pyramid(m, "Snow", side * CFrame.new(0, h * 0.62 * 0.78 - 0.6, 0), w * 0.65 * 0.23, h * 0.62 * 0.23, P.snow, M.Snow)
	pyramid(m, "Foothill", rot * CFrame.new(-20, 0, -10) * CFrame.Angles(0, math.rad(20), 0), w * 1.15, h * 0.3, P.leaf[1], M.Grass)
	return finish(m)
end

-- ------------------------------------------------------------------ fences, walls, planters
function G.Fence(name)
	local m = newModel(name, 4.5, true)
	for _, x in ipairs({ -4, 4 }) do
		bevel(m, "Post", CFrame.new(x, 1.8, 0), Vector3.new(0.8, 3.6, 0.8), P.wood, M.Wood)
	end
	part(m, "Rail", CFrame.new(0, 1.3, 0), Vector3.new(8.6, 0.5, 0.32), P.woodLight, M.WoodPlanks)
	part(m, "Rail", CFrame.new(0, 2.7, 0) * CFrame.Angles(0, 0, math.rad(1.5)), Vector3.new(8.6, 0.5, 0.32), P.woodLight, M.WoodPlanks)
	return finish(m, { Post = true, Rail = true })
end
function G.FencePost(name)
	local m = newModel(name, 0.6, true)
	bevel(m, "Post", CFrame.new(0, 1.9, 0), Vector3.new(0.9, 3.8, 0.9), P.wood, M.Wood)
	return finish(m, { Post = true })
end
function G.LowWall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5.5, true)
	bevel(m, "Wall", CFrame.new(0, 1.2, 0), Vector3.new(10, 2.6, 2.2), P.stone, M.Cobblestone, P.stoneLight)
	bevel(m, "Stone", CFrame.new(rng:NextNumber(-3, 3), 0.5, 1.2) * CFrame.Angles(0, math.rad(rng:NextNumber(-15, 15)), 0), Vector3.new(1.8, 1.2, 1.2), P.stoneDark, M.Slate)
	blob(m, "Moss", CFrame.new(rng:NextNumber(-3, 3), 2.7, 0), Vector3.new(3, 0.6, 2), P.leaf[3], SM)
	return finish(m, { Wall = true })
end
function G.Planter(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3.2, true)
	bevel(m, "Box", CFrame.new(0, 0.9, 0), Vector3.new(5.2, 1.8, 2.8), P.wood, M.WoodPlanks, P.woodLight)
	part(m, "Soil", CFrame.new(0, 1.86, 0), Vector3.new(4.4, 0.2, 2.1), P.soil, M.Ground)
	for i = -1, 1 do
		blob(m, "Leaf", CFrame.new(i * 1.4, 2.3, rng:NextNumber(-0.3, 0.3)), Vector3.new(1.9, 1.3, 1.7), P.leaf[rng:NextInteger(2, 4)], SM)
	end
	local col = P.flowers[rng:NextInteger(1, #P.flowers)]
	for _ = 1, 6 do
		tiny(Kit.ball(m, "Flower", Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(2.6, 3.2), rng:NextNumber(-0.8, 0.8)), 0.55, col, SM))
	end
	return finish(m, { Box = true })
end

-- ------------------------------------------------------------------ lantern post (practical light)
function G.LanternPost(name)
	local m = newModel(name, 1.2, true)
	bevel(m, "Foot", CFrame.new(0, 0.5, 0), Vector3.new(2, 1, 2), P.stone, M.Slate)
	part(m, "Post", CFrame.new(0, 6.6, 0), Vector3.new(0.85, 11.2, 0.85), P.wood, M.Wood)
	bevel(m, "Top", CFrame.new(0, 12.35, 0), Vector3.new(1.2, 0.5, 1.2), P.woodDark, M.Wood)
	part(m, "Arm", CFrame.new(1.4, 11.6, 0), Vector3.new(3.4, 0.5, 0.5), P.woodLight, M.Wood)
	part(m, "Brace", CFrame.new(0.85, 10.75, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.9, 0.35, 0.35), P.woodLight, M.Wood)
	tiny(part(m, "Chain", CFrame.new(2.7, 11.0, 0), Vector3.new(0.14, 0.8, 0.14), P.iron, M.Metal))
	part(m, "Plate", CFrame.new(2.7, 10.45, 0), Vector3.new(1.5, 0.25, 1.5), P.iron, M.Metal)
	local glass = part(m, "Glass", CFrame.new(2.7, 9.55, 0), Vector3.new(1.05, 1.5, 1.05), P.glow, M.Neon)
	glass.Transparency = 0.1
	part(m, "Bottom", CFrame.new(2.7, 8.68, 0), Vector3.new(1.4, 0.25, 1.4), P.iron, M.Metal)
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		tiny(part(m, "Bar", CFrame.new(2.7 + c[1] * 0.6, 9.55, c[2] * 0.6), Vector3.new(0.14, 1.6, 0.14), P.iron, M.Metal))
	end
	pyramid(m, "Roof", CFrame.new(2.7, 10.55, 0), 1.7, 0.75, P.iron, M.Metal)
	local l = Kit.light(glass, P.light, 26, 2.2, false)
	l.Name = "LanternLight"
	return finish(m, { Post = true, Foot = true })
end

-- stone gate pillar with a lantern on top (frames lane entrances)
function G.GatePillar(name)
	local m = newModel(name, 2, true)
	bevel(m, "Plinth", CFrame.new(0, 0.6, 0), Vector3.new(3.8, 1.2, 3.8), P.stoneDark, M.Slate)
	part(m, "Shaft", CFrame.new(0, 4.2, 0), Vector3.new(2.8, 6, 2.8), P.stone, M.Cobblestone)
	bevel(m, "Capital", CFrame.new(0, 7.6, 0), Vector3.new(3.6, 0.8, 3.6), P.stoneDark, M.Slate)
	part(m, "Plate", CFrame.new(0, 8.25, 0), Vector3.new(1.7, 0.3, 1.7), P.iron, M.Metal)
	local glass = part(m, "Glass", CFrame.new(0, 9.3, 0), Vector3.new(1.25, 1.8, 1.25), P.glow, M.Neon)
	glass.Transparency = 0.1
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		tiny(part(m, "Bar", CFrame.new(c[1] * 0.72, 9.3, c[2] * 0.72), Vector3.new(0.16, 1.9, 0.16), P.iron, M.Metal))
	end
	part(m, "Cap", CFrame.new(0, 10.3, 0), Vector3.new(1.9, 0.25, 1.9), P.iron, M.Metal)
	pyramid(m, "Roof", CFrame.new(0, 10.42, 0), 1.9, 0.9, P.iron, M.Metal)
	tiny(Kit.ball(m, "Finial", Vector3.new(0, 11.45, 0), 0.4, P.iron, M.Metal))
	blob(m, "Moss", CFrame.new(0.6, 8.05, -0.4), Vector3.new(2, 0.5, 1.6), P.leaf[3], SM)
	Kit.light(glass, P.light, 28, 2.3, false).Name = "LanternLight"
	return finish(m, { Plinth = true, Shaft = true, Capital = true })
end

-- ------------------------------------------------------------------ ground details
function G.Tuft(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 0.6, false)
	local col = P.leaf[3]:Lerp(P.leaf[5], rng:NextNumber(0, 0.6))
	for _ = 1, 4 do
		local h = rng:NextNumber(1.1, 2.1)
		tiny(wedge(m, "Blade", CFrame.new(rng:NextNumber(-0.5, 0.5), h / 2 - 0.1, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-12, 12))),
			Vector3.new(0.15, h, rng:NextNumber(0.6, 1.0)), col, SM))
	end
	return finish(m)
end
function G.Pebbles(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.5, false)
	for _ = 1, 4 do
		local k = rng:NextNumber(0.5, 1.2)
		tiny(blob(m, "Pebble", CFrame.new(rng:NextNumber(-1.4, 1.4), k * 0.15, rng:NextNumber(-1.4, 1.4)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Vector3.new(k * 1.3, k * 0.6, k), P.stone:Lerp(P.stoneLight, rng:NextNumber()), M.Slate))
	end
	return finish(m)
end
function G.Flowers(name, seed, colIdx)
	local rng = Random.new(seed)
	local m = newModel(name, 1.8, false)
	tiny(blob(m, "Leaves", CFrame.new(0, 0.2, 0), Vector3.new(3.4, 0.7, 3), P.leaf[3], SM))
	local col = P.flowers[colIdx]
	for _ = 1, 7 do
		tiny(Kit.ball(m, "Bloom", Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(0.7, 1.3), rng:NextNumber(-1.3, 1.3)), rng:NextNumber(0.45, 0.65), col, SM))
	end
	tiny(Kit.ball(m, "Bloom", Vector3.new(rng:NextNumber(-1, 1), 1.1, rng:NextNumber(-1, 1)), 0.5, P.flowers[3], SM))
	return finish(m)
end
function G.Mushrooms(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.4, false)
	for _ = 1, 3 do
		local h = rng:NextNumber(0.8, 1.7)
		local p = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		tiny(cyl(m, "Stem", CFrame.new(p + Vector3.new(0, h / 2, 0)), h, h * 0.4, P.mushStem, SM))
		tiny(blob(m, "Cap", CFrame.new(p + Vector3.new(0, h, 0)), Vector3.new(h * 1.4, h * 0.65, h * 1.4), P.mushroom, SM))
		tiny(Kit.ball(m, "Dot", p + Vector3.new(h * 0.25, h * 1.22, 0), h * 0.22, P.plaster, SM))
	end
	return finish(m)
end
function G.Reeds(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.2, false)
	for _ = 1, 6 do
		local h = rng:NextNumber(2.4, 4)
		local p = Vector3.new(rng:NextNumber(-1, 1), h / 2, rng:NextNumber(-1, 1))
		tiny(part(m, "Reed", CFrame.new(p) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-8, 8))), Vector3.new(0.2, h, 0.2), P.leaf[rng:NextInteger(1, 3)], SM))
		if rng:NextNumber() < 0.5 then
			tiny(part(m, "Cattail", CFrame.new(p + Vector3.new(0, h / 2 - 0.3, 0)), Vector3.new(0.36, 0.9, 0.36), P.woodDark, SM))
		end
	end
	return finish(m)
end
function G.SteppingStone(name)
	local m = newModel(name, 1.6, false)
	bevel(m, "Stone", CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0.3, 0), Vector3.new(3, 0.6, 2.6), P.stone, M.Slate)
	return finish(m)
end

-- ------------------------------------------------------------------ dressing props
function G.Crate(name)
	local m = newModel(name, 2, true)
	bevel(m, "Crate", CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), P.woodLight, M.WoodPlanks)
	part(m, "Band", CFrame.new(0, 1.5, 0), Vector3.new(3.12, 0.45, 3.12), P.woodDark, M.Wood)
	part(m, "Band", CFrame.new(0, 1.5, 0), Vector3.new(0.45, 3.06, 3.12), P.woodDark, M.Wood)
	return finish(m, { Crate = true })
end
function G.Barrel(name)
	local m = newModel(name, 1.5, true)
	cyl(m, "Barrel", CFrame.new(0, 1.8, 0), 3.6, 2.6, P.woodLight, M.Wood)
	cyl(m, "Band", CFrame.new(0, 0.8, 0), 0.32, 2.72, P.iron, M.Metal)
	cyl(m, "Band", CFrame.new(0, 2.8, 0), 0.32, 2.72, P.iron, M.Metal)
	cyl(m, "Lid", CFrame.new(0, 3.62, 0), 0.12, 2.3, P.woodDark, M.WoodPlanks)
	return finish(m, { Barrel = true })
end
function G.HayBale(name)
	local m = newModel(name, 2.4, true)
	bevel(m, "Hay", CFrame.new(0, 1.3, 0), Vector3.new(4.2, 2.6, 2.8), P.hay, M.Fabric, P.hay:Lerp(TINT, 0.3))
	for _, x in ipairs({ -1.1, 1.1 }) do
		part(m, "Twine", CFrame.new(x, 1.3, 0), Vector3.new(0.18, 2.72, 2.92), P.hayDark, M.Fabric)
	end
	return finish(m, { Hay = true })
end
function G.Signpost(name)
	local m = newModel(name, 1.5, true)
	bevel(m, "Post", CFrame.new(0, 3.2, 0), Vector3.new(0.7, 6.4, 0.7), P.wood, M.Wood)
	for _, d in ipairs({ { 1, 5.3, 8, P.woodLight }, { -1, 4.1, -12, P.wood:Lerp(P.woodLight, 0.5) } }) do
		local cf = CFrame.new(0, d[2], 0) * CFrame.Angles(0, math.rad(d[3]), 0)
		part(m, "Board", cf * CFrame.new(d[1] * 1.6, 0, 0.45), Vector3.new(3.2, 0.9, 0.22), d[4], M.WoodPlanks)
		wedge(m, "Tip", cf * CFrame.new(d[1] * 3.55, 0, 0.45) * CFrame.Angles(0, math.rad(d[1] * 90), math.rad(90)), Vector3.new(0.9, 0.22, 0.7), d[4], M.WoodPlanks)
	end
	return finish(m, { Post = true })
end
function G.Cart(name)
	local m = newModel(name, 4, true)
	bevel(m, "Bed", CFrame.new(0, 2.2, 0), Vector3.new(6, 0.6, 3.6), P.woodLight, M.WoodPlanks)
	for _, z in ipairs({ -1.75, 1.75 }) do
		part(m, "Side", CFrame.new(0, 3.0, z), Vector3.new(6, 1.1, 0.3), P.wood, M.WoodPlanks)
		local wcf = CFrame.new(-0.6, 1.5, z * 1.22) * CFrame.Angles(0, math.rad(90), 0)
		part(m, "Wheel", wcf, Vector3.new(0.5, 3, 3), P.woodDark, M.Wood, Enum.PartType.Cylinder)
		tiny(part(m, "Hub", wcf, Vector3.new(0.7, 0.8, 0.8), P.iron, M.Metal, Enum.PartType.Cylinder))
		part(m, "Handle", CFrame.new(4.6, 1.8, z * 0.8) * CFrame.Angles(0, 0, math.rad(-14)), Vector3.new(4, 0.35, 0.35), P.wood, M.Wood)
	end
	part(m, "Side", CFrame.new(-3.05, 3.0, 0), Vector3.new(0.3, 1.1, 3.6), P.wood, M.WoodPlanks)
	blob(m, "Load", CFrame.new(-0.4, 3.2, 0), Vector3.new(4.6, 2.2, 3), P.hay, M.Fabric)
	part(m, "Leg", CFrame.new(2.6, 1.1, 0), Vector3.new(0.4, 2.2, 0.4), P.wood, M.Wood)
	return finish(m, { Bed = true, Wheel = true, Side = true })
end
function G.Campfire(name)
	local m = newModel(name, 2.6, true)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		bevel(m, "Stone", CFrame.new(math.cos(a) * 2, 0.35, math.sin(a) * 2) * CFrame.Angles(0, -a, 0), Vector3.new(1.1, 0.8, 1.4), P.stone:Lerp(P.stoneDark, (i % 2) * 0.4), M.Slate)
	end
	for i = 0, 2 do
		part(m, "Log", CFrame.new(0, 0.45, 0) * CFrame.Angles(0, i * 2.09, 0) * CFrame.new(0.7, 0, 0) * CFrame.Angles(0, 0, math.rad(70)), Vector3.new(0.6, 2.8, 0.6), P.woodDark, M.Wood)
	end
	pyramid(m, "FlameOuter", CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0.3, 0), 1.7, 3.2, rgb(255, 128, 48), M.Neon)
	pyramid(m, "FlameOuter", CFrame.new(0.5, 0.5, 0.3) * CFrame.Angles(0, 1.1, 0), 1.0, 2.2, rgb(255, 150, 60), M.Neon)
	pyramid(m, "FlameInner", CFrame.new(-0.1, 0.6, -0.1) * CFrame.Angles(0, 0.9, 0), 1.0, 2.4, rgb(255, 226, 120), M.Neon)
	local flame = tiny(part(m, "Flame", CFrame.new(0, 1.6, 0), Vector3.new(0.4, 0.4, 0.4), rgb(255, 226, 120), M.Neon))
	flame.Transparency = 1
	local l = Kit.light(flame, rgb(255, 160, 80), 20, 1.6, false)
	l.Name = "FireLight"
	local e = Instance.new("ParticleEmitter")
	e.Name = "Embers"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = 8
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(15, 15)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Color = ColorSequence.new(rgb(255, 190, 90))
	e.Parent = flame
	return finish(m, { Stone = true })
end
function G.Bench(name)
	local m = newModel(name, 2.6, true)
	for _, x in ipairs({ -1.9, 1.9 }) do
		part(m, "Leg", CFrame.new(x, 0.75, 0), Vector3.new(0.5, 1.5, 1.6), P.woodDark, M.Wood)
		part(m, "BackPost", CFrame.new(x, 2.1, 0.7), Vector3.new(0.4, 1.8, 0.35), P.woodDark, M.Wood)
	end
	part(m, "Seat", CFrame.new(0, 1.65, 0), Vector3.new(4.8, 0.35, 1.7), P.woodLight, M.WoodPlanks)
	part(m, "Back", CFrame.new(0, 2.6, 0.75) * CFrame.Angles(math.rad(-8), 0, 0), Vector3.new(4.8, 0.8, 0.25), P.woodLight, M.WoodPlanks)
	return finish(m, { Seat = true, Leg = true })
end

function G.Well(name)
	local m = newModel(name, 3.4, true)
	bevel(m, "Ring", CFrame.new(0, 1.4, 0), Vector3.new(5.2, 2.8, 5.2), P.stone, M.Cobblestone, P.stoneLight)
	bevel(m, "Ring", CFrame.new(0, 1.4, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(5.2, 2.8, 5.2), P.stone, M.Cobblestone, P.stoneLight)
	tiny(part(m, "Water", CFrame.new(0, 2.95, 0), Vector3.new(3.4, 0.2, 3.4), rgb(70, 140, 170), M.Glass))
	for _, x in ipairs({ -2.4, 2.4 }) do
		part(m, "Post", CFrame.new(x, 4.6, 0), Vector3.new(0.6, 6, 0.6), P.wood, M.Wood)
	end
	cyl(m, "Axle", CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0, math.rad(90)), 4.6, 0.4, P.woodDark, M.Wood)
	part(m, "RoofBase", CFrame.new(0, 7.75, 0), Vector3.new(6.6, 0.3, 6.6), P.wood, M.Wood)
	pyramid(m, "Roof", CFrame.new(0, 7.9, 0), 6.6, 2.6, P.roof, SM)
	cyl(m, "Bucket", CFrame.new(0.6, 3.9, 0), 0.9, 0.9, P.woodLight, M.Wood)
	tiny(part(m, "Rope", CFrame.new(0.6, 4.9, 0), Vector3.new(0.1, 1.2, 0.1), P.hayDark, M.Fabric))
	return finish(m, { Ring = true, Post = true })
end

-- ------------------------------------------------------------------ landmarks
local function octo(m, name, cf, w, h, col, mat, capCol)
	bevel(m, name, cf, Vector3.new(w, h, w), col, mat, capCol)
	bevel(m, name, cf * CFrame.Angles(0, math.rad(45), 0), Vector3.new(w, h, w), col, mat, capCol)
end
function G.Windmill(name)
	local m = newModel(name, 10, true)
	octo(m, "Tower", CFrame.new(0, 7, 0), 16, 14, P.stone, M.Cobblestone, P.stoneLight)
	octo(m, "Tower", CFrame.new(0, 20, 0), 13, 12, P.plaster, SM, P.plaster:Lerp(TINT, 0.3))
	octo(m, "Tower", CFrame.new(0, 30, 0), 10.5, 8, P.plaster, SM, P.plaster:Lerp(TINT, 0.3))
	for _, y in ipairs({ 14.6, 25.8 }) do
		octo(m, "Timber", CFrame.new(0, y, 0), (y < 20) and 13.4 or 10.9, 0.7, P.wood, M.Wood)
	end
	pyramid(m, "Roof", CFrame.new(0, 34.4, 0), 13.5, 10, P.roof, SM)
	pyramid(m, "Roof", CFrame.new(0, 34.4, 0) * CFrame.Angles(0, math.rad(45), 0), 13.5, 10, P.roofDark, SM)
	Kit.ball(m, "Finial", Vector3.new(0, 44.6, 0), 1, rgb(220, 180, 90), M.Metal)
	part(m, "Door", CFrame.new(0, 3.8, -8.1), Vector3.new(4, 7.2, 0.6), P.woodDark, M.WoodPlanks)
	part(m, "Lintel", CFrame.new(0, 7.8, -8.2), Vector3.new(5.4, 0.9, 0.9), P.wood, M.Wood)
	local winLit
	for i, w in ipairs({ { 0, 20, -6.6 }, { 6.6, 21, 0 }, { -6.6, 21, 0 }, { 0, 30.5, -5.35 } }) do
		local pos = Vector3.new(w[1], w[2], w[3])
		local cf = CFrame.lookAt(pos, pos + Vector3.new(w[1], 0, w[3]).Unit)
		local g = part(m, "Window", cf, Vector3.new(1.8, 2.6, 0.3), P.glow, M.Neon)
		g.CastShadow = false
		part(m, "Frame", cf * CFrame.new(0, -1.5, -0.1), Vector3.new(2.6, 0.4, 0.6), P.wood, M.Wood)
		if i == 1 then winLit = g end
	end
	Kit.light(winLit, P.light, 18, 1, false).Name = "WindowLight"
	local hub = CFrame.new(0, 30, -6.6)
	part(m, "Hub", hub * CFrame.Angles(0, math.rad(90), 0), Vector3.new(2.2, 2.2, 2.2), P.woodDark, M.Wood, Enum.PartType.Cylinder)
	for i = 0, 3 do
		local a = hub * CFrame.new(0, 0, -1) * CFrame.Angles(0, 0, math.rad(45 + 90 * i))
		part(m, "Arm", a * CFrame.new(0, 9, 0), Vector3.new(0.7, 18, 0.5), P.wood, M.WoodPlanks)
		part(m, "Sail", a * CFrame.new(2.1, 10.5, -0.1), Vector3.new(3.4, 13, 0.18), P.plaster, M.Fabric)
		part(m, "Slat", a * CFrame.new(2.1, 10.5, -0.25), Vector3.new(3.6, 0.3, 0.2), P.woodLight, M.Wood)
	end
	return finish(m, { Tower = true, Door = true })
end
function G.RuinedTower(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 10, true)
	local hs = { 22, 15, 26, 11 }
	for i = 0, 3 do
		local h = hs[i + 1]
		local cf = CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(0, h / 2, -6.5)
		bevel(m, "Wall", cf, Vector3.new(14, h, 2.4), P.stone:Lerp(P.stoneDark, rng:NextNumber(0, 0.4)), M.Cobblestone, P.stoneLight)
		for _ = 1, 2 do
			bevel(m, "Wall", cf * CFrame.new(rng:NextNumber(-5, 5), h / 2 + 1, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-6, 6))), Vector3.new(rng:NextNumber(2.5, 4), 2, 2.5), P.stone, M.Cobblestone, P.stoneLight)
		end
		local ix = rng:NextNumber(-5.5, -3) * (i % 2 == 0 and 1 or -1)
		for k = 0, 2 do
			blob(m, "Ivy", cf * CFrame.new(ix + rng:NextNumber(-0.8, 0.8), -h / 2 + 2 + k * 2.6, -1.25), Vector3.new(3.2 - k * 0.5, 3, 1.4), P.leaf[k + 1], SM)
		end
	end
	part(m, "Door", CFrame.new(0, 3.5, -7.8), Vector3.new(4, 7, 0.5), rgb(40, 36, 44), SM)
	for _ = 1, 4 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(9.5, 12)
		bevel(m, "Rubble", CFrame.new(math.cos(a) * r, 0.7, math.sin(a) * r) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 6), 0), Vector3.new(2.6, 1.6, 2), P.stone, M.Cobblestone, P.stoneLight)
	end
	return finish(m, { Wall = true, Rubble = true })
end
-- timber-framed cottage (14 x 10 footprint), warm lit windows
function G.Cottage(name, seed, roofCol)
	local rng = Random.new(seed)
	roofCol = roofCol or P.roof
	local m = newModel(name, 9, true)
	bevel(m, "Foundation", CFrame.new(0, 0.6, 0), Vector3.new(15, 1.2, 11), P.stone, M.Cobblestone, P.stoneLight)
	part(m, "Walls", CFrame.new(0, 5.2, 0), Vector3.new(14, 8, 10), P.plaster, SM)
	local wallTop, rise = 9.2, 5 * math.tan(math.rad(35))
	wedge(m, "Gable", CFrame.new(0, wallTop + rise / 2, -2.5), Vector3.new(14, rise, 5), P.plaster, SM)
	wedge(m, "Gable", CFrame.new(0, wallTop + rise / 2, 2.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(14, rise, 5), P.plaster, SM)
	local len = 5 / math.cos(math.rad(35)) + 1.4
	for _, sd in ipairs({ -1, 1 }) do
		local cf = CFrame.new(0, wallTop + rise / 2, sd * 2.5) * CFrame.Angles(math.rad(35 * sd), 0, 0) * CFrame.new(0, 0.4, sd * 0.7)
		part(m, "Roof", cf, Vector3.new(16, 0.8, len), roofCol, SM)
		part(m, "RoofTrim", cf * CFrame.new(0, -0.25, sd * (len / 2 - 0.2)), Vector3.new(16.2, 0.5, 0.5), roofCol:Lerp(rgb(60, 30, 25), 0.35), SM)
	end
	cyl(m, "Ridge", CFrame.new(0, wallTop + rise + 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), 16.4, 0.9, P.woodDark, M.Wood)
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		part(m, "Timber", CFrame.new(c[1] * 7, 5.2, c[2] * 5), Vector3.new(0.8, 8, 0.8), P.wood, M.Wood)
	end
	for _, z in ipairs({ -5.1, 5.1 }) do
		part(m, "Timber", CFrame.new(0, 5.6, z), Vector3.new(14, 0.55, 0.3), P.wood, M.Wood)
		part(m, "Timber", CFrame.new(0, 9.0, z), Vector3.new(14.2, 0.6, 0.35), P.wood, M.Wood)
		for _, x in ipairs({ -3.6, 3.6 }) do
			part(m, "Timber", CFrame.new(x, 7.3, z) * CFrame.Angles(0, 0, math.rad(x > 0 and 40 or -40)), Vector3.new(0.4, 4.2, 0.3), P.wood, M.Wood)
		end
	end
	part(m, "Door", CFrame.new(0, 4.4, -5.15), Vector3.new(3.2, 6.2, 0.35), P.woodDark, M.WoodPlanks)
	part(m, "DoorFrame", CFrame.new(0, 7.65, -5.25), Vector3.new(4, 0.5, 0.5), P.wood, M.Wood)
	tiny(Kit.ball(m, "Knob", Vector3.new(1.0, 4.2, -5.4), 0.35, rgb(220, 180, 90), M.Metal))
	local lit
	for i, w in ipairs({ { -4.2, -5.12, 0 }, { 4.2, -5.12, 0 }, { -3.5, 5.12, math.pi }, { 0, 0, 0 } }) do
		local cf = CFrame.new(w[1], 4.6, w[2]) * CFrame.Angles(0, w[3], 0)
		if i == 4 then cf = CFrame.new(7.12, 4.6, 0) * CFrame.Angles(0, -math.pi / 2, 0) end
		local g = part(m, "Window", cf, Vector3.new(2.2, 2.2, 0.3), P.glow, M.Neon)
		g.CastShadow = false
		part(m, "Sill", cf * CFrame.new(0, -1.35, -0.2), Vector3.new(2.9, 0.4, 0.7), P.wood, M.Wood)
		tiny(part(m, "Mullion", cf * CFrame.new(0, 0, -0.12), Vector3.new(0.2, 2.2, 0.2), P.woodDark, M.Wood))
		if i == 1 then lit = g end
	end
	Kit.light(lit, P.light, 16, 0.9, false).Name = "WindowLight"
	part(m, "FlowerBox", CFrame.new(4.2, 2.8, -5.7), Vector3.new(2.8, 0.7, 0.8), P.woodLight, M.WoodPlanks)
	for k = -1, 1 do
		tiny(Kit.ball(m, "Flower", Vector3.new(4.2 + k * 0.8, 3.35, -5.7), 0.6, P.flowers[(seed + k) % 2 + 1], SM))
	end
	bevel(m, "Chimney", CFrame.new(rng:NextNumber(3, 5), wallTop + rise + 1.2, 2.2), Vector3.new(1.8, 6.5, 1.8), P.stone, M.Cobblestone, P.stoneLight)
	return finish(m, { Foundation = true, Walls = true, Gable = true, Roof = true, Chimney = true })
end

-- ------------------------------------------------------------------ build all
G.Defs = {
	{ "Oak1", function(n) return G.Oak(n, 11) end, "Tree" },
	{ "Oak2", function(n) return G.Oak(n, 23) end, "Tree" },
	{ "Oak3", function(n) return G.Oak(n, 37) end, "Tree" },
	{ "Pine1", function(n) return G.Pine(n, 5) end, "Tree" },
	{ "Pine2", function(n) return G.Pine(n, 9) end, "Tree" },
	{ "Birch1", function(n) return G.Birch(n, 3) end, "Tree" },
	{ "Birch2", function(n) return G.Birch(n, 8) end, "Tree" },
	{ "Blossom1", function(n) return G.Blossom(n, 41) end, "Tree" },
	{ "Bush1", function(n) return G.Bush(n, 2) end, "Bush" },
	{ "Bush2", function(n) return G.Bush(n, 7) end, "Bush" },
	{ "FlowerBushPink", function(n) return G.Bush(n, 13, 1) end, "Bush" },
	{ "FlowerBushYellow", function(n) return G.Bush(n, 17, 2) end, "Bush" },
	{ "RockSmall", function(n) return G.Rock(n, 0.7, 4) end, "Rock" },
	{ "RockMedium", function(n) return G.Rock(n, 1.2, 6) end, "Rock" },
	{ "RockLarge", function(n) return G.Rock(n, 2.2, 12) end, "Rock" },
	{ "Cliff", function(n) return G.Cliff(n, 3) end, "Edge" },
	{ "Mountain", function(n) return G.Mountain(n, 5) end, "Edge" },
	{ "Fence", function(n) return G.Fence(n) end, "Fence" },
	{ "FencePost", function(n) return G.FencePost(n) end, "Fence" },
	{ "LowWall", function(n) return G.LowWall(n, 3) end, "Fence" },
	{ "Planter", function(n) return G.Planter(n, 4) end, "Fence" },
	{ "LanternPost", function(n) return G.LanternPost(n) end, "Light" },
	{ "Campfire", function(n) return G.Campfire(n) end, "Light" },
	{ "GatePillar", function(n) return G.GatePillar(n) end, "Light" },
	{ "Tuft", function(n) return G.Tuft(n, 1) end, "Ground" },
	{ "Tuft2", function(n) return G.Tuft(n, 2) end, "Ground" },
	{ "Pebbles", function(n) return G.Pebbles(n, 3) end, "Ground" },
	{ "FlowersPink", function(n) return G.Flowers(n, 5, 1) end, "Ground" },
	{ "FlowersYellow", function(n) return G.Flowers(n, 6, 2) end, "Ground" },
	{ "FlowersLilac", function(n) return G.Flowers(n, 7, 4) end, "Ground" },
	{ "Mushrooms", function(n) return G.Mushrooms(n, 9) end, "Ground" },
	{ "Reeds", function(n) return G.Reeds(n, 4) end, "Ground" },
	{ "SteppingStone", function(n) return G.SteppingStone(n) end, "Ground" },
	{ "Crate", function(n) return G.Crate(n) end, "Prop" },
	{ "Barrel", function(n) return G.Barrel(n) end, "Prop" },
	{ "HayBale", function(n) return G.HayBale(n) end, "Prop" },
	{ "Signpost", function(n) return G.Signpost(n) end, "Prop" },
	{ "Cart", function(n) return G.Cart(n) end, "Prop" },
	{ "Bench", function(n) return G.Bench(n) end, "Prop" },
	{ "Well", function(n) return G.Well(n) end, "Prop" },
	{ "Cottage", function(n) return G.Cottage(n, 3) end, "Landmark" },
	{ "CottageThatch", function(n) return G.Cottage(n, 6, rgb(196, 152, 78)) end, "Landmark" },
	{ "Windmill", function(n) return G.Windmill(n) end, "Landmark" },
	{ "RuinedTower", function(n) return G.RuinedTower(n, 21) end, "Landmark" },
}

function G.Build()
	local root = SS:FindFirstChild("ArtKit") or Instance.new("Folder")
	root.Name = "ArtKit"
	root.Parent = SS
	local old = root:FindFirstChild("Grasslands")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Grasslands"
	for _, d in ipairs(G.Defs) do
		local m = d[2](d[1])
		m:SetAttribute("Group", d[3])
		m.Parent = f
	end
	f.Parent = root
	return f
end

function G.Preview(origin)
	origin = origin or Vector3.new(0, 300, 4000)
	local old = workspace:FindFirstChild("ArtKitPreview")
	if old then old:Destroy() end
	local pv = Instance.new("Model")
	pv.Name = "ArtKitPreview"
	local f = SS.ArtKit.Grasslands
	part(pv, "Ground", CFrame.new(origin - Vector3.new(0, 1, 0)), Vector3.new(420, 2, 300), P.leaf[2], M.Grass)
	local x, z = -180, -120
	local rowH = 0
	for _, d in ipairs(G.Defs) do
		if d[1] ~= "Mountain" then
			local m = f[d[1]]
			local r = m:GetAttribute("Radius")
			local w = math.max(r * 2 + 6, 10)
			if x + w > 200 then x = -180 z += rowH + 6 rowH = 0 end
			local c = m:Clone()
			c:PivotTo(CFrame.new(origin + Vector3.new(x + w / 2, 0, z + w / 2)))
			c.Parent = pv
			x += w
			rowH = math.max(rowH, w)
		end
	end
	local mt = f.Mountain:Clone()
	mt:PivotTo(CFrame.new(origin + Vector3.new(0, -2, 320)))
	mt.Parent = pv
	pv.Parent = workspace
	return pv
end

return G
