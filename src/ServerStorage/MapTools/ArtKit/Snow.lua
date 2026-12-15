-- ArtKit.Snow (edit-time builder): builds the Snow asset kit into ServerStorage.ArtKit.Snow.
-- Every model: PrimaryPart "Base" (invisible) at the ground centre, attributes Kit = "Snow",
-- Radius (footprint, studs) and Solid (true = has collidable parts; keep it out of lanes and the build area).
-- Shelters (warming hut) carry Shade = true and keep their roof queryable, so ShelterService's upward ray finds
-- them (Frost thaws there).
-- Style: docs/art-direction.md (chunky faceted low-poly, bevel caps, Snow palette: cold blue vs ember glow);
-- plan docs/design-review/snow-arena/PLAN.md. Snow lies as soft white caps on every top face.
--   require(fresh clone).Build()            -> folder (rebuilds every model)
--   require(fresh clone).BuildOnly(names)   -> rebuilds some
--   require(fresh clone).Preview(origin)    -> preview model laid out in rows (delete after review)
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic
-- stone is SmoothPlastic like the Desert kit: textured Slate reads as a realistic noise next to stylized props
local STONE = SM

local P = {
	snow = rgb(242, 246, 255), snowShade = rgb(214, 226, 248), snowDeep = rgb(186, 202, 236),
	ice = rgb(159, 214, 255), iceLight = rgb(216, 242, 255), iceDeep = rgb(92, 164, 226), crystal = rgb(132, 212, 255),
	rock = rgb(104, 108, 124), rockDark = rgb(74, 78, 92), rockLight = rgb(140, 146, 164),
	pine = { rgb(30, 62, 56), rgb(38, 76, 66), rgb(48, 90, 76), rgb(60, 104, 86), rgb(72, 116, 96) },
	juniper = { rgb(38, 74, 64), rgb(50, 90, 74), rgb(68, 108, 86) },
	wood = rgb(107, 74, 58), woodDark = rgb(76, 52, 42), woodLight = rgb(146, 106, 80),
	log = rgb(128, 90, 66), logEnd = rgb(204, 168, 124), bark = rgb(88, 68, 60), birch = rgb(228, 226, 220),
	red = rgb(178, 56, 48), redDark = rgb(128, 40, 36), cream = rgb(238, 228, 208), blue = rgb(52, 86, 144),
	iron = rgb(46, 46, 54), brass = rgb(198, 148, 72), gold = rgb(224, 176, 78),
	fire = rgb(255, 138, 60), fireHot = rgb(255, 214, 120), light = rgb(255, 184, 112), window = rgb(255, 196, 116),
	rune = rgb(120, 222, 255), berry = rgb(214, 40, 58), tuft = rgb(206, 172, 104), tuftDark = rgb(164, 130, 78),
	water = rgb(40, 74, 118),
}
local TINT = rgb(236, 244, 255)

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
-- cylinder lying along cf's X axis (logs, rails)
local function logX(m, name, cf, len, d, col, mat)
	return part(m, name, cf, Vector3.new(len, d, d), col, mat or M.Wood, Enum.PartType.Cylinder)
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
-- octagonal prism, w across the flats (union of four bands at 0/45/90/135 degrees); capCol adds an inset cap
local OCT = math.tan(math.rad(22.5)) * 2
local function octo(m, name, cf, w, h, col, mat, capCol)
	if typeof(mat) == "Color3" then mat, capCol = capCol, mat end
	for i = 0, 3 do
		part(m, name, cf * CFrame.Angles(0, math.rad(45 * i), 0), Vector3.new(w, h, w * OCT + 0.02), col, mat or STONE)
	end
	if capCol then
		local t = math.clamp(w * 0.06, 0.12, 0.45)
		local wi = w * 0.8
		for i = 0, 3 do
			part(m, name .. "Cap", cf * CFrame.new(0, h / 2 + t / 2, 0) * CFrame.Angles(0, math.rad(45 * i), 0), Vector3.new(wi, t, wi * OCT + 0.02), capCol, mat or STONE)
		end
	end
end
-- slab whose centre line runs from a to b (model space), w across, t thick, its bottom face on the line
local function slab(m, name, a, b, w, t, col, mat)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(m, name, cf * CFrame.new(0, t / 2, 0), Vector3.new(w, t, (a - b).Magnitude), col, mat), cf
end
-- soft snow cap on a top face: a slightly overhanging slab and a pillow on it (cf = centre of the top face)
local function snowCap(m, cf, w, d, t, col)
	t = t or 0.5
	col = col or P.snow
	part(m, "Snow", cf * CFrame.new(0, t * 0.3, 0), Vector3.new(w + 0.25, t * 0.6, d + 0.25), col, SM)
	blob(m, "Snow", cf * CFrame.new(0, t * 0.62, 0), Vector3.new(w * 0.94, t * 1.1, d * 0.94), col, SM)
end
-- a row of icicles hanging under cf (centre of the edge), spread over w along cf's X
-- (each icicle is one CornerWedgePart turned point-down: a spike for one part instead of a 4-part pyramid)
local function icicles(m, cf, w, n, len, seed)
	local rng = Random.new(seed or 1)
	for i = 1, n do
		local x = -w / 2 + w * (i - 0.5) / n + rng:NextNumber(-0.15, 0.15)
		local l = len * rng:NextNumber(0.45, 1.1)
		local k = math.clamp(l * 0.3, 0.25, 0.9)
		local c = Instance.new("CornerWedgePart")
		c.Name = "Icicle"
		c.Anchored = true
		c.Size = Vector3.new(k, l, k)
		c.CFrame = cf * CFrame.new(x, -l / 2, 0) * CFrame.Angles(math.pi, rng:NextNumber(0, 1.5), 0)
		c.Color = P.iceLight
		c.Material = SM
		c.Parent = m
	end
end
-- a one-part spike standing along cf's up axis (a CornerWedgePart: its apex sits over one corner, which reads as a
-- crystal facet), k wide, h tall, base centre at cf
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
	m:SetAttribute("Kit", "Snow")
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
local function fire(m, cf, scale, range, brightness)
	scale = scale or 1
	cyl(m, "Coals", cf * CFrame.new(0, 0.1 * scale, 0), 0.25 * scale, 1.9 * scale, rgb(200, 60, 24), M.Neon)
	pyramid(m, "Flame", cf * CFrame.Angles(0, 0.3, 0), 1.3 * scale, 2.2 * scale, rgb(255, 92, 30), M.Neon)
	pyramid(m, "Flame", cf * CFrame.new(0.35 * scale, 0, 0.25 * scale) * CFrame.Angles(0, 1.1, 0), 0.8 * scale, 1.5 * scale, rgb(255, 120, 40), M.Neon)
	pyramid(m, "Flame", cf * CFrame.new(-0.3 * scale, 0, -0.2 * scale) * CFrame.Angles(0, 0.5, 0), 0.7 * scale, 1.3 * scale, rgb(255, 110, 36), M.Neon)
	pyramid(m, "Flame", cf * CFrame.new(-0.05 * scale, 0.1 * scale, 0) * CFrame.Angles(0, 0.9, 0), 0.6 * scale, 1.2 * scale, P.fireHot, M.Neon)
	local core = tiny(part(m, "FireCore", cf * CFrame.new(0, 1.0 * scale, 0), Vector3.new(0.4, 0.4, 0.4), P.fireHot, M.Neon))
	core.Transparency = 1
	Kit.light(core, P.light, range or 20, brightness or 1.6, false).Name = "FireLight"
	return core
end
local function embers(parent, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Embers"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = rate or 6
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(15, 15)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
	e.Color = ColorSequence.new(rgb(255, 190, 90))
	e.Parent = parent
	return e
end
-- slow chimney smoke from an invisible emitter part at pos
local function smoke(m, pos, rate)
	local p = tiny(part(m, "SmokeSource", CFrame.new(pos), Vector3.new(0.6, 0.4, 0.6), P.snowShade, SM))
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Name = "Smoke"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = rate or 2.5
	e.Lifetime = NumberRange.new(4, 6)
	e.Speed = NumberRange.new(2, 3.2)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Acceleration = Vector3.new(1, 0.3, 0.4)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(rgb(208, 212, 226))
	e.Parent = p
	return e
end
-- shingled gable roof over a w x d box whose walls end at wallH; ridge along Z (ridgeZ) or X.
-- Gable triangles fill the end walls, snow lies thick on both slopes, icicles hang at the eaves.
-- Returns the ridge height.
local function roof(m, w, d, wallH, gh, ridgeZ, wallCol, roofCol, oh, seed, snowT)
	oh = oh or 1.2
	snowT = snowT or 0.9
	local span = ridgeZ and w or d        -- across the slopes
	local len = ridgeZ and d or w         -- along the ridge
	local yr = wallH + gh
	for _, sd in ipairs({ -1, 1 }) do
		local ridge = Vector3.new(0, yr, 0)
		local wallTop = ridgeZ and Vector3.new(sd * span / 2, wallH, 0) or Vector3.new(0, wallH, sd * span / 2)
		local dir = (wallTop - ridge).Unit
		local eave = wallTop + dir * oh
		local a, b = ridge, eave
		-- a slab along the slope: lookAt runs it along a->b, its width across must be the ridge length
		local _, cf = slab(m, "Roof", a, b, len + oh * 2, 0.5, roofCol, M.WoodPlanks)
		local n = cf.UpVector
		slab(m, "RoofSnow", a + n * 0.5, eave + n * 0.5 + dir * 0.35, len + oh * 2 + 0.3, snowT, P.snow, SM)
		-- shingle rows (darker strips under the snow edge, seen at the eave)
		tiny(part(m, "Fascia", CFrame.lookAt(eave + n * 0.1, eave + n * 0.1 + dir) * CFrame.new(0, 0, 0.15), Vector3.new(len + oh * 2, 0.7, 0.3), roofCol:Lerp(P.woodDark, 0.5), M.Wood))
		icicles(m, (ridgeZ and CFrame.new(eave) * CFrame.Angles(0, math.rad(90), 0) or CFrame.new(eave)) * CFrame.new(0, -0.1, 0), len + oh * 1.6, math.max(3, math.floor(len * 0.55)), 1.8, (seed or 1) + sd)
	end
	-- ridge cap of snow
	part(m, "RoofSnow", CFrame.new(0, yr + 0.75, 0) * (ridgeZ and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()), Vector3.new(len + oh * 2 + 0.3, 0.9, 0.9), P.snow, SM, Enum.PartType.Cylinder)
	-- gable triangles: WedgePart is tall at local +Z
	for _, e in ipairs({ -1, 1 }) do
		for _, half in ipairs({ -1, 1 }) do
			local cf
			if ridgeZ then
				-- end walls at z = e*d/2, triangle in the XY plane; yaw 90 maps local +Z to world +X
				cf = CFrame.new(half * span / 4, wallH + gh / 2, e * len / 2) * CFrame.Angles(0, math.rad(half < 0 and 90 or -90), 0)
			else
				cf = CFrame.new(e * len / 2, wallH + gh / 2, half * span / 4) * CFrame.Angles(0, half < 0 and 0 or math.pi, 0)
			end
			wedge(m, "Gable", cf, Vector3.new(0.6, gh, span / 2), wallCol, M.WoodPlanks)
		end
	end
	return yr
end
-- log-cabin walls: a w x d box, horizontal log lines and log ends crossing at the corners
local function logWalls(m, w, d, h, col)
	part(m, "Wall", CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), col, M.Wood)
	local n = math.floor(h / 1.15)
	for i = 1, n - 1, 2 do
		local y = i * h / n
		tiny(part(m, "LogLine", CFrame.new(0, y, -d / 2 - 0.04), Vector3.new(w - 0.4, 0.16, 0.1), P.woodDark, SM))
		tiny(part(m, "LogLine", CFrame.new(0, y, d / 2 + 0.04), Vector3.new(w - 0.4, 0.16, 0.1), P.woodDark, SM))
		tiny(part(m, "LogLine", CFrame.new(-w / 2 - 0.04, y, 0), Vector3.new(0.1, 0.16, d - 0.4), P.woodDark, SM))
		tiny(part(m, "LogLine", CFrame.new(w / 2 + 0.04, y, 0), Vector3.new(0.1, 0.16, d - 0.4), P.woodDark, SM))
	end
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		for i = 0, n - 1, 2 do
			local y = (i + 0.5) * h / n
			logX(m, "LogEnd", CFrame.new(c[1] * (w / 2 + 0.2), y, c[2] * (d / 2 - 0.1)) * CFrame.Angles(0, math.rad(90), 0), 1.6, 1.0, P.log)
			logX(m, "LogEnd", CFrame.new(c[1] * (w / 2 - 0.1), y + h / n, c[2] * (d / 2 + 0.2)), 1.6, 1.0, P.log)
		end
	end
	-- stone footing, reaching 3 studs into the ground so a gentle slope never shows a gap
	part(m, "Footing", CFrame.new(0, -1.2, 0), Vector3.new(w + 0.6, 3.9, d + 0.6), P.rock, STONE)
