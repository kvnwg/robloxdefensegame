-- ArtKit.Desert (edit-time builder): builds the Desert asset kit into ServerStorage.ArtKit.Desert.
-- Every model: PrimaryPart "Base" (invisible) at the ground centre, attributes Kit = "Desert",
-- Radius (footprint, studs) and Solid (true = has collidable parts; keep it out of lanes and the build area).
-- Shade models (tents, stalls, pavilions, pergola) carry Shade = true and keep their cloth queryable, so
-- ShelterService's upward ray finds them (Heat mechanic).
-- Style: docs/art-direction.md (chunky low-poly, bevel caps, Desert palette); plan docs/design-review/desert-arena/.
--   require(fresh clone).Build()            -> folder (rebuilds every model)
--   require(fresh clone).Preview(origin)    -> preview model laid out in rows (delete after review)
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic
-- stone is SmoothPlastic: the Sandstone material saws silhouettes and reads as a realistic texture
local STONE = SM

local P = {
	sand = rgb(231, 197, 138), sandLight = rgb(242, 216, 166), sandDark = rgb(206, 166, 108),
	stone = rgb(210, 154, 92), stoneLight = rgb(232, 186, 128), stoneDark = rgb(178, 118, 70),
	band = rgb(190, 112, 66), clay = rgb(181, 102, 59), clayDark = rgb(140, 74, 44),
	adobe = rgb(214, 170, 120), adobeDark = rgb(184, 138, 92),
	cactus = { rgb(70, 116, 62), rgb(86, 136, 74), rgb(100, 152, 84), rgb(122, 170, 96) },
	palm = { rgb(56, 120, 66), rgb(74, 142, 74), rgb(98, 162, 82), rgb(128, 182, 96) },
	agave = { rgb(92, 132, 116), rgb(110, 150, 128), rgb(136, 172, 144) },
	trunk = rgb(150, 112, 72), trunkDark = rgb(116, 84, 56), trunkLight = rgb(176, 136, 92),
	wood = rgb(140, 100, 66), woodDark = rgb(98, 68, 46), woodLight = rgb(176, 136, 94),
	dead = rgb(132, 110, 92), deadLight = rgb(168, 146, 124),
	red = rgb(198, 69, 58), redDark = rgb(150, 48, 42), cream = rgb(240, 226, 196), teal = rgb(46, 139, 139),
	tealDark = rgb(32, 102, 104), gold = rgb(222, 172, 74), brass = rgb(196, 146, 70),
	iron = rgb(56, 46, 42), bone = rgb(226, 212, 184), boneDark = rgb(196, 178, 148),
	terracotta = rgb(190, 104, 64), terraLight = rgb(214, 132, 86),
	flower = { rgb(255, 120, 160), rgb(255, 206, 92), rgb(255, 150, 90) },
	fire = rgb(255, 154, 60), fireHot = rgb(255, 214, 110), light = rgb(255, 166, 84),
	water = rgb(62, 168, 180), reed = rgb(128, 150, 78),
}
local TINT = rgb(255, 244, 222)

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
-- faceted chunk: body block + low pyramid top (flat-shaded rock look); cf = base centre
local function facet(m, name, cf, w, h, d, col, mat, topFrac)
	topFrac = topFrac or 0.4
	local bh = h * (1 - topFrac)
	part(m, name, cf * CFrame.new(0, bh / 2, 0), Vector3.new(w, bh, d), col, mat)
	rpyramid(m, name .. "Top", cf * CFrame.new(0, bh, 0), w, d, h * topFrac, col:Lerp(TINT, 0.16), mat)
end
-- octagonal prism, w across the flats: the union of four bands (w x 0.414w) at 0/45/90/135 degrees is an
-- exact regular octagon (two crossed squares would make an 8-pointed star). capCol adds an inset octagonal cap.
-- (mat and capCol may come in either order; rock and talus parts default to Sandstone)
local OCT = math.tan(math.rad(22.5)) * 2
local function octo(m, name, cf, w, h, col, mat, capCol)
	if typeof(mat) == "Color3" then mat, capCol = capCol, mat end
	if not mat and (name == "Rock" or name == "Talus") then mat = STONE end
	for i = 0, 3 do
		part(m, name, cf * CFrame.Angles(0, math.rad(45 * i), 0), Vector3.new(w, h, w * OCT + 0.02), col, mat)
	end
	if capCol then
		local t = math.clamp(w * 0.06, 0.12, 0.45)
		local wi = w * 0.8
		for i = 0, 3 do
			part(m, name .. "Cap", cf * CFrame.new(0, h / 2 + t / 2, 0) * CFrame.Angles(0, math.rad(45 * i), 0), Vector3.new(wi, t, wi * OCT + 0.02), capCol, mat)
		end
	end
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
	m:SetAttribute("Kit", "Desert")
	m:SetAttribute("Radius", radius)
	m:SetAttribute("Solid", solid == true)
	return m
end
-- collide = set of part names that keep collision; query = names that stay queryable (shade cloth)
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
	-- coal bed, then three flame tongues: deep orange outside, a small hot core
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
-- a striped cloth panel: alternating colour strips across X (size.X split into n strips)
local function stripes(m, name, cf, size, n, cols, mat)
	local w = size.X / n
	for i = 0, n - 1 do
		part(m, name, cf * CFrame.new(-size.X / 2 + w * (i + 0.5), 0, 0), Vector3.new(w + 0.02, size.Y, size.Z), cols[i % #cols + 1], mat or M.Fabric)
	end
end

-- ------------------------------------------------------------------ cacti and plants
-- saguaro: tapering faceted trunk with a rounded top; arms = {height, side angle deg, reach, rise}:
-- each arm leaves the trunk slightly upward, turns at a round elbow and rises, clear of the trunk
function G.Saguaro(name, h, arms, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, true)
	local w = 2.1 + h * 0.045
	local c = P.cactus
	local yaw = CFrame.Angles(0, math.rad(rng:NextNumber(0, 45)), 0)
	cyl(m, "Trunk", CFrame.new(0, h * 0.3, 0) * yaw, h * 0.6, w, c[2], SM)
	cyl(m, "Trunk", CFrame.new(0, h * 0.78, 0) * yaw, h * 0.44, w * 0.9, c[2]:Lerp(c[3], 0.25), SM)
	blob(m, "TrunkTop", CFrame.new(0, h, 0), Vector3.new(w * 0.94, w * 0.85, w * 0.94), c[3], SM)
	-- darker rib strips on four faces give the ribbed look
	for i = 0, 3 do
		local a = math.rad(i * 90 + 22.5)
		tiny(part(m, "Rib", CFrame.new(math.cos(a) * w * 0.47, h * 0.48, math.sin(a) * w * 0.47) * CFrame.Angles(0, -a, 0), Vector3.new(0.2, h * 0.9, 0.45), c[1], SM))
	end
	for _, a in ipairs(arms) do
		local ah, ang, reach, rise = a[1], math.rad(a[2]), a[3], a[4]
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local aw = w * 0.62
		local from = Vector3.new(0, ah, 0)
		local elbow = from + dir * (w * 0.5 + reach) + Vector3.new(0, reach * 0.3, 0)
		local len = (elbow - from).Magnitude
		cyl(m, "Arm", CFrame.lookAt((from + elbow) / 2, elbow) * CFrame.Angles(math.rad(90), 0, 0), len, aw, c[2], SM)
		blob(m, "Elbow", CFrame.new(elbow), Vector3.new(aw * 1.08, aw * 1.08, aw * 1.08), c[2], SM)
		cyl(m, "Arm", CFrame.new(elbow + Vector3.new(0, rise / 2, 0)), rise, aw * 0.96, c[2]:Lerp(c[3], 0.2), SM)
		blob(m, "ArmTop", CFrame.new(elbow + Vector3.new(0, rise, 0)), Vector3.new(aw * 0.98, aw * 0.85, aw * 0.98), c[3], SM)
		tiny(part(m, "Rib", CFrame.lookAt(elbow + Vector3.new(0, rise / 2, 0), elbow + Vector3.new(0, rise / 2, 0) + dir) * CFrame.new(0, 0, -aw * 0.47), Vector3.new(0.45, rise * 0.85, 0.2), c[1], SM))
	end
	if rng:NextNumber() < 0.6 then
		for k = 1, 3 do
			local a = k * 2.1
			tiny(Kit.ball(m, "Flower", Vector3.new(math.cos(a) * w * 0.25, h + w * 0.36, math.sin(a) * w * 0.25), 0.6, P.flower[(seed + k) % 3 + 1], SM))
		end
	end
	blob(m, "Mound", CFrame.new(0, 0.1, 0), Vector3.new(w * 2.4, 0.9, w * 2.4), P.sandDark, M.Sand)
	return finish(m, { Trunk = true })
end

function G.BarrelCactus(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, false)
	local spots = { { 0, 0, 3.4 }, { 2.5, 0.8, 2.3 }, { -1.9, 1.7, 1.9 } }
	for i, s in ipairs(spots) do
		local d = s[3]
		local p = Vector3.new(s[1], d * 0.42, s[2])
		blob(m, "Body", CFrame.new(p), Vector3.new(d, d * 0.95, d), P.cactus[2 + (i % 2)], SM)
		for r = 0, 5 do
			local a = r / 6 * math.pi * 2
			tiny(blob(m, "Rib", CFrame.new(p + Vector3.new(math.cos(a) * d * 0.4, 0, math.sin(a) * d * 0.4)) * CFrame.Angles(0, -a, 0), Vector3.new(0.3, d * 0.86, 0.5), P.cactus[1], SM))
		end
		local fc = P.flower[rng:NextInteger(1, 3)]
		tiny(blob(m, "Flower", CFrame.new(p + Vector3.new(0, d * 0.45, 0)), Vector3.new(d * 0.42, d * 0.2, d * 0.42), fc, SM))
	end
	blob(m, "Mound", CFrame.new(0, 0.05, 0), Vector3.new(7.6, 0.8, 6.4), P.sandDark, M.Sand)
	return finish(m)
end

function G.PricklyPear(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.6, false)
	-- paddles: flat ovals stacked on each other at angles
	local pads = { { 0, 1.7, 0, 0, 3.4 }, { 1.5, 4.0, 0.3, 28, 2.8 }, { -1.4, 3.8, -0.2, -26, 2.7 }, { 0.4, 5.9, 0.2, 10, 2.2 }, { 2.6, 5.7, 0.4, 44, 2 } }
	for i, p in ipairs(pads) do
		local s = p[5]
		blob(m, "Pad", CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), math.rad(p[4])), Vector3.new(s, s * 1.25, s * 0.32), P.cactus[1 + (i % 3)], SM)
		if i > 2 then
			tiny(Kit.ball(m, "Fruit", Vector3.new(p[1] + math.sin(math.rad(p[4])) * -s * 0.6, p[2] + s * 0.62, p[3]), 0.55, rgb(214, 60, 110), SM))
		end
	end
	blob(m, "Mound", CFrame.new(0, 0.05, 0), Vector3.new(5, 0.7, 3.6), P.sandDark, M.Sand)
	return finish(m)
