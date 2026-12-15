-- ArtKit.Swamp (edit-time builder): builds the Swamp asset kit into ServerStorage.ArtKit.Swamp.
-- Every model: PrimaryPart "Base" (invisible) at the ground centre, attributes Kit = "Swamp",
-- Radius (footprint, studs) and Solid (true = has collidable parts; keep it out of lanes and the build area).
-- Shelters carry Shade = true and keep their roof queryable, so ShelterService's upward ray finds them
-- (poison fog doesn't hurt you under them).
-- Style: docs/art-direction.md (Swamp: toxic murk, green haze; mud, moss, weathered wood, lime glows) and
-- docs/design-review/swamp-arena/PLAN.md. Crowns are flat hexagonal pads, every top face wears a soft moss cap,
-- grey-green moss hangs from branches and eaves.
--   require(fresh clone).Build()            -> folder (rebuilds every model)
--   require(fresh clone).BuildOnly(names)   -> rebuilds some
--   require(fresh clone).Preview(origin)    -> preview model laid out in rows (delete after review)
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic
local STONE = SM

local P = {
	mud = rgb(74, 66, 50), mudDark = rgb(56, 50, 38), mudLight = rgb(98, 88, 66),
	water = rgb(47, 90, 72), toxicWater = rgb(96, 150, 64),
	moss = rgb(92, 122, 58), mossLight = rgb(124, 152, 72), mossDark = rgb(62, 88, 44),
	leaf = { rgb(42, 70, 40), rgb(54, 86, 46), rgb(68, 100, 50), rgb(84, 116, 56) },
	mangrove = { rgb(36, 62, 44), rgb(48, 78, 50), rgb(62, 92, 56) },
	willow = { rgb(104, 134, 60), rgb(126, 152, 72), rgb(148, 170, 88) },
	strand = rgb(146, 156, 114), strandDark = rgb(112, 124, 88),
	reed = { rgb(96, 124, 58), rgb(120, 140, 66), rgb(150, 148, 82) }, cattail = rgb(110, 70, 42),
	lily = { rgb(62, 112, 52), rgb(78, 128, 58), rgb(96, 142, 66) }, lotus = rgb(255, 150, 196), lotusCore = rgb(255, 222, 96),
	bark = rgb(78, 62, 48), barkLight = rgb(104, 86, 66), barkGrey = rgb(98, 92, 82),
	wood = rgb(96, 74, 54), woodDark = rgb(62, 46, 34), woodLight = rgb(128, 100, 72), plank = rgb(112, 88, 62),
	logEnd = rgb(176, 146, 104),
	-- cool blue-grey slate, so moss caps and lime lights stand out against it (a green-grey stone turned lime
	-- under the lime lights and the green ambient, and merged with the moss)
	stone = rgb(98, 104, 110), stoneDark = rgb(68, 72, 80), stoneLight = rgb(134, 138, 142),
	thatch = rgb(152, 128, 76), thatchDark = rgb(116, 96, 56),
	tin = rgb(112, 118, 110), rust = rgb(146, 84, 54),
	witch = rgb(76, 60, 74), witchRoof = rgb(66, 58, 82),
	stem = rgb(222, 214, 186), stemDark = rgb(186, 176, 146),
	capViolet = rgb(118, 62, 168), capLime = rgb(112, 176, 52), capTeal = rgb(34, 132, 128), capRed = rgb(176, 58, 52),
	lime = rgb(124, 255, 84), limeHot = rgb(196, 255, 150), violet = rgb(196, 120, 255), teal = rgb(90, 255, 220),
	fire = rgb(255, 138, 60), fireHot = rgb(255, 214, 120), light = rgb(255, 184, 112), window = rgb(255, 196, 116),
	iron = rgb(46, 48, 44), brass = rgb(176, 140, 70), rope = rgb(170, 146, 102),
	red = rgb(150, 52, 44), purple = rgb(96, 58, 124), cream = rgb(226, 214, 180),
}
local LANTERN_LIGHT = rgb(168, 255, 120)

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
		Vector3.new(size.X - inset * 2, t, size.Z - inset * 2), capCol or col:Lerp(P.stoneLight, 0.3), mat)
	return b, cap
end
-- cylinder standing along cf's up axis
local function cyl(m, name, cf, h, d, col, mat)
	return part(m, name, cf * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h, d, d), col, mat, Enum.PartType.Cylinder)
end
-- cylinder lying along cf's X axis (logs, rails)
local function logX(m, name, cf, len, d, col, mat)
	return part(m, name, cf, Vector3.new(len, d, d), col, mat or M.Wood, Enum.PartType.Cylinder)
end
-- cylinder from a to b (model space)
local function limb(m, name, a, b, d, col, mat)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(m, name, cf * CFrame.Angles(0, math.rad(90), 0), Vector3.new((a - b).Magnitude, d, d), col, mat or M.Wood, Enum.PartType.Cylinder)
end
-- WedgePart: tall at local +Z, sloping down to -Z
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
-- square pyramid (4 corner wedges named `name`), base centre at cf
local function pyr(m, name, cf, w, h, col, mat)
	for i = 0, 3 do
		local cw = Instance.new("CornerWedgePart")
		cw.Name = name
		cw.Anchored = true
		cw.Size = Vector3.new(w / 2, h, w / 2)
		cw.CFrame = cf * CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(w / 4, h / 2, -w / 4) * CFrame.Angles(0, math.pi, 0)
		cw.Color = col
		cw.Material = mat or SM
		cw.Parent = m
	end
end
-- rectangular pyramid (w along X, d along Z), base centre at cf
local function rpyr(m, name, cf, w, d, h, col, mat)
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
-- hexagonal prism, w across the flats (three bands at 0/60/120 degrees): the kit's leaf pad
local function hex(m, name, cf, w, h, col, mat)
	local s = w / math.sqrt(3)
	for i = 0, 2 do
		part(m, name, cf * CFrame.Angles(0, math.rad(60 * i), 0), Vector3.new(w, h, s + 0.02), col, mat or SM)
	end
end
-- leaf pad: a hexagonal slab with a smaller, lighter hexagon on top (the kit's layered canopy)
local function pad(m, name, cf, w, h, col)
	hex(m, name, cf, w, h, col)
	hex(m, name, cf * CFrame.new(0, h * 0.62, 0) * CFrame.Angles(0, math.rad(30), 0), w * 0.7, h * 0.5, col:Lerp(rgb(170, 200, 110), 0.22))
end
-- slab whose centre line runs from a to b (model space), w across, t thick, its bottom face on the line
local function slab(m, name, a, b, w, t, col, mat)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(m, name, cf * CFrame.new(0, t / 2, 0), Vector3.new(w, t, (a - b).Magnitude), col, mat), cf
end
-- one-part spike standing along cf's up axis (a CornerWedgePart: apex over one corner), base centre at cf
local function spike(m, name, cf, k, h, col, mat)
	local c = Instance.new("CornerWedgePart")
	c.Name = name
	c.Anchored = true
	c.Size = Vector3.new(k, h, k)
	c.CFrame = cf * CFrame.new(0, h / 2, 0)
	c.Color = col
	c.Material = mat or SM
	c.Parent = m
	return c
end
-- grey-green moss strands hanging under cf (spread across a square of half-size `spread`)
local function strands(m, cf, n, len, spread, seed, col)
	local rng = Random.new(seed or 1)
	for _ = 1, n do
		local x, z = rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread)
		local l = len * rng:NextNumber(0.55, 1.1)
		local k = rng:NextNumber(0.5, 0.85)
		local c = Instance.new("CornerWedgePart")
		c.Name = "Strand"
		c.Anchored = true
		c.Size = Vector3.new(k, l, k)
		c.CFrame = cf * CFrame.new(x, -l / 2, z) * CFrame.Angles(math.pi, rng:NextNumber(0, 3), 0)
		c.Color = col or (rng:NextNumber() < 0.6 and P.strand or P.strandDark)
		c.Material = SM
		c.Parent = m
		tiny(c)
	end
end
-- soft moss pillow on a top face (cf = centre of the face)
local function mossCap(m, cf, w, d, t, col)
	t = t or 0.6
	blob(m, "Moss", cf * CFrame.new(0, t * 0.35, 0), Vector3.new(w, t, d), col or P.moss, SM)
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
	m:SetAttribute("Kit", "Swamp")
	m:SetAttribute("Radius", radius)
	m:SetAttribute("Solid", solid == true)
	return m
end
-- collide = set of part names that keep collision; query = names that stay queryable (shelter roofs)
local function finish(m, collide, query)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
			if not (collide and collide[d.Name]) then
				nc(d)
				if query and query[d.Name] then d.CanQuery = true end
			end
			local s = d.Size
			if s.X * s.Y * s.Z < 1.2 then d.CastShadow = false end
		end
	end
	return m
end
-- a neon flame (warm by default) with a light; returns the light holder
local function flame(m, cf, scale, col, hot, lightCol, range, brightness)
	scale = scale or 1
	col = col or rgb(255, 104, 34)
	hot = hot or P.fireHot
	pyr(m, "Flame", cf * CFrame.Angles(0, 0.3, 0), 1.2 * scale, 2 * scale, col, M.Neon)
	pyr(m, "Flame", cf * CFrame.new(0.3 * scale, 0, 0.2 * scale) * CFrame.Angles(0, 1.1, 0), 0.7 * scale, 1.4 * scale, col:Lerp(hot, 0.3), M.Neon)
	pyr(m, "Flame", cf * CFrame.new(-0.05 * scale, 0.1 * scale, 0) * CFrame.Angles(0, 0.9, 0), 0.55 * scale, 1.1 * scale, hot, M.Neon)
	local core = tiny(part(m, "FlameCore", cf * CFrame.new(0, 0.9 * scale, 0), Vector3.new(0.4, 0.4, 0.4), hot, M.Neon))
	core.Transparency = 1
	Kit.light(core, lightCol or P.light, range or 14, brightness or 1, false).Name = "FlameLight"
	return core
end
local function emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = o.Name or "Fx"
	e.Texture = o.Texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = o.Rate or 4
	e.Lifetime = o.Lifetime or NumberRange.new(1, 2)
	e.Speed = o.Speed or NumberRange.new(1, 2)
	e.SpreadAngle = o.Spread or Vector2.new(15, 15)
	e.LightEmission = o.LightEmission or 1
	e.Size = o.Size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = o.Transparency or NumberSequence.new(0)
	e.Color = ColorSequence.new(o.Color or P.lime)
	if o.Acceleration then e.Acceleration = o.Acceleration end
	if o.Box then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	e.Parent = parent
	return e
end
local function smoke(m, pos, rate, col)
	local p = tiny(part(m, "SmokeSource", CFrame.new(pos), Vector3.new(0.6, 0.4, 0.6), P.stone, SM))
	p.Transparency = 1
	emitter(p, {
		Name = "Smoke", Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = rate or 2,
		Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(1.8, 3), Spread = Vector2.new(8, 8),
		Acceleration = Vector3.new(0.8, 0.3, 0.4), LightEmission = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Color = col or rgb(190, 198, 176),
	})