end
-- glowing window on a wall face (cf at the window centre, facing out along -Z)
local function window(m, cf, w, h, lit)
	part(m, "Frame", cf * CFrame.new(0, 0, -0.05), Vector3.new(w + 0.5, h + 0.5, 0.3), P.woodDark, M.Wood)
	local g = part(m, "Glass", cf * CFrame.new(0, 0, -0.18), Vector3.new(w, h, 0.12), P.window, M.Neon)
	tiny(part(m, "Bar", cf * CFrame.new(0, 0, -0.28), Vector3.new(0.16, h, 0.08), P.woodDark, SM))
	tiny(part(m, "Bar", cf * CFrame.new(0, 0, -0.28), Vector3.new(w, 0.16, 0.08), P.woodDark, SM))
	part(m, "Sill", cf * CFrame.new(0, -h / 2 - 0.3, -0.35), Vector3.new(w + 0.8, 0.25, 0.7), P.woodLight, M.Wood)
	tiny(blob(m, "Snow", cf * CFrame.new(0, -h / 2 - 0.08, -0.4), Vector3.new(w + 0.6, 0.35, 0.6), P.snow, SM))
	if lit then Kit.light(g, P.window, 10, 0.8, false).Name = "WindowLight" end
	return g
end
local function drift(m, cf, w, d, h)
	blob(m, "Drift", cf, Vector3.new(w, h or 1.2, d), P.snow, SM)
end

-- ------------------------------------------------------------------ trees and plants
-- pine: tiers of four-sided cones (turned 45 degrees from each other), a snow cone on the upper part of each
-- tier so the dark green shows only in a band under every snow edge
function G.Pine(name, h, seed, cover, tiers)
	local rng = Random.new(seed)
	cover = cover or 0.7
	local s = h / 18
	local m = newModel(name, 3 + h * 0.05, true)
	cyl(m, "Trunk", CFrame.new(0, 1.7 * s, 0), 3.4 * s, 1.3 * s, P.woodDark, M.Wood)
	local y = 2.4 * s
	tiers = tiers or { { 11, 6.6 }, { 8.6, 6 }, { 5.8, 5.4 } }
	for i, t in ipairs(tiers) do
		local yaw = CFrame.Angles(0, math.rad(45 * i + rng:NextNumber(-10, 10)), 0)
		local w, th = t[1] * s, t[2] * s
		pyramid(m, "Tier", CFrame.new(0, y, 0) * yaw, w, th, P.pine[math.min(i, #P.pine)], SM)
		local start = th * (1 - cover)
		pyramid(m, "Snow", CFrame.new(0, y + start, 0) * yaw, w * cover * 1.12, th * cover * 1.03, i == #tiers and P.snow or P.snow:Lerp(P.snowShade, 0.25), SM)
		y += th * 0.56
	end
	return finish(m, { Trunk = true })
end
-- dead snag: a bare grey trunk, a few stubby branches with snow on top
function G.Snag(name, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, true)
	cyl(m, "Trunk", CFrame.new(0, h * 0.45, 0) * CFrame.Angles(math.rad(rng:NextNumber(-4, 4)), 0, math.rad(rng:NextNumber(-4, 4))), h * 0.9, 1.1, P.bark, M.Wood)
	cyl(m, "Trunk", CFrame.new(0.2, h * 0.93, 0) * CFrame.Angles(0, 0, math.rad(-8)), h * 0.16, 0.6, P.bark:Lerp(P.birch, 0.2), M.Wood)
	for i = 1, 5 do
		local y = h * (0.35 + i * 0.1)
		local a = rng:NextNumber(0, 6.28)
		local len = (2.4 - i * 0.25) * rng:NextNumber(0.8, 1.2)
		local dir = Vector3.new(math.cos(a), 0.45, math.sin(a)).Unit
		local from = Vector3.new(0, y, 0)
		local to = from + dir * len
		part(m, "Branch", CFrame.lookAt((from + to) / 2, to), Vector3.new(0.32, 0.32, len), P.bark, M.Wood)
		tiny(part(m, "Snow", CFrame.lookAt((from + to) / 2 + Vector3.new(0, 0.2, 0), to + Vector3.new(0, 0.2, 0)), Vector3.new(0.4, 0.18, len * 0.8), P.snow, SM))
	end
	drift(m, CFrame.new(0, 0.05, 0), 3.6, 3.2, 0.9)
	return finish(m, { Trunk = true })
end
-- rime tree: a bare dark trunk and branches under a frosted crown of pale ice-blue blobs
function G.RimeTree(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, true)
	cyl(m, "Trunk", CFrame.new(0, 3.5, 0), 7, 1.4, P.bark, M.Wood)
	for _, a in ipairs({ 0.4, 2.5, 4.4 }) do
		local from = Vector3.new(0, 5.5, 0)
		local to = from + Vector3.new(math.cos(a) * 2.8, 3, math.sin(a) * 2.8)
		part(m, "Branch", CFrame.lookAt((from + to) / 2, to), Vector3.new(0.6, 0.6, (to - from).Magnitude), P.bark, M.Wood)
	end
	local top = Vector3.new(0, 10.5, 0)
	blob(m, "Crown", CFrame.new(top), Vector3.new(9, 6.5, 9), P.snowShade, SM)
	for i = 1, 5 do
		local a = i * 1.3 + rng:NextNumber(-0.2, 0.2)
		local c = i % 2 == 0 and P.iceLight or P.snow
		blob(m, "Crown", CFrame.new(top + Vector3.new(math.cos(a) * 3.2, rng:NextNumber(-1.2, 1.6), math.sin(a) * 3.2)), Vector3.new(5, 4, 5), c, SM)
	end
	blob(m, "Crown", CFrame.new(top + Vector3.new(0, 2.6, 0)), Vector3.new(5.5, 3.5, 5.5), P.snow, SM)
	drift(m, CFrame.new(0, 0.05, 0), 4, 3.6, 1)
	return finish(m, { Trunk = true })
end
-- juniper: dark blue-green mounds with snow resting on the tops (berries: a few red ones)
local function juniperInto(m, origin, s, seed, berries)
	local rng = Random.new(seed)
	local spots = { { 0, 0, 3.6 }, { 2.2, 0.8, 2.6 }, { -1.9, 1.3, 2.4 }, { 0.6, -1.9, 2.2 } }
	for i, sp in ipairs(spots) do
		local d = sp[3] * s
		local p = origin + Vector3.new(sp[1] * s, d * 0.36, sp[2] * s)
		blob(m, "Leaves", CFrame.new(p), Vector3.new(d, d * 0.8, d), P.juniper[(i % 3) + 1], SM)
		blob(m, "Snow", CFrame.new(p + Vector3.new(rng:NextNumber(-0.2, 0.2) * s, d * 0.3, 0)), Vector3.new(d * 0.7, d * 0.32, d * 0.66), P.snow, SM)
		if berries then
			for _ = 1, 3 do
				local a = rng:NextNumber(0, 6.28)
				tiny(Kit.ball(m, "Berry", p + Vector3.new(math.cos(a) * d * 0.42, rng:NextNumber(-0.1, 0.2) * d, math.sin(a) * d * 0.42), 0.42 * math.max(s, 0.8), P.berry, SM))
			end
		end
	end
end
function G.Juniper(name, seed, berries)
	local m = newModel(name, 3, false)
	juniperInto(m, Vector3.zero, 1, seed, berries)
	return finish(m)
end
-- dry golden grass blades poking out of a small drift (warm colour in the snow)
function G.FrostTuft(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.5, false)
	for _ = 1, 5 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0, 0.7)
		local h = rng:NextNumber(1.2, 2.2)
		tiny(wedge(m, "Blade", CFrame.new(math.cos(a) * r, h / 2, math.sin(a) * r) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-14, 14))), Vector3.new(0.12, h, 0.5), rng:NextNumber() < 0.5 and P.tuft or P.tuftDark, SM))
	end
	tiny(blob(m, "Drift", CFrame.new(0, 0.05, 0), Vector3.new(2.4, 0.6, 2), P.snow, SM))
	return finish(m)
end