end

-- palm: a curved trunk of short tapering rings, a crown of drooping fronds and coconuts
function G.Palm(name, h, lean, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, true)
	local n = 9
	local top
	local prev = Vector3.new(0, 0, 0)
	for i = 1, n do
		local t = i / n
		local p = Vector3.new(lean * t * t, h * t, 0)
		local mid = (prev + p) / 2
		local d = 2.1 - 0.8 * t
		local cf = CFrame.lookAt(mid, p) * CFrame.Angles(math.rad(90), 0, 0)
		cyl(m, "Trunk", cf, (p - prev).Magnitude + 0.2, d, i % 2 == 0 and P.trunk or P.trunkLight, M.Wood)
		cyl(m, "Ring", cf * CFrame.new(0, (p - prev).Magnitude / 2 - 0.05, 0), 0.32, d * 1.12, P.trunkDark, M.Wood)
		prev = p
		top = p
	end
	local crown = CFrame.new(top)
	-- leaf bases: a dark clump that hides where the fronds meet
	for k = 0, 2 do
		local a = k * 2.09
		blob(m, "CrownCore", crown * CFrame.new(math.cos(a) * 0.5, 0.1, math.sin(a) * 0.5), Vector3.new(1.8, 1.3, 1.8), P.palm[1], SM)
	end
	local fronds = 9
	for i = 0, fronds - 1 do
		local a = i / fronds * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local len = rng:NextNumber(7.5, 9.5)
		local col = P.palm[(i % 3) + 2]
		local yaw = CFrame.Angles(0, a, 0)
		-- each frond: a narrow rising stem, a wide blade that bends down, a drooping tapered tip
		local inner = crown * yaw * CFrame.Angles(0, 0, math.rad(rng:NextNumber(16, 28)))
		part(m, "Frond", inner * CFrame.new(len * 0.08, 0, 0), Vector3.new(len * 0.16, 0.3, 0.7), P.palm[1], SM)
		local mid = inner * CFrame.new(len * 0.16, 0, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(18, 26)))
		part(m, "Frond", mid * CFrame.new(len * 0.2, 0, 0), Vector3.new(len * 0.42, 0.24, 2.3), col, SM)
		local tip = mid * CFrame.new(len * 0.4, 0, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(30, 42)))
		part(m, "Frond", tip * CFrame.new(len * 0.17, 0, 0), Vector3.new(len * 0.36, 0.22, 1.8), col:Lerp(P.palm[1], 0.25), SM)
		wedge(m, "FrondTip", tip * CFrame.new(len * 0.35 + 0.7, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(1.8, 0.22, 1.4), col:Lerp(P.palm[1], 0.25), SM)
	end
	-- two old brown fronds hanging under the crown
	for k = 0, 1 do
		local a = rng:NextNumber(0, 6.28)
		local cf = crown * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.rad(-62 - k * 8))
		part(m, "DeadFrond", cf * CFrame.new(2.4, 0, 0), Vector3.new(4.8, 0.2, 1.4), P.trunkLight:Lerp(P.dead, 0.3), SM)
	end
	for k = 0, 2 do
		local a = k * 2.1 + 0.4
		tiny(Kit.ball(m, "Coconut", top + Vector3.new(math.cos(a) * 0.9, -0.9, math.sin(a) * 0.9), 1, P.trunkDark, SM))
	end
	blob(m, "Mound", CFrame.new(0, 0.05, 0), Vector3.new(4.4, 0.8, 4.4), P.sandDark, M.Sand)
	return finish(m, { Trunk = true })
end

function G.DeadTree(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.5, true)
	local bark, barkLight = rgb(138, 118, 98), rgb(176, 158, 134)
	local function limb(from, dir, len, d, depth)
		local to = from + dir * len
		local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(math.rad(90), 0, 0)
		cyl(m, depth == 0 and "Trunk" or "Branch", cf, len + d * 0.5, d, depth % 2 == 0 and bark or bark:Lerp(barkLight, 0.5), M.Wood)
		blob(m, "Knot", CFrame.new(to), Vector3.new(d, d, d) * 1.05, bark, SM)
		if depth < 2 then
			local n = depth == 0 and 3 or 2
			local yaw0 = rng:NextNumber(0, 6.28)
			for k = 1, n do
				local yaw = yaw0 + k / n * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
				local el = math.rad(depth == 0 and rng:NextNumber(22, 42) or rng:NextNumber(8, 30))
				local nd = Vector3.new(math.cos(yaw) * math.cos(el), math.sin(el), math.sin(yaw) * math.cos(el))
				limb(to, (nd + dir * 0.15).Unit, len * rng:NextNumber(0.6, 0.8), d * 0.58, depth + 1)
			end
		end
	end
	limb(Vector3.new(0, 0, 0), Vector3.new(0.15, 1, 0.08).Unit, 6.5, 1.8, 0)
	for i = 1, 4 do
		local a = i * 1.57 + 0.3
		wedge(m, "Root", CFrame.lookAt(Vector3.new(math.cos(a) * 1.1, 0.55, math.sin(a) * 1.1), Vector3.new(math.cos(a) * 3, 0.55, math.sin(a) * 3)), Vector3.new(0.9, 1.1, 2), bark, SM)
	end
	blob(m, "Mound", CFrame.new(0, 0.05, 0), Vector3.new(5, 0.8, 5), P.sandDark, M.Sand)
	return finish(m, { Trunk = true })
end

function G.Agave(name, seed, s)
	local rng = Random.new(seed)
	s = s or 1.4
	local m = newModel(name, 2.2 * s, false)
	for ring = 1, 2 do
		local n = ring == 1 and 7 or 5
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2 + ring * 0.4
			local len = (ring == 1 and 3.4 or 2.6) * s * rng:NextNumber(0.85, 1.1)
			local tilt = ring == 1 and rng:NextNumber(42, 55) or rng:NextNumber(18, 28)
			local cf = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-tilt))
			wedge(m, "Leaf", cf * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.3 * s, len, 0.9 * s), P.agave[ring + (i % 2)], SM)
		end
	end
	blob(m, "Heart", CFrame.new(0, 0.5 * s, 0), Vector3.new(1.4, 1.2, 1.4) * s, P.agave[1], SM)
	return finish(m)
end

function G.DryTuft(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 0.8, false)
	local col = rgb(196, 168, 102):Lerp(rgb(160, 150, 90), rng:NextNumber())
	for _ = 1, 6 do
		local h = rng:NextNumber(1, 2)
		tiny(wedge(m, "Blade", CFrame.new(rng:NextNumber(-0.6, 0.6), h / 2 - 0.1, rng:NextNumber(-0.6, 0.6)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-22, 22))),
			Vector3.new(0.14, h, rng:NextNumber(0.5, 0.9)), col, SM))
	end
	return finish(m)
end

-- ------------------------------------------------------------------ rocks
-- strata block: a block (bottom at cf) whose sides carry horizontal bands at the given heights (fractions of h),
-- so overlapping blocks share one set of strata; the top gets a pale bevel cap
local BANDS = { { 0.22, 0.07, "band" }, { 0.47, 0.05, "stoneLight" }, { 0.7, 0.08, "band" }, { 0.86, 0.04, "clayDark" } }
local function strata(m, cf, w, h, d, body, topY)
	topY = topY or h
	part(m, "Rock", cf * CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), body, STONE)
	for _, b in ipairs(BANDS) do
		local y = topY * b[1]
		if y + topY * b[2] / 2 < h - 0.4 then
			part(m, "Band", cf * CFrame.new(0, y, 0), Vector3.new(w + 0.3, topY * b[2], d + 0.3), P[b[3]], STONE)
		end
	end
	local t = math.clamp(math.min(w, d) * 0.05, 0.3, 1.2)
	part(m, "RockCap", cf * CFrame.new(0, h + t / 2, 0), Vector3.new(w - t * 2, t, d - t * 2), P.sandLight:Lerp(P.stoneLight, 0.5), STONE)
end
-- boulder: overlapping blocks at random tilts (chunky low-poly rock), a pale top facet and a sand drift
function G.Rock(name, s, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.8 * s, true)
	local body = P.stone:Lerp(P.stoneDark, rng:NextNumber(0.1, 0.45))
	local function chunk(pos, size, col)
		part(m, "Rock", CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-16, 16)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-16, 16))), size, col, STONE)
	end
	chunk(Vector3.new(0, 1.2, 0) * s, Vector3.new(5, 3.2, 4.2) * s, body)
	chunk(Vector3.new(0.6, 2.4, -0.4) * s, Vector3.new(3.6, 2.4, 3.2) * s, body:Lerp(P.stoneLight, 0.3))
	chunk(Vector3.new(-1.9, 0.8, 1.2) * s, Vector3.new(2.6, 2, 2.4) * s, body:Lerp(P.stoneDark, 0.3))
	chunk(Vector3.new(2.6, 0.5, 1.6) * s, Vector3.new(1.6, 1.2, 1.5) * s, body:Lerp(P.band, 0.4))
	part(m, "Band", CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-6, 6))), Vector3.new(5.3, 0.45, 4.5) * s, P.band, STONE)
	blob(m, "Drift", CFrame.new(0.5 * s, 0, -1.8 * s), Vector3.new(5.2, 1.3, 3) * s, P.sand, M.Sand)
	return finish(m, { Rock = true })
