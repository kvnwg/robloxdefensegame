-- ArenaPlaza (edit-time builder): the paved square at the centre of every arena, one look per world.
-- Each world's plaza is stored as ServerStorage.WorldMaps.<Id>.Plaza; MapService swaps it in at run start
-- (worlds without a stored Plaza keep the current one). Usage (always a fresh clone, cached requires are stale):
--   local P = require(game.ServerStorage.MapTools.ArenaPlaza:Clone())
--   P.Build("Grasslands")      -> rebuilds workspace.Map.Plaza (the Edit map) in that world's style
--   P.Store("Desert")          -> rebuilds ServerStorage.WorldMaps.Desert.Plaza
--   P.StoreAll()               -> every world in STYLES, plus the Edit map's world into workspace.Map
--   P.Restore()                -> puts the old plaza (ServerStorage.ArenaPlazaBackup) back in the Edit map
-- Layout (docs/art-direction.md): a compass medallion whose main points face the 4 roads, 6 rings of radial
-- flagstones (trapezoids from a block and two flat wedges, each with a lighter inset cap: the kit's bevel),
-- a curb of dressed stones with a gap where each road comes in and low posts either side, loose stones
-- trailing into the roads, and an inlaid spawn stone with a glowing ring under Map.PlayerSpawn.
-- Everything is flat and low (tops under 0.7 studs: placement stands on the terrain at y = 0). Decorative
-- parts don't collide, take queries or cast shadows; one invisible Collider disc (top 0.42) carries players
-- and enemies, and the curb stones collide so walkers step over them.
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic

local P = {}

-- ------------------------------------------------------------------ layout (studs)
local L = {
	MedallionR = 6.6, -- outer edge of the medallion's inlay ring
	Ring0 = 7.2, Rings = 6, Depth = 4.3, Grout = 0.45, StoneLen = 5.4,
	CurbIn = 35.7, CurbDepth = 2.6, CurbLen = 7.2,
	RoadHalfWidth = 7.5, -- curb gap half-width at the curb
	GroutTop = 0.2, StoneTop = 0.32, StoneH = 0.5, CapT = 0.1, CapInset = 0.32,
	CurbTop = 0.56, CurbH = 0.8, CurbCapT = 0.12, PostTop = 1.25, PostSize = 2.3,
	LampRange = 18, LampBrightness = 1.3, -- warm pool from each post's glass at night (no shadows)
	ColliderTop = 0.42,
	SpawnR = 3.9, -- radius of the spawn stone's inlay ring
	CollarR = 4.8, -- dark dressed-stone collar around it (covers the flagstones it overlaps)
	LooseStones = 4, LooseFrom = 39.5, LooseTo = 47, -- a few broken slabs just outside each gap
}
P.Layout = L

-- ------------------------------------------------------------------ styles (palettes from docs/art-direction.md)
local STYLES = {
	Grasslands = {
		Stones = { rgb(176, 168, 154), rgb(166, 158, 146), rgb(186, 178, 164), rgb(160, 154, 148) },
		Mat = M.Slate, Under = M.Ground, Grout = rgb(94, 82, 68), Curb = rgb(134, 124, 114), CurbMat = M.Slate,
		Field = rgb(214, 204, 184), Inlay = rgb(122, 98, 72), StarLight = rgb(232, 206, 140), StarDark = rgb(176, 134, 74),
		Glow = rgb(255, 183, 102), Lamp = rgb(255, 183, 102), Accent = rgb(118, 132, 96), AccentChance = 0.07, Tint = rgb(255, 248, 232),
	},
	Desert = {
		Stones = { rgb(226, 186, 128), rgb(214, 172, 116), rgb(232, 198, 142), rgb(206, 164, 110) },
		Mat = M.Sandstone, Under = M.Sandstone, Grout = rgb(150, 108, 70), Curb = rgb(190, 130, 80), CurbMat = M.Sandstone,
		Field = rgb(240, 214, 164), Inlay = rgb(46, 139, 139), StarLight = rgb(236, 200, 120), StarDark = rgb(181, 102, 59),
		Glow = rgb(255, 154, 60), Lamp = rgb(255, 154, 60), Accent = rgb(240, 214, 160), AccentChance = 0.1, Tint = rgb(255, 244, 222),
	},
	Snow = {
		-- slate turned from lavender toward blue-grey, lamps yellower: the snow arena's light pools stay warm, not pink
		Stones = { rgb(126, 138, 160), rgb(116, 128, 150), rgb(138, 150, 170), rgb(110, 120, 142) },
		Mat = M.Slate, Under = M.Slate, Grout = rgb(66, 74, 94), Curb = rgb(92, 102, 126), CurbMat = M.Slate,
		Field = rgb(220, 232, 250), Inlay = rgb(92, 102, 126), StarLight = rgb(200, 236, 255), StarDark = rgb(110, 170, 220),
		Glow = rgb(127, 208, 255), Lamp = rgb(255, 184, 112), Accent = rgb(232, 240, 255), AccentChance = 0.14, Tint = rgb(240, 246, 255),
	},
	Swamp = {
		Stones = { rgb(104, 100, 82), rgb(94, 92, 74), rgb(114, 110, 90), rgb(88, 86, 70) },
		Mat = M.Slate, Under = M.Mud, Grout = rgb(58, 54, 42), Curb = rgb(78, 74, 60), CurbMat = M.Slate,
		Field = rgb(132, 126, 100), Inlay = rgb(78, 59, 44), StarLight = rgb(170, 220, 110), StarDark = rgb(92, 122, 58),
		Glow = rgb(166, 255, 90), Lamp = rgb(166, 255, 90), Accent = rgb(92, 122, 58), AccentChance = 0.22, Tint = rgb(236, 244, 220),
	},
	Volcano = {
		Stones = { rgb(70, 62, 64), rgb(60, 54, 56), rgb(80, 72, 72), rgb(54, 48, 52) },
		Mat = M.Basalt, Under = M.Basalt, Grout = rgb(34, 26, 30), Curb = rgb(44, 38, 40), CurbMat = M.Basalt,
		Field = rgb(92, 80, 82), Inlay = rgb(26, 20, 32), StarLight = rgb(255, 176, 74), StarDark = rgb(255, 106, 30),
		Glow = rgb(255, 106, 30), Lamp = rgb(255, 106, 30), Accent = rgb(110, 56, 40), AccentChance = 0.1, Tint = rgb(255, 228, 210),
	},
	OceanIslands = {
		Stones = { rgb(236, 218, 176), rgb(226, 206, 164), rgb(242, 228, 192), rgb(218, 198, 158) },
		Mat = M.Limestone, Under = M.Sand, Grout = rgb(170, 150, 112), Curb = rgb(196, 170, 128), CurbMat = M.Limestone,
		Field = rgb(246, 236, 210), Inlay = rgb(46, 196, 216), StarLight = rgb(255, 176, 156), StarDark = rgb(46, 160, 190),
		Glow = rgb(255, 160, 74), Lamp = rgb(255, 160, 74), Accent = rgb(210, 232, 226), AccentChance = 0.06, Tint = rgb(255, 250, 240),
	},
	HauntedForest = {
		Stones = { rgb(84, 80, 100), rgb(74, 70, 90), rgb(94, 90, 110), rgb(68, 64, 82) },
		Mat = M.Slate, Under = M.Ground, Grout = rgb(40, 36, 52), Curb = rgb(60, 56, 74), CurbMat = M.Slate,
		Field = rgb(110, 104, 128), Inlay = rgb(40, 36, 52), StarLight = rgb(200, 170, 255), StarDark = rgb(130, 92, 200),
		Glow = rgb(180, 140, 255), Lamp = rgb(255, 196, 106), Accent = rgb(70, 90, 74), AccentChance = 0.14, Tint = rgb(236, 230, 255),
	},
	SkyRealm = {
		Stones = { rgb(240, 238, 248), rgb(230, 228, 240), rgb(246, 244, 252), rgb(222, 220, 234) },
		Mat = M.Marble, Under = M.Limestone, Grout = rgb(200, 170, 96), Curb = rgb(214, 212, 228), CurbMat = M.Marble,
		Field = rgb(250, 248, 255), Inlay = rgb(255, 204, 80), StarLight = rgb(255, 226, 140), StarDark = rgb(214, 160, 60),
		Glow = rgb(255, 230, 160), Lamp = rgb(255, 230, 160), Accent = nil, AccentChance = 0, Tint = rgb(255, 252, 240),
	},
}
P.Styles = STYLES

-- ------------------------------------------------------------------ part helpers
local UP = Vector3.yAxis

local function deco(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function block(parent, name, cf, size, col, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or SM
	deco(p)
	p.Parent = parent
	return p
end

local function flatWedge(parent, name, cf, size, col, mat)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = col
	w.Material = mat or SM
	deco(w)
	w.Parent = parent
	return w
end

-- vertical disc: centre (x, z), top at y = top, thickness h
local function disc(parent, name, x, z, d, top, h, col, mat)
	local p = block(parent, name, CFrame.new(x, top - h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h, d, d), col, mat)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Flat trapezoid: depth d along r (outward), half-width hi at the inner edge and ho at the outer edge (along t),
-- centred on c (x, z), top at y = top, thickness h. Block for the middle, a flat right-angled wedge each side.
local function trap(parent, name, c, t, r, hi, ho, d, top, h, col, mat)
	local y = top - h / 2
	local centre = Vector3.new(c.X, y, c.Z)
	local e = ho - hi
	if e < 0.08 then
		block(parent, name, CFrame.fromMatrix(centre, t, UP), Vector3.new(hi + ho, h, d), col, mat)
		return
	end
	block(parent, name, CFrame.fromMatrix(centre, t, UP), Vector3.new(hi * 2, h, d), col, mat)
	-- WedgePart: full height at local +Z, zero at -Z. Local X = thickness (vertical), Y = along t, Z = along r:
	-- the right angle sits at (inner half-width, outer edge) and the slope runs to the outer corner.
	local off = hi + e / 2
	flatWedge(parent, name, CFrame.fromMatrix(centre + t * off, UP, t, r), Vector3.new(h, e, d), col, mat)
	flatWedge(parent, name, CFrame.fromMatrix(centre - t * off, -UP, -t, r), Vector3.new(h, e, d), col, mat)
end

-- A flagstone: body trapezoid plus a lighter inset cap on top (the kit's bevel).
local function stone(parent, c, t, r, hi, ho, d, top, h, col, mat, capT, inset, tint)
	trap(parent, "Stone", c, t, r, hi, ho, d, top, h, col, mat)
	if hi - inset > 0.15 and d - 2 * inset > 0.3 then
		trap(parent, "Cap", c, t, r, hi - inset, ho - inset, d - 2 * inset, top + capT, capT, col:Lerp(tint, 0.18), mat)
	end
end

-- One half of a compass point: a right triangle with its right angle at the medallion centre,
-- one leg of length len along dir and the other of width w along side.
local function starHalf(parent, centre, dir, side, len, w, top, thick, col)
	local pos = Vector3.new(centre.X, top - thick / 2, centre.Z) + side * (w / 2) + dir * (len / 2)
	flatWedge(parent, "Star", CFrame.fromMatrix(pos, side:Cross(-dir), side, -dir), Vector3.new(thick, w, len), col, SM)
end

local function compass(parent, centre, rot, scale, top, s)
	-- 4 main points (toward the roads) and 4 short diagonal ones, each split light / dark like a real compass rose
	for i = 0, 7 do
		local a = rot + i * math.pi / 4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-math.sin(a), 0, math.cos(a))
		local main = i % 2 == 0
		local len = (main and 5.5 or 3.3) * scale
		local w = (main and 1.15 or 0.75) * scale
		local tp = main and top or top - 0.02
		starHalf(parent, centre, dir, side, len, w, tp, 0.08, s.StarLight)
		starHalf(parent, centre, dir, -side, len, w, tp, 0.08, s.StarDark)
	end
	disc(parent, "Boss", centre.X, centre.Z, 1.5 * scale, top + 0.04, 0.12, s.StarDark, SM)
	disc(parent, "BossTop", centre.X, centre.Z, 0.8 * scale, top + 0.07, 0.1, s.StarLight, SM)
end

-- ------------------------------------------------------------------ road angles
local function circMean90(angles)
	-- circular mean of the angles modulo 90 degrees (radians in, radians out)
	local sx, sy = 0, 0
	for _, a in ipairs(angles) do
		local q = (a % (math.pi / 2)) * 4
		sx += math.cos(q)
		sy += math.sin(q)
	end
	return math.atan2(sy, sx) / 4
end

local function roadAngles(spawns)
	local list = {}
	if spawns then
		for _, s in ipairs(spawns:GetChildren()) do
			local p = s:IsA("BasePart") and s.Position or (s:IsA("Model") and s:GetPivot().Position)
			if p and Vector3.new(p.X, 0, p.Z).Magnitude > 50 then table.insert(list, math.atan2(p.Z, p.X)) end
		end
	end
	if #list == 0 then list = { 0, math.pi / 2, math.pi, -math.pi / 2 } end
	return list, circMean90(list)
end

local function angDist(a, b)
	local d = (a - b) % (2 * math.pi)
	return math.min(d, 2 * math.pi - d)
end

-- ------------------------------------------------------------------ build
function P.Make(worldId, spawns, spawnPos)
	local s = STYLES[worldId] or STYLES.Grasslands
	local rng = Random.new(#worldId * 7919 + 17)
	local roads, rot = roadAngles(spawns)
	local f = Instance.new("Folder")
	f.Name = "Plaza"
	f:SetAttribute("World", worldId)
	f:SetAttribute("Builder", "ArenaPlaza")
	-- grass terrain grows its blades up through the thin stones: MapService turns the Grass voxels within
	-- UnderR of the centre into UnderMat when the world loads
	f:SetAttribute("UnderMat", s.Under.Name)
	f:SetAttribute("UnderR", L.CurbIn + L.CurbDepth + 1.5)

	-- stone colour: one of the palette's shades, a little weathered towards the grout; a few carry the
	-- world's accent (moss, sand, frost...) and a few are older, darker stones
	local function shade()
		local c = s.Stones[rng:NextInteger(1, #s.Stones)]
		local roll = rng:NextNumber()
		if s.Accent and roll < s.AccentChance then
			return c:Lerp(s.Accent, rng:NextNumber(0.25, 0.42))
		elseif roll > 0.9 then
			return c:Lerp(s.Grout, rng:NextNumber(0.14, 0.24))
		end
		return c:Lerp(s.Grout, rng:NextNumber(0, 0.07))
	end

	-- collider: the one surface players and enemies stand on (decor around it is CanQuery false)
	local outer = L.CurbIn + L.CurbDepth
	local col = disc(f, "Collider", 0, 0, outer * 2, L.ColliderTop, 1.2, s.Grout, SM)
	col.Transparency = 1
	col.CanCollide = true
	col.CanQuery = true

	-- grout bed under the rings
	disc(f, "Grout", 0, 0, L.CurbIn * 2, L.GroutTop, 0.8, s.Grout, s.Mat)

	-- medallion (compass rose; main points face the roads)
	local med = Instance.new("Model")
	med.Name = "Medallion"
	med.Parent = f
	disc(med, "Inlay", 0, 0, L.MedallionR * 2, 0.40, 0.4, s.Inlay, SM)
	disc(med, "Field", 0, 0, L.MedallionR * 2 - 1.4, 0.42, 0.4, s.Field, s.Mat)
	disc(med, "Line", 0, 0, 8.6, 0.43, 0.4, s.Inlay, SM)
	disc(med, "Field", 0, 0, 8.0, 0.44, 0.4, s.Field, s.Mat)
	compass(med, Vector3.zero, rot, 1, 0.48, s)

	-- spawn stone position (rings skip the stones it covers)
	local sp = spawnPos and Vector3.new(spawnPos.X, 0, spawnPos.Z)
	local clear = L.CollarR - 2.2 -- stones further out are only partly covered: the collar hides their ends

	-- rings of flagstones (running bond: odd rings offset half a stone)
	local rings = Instance.new("Model")
	rings.Name = "Rings"
	rings.Parent = f
	for k = 0, L.Rings - 1 do
		local ri = L.Ring0 + k * (L.Depth + L.Grout)
		local ro = ri + L.Depth
		local rm = (ri + ro) / 2
		local n = math.max(8, 4 * math.floor(2 * math.pi * rm / (4 * L.StoneLen) + 0.5))
		local dA = 2 * math.pi / n
		local half = dA / 2
		local off = rot + ((k % 2 == 1) and half or 0)
		local ci, co = ri * math.cos(half), ro * math.cos(half)
		local hi, ho = ri * math.sin(half) - L.Grout / 2, ro * math.sin(half) - L.Grout / 2
		local ring = Instance.new("Model")
		ring.Name = "Ring" .. (k + 1)
		ring.Parent = rings
		for i = 0, n - 1 do
			local a = off + i * dA + rng:NextNumber(-0.006, 0.006)
			local r = Vector3.new(math.cos(a), 0, math.sin(a))
			local t = Vector3.new(-math.sin(a), 0, math.cos(a))
			local c = r * ((ci + co) / 2)
			if not (sp and (c - sp).Magnitude < clear) then
				local top = L.StoneTop + rng:NextNumber(-0.015, 0.015)
				stone(ring, c, t, r, hi, ho, co - ci, top, L.StoneH, shade(), s.Mat, L.CapT, L.CapInset, s.Tint)
			end
		end
	end

	-- curb with gaps at the roads; posts either side of each gap
	local curb = Instance.new("Model")
	curb.Name = "Curb"
	curb.Parent = f
	do
		local ri, ro = L.CurbIn, L.CurbIn + L.CurbDepth
		local rm = (ri + ro) / 2
		local n = math.max(16, 4 * math.floor(2 * math.pi * rm / (4 * L.CurbLen) + 0.5))
		local dA = 2 * math.pi / n
		local half = dA / 2
		local ci, co = ri * math.cos(half), ro * math.cos(half)
		local hi, ho = ri * math.sin(half) - 0.22, ro * math.sin(half) - 0.22
		local gapHalf = math.atan(L.RoadHalfWidth / rm)
		for i = 0, n - 1 do
			local a = rot + half + i * dA
			local open = false
			for _, ra in ipairs(roads) do
				if angDist(a, ra) < gapHalf + half * 0.5 then open = true end
			end
			if not open then
				local r = Vector3.new(math.cos(a), 0, math.sin(a))
				local t = Vector3.new(-math.sin(a), 0, math.cos(a))
				local c = r * ((ci + co) / 2)
				local cc = s.Curb:Lerp(s.Grout, rng:NextNumber(0, 0.12))
				trap(curb, "CurbStone", c, t, r, hi, ho, co - ci, L.CurbTop, L.CurbH, cc, s.CurbMat)
				trap(curb, "Cap", c, t, r, hi - 0.3, ho - 0.3, co - ci - 0.6, L.CurbTop + L.CurbCapT, L.CurbCapT, cc:Lerp(s.Tint, 0.2), s.CurbMat)
			end
		end
		for _, part in ipairs(curb:GetChildren()) do
			if part.Name == "CurbStone" then
				part.CanCollide = true
				part.CanQuery = true
			end
		end
		-- posts: low square stones at both ends of each gap
		for _, ra in ipairs(roads) do
			for _, sgn in ipairs({ -1, 1 }) do
				local a = ra + sgn * (gapHalf + math.atan((L.PostSize / 2 + 0.2) / rm))
				local r = Vector3.new(math.cos(a), 0, math.sin(a))
				local t = Vector3.new(-math.sin(a), 0, math.cos(a))
				local c = r * rm
				local ps = L.PostSize
				local pcol = s.Curb:Lerp(s.Grout, 0.18)
				local ph = L.PostTop + 0.25
				local p = block(curb, "Post", CFrame.fromMatrix(Vector3.new(c.X, L.PostTop - ph / 2, c.Z), t, UP), Vector3.new(ps, ph, ps), pcol, s.CurbMat)
				p.CanCollide = true
				p.CanQuery = true
				p.CastShadow = true
				local top = L.PostTop
				block(curb, "PostCap", CFrame.fromMatrix(Vector3.new(c.X, top + 0.07, c.Z), t, UP), Vector3.new(ps - 0.4, 0.14, ps - 0.4), pcol:Lerp(s.Tint, 0.22), s.CurbMat)
				-- a low lamp: glowing glass in a dark frame under a small stone lid, lighting the plaza edge at night
				local lampCol = s.Lamp or s.Glow
				-- Neon blooms pale: the glass gets a more saturated copy of the light's colour
				local lh, ls, lv = lampCol:ToHSV()
				local glassCol = Color3.fromHSV(lh, math.min(1, ls * 1.35 + 0.1), lv * 0.95)
				block(curb, "LampFrame", CFrame.fromMatrix(Vector3.new(c.X, top + 0.14 + 0.2, c.Z), t, UP), Vector3.new(1.25, 0.4, 1.25), s.Inlay:Lerp(rgb(30, 26, 24), 0.5), SM)
				local glass = block(curb, "LampGlass", CFrame.fromMatrix(Vector3.new(c.X, top + 0.14 + 0.2, c.Z), t, UP), Vector3.new(1.32, 0.26, 0.9), glassCol, M.Neon)
				block(curb, "LampGlass", CFrame.fromMatrix(Vector3.new(c.X, top + 0.14 + 0.2, c.Z), t, UP), Vector3.new(0.9, 0.26, 1.32), glassCol, M.Neon)
				block(curb, "LampLid", CFrame.fromMatrix(Vector3.new(c.X, top + 0.54 + 0.08, c.Z), t, UP), Vector3.new(1.6, 0.16, 1.6), pcol:Lerp(s.Tint, 0.1), s.CurbMat)
				block(curb, "LampLid", CFrame.fromMatrix(Vector3.new(c.X, top + 0.7 + 0.06, c.Z), t, UP), Vector3.new(0.9, 0.12, 0.9), pcol:Lerp(s.Tint, 0.25), s.CurbMat)
				Kit.light(glass, lampCol, L.LampRange, L.LampBrightness, false)
			end
		end
	end

	-- loose stones trailing into each road (sunk into the ground, fewer and smaller further out)
	local loose = Instance.new("Model")
	loose.Name = "RoadStones"
	loose.Parent = f
	for _, ra in ipairs(roads) do
		local r = Vector3.new(math.cos(ra), 0, math.sin(ra))
		local t = Vector3.new(-math.sin(ra), 0, math.cos(ra))
		for j = 1, L.LooseStones do
			local u = (j - 0.5) / L.LooseStones
			local dist = L.LooseFrom + (L.LooseTo - L.LooseFrom) * u + rng:NextNumber(-1, 1)
			if rng:NextNumber() > u * 0.75 then
				local lat = rng:NextNumber(-1, 1) * (L.RoadHalfWidth - 2.5)
				local c = r * dist + t * lat
				local sz = 2.6 - 0.9 * u + rng:NextNumber(-0.3, 0.3)
				local yaw = ra + rng:NextNumber(-0.5, 0.5)
				-- sunk into the road: only a low lip shows, and the stones are dirtier the further out they lie
				local cf = CFrame.new(c.X, -0.06, c.Z) * CFrame.Angles(0, -yaw, 0)
				local w, d = sz * rng:NextNumber(0.8, 1.15), sz * rng:NextNumber(0.75, 1)
				local cc = shade():Lerp(s.Grout, 0.35 + 0.2 * u)
				block(loose, "Stone", cf, Vector3.new(w, 0.3, d), cc, s.Mat)
				block(loose, "Cap", cf * CFrame.new(0, 0.19, 0), Vector3.new(w - 0.4, 0.08, d - 0.4), cc:Lerp(s.Tint, 0.12), s.Mat)
			end
		end
	end

	-- spawn stone: raised inlaid disc with a glowing ring and a small compass
	if sp then
		local m = Instance.new("Model")
		m.Name = "SpawnStone"
		m.Parent = f
		local d = L.SpawnR * 2
		disc(m, "Collar", sp.X, sp.Z, L.CollarR * 2, 0.44, 0.5, s.Curb, s.CurbMat)
		disc(m, "Inlay", sp.X, sp.Z, d, 0.46, 0.5, s.Inlay, SM)
		disc(m, "Field", sp.X, sp.Z, d - 0.8, 0.48, 0.5, s.Field, s.Mat)
		local glow = disc(m, "GlowRing", sp.X, sp.Z, d - 2.2, 0.50, 0.5, s.Glow, M.Neon)
		glow.Transparency = 0.35
		disc(m, "Centre", sp.X, sp.Z, d - 2.7, 0.51, 0.5, s.Field:Lerp(s.Tint, 0.15), s.Mat)
		compass(m, sp, rot, 0.38, 0.55, s)
	end
	return f
end

local function spawnPos()
	local sp = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("PlayerSpawn")
	return sp and sp.Position
end

local function backupOld()
	local old = workspace.Map:FindFirstChild("Plaza")
	if old and not old:GetAttribute("Builder") and not SS:FindFirstChild("ArenaPlazaBackup") then
		local b = old:Clone()
		b.Name = "ArenaPlazaBackup"
		b.Parent = SS
	end
end

-- hide the bare SpawnLocation (the spawn stone marks it now)
local function quietSpawn()
	local sp = workspace.Map:FindFirstChild("PlayerSpawn")
	if not sp then return end
	if sp:GetAttribute("OrigColor") == nil then
		sp:SetAttribute("OrigColor", sp.Color)
		sp:SetAttribute("OrigTransparency", sp.Transparency)
	end
	sp.Transparency = 1
	sp.CanCollide = false
	sp.CanQuery = false
	sp.CastShadow = false
	for _, d in ipairs(sp:GetChildren()) do
		if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
	end
end

-- Rebuilds the Edit map's plaza in a world's style.
function P.Build(worldId)
	backupOld()
	local f = P.Make(worldId, workspace.Map:FindFirstChild("EnemySpawns"), spawnPos())
	local old = workspace.Map:FindFirstChild("Plaza")
	if old then old:Destroy() end
	f.Parent = workspace.Map
	quietSpawn()
	return f
end

-- Rebuilds a stored world's plaza (its own road angles).
function P.Store(worldId)
	local w = SS.WorldMaps:FindFirstChild(worldId)
	assert(w, "no stored map for " .. worldId)
	local f = P.Make(worldId, w:FindFirstChild("EnemySpawns"), spawnPos())
	local old = w:FindFirstChild("Plaza")
	if old then old:Destroy() end
	f.Parent = w
	return f
end

function P.StoreAll()
	local done = {}
	for id in pairs(STYLES) do
		if SS.WorldMaps:FindFirstChild(id) then
			P.Store(id)
			table.insert(done, id)
		end
	end
	P.Build(workspace.Map:GetAttribute("World") or "Grasslands")
	table.sort(done)
	return done
end

function P.Restore()
	local b = SS:FindFirstChild("ArenaPlazaBackup")
	assert(b, "no backup")
	local old = workspace.Map:FindFirstChild("Plaza")
	if old then old:Destroy() end
	local c = b:Clone()
	c.Name = "Plaza"
	c.Parent = workspace.Map
	local sp = workspace.Map:FindFirstChild("PlayerSpawn")
	if sp and sp:GetAttribute("OrigColor") then
		sp.Transparency = sp:GetAttribute("OrigTransparency") or 0
		sp.CanCollide = true
		sp.CanQuery = true
	end
	for _, w in ipairs(SS.WorldMaps:GetChildren()) do
		local p = w:FindFirstChild("Plaza")
		if p then p:Destroy() end
	end
end

return P