-- ------------------------------------------------------------------ ground details
function G.SnowDrift(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, false)
	for i = 1, 3 do
		local x, z = rng:NextNumber(-2.4, 2.4), rng:NextNumber(-1.2, 1.2)
		tiny(blob(m, "Drift", CFrame.new(x, 0.1, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(rng:NextNumber(4, 7), rng:NextNumber(1, 1.8), rng:NextNumber(2.4, 3.6)), i == 1 and P.snow or P.snow:Lerp(P.snowShade, 0.35), SM))
	end
	return finish(m)
end
function G.IceShards(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, false)
	for i = 1, 5 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0, 1.2)
		local h = rng:NextNumber(1, 2.6) * (i == 1 and 1.4 or 1)
		local k = h * 0.36
		local cf = CFrame.new(math.cos(a) * r, -0.2, math.sin(a) * r) * CFrame.Angles(math.rad(rng:NextNumber(-22, 22)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-22, 22)))
		local body = part(m, "Shard", cf * CFrame.new(0, h * 0.3, 0), Vector3.new(k, h * 0.6, k), P.crystal, M.Glass)
		body.Transparency = 0.2
		spike(m, "ShardTip", cf * CFrame.new(0, h * 0.6, 0), k, h * 0.4, P.iceLight, M.Glass)
	end
	tiny(blob(m, "Drift", CFrame.new(0, 0.05, 0), Vector3.new(3, 0.6, 2.6), P.snow, SM))
	return finish(m)
end
function G.Pebbles(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, false)
	for i = 1, 6 do
		local s = rng:NextNumber(0.5, 1.2)
		local p = Vector3.new(rng:NextNumber(-1.8, 1.8), s * 0.25, rng:NextNumber(-1.8, 1.8))
		tiny(part(m, "Pebble", CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), 0), Vector3.new(s, s * 0.6, s * 0.8), P.rock:Lerp(P.rockDark, rng:NextNumber()), STONE))
		if i % 2 == 0 then tiny(blob(m, "Snow", CFrame.new(p + Vector3.new(0, s * 0.3, 0)), Vector3.new(s * 0.8, s * 0.3, s * 0.7), P.snow, SM)) end
	end
	return finish(m)
end
function G.FrozenPuddle(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, false)
	local w, d = rng:NextNumber(6, 8), rng:NextNumber(4, 5.5)
	tiny(blob(m, "Rim", CFrame.new(0, 0.02, 0), Vector3.new(w + 1.4, 0.5, d + 1.2), P.snow, SM))
	local ice = tiny(blob(m, "Ice", CFrame.new(0, 0.12, 0), Vector3.new(w, 0.35, d), P.ice, M.Glass))
	ice.Reflectance = 0.15
	for _ = 1, 3 do
		tiny(part(m, "Crack", CFrame.new(rng:NextNumber(-1.5, 1.5), 0.32, rng:NextNumber(-1, 1)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(rng:NextNumber(1.5, 3), 0.05, 0.08), P.iceLight, SM))
	end
	return finish(m)
end

-- ------------------------------------------------------------------ rocks, cliffs, peaks
-- boulder: overlapping slate blocks at random tilts, a snow pillow on top and a drift on the shady side
function G.Rock(name, s, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.8 * s, true)
	local body = P.rock:Lerp(P.rockDark, rng:NextNumber(0.1, 0.4))
	local function chunk(pos, size, col)
		part(m, "Rock", CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-16, 16)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-16, 16))), size, col, STONE)
	end
	chunk(Vector3.new(0, 1.2, 0) * s, Vector3.new(5, 3.2, 4.2) * s, body)
	chunk(Vector3.new(0.6, 2.3, -0.4) * s, Vector3.new(3.6, 2.4, 3.2) * s, body:Lerp(P.rockLight, 0.3))
	chunk(Vector3.new(-1.9, 0.8, 1.2) * s, Vector3.new(2.6, 2, 2.4) * s, body:Lerp(P.rockDark, 0.3))
	chunk(Vector3.new(2.6, 0.5, 1.6) * s, Vector3.new(1.6, 1.2, 1.5) * s, body:Lerp(P.rockLight, 0.15))
	blob(m, "Snow", CFrame.new(0.5 * s, 3.45 * s, -0.3 * s) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(3.6, 1, 3) * s, P.snow, SM)
	blob(m, "Snow", CFrame.new(-1.7 * s, 1.95 * s, 1.1 * s), Vector3.new(2.2, 0.7, 2) * s, P.snow, SM)
	drift(m, CFrame.new(0.4 * s, 0, 1.9 * s), 5.6 * s, 3.2 * s, 1.5 * s)
	return finish(m, { Rock = true })
end
-- glacier chunk: translucent pale blocks with a snow lid
function G.IceBlock(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, true)
	local blocks = { { 0, 2, 0, 6, 4.2, 5 }, { 2.4, 1.2, 1.6, 3.6, 2.6, 3.4 }, { -2.6, 1.6, -0.8, 3.4, 3.4, 3 } }
	for i, b in ipairs(blocks) do
		local cf = CFrame.new(b[1], b[2], b[3]) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-10, 10)))
		local p = part(m, "Ice", cf, Vector3.new(b[4], b[5], b[6]), i == 1 and P.ice or P.iceLight:Lerp(P.ice, 0.5), M.Glass)
		p.Transparency = 0.12
		p.Reflectance = 0.12
	end
	blob(m, "Snow", CFrame.new(0, 4.2, 0), Vector3.new(5, 1, 4.2), P.snow, SM)
	drift(m, CFrame.new(0, 0, 2.4), 7, 3, 1.4)
	return finish(m, { Ice = true })
end
-- rock spire: stacked octagonal stages leaning a little, each with a snow ledge, a snow cone on top
function G.Spire(name, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5, true)
	rpyramid(m, "Talus", CFrame.Angles(0, rng:NextNumber(0, 1), 0), 13, 12, h * 0.14, P.snowShade, SM)
	local stages = { { 0.3, 8 }, { 0.25, 6.6 }, { 0.22, 5.2 }, { 0.15, 3.8 } }
	local y = 0
	local lean = Vector3.new(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))
	for i, st in ipairs(stages) do
		local sh = h * st[1]
		local c = CFrame.new(lean * i + Vector3.new(0, y + sh / 2, 0)) * CFrame.Angles(math.rad(rng:NextNumber(-3, 3)), rng:NextNumber(0, 1.5), math.rad(rng:NextNumber(-3, 3)))
		octo(m, "Rock", c, st[2], sh + 0.15, i % 2 == 0 and P.rock or P.rockDark:Lerp(P.rock, 0.5), STONE, P.snow)
		y += sh
	end
	pyramid(m, "Rock", CFrame.new(lean * #stages + Vector3.new(0, y, 0)), 3.6, h * 0.12, P.rockDark, STONE)
	pyramid(m, "Snow", CFrame.new(lean * #stages + Vector3.new(0, y + h * 0.04, 0)), 2.6, h * 0.09, P.snow, SM)
	return finish(m, { Rock = true })
end
-- crag (edge piece in front of the terrain mountains): three steep faceted rock pyramids of different heights,
-- turned against each other, each with a snow cap over its upper part
function G.Crag(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 30, true)
	local spec = { { 0, 0, 40, 74 }, { -21, 7, 30, 50 }, { 19, 5, 27, 42 } }
	for i, c in ipairs(spec) do
		local w, h = c[3] * rng:NextNumber(0.9, 1.1), c[4] * rng:NextNumber(0.85, 1.15)
		local cf = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
		pyramid(m, "Rock", cf, w, h, i == 1 and P.rock or P.rockDark:Lerp(P.rock, 0.4), STONE)
		local f = 0.42
		pyramid(m, "Snow", cf * CFrame.new(0, h * (1 - f) - 0.4, 0), w * f * 1.06, h * f * 1.03, P.snow, SM)
	end
	return finish(m, { Rock = true })
end
-- far peak (backdrop beyond the map edge): a huge faceted mountain with a deep snow cap and a shoulder peak
function G.Peak(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 95, false)
	local w, h = 200, 190
	local rot = CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
	pyramid(m, "Peak", rot, w, h, P.rock, STONE)
	local f = 0.48
	pyramid(m, "Snow", rot * CFrame.new(0, h * (1 - f) - 0.8, 0), w * f * 1.05, h * f * 1.02, P.snow, SM)
	local side = rot * CFrame.new(rng:NextNumber(60, 75), 0, rng:NextNumber(20, 40)) * CFrame.Angles(0, math.rad(30), 0)
	pyramid(m, "Peak", side, w * 0.66, h * 0.62, P.rock:Lerp(P.rockDark, 0.4), STONE)
	pyramid(m, "Snow", side * CFrame.new(0, h * 0.62 * 0.6 - 0.6, 0), w * 0.66 * 0.42, h * 0.62 * 0.41, P.snow, SM)
	pyramid(m, "Foothill", rot * CFrame.new(-24, 0, -12) * CFrame.Angles(0, math.rad(20), 0), w * 1.15, h * 0.3, P.snowShade, SM)
	return finish(m)
end

-- ------------------------------------------------------------------ crystals
-- one crystal: a long glassy prism with a pointed tip and a faint glowing core, standing along cf's up axis
local function crystal(m, cf, k, h, glow)
	local body = part(m, "Crystal", cf * CFrame.new(0, h * 0.36, 0), Vector3.new(k, h * 0.72, k * 0.86), P.crystal, M.Glass)
	body.Transparency = 0.18
	body.Reflectance = 0.1
	spike(m, "CrystalTip", cf * CFrame.new(0, h * 0.72, 0), k, h * 0.28, P.iceLight, M.Glass)
	if glow then
		local core = part(m, "Core", cf * CFrame.new(0, h * 0.4, 0), Vector3.new(k * 0.32, h * 0.62, k * 0.3), P.rune, M.Neon)
		core.Transparency = 0.35
	end
end
-- crystal cluster: 5-7 prisms leaning out from a snowy rock, cyan light for the big one
function G.Crystals(name, s, seed, lit)
	local rng = Random.new(seed)
	local m = newModel(name, 3 * s, true)
	part(m, "Rock", CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(0.2, 0.6, 0.1), Vector3.new(4, 1.8, 3.6) * s, P.rockDark, STONE)
	local n = rng:NextInteger(5, 7)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local lean = i == 1 and 0 or rng:NextNumber(14, 34)
		local h = (i == 1 and 7.5 or rng:NextNumber(3, 6)) * s
		local k = (i == 1 and 1.6 or rng:NextNumber(0.8, 1.3)) * s
		local cf = CFrame.new(math.cos(a) * (i == 1 and 0 or 0.9 * s), 0.4 * s, math.sin(a) * (i == 1 and 0 or 0.9 * s))
			* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-lean)) * CFrame.Angles(0, rng:NextNumber(0, 1), 0)
		crystal(m, cf, k, h, i <= 2)
	end
	drift(m, CFrame.new(0, 0, 0), 5.5 * s, 5 * s, 1.1 * s)
	if lit then
		local g = tiny(part(m, "Glow", CFrame.new(0, 3 * s, 0), Vector3.new(0.4, 0.4, 0.4), P.rune, M.Neon))
		g.Transparency = 1
		Kit.light(g, P.rune, 14 + 4 * s, 1.1, false).Name = "CrystalLight"
	end
	return finish(m, { Rock = true, Crystal = true })
end

-- ------------------------------------------------------------------ fences, walls, planters
-- log fence section, 8 studs between posts (name "Fence": ArtKit.Place.settleFences tilts it onto slopes)
function G.Fence(name)
	local m = newModel(name, 4.5, true)
	for _, x in ipairs({ -4, 4 }) do
		cyl(m, "Post", CFrame.new(x, 1.8, 0) * CFrame.Angles(0, 0, math.rad(x > 0 and 3 or -2)), 3.6, 0.8, P.wood, M.Wood)
		tiny(blob(m, "Snow", CFrame.new(x, 3.72, 0), Vector3.new(0.95, 0.45, 0.95), P.snow, SM))
	end
	for _, y in ipairs({ 1.4, 2.8 }) do
		logX(m, "Rail", CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(y > 2 and 1.5 or -1)), 8.8, 0.5, P.log)
		tiny(part(m, "Snow", CFrame.new(0, y + 0.32, 0), Vector3.new(7.4, 0.22, 0.42), P.snow, SM))
	end
	return finish(m, { Post = true, Rail = true })
end
-- dry-stone wall with a snow cap and a few icicles
function G.LowWall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5.5, true)
	bevel(m, "Wall", CFrame.new(0, 0.6, 0), Vector3.new(10.4, 1.2, 2.6), P.rockDark, STONE, P.rock)
	for i = 0, 3 do
		local x = -3.9 + i * 2.6 + rng:NextNumber(-0.2, 0.2)
		bevel(m, "Wall", CFrame.new(x, 1.75, rng:NextNumber(-0.1, 0.1)) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0), Vector3.new(2.5, 1.1, 2.2), P.rock:Lerp(P.rockLight, rng:NextNumber(0, 0.4)), STONE)
	end
	snowCap(m, CFrame.new(0, 2.35, 0), 9.6, 2.1, 0.7)
	icicles(m, CFrame.new(0, 2.25, -1.2), 8, 3, 1.2, seed)
	drift(m, CFrame.new(rng:NextNumber(-2, 1), 0.1, -1.6), 6.5, 2.4, 1.4)
	return finish(m, { Wall = true })