end

-- hoodoo: a tall eroded column, uneven bulges and a thin neck, under a wide dark slab of cap rock
function G.Hoodoo(name, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4.5, true)
	rpyramid(m, "Talus", CFrame.Angles(0, rng:NextNumber(0, 1), 0), 13, 11, h * 0.18, P.stoneDark:Lerp(P.sand, 0.45), STONE)
	-- stages: {height share, width, colour}
	local stages = { { 0.34, 7.2, P.stone }, { 0.12, 5.6, P.band }, { 0.26, 6, P.stoneLight }, { 0.14, 4.2, P.stone }, { 0.14, 3.2, P.band } }
	local y = 0
	local lean = Vector3.new(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25))
	for i, st in ipairs(stages) do
		local sh = h * st[1]
		local c = CFrame.new(lean * i + Vector3.new(0, y + sh / 2, 0)) * CFrame.Angles(math.rad(rng:NextNumber(-3, 3)), rng:NextNumber(0, 1.5), math.rad(rng:NextNumber(-3, 3)))
		octo(m, "Rock", c, st[2], sh + 0.15, st[3])
		y += sh
	end
	-- cap rock: two overlapping tilted slabs
	local top = lean * #stages + Vector3.new(0.3, y, 0)
	part(m, "Rock", CFrame.new(top + Vector3.new(0, 1, 0)) * CFrame.Angles(math.rad(rng:NextNumber(-5, 5)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-5, 5))), Vector3.new(8, 2.2, 6.4), P.stoneDark, STONE)
	part(m, "Rock", CFrame.new(top + Vector3.new(-0.6, 1.5, 0.4)) * CFrame.Angles(math.rad(rng:NextNumber(-5, 5)), rng:NextNumber(0, 3), 0), Vector3.new(6, 1.8, 5.4), P.stoneDark:Lerp(P.clayDark, 0.3), STONE)
	part(m, "Rock", CFrame.new(4.4, 0.9, 2.2) * CFrame.Angles(math.rad(14), 0.6, math.rad(-8)), Vector3.new(3, 2, 2.6), P.stoneDark, STONE)
	return finish(m, { Rock = true })
end

-- mesa: a sloping talus skirt, faceted vertical walls from overlapping strata blocks, a flat pale top
function G.Mesa(name, w, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, w * 0.55, true)
	rpyramid(m, "Talus", CFrame.Angles(0, math.rad(rng:NextNumber(-10, 10)), 0), w * 1.35, w * 1.15, h * 0.3, P.stoneDark:Lerp(P.sand, 0.45), STONE)
	local d = w * 0.72
	-- main body plus two offset wings: the outline from above is irregular, every wall has vertical facets
	local blocks = {
		{ 0, 0, w, d, 1, rng:NextNumber(-6, 6) },
		{ w * 0.22, d * 0.2, w * 0.68, d * 0.9, 0.93, rng:NextNumber(18, 32) },
		{ -w * 0.28, -d * 0.12, w * 0.55, d * 0.85, 0.86, rng:NextNumber(-34, -20) },
	}
	for i, b in ipairs(blocks) do
		local bh = h * b[5]
		strata(m, CFrame.new(b[1], 0, b[2]) * CFrame.Angles(0, math.rad(b[6]), 0), b[3], bh, b[4], i == 1 and P.stone or P.stone:Lerp(P.stoneLight, 0.15 * i), h)
	end
	-- fallen blocks at the foot
	for _ = 1, 5 do
		local a = rng:NextNumber(0, 6.28)
		local r = w * rng:NextNumber(0.55, 0.7)
		local k = w * rng:NextNumber(0.08, 0.14)
		octo(m, "Talus", CFrame.new(math.cos(a) * r, k * 0.35, math.sin(a) * r * 0.85) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))), k, k * 0.8, P.stoneDark, P.stone)
	end
	return finish(m, { Rock = true, Talus = true })
end

-- cliff / edge piece (about 44 wide, 46 tall): overlapping strata blocks at three heights, talus in front.
-- shape 1 = stepped wall, 2 = low wide shelf, 3 = twin spires on a shelf (so the canyon rim doesn't repeat)
local CLIFF_SHAPES = {
	{ { 0, 0, 30, 18, 0.62 }, { -12, 3, 20, 15, 1.0 }, { 11, 2, 22, 16, 0.85 }, { -1, 6, 18, 14, 0.78 } },
	{ { 0, 0, 42, 18, 0.48 }, { -13, 4, 18, 14, 0.7 }, { 12, 5, 17, 13, 0.6 } },
	{ { 0, 2, 30, 16, 0.42 }, { -8, 4, 12, 11, 1.28 }, { 8, 5, 10, 10, 1.02 } },
}
function G.Cliff(name, seed, shape)
	local rng = Random.new(seed)
	local m = newModel(name, 22, true)
	local H = 46
	local blocks = CLIFF_SHAPES[shape or 1]
	for i, b in ipairs(blocks) do
		strata(m, CFrame.new(b[1], 0, b[2]) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0), b[3], H * b[5], b[4], P.stone:Lerp(P.stoneDark, (i % 2) * 0.2), H)
	end
	rpyramid(m, "Talus", CFrame.new(0, 0, -7), 48, 16, 9, P.stoneDark:Lerp(P.sand, 0.45), STONE)
	for _ = 1, 4 do
		local k = rng:NextNumber(3.5, 6)
		octo(m, "Talus", CFrame.new(rng:NextNumber(-20, 20), k * 0.35, rng:NextNumber(-14, -9)) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))), k, k * 0.8, P.stoneDark, P.stone)
	end
	return finish(m, { Rock = true })
end

-- far butte (backdrop beyond the map edge): a huge banded mesa on a wide talus apron
function G.Butte(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 90, false)
	local w, h = 150, 110
	rpyramid(m, "Apron", CFrame.Angles(0, rng:NextNumber(0, 1), 0), w * 1.4, w * 1.15, h * 0.32, P.stoneDark:Lerp(P.sand, 0.45), STONE)
	strata(m, CFrame.new(0, 0, 0), w * 0.7, h, w * 0.5, P.stone, h)
	strata(m, CFrame.new(w * 0.18, 0, w * 0.08) * CFrame.Angles(0, math.rad(24), 0), w * 0.45, h * 0.9, w * 0.42, P.stone:Lerp(P.stoneLight, 0.15), h)
	strata(m, CFrame.new(-w * 0.2, 0, -w * 0.05) * CFrame.Angles(0, math.rad(-18), 0), w * 0.4, h * 0.8, w * 0.38, P.stone:Lerp(P.stoneDark, 0.15), h)
	return finish(m)
end

-- ------------------------------------------------------------------ fences, walls, planters
-- rope fence section, 8 studs between posts (name "Fence": ArtKit.Place.settleFences tilts it onto slopes)
function G.Fence(name)
	local m = newModel(name, 4.5, true)
	for _, x in ipairs({ -4, 4 }) do
		bevel(m, "Post", CFrame.new(x, 1.7, 0) * CFrame.Angles(0, 0, math.rad(x > 0 and 3 or -2)), Vector3.new(0.75, 3.4, 0.75), P.wood, M.Wood)
	end
	-- two sagging ropes: each from two halves meeting a little lower in the middle
	for _, y in ipairs({ 1.5, 2.8 }) do
		for _, sx in ipairs({ -1, 1 }) do
			local a = Vector3.new(sx * 4, y, 0)
			local b = Vector3.new(0, y - 0.35, 0)
			tiny(part(m, "Rope", CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Vector3.new((a - b).Magnitude + 0.1, 0.18, 0.18), P.cream:Lerp(P.wood, 0.35), M.Fabric))
		end
	end
	return finish(m, { Post = true })
end
function G.LowWall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5.5, true)
	bevel(m, "Wall", CFrame.new(0, 0.4, 0), Vector3.new(10.4, 0.8, 2.6), P.stoneDark, STONE, P.stone)
	part(m, "Wall", CFrame.new(-0.6, 1.75, 0), Vector3.new(8.8, 2.2, 2.1), P.adobe, STONE)
	-- rounded adobe parapet along the top
	part(m, "Wall", CFrame.new(-0.6, 2.85, 0), Vector3.new(8.8, 1.3, 2.1), P.adobe:Lerp(P.sandLight, 0.25), STONE, Enum.PartType.Cylinder)
	-- broken end: the wall steps down
	part(m, "Wall", CFrame.new(4.4, 1.4, 0) * CFrame.Angles(0, 0, math.rad(-8)), Vector3.new(1.6, 1.6, 2.0), P.adobe, STONE)
	part(m, "Rubble", CFrame.new(5.6, 0.45, 1.3) * CFrame.Angles(0.2, 0.5, 0.3), Vector3.new(1.2, 0.9, 1), P.adobeDark, STONE)
	for _ = 1, 3 do
		tiny(part(m, "Brick", CFrame.new(rng:NextNumber(-4.4, 2.6), rng:NextNumber(1.2, 2.4), 1.06), Vector3.new(1.3, 0.45, 0.1), P.adobeDark, STONE))
	end
	blob(m, "Drift", CFrame.new(rng:NextNumber(-2, 1), 0.2, -1.5), Vector3.new(6.5, 1.6, 2.4), P.sand, M.Sand)
	return finish(m, { Wall = true })