end
-- gable roof (no snow): plank or tin slopes, gables in the wall colour, a moss patch, strands at the eaves
local function roof(m, w, d, wallH, gh, ridgeZ, wallCol, roofCol, oh, seed, roofMat)
	oh = oh or 1.1
	local rng = Random.new(seed or 1)
	local span = ridgeZ and w or d
	local len = ridgeZ and d or w
	local yr = wallH + gh
	for _, sd in ipairs({ -1, 1 }) do
		local ridge = Vector3.new(0, yr, 0)
		local wallTop = ridgeZ and Vector3.new(sd * span / 2, wallH, 0) or Vector3.new(0, wallH, sd * span / 2)
		local dir = (wallTop - ridge).Unit
		local eave = wallTop + dir * oh
		local _, cf = slab(m, "Roof", ridge, eave, len + oh * 2, 0.5, roofCol, roofMat or M.WoodPlanks)
		if sd == 1 then
			blob(m, "Moss", cf * CFrame.new(rng:NextNumber(-len * 0.2, len * 0.2), 0.55, rng:NextNumber(-0.5, 0.5)), Vector3.new(len * 0.45, 0.5, (ridge - eave).Magnitude * 0.6), P.moss, SM)
		end
		strands(m, CFrame.new(eave) * (ridgeZ and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()) * CFrame.new(0, -0.1, 0), 3, 2.2, len * 0.4, (seed or 1) + sd)
	end
	part(m, "Ridge", CFrame.new(0, yr + 0.2, 0) * (ridgeZ and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()), Vector3.new(len + oh * 2 + 0.2, 0.6, 0.6), roofCol:Lerp(P.woodDark, 0.4), M.Wood, Enum.PartType.Cylinder)
	for _, e in ipairs({ -1, 1 }) do
		for _, half in ipairs({ -1, 1 }) do
			local cf
			if ridgeZ then
				cf = CFrame.new(half * span / 4, wallH + gh / 2, e * len / 2) * CFrame.Angles(0, math.rad(half < 0 and 90 or -90), 0)
			else
				cf = CFrame.new(e * len / 2, wallH + gh / 2, half * span / 4) * CFrame.Angles(0, half < 0 and 0 or math.pi, 0)
			end
			wedge(m, "Gable", cf, Vector3.new(0.6, gh, span / 2), wallCol, M.WoodPlanks)
		end
	end
	return yr
end
-- glowing window on a wall face (cf at the window centre, facing out along -Z)
local function window(m, cf, w, h, lit, col)
	part(m, "Frame", cf * CFrame.new(0, 0, -0.05), Vector3.new(w + 0.5, h + 0.5, 0.3), P.woodDark, M.Wood)
	local g = part(m, "Glass", cf * CFrame.new(0, 0, -0.18), Vector3.new(w, h, 0.12), col or P.window, M.Neon)
	tiny(part(m, "Bar", cf * CFrame.new(0, 0, -0.28), Vector3.new(0.16, h, 0.08), P.woodDark, SM))
	part(m, "Sill", cf * CFrame.new(0, -h / 2 - 0.3, -0.35), Vector3.new(w + 0.8, 0.25, 0.7), P.woodLight, M.Wood)
	if lit then Kit.light(g, col or P.window, 10, 0.8, false).Name = "WindowLight" end
	return g
end
-- small hanging lantern (cf = the hook point); warm or lime
local function lantern(m, cf, col, lightCol, range, brightness)
	tiny(part(m, "Chain", cf * CFrame.new(0, -0.4, 0), Vector3.new(0.12, 0.8, 0.12), P.iron, M.Metal))
	part(m, "LanternTop", cf * CFrame.new(0, -0.95, 0), Vector3.new(1.3, 0.35, 1.3), P.iron, M.Metal)
	local glass = part(m, "Glass", cf * CFrame.new(0, -1.75, 0), Vector3.new(0.95, 1.25, 0.95), col or P.lime, M.Neon)
	tiny(part(m, "Cage", cf * CFrame.new(0, -1.75, 0), Vector3.new(1.1, 0.16, 1.1), P.iron, M.Metal))
	part(m, "LanternFoot", cf * CFrame.new(0, -2.5, 0), Vector3.new(1.1, 0.3, 1.1), P.iron, M.Metal)
	Kit.light(glass, lightCol or LANTERN_LIGHT, range or 14, brightness or 1, false).Name = "LanternLight"
	return glass
end

-- ------------------------------------------------------------------ trees and plants
-- bald cypress: a buttressed foot that tapers into a tall trunk, flat hexagonal leaf pads stepping up on
-- branches, moss strands under every pad and knees poking out of the mud around it
local CYPRESS_PADS = {
	{ { 0, 20.5, 0, 16, 3.2 }, { 3.6, 24.4, -2, 12, 3 }, { -2.4, 27.8, 2.2, 9, 2.6 } },
	{ { 0.5, 19.5, 0.5, 15, 3.2 }, { -3.8, 22.9, -1.4, 11.5, 2.8 }, { 2.4, 26.4, 2.5, 10, 2.8 }, { -0.4, 29.8, -0.4, 7, 2.4 } },
}
function G.Cypress(name, h, seed, padSet, knees, lite)
	local rng = Random.new(seed)
	local s = h / 30
	local m = newModel(name, 3.5 * s + 1, true)
	cyl(m, "Trunk", CFrame.new(0, 2 * s, 0), 4.4 * s, 4.4 * s, P.bark, M.Wood)
	cyl(m, "Trunk", CFrame.new(0, 6 * s, 0), 4.4 * s, 3.3 * s, P.bark, M.Wood)
	cyl(m, "Trunk", CFrame.new(0, 10.2 * s, 0), 5 * s, 2.6 * s, P.bark:Lerp(P.barkLight, 0.5), M.Wood)
	cyl(m, "Trunk", CFrame.new(0, 16.6 * s, 0), 9 * s, 2.05 * s, P.barkLight, M.Wood)
	local roots = lite and 3 or 5
	for i = 0, roots - 1 do
		local a = math.rad(360 / roots * i + rng:NextNumber(-15, 15))
		local L = rng:NextNumber(2.4, 3.4) * s
		local H = rng:NextNumber(3.6, 5.2) * s
		wedge(m, "Root", CFrame.Angles(0, a, 0) * CFrame.new(0, H / 2 - 0.5 * s, -(1.7 * s + L / 2)), Vector3.new(1.1 * s, H, L), P.bark, M.Wood)
	end
	if knees ~= false then
		for _ = 1, 3 do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(4.5, 6.5) * s
			spike(m, "Knee", CFrame.new(math.cos(a) * r, -0.3, math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), rng:NextNumber(0.7, 1.1) * s, rng:NextNumber(1.2, 2.2) * s, P.barkLight, M.Wood)
		end
	end
	for i, p in ipairs(CYPRESS_PADS[padSet or 1]) do
		local cf = CFrame.new(p[1] * s, p[2] * s, p[3] * s) * CFrame.Angles(0, rng:NextNumber(0, 1), 0)
		if lite then -- seen from ~450 studs: one slab per pad
			hex(m, "Leaves", cf, p[4] * s, p[5] * s * 1.3, P.leaf[math.min(i, #P.leaf)])
		else
			pad(m, "Leaves", cf, p[4] * s, p[5] * s, P.leaf[math.min(i, #P.leaf)])
		end
		if p[1] ~= 0 or p[3] ~= 0 then
			local from = Vector3.new(0, (p[2] - 3.2) * s, 0)
			limb(m, "Branch", from, Vector3.new(p[1] * s * 0.8, (p[2] - 0.6) * s, p[3] * s * 0.8), 0.9 * s, P.bark)
		end
		local ns = lite and (i == 1 and 3 or 0) or (i == 1 and 5 or 2)
		if ns > 0 then strands(m, cf * CFrame.new(0, -p[5] * s / 2, 0), ns, 5.6 * s, p[4] * s * 0.36, seed * 10 + i) end
	end
	return finish(m, { Trunk = true, Root = true })
end
-- mangrove: the trunk stands on arching prop roots, a dark rounded crown of pads
function G.Mangrove(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 7.5, true)
	cyl(m, "Trunk", CFrame.new(0, 10, 0), 8, 2.1, P.bark, M.Wood)
	for i = 0, 6 do
		local a = math.rad(360 / 7 * i + rng:NextNumber(-12, 12))
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local r = rng:NextNumber(5, 6.8)
		local start = Vector3.new(0, 7, 0) + dir * 0.6
		local knee = dir * r * 0.55 + Vector3.new(0, 6.4, 0)
		local foot = dir * r + Vector3.new(0, -0.8, 0)
		limb(m, "Root", start, knee, 1.05, P.bark)
		limb(m, "Root", knee, foot, 0.95, P.barkLight)
	end
	local y1 = CFrame.Angles(0, rng:NextNumber(0, 1), 0)
	pad(m, "Leaves", CFrame.new(0, 14, 0) * y1, 16, 3.2, P.mangrove[1])
	pad(m, "Leaves", CFrame.new(1, 17.4, -0.8) * y1 * CFrame.Angles(0, 0.5, 0), 11, 2.8, P.mangrove[2])
	pad(m, "Leaves", CFrame.new(-4.6, 14.6, 3.4) * CFrame.Angles(0, 0.3, 0), 8, 2.6, P.mangrove[3])
	strands(m, CFrame.new(0, 12.2, 0), 7, 4.6, 5.4, seed * 7)
	return finish(m, { Trunk = true, Root = true })
end
-- weeping willow: a leaning trunk, two crown pads and curtains of pale fronds
function G.Willow(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 8.5, true)
	cyl(m, "Trunk", CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.rad(4)), 9.2, 2.6, P.bark, M.Wood)
	cyl(m, "Trunk", CFrame.new(-0.7, 11.6, 0) * CFrame.Angles(math.rad(-5), 0, math.rad(8)), 6, 1.8, P.barkLight, M.Wood)
	for i = 0, 3 do
		local a = math.rad(90 * i + 40)
		wedge(m, "Root", CFrame.Angles(0, a, 0) * CFrame.new(0, 1.2, -2.2), Vector3.new(0.9, 3, 2.2), P.bark, M.Wood)
	end
	local yaw = CFrame.Angles(0, rng:NextNumber(0, 1), 0)
	pad(m, "Leaves", CFrame.new(-0.8, 15, 0) * yaw, 18, 3, P.willow[1])
	pad(m, "Leaves", CFrame.new(-0.5, 17.6, 0.4) * yaw * CFrame.Angles(0, 0.5, 0), 11, 2.6, P.willow[2])
	-- curtains of fronds: an outer ring to near the ground, an inner shorter ring
	for ring, spec in ipairs({ { 15, 7.6, 8.4, 11.5 }, { 8, 4.6, 6, 8 } }) do
		for i = 1, spec[1] do
			local a = i * math.pi * 2 / spec[1] + rng:NextNumber(-0.08, 0.08)
			local r = spec[2] + rng:NextNumber(-0.4, 0.4)
			local l = rng:NextNumber(spec[3], spec[4])
			local top = 14.2 - (ring - 1) * 0.4
			local cf = CFrame.new(-0.8 + math.cos(a) * r, top - l / 2, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(-5), 0, 0)
			part(m, "Frond", cf, Vector3.new(rng:NextNumber(1.9, 2.7), l, 0.3), P.willow[(i + ring) % 3 + 1], SM)
		end
	end
	return finish(m, { Trunk = true })
end
-- dead snag: a grey broken trunk with crooked bare limbs and moss strands
function G.Snag(name, h, seed)
	local rng = Random.new(seed)
	local s = h / 16
	local m = newModel(name, 2, true)
	cyl(m, "Trunk", CFrame.new(0, 4 * s, 0) * CFrame.Angles(math.rad(3), 0, math.rad(-4)), 8 * s, 1.7 * s, P.barkGrey, M.Wood)
	cyl(m, "Trunk", CFrame.new(0.5 * s, 11 * s, 0.2 * s) * CFrame.Angles(math.rad(-4), 0, math.rad(-9)), 6.6 * s, 1.15 * s, P.barkGrey:Lerp(P.bark, 0.3), M.Wood)
	for i = 1, 3 do
		local y = (5 + i * 2.6) * s
		local a = math.rad(i * 127 + rng:NextNumber(-20, 20))
		local dir = Vector3.new(math.cos(a), 0.55, math.sin(a))
		local from = Vector3.new(0.2 * s * i, y, 0)
		local to = from + dir * (rng:NextNumber(3, 4.5) * s)
		limb(m, "Limb", from, to, 0.55 * s, P.barkGrey)
		strands(m, CFrame.new(to), 2, 2.6 * s, 0.6, seed + i)
	end
	for i = 0, 2 do
		wedge(m, "Root", CFrame.Angles(0, math.rad(120 * i + 20), 0) * CFrame.new(0, 0.8 * s, -1.4 * s), Vector3.new(0.6 * s, 2 * s, 1.6 * s), P.barkGrey, M.Wood)
	end
	return finish(m, { Trunk = true })
end
-- reeds with cattails (water's edge)
function G.Reeds(name, seed, cattails)
	local rng = Random.new(seed)
	local m = newModel(name, 1.6, false)
	for i = 1, 5 do
		local x, z = rng:NextNumber(-1.3, 1.3), rng:NextNumber(-1.3, 1.3)
		spike(m, "Reed", CFrame.new(x, -0.3, z) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))), rng:NextNumber(0.4, 0.6), rng:NextNumber(3, 5.6), P.reed[i % 3 + 1])
	end
	for i = 1, cattails or 3 do
		local x, z = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)
		local h = rng:NextNumber(4, 5.8)
		tiny(part(m, "Stem", CFrame.new(x, h / 2 - 0.3, z), Vector3.new(0.14, h, 0.14), P.reed[2], SM))
		cyl(m, "Cattail", CFrame.new(x, h - 0.6, z), 1.1, 0.42, P.cattail, SM)
	end
	return finish(m)
end
-- lily pads with one pink lotus (sit on the water surface)
function G.LilyPads(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, false)
	for i = 1, 5 do
		local a = rng:NextNumber(0, 6.28)
		local r = i == 1 and 0 or rng:NextNumber(1.4, 3)
		cyl(m, "Pad", CFrame.new(math.cos(a) * r, 0.06, math.sin(a) * r), 0.12, rng:NextNumber(1.6, 2.8), P.lily[i % 3 + 1], SM)
	end
	local lx, lz = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)
	for i = 0, 3 do
		local c = CFrame.new(lx, 0.12, lz) * CFrame.Angles(0, math.rad(90 * i + 45), 0)
		wedge(m, "Petal", c * CFrame.new(0, 0.35, -0.3) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.5, 0.7, 0.6), P.lotus, SM)
	end
	tiny(cyl(m, "Core", CFrame.new(lx, 0.3, lz), 0.25, 0.5, P.lotusCore, SM))
	return finish(m)