end
-- stone planter with a little snowy juniper
function G.Planter(name, seed)
	local m = newModel(name, 3, true)
	bevel(m, "Box", CFrame.new(0, 1.1, 0), Vector3.new(4.8, 2.2, 4.8), P.rock, STONE, P.rockLight)
	part(m, "Box", CFrame.new(0, 1.9, 0), Vector3.new(5.2, 0.5, 5.2), P.rockDark, STONE)
	for _, c in ipairs({ { 1, 1 }, { -1, -1 }, { 1, -1 } }) do
		tiny(blob(m, "Snow", CFrame.new(c[1] * 2.1, 2.25, c[2] * 2.1), Vector3.new(1.6, 0.5, 1.6), P.snow, SM))
	end
	juniperInto(m, Vector3.new(0, 2.15, 0), 0.62, seed, false)
	return finish(m, { Box = true })
end

-- ------------------------------------------------------------------ lights
-- stone gate pillar with a fire bowl on top (frames the road mouths at the base)
function G.GatePillar(name)
	local m = newModel(name, 2.4, true)
	bevel(m, "Plinth", CFrame.new(0, 0.8, 0), Vector3.new(4.8, 1.6, 4.8), P.rockDark, STONE, P.rock)
	snowCap(m, CFrame.new(0, 1.75, 0), 4.2, 4.2, 0.4)
	bevel(m, "Plinth", CFrame.new(0, 2.3, 0), Vector3.new(4, 0.8, 4), P.rock, STONE, P.rockLight)
	part(m, "Shaft", CFrame.new(0, 5.8, 0), Vector3.new(3.2, 6.4, 3.2), P.rock, STONE)
	part(m, "Shaft", CFrame.new(0, 10.6, 0), Vector3.new(2.8, 3.2, 2.8), P.rockLight, STONE)
	part(m, "Band", CFrame.new(0, 9.15, 0), Vector3.new(3.4, 0.6, 3.4), P.blue, STONE)
	for i = 0, 3 do
		local f = CFrame.Angles(0, math.rad(90 * i), 0)
		tiny(part(m, "Rune", f * CFrame.new(0, 5.8, -1.66), Vector3.new(0.3, 2.6, 0.1), P.rune, M.Neon))
		tiny(part(m, "Rune", f * CFrame.new(0, 6.4, -1.66) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.25, 1.4, 0.1), P.rune, M.Neon))
	end
	bevel(m, "Capital", CFrame.new(0, 12.6, 0), Vector3.new(4.2, 0.8, 4.2), P.rockDark, STONE, P.rockLight)
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		tiny(blob(m, "Snow", CFrame.new(c[1] * 1.65, 13.15, c[2] * 1.65), Vector3.new(1.3, 0.55, 1.3), P.snow, SM))
	end
	icicles(m, CFrame.new(0, 12.15, -2.15), 3.6, 4, 1.1, 3)
	cyl(m, "Bowl", CFrame.new(0, 13.5, 0), 1, 3, P.iron, M.Metal)
	cyl(m, "BowlRim", CFrame.new(0, 14.05, 0), 0.25, 3.3, P.brass, M.Metal)
	local core = fire(m, CFrame.new(0, 13.95, 0), 0.85, 16, 1.1)
	embers(core, 5)
	return finish(m, { Plinth = true, Shaft = true, Capital = true })
end
-- wooden post with a little snow-roofed lantern hanging from an arm (road lights)
function G.LanternPost(name)
	local m = newModel(name, 1.2, true)
	bevel(m, "Foot", CFrame.new(0, 0.5, 0), Vector3.new(2, 1, 2), P.rock, STONE)
	part(m, "Post", CFrame.new(0, 6.4, 0), Vector3.new(0.85, 10.8, 0.85), P.wood, M.Wood)
	snowCap(m, CFrame.new(0, 11.8, 0), 0.9, 0.9, 0.35)
	part(m, "Arm", CFrame.new(1.4, 11.2, 0), Vector3.new(3.4, 0.5, 0.5), P.woodLight, M.Wood)
	tiny(part(m, "Snow", CFrame.new(1.5, 11.55, 0), Vector3.new(3, 0.22, 0.45), P.snow, SM))
	part(m, "Brace", CFrame.new(0.85, 10.35, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.9, 0.35, 0.35), P.woodLight, M.Wood)
	tiny(part(m, "Chain", CFrame.new(2.7, 10.6, 0), Vector3.new(0.14, 0.8, 0.14), P.iron, M.Metal))
	octo(m, "Lantern", CFrame.new(2.7, 9.3, 0), 1.3, 1.7, P.iron, M.Metal)
	local glass = part(m, "Glass", CFrame.new(2.7, 9.3, 0), Vector3.new(1.42, 1.0, 0.7), P.fireHot, M.Neon)
	part(m, "Glass", CFrame.new(2.7, 9.3, 0), Vector3.new(0.7, 1.0, 1.42), P.fireHot, M.Neon)
	part(m, "LanternTop", CFrame.new(2.7, 10.2, 0), Vector3.new(1.9, 0.4, 1.9), P.iron, M.Metal)
	tiny(blob(m, "Snow", CFrame.new(2.7, 10.5, 0), Vector3.new(1.7, 0.55, 1.7), P.snow, SM))
	Kit.light(glass, P.light, 16, 1.1, false).Name = "LanternLight"
	return finish(m, { Post = true, Foot = true })
end
-- iron tripod fire bowl
function G.Brazier(name)
	local m = newModel(name, 1.6, true)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		local foot = Vector3.new(math.cos(a) * 1.5, 0, math.sin(a) * 1.5)
		local top = Vector3.new(math.cos(a) * 0.7, 3, math.sin(a) * 0.7)
		part(m, "Leg", CFrame.lookAt((foot + top) / 2, top) * CFrame.Angles(math.rad(90), 0, 0), Vector3.new(0.3, (top - foot).Magnitude, 0.3), P.iron, M.Metal)
	end
	cyl(m, "Bowl", CFrame.new(0, 3.3, 0), 0.9, 2.6, P.iron, M.Metal)
	cyl(m, "BowlRim", CFrame.new(0, 3.8, 0), 0.22, 2.9, P.brass, M.Metal)
	local core = fire(m, CFrame.new(0, 3.65, 0), 0.7, 13, 1)
	embers(core, 5)
	tiny(blob(m, "Drift", CFrame.new(0, 0.05, 0), Vector3.new(3.6, 0.6, 3.2), P.snowShade, SM))
	return finish(m, { Leg = true, Bowl = true })
end
-- campfire: a ring of snowy stones, crossed logs, a fire, embers, a log bench
function G.Campfire(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5, true)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 2.1, 0.35, math.sin(a) * 2.1)
		part(m, "Stone", CFrame.new(p) * CFrame.Angles(0, -a, rng:NextNumber(-0.2, 0.2)), Vector3.new(1.1, 0.8, 1.3), P.rockDark:Lerp(P.rock, rng:NextNumber()), STONE)
		if i % 2 == 0 then tiny(blob(m, "Snow", CFrame.new(p + Vector3.new(0, 0.42, 0)), Vector3.new(0.9, 0.3, 1), P.snow, SM)) end
	end
	for i = 0, 2 do
		logX(m, "Log", CFrame.new(0, 0.45, 0) * CFrame.Angles(0, i * math.pi / 3, math.rad(12)), 3.2, 0.5, P.log)
	end
	local core = fire(m, CFrame.new(0, 0.45, 0), 1, 15, 1.2)
	embers(core, 6)
	logX(m, "Bench", CFrame.new(0, 0.6, 4.2), 5, 1.2, P.log)
	tiny(part(m, "Snow", CFrame.new(-0.8, 1.22, 4.2), Vector3.new(2.6, 0.2, 0.8), P.snow, SM))
	logX(m, "Bench", CFrame.new(-4, 0.6, -1.6) * CFrame.Angles(0, math.rad(70), 0), 4.4, 1.1, P.log)
	return finish(m, { Stone = true, Bench = true })
end