end
function G.Planter(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, true)
	bevel(m, "Box", CFrame.new(0, 1.1, 0), Vector3.new(4.8, 2.2, 4.8), P.stone, STONE, P.stoneLight)
	part(m, "Box", CFrame.new(0, 1.9, 0), Vector3.new(5.2, 0.5, 5.2), P.stoneDark, STONE)
	part(m, "Soil", CFrame.new(0, 2.27, 0), Vector3.new(4, 0.2, 4), P.clayDark, SM)
	local a = G.Agave(name .. "_", seed, 1.05)
	local lift = CFrame.new(0, 2.3, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	for _, d in ipairs(a:GetChildren()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then
			d.CFrame = lift * d.CFrame
			d.Parent = m
		elseif d:IsA("Model") then
			d:PivotTo(lift * d:GetPivot())
			d.Parent = m
		end
	end
	a:Destroy()
	return finish(m, { Box = true })
end

-- ------------------------------------------------------------------ lights
-- sandstone gate pillar with a fire bowl on top (frames the road mouths at the base)
function G.GatePillar(name)
	local m = newModel(name, 2.4, true)
	bevel(m, "Plinth", CFrame.new(0, 0.8, 0), Vector3.new(4.8, 1.6, 4.8), P.stoneDark, STONE, P.stone)
	bevel(m, "Plinth", CFrame.new(0, 2, 0), Vector3.new(4, 0.8, 4), P.stone, STONE, P.stoneLight)
	part(m, "Shaft", CFrame.new(0, 5.6, 0), Vector3.new(3.2, 6.4, 3.2), P.stone, STONE)
	part(m, "Shaft", CFrame.new(0, 10.4, 0), Vector3.new(2.8, 3.2, 2.8), P.stoneLight, STONE)
	part(m, "Band", CFrame.new(0, 8.95, 0), Vector3.new(3.4, 0.6, 3.4), P.teal, STONE)
	for i = 0, 3 do
		tiny(part(m, "Glyph", CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(0, 5.4, -1.66), Vector3.new(1.3, 2.6, 0.1), P.band, STONE))
		tiny(part(m, "Glyph", CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(0, 5.4, -1.72), Vector3.new(0.5, 1.4, 0.1), P.teal, STONE))
	end
	bevel(m, "Capital", CFrame.new(0, 12.4, 0), Vector3.new(4.2, 0.8, 4.2), P.stoneDark, STONE, P.stoneLight)
	cyl(m, "Bowl", CFrame.new(0, 13.3, 0), 1, 3, P.iron, M.Metal)
	cyl(m, "BowlRim", CFrame.new(0, 13.85, 0), 0.25, 3.3, P.brass, M.Metal)
	local core = fire(m, CFrame.new(0, 13.75, 0), 0.85, 26, 2)
	embers(core, 5)
	return finish(m, { Plinth = true, Shaft = true, Capital = true })
end
-- wooden post with a brass lantern hanging from an arm (road lights)
function G.TorchPost(name)
	local m = newModel(name, 1.2, true)
	bevel(m, "Foot", CFrame.new(0, 0.5, 0), Vector3.new(2, 1, 2), P.stone, STONE)
	part(m, "Post", CFrame.new(0, 6.4, 0), Vector3.new(0.85, 10.8, 0.85), P.wood, M.Wood)
	bevel(m, "Top", CFrame.new(0, 12, 0), Vector3.new(1.2, 0.5, 1.2), P.woodDark, M.Wood)
	part(m, "Arm", CFrame.new(1.4, 11.2, 0), Vector3.new(3.4, 0.5, 0.5), P.woodLight, M.Wood)
	part(m, "Brace", CFrame.new(0.85, 10.35, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.9, 0.35, 0.35), P.woodLight, M.Wood)
	tiny(part(m, "Cloth", CFrame.new(0.2, 9.4, 0.46), Vector3.new(0.7, 2.6, 0.1), P.red, M.Fabric))
	tiny(part(m, "Chain", CFrame.new(2.7, 10.6, 0), Vector3.new(0.14, 0.8, 0.14), P.iron, M.Metal))
	octo(m, "Lantern", CFrame.new(2.7, 9.3, 0), 1.3, 1.7, P.brass, M.Metal)
	local glass = part(m, "Glass", CFrame.new(2.7, 9.3, 0), Vector3.new(1.42, 1.0, 0.7), P.fireHot, M.Neon)
	part(m, "Glass", CFrame.new(2.7, 9.3, 0), Vector3.new(0.7, 1.0, 1.42), P.fireHot, M.Neon)
	blob(m, "LanternTop", CFrame.new(2.7, 10.3, 0), Vector3.new(1.4, 0.9, 1.4), P.brass, M.Metal)
	tiny(Kit.ball(m, "Finial", Vector3.new(2.7, 10.85, 0), 0.35, P.gold, M.Metal))
	Kit.light(glass, P.light, 24, 1.8, false).Name = "LanternLight"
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
	local core = fire(m, CFrame.new(0, 3.65, 0), 0.7, 20, 1.6)
	embers(core, 5)
	return finish(m, { Leg = true, Bowl = true })
end

-- ------------------------------------------------------------------ shade cloth (Shade = true)
local SHADE_QUERY = { Cloth = true, Awning = true, Leaves = true }
local function shade(m)
	m:SetAttribute("Shade", true)
	return m
end
-- bedouin tent: low striped cloth on poles, open front, rugs inside
function G.Tent(name, seed, accent)
	local rng = Random.new(seed)
	accent = accent or P.red
	local m = newModel(name, 8, true)
	local w, d, h = 14, 10, 6.4
	for _, x in ipairs({ -w / 2, 0, w / 2 }) do
		for _, z in ipairs({ -d / 2, d / 2 }) do
			local ph = z < 0 and h * 0.8 or h * 0.55
			part(m, "Pole", CFrame.new(x, ph / 2, z), Vector3.new(0.5, ph, 0.5), P.woodDark, M.Wood)
		end
		part(m, "Pole", CFrame.new(x, h / 2, 0), Vector3.new(0.55, h, 0.55), P.wood, M.Wood)
	end
	local cols = { accent, P.cream, accent, P.cream:Lerp(accent, 0.15) }
	for _, sd in ipairs({ -1, 1 }) do
		local low = sd < 0 and h * 0.8 or h * 0.55
		local a = Vector3.new(0, h + 0.2, 0)
		local b = Vector3.new(0, low + 0.2, sd * (d / 2 + 0.8))
		local len = (a - b).Magnitude
		stripes(m, "Cloth", CFrame.lookAt((a + b) / 2, b), Vector3.new(w + 1.2, 0.25, len), 7, cols)
		for i = 0, 6 do
			tiny(wedge(m, "Hem", CFrame.new(-w / 2 - 0.6 + (w + 1.2) * (i + 0.5) / 7, low - 0.25, sd * (d / 2 + 0.85)) * CFrame.Angles(0, sd > 0 and math.pi or 0, math.pi), Vector3.new((w + 1.2) / 7 - 0.1, 0.9, 0.15), i % 2 == 0 and accent or P.cream, M.Fabric))
		end
	end
	part(m, "Cloth", CFrame.new(0, h * 0.28, d / 2 + 0.7), Vector3.new(w, h * 0.55, 0.2), P.cream:Lerp(accent, 0.25), M.Fabric)
	part(m, "Rug", CFrame.new(0, 0.08, 0.5), Vector3.new(w * 0.7, 0.16, d * 0.6), P.teal, M.Fabric)
	part(m, "RugBorder", CFrame.new(0, 0.06, 0.5), Vector3.new(w * 0.74, 0.12, d * 0.64), P.gold, M.Fabric)
	for k = -1, 1 do
		blob(m, "Cushion", CFrame.new(k * 3, 0.6, 2.6) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), Vector3.new(2.2, 1, 1.6), k == 0 and P.red or P.gold, M.Fabric)
	end
	return shade(finish(m, { Pole = true }, SHADE_QUERY))
end
-- market stall: counter, four posts, sloped striped awning, goods on the counter
function G.MarketStall(name, seed, accent)
	local rng = Random.new(seed)
	accent = accent or P.teal
	local m = newModel(name, 5.5, true)
	local w, d = 9, 6
	for _, x in ipairs({ -w / 2, w / 2 }) do
		part(m, "Post", CFrame.new(x, 4, -d / 2), Vector3.new(0.6, 8, 0.6), P.wood, M.Wood)
		part(m, "Post", CFrame.new(x, 3.2, d / 2), Vector3.new(0.6, 6.4, 0.6), P.wood, M.Wood)
	end
	bevel(m, "Counter", CFrame.new(0, 1.5, -d / 2 + 1.2), Vector3.new(w, 3, 2), P.woodLight, M.WoodPlanks, P.woodLight:Lerp(TINT, 0.3))
	part(m, "CounterCloth", CFrame.new(0, 2.1, -d / 2 + 0.15), Vector3.new(w - 0.6, 1.4, 0.12), accent, M.Fabric)
	local a, b = Vector3.new(0, 8.1, -d / 2 - 1.2), Vector3.new(0, 6.5, d / 2 + 0.2)
	stripes(m, "Awning", CFrame.lookAt((a + b) / 2, b), Vector3.new(w + 1.4, 0.22, (a - b).Magnitude), 6, { accent, P.cream })
	for i = 0, 5 do
		tiny(wedge(m, "Hem", CFrame.new(-w / 2 - 0.7 + (w + 1.4) * (i + 0.5) / 6, 7.7, -d / 2 - 1.25) * CFrame.Angles(0, 0, math.pi), Vector3.new((w + 1.4) / 6 - 0.1, 0.8, 0.15), i % 2 == 0 and accent or P.cream, M.Fabric))
	end
	for k = 0, 2 do
		blob(m, "Pot", CFrame.new(-3 + k * 1.4, 3.65, -d / 2 + 1.2), Vector3.new(1.1, 1.3, 1.1), k % 2 == 0 and P.terracotta or P.terraLight, SM)
	end
	for k = 0, 5 do
		tiny(Kit.ball(m, "Fruit", Vector3.new(1.2 + (k % 3) * 0.7 + rng:NextNumber(-0.1, 0.1), 3.35 + math.floor(k / 3) * 0.5, -d / 2 + 1.2 + rng:NextNumber(-0.3, 0.3)), 0.7, k % 2 == 0 and P.flower[3] or P.flower[2], SM))
	end
	for k = 0, 1 do
		part(m, "Roll", CFrame.new(3.6, 3.4 + k * 0.6, -d / 2 + 1.2) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(1.8, 0.6, 0.6), k == 0 and P.red or P.gold, M.Fabric, Enum.PartType.Cylinder)
	end
	G.potsInto(m, CFrame.new(-w / 2 - 1.4, 0, d / 2 - 1), seed + 3, 3)
	return shade(finish(m, { Post = true, Counter = true }, SHADE_QUERY))
end
-- square shade pavilion near the base: four sandstone posts, flat striped canopy with a scalloped hem
function G.ShadePavilion(name, accent)
	accent = accent or P.red
	local m = newModel(name, 8, true)
	local s, h = 14, 8.5
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		local x, z = c[1] * s / 2, c[2] * s / 2
		bevel(m, "Plinth", CFrame.new(x, 0.45, z), Vector3.new(1.8, 0.9, 1.8), P.stoneDark, STONE)
		part(m, "Post", CFrame.new(x, h / 2, z), Vector3.new(1, h, 1), P.stone, STONE)
		bevel(m, "PostCap", CFrame.new(x, h + 0.25, z), Vector3.new(1.5, 0.5, 1.5), P.stoneDark, STONE)
	end
	for _, d in ipairs({ { 0, -s / 2, 0 }, { 0, s / 2, 0 }, { -s / 2, 0, 90 }, { s / 2, 0, 90 } }) do
		part(m, "Beam", CFrame.new(d[1], h + 0.65, d[2]) * CFrame.Angles(0, math.rad(d[3]), 0), Vector3.new(s + 1, 0.5, 0.5), P.wood, M.Wood)
	end
	stripes(m, "Cloth", CFrame.new(0, h + 1.2, 0), Vector3.new(s + 1.6, 0.22, s + 1.6), 7, { accent, P.cream })
	pyramid(m, "Cloth", CFrame.new(0, h + 1.3, 0), s * 0.75, 1.6, accent:Lerp(P.cream, 0.15), M.Fabric)
	tiny(Kit.ball(m, "Finial", Vector3.new(0, h + 3.1, 0), 0.6, P.gold, M.Metal))
	for side = 0, 3 do
		local cf = CFrame.Angles(0, math.rad(90 * side), 0) * CFrame.new(0, h + 0.75, -(s + 1.6) / 2)
		for i = 0, 6 do
			tiny(wedge(m, "Hem", cf * CFrame.new(-(s + 1.6) / 2 + (s + 1.6) * (i + 0.5) / 7, 0, 0) * CFrame.Angles(0, 0, math.pi), Vector3.new((s + 1.6) / 7 - 0.1, 0.9, 0.15), i % 2 == 0 and accent or P.cream, M.Fabric))
		end
	end
	return shade(finish(m, { Post = true, Plinth = true }, SHADE_QUERY))
end
-- oasis pergola: timber frame with a roof of palm leaves
function G.Pergola(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 7, true)
	local w, d, h = 12, 9, 7.5
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		part(m, "Post", CFrame.new(c[1] * w / 2, h / 2, c[2] * d / 2), Vector3.new(0.8, h, 0.8), P.trunk, M.Wood)
	end
	for _, z in ipairs({ -d / 2, d / 2 }) do
		part(m, "Beam", CFrame.new(0, h + 0.35, z), Vector3.new(w + 2, 0.7, 0.7), P.trunkDark, M.Wood)
	end
	for i = 0, 5 do
		part(m, "Rafter", CFrame.new(-w / 2 + i * w / 5, h + 0.9, 0), Vector3.new(0.4, 0.4, d + 2), P.trunkLight, M.Wood)
	end
	-- palm fronds laid across the rafters, some hanging over the edges
	for i = 1, 16 do
		local x, z = rng:NextNumber(-w / 2, w / 2), rng:NextNumber(-d / 2, d / 2)
		local yaw = rng:NextNumber(0, 6.28)
		local col = P.palm[rng:NextInteger(1, 3)]
		local cf = CFrame.new(x, h + 1.25 + (i % 3) * 0.12, z) * CFrame.Angles(0, yaw, math.rad(rng:NextNumber(-6, 6)))
		part(m, "Leaves", cf, Vector3.new(rng:NextNumber(6, 8), 0.2, 1.6), col, SM)
		wedge(m, "Leaves", cf * CFrame.new(rng:NextNumber(3.4, 4.2), 0, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(1.6, 0.2, 1.2), col, SM)
	end
	for _, sx in ipairs({ -1, 1 }) do
		local cf = CFrame.new(sx * (w / 2 + 1.2), h + 0.3, rng:NextNumber(-2, 2)) * CFrame.Angles(0, 0, math.rad(sx * 55))
		part(m, "Leaves", cf, Vector3.new(4, 0.2, 1.5), P.palm[2], SM)
	end
	part(m, "Rug", CFrame.new(0, 0.08, 0), Vector3.new(w * 0.6, 0.16, d * 0.55), P.red, M.Fabric)
	part(m, "RugBorder", CFrame.new(0, 0.06, 0), Vector3.new(w * 0.64, 0.12, d * 0.6), P.gold, M.Fabric)
	return shade(finish(m, { Post = true }, SHADE_QUERY))
end

-- ------------------------------------------------------------------ props
-- n clay pots around cf (used by Pots and inside stalls)
function G.potsInto(m, cf, seed, n)
	local rng = Random.new(seed)
	for i = 1, n do
		local s = rng:NextNumber(1.6, 2.6)
		local p = cf * CFrame.new(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.2, 1.2))
		local col = (i % 3 == 0) and P.cream or (i % 2 == 0 and P.terracotta or P.terraLight)
		blob(m, "Pot", p * CFrame.new(0, s * 0.42, 0), Vector3.new(s, s * 0.9, s), col, SM)
		cyl(m, "Neck", p * CFrame.new(0, s * 0.85, 0), s * 0.25, s * 0.45, col:Lerp(P.clayDark, 0.15), SM)
		cyl(m, "Lip", p * CFrame.new(0, s * 0.98, 0), 0.18, s * 0.58, col:Lerp(P.clayDark, 0.25), SM)
		tiny(cyl(m, "PotBand", p * CFrame.new(0, s * 0.5, 0), s * 0.12, s * 1.02, (col == P.cream) and P.teal or P.cream, SM))
	end
end
function G.Pots(name, seed)
	local m = newModel(name, 2.2, true)
	G.potsInto(m, CFrame.new(), seed, 4)
	return finish(m, { Pot = true })
end
function G.Crate(name)
	local m = newModel(name, 2, true)
	bevel(m, "Crate", CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), P.woodLight, M.WoodPlanks)
	part(m, "Band", CFrame.new(0, 1.5, 0), Vector3.new(3.12, 0.45, 3.12), P.woodDark, M.Wood)
	part(m, "Band", CFrame.new(0, 1.5, 0), Vector3.new(0.45, 3.06, 3.12), P.woodDark, M.Wood)
	part(m, "Cover", CFrame.new(0.3, 3.1, 0.2) * CFrame.Angles(0, 0.3, math.rad(4)), Vector3.new(2.6, 0.18, 2.4), P.teal, M.Fabric)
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
function G.Rug(name, colA, colB)
	local m = newModel(name, 3, false)
	part(m, "Rug", CFrame.new(0, 0.08, 0), Vector3.new(6, 0.12, 4), colA, M.Fabric)
	part(m, "Border", CFrame.new(0, 0.05, 0), Vector3.new(6.5, 0.1, 4.5), P.gold, M.Fabric)
	tiny(part(m, "Motif", CFrame.new(0, 0.15, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(1.8, 0.04, 1.8), colB, M.Fabric))
	for _, x in ipairs({ -2.2, 2.2 }) do
		tiny(part(m, "Stripe", CFrame.new(x, 0.15, 0), Vector3.new(0.4, 0.04, 3.4), colB, M.Fabric))
	end
	part(m, "Roll", CFrame.new(0, 0.5, 2.9), Vector3.new(4.4, 1, 1), colB, M.Fabric, Enum.PartType.Cylinder)
	return finish(m)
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
	blob(m, "Load", CFrame.new(-0.4, 3.3, 0), Vector3.new(4.8, 2.4, 3.1), P.teal, M.Fabric)
	part(m, "Strap", CFrame.new(-0.4, 3.4, 0), Vector3.new(0.3, 2.6, 3.2), P.woodDark, M.Fabric)
	part(m, "Leg", CFrame.new(2.6, 1.1, 0), Vector3.new(0.4, 2.2, 0.4), P.wood, M.Wood)
	return finish(m, { Bed = true, Wheel = true, Side = true })
end
-- a cart that lost a wheel, tipped into the sand
function G.BrokenCart(name)
	local m = G.Cart(name)
	for _, d in ipairs(m:GetChildren()) do
		if (d.Name == "Wheel" or d.Name == "Hub") and d.Position.Z > 0 then d:Destroy() end
	end
	local tip = CFrame.new(0, -0.6, 0) * CFrame.Angles(math.rad(-16), 0, math.rad(4))
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then d.CFrame = tip * d.CFrame end
	end
	part(m, "Wheel", CFrame.new(2.5, 0.3, 3.4) * CFrame.Angles(0, 0.4, math.rad(90)), Vector3.new(0.5, 3, 3), P.woodDark, M.Wood, Enum.PartType.Cylinder)
	blob(m, "Drift", CFrame.new(0, 0.1, 1.8), Vector3.new(7, 1.4, 3), P.sand, M.Sand)
	return finish(m, { Bed = true, Side = true })
end
function G.Signpost(name)
	local m = newModel(name, 1.5, true)
	bevel(m, "Post", CFrame.new(0, 3.2, 0), Vector3.new(0.7, 6.4, 0.7), P.wood, M.Wood)
	for _, d in ipairs({ { 1, 5.3, 8, P.woodLight }, { -1, 4.1, -12, P.wood:Lerp(P.woodLight, 0.5) } }) do
		local cf = CFrame.new(0, d[2], 0) * CFrame.Angles(0, math.rad(d[3]), 0)
		part(m, "Board", cf * CFrame.new(d[1] * 1.6, 0, 0.45), Vector3.new(3.2, 0.9, 0.22), d[4], M.WoodPlanks)
		wedge(m, "Tip", cf * CFrame.new(d[1] * 3.55, 0, 0.45) * CFrame.Angles(0, math.rad(d[1] * 90), math.rad(90)), Vector3.new(0.9, 0.22, 0.7), d[4], M.WoodPlanks)
	end
	blob(m, "Skull", CFrame.new(0, 6.75, 0.5), Vector3.new(1.1, 0.9, 0.9), P.bone, SM)
	for _, sx in ipairs({ -1, 1 }) do
		tiny(wedge(m, "Horn", CFrame.new(sx * 0.95, 7.1, 0.5) * CFrame.Angles(0, sx > 0 and math.rad(-90) or math.rad(90), 0), Vector3.new(0.3, 0.9, 1), P.boneDark, SM))
	end
	return finish(m, { Post = true })
end
function G.Well(name)
	local m = newModel(name, 3.4, true)
	octo(m, "Ring", CFrame.new(0, 1.4, 0), 5.4, 2.8, P.stone, STONE, P.stoneLight)
	tiny(part(m, "Water", CFrame.new(0, 2.6, 0), Vector3.new(3.6, 0.2, 3.6), P.water, M.Glass))
	for _, x in ipairs({ -2.5, 2.5 }) do
		part(m, "Post", CFrame.new(x, 4.6, 0), Vector3.new(0.6, 6, 0.6), P.wood, M.Wood)
	end
	part(m, "Axle", CFrame.new(0, 7, 0), Vector3.new(5.6, 0.45, 0.45), P.woodDark, M.Wood, Enum.PartType.Cylinder)
	cyl(m, "Bucket", CFrame.new(0.6, 4.6, 0), 1, 1, P.woodLight, M.Wood)
	tiny(part(m, "Rope", CFrame.new(0.6, 5.85, 0), Vector3.new(0.1, 2.1, 0.1), P.cream, M.Fabric))
	stripes(m, "Cloth", CFrame.new(0, 8.4, 0), Vector3.new(6.6, 0.2, 6.6), 5, { P.teal, P.cream })
	return finish(m, { Ring = true, Post = true })
end
function G.Banner(name, col)
	local m = newModel(name, 1, true)
	bevel(m, "Foot", CFrame.new(0, 0.4, 0), Vector3.new(1.6, 0.8, 1.6), P.stone, STONE)
	part(m, "Pole", CFrame.new(0, 6, 0), Vector3.new(0.45, 11.5, 0.45), P.woodDark, M.Wood)
	part(m, "Bar", CFrame.new(1.4, 11, 0), Vector3.new(2.8, 0.3, 0.3), P.brass, M.Metal)
	part(m, "Trim", CFrame.new(1.4, 8, 0), Vector3.new(2.6, 5.8, 0.08), P.gold, M.Fabric)
	part(m, "Cloth", CFrame.new(1.4, 8, 0), Vector3.new(2.4, 5.6, 0.14), col, M.Fabric)
	wedge(m, "Tail", CFrame.new(0.8, 4.7, 0) * CFrame.Angles(0, math.rad(90), math.pi), Vector3.new(0.14, 1, 1.2), col, M.Fabric)
	wedge(m, "Tail", CFrame.new(2.0, 4.7, 0) * CFrame.Angles(0, math.rad(-90), math.pi), Vector3.new(0.14, 1, 1.2), col, M.Fabric)
	tiny(Kit.ball(m, "Finial", Vector3.new(0, 12, 0), 0.6, P.gold, M.Metal))
	return finish(m, { Pole = true, Foot = true })
end
function G.Bones(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2, false)
	blob(m, "Skull", CFrame.new(0, 0.5, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(12)), Vector3.new(1.6, 1.1, 1.3), P.bone, SM)
	for i = 1, 3 do
		local a = rng:NextNumber(0, 6.28)
		local len = rng:NextNumber(1.6, 2.6)
		local p = Vector3.new(math.cos(a) * 1.6, 0.2, math.sin(a) * 1.6)
		part(m, "Bone", CFrame.new(p) * CFrame.Angles(0, a, 0), Vector3.new(len, 0.32, 0.32), i % 2 == 0 and P.bone or P.boneDark, SM, Enum.PartType.Cylinder)
		for _, e in ipairs({ -1, 1 }) do
			tiny(Kit.ball(m, "Knob", (CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(e * len / 2, 0, 0)).Position, 0.5, P.bone, SM))
		end
	end
	return finish(m)
end
function G.Pebbles(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.5, false)
	for _ = 1, 4 do
		local k = rng:NextNumber(0.5, 1.2)
		tiny(blob(m, "Pebble", CFrame.new(rng:NextNumber(-1.4, 1.4), k * 0.15, rng:NextNumber(-1.4, 1.4)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Vector3.new(k * 1.3, k * 0.6, k), P.stone:Lerp(P.stoneDark, rng:NextNumber()), STONE))
	end
	return finish(m)
end
function G.Reeds(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.2, false)
	for _ = 1, 7 do
		local h = rng:NextNumber(2.4, 4.2)
		local p = Vector3.new(rng:NextNumber(-1, 1), h / 2, rng:NextNumber(-1, 1))
		tiny(part(m, "Reed", CFrame.new(p) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-10, 10))), Vector3.new(0.22, h, 0.22), P.reed:Lerp(P.palm[2], rng:NextNumber()), SM))
		if rng:NextNumber() < 0.45 then
			tiny(part(m, "Cattail", CFrame.new(p + Vector3.new(0, h / 2 - 0.3, 0)), Vector3.new(0.38, 0.9, 0.38), P.trunkDark, SM))
		end
	end
	return finish(m)