end
-- fern: fronds fanning out and up
function G.Fern(name, seed, s)
	local rng = Random.new(seed)
	s = s or 1
	local m = newModel(name, 1.8 * s, false)
	for i = 1, 7 do
		local a = math.rad(i * 360 / 7 + rng:NextNumber(-10, 10))
		part(m, "Frond", CFrame.Angles(0, a, 0) * CFrame.new(0, 0.9 * s, -1.4 * s) * CFrame.Angles(math.rad(rng:NextNumber(24, 40)), 0, 0), Vector3.new(0.85, 0.12, 3.1) * s, P.leaf[i % 3 + 2], SM)
	end
	return finish(m)
end
-- swamp grass tuft
function G.Tuft(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1, false)
	for i = 1, 5 do
		spike(m, "Blade", CFrame.new(rng:NextNumber(-0.5, 0.5), -0.1, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 6), 0), 0.3, rng:NextNumber(1.2, 2.2), P.reed[i % 3 + 1])
	end
	return finish(m)
end
-- moss hummock: a soft mound with a fern
function G.Hummock(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, false)
	blob(m, "Moss", CFrame.new(0, 0.3, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(6, 2, 4.6), P.mossDark, SM)
	blob(m, "Moss", CFrame.new(0.8, 0.8, -0.3), Vector3.new(3.6, 1.6, 3), P.moss, SM)
	for i = 1, 3 do
		part(m, "Frond", CFrame.new(-1, 1, 0.6) * CFrame.Angles(0, math.rad(i * 120), 0) * CFrame.new(0, 0, -1) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(0.7, 0.12, 2.4), P.leaf[3], SM)
	end
	return finish(m)
end

-- ------------------------------------------------------------------ mushrooms
-- a cluster of glowing mushrooms: pale stems, stepped caps over a glowing gill band, one light for the cluster
function G.GlowShrooms(name, seed, cap, glow, n)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4, false)
	for i = 1, n or 4 do
		local a = rng:NextNumber(0, 6.28)
		local r = i == 1 and 0 or rng:NextNumber(1, 2.2)
		local x, z = math.cos(a) * r, math.sin(a) * r
		local h = (i == 1 and 2.8 or rng:NextNumber(1, 2.2))
		local w = h * rng:NextNumber(0.85, 1.1) + 0.6
		local tilt = CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-10, 10)))
		local base = CFrame.new(x, 0, z) * tilt
		cyl(m, "Stem", base * CFrame.new(0, h / 2, 0), h, 0.42 + w * 0.12, P.stem, SM)
		cyl(m, "Gills", base * CFrame.new(0, h - 0.05, 0), 0.22, w * 0.9, glow, M.Neon)
		cyl(m, "Cap", base * CFrame.new(0, h + w * 0.09, 0), w * 0.2, w, cap, SM)
		cyl(m, "Cap", base * CFrame.new(0, h + w * 0.26, 0), w * 0.16, w * 0.62, cap:Lerp(P.cream, 0.12), SM)
	end
	local core = tiny(part(m, "GlowCore", CFrame.new(0, 1.6, 0), Vector3.new(0.4, 0.4, 0.4), glow, M.Neon))
	core.Transparency = 1
	Kit.light(core, glow, 11, 0.9, false).Name = "ShroomLight"
	return finish(m)
end
-- giant mushroom: a thick straight stem with a skirt, a faceted stepped cap with pale spots over a glowing gill
-- band, its own light under the cap and drifting spores
function G.GiantShroom(name, h, seed, cap, glow)
	local rng = Random.new(seed)
	local m = newModel(name, h * 0.2, true)
	local w = h * 0.9
	cyl(m, "Stem", CFrame.new(0, h * 0.25, 0), h * 0.5, h * 0.17, P.stem, SM)
	cyl(m, "Stem", CFrame.new(0, h * 0.62, 0), h * 0.3, h * 0.13, P.stem, SM)
	for i = 0, 4 do
		wedge(m, "Root", CFrame.Angles(0, math.rad(72 * i + 20), 0) * CFrame.new(0, h * 0.06, -h * 0.11), Vector3.new(h * 0.05, h * 0.13, h * 0.09), P.stemDark, SM)
	end
	cyl(m, "Skirt", CFrame.new(0, h * 0.6, 0), h * 0.035, h * 0.19, P.stemDark, SM)
	local y0 = h * 0.78
	hex(m, "Gills", CFrame.new(0, y0 - h * 0.012, 0), w * 0.9, h * 0.03, glow, M.Neon)
	hex(m, "Cap", CFrame.new(0, y0 + h * 0.045, 0), w, h * 0.09, cap)
	hex(m, "Cap", CFrame.new(0, y0 + h * 0.125, 0) * CFrame.Angles(0, math.rad(30), 0), w * 0.78, h * 0.08, cap:Lerp(P.cream, 0.06))
	hex(m, "Cap", CFrame.new(0, y0 + h * 0.19, 0), w * 0.48, h * 0.06, cap:Lerp(P.cream, 0.12))
	for i = 1, 7 do
		local a = rng:NextNumber(0, 6.28)
		local tier = i <= 4 and 1 or 2
		local r = (tier == 1 and rng:NextNumber(0.3, 0.42) or rng:NextNumber(0.1, 0.28)) * w
		local y = tier == 1 and y0 + h * 0.09 or y0 + h * 0.165
		tiny(part(m, "Spot", CFrame.new(math.cos(a) * r, y + 0.05, math.sin(a) * r) * CFrame.Angles(0, a, 0), Vector3.new(w * 0.08, h * 0.012, w * 0.08), P.cream, SM))
	end
	local core = tiny(part(m, "GlowCore", CFrame.new(0, y0 - h * 0.1, 0), Vector3.new(1, 1, 1), glow, M.Neon))
	core.Transparency = 1
	Kit.light(core, glow, math.clamp(h * 1.1, 16, 40), 1.6, false).Name = "ShroomLight"
	emitter(core, {
		Name = "Spores", Rate = 3, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.4, 1.2),
		Spread = Vector2.new(180, 180), Acceleration = Vector3.new(0, -0.2, 0), Color = glow,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) }),
	})
	return finish(m, { Stem = true })
end

-- ------------------------------------------------------------------ ground, logs, rocks
function G.Log(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5, true)
	logX(m, "Log", CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(2)), 10, 2.2, P.bark)
	for _, x in ipairs({ -5, 5 }) do
		tiny(logX(m, "Ring", CFrame.new(x, 1, 0), 0.12, 1.9, P.logEnd))
	end
	blob(m, "Moss", CFrame.new(-0.5, 2, 0), Vector3.new(7.5, 0.7, 1.6), P.moss, SM)
	strands(m, CFrame.new(1, 1.2, -1), 2, 1.2, 2, seed)
	for i = 1, 2 do
		local x = rng:NextNumber(-3, 3)
		tiny(cyl(m, "Stem", CFrame.new(x, 2.2, -0.9), 0.6, 0.25, P.stem, SM))
		tiny(blob(m, "Cap", CFrame.new(x, 2.55, -0.9), Vector3.new(0.9, 0.5, 0.9), i == 1 and P.capRed or P.capViolet, SM))
	end
	return finish(m, { Log = true })
end
function G.Stump(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4, true)
	cyl(m, "Stump", CFrame.new(0, 1.3, 0), 2.6, 3.4, P.bark, M.Wood)
	tiny(cyl(m, "Ring", CFrame.new(0, 2.62, 0), 0.06, 3, P.logEnd, SM))
	for i = 0, 3 do
		wedge(m, "Root", CFrame.Angles(0, math.rad(90 * i + rng:NextNumber(0, 40)), 0) * CFrame.new(0, 0.7, -2.1), Vector3.new(0.8, 1.8, 1.4), P.bark, M.Wood)
	end
	blob(m, "Moss", CFrame.new(0.4, 2.65, 0.3), Vector3.new(2.2, 0.5, 2), P.moss, SM)
	tiny(cyl(m, "Stem", CFrame.new(-1.2, 2.9, -0.6), 0.7, 0.3, P.stem, SM))
	tiny(blob(m, "Cap", CFrame.new(-1.2, 3.3, -0.6), Vector3.new(1, 0.55, 1), P.capLime, SM))
	return finish(m, { Stump = true })