-- ------------------------------------------------------------------ shelter (Shade = true: Frost thaws here)
local SHADE_QUERY = { Roof = true, RoofSnow = true, Ridge = true }
-- warming hut: a steep open A-frame of timber with a thick snow roof, benches inside and a stove fire
function G.WarmingHut(name, seed, banner)
	local m = newModel(name, 8, true)
	local w, d, wallH, gh = 13, 12, 3.2, 6.4
	for _, x in ipairs({ -w / 2, w / 2 }) do
		for _, z in ipairs({ -d / 2, d / 2 }) do
			bevel(m, "Plinth", CFrame.new(x, -0.6, z), Vector3.new(1.6, 2.8, 1.6), P.rockDark, STONE)
			part(m, "Post", CFrame.new(x, wallH / 2 + 0.4, z), Vector3.new(0.9, wallH, 0.9), P.wood, M.Wood)
		end
		part(m, "Beam", CFrame.new(x, wallH + 0.2, 0), Vector3.new(0.7, 0.6, d + 1), P.woodDark, M.Wood)
	end
	-- A-frame trusses at the open ends
	for _, z in ipairs({ -d / 2, d / 2 }) do
		for _, sx in ipairs({ -1, 1 }) do
			local a = Vector3.new(sx * w / 2, wallH, z)
			local b = Vector3.new(0, wallH + gh, z)
			part(m, "Truss", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.6, 0.6, (a - b).Magnitude), P.woodDark, M.Wood)
		end
		part(m, "Truss", CFrame.new(0, wallH + gh * 0.45, z), Vector3.new(w * 0.5, 0.5, 0.5), P.woodDark, M.Wood)
	end
	logX(m, "Ridge", CFrame.new(0, wallH + gh + 0.1, 0) * CFrame.Angles(0, math.rad(90), 0), d + 2.6, 0.8, P.woodDark)
	-- roof with no gable walls (open ends): slopes only
	local yr = wallH + gh
	for _, sd in ipairs({ -1, 1 }) do
		local ridge = Vector3.new(0, yr, 0)
		local wallTop = Vector3.new(sd * w / 2, wallH, 0)
		local dir = (wallTop - ridge).Unit
		local eave = wallTop + dir * 1.4
		local _, cf = slab(m, "Roof", ridge, eave, d + 2.4, 0.5, P.woodLight, M.WoodPlanks)
		local n = cf.UpVector
		slab(m, "RoofSnow", ridge + n * 0.5, eave + n * 0.5 + dir * 0.4, d + 2.8, 1.1, P.snow, SM)
		icicles(m, CFrame.new(eave) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, -0.1, 0), d + 2, 11, 2, seed + sd)
	end
	part(m, "RoofSnow", CFrame.new(0, yr + 0.95, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(d + 3, 1.1, 1.1), P.snow, SM, Enum.PartType.Cylinder)
	-- floor boards, benches along the sides, a stove fire in a stone box at the back
	part(m, "Floor", CFrame.new(0, 0.25, 0), Vector3.new(w - 1, 0.5, d - 0.6), P.woodLight, M.WoodPlanks)
	part(m, "Footing", CFrame.new(0, -1.5, 0), Vector3.new(w - 1.4, 3, d - 1), P.rockDark, STONE)
	for _, sx in ipairs({ -1, 1 }) do
		part(m, "Bench", CFrame.new(sx * (w / 2 - 1.4), 1.4, -0.5), Vector3.new(1.4, 0.4, d - 4), P.wood, M.WoodPlanks)
		for _, z in ipairs({ -d / 2 + 2.6, d / 2 - 3.4 }) do
			part(m, "BenchLeg", CFrame.new(sx * (w / 2 - 1.4), 0.9, z), Vector3.new(1, 0.8, 0.4), P.woodDark, M.Wood)
		end
		blob(m, "Fur", CFrame.new(sx * (w / 2 - 1.4), 1.7, -1.8), Vector3.new(1.6, 0.4, 2.8), P.cream:Lerp(P.wood, 0.25), SM)
	end
	bevel(m, "Stove", CFrame.new(0, 1.3, d / 2 - 1.6), Vector3.new(3.2, 2, 2.4), P.rock, STONE, P.rockLight)
	part(m, "StoveMouth", CFrame.new(0, 1.15, d / 2 - 2.82), Vector3.new(1.8, 1, 0.1), rgb(40, 22, 18), SM)
	local core = fire(m, CFrame.new(0, 2.35, d / 2 - 1.6), 0.7, 14, 1.1)
	embers(core, 4)
	-- a hanging lantern under the ridge
	tiny(part(m, "Chain", CFrame.new(0, yr - 1, -1), Vector3.new(0.14, 2, 0.14), P.iron, M.Metal))
	local lg = part(m, "Lamp", CFrame.new(0, yr - 2.4, -1), Vector3.new(0.9, 1.1, 0.9), P.fireHot, M.Neon)
	Kit.light(lg, P.light, 12, 0.9, false).Name = "LampLight"
	if banner then
		part(m, "Pennant", CFrame.new(0, yr - 0.9, -d / 2 - 0.4), Vector3.new(2, 1.6, 0.12), banner, M.Fabric)
		wedge(m, "Pennant", CFrame.new(0, yr - 2.1, -d / 2 - 0.4) * CFrame.Angles(0, 0, math.pi), Vector3.new(0.12, 0.8, 2), banner, M.Fabric)
	end
	drift(m, CFrame.new(-w / 2 - 1.2, 0.1, 0), 3, d + 1, 1.6)
	drift(m, CFrame.new(w / 2 + 1.2, 0.1, 1), 3, d - 1, 1.4)
	m:SetAttribute("Shade", true)
	return finish(m, { Post = true, Plinth = true, Bench = true, Stove = true }, SHADE_QUERY)
end

-- ------------------------------------------------------------------ village
-- log cabin: footing, log walls, a steep snow roof (gable at the front, -Z), a red door, glowing windows,
-- a stone chimney with smoke, steps and a woodpile
function G.Cabin(name, seed, w, d, doorCol)
	w, d = w or 12, d or 10
	local m = newModel(name, math.max(w, d) * 0.65, true)
	local wallH, gh = 7, 5.6
	logWalls(m, w, d, wallH, P.log)
	local yr = roof(m, w, d, wallH, gh, true, P.log:Lerp(P.wood, 0.3), P.woodDark, 1.3, seed, 1.0)
	-- door and porch
	part(m, "DoorFrame", CFrame.new(0, 2.6, -d / 2 - 0.1), Vector3.new(3.2, 5.2, 0.3), P.woodDark, M.Wood)
	part(m, "Door", CFrame.new(0, 2.45, -d / 2 - 0.22), Vector3.new(2.5, 4.7, 0.2), doorCol or P.red, M.WoodPlanks)
	tiny(Kit.ball(m, "Handle", Vector3.new(0.8, 2.4, -d / 2 - 0.4), 0.3, P.brass, M.Metal))
	part(m, "Step", CFrame.new(0, 0.3, -d / 2 - 1.3), Vector3.new(4.4, 0.6, 2), P.woodLight, M.WoodPlanks)
	tiny(blob(m, "Snow", CFrame.new(1.2, 0.68, -d / 2 - 1.5), Vector3.new(1.8, 0.3, 1.4), P.snow, SM))
	window(m, CFrame.new(0, wallH + gh * 0.36, -d / 2 - 0.3), 1.6, 1.6, true)
	for _, sx in ipairs({ -1, 1 }) do
		window(m, CFrame.new(sx * w * 0.3, 3.8, -d / 2 - 0.05), 1.8, 1.8, false)
		window(m, CFrame.new(sx * (w / 2 + 0.05), 3.8, -d * 0.12) * CFrame.Angles(0, math.rad(sx > 0 and -90 or 90), 0), 2, 1.8, false)
	end
	-- lantern by the door
	tiny(part(m, "Bracket", CFrame.new(1.9, 5.2, -d / 2 - 0.6), Vector3.new(0.2, 0.2, 1), P.iron, M.Metal))
	local lamp = part(m, "Lamp", CFrame.new(1.9, 4.6, -d / 2 - 1.0), Vector3.new(0.7, 0.9, 0.7), P.fireHot, M.Neon)
	Kit.light(lamp, P.light, 10, 0.9, false).Name = "DoorLight"
	-- chimney through the right slope near the back
	local cx, cz = w * 0.28, d * 0.2
	local ch = yr + 2.2
	bevel(m, "Chimney", CFrame.new(cx, ch / 2 + 1.5, cz), Vector3.new(1.9, ch - 3, 1.9), P.rock, STONE, P.rockLight)
	snowCap(m, CFrame.new(cx, ch, cz), 1.9, 1.9, 0.4)
	smoke(m, Vector3.new(cx, ch + 0.8, cz), 2.5)
	-- woodpile against the left wall
	for i = 0, 5 do
		local row, col = math.floor(i / 3), i % 3
		logX(m, "Firewood", CFrame.new(-w / 2 - 1.0, 0.45 + row * 0.8, -1.4 + col * 0.85 + row * 0.42) * CFrame.Angles(0, math.rad(90), 0), 2.4, 0.8, P.log)
	end
	tiny(part(m, "Snow", CFrame.new(-w / 2 - 1.0, 1.75, -0.8), Vector3.new(1.6, 0.3, 2.4), P.snow, SM))
	drift(m, CFrame.new(w / 2 + 1, 0.2, d * 0.2), 3, d * 0.9, 2.2)
	drift(m, CFrame.new(-w * 0.2, 0.2, d / 2 + 1), w * 0.8, 2.6, 2)
	return finish(m, { Wall = true, Footing = true, Chimney = true, Step = true })
end
-- the lodge (hamlet landmark): a long hall, ridge along X, a porch with its own little gable over double doors,
-- carved crossed horns on the gable ends, banners, many windows, a big chimney
function G.Lodge(name, seed)
	local m = newModel(name, 17, true)
	local w, d, wallH, gh = 28, 14, 8.5, 7.5
	logWalls(m, w, d, wallH, P.log)
	local yr = roof(m, w, d, wallH, gh, false, P.log:Lerp(P.wood, 0.3), P.woodDark, 1.5, seed, 1.1)
	-- crossed horns at both gable tops
	for _, e in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local a = Vector3.new(e * (w / 2 + 1.6), yr - 0.6, 0)
			local b = a + Vector3.new(0, 3.2, sz * 2.2)
			part(m, "Horn", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.5, 0.5, (a - b).Magnitude), P.woodDark, M.Wood)
		end
	end
	-- porch: posts, a small gable roof over the double doors
	for _, x in ipairs({ -3.6, 3.6 }) do
		part(m, "PorchPost", CFrame.new(x, 3, -d / 2 - 3.4), Vector3.new(0.8, 6, 0.8), P.wood, M.Wood)
	end
	-- porch roof: two slopes from a ridge above the doors, running out over the posts (4.6 deep)
	local apex = Vector3.new(0, 8.4, -d / 2 - 1.9)
	for _, sx in ipairs({ -1, 1 }) do
		local eave = Vector3.new(sx * 4.8, 6.2, -d / 2 - 1.9)
		local dir = (eave - apex).Unit
		local _, cf = slab(m, "PorchRoof", apex, eave + dir * 0.6, 4.6, 0.4, P.woodDark, M.WoodPlanks)
		local n = cf.UpVector
		slab(m, "RoofSnow", apex + n * 0.4, eave + n * 0.4 + dir * 0.9, 4.8, 0.8, P.snow, SM)
	end
	part(m, "Door", CFrame.new(-1.05, 2.9, -d / 2 - 0.2), Vector3.new(2, 5.4, 0.25), P.red, M.WoodPlanks)
	part(m, "Door", CFrame.new(1.05, 2.9, -d / 2 - 0.2), Vector3.new(2, 5.4, 0.25), P.red, M.WoodPlanks)
	part(m, "DoorFrame", CFrame.new(0, 3, -d / 2 - 0.08), Vector3.new(5, 6.2, 0.2), P.woodDark, M.Wood)
	part(m, "Step", CFrame.new(0, 0.3, -d / 2 - 2.2), Vector3.new(9, 0.6, 4.2), P.woodLight, M.WoodPlanks)
	for _, x in ipairs({ -9, -5.5, 5.5, 9 }) do
		window(m, CFrame.new(x, 4.4, -d / 2 - 0.05), 2, 2.2, x == -5.5 or x == 9)
	end
	window(m, CFrame.new(w / 2 + 0.05, 4.4, 0) * CFrame.Angles(0, math.rad(-90), 0), 2, 2.2, false)
	window(m, CFrame.new(w / 2 + 0.3, wallH + gh * 0.35, 0) * CFrame.Angles(0, math.rad(-90), 0), 1.8, 1.8, false)
	for _, x in ipairs({ -6.6, 6.6 }) do
		part(m, "BannerPole", CFrame.new(x, 6.2, -d / 2 - 0.5), Vector3.new(2.8, 0.2, 0.2), P.woodDark, M.Wood)
		part(m, "Banner", CFrame.new(x, 4.6, -d / 2 - 0.5), Vector3.new(2.2, 3, 0.12), x < 0 and P.blue or P.red, M.Fabric)
		wedge(m, "Banner", CFrame.new(x, 2.7, -d / 2 - 0.5) * CFrame.Angles(0, math.rad(90), math.pi), Vector3.new(0.12, 0.8, 2.2), x < 0 and P.blue or P.red, M.Fabric)
		tiny(part(m, "Emblem", CFrame.new(x, 4.9, -d / 2 - 0.58), Vector3.new(0.8, 0.8, 0.06), P.gold, SM)).Orientation = Vector3.new(0, 0, 45)
	end
	-- big stone chimney on the back slope
	local ch = yr + 3
	bevel(m, "Chimney", CFrame.new(-w * 0.28, ch / 2 + 1, d * 0.22), Vector3.new(2.8, ch - 2, 2.8), P.rock, STONE, P.rockLight)
	snowCap(m, CFrame.new(-w * 0.28, ch, d * 0.22), 2.8, 2.8, 0.5)
	smoke(m, Vector3.new(-w * 0.28, ch + 1, d * 0.22), 3.5)
	local lamp = part(m, "Lamp", CFrame.new(0, 7.6, -d / 2 - 3.4), Vector3.new(0.9, 1.1, 0.9), P.fireHot, M.Neon)
	Kit.light(lamp, P.light, 16, 1.1, true).Name = "PorchLight" -- one of the arena's few shadow lights
	drift(m, CFrame.new(w / 2 + 1.2, 0.2, 0), 3, d, 2.4)
	drift(m, CFrame.new(-w / 2 - 1.2, 0.2, -2), 3, d * 0.8, 2.2)
	return finish(m, { Wall = true, Footing = true, Chimney = true, Step = true, PorchPost = true })