end
-- a soft sand mound to bed props into the ground
function G.SandMound(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, false)
	blob(m, "Sand", CFrame.new(0, 0, 0), Vector3.new(9, 2, 6.5), P.sand, M.Sand)
	blob(m, "Sand", CFrame.new(rng:NextNumber(1.5, 2.5), 0.1, rng:NextNumber(-1, 1)), Vector3.new(5, 1.5, 4), P.sandLight, M.Sand)
	return finish(m)
end

-- ------------------------------------------------------------------ landmarks
-- natural rock arch: two leaning legs of banded strata blocks and a lintel that thins toward its middle
function G.RockArch(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 24, true)
	local span, h = 34, 30
	local cols = { P.stoneDark, P.band, P.stone, P.stoneLight, P.stone }
	for _, sx in ipairs({ -1, 1 }) do
		local y = 0
		local w, d = 14, 11
		for i = 1, 5 do
			local lh = h * 0.2
			-- each block a little narrower and leaning in toward the span
			local x = sx * (span / 2 + 2 - i * 1.1)
			part(m, "Rock", CFrame.new(x, y + lh / 2, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(math.rad(rng:NextNumber(-3, 3)), math.rad(rng:NextNumber(-10, 10)), math.rad(sx * 5)), Vector3.new(w, lh + 0.2, d), cols[i], STONE)
			y += lh
			w *= 0.9
			d *= 0.96
		end
		part(m, "Rock", CFrame.new(sx * (span / 2 + 9), 2, rng:NextNumber(-3, 3)) * CFrame.Angles(0.2, rng:NextNumber(0, 6), 0.15), Vector3.new(6, 4, 5), P.stoneDark, STONE)
		part(m, "Rock", CFrame.new(sx * (span / 2 + 4), 1.2, -7) * CFrame.Angles(0.1, rng:NextNumber(0, 6), -0.2), Vector3.new(3.6, 2.4, 3), P.stone, STONE)
	end
	-- lintel: shoulders rising from the legs, a thinner keystone span in the middle, a pale weathered top
	local top = h
	for _, sx in ipairs({ -1, 1 }) do
		local cf = CFrame.new(sx * span * 0.3, top + 3, 0) * CFrame.Angles(0, 0, math.rad(-sx * 12))
		part(m, "Rock", cf, Vector3.new(span * 0.46, 8, 9.6), P.stone, STONE)
		part(m, "Band", cf * CFrame.new(0, -1.2, 0), Vector3.new(span * 0.47, 1.1, 9.9), P.band, STONE)
		part(m, "RockCap", cf * CFrame.new(0, 4.3, 0), Vector3.new(span * 0.42, 0.7, 8.6), P.stoneLight, STONE)
	end
	part(m, "Rock", CFrame.new(0, top + 6, 0), Vector3.new(span * 0.32, 5.4, 8.8), P.stone:Lerp(P.stoneLight, 0.2), STONE)
	part(m, "Band", CFrame.new(0, top + 5.2, 0), Vector3.new(span * 0.33, 1, 9.1), P.band, STONE)
	part(m, "RockCap", CFrame.new(0, top + 9, 0), Vector3.new(span * 0.3, 0.7, 8), P.stoneLight, STONE)
	blob(m, "Drift", CFrame.new(0, 0, 0), Vector3.new(span * 1.6, 2.4, 18), P.sand, M.Sand)
	return finish(m, { Rock = true })
end
-- ruined temple: stepped platform, two rows of columns (some broken), a doorway wall at the back
function G.Temple(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 22, true)
	local W, D = 34, 26
	for i = 0, 2 do
		bevel(m, "Step", CFrame.new(0, 0.7 + i * 1.4, 1.5 * i), Vector3.new(W - i * 3, 1.4, D - i * 3), P.stone:Lerp(P.stoneLight, i * 0.2), STONE, P.sandLight)
	end
	local floorY = 4.2
	local bz = D / 2 - 3
	for _, sx in ipairs({ -1, 1 }) do
		bevel(m, "Wall", CFrame.new(sx * 8, floorY + 8, bz), Vector3.new(10, 16, 3), P.adobe, STONE, P.sandLight)
	end
	bevel(m, "Lintel", CFrame.new(0, floorY + 16.5, bz), Vector3.new(26, 3, 3.6), P.stoneDark, STONE, P.stoneLight)
	part(m, "Frieze", CFrame.new(0, floorY + 16.5, bz - 1.85), Vector3.new(18, 1.2, 0.2), P.teal, STONE)
	part(m, "Dark", CFrame.new(0, floorY + 7, bz + 0.4), Vector3.new(6.2, 14, 2), rgb(40, 26, 20), SM)
	for _, sx in ipairs({ -1, 1 }) do
		part(m, "Jamb", CFrame.new(sx * 3.6, floorY + 7.5, bz - 1.4), Vector3.new(1.2, 15, 0.6), P.stoneDark, STONE)
	end
	local heights = { 14, 9, 14, 5, 12, 3 }
	local k = 0
	for _, z in ipairs({ -1, 6 }) do
		for _, x in ipairs({ -11, 0, 11 }) do
			k += 1
			local ch = (z < 0) and heights[k] or 14
			if x == 0 and z > 0 then ch = 0 end
			if ch > 0 then
				bevel(m, "Column", CFrame.new(x, floorY + 0.5, z), Vector3.new(3.6, 1, 3.6), P.stoneDark, STONE)
				local drums = math.max(1, math.floor(ch / 3.5))
				for dd = 1, drums do
					local dh = ch / drums
					octo(m, "Column", CFrame.new(x + rng:NextNumber(-0.1, 0.1), floorY + 1 + dh * (dd - 0.5), z) * CFrame.Angles(0, rng:NextNumber(-0.1, 0.1), 0), 2.6, dh - 0.12, dd % 2 == 0 and P.stone or P.stoneLight)
				end
				if ch >= 12 then
					bevel(m, "Capital", CFrame.new(x, floorY + 1 + ch + 0.5, z), Vector3.new(3.8, 1, 3.8), P.stoneDark, STONE, P.stoneLight)
				end
			end
		end
	end
	bevel(m, "Lintel", CFrame.new(-11, floorY + 16.6, 2.5), Vector3.new(3.4, 1.6, 10.5), P.stone, STONE, P.stoneLight)
	for _ = 1, 7 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(16, 22)
		local p = Vector3.new(math.cos(a) * r, 0.9, math.sin(a) * r * 0.8)
		if rng:NextNumber() < 0.5 then
			part(m, "Rubble", CFrame.new(p) * CFrame.Angles(0, a, 0), Vector3.new(2.8, 2.6, 2.6), P.stoneLight, STONE, Enum.PartType.Cylinder)
		else
			bevel(m, "Rubble", CFrame.new(p) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), a, 0), Vector3.new(3, 1.8, 2.2), P.stone, STONE)
		end
	end
	blob(m, "Drift", CFrame.new(-8, 1, -D / 2 + 1), Vector3.new(16, 4, 6), P.sand, M.Sand)
	blob(m, "Drift", CFrame.new(12, 2, 3), Vector3.new(8, 3.4, 10), P.sand, M.Sand)
	return finish(m, { Step = true, Wall = true, Column = true, Rubble = true, Lintel = true, Jamb = true })