end
-- mossy rock: tumbled green-grey blocks with moss pillows on the tops
function G.Rock(name, s, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.8 * s, true)
	local body = P.stone:Lerp(P.stoneDark, rng:NextNumber(0.1, 0.4))
	local function chunk(pos, size, col)
		part(m, "Rock", CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-16, 16)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-16, 16))), size, col, STONE)
	end
	chunk(Vector3.new(0, 1.1, 0) * s, Vector3.new(5, 3, 4.2) * s, body)
	chunk(Vector3.new(0.6, 2.2, -0.4) * s, Vector3.new(3.6, 2.2, 3.2) * s, body:Lerp(P.stoneLight, 0.3))
	chunk(Vector3.new(-1.9, 0.7, 1.2) * s, Vector3.new(2.6, 2, 2.4) * s, body:Lerp(P.stoneDark, 0.3))
	blob(m, "Moss", CFrame.new(0.5 * s, 3.2 * s, -0.3 * s) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(3.4, 0.9, 2.8) * s, P.moss, SM)
	blob(m, "Moss", CFrame.new(-1.7 * s, 1.7 * s, 1.1 * s), Vector3.new(2, 0.6, 1.8) * s, P.mossLight, SM)
	blob(m, "Moss", CFrame.new(0.4 * s, 0.1, 1.9 * s), Vector3.new(5, 1.2, 2.6) * s, P.mossDark, SM)
	blob(m, "Moss", CFrame.new(2.2 * s, 1.6 * s, -0.6 * s) * CFrame.Angles(0, 0, math.rad(-50)), Vector3.new(2.6, 0.6, 2.4) * s, P.moss, SM)
	strands(m, CFrame.new(0.6 * s, 3 * s, -1.8 * s), 2, 1.6 * s, 1.2 * s, seed, P.mossDark)
	return finish(m, { Rock = true })
end
-- bubbling bog pool (a toxic patch with rising lime bubbles)
function G.BogBubbles(name)
	local m = newModel(name, 2.4, false)
	local d = cyl(m, "Pool", CFrame.new(0, 0.05, 0), 0.12, 4.4, P.toxicWater, SM)
	d.Transparency = 0.1
	tiny(cyl(m, "Ring", CFrame.new(0, 0.02, 0), 0.1, 5.4, P.mossDark, SM))
	emitter(d, {
		Name = "Bubbles", Rate = 5, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0.6, 1.4),
		Spread = Vector2.new(10, 10), Color = P.lime, LightEmission = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 0) }),
	})
	return finish(m)
end
-- fireflies: glowing motes drifting in a box above the ground
function G.Fireflies(name)
	local m = newModel(name, 1, false)
	local b = tiny(part(m, "Swarm", CFrame.new(0, 3.5, 0), Vector3.new(18, 5, 18), P.lime, SM))
	b.Transparency = 1
	emitter(b, {
		Name = "Fireflies", Rate = 5, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.3, 1),
		Spread = Vector2.new(180, 180), Color = rgb(220, 255, 130), Box = true,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.28), NumberSequenceKeypoint.new(0.8, 0.28), NumberSequenceKeypoint.new(1, 0) }),
	})
	return finish(m)
end
-- broken temple column with a fallen drum
function G.Column(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3.5, true)
	bevel(m, "Column", CFrame.new(0, 0.5, 0), Vector3.new(4.4, 1, 4.4), P.stoneDark, STONE, P.stone)
	local h = rng:NextNumber(6, 9)
	cyl(m, "Column", CFrame.new(0, 1 + h / 2, 0), h, 3, P.stone, STONE)
	for k = 1, 3 do
		tiny(cyl(m, "Groove", CFrame.new(0, 1 + h * k / 4, 0), 0.25, 3.15, P.stoneDark, STONE))
	end
	wedge(m, "Column", CFrame.new(0, 1 + h + 0.6, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(3, 1.2, 3), P.stone, STONE)
	logX(m, "Column", CFrame.new(3.2, 1.2, 1.6) * CFrame.Angles(0, math.rad(60), 0), 3, 2.8, P.stoneLight:Lerp(P.stone, 0.4), STONE)
	mossCap(m, CFrame.new(0, 1 + h + 0.4, 0), 2.4, 2.4, 0.7)
	strands(m, CFrame.new(0, 1 + h, 0), 3, 3, 1.3, seed, P.mossDark)
	blob(m, "Moss", CFrame.new(-0.6, 0.6, 1.4), Vector3.new(3, 1.1, 2), P.moss, SM)
	return finish(m, { Column = true })
end
-- edge bank: low broad faceted rock mounds with moss on their shoulders
function G.Bank(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 30, true)
	local spec = { { 0, 0, 46, 42 }, { -25, 7, 34, 30 }, { 23, 5, 30, 26 } }
	for i, c in ipairs(spec) do
		local w, h = c[3] * rng:NextNumber(0.9, 1.1), c[4] * rng:NextNumber(0.85, 1.15)
		local cf = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
		pyr(m, "Rock", cf, w, h, i == 1 and P.stoneDark or P.stoneDark:Lerp(P.stone, 0.4), STONE)
		local f = 0.36
		pyr(m, "Moss", cf * CFrame.new(0, h * (1 - f) - 0.4, 0), w * f * 1.07, h * f * 1.03, i == 2 and P.mossDark or P.moss, SM)
	end
	return finish(m, { Rock = true })
end
-- far giant tree: a colossal cypress silhouette for the haze beyond the edge
function G.GiantTree(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 40, false)
	cyl(m, "Trunk", CFrame.new(0, 30, 0), 60, 13, P.bark, M.Wood)
	cyl(m, "Trunk", CFrame.new(0, 80, 0), 44, 8, P.bark, M.Wood)
	for i = 0, 4 do
		wedge(m, "Root", CFrame.Angles(0, math.rad(72 * i + rng:NextNumber(-10, 10)), 0) * CFrame.new(0, 9, -12), Vector3.new(4, 20, 12), P.bark, M.Wood)
	end
	hex(m, "Leaves", CFrame.new(0, 96, 0), 78, 10, P.leaf[1])
	hex(m, "Leaves", CFrame.new(14, 108, -8) * CFrame.Angles(0, 0.5, 0), 52, 9, P.leaf[2])
	hex(m, "Leaves", CFrame.new(-10, 118, 10) * CFrame.Angles(0, 0.2, 0), 34, 8, P.leaf[3])
	return finish(m)
end

-- ------------------------------------------------------------------ fences, walls, lights
function G.Fence(name)
	local m = newModel(name, 4.5, true)
	for _, x in ipairs({ -4, 4 }) do
		cyl(m, "Post", CFrame.new(x, 1.7, 0) * CFrame.Angles(math.rad(x > 0 and 4 or -3), 0, math.rad(x > 0 and 5 or -4)), 3.6, 0.7, P.barkGrey, M.Wood)
		tiny(blob(m, "Moss", CFrame.new(x, 3.5, 0), Vector3.new(0.9, 0.4, 0.9), P.moss, SM))
	end
	logX(m, "Rail", CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(4)), 8.8, 0.45, P.barkGrey)
	logX(m, "Rail", CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(-3)), 8.8, 0.42, P.bark)
	strands(m, CFrame.new(0, 2.5, 0), 2, 1.4, 3, 3)
	return finish(m, { Post = true, Rail = true })
end
-- mossy dry-stone wall
function G.LowWall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5.5, true)
	bevel(m, "Wall", CFrame.new(0, 0.6, 0), Vector3.new(10.4, 1.2, 2.6), P.stoneDark, STONE, P.stone)
	for i = 0, 3 do
		local x = -3.9 + i * 2.6 + rng:NextNumber(-0.2, 0.2)
		bevel(m, "Wall", CFrame.new(x, 1.75, rng:NextNumber(-0.1, 0.1)) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0), Vector3.new(2.5, 1.1, 2.2), P.stone:Lerp(P.stoneLight, rng:NextNumber(0, 0.35)), STONE)
	end
	mossCap(m, CFrame.new(rng:NextNumber(-1.5, 1.5), 2.3, 0), 7, 2, 0.6)
	strands(m, CFrame.new(0, 2.3, -1.2), 3, 1.4, 3.5, seed, P.mossDark)
	blob(m, "Moss", CFrame.new(rng:NextNumber(-3, 2), 0.2, -1.5), Vector3.new(5, 1, 1.8), P.mossDark, SM)
	return finish(m, { Wall = true })
end
-- stone planter with a fern
function G.Planter(name, seed)
	local m = newModel(name, 3, true)
	bevel(m, "Box", CFrame.new(0, 1.1, 0), Vector3.new(4.8, 2.2, 4.8), P.stone, STONE, P.stoneLight)
	part(m, "Box", CFrame.new(0, 1.9, 0), Vector3.new(5.2, 0.5, 5.2), P.stoneDark, STONE)
	blob(m, "Moss", CFrame.new(0, 2.2, 0), Vector3.new(4.4, 0.6, 4.4), P.mossDark, SM)
	local rng = Random.new(seed)
	for i = 1, 6 do
		local a = math.rad(i * 60 + rng:NextNumber(-10, 10))
		part(m, "Frond", CFrame.new(0, 2.3, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.7, -1.2) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(0.8, 0.12, 2.8), P.leaf[i % 3 + 2], SM)
	end
	strands(m, CFrame.new(0, 2.1, -2.5), 2, 1.2, 1.6, seed, P.mossDark)
	return finish(m, { Box = true })