end
-- ice-fishing hut: a little red plank box with a snowy peak roof and a stovepipe; a hole and a stool outside
function G.FishingHut(name, seed, col)
	local m = newModel(name, 4.5, true)
	col = col or P.red
	part(m, "Wall", CFrame.new(0, 2.4, 0), Vector3.new(5.5, 4.8, 5), col, M.WoodPlanks)
	part(m, "Skid", CFrame.new(0, -0.6, 0), Vector3.new(6, 1.6, 5.4), P.woodDark, M.Wood)
	for _, x in ipairs({ -2.6, 2.6 }) do
		tiny(part(m, "Trim", CFrame.new(x, 2.4, -2.55), Vector3.new(0.35, 4.8, 0.12), P.cream, SM))
	end
	part(m, "Door", CFrame.new(-0.9, 1.9, -2.56), Vector3.new(1.6, 3.6, 0.12), col:Lerp(P.woodDark, 0.4), M.WoodPlanks)
	window(m, CFrame.new(1.4, 3, -2.55), 1, 1, true)
	roof(m, 5.5, 5, 4.8, 2.4, true, col, P.woodDark, 0.7, seed, 0.8)
	cyl(m, "Pipe", CFrame.new(1.6, 7.4, 1.2), 2.6, 0.5, P.iron, M.Metal)
	smoke(m, Vector3.new(1.6, 8.9, 1.2), 1.6)
	-- fishing hole, stool, rod
	cyl(m, "Hole", CFrame.new(-2.6, 0.06, -4.6), 0.12, 2.2, P.water, SM)
	tiny(cyl(m, "HoleRim", CFrame.new(-2.6, 0.02, -4.6), 0.15, 2.9, P.snow, SM))
	cyl(m, "Stool", CFrame.new(-0.6, 0.7, -5), 1.4, 1.1, P.woodLight, M.Wood)
	local a, b = Vector3.new(-0.9, 1.2, -4.9), Vector3.new(-2.8, 3.4, -4.4)
	tiny(part(m, "Rod", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.12, 0.12, (a - b).Magnitude), P.woodDark, SM))
	tiny(part(m, "Line", CFrame.new(-2.8, 1.7, -4.4), Vector3.new(0.04, 3.4, 0.04), P.cream, SM))
	drift(m, CFrame.new(2.8, 0.2, 0.5), 2.4, 5, 1.6)
	return finish(m, { Wall = true })
end
-- frozen jetty: planks on posts, snow on the boards, half sunk into the ice
function G.Jetty(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 10, false)
	local len = 20
	for i = 0, 4 do
		local z = -len / 2 + i * len / 4
		for _, x in ipairs({ -1.8, 1.8 }) do
			cyl(m, "Post", CFrame.new(x, 0.8, z), 2.4, 0.6, P.woodDark, M.Wood)
			tiny(blob(m, "Snow", CFrame.new(x, 2.05, z), Vector3.new(0.7, 0.3, 0.7), P.snow, SM))
		end
	end
	for i = 0, 15 do
		local z = -len / 2 + 0.6 + i * (len - 1.2) / 15
		part(m, "Plank", CFrame.new(rng:NextNumber(-0.1, 0.1), 1.6, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-2, 2)), 0), Vector3.new(4.4, 0.25, 1.05), P.woodLight:Lerp(P.wood, rng:NextNumber(0, 0.5)), M.WoodPlanks)
	end
	tiny(part(m, "Snow", CFrame.new(-0.4, 1.83, -2), Vector3.new(2.6, 0.2, len * 0.7), P.snow, SM))
	return finish(m)
end
-- log pile: stacked logs with pale cut ends and a snow blanket
function G.LogPile(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3.2, true)
	local rows = { 4, 3, 2 }
	for r, n in ipairs(rows) do
		for i = 1, n do
			local z = (i - (n + 1) / 2) * 1.05
			local y = 0.5 + (r - 1) * 0.88
			logX(m, "Log", CFrame.new(rng:NextNumber(-0.2, 0.2), y, z), 5, 1, P.log)
			for _, e in ipairs({ -1, 1 }) do
				tiny(cyl(m, "LogEnd", CFrame.new(e * 2.52, y, z) * CFrame.Angles(0, 0, math.rad(90)), 0.06, 0.82, P.logEnd, SM))
			end
		end
	end
	snowCap(m, CFrame.new(0, 2.6, 0), 4.4, 1.8, 0.5)
	return finish(m, { Log = true })
end
-- wooden sled with curled runners and a blanket
function G.Sled(name)
	local m = newModel(name, 2.5, false)
	for _, x in ipairs({ -1.1, 1.1 }) do
		part(m, "Runner", CFrame.new(x, 0.15, 0), Vector3.new(0.25, 0.25, 5), P.iron, M.Metal)
		part(m, "Runner", CFrame.new(x, 0.55, -2.55) * CFrame.Angles(math.rad(-50), 0, 0), Vector3.new(0.25, 0.25, 1.1), P.iron, M.Metal)
		part(m, "Strut", CFrame.new(x, 0.5, -1.2), Vector3.new(0.25, 0.7, 0.25), P.woodDark, M.Wood)
		part(m, "Strut", CFrame.new(x, 0.5, 1.4), Vector3.new(0.25, 0.7, 0.25), P.woodDark, M.Wood)
	end
	part(m, "Deck", CFrame.new(0, 0.95, 0), Vector3.new(2.8, 0.25, 4.6), P.woodLight, M.WoodPlanks)
	part(m, "Blanket", CFrame.new(0, 1.15, 0.6), Vector3.new(2.6, 0.2, 2.6), P.red, M.Fabric)
	tiny(part(m, "Stripe", CFrame.new(0, 1.27, 0.6), Vector3.new(2.62, 0.05, 0.4), P.cream, M.Fabric))
	blob(m, "Bundle", CFrame.new(0, 1.6, -1.2), Vector3.new(2, 1, 1.4), P.cream:Lerp(P.wood, 0.3), M.Fabric)
	return finish(m)
end
function G.Crate(name)
	local m = newModel(name, 1.8, true)
	bevel(m, "Box", CFrame.new(0, 1.3, 0), Vector3.new(2.6, 2.6, 2.6), P.woodLight, M.WoodPlanks, P.woodLight:Lerp(TINT, 0.2))
	for _, z in ipairs({ -1.32, 1.32 }) do
		tiny(part(m, "Slat", CFrame.new(0, 1.3, z) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(3.4, 0.4, 0.1), P.wood, M.Wood))
	end
	snowCap(m, CFrame.new(0, 2.75, 0), 2.4, 2.4, 0.45)
	return finish(m, { Box = true })
end
function G.Barrel(name)
	local m = newModel(name, 1.4, true)
	cyl(m, "Body", CFrame.new(0, 1.4, 0), 2.8, 2.2, P.wood, M.Wood)
	for _, y in ipairs({ 0.5, 2.3 }) do
		tiny(cyl(m, "Hoop", CFrame.new(0, y, 0), 0.25, 2.3, P.iron, M.Metal))
	end
	tiny(cyl(m, "Snow", CFrame.new(0, 2.92, 0), 0.25, 2.1, P.snow, SM))
	tiny(blob(m, "Snow", CFrame.new(0, 3.05, 0), Vector3.new(1.9, 0.4, 1.9), P.snow, SM))
	return finish(m, { Body = true })