end
function G.Obelisk(name, h)
	h = h or 22
	local m = newModel(name, 3, true)
	bevel(m, "Plinth", CFrame.new(0, 0.8, 0), Vector3.new(5.6, 1.6, 5.6), P.stoneDark, STONE, P.stoneLight)
	bevel(m, "Plinth", CFrame.new(0, 2.1, 0), Vector3.new(4.4, 1, 4.4), P.stone, STONE, P.stoneLight)
	local y = 2.6
	local w = 3.2
	for _ = 1, 3 do
		local sh = (h - 4) / 3
		part(m, "Shaft", CFrame.new(0, y + sh / 2, 0), Vector3.new(w, sh + 0.05, w), P.stone:Lerp(P.stoneLight, 0.3), STONE)
		y += sh
		w *= 0.86
	end
	local glyphs = math.max(1, math.floor((h - 8) / 3.3))
	for i = 0, 3 do
		for g = 0, glyphs - 1 do
			tiny(part(m, "Glyph", CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(0, 5 + g * 3.3, -1.58 + g * 0.2), Vector3.new(0.9, 1.6, 0.1), P.band, STONE))
		end
	end
	pyramid(m, "Cap", CFrame.new(0, y, 0), w, 2.6, P.gold, M.Metal)
	return finish(m, { Plinth = true, Shaft = true })