end
-- carved totem (road-mouth gate post): stacked faces, wings, a lime flame bowl on top
function G.Totem(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.6, true)
	bevel(m, "Plinth", CFrame.new(0, 0.7, 0), Vector3.new(4.6, 1.4, 4.6), P.stoneDark, STONE, P.stone)
	blob(m, "Moss", CFrame.new(0.6, 1.5, 0.8), Vector3.new(3.2, 0.6, 2.6), P.moss, SM)
	local y = 1.4
	local blocks = { { 2.6, 3.4, P.wood }, { 2.2, 2.8, P.woodLight }, { 2.5, 3, P.wood } }
	for i, b in ipairs(blocks) do
		local cy = y + b[2] / 2
		local cf = CFrame.new(0, cy, 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0)
		part(m, "Pole", cf, Vector3.new(b[1], b[2], b[1]), b[3], M.Wood)
		-- face: brow, glowing eyes, mouth
		tiny(part(m, "Brow", cf * CFrame.new(0, b[2] * 0.22, -b[1] / 2 - 0.12), Vector3.new(b[1] * 0.85, 0.35, 0.3), P.woodDark, M.Wood))
		for _, ex in ipairs({ -1, 1 }) do
			tiny(cyl(m, "EyeRim", cf * CFrame.new(ex * b[1] * 0.24, b[2] * 0.04, -b[1] / 2 - 0.06) * CFrame.Angles(math.rad(90), 0, 0), 0.14, 0.95, P.cream, SM))
			tiny(cyl(m, "Eye", cf * CFrame.new(ex * b[1] * 0.24, b[2] * 0.04, -b[1] / 2 - 0.12) * CFrame.Angles(math.rad(90), 0, 0), 0.12, 0.55, P.lime, M.Neon))
		end
		tiny(part(m, "Mouth", cf * CFrame.new(0, -b[2] * 0.25, -b[1] / 2 - 0.06), Vector3.new(b[1] * 0.5, 0.35, 0.15), P.woodDark, SM))
		tiny(part(m, "Paint", cf * CFrame.new(0, -b[2] / 2 + 0.2, 0), Vector3.new(b[1] + 0.1, 0.3, b[1] + 0.1), i == 2 and P.purple or P.red, SM))
		if i == 2 then
			for _, sd in ipairs({ -1, 1 }) do
				wedge(m, "Wing", cf * CFrame.new(sd * (b[1] / 2 + 1.5), 0.6, 0) * CFrame.Angles(0, math.rad(sd * 90), 0), Vector3.new(0.4, 2.8, 3), P.woodDark, M.Wood)
				tiny(part(m, "WingPaint", cf * CFrame.new(sd * (b[1] / 2 + 0.9), -0.2, -0.25), Vector3.new(1.4, 0.3, 0.1), P.red, SM))
			end
		end
		if i == 3 then
			wedge(m, "Beak", cf * CFrame.new(0, -0.4, -b[1] / 2 - 0.8) * CFrame.Angles(math.rad(180), 0, 0), Vector3.new(1, 1, 1.6), P.brass, SM)
			for k = -1, 1 do
				spike(m, "Crest", cf * CFrame.new(k * 0.7, b[2] / 2, 0.4) * CFrame.Angles(0, math.rad(45), math.rad(k * 14)), 0.5, 1.4, P.red, SM)
			end
		end
		y += b[2]
	end
	cyl(m, "Bowl", CFrame.new(0, y + 0.4, 0), 0.8, 2.6, P.iron, M.Metal)
	local core = flame(m, CFrame.new(0, y + 0.8, 0), 0.75, P.lime, P.limeHot, LANTERN_LIGHT, 14, 1)
	emitter(core, { Name = "Embers", Rate = 3, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 3.5), Color = P.limeHot })
	strands(m, CFrame.new(0, 1.4 + 3.2 + 2.2, 0), 3, 1.8, 2.2, seed)
	return finish(m, { Plinth = true, Pole = true })
end
-- crooked wooden post with a lime lantern hanging from an arm (road lights)
function G.LanternPost(name)
	local m = newModel(name, 1.2, true)
	bevel(m, "Foot", CFrame.new(0, 0.4, 0), Vector3.new(1.8, 0.8, 1.8), P.stoneDark, STONE, P.stone)
	part(m, "Post", CFrame.new(0.1, 5.2, 0) * CFrame.Angles(0, 0, math.rad(-2)), Vector3.new(0.8, 9, 0.8), P.wood, M.Wood)
	part(m, "Post", CFrame.new(0.25, 10.2, 0) * CFrame.Angles(0, 0, math.rad(-6)), Vector3.new(0.7, 1.6, 0.7), P.wood, M.Wood)
	tiny(blob(m, "Moss", CFrame.new(0.3, 11, 0), Vector3.new(0.9, 0.4, 0.9), P.moss, SM))
	part(m, "Arm", CFrame.new(1.5, 10.3, 0) * CFrame.Angles(0, 0, math.rad(4)), Vector3.new(3.4, 0.45, 0.45), P.woodLight, M.Wood)
	part(m, "Brace", CFrame.new(0.85, 9.5, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.9, 0.32, 0.32), P.woodLight, M.Wood)
	lantern(m, CFrame.new(2.8, 10.4, 0), P.lime, LANTERN_LIGHT, 15, 1)
	strands(m, CFrame.new(1.4, 10.1, 0), 2, 1.6, 0.8, 5)
	return finish(m, { Post = true, Foot = true })
end
-- stone brazier with a lime flame (temple, rim)
function G.Brazier(name)
	local m = newModel(name, 1.4, true)
	bevel(m, "Stand", CFrame.new(0, 0.6, 0), Vector3.new(2.4, 1.2, 2.4), P.stoneDark, STONE, P.stone)
	part(m, "Stand", CFrame.new(0, 2, 0), Vector3.new(1.4, 1.8, 1.4), P.stone, STONE)
	cyl(m, "Bowl", CFrame.new(0, 3.2, 0), 0.8, 2.8, P.stoneDark, STONE)
	local core = flame(m, CFrame.new(0, 3.6, 0), 0.7, P.lime, P.limeHot, LANTERN_LIGHT, 13, 1)
	emitter(core, { Name = "Embers", Rate = 3, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 3.5), Color = P.limeHot })
	blob(m, "Moss", CFrame.new(0.5, 1.3, 0.5), Vector3.new(1.8, 0.5, 1.6), P.moss, SM)
	return finish(m, { Stand = true, Bowl = true })
end

-- ------------------------------------------------------------------ shelter (rim)
-- reed-thatched stilt shelter: a low plank deck on stubby stilts, four posts, a hip roof of thatch with moss,
-- warm lanterns at the front corners, a bench and a banner. Shade = true: the roof keeps poison fog off you.
function G.Shelter(name, seed, banner)
	local rng = Random.new(seed)
	local m = newModel(name, 9, true)
	m:SetAttribute("Shade", true)
	part(m, "Deck", CFrame.new(0, 0.55, 0), Vector3.new(13, 0.5, 12), P.plank, M.WoodPlanks)
	for i = -1, 1 do
		tiny(part(m, "PlankLine", CFrame.new(i * 3.2, 0.82, 0), Vector3.new(0.14, 0.05, 11.6), P.woodDark, SM))
	end
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		cyl(m, "Stilt", CFrame.new(c[1] * 5.9, -0.6, c[2] * 5.4), 2.4, 1, P.bark, M.Wood)
		part(m, "Post", CFrame.new(c[1] * 5.6, 4.6, c[2] * 5.1) * CFrame.Angles(math.rad(c[2] * 1.5), 0, math.rad(c[1] * -1.5)), Vector3.new(0.9, 7.6, 0.9), P.wood, M.Wood)
	end
	for _, z in ipairs({ -5.1, 5.1 }) do
		part(m, "Beam", CFrame.new(0, 8.5, z), Vector3.new(12.4, 0.6, 0.6), P.woodLight, M.Wood)
	end
	for _, x in ipairs({ -5.6, 5.6 }) do
		part(m, "Beam", CFrame.new(x, 8.5, 0), Vector3.new(0.6, 0.6, 11.4), P.woodLight, M.Wood)
	end
	rpyr(m, "Roof", CFrame.new(0, 8.7, 0), 17.5, 16.5, 6.4, P.thatch, M.Fabric)
	for _, e in ipairs({ { 0, -8.1, 17.5, 0.5 }, { 0, 8.1, 17.5, 0.5 }, { -8.6, 0, 0.5, 16.5 }, { 8.6, 0, 0.5, 16.5 } }) do
		part(m, "Roof", CFrame.new(e[1], 8.6, e[2]), Vector3.new(e[3], 0.5, e[4]), P.thatchDark, M.Fabric)
	end
	blob(m, "Moss", CFrame.new(-2.5, 11.2, 1.5) * CFrame.Angles(0, 0.4, math.rad(-18)), Vector3.new(5, 0.8, 4), P.moss, SM)
	blob(m, "Moss", CFrame.new(3, 10.6, -3.4) * CFrame.Angles(math.rad(20), 0.2, 0), Vector3.new(3.6, 0.7, 3), P.mossLight, SM)
	part(m, "Finial", CFrame.new(0, 15.3, 0), Vector3.new(0.5, 1.4, 0.5), P.woodDark, M.Wood)
	strands(m, CFrame.new(0, 8.4, -8.2), 5, 2.4, 6.5, seed, P.thatchDark)
	for _, sd in ipairs({ -1, 1 }) do
		lantern(m, CFrame.new(sd * 5.6, 8.2, -5.6), P.window, P.light, 15, 1)
	end
	part(m, "Bench", CFrame.new(0, 1.9, 4.2), Vector3.new(7.5, 0.45, 1.6), P.woodLight, M.Wood)
	for _, x in ipairs({ -3, 3 }) do
		tiny(part(m, "BenchLeg", CFrame.new(x, 1.3, 4.2), Vector3.new(0.4, 0.9, 1.2), P.woodDark, M.Wood))
	end
	local cloth = part(m, "Banner", CFrame.new(0, 6.6, -5.2), Vector3.new(3.2, 3.2, 0.12), banner or P.red, M.Fabric)
	tiny(part(m, "Emblem", cloth.CFrame * CFrame.new(0, 0.2, -0.08) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.1, 1.1, 0.05), P.lime, M.Neon))
	wedge(m, "BannerTail", CFrame.new(0, 4.6, -5.2) * CFrame.Angles(math.pi, 0, 0), Vector3.new(3.2, 0.9, 0.12), banner or P.red, M.Fabric)
	for _ = 1, 2 do
		local x = rng:NextNumber(-5, 5)
		blob(m, "Moss", CFrame.new(x, 0.85, rng:NextNumber(-5, 5)), Vector3.new(2.2, 0.4, 1.6), P.mossDark, SM)
	end
	return finish(m, { Deck = true, Post = true, Stilt = true, Bench = true }, { Roof = true })
end