end
function G.Signpost(name)
	local m = newModel(name, 1.2, true)
	part(m, "Post", CFrame.new(0, 3.2, 0), Vector3.new(0.6, 6.4, 0.6), P.wood, M.Wood)
	snowCap(m, CFrame.new(0, 6.4, 0), 0.6, 0.6, 0.3)
	for i, d in ipairs({ { 0.4, 5.2, 18 }, { -0.4, 4.1, -24 } }) do
		local cf = CFrame.new(0, d[2], 0) * CFrame.Angles(0, math.rad(d[3]), 0) * CFrame.new(d[1] * 4, 0, 0)
		part(m, "Board", cf, Vector3.new(3.4, 0.8, 0.2), i == 1 and P.woodLight or P.wood, M.WoodPlanks)
		wedge(m, "Board", cf * CFrame.new(d[1] > 0 and 2.05 or -2.05, 0, 0) * CFrame.Angles(0, math.rad(d[1] > 0 and 90 or -90), math.pi / 2), Vector3.new(0.2, 0.7, 0.8), i == 1 and P.woodLight or P.wood, M.WoodPlanks)
		tiny(part(m, "Snow", cf * CFrame.new(0, 0.5, 0), Vector3.new(3, 0.18, 0.25), P.snow, SM))
	end
	drift(m, CFrame.new(0, 0.05, 0), 2.4, 2, 0.9)
	return finish(m, { Post = true })
end
-- well: a stone ring with a little snow roof on two posts and a bucket
function G.Well(name, seed)
	local m = newModel(name, 3.5, true)
	octo(m, "Ring", CFrame.new(0, 0.2, 0), 5, 4.4, P.rock, STONE, P.rockLight)
	tiny(cyl(m, "Water", CFrame.new(0, 2.2, 0), 0.1, 3.6, P.water, SM))
	for _, x in ipairs({ -2.2, 2.2 }) do
		part(m, "Post", CFrame.new(x, 4, 0), Vector3.new(0.5, 5.6, 0.5), P.wood, M.Wood)
	end
	logX(m, "Axle", CFrame.new(0, 5.2, 0), 4.4, 0.45, P.woodDark)
	tiny(part(m, "Rope", CFrame.new(0, 4.1, 0), Vector3.new(0.1, 2.2, 0.1), P.cream, SM))
	cyl(m, "Bucket", CFrame.new(0, 2.8, 0), 0.9, 0.9, P.wood, M.Wood)
	roof(m, 5.4, 3.6, 6.6, 1.6, false, P.woodDark, P.woodDark, 0.6, seed, 0.6)
	return finish(m, { Ring = true, Post = true })
end
function G.Banner(name, col)
	local m = newModel(name, 1, true)
	part(m, "Pole", CFrame.new(0, 4.5, 0), Vector3.new(0.4, 9, 0.4), P.woodDark, M.Wood)
	tiny(Kit.ball(m, "Finial", Vector3.new(0, 9.2, 0), 0.6, P.gold, M.Metal))
	part(m, "Bar", CFrame.new(0.9, 8.4, 0), Vector3.new(2.2, 0.2, 0.2), P.woodDark, M.Wood)
	part(m, "Cloth", CFrame.new(1.1, 6.6, 0), Vector3.new(1.8, 3.4, 0.1), col, M.Fabric)
	wedge(m, "Cloth", CFrame.new(1.1, 4.5, 0) * CFrame.Angles(0, math.rad(90), math.pi), Vector3.new(0.1, 0.8, 1.8), col, M.Fabric)
	tiny(part(m, "Emblem", CFrame.new(1.1, 6.9, -0.08), Vector3.new(0.8, 0.8, 0.05), P.gold, SM)).Orientation = Vector3.new(0, 0, 45)
	tiny(part(m, "Snow", CFrame.new(0.9, 8.58, 0), Vector3.new(2, 0.16, 0.3), P.snow, SM))
	drift(m, CFrame.new(0, 0.05, 0), 2, 1.8, 0.8)
	return finish(m, { Pole = true })
end

-- ------------------------------------------------------------------ landmarks
-- frozen waterfall: two steep snow-capped rock peaks (the crag family) flank a notch; the fall, frozen into bulging
-- pale ice columns, spills from the notch into a frozen pool. Faces -Z (the pool is in front).
function G.FrozenFalls(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 22, true)
	local H = 34
	-- the ledge behind the fall: a block with a snow lid, its front faceted
	part(m, "Rock", CFrame.new(0, H * 0.45, 5), Vector3.new(16, H * 0.9, 10), P.rockDark, STONE)
	part(m, "Rock", CFrame.new(-4, H * 0.3, 0.5) * CFrame.Angles(0, math.rad(12), 0), Vector3.new(7, H * 0.6, 2.4), P.rockDark:Lerp(P.rock, 0.4), STONE)
	rpyramid(m, "Snow", CFrame.new(0, H * 0.9 - 0.3, 5), 16.6, 10.6, 3, P.snow, SM)
	-- the two peaks
	for _, pk in ipairs({ { -13, 4, 24, H * 1.45, 20 }, { 13, 6, 22, H * 1.2, -14 } }) do
		local cf = CFrame.new(pk[1], 0, pk[2]) * CFrame.Angles(0, math.rad(pk[5]), 0)
		pyramid(m, "Rock", cf, pk[3], pk[4], P.rock:Lerp(P.rockDark, 0.3), STONE)
		local f = 0.4
		pyramid(m, "Snow", cf * CFrame.new(0, pk[4] * (1 - f) - 0.4, 0), pk[3] * f * 1.06, pk[4] * f * 1.03, P.snow, SM)
	end
	-- the frozen fall: tall columns bulging forward, lighter towards the front, from the lip down to the pool
	for i = 0, 4 do
		local x = -4 + i * 2 + rng:NextNumber(-0.3, 0.3)
		local top = H * 0.88 - math.abs(i - 2) * 1.6
		local bulge = 1.4 + (2 - math.abs(i - 2)) * 0.7
		local col = (i % 2 == 0) and P.iceLight or P.ice
		local c = part(m, "Ice", CFrame.new(x, top / 2, 0.4 - bulge) * CFrame.Angles(math.rad(-4), 0, math.rad(rng:NextNumber(-2, 2))), Vector3.new(2.4, top, 2.6), col, M.Glass)
		c.Transparency = 0.08
		c.Reflectance = 0.12
		blob(m, "Ice", CFrame.new(x, top * rng:NextNumber(0.25, 0.6), -bulge - 0.8), Vector3.new(2.8, rng:NextNumber(5, 9), 2.4), P.iceLight, SM)
	end
	icicles(m, CFrame.new(0, H * 0.9, -0.4), 12, 7, 4, seed)
	-- pool: a disc of ice with a snow rim and a few ice chunks
	local pool = cyl(m, "Pool", CFrame.new(0, 0.2, -11), 0.4, 22, P.ice, M.Glass)
	pool.Reflectance = 0.2
	tiny(cyl(m, "PoolRim", CFrame.new(0, 0.1, -11), 0.5, 25, P.snowShade, SM))
	for _ = 1, 4 do
		local a = rng:NextNumber(0, 6.28)
		local k = rng:NextNumber(1.6, 3.2)
		local p = part(m, "Chunk", CFrame.new(math.cos(a) * 6, k * 0.3, -11 + math.sin(a) * 6) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)), Vector3.new(k, k * 0.7, k * 0.9), P.iceLight, M.Glass)
		p.Transparency = 0.1
	end
	local g = tiny(part(m, "Glow", CFrame.new(0, 8, -6), Vector3.new(0.4, 0.4, 0.4), P.rune, M.Neon))
	g.Transparency = 1
	Kit.light(g, P.ice, 22, 0.8, false).Name = "IceLight"
	return finish(m, { Rock = true, Ice = true })
end
-- ice spire: a giant crystal on a rock base with a crown of smaller ones, glowing cyan
function G.IceSpire(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 12, true)
	octo(m, "Rock", CFrame.new(0, 2, 0), 16, 4, P.rockDark, STONE, P.snow)
	part(m, "Rock", CFrame.new(3, 3.6, -2) * CFrame.Angles(0.2, 0.5, 0.15), Vector3.new(7, 4, 6), P.rock, STONE)
	crystal(m, CFrame.new(0, 3.5, 0) * CFrame.Angles(math.rad(4), 0.3, math.rad(-3)), 5.6, 38, true)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local h = rng:NextNumber(9, 20)
		local cf = CFrame.new(math.cos(a) * 4.4, 3, math.sin(a) * 4.4) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(16, 34)))
		crystal(m, cf, rng:NextNumber(1.8, 3), h, i % 2 == 0)
	end
	drift(m, CFrame.new(0, 0, 0), 20, 18, 2)
	local g = tiny(part(m, "Glow", CFrame.new(0, 14, 0), Vector3.new(0.4, 0.4, 0.4), P.rune, M.Neon))
	g.Transparency = 1
	Kit.light(g, P.rune, 34, 1.4, true).Name = "SpireLight"
	return finish(m, { Rock = true, Crystal = true })
end
-- rune stone: a tall leaning slab with a glowing carved rune, snow on top
local function runes(m, cf, h, n)
	for i = 0, n - 1 do
		local y = h * (0.25 + i * 0.5 / math.max(1, n - 1))
		tiny(part(m, "Rune", cf * CFrame.new(0, y, 0), Vector3.new(0.3, 1.4, 0.08), P.rune, M.Neon))
		tiny(part(m, "Rune", cf * CFrame.new(0.35, y + 0.3, 0) * CFrame.Angles(0, 0, math.rad(-40)), Vector3.new(0.25, 0.9, 0.08), P.rune, M.Neon))
		tiny(part(m, "Rune", cf * CFrame.new(-0.35, y - 0.25, 0) * CFrame.Angles(0, 0, math.rad(-40)), Vector3.new(0.25, 0.9, 0.08), P.rune, M.Neon))
	end
end
function G.RuneStone(name, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.2, true)
	local lean = CFrame.Angles(math.rad(rng:NextNumber(-5, 5)), rng:NextNumber(-0.2, 0.2), math.rad(rng:NextNumber(-4, 4)))
	local w, d = h * 0.36, h * 0.22
	part(m, "Stone", lean * CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), P.rock, STONE)
	rpyramid(m, "StoneTop", lean * CFrame.new(0, h, 0), w, d, h * 0.12, P.rockLight, STONE)
	rpyramid(m, "Snow", lean * CFrame.new(0, h + 0.2, 0), w * 0.86, d * 0.9, h * 0.1, P.snow, SM)
	runes(m, lean * CFrame.new(0, 0, -d / 2 - 0.03), h, math.max(1, math.floor(h / 5)))
	drift(m, CFrame.new(0, 0.05, 0.4), w * 1.8, d * 2.6, 1)
	return finish(m, { Stone = true })