end
function G.Column(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, true)
	bevel(m, "Column", CFrame.new(0, 0.5, 0), Vector3.new(3.8, 1, 3.8), P.stoneDark, STONE)
	local ch = rng:NextNumber(6, 9)
	for dd = 1, 2 do
		octo(m, "Column", CFrame.new(rng:NextNumber(-0.1, 0.1), 1 + ch / 2 * (dd - 0.5), 0) * CFrame.Angles(math.rad(dd == 2 and 3 or 0), rng:NextNumber(0, 1), 0), 2.7, ch / 2 - 0.12, dd % 2 == 0 and P.stone or P.stoneLight)
	end
	for i = 1, 2 do
		part(m, "Drum", CFrame.new(3 + i * 3.2, 1.3, rng:NextNumber(-1, 1)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3) + math.rad(90), 0), Vector3.new(3, 2.6, 2.6), P.stoneLight, STONE, Enum.PartType.Cylinder)
	end
	blob(m, "Drift", CFrame.new(3, 0, 0), Vector3.new(10, 1.6, 5), P.sand, M.Sand)
	return finish(m, { Column = true, Drum = true })
end
-- giant stone feet on a pedestal: all that is left of a colossal statue
function G.StoneFeet(name)
	local m = newModel(name, 9, true)
	bevel(m, "Pedestal", CFrame.new(0, 1.6, 0), Vector3.new(16, 3.2, 11), P.stone, STONE, P.stoneLight)
	part(m, "Inscription", CFrame.new(0, 1.6, -5.55), Vector3.new(10, 1.4, 0.15), P.band, STONE)
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * 3.6
		blob(m, "Foot", CFrame.new(x, 4.6, -0.6), Vector3.new(4.6, 3, 8.4), P.stoneLight, STONE)
		for t = 0, 3 do
			tiny(blob(m, "Toe", CFrame.new(x - 1.4 + t * 0.95, 4.0, -4.6), Vector3.new(1, 1, 1.4), P.stoneLight:Lerp(P.stone, 0.2), STONE))
		end
		local shin = sx < 0 and 13 or 9
		octo(m, "Shin", CFrame.new(x, 5.5 + shin / 2, 1.4) * CFrame.Angles(math.rad(-3), 0, math.rad(sx * 2)), 4, shin, P.stone)
		part(m, "Shin", CFrame.new(x, 5.5 + shin, 1.4) * CFrame.Angles(math.rad(14), sx, math.rad(sx * 18)), Vector3.new(4.2, 1.8, 3.6), P.stoneLight, STONE)
		bevel(m, "Shin", CFrame.new(x, 6.6, 1.4), Vector3.new(4.8, 1.4, 4.8), P.stoneLight, STONE)
	end
	facet(m, "Rubble", CFrame.new(9.5, 0, 4) * CFrame.Angles(0, 0.4, 0), 4, 3, 3.4, P.stone, STONE, 0.5)
	blob(m, "Drift", CFrame.new(-6, 0.3, 4.5), Vector3.new(10, 2.4, 6), P.sand, M.Sand)
	return finish(m, { Pedestal = true, Foot = true, Shin = true, Rubble = true })
end
-- mudbrick windcatcher tower with a small domed house (caravan camp landmark)
function G.Windcatcher(name)
	local m = newModel(name, 10, true)
	bevel(m, "House", CFrame.new(-6, 4.5, 0), Vector3.new(12, 9, 11), P.adobe, STONE, P.sandLight)
	blob(m, "Dome", CFrame.new(-6, 9.2, 0), Vector3.new(9, 7, 9), P.cream, SM)
	tiny(Kit.ball(m, "Finial", Vector3.new(-6, 12.9, 0), 0.9, P.gold, M.Metal))
	part(m, "Door", CFrame.new(-6, 3.4, -5.55), Vector3.new(3.4, 6.4, 0.3), P.teal, M.WoodPlanks)
	blob(m, "Arch", CFrame.new(-6, 6.6, -5.55), Vector3.new(3.4, 2.4, 0.32), P.teal, SM)
	local stages = { { 9, 12 }, { 8, 10 }, { 7.2, 9 } }
	local y = 0
	for i, st in ipairs(stages) do
		bevel(m, "Tower", CFrame.new(4, y + st[2] / 2, 0), Vector3.new(st[1], st[2], st[1]), i % 2 == 0 and P.adobeDark or P.adobe, STONE, P.sandLight)
		y += st[2]
	end
	for side = 0, 3 do
		local cf = CFrame.new(4, 0, 0) * CFrame.Angles(0, math.rad(90 * side), 0)
		for kk = -1, 1 do
			part(m, "Vent", cf * CFrame.new(kk * 1.9, y - 3.4, -3.62), Vector3.new(1, 4.4, 0.2), rgb(70, 44, 30), SM)
		end
		for kk = -1, 1, 2 do
			part(m, "Beam", cf * CFrame.new(kk * 2.4, 13, -4.6), Vector3.new(0.5, 0.5, 2.2), P.woodDark, M.Wood)
		end
	end
	bevel(m, "Tower", CFrame.new(4, y + 0.6, 0), Vector3.new(8.2, 1.2, 8.2), P.stoneDark, STONE, P.stoneLight)
	for _, side in ipairs({ 0, 1 }) do
		local cf = CFrame.new(4, 0, 0) * CFrame.Angles(0, math.rad(90 * side + 180), 0)
		local col = side == 0 and P.red or P.teal
		part(m, "Banner", cf * CFrame.new(0, 16, -4.1), Vector3.new(2.6, 6, 0.12), col, M.Fabric)
		wedge(m, "BannerTail", cf * CFrame.new(0, 12.5, -4.1) * CFrame.Angles(0, 0, math.pi), Vector3.new(2.6, 1, 0.12), col, M.Fabric)
	end
	local win = part(m, "Window", CFrame.new(4, 19, -4.05), Vector3.new(1.6, 2.4, 0.2), P.fireHot, M.Neon)
	win.CastShadow = false
	Kit.light(win, P.light, 18, 1, false).Name = "WindowLight"
	return finish(m, { House = true, Tower = true, Dome = true })