-- ------------------------------------------------------------------ village
-- stilt house: a plank house on a deck raised on stilts, a porch with a rail, a ladder, warm windows, a tin or
-- thatch roof with moss, a smoking stovepipe and a hanging lantern
function G.StiltHouse(name, seed, w, d, roofCol, doorCol, roofMat)
	local rng = Random.new(seed)
	local H = 6
	local m = newModel(name, math.max(w, d) / 2 + 3, true)
	local dw, dd = w + 3, d + 5
	for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { -1, 0 }, { 1, 0 } }) do
		cyl(m, "Stilt", CFrame.new(c[1] * (dw / 2 - 0.6), (H - 3) / 2, c[2] * (dd / 2 - 0.6) - 1), H + 3, 1, P.bark, M.Wood)
	end
	tiny(part(m, "Brace", CFrame.new(-(dw / 2 - 0.6), H * 0.45, -1) * CFrame.Angles(math.rad(48), 0, 0), Vector3.new(0.3, 0.3, dd * 0.9), P.woodDark, M.Wood))
	tiny(part(m, "Brace", CFrame.new(dw / 2 - 0.6, H * 0.45, -1) * CFrame.Angles(math.rad(-48), 0, 0), Vector3.new(0.3, 0.3, dd * 0.9), P.woodDark, M.Wood))
	part(m, "Deck", CFrame.new(0, H, -1), Vector3.new(dw, 0.5, dd), P.plank, M.WoodPlanks)
	local wallCol = P.plank:Lerp(P.woodLight, rng:NextNumber(0, 0.5))
	local wy = H + 0.25
	part(m, "Wall", CFrame.new(0, wy + 3, 1), Vector3.new(w, 6, d), wallCol, M.WoodPlanks)
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		tiny(part(m, "Corner", CFrame.new(c[1] * w / 2, wy + 3, 1 + c[2] * d / 2), Vector3.new(0.6, 6.1, 0.6), P.woodDark, M.Wood))
	end
	local front = 1 - d / 2
	part(m, "Door", CFrame.new(-w * 0.2, wy + 2.2, front - 0.1), Vector3.new(2.3, 4.2, 0.2), doorCol or P.red, M.Wood)
	window(m, CFrame.new(w * 0.22, wy + 3.4, front), 1.8, 1.6, true)
	window(m, CFrame.new(w / 2, wy + 3.4, 1) * CFrame.Angles(0, math.rad(-90), 0), 1.6, 1.5, false)
	-- the roof, ridge across the front
	local roofM = Instance.new("Model")
	roofM.Name = "RoofParts"
	roof(roofM, w, d, 6, 3.6, false, wallCol, roofCol or P.tin, 1.1, seed, roofMat)
	roofM.WorldPivot = CFrame.new()
	roofM:PivotTo(CFrame.new(0, wy, 1))
	for _, p in ipairs(roofM:GetChildren()) do p.Parent = m end
	roofM:Destroy()
	cyl(m, "Pipe", CFrame.new(w * 0.28, wy + 9.4, 2), 3, 0.7, P.iron, M.Metal)
	smoke(m, Vector3.new(w * 0.28, wy + 11, 2), 1.6)
	-- porch rail and posts at the front edge
	local pz = -1 - dd / 2 + 0.3
	for _, x in ipairs({ -dw / 2 + 0.4, dw / 2 - 0.4, dw * 0.15 }) do
		tiny(part(m, "RailPost", CFrame.new(x, H + 1.3, pz), Vector3.new(0.35, 2.2, 0.35), P.woodDark, M.Wood))
	end
	logX(m, "Rail", CFrame.new((dw * 0.15 + dw / 2 - 0.4) / 2, H + 2.3, pz), dw / 2 - 0.4 - dw * 0.15, 0.3, P.woodLight)
	-- ladder down the left of the porch
	local lx = -dw * 0.22
	for _, sx in ipairs({ -0.8, 0.8 }) do
		part(m, "Ladder", CFrame.new(lx + sx, H / 2 - 0.2, pz - 1.4) * CFrame.Angles(math.rad(-14), 0, 0), Vector3.new(0.3, H + 0.6, 0.3), P.woodLight, M.Wood)
	end
	for k = 1, 4 do
		tiny(part(m, "Rung", CFrame.new(lx, k * H / 5, pz - 1.4 - (H / 2 - k * H / 5) * math.tan(math.rad(14))), Vector3.new(1.6, 0.22, 0.22), P.woodLight, M.Wood))
	end
	lantern(m, CFrame.new(dw / 2 - 0.4, H + 4.4, pz), P.window, P.light, 14, 1)
	tiny(part(m, "Hook", CFrame.new(dw / 2 - 0.4, H + 3.2, pz), Vector3.new(0.3, 2.6, 0.3), P.woodDark, M.Wood))
	cyl(m, "Barrel", CFrame.new(dw * 0.32, H + 1.2, 1 - d / 2 - 1.4), 1.9, 1.5, P.woodLight, M.Wood)
	strands(m, CFrame.new(0, H - 0.2, -1), 4, 1.6, dw * 0.4, seed + 3)
	return finish(m, { Stilt = true, Deck = true, Wall = true, Ladder = true })
end
-- lantern tower: four tall legs, cross braces, a lamp room with a big glowing lantern and a pennant
function G.LanternTower(name, seed)
	local m = newModel(name, 4, true)
	local H = 24
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		limb(m, "Leg", Vector3.new(c[1] * 3.4, -2, c[2] * 3.4), Vector3.new(c[1] * 2.2, H, c[2] * 2.2), 0.9, P.bark)
	end
	for _, y in ipairs({ 7, 15 }) do
		local k = 3.4 - (y + 2) / (H + 2) * 1.2
		for i = 0, 3 do
			local cf = CFrame.Angles(0, math.rad(90 * i), 0)
			tiny(part(m, "Brace", cf * CFrame.new(0, y, -k) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(k * 2.4, 0.3, 0.3), P.woodDark, M.Wood))
		end
	end
	part(m, "Floor", CFrame.new(0, H, 0), Vector3.new(6.6, 0.5, 6.6), P.plank, M.WoodPlanks)
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		tiny(part(m, "RoomPost", CFrame.new(c[1] * 2.8, H + 2.2, c[2] * 2.8), Vector3.new(0.4, 4.2, 0.4), P.woodDark, M.Wood))
	end
	part(m, "Rail", CFrame.new(0, H + 1.1, -3), Vector3.new(6.2, 0.3, 0.3), P.woodLight, M.Wood)
	local glass = part(m, "Lamp", CFrame.new(0, H + 2, 0), Vector3.new(2.6, 3, 2.6), P.window, M.Neon)
	Kit.light(glass, P.light, 46, 1.8, false).Name = "TowerLight"
	rpyr(m, "Cap", CFrame.new(0, H + 4.3, 0), 8, 8, 3.6, P.tin, SM)
	blob(m, "Moss", CFrame.new(1, H + 5.1, 0.6) * CFrame.Angles(0, 0, math.rad(-20)), Vector3.new(3, 0.5, 2.6), P.moss, SM)
	part(m, "Mast", CFrame.new(0, H + 9, 0), Vector3.new(0.3, 4, 0.3), P.woodDark, M.Wood)
	wedge(m, "Pennant", CFrame.new(1.2, H + 10.2, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.1, 1.2, 2.2), P.red, M.Fabric)
	strands(m, CFrame.new(0, H - 0.2, 0), 4, 2.2, 2.8, seed)
	return finish(m, { Leg = true, Floor = true })
end
-- boardwalk segment (16 long, 5 wide) on posts, a rope rail on one side
function G.Boardwalk(name, len)
	len = len or 16
	local m = newModel(name, len / 2, true)
	part(m, "Deck", CFrame.new(0, 1.2, 0), Vector3.new(5, 0.45, len), P.plank, M.WoodPlanks)
	for i = 1, math.floor(len / 2.2) do
		tiny(part(m, "PlankLine", CFrame.new(0, 1.44, -len / 2 + i * 2.2), Vector3.new(4.8, 0.05, 0.12), P.woodDark, SM))
	end
	for _, z in ipairs({ -len / 2 + 0.8, len / 2 - 0.8 }) do
		for _, x in ipairs({ -2.2, 2.2 }) do
			cyl(m, "Post", CFrame.new(x, -0.6, z), 4, 0.7, P.bark, M.Wood)
		end
		tiny(part(m, "RopePost", CFrame.new(2.3, 2.3, z), Vector3.new(0.3, 2.2, 0.3), P.woodDark, M.Wood))
	end
	tiny(logX(m, "Rope", CFrame.new(2.3, 3.1, 0) * CFrame.Angles(0, math.rad(90), 0), len - 1.6, 0.16, P.rope, M.Fabric))
	strands(m, CFrame.new(0, 0.95, 0), 3, 1.1, len * 0.4, len)
	return finish(m, { Deck = true, Post = true })
end
-- flat-bottomed pirogue with seats and a paddle (floats on the water)
function G.Boat(name, seed)
	local m = newModel(name, 4, false)
	part(m, "Hull", CFrame.new(0, 0.35, 0), Vector3.new(2.2, 0.9, 6), P.wood, M.Wood)
	for _, sd in ipairs({ -1, 1 }) do
		wedge(m, "Hull", CFrame.new(0, 0.35, sd * 4) * CFrame.Angles(0, sd > 0 and math.pi or 0, 0) * CFrame.Angles(0, 0, 0), Vector3.new(2.2, 0.9, 2), P.wood, M.Wood)
	end
	tiny(part(m, "Inside", CFrame.new(0, 0.62, 0), Vector3.new(1.7, 0.4, 5.6), P.woodDark, M.Wood))
	for _, z in ipairs({ -1.6, 1.6 }) do
		tiny(part(m, "Seat", CFrame.new(0, 0.85, z), Vector3.new(2, 0.2, 0.7), P.woodLight, M.Wood))
	end
	tiny(part(m, "Paddle", CFrame.new(0.4, 0.95, 0.4) * CFrame.Angles(0, math.rad(20), 0), Vector3.new(0.2, 0.2, 4.6), P.woodLight, M.Wood))
	tiny(part(m, "Blade", CFrame.new(0.95, 0.95, 2.4) * CFrame.Angles(0, math.rad(20), 0), Vector3.new(0.5, 0.1, 1.1), P.woodLight, M.Wood))
	return finish(m)
end
-- drying net on two poles with floats
function G.NetRack(name)
	local m = newModel(name, 3.6, true)
	for _, x in ipairs({ -3.2, 3.2 }) do
		cyl(m, "Pole", CFrame.new(x, 2.6, 0), 5.2, 0.5, P.barkGrey, M.Wood)
	end
	logX(m, "Bar", CFrame.new(0, 5, 0), 7, 0.4, P.barkGrey)
	local net = part(m, "Net", CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(4), 0, 0), Vector3.new(6, 3.4, 0.08), P.rope:Lerp(P.mossDark, 0.3), M.Fabric)
	net.Transparency = 0.35
	for i = -1, 1 do
		tiny(blob(m, "Float", CFrame.new(i * 2, 1.4, -0.1), Vector3.new(0.6, 0.6, 0.6), i == 0 and P.cream or P.red, SM))
	end
	return finish(m, { Pole = true })
end
function G.Crate(name)
	local m = newModel(name, 1.6, true)
	part(m, "Crate", CFrame.new(0, 1.1, 0), Vector3.new(2.2, 2.2, 2.2), P.woodLight, M.WoodPlanks)
	for _, y in ipairs({ 0.25, 1.95 }) do
		tiny(part(m, "Band", CFrame.new(0, y, 0), Vector3.new(2.3, 0.3, 2.3), P.woodDark, M.Wood))
	end
	blob(m, "Moss", CFrame.new(0.3, 2.25, 0.2), Vector3.new(1.6, 0.4, 1.4), P.moss, SM)
	return finish(m, { Crate = true })
end
function G.Barrel(name)
	local m = newModel(name, 1.3, true)
	cyl(m, "Barrel", CFrame.new(0, 1.2, 0), 2.4, 1.9, P.wood, M.Wood)
	for _, y in ipairs({ 0.45, 1.95 }) do
		tiny(cyl(m, "Hoop", CFrame.new(0, y, 0), 0.22, 2, P.iron, M.Metal))
	end
	return finish(m, { Barrel = true })
end
function G.Signpost(name)
	local m = newModel(name, 1, true)
	part(m, "Post", CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(3)), Vector3.new(0.6, 5.2, 0.6), P.barkGrey, M.Wood)
	part(m, "Board", CFrame.new(1, 4.2, 0) * CFrame.Angles(0, 0, math.rad(-6)), Vector3.new(2.8, 0.8, 0.25), P.woodLight, M.Wood)
	part(m, "Board", CFrame.new(-0.9, 3.2, 0) * CFrame.Angles(0, 0, math.rad(8)), Vector3.new(2.4, 0.7, 0.25), P.woodLight, M.Wood)
	tiny(blob(m, "Moss", CFrame.new(0, 5.25, 0), Vector3.new(0.8, 0.35, 0.8), P.moss, SM))
	return finish(m, { Post = true })