end
-- monolith (shrine landmark): a huge rune stone on stepped plinths, runes glowing on two faces
function G.Monolith(name, seed)
	local m = newModel(name, 9, true)
	bevel(m, "Plinth", CFrame.new(0, 0.6, 0), Vector3.new(16, 1.2, 16), P.rockDark, STONE, P.rock)
	snowCap(m, CFrame.new(5.5, 1.3, 5.5), 4, 4, 0.5)
	bevel(m, "Plinth", CFrame.new(0, 1.8, 0), Vector3.new(11, 1.2, 11), P.rock, STONE, P.rockLight)
	local h, w, d = 24, 7, 4
	part(m, "Stone", CFrame.new(0, 2.4 + h / 2, 0), Vector3.new(w, h, d), P.rockDark:Lerp(P.rock, 0.5), STONE)
	rpyramid(m, "StoneTop", CFrame.new(0, 2.4 + h, 0), w, d, 3, P.rockLight, STONE)
	rpyramid(m, "Snow", CFrame.new(0, 2.6 + h, 0), w * 0.8, d * 0.86, 2.4, P.snow, SM)
	runes(m, CFrame.new(0, 2.4, -d / 2 - 0.03), h, 5)
	runes(m, CFrame.new(0, 2.4, d / 2 + 0.03) * CFrame.Angles(0, math.pi, 0), h, 5)
	icicles(m, CFrame.new(0, 2.35, -5.6), 9, 6, 0.9, seed)
	local g = tiny(part(m, "Glow", CFrame.new(0, 10, -4), Vector3.new(0.4, 0.4, 0.4), P.rune, M.Neon))
	g.Transparency = 1
	Kit.light(g, P.rune, 24, 1.2, false).Name = "RuneLight"
	return finish(m, { Plinth = true, Stone = true })
end
-- dolmen: two standing stones and a capstone, snow on top
function G.Dolmen(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 6, true)
	for _, x in ipairs({ -3.6, 3.6 }) do
		part(m, "Stone", CFrame.new(x, 4, 0) * CFrame.Angles(0, rng:NextNumber(-0.1, 0.1), math.rad(x > 0 and -3 or 3)), Vector3.new(2.6, 8, 3), P.rock:Lerp(P.rockDark, rng:NextNumber(0, 0.4)), STONE)
	end
	part(m, "Stone", CFrame.new(0, 8.8, 0) * CFrame.Angles(0, 0.06, math.rad(2)), Vector3.new(11, 1.8, 3.8), P.rockDark, STONE)
	snowCap(m, CFrame.new(0, 9.7, 0), 10, 3.4, 0.8)
	icicles(m, CFrame.new(0, 7.9, -1.95), 8, 6, 1.4, seed)
	runes(m, CFrame.new(-3.6, 0, -1.53), 8, 1)
	drift(m, CFrame.new(0, 0.05, 1), 10, 4, 1.2)
	return finish(m, { Stone = true })
end
-- cairn: rounded stones stacked smaller towards the top, snow on the shoulders
function G.Cairn(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, true)
	local y = 0
	for i = 1, 5 do
		local s = 2.8 - i * 0.42
		local h = s * 0.62
		blob(m, "Stone", CFrame.new(rng:NextNumber(-0.15, 0.15), y + h / 2, rng:NextNumber(-0.15, 0.15)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(s, h, s * 0.9), P.rock:Lerp(P.rockDark, rng:NextNumber(0, 0.6)), STONE)
		y += h * 0.82
	end
	blob(m, "Snow", CFrame.new(0, y + 0.1, 0), Vector3.new(1, 0.4, 0.9), P.snow, SM)
	blob(m, "Snow", CFrame.new(0.4, 1.4, 0.3), Vector3.new(1.4, 0.4, 1.2), P.snow, SM)
	drift(m, CFrame.new(0, 0.05, 0), 3.4, 3, 0.8)
	return finish(m, { Stone = true })
end

-- ------------------------------------------------------------------ definitions
G.Defs = {
	{ "PineSmall", function(n) return G.Pine(n, 14, 3, 0.68) end, "Plant" },
	{ "Pine", function(n) return G.Pine(n, 20, 5, 0.66) end, "Plant" },
	{ "PineTall", function(n) return G.Pine(n, 27, 8, 0.62, { { 11, 6 }, { 9.2, 5.4 }, { 7.2, 4.8 }, { 5, 4.2 } }) end, "Plant" },
	{ "PineLight", function(n) return G.Pine(n, 22, 11, 0.42) end, "Plant" },
	{ "Fir", function(n) return G.Pine(n, 32, 13, 0.58, { { 9, 5.4 }, { 7.8, 5 }, { 6.2, 4.6 }, { 4.6, 4.2 }, { 3, 3.8 } }) end, "Plant" },
	{ "PineFar", function(n) return G.Pine(n, 26, 17, 0.6, { { 11.5, 7 }, { 9, 6.4 }, { 6, 5.8 } }) end, "Plant" },
	{ "Snag", function(n) return G.Snag(n, 15, 4) end, "Plant" },
	{ "RimeTree", function(n) return G.RimeTree(n, 6) end, "Plant" },
	{ "Juniper", function(n) return G.Juniper(n, 3) end, "Plant" },
	{ "BerryBush", function(n) return G.Juniper(n, 9, true) end, "Plant" },
	{ "FrostTuft", function(n) return G.FrostTuft(n, 2) end, "Ground" },
	{ "SnowDrift", function(n) return G.SnowDrift(n, 4) end, "Ground" },
	{ "IceShards", function(n) return G.IceShards(n, 5) end, "Ground" },
	{ "Pebbles", function(n) return G.Pebbles(n, 3) end, "Ground" },
	{ "FrozenPuddle", function(n) return G.FrozenPuddle(n, 2) end, "Ground" },
	{ "RockSmall", function(n) return G.Rock(n, 0.7, 4) end, "Rock" },
	{ "RockMedium", function(n) return G.Rock(n, 1.2, 6) end, "Rock" },
	{ "RockLarge", function(n) return G.Rock(n, 2.2, 12) end, "Rock" },
	{ "IceBlock", function(n) return G.IceBlock(n, 3) end, "Rock" },
	{ "Spire", function(n) return G.Spire(n, 22, 3) end, "Rock" },
	{ "SpireTall", function(n) return G.Spire(n, 34, 8) end, "Rock" },
	{ "Crag", function(n) return G.Crag(n, 3) end, "Edge" },
	{ "Crag2", function(n) return G.Crag(n, 8) end, "Edge" },
	{ "Peak", function(n) return G.Peak(n, 5) end, "Edge" },
	{ "Crystals", function(n) return G.Crystals(n, 1, 3, false) end, "Ice" },
	{ "CrystalsLarge", function(n) return G.Crystals(n, 1.8, 7, true) end, "Ice" },
	{ "Fence", function(n) return G.Fence(n) end, "Fence" },
	{ "LowWall", function(n) return G.LowWall(n, 3) end, "Fence" },
	{ "Planter", function(n) return G.Planter(n, 4) end, "Fence" },
	{ "GatePillar", function(n) return G.GatePillar(n) end, "Light" },
	{ "LanternPost", function(n) return G.LanternPost(n) end, "Light" },
	{ "Brazier", function(n) return G.Brazier(n) end, "Light" },
	{ "Campfire", function(n) return G.Campfire(n, 3) end, "Light" },
	{ "WarmingHut", function(n) return G.WarmingHut(n, 3, P.red) end, "Shelter" },
	{ "WarmingHutBlue", function(n) return G.WarmingHut(n, 7, P.blue) end, "Shelter" },
	{ "Cabin", function(n) return G.Cabin(n, 3, 12, 10, P.red) end, "Village" },
	{ "CabinSmall", function(n) return G.Cabin(n, 6, 9, 8, P.blue) end, "Village" },
	{ "Lodge", function(n) return G.Lodge(n, 4) end, "Village" },
	{ "FishingHut", function(n) return G.FishingHut(n, 3, P.red) end, "Village" },
	{ "FishingHutBlue", function(n) return G.FishingHut(n, 5, P.blue) end, "Village" },
	{ "Jetty", function(n) return G.Jetty(n, 3) end, "Village" },
	{ "LogPile", function(n) return G.LogPile(n, 3) end, "Prop" },
	{ "Sled", function(n) return G.Sled(n) end, "Prop" },
	{ "Crate", function(n) return G.Crate(n) end, "Prop" },
	{ "Barrel", function(n) return G.Barrel(n) end, "Prop" },
	{ "Signpost", function(n) return G.Signpost(n) end, "Prop" },
	{ "Well", function(n) return G.Well(n, 3) end, "Prop" },
	{ "BannerRed", function(n) return G.Banner(n, P.red) end, "Prop" },
	{ "BannerBlue", function(n) return G.Banner(n, P.blue) end, "Prop" },
	{ "FrozenFalls", function(n) return G.FrozenFalls(n, 4) end, "Landmark" },
	{ "IceSpire", function(n) return G.IceSpire(n, 6) end, "Landmark" },
	{ "RuneStone", function(n) return G.RuneStone(n, 9, 3) end, "Landmark" },
	{ "RuneStoneTall", function(n) return G.RuneStone(n, 13, 7) end, "Landmark" },
	{ "Monolith", function(n) return G.Monolith(n, 5) end, "Landmark" },
	{ "Dolmen", function(n) return G.Dolmen(n, 3) end, "Landmark" },
	{ "Cairn", function(n) return G.Cairn(n, 4) end, "Landmark" },
}

function G.Build()
	local root = SS:FindFirstChild("ArtKit") or Instance.new("Folder")
	root.Name = "ArtKit"
	root.Parent = SS
	local old = root:FindFirstChild("Snow")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Snow"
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
	local f = SS.ArtKit.Snow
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

-- lays the kit out in rows on a snow slab far from the map (only one group when given; gap = extra spacing)
function G.Preview(origin, group, gap)
	gap = gap or 6
	origin = origin or Vector3.new(0, 300, 4000)
	local old = workspace:FindFirstChild("ArtKitPreview")
	if old then old:Destroy() end
	local pv = Instance.new("Model")
	pv.Name = "ArtKitPreview"
	local f = SS.ArtKit.Snow
	part(pv, "Ground", CFrame.new(origin - Vector3.new(0, 1, 0)), Vector3.new(460, 2, 360), P.snow, SM)
	local x, z = -200, -150
	local rowH = 0
	for _, d in ipairs(G.Defs) do
		if d[1] ~= "Peak" and (not group or d[3] == group) then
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
	if not group or group == "Edge" then
		local pk = f.Peak:Clone()
		pk:PivotTo(CFrame.new(origin + Vector3.new(0, -2, 330)))
		pk.Parent = pv
	end
	pv.Parent = workspace
	return pv
end

return G