end
-- giant fossil ribcage half buried in the sand, with a skull
function G.Ribcage(name)
	local m = newModel(name, 16, true)
	for i = 0, 6 do
		local z = -12 + i * 4
		local r = 9 - math.abs(i - 2) * 0.9
		for _, sx in ipairs({ -1, 1 }) do
			local prev = Vector3.new(sx * 1.2, r * 0.9, z)
			for kk = 1, 3 do
				local p = Vector3.new(sx * (1.2 + r * math.sin(math.rad(kk * 30))), r * 0.9 - r * (1 - math.cos(math.rad(kk * 30))) * 1.25, z)
				local cf = CFrame.lookAt((prev + p) / 2, p) * CFrame.Angles(math.rad(90), 0, 0)
				part(m, "Rib", cf, Vector3.new(0.9, (p - prev).Magnitude + 0.5, 0.9), kk == 3 and P.boneDark or P.bone, SM)
				prev = p
			end
		end
	end
	for i = 0, 8 do
		blob(m, "Spine", CFrame.new(0, 8.4 - math.abs(i - 3) * 0.25, -14 + i * 3.6), Vector3.new(2, 1.8, 2.8), i % 2 == 0 and P.bone or P.boneDark, SM)
	end
	blob(m, "Skull", CFrame.new(0, 2.4, -19) * CFrame.Angles(math.rad(-10), 0.3, math.rad(8)), Vector3.new(7, 5, 9), P.bone, SM)
	blob(m, "Snout", CFrame.new(0.6, 1.4, -24) * CFrame.Angles(0, 0.3, 0), Vector3.new(4, 2.6, 5.4), P.boneDark, SM)
	part(m, "EyeHole", CFrame.new(2.4, 3.4, -20) * CFrame.Angles(0, 0.3, 0), Vector3.new(0.3, 1.6, 2), rgb(70, 52, 40), SM)
	blob(m, "Drift", CFrame.new(0, 0.2, 0), Vector3.new(24, 3, 34), P.sand, M.Sand)
	return finish(m, { Rib = true, Skull = true })
end

-- ------------------------------------------------------------------ build all
G.Defs = {
	{ "Saguaro1", function(n) return G.Saguaro(n, 13, { { 6, 0, 3, 4 }, { 8, 180, 2.6, 3 } }, 3) end, "Plant" },
	{ "Saguaro2", function(n) return G.Saguaro(n, 16, { { 7, 90, 3.4, 5 }, { 9.5, 250, 2.8, 3.6 }, { 5.5, 10, 2.4, 2.8 } }, 5) end, "Plant" },
	{ "Saguaro3", function(n) return G.Saguaro(n, 9, { { 4.2, 140, 2.4, 2.4 } }, 9) end, "Plant" },
	{ "BarrelCactus", function(n) return G.BarrelCactus(n, 4) end, "Plant" },
	{ "PricklyPear", function(n) return G.PricklyPear(n, 6) end, "Plant" },
	{ "Palm1", function(n) return G.Palm(n, 18, 3, 2) end, "Plant" },
	{ "Palm2", function(n) return G.Palm(n, 14, 6, 8) end, "Plant" },
	{ "DeadTree", function(n) return G.DeadTree(n, 7) end, "Plant" },
	{ "Agave", function(n) return G.Agave(n, 3) end, "Plant" },
	{ "DryTuft", function(n) return G.DryTuft(n, 1) end, "Ground" },
	{ "DryTuft2", function(n) return G.DryTuft(n, 2) end, "Ground" },
	{ "Pebbles", function(n) return G.Pebbles(n, 3) end, "Ground" },
	{ "Bones", function(n) return G.Bones(n, 5) end, "Ground" },
	{ "Reeds", function(n) return G.Reeds(n, 4) end, "Ground" },
	{ "SandMound", function(n) return G.SandMound(n, 2) end, "Ground" },
	{ "RockSmall", function(n) return G.Rock(n, 0.7, 4) end, "Rock" },
	{ "RockMedium", function(n) return G.Rock(n, 1.2, 6) end, "Rock" },
	{ "RockLarge", function(n) return G.Rock(n, 2.2, 12) end, "Rock" },
	{ "Hoodoo", function(n) return G.Hoodoo(n, 16, 3) end, "Rock" },
	{ "HoodooTall", function(n) return G.Hoodoo(n, 24, 8) end, "Rock" },
	{ "Mesa", function(n) return G.Mesa(n, 46, 34, 5) end, "Rock" },
	{ "MesaSmall", function(n) return G.Mesa(n, 28, 20, 11) end, "Rock" },
	{ "Cliff", function(n) return G.Cliff(n, 3) end, "Edge" },
	{ "Cliff2", function(n) return G.Cliff(n, 8, 2) end, "Edge" },
	{ "Cliff3", function(n) return G.Cliff(n, 13, 3) end, "Edge" },
	{ "Butte", function(n) return G.Butte(n, 5) end, "Edge" },
	{ "Fence", function(n) return G.Fence(n) end, "Fence" },
	{ "LowWall", function(n) return G.LowWall(n, 3) end, "Fence" },
	{ "Planter", function(n) return G.Planter(n, 4) end, "Fence" },
	{ "GatePillar", function(n) return G.GatePillar(n) end, "Light" },
	{ "TorchPost", function(n) return G.TorchPost(n) end, "Light" },
	{ "Brazier", function(n) return G.Brazier(n) end, "Light" },
	{ "TentRed", function(n) return G.Tent(n, 3, P.red) end, "Shade" },
	{ "TentTeal", function(n) return G.Tent(n, 7, P.teal) end, "Shade" },
	{ "StallTeal", function(n) return G.MarketStall(n, 2, P.teal) end, "Shade" },
	{ "StallRed", function(n) return G.MarketStall(n, 5, P.red) end, "Shade" },
	{ "ShadePavilion", function(n) return G.ShadePavilion(n, P.red) end, "Shade" },
	{ "ShadePavilionTeal", function(n) return G.ShadePavilion(n, P.teal) end, "Shade" },
	{ "Pergola", function(n) return G.Pergola(n, 3) end, "Shade" },
	{ "Pots", function(n) return G.Pots(n, 5) end, "Prop" },
	{ "Crate", function(n) return G.Crate(n) end, "Prop" },
	{ "Barrel", function(n) return G.Barrel(n) end, "Prop" },
	{ "Rug", function(n) return G.Rug(n, P.red, P.teal) end, "Prop" },
	{ "Cart", function(n) return G.Cart(n) end, "Prop" },
	{ "BrokenCart", function(n) return G.BrokenCart(n) end, "Prop" },
	{ "Signpost", function(n) return G.Signpost(n) end, "Prop" },
	{ "Well", function(n) return G.Well(n) end, "Prop" },
	{ "BannerRed", function(n) return G.Banner(n, P.red) end, "Prop" },
	{ "BannerTeal", function(n) return G.Banner(n, P.teal) end, "Prop" },
	{ "RockArch", function(n) return G.RockArch(n, 4) end, "Landmark" },
	{ "Temple", function(n) return G.Temple(n, 6) end, "Landmark" },
	{ "Obelisk", function(n) return G.Obelisk(n, 22) end, "Landmark" },
	{ "ObeliskSmall", function(n) return G.Obelisk(n, 13) end, "Landmark" },
	{ "Column", function(n) return G.Column(n, 3) end, "Landmark" },
	{ "StoneFeet", function(n) return G.StoneFeet(n) end, "Landmark" },
	{ "Windcatcher", function(n) return G.Windcatcher(n) end, "Landmark" },
	{ "Ribcage", function(n) return G.Ribcage(n) end, "Landmark" },
}

function G.Build()
	local root = SS:FindFirstChild("ArtKit") or Instance.new("Folder")
	root.Name = "ArtKit"
	root.Parent = SS
	local old = root:FindFirstChild("Desert")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Desert"
	for _, d in ipairs(G.Defs) do
		local m = d[2](d[1])
		m:SetAttribute("Group", d[3])
		m.Parent = f
	end
	f.Parent = root
	return f
end

-- lays the kit out in rows on a sand slab far from the map (only one group when given; gap = extra spacing)
-- (re)builds only the named kit models in place; models already placed in the map are separate clones
function G.BuildOnly(names)
	local f = SS.ArtKit.Desert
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

function G.Preview(origin, group, gap)
	gap = gap or 6
	origin = origin or Vector3.new(0, 300, 4000)
	local old = workspace:FindFirstChild("ArtKitPreview")
	if old then old:Destroy() end
	local pv = Instance.new("Model")
	pv.Name = "ArtKitPreview"
	local f = SS.ArtKit.Desert
	part(pv, "Ground", CFrame.new(origin - Vector3.new(0, 1, 0)), Vector3.new(460, 2, 360), P.sand, M.Sand)
	local x, z = -200, -150
	local rowH = 0
	for _, d in ipairs(G.Defs) do
		if d[1] ~= "Butte" and (not group or d[3] == group) then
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
		local bt = f.Butte:Clone()
		bt:PivotTo(CFrame.new(origin + Vector3.new(0, -2, 330)))
		bt.Parent = pv
	end
	pv.Parent = workspace
	return pv
end

return G