end
-- bubbling cauldron over a small fire, lime glow
function G.Cauldron(name)
	local m = newModel(name, 2.2, true)
	for i = 0, 2 do
		local a = math.rad(120 * i)
		tiny(part(m, "Leg", CFrame.new(math.cos(a) * 1.3, 0.6, math.sin(a) * 1.3) * CFrame.Angles(0, -a, math.rad(12)), Vector3.new(0.3, 1.4, 0.3), P.iron, M.Metal))
	end
	blob(m, "Pot", CFrame.new(0, 1.6, 0), Vector3.new(3.6, 2.6, 3.6), P.iron, M.Metal)
	cyl(m, "Rim", CFrame.new(0, 2.65, 0), 0.4, 3.2, P.iron:Lerp(P.stone, 0.3), M.Metal)
	local brew = cyl(m, "Brew", CFrame.new(0, 2.7, 0), 0.12, 2.8, P.lime, M.Neon)
	Kit.light(brew, LANTERN_LIGHT, 14, 1.2, false).Name = "BrewLight"
	emitter(brew, {
		Name = "Bubbles", Rate = 6, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(1, 2), Color = P.limeHot,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	})
	smoke(m, Vector3.new(0, 3.4, 0), 1.4, rgb(170, 220, 130))
	flame(m, CFrame.new(0, 0, 0), 0.55, nil, nil, P.light, 8, 0.6)
	return finish(m, { Pot = true })
end

-- ------------------------------------------------------------------ landmarks
-- witch's hut: a crooked hut on a giant stump, a spiral of steps up to its door, a steep bent roof, a leaning
-- chimney with green smoke, a round green window, lanterns and a shelf of glowing bottles
function G.WitchHut(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 11, true)
	cyl(m, "Stump", CFrame.new(0, 4.3, 0), 9, 15, P.bark, M.Wood)
	tiny(cyl(m, "Ring", CFrame.new(0, 8.82, 0), 0.06, 14.4, P.logEnd, SM))
	for i = 0, 5 do
		local a = math.rad(60 * i + rng:NextNumber(-12, 12))
		wedge(m, "Root", CFrame.Angles(0, a, 0) * CFrame.new(0, 2.4, -(7 + 2)), Vector3.new(2, 5.6, 4.4), P.bark, M.Wood)
	end
	for _ = 1, 3 do
		local a = rng:NextNumber(0, 6.28)
		blob(m, "Moss", CFrame.new(math.cos(a) * 6.5, 8.9, math.sin(a) * 6.5), Vector3.new(4, 0.8, 3), P.moss, SM)
	end
	strands(m, CFrame.new(0, 8.6, 0), 6, 3.4, 6.5, seed, P.mossDark)
	local base = CFrame.new(0.4, 8.85, 0.6) * CFrame.Angles(0, math.rad(8), math.rad(2.5))
	part(m, "Wall", base * CFrame.new(0, 3.4, 0), Vector3.new(9, 6.8, 8), P.witch, M.WoodPlanks)
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		tiny(part(m, "Corner", base * CFrame.new(c[1] * 4.5, 3.4, c[2] * 4), Vector3.new(0.6, 7, 0.6), P.woodDark, M.Wood))
	end
	part(m, "Door", base * CFrame.new(-1.6, 2.2, -4.1), Vector3.new(2.2, 4.2, 0.2), P.purple, M.Wood)
	local win = cyl(m, "Window", base * CFrame.new(1.9, 4, -4.05) * CFrame.Angles(math.rad(90), 0, 0), 0.15, 2.2, P.lime, M.Neon)
	Kit.light(win, LANTERN_LIGHT, 14, 1, false).Name = "WindowLight"
	tiny(cyl(m, "WindowRim", base * CFrame.new(1.9, 4, -4.02) * CFrame.Angles(math.rad(90), 0, 0), 0.12, 2.8, P.woodDark, M.Wood))
	window(m, base * CFrame.new(4.5, 4, 0) * CFrame.Angles(0, math.rad(-90), 0), 1.5, 1.6, false, P.violet)
	-- steep crooked roof with a bent tip
	pyr(m, "Roof", base * CFrame.new(0, 6.8, 0) * CFrame.Angles(0, 0, math.rad(-5)), 12.4, 8.5, P.witchRoof, SM)
	local tip = base * CFrame.new(-0.8, 14.6, 0) * CFrame.Angles(0, 0, math.rad(-24))
	pyr(m, "Roof", tip, 3.2, 4.2, P.witchRoof:Lerp(P.purple, 0.3), SM)
	blob(m, "Moss", base * CFrame.new(2, 9.2, 1.4) * CFrame.Angles(0, 0, math.rad(-35)), Vector3.new(3.6, 0.6, 3.2), P.moss, SM)
	strands(m, base * CFrame.new(0, 6.6, -6.1), 5, 2, 5, seed + 1)
	-- chimney: three stones stepping sideways, green smoke
	for k, st in ipairs({ { 3.2, 9.5, 2, 2 }, { 3.6, 11.4, 1.8, 1.8 }, { 3.2, 13, 1.6, 1.6 } }) do
		part(m, "Chimney", base * CFrame.new(st[1], st[2], 2.2) * CFrame.Angles(0, 0, math.rad(k * 5)), Vector3.new(st[3], 1.9, st[4]), P.stoneDark, STONE)
	end
	smoke(m, (base * CFrame.new(3.1, 14.4, 2.2)).Position, 2.2, rgb(150, 210, 120))
	-- steps spiralling up round the stump to the door
	for k = 0, 5 do
		local a = math.rad(-150 + k * 18)
		local r = 8.4
		part(m, "Step", CFrame.new(math.cos(a) * r, 0.7 + k * 1.45, math.sin(a) * r) * CFrame.Angles(0, -a, 0), Vector3.new(3, 0.5, 2.4), P.woodLight, M.Wood)
		tiny(part(m, "StepPost", CFrame.new(math.cos(a) * (r + 1.2), 0.1 + k * 0.72, math.sin(a) * (r + 1.2)), Vector3.new(0.35, 1.2 + k * 1.45, 0.35), P.woodDark, M.Wood))
	end
	-- lanterns and the bottle shelf
	lantern(m, base * CFrame.new(-4.9, 6.4, -4.6), P.lime, LANTERN_LIGHT, 14, 1)
	lantern(m, base * CFrame.new(4.9, 6.2, -4.6), P.violet, P.violet, 12, 0.9)
	part(m, "Shelf", base * CFrame.new(1.9, 1.6, -4.5), Vector3.new(3.4, 0.25, 0.8), P.woodLight, M.Wood)
	for k, col in ipairs({ P.lime, P.violet, P.teal, P.lime }) do
		tiny(part(m, "Bottle", base * CFrame.new(0.6 + k * 0.7, 2.1, -4.5), Vector3.new(0.35, 0.75, 0.35), col, M.Neon))
	end
	return finish(m, { Stump = true, Root = true, Wall = true, Step = true })
end
-- sunken temple: three mossy stone tiers half under the water, stairs up the front, a pillared shrine with a
-- lime flame, glowing runes on the tiers and vines hanging off every edge
function G.SunkenTemple(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 22, true)
	local tiers = { { 36, 6, 1 }, { 27, 6, 7 }, { 19, 5, 12.5 } }
	for i, t in ipairs(tiers) do
		local col = i % 2 == 1 and P.stone or P.stone:Lerp(P.stoneDark, 0.35)
		bevel(m, "Tier", CFrame.new(0, t[3], 0), Vector3.new(t[1], t[2], t[1]), col, STONE, P.stoneLight)
		local top = t[3] + t[2] / 2
		for _ = 1, 3 do
			local a = rng:NextNumber(0, 6.28)
			blob(m, "Moss", CFrame.new(math.cos(a) * t[1] * 0.38, top + 0.4, math.sin(a) * t[1] * 0.38), Vector3.new(rng:NextNumber(4, 7), 0.8, rng:NextNumber(3, 5)), P.moss, SM)
		end
		strands(m, CFrame.new(0, top, -t[1] / 2 - 0.2), 6, 2.8, t[1] * 0.42, seed + i, P.mossDark)
		strands(m, CFrame.new(t[1] / 2 + 0.2, top, 0) * CFrame.Angles(0, math.rad(90), 0), 4, 2.6, t[1] * 0.4, seed + 10 + i, P.mossDark)
		for _, x in ipairs({ -t[1] * 0.3, t[1] * 0.3 }) do
			tiny(part(m, "Rune", CFrame.new(x, t[3], -t[1] / 2 - 0.08), Vector3.new(0.5, t[2] * 0.55, 0.12), P.lime, M.Neon))
			tiny(part(m, "Rune", CFrame.new(x, t[3] + 0.6, -t[1] / 2 - 0.08) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.4, 1.6, 0.12), P.lime, M.Neon))
		end
	end
	-- stairs up the front
	for k = 0, 7 do
		part(m, "Step", CFrame.new(0, 1.2 + k * 1.9, -18.4 + k * 1.7), Vector3.new(7, 1.9, 2.4), P.stoneLight:Lerp(P.stone, 0.5), STONE)
	end
	-- shrine on top: four pillars, a lintel, a pyramid cap, a lime flame
	local top = 15
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		part(m, "Pillar", CFrame.new(c[1] * 5.4, top + 3.6, c[2] * 5.4), Vector3.new(1.8, 7.2, 1.8), P.stoneLight, STONE)
	end
	bevel(m, "Lintel", CFrame.new(0, top + 7.8, 0), Vector3.new(14, 1.2, 14), P.stone, STONE, P.stoneLight)
	pyr(m, "Cap", CFrame.new(0, top + 8.6, 0), 13, 5.5, P.stoneDark, STONE)
	blob(m, "Moss", CFrame.new(-2, top + 10.4, 1) * CFrame.Angles(0, 0, math.rad(25)), Vector3.new(4, 0.8, 3.5), P.moss, SM)
	strands(m, CFrame.new(0, top + 7.2, -7.1), 5, 2.4, 6, seed + 20, P.mossDark)
	cyl(m, "Altar", CFrame.new(0, top + 0.6, 0), 1.2, 3.6, P.stoneDark, STONE)
	local core = flame(m, CFrame.new(0, top + 1.2, 0), 1.3, P.lime, P.limeHot, LANTERN_LIGHT, 34, 1.8)
	emitter(core, { Name = "Embers", Rate = 6, Lifetime = NumberRange.new(1.5, 3), Speed = NumberRange.new(2, 4), Color = P.limeHot })
	-- a fallen block at the foot
	part(m, "Tier", CFrame.new(15, 1.6, -15) * CFrame.Angles(math.rad(12), 0.6, math.rad(-8)), Vector3.new(5, 3.2, 4), P.stone, STONE)
	return finish(m, { Tier = true, Step = true, Pillar = true })
end
-- frog idol: a great squat stone frog on a plinth: a faceted body with big haunches, a wide head with a mouth
-- line, domed eyes with glowing lime pupils, splayed toes, a forehead gem and moss on its back
function G.FrogIdol(name, seed)
	local m = newModel(name, 9, true)
	bevel(m, "Plinth", CFrame.new(0, 1, 0), Vector3.new(17, 2, 15), P.stoneDark, STONE, P.stone)
	local st, lt = P.stone:Lerp(P.mossDark, 0.08), P.stoneLight:Lerp(P.moss, 0.06)
	-- body and its faceted back
	part(m, "Body", CFrame.new(0, 3.9, 1), Vector3.new(12, 3.8, 11), st, STONE)
	rpyr(m, "Body", CFrame.new(0, 5.8, 1.4), 12, 10, 3.4, lt, STONE)
	-- haunches
	for _, sd in ipairs({ -1, 1 }) do
		part(m, "Body", CFrame.new(sd * 6.2, 3.8, 2), Vector3.new(3.4, 3.6, 7.5), st, STONE)
		rpyr(m, "Body", CFrame.new(sd * 6.2, 5.6, 2), 3.4, 7.5, 1.8, lt, STONE)
		-- back feet: three toes splayed forward
		for t = -1, 1 do
			wedge(m, "Toe", CFrame.new(sd * 6.6 + t * 1.1, 2.35, -2.4) * CFrame.Angles(0, math.rad(t * 14 + sd * 8), 0), Vector3.new(0.9, 0.7, 2.2), lt, STONE)
		end
		-- front legs and feet
		part(m, "Body", CFrame.new(sd * 4.6, 3.6, -4.8) * CFrame.Angles(math.rad(-8), 0, math.rad(sd * -8)), Vector3.new(2.2, 3.4, 2.2), st, STONE)
		for t = -1, 1 do
			wedge(m, "Toe", CFrame.new(sd * 5 + t * 1, 2.35, -6.6) * CFrame.Angles(0, math.rad(t * 16 + sd * 10), 0), Vector3.new(0.9, 0.7, 2.4), lt, STONE)
		end
	end
	-- head: a wide block with a faceted crown, a mouth line across the front
	part(m, "Body", CFrame.new(0, 7.6, -3.8), Vector3.new(10.4, 3.2, 5.6), lt, STONE)
	rpyr(m, "Body", CFrame.new(0, 9.2, -3.8), 10.4, 5.6, 1.4, lt, STONE)
	tiny(part(m, "Mouth", CFrame.new(0, 6.9, -6.66), Vector3.new(9.6, 0.4, 0.2), P.stoneDark, STONE))
	for _, sd in ipairs({ -1, 1 }) do
		tiny(part(m, "Mouth", CFrame.new(sd * 4.9, 7.2, -6.66) * CFrame.Angles(0, 0, math.rad(sd * 30)), Vector3.new(1.2, 0.4, 0.2), P.stoneDark, STONE))
		-- domed eye with a lid ring and a glowing pupil looking forward
		cyl(m, "Body", CFrame.new(sd * 3.3, 10.2, -4.2), 2.4, 3.4, lt, STONE)
		cyl(m, "Lid", CFrame.new(sd * 3.3, 11.45, -4.2), 0.3, 3.6, st, STONE)
		local pupil = part(m, "Eye", CFrame.new(sd * 3.3, 10.3, -5.95), Vector3.new(1.4, 1.8, 0.2), P.lime, M.Neon)
		if sd == 1 then Kit.light(pupil, LANTERN_LIGHT, 22, 1.4, false).Name = "EyeLight" end
	end
	pyr(m, "Gem", CFrame.new(0, 9.3, -6.5) * CFrame.Angles(math.rad(-90), math.rad(45), 0), 1.3, 1.1, P.lime, M.Neon)
	blob(m, "Moss", CFrame.new(0.8, 7.2, 3.2) * CFrame.Angles(math.rad(-10), 0.2, 0), Vector3.new(8, 1.2, 6), P.moss, SM)
	blob(m, "Moss", CFrame.new(-6, 5.4, 3.4), Vector3.new(3, 0.8, 4.4), P.mossLight, SM)
	blob(m, "Moss", CFrame.new(-1.4, 10, -2.8), Vector3.new(3.4, 0.6, 2.2), P.mossDark, SM)
	strands(m, CFrame.new(0, 6.6, -6.8), 5, 2.4, 4.2, seed, P.mossDark)
	return finish(m, { Plinth = true, Body = true })
end

G.Defs = {
	{ "CypressSmall", function(n) return G.Cypress(n, 22, 3, 1) end, "Plant" },
	{ "Cypress", function(n) return G.Cypress(n, 30, 5, 1) end, "Plant" },
	{ "CypressTall", function(n) return G.Cypress(n, 40, 8, 2) end, "Plant" },
	{ "CypressEdge", function(n) return G.Cypress(n, 46, 13, 2, false, true) end, "Plant" },
	{ "Mangrove", function(n) return G.Mangrove(n, 4) end, "Plant" },
	{ "Mangrove2", function(n) return G.Mangrove(n, 9) end, "Plant" },
	{ "Willow", function(n) return G.Willow(n, 6) end, "Plant" },
	{ "Snag", function(n) return G.Snag(n, 16, 4) end, "Plant" },
	{ "SnagTall", function(n) return G.Snag(n, 24, 7) end, "Plant" },
	{ "Reeds", function(n) return G.Reeds(n, 3, 2) end, "Plant" },
	{ "ReedsTall", function(n) return G.Reeds(n, 8, 3) end, "Plant" },
	{ "LilyPads", function(n) return G.LilyPads(n, 4) end, "Plant" },
	{ "Fern", function(n) return G.Fern(n, 3, 1) end, "Plant" },
	{ "FernLarge", function(n) return G.Fern(n, 7, 1.5) end, "Plant" },
	{ "Tuft", function(n) return G.Tuft(n, 2) end, "Ground" },
	{ "Hummock", function(n) return G.Hummock(n, 3) end, "Ground" },
	{ "GlowShrooms", function(n) return G.GlowShrooms(n, 3, P.capLime, P.lime, 4) end, "Shroom" },
	{ "GlowShroomsViolet", function(n) return G.GlowShrooms(n, 5, P.capViolet, P.violet, 4) end, "Shroom" },
	{ "GlowShroomsTeal", function(n) return G.GlowShrooms(n, 8, P.capTeal, P.teal, 3) end, "Shroom" },
	{ "GiantShroom", function(n) return G.GiantShroom(n, 18, 3, P.capViolet, P.violet) end, "Shroom" },
	{ "GiantShroomLime", function(n) return G.GiantShroom(n, 14, 5, P.capLime, P.lime) end, "Shroom" },
	{ "GiantShroomTeal", function(n) return G.GiantShroom(n, 22, 7, P.capTeal, P.teal) end, "Shroom" },
	{ "ShroomKing", function(n) return G.GiantShroom(n, 40, 11, P.capViolet, P.violet) end, "Landmark" },
	{ "Log", function(n) return G.Log(n, 3) end, "Ground" },
	{ "Stump", function(n) return G.Stump(n, 3) end, "Ground" },
	{ "BogBubbles", function(n) return G.BogBubbles(n) end, "Ground" },
	{ "Fireflies", function(n) return G.Fireflies(n) end, "Ground" },
	{ "RockSmall", function(n) return G.Rock(n, 0.7, 4) end, "Rock" },
	{ "RockMedium", function(n) return G.Rock(n, 1.2, 6) end, "Rock" },
	{ "RockLarge", function(n) return G.Rock(n, 2.2, 12) end, "Rock" },
	{ "Column", function(n) return G.Column(n, 3) end, "Rock" },
	{ "Column2", function(n) return G.Column(n, 8) end, "Rock" },
	{ "Bank", function(n) return G.Bank(n, 3) end, "Edge" },
	{ "Bank2", function(n) return G.Bank(n, 8) end, "Edge" },
	{ "GiantTree", function(n) return G.GiantTree(n, 5) end, "Edge" },
	{ "Fence", function(n) return G.Fence(n) end, "Fence" },
	{ "LowWall", function(n) return G.LowWall(n, 3) end, "Fence" },
	{ "Planter", function(n) return G.Planter(n, 4) end, "Fence" },
	{ "Totem", function(n) return G.Totem(n, 3) end, "Light" },
	{ "LanternPost", function(n) return G.LanternPost(n) end, "Light" },
	{ "Brazier", function(n) return G.Brazier(n) end, "Light" },
	{ "Shelter", function(n) return G.Shelter(n, 3, P.red) end, "Shelter" },
	{ "ShelterPurple", function(n) return G.Shelter(n, 7, P.purple) end, "Shelter" },
	{ "StiltHouse", function(n) return G.StiltHouse(n, 3, 10, 8, P.tin, P.red, SM) end, "Village" },
	{ "StiltHouseThatch", function(n) return G.StiltHouse(n, 5, 9, 7, P.thatch, P.purple, M.Fabric) end, "Village" },
	{ "StiltHouseLarge", function(n) return G.StiltHouse(n, 9, 14, 10, P.rust, rgb(52, 96, 92), SM) end, "Village" },
	{ "LanternTower", function(n) return G.LanternTower(n, 4) end, "Village" },
	{ "Boardwalk", function(n) return G.Boardwalk(n, 16) end, "Village" },
	{ "BoardwalkShort", function(n) return G.Boardwalk(n, 8) end, "Village" },
	{ "Boat", function(n) return G.Boat(n, 3) end, "Village" },
	{ "NetRack", function(n) return G.NetRack(n) end, "Village" },
	{ "Crate", function(n) return G.Crate(n) end, "Prop" },
	{ "Barrel", function(n) return G.Barrel(n) end, "Prop" },
	{ "Signpost", function(n) return G.Signpost(n) end, "Prop" },
	{ "Cauldron", function(n) return G.Cauldron(n) end, "Prop" },
	{ "WitchHut", function(n) return G.WitchHut(n, 4) end, "Landmark" },
	{ "SunkenTemple", function(n) return G.SunkenTemple(n, 5) end, "Landmark" },
	{ "FrogIdol", function(n) return G.FrogIdol(n, 3) end, "Landmark" },
}

function G.Build()
	local root = SS:FindFirstChild("ArtKit") or Instance.new("Folder")
	root.Name = "ArtKit"
	root.Parent = SS
	local old = root:FindFirstChild("Swamp")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Swamp"
	for _, d in ipairs(G.Defs) do
		local m = d[2](d[1])
		m:SetAttribute("Group", d[3])
		m.Parent = f
	end
	f.Parent = root
	return f
end

-- (re)builds only the named kit models in place; models already placed in the map are separate clones
function G.BuildOnly(names)
	local f = SS.ArtKit.Swamp
	for _, d in ipairs(G.Defs) do
		if table.find(names, d[1]) then
			local old = f:FindFirstChild(d[1])
			if old then old:Destroy() end
			local m = d[2](d[1])
			m:SetAttribute("Group", d[3])
			m.Parent = f
		end
	end
end

-- lays the kit out in rows on a mud slab far from the map (only one group when given; gap = extra spacing)
function G.Preview(origin, group, gap)
	gap = gap or 6
	origin = origin or Vector3.new(0, 300, 4000)
	local old = workspace:FindFirstChild("ArtKitPreview")
	if old then old:Destroy() end
	local pv = Instance.new("Model")
	pv.Name = "ArtKitPreview"
	local f = SS.ArtKit.Swamp
	part(pv, "Ground", CFrame.new(origin - Vector3.new(0, 1, 0)), Vector3.new(460, 2, 360), P.mud, SM)
	local x, z = -200, -150
	local rowH = 0
	for _, d in ipairs(G.Defs) do
		if d[1] ~= "GiantTree" and (not group or d[3] == group) then
			local m = f[d[1]]
			local r = m:GetAttribute("Radius")
			local w = math.max(r * 2 + gap, 10)
			if x + w > 220 then x = -200 z += rowH + gap rowH = 0 end
			local c = m:Clone()
			c:PivotTo(CFrame.new(origin + Vector3.new(x + w / 2, 0, z + w / 2)))
			c.Parent = pv
			x += w
			rowH = math.max(rowH, w)
		end
	end
	pv.Parent = workspace
	return pv
end

return G
