-- LobbyCaves (edit-time tool): carves the lobby's Dice Shop and Item Index into the cove's cliff wall.
-- Reference (user's lobby video): a huge arched cave mouth that is part of the cliff itself, a fringe of
-- icicles along the arch, a softly glowing ice lining inside, snow on the tops, and big glowing labels
-- floating in the mouth. Palette = the cove's own (slate greys, snow, pale ice), so wall and door read
-- as one mass.
--   require(game.ServerStorage.MapTools.LobbyCaves:Clone()).Build()   -- rebuilds workspace.Lobby.Caves
-- Building shell parts that would poke through the rock (roofs, signs, awnings) are moved to
-- ServerStorage.LobbyShellBackup (Restore() puts them back).

local ServerStorage = game:GetService("ServerStorage")

local LobbyCaves = {}

local ROCK = { Color3.fromHex("555a62"), Color3.fromHex("646a73"), Color3.fromHex("646a73"), Color3.fromHex("737982"), Color3.fromHex("818791") }
local RIM = { Color3.fromHex("737982"), Color3.fromHex("818791"), Color3.fromHex("8c929b"), Color3.fromHex("9fb2c6"), Color3.fromHex("b4c8dc") }
local ICE = { Color3.fromHex("bfe0ff"), Color3.fromHex("a9d4ff"), Color3.fromHex("d6ecff") }
local ICICLE = { Color3.fromHex("e3f1ff"), Color3.fromHex("cfe6ff"), Color3.fromHex("f2f8ff") }
local SNOW = Color3.fromHex("f5f9ff")
local GLOW = Color3.fromRGB(130, 200, 255)
local hex = Color3.fromHex

-- Each area has its own theme (user request 2026-12-14); the snowy cliff around them stays the same so
-- every door still reads as part of the wall.
local THEMES = {
	Ice = {
		Rim = RIM, RimMat = Enum.Material.Slate, RimTilt = 7, RimFacet = 0.2, RimSnow = true,
		Lining = ICE, LiningMat = Enum.Material.Glacier, Glow = GLOW, Fringe = "Icicles", Foot = "Crystals",
		Font = Enum.Font.LuckiestGuy, TitleTop = Color3.new(1, 1, 1), TitleBottom = Color3.fromRGB(150, 210, 255),
		TitleStroke = Color3.fromRGB(40, 120, 230), SubColor = Color3.fromRGB(215, 236, 255), SubStroke = Color3.fromRGB(30, 80, 160),
	},
	-- Item Index: a classical museum front set into the cliff (marble arch, gold keystone and trim,
	-- columns, entablature and pediment, red banners, warm gallery light)
	Museum = {
		Rim = { hex("f1ece2"), hex("e7e0d2"), hex("ddd5c4") }, RimMat = Enum.Material.Marble, RimTilt = 0, RimFacet = 0, RimSnow = false,
		Uniform = true, Keystone = true, GoldTrim = true,
		Lining = { hex("c9b99a"), hex("bfae8e"), hex("d2c3a6") }, LiningMat = Enum.Material.Marble, Glow = Color3.fromRGB(255, 214, 160), GlowScale = 0.35,
		Fringe = "None", Foot = "None", Decor = "Temple",
		Font = Enum.Font.Merriweather, TitleTop = hex("fff6d8"), TitleBottom = hex("e0b04a"), TitleStroke = hex("4a2c0c"),
		SubColor = hex("f6ead0"), SubStroke = hex("3a2410"),
	},
	-- Dice Shop: a lucky-dice theatre (lobby-luxury r3): a deep plum velvet marquee arch with gold piping and one ring
	-- of warm bulbs, crowned by a single pair of big rounded dice showing a lucky seven, a small dice cluster at one
	-- foot, a dark velvet vault. (It was an arch of 16 tumbled white and red dice: the loudest thing in the lobby.)
	Dice = {
		Rim = { hex("3d2254"), hex("40245a"), hex("3a2150") }, RimMat = Enum.Material.SmoothPlastic, RimTilt = 0, RimFacet = 0, RimSnow = false,
		Uniform = true, Keystone = true, Marquee = true, Crest = "Dice",
		Lining = { hex("2f1a47"), hex("311b4a"), hex("2d1944") }, LiningMat = Enum.Material.Fabric, SmoothLining = true,
		Glow = Color3.fromRGB(196, 128, 255), GlowScale = 0.6,
		Fringe = "Bulbs", Foot = "DiceCluster",
		Interior = {
			BackWall = hex("3b2454"), SideWall = hex("3b2454"), Wainscot = hex("281634"), Pillar = hex("2a1838"),
			Ceiling = hex("1f1229"), Floor = hex("3c1d3e"), Step = hex("2e1a3c"), Step2 = hex("33203f"), Step3 = hex("33203f"),
			Mat = hex("b8283a"),
		},
		Font = Enum.Font.LuckiestGuy, TitleTop = hex("fff3b0"), TitleBottom = hex("ffb52e"), TitleStroke = hex("3a1a5c"),
		SubColor = hex("ffe9b8"), SubStroke = hex("2a1240"),
	},
}
local GOLD = hex("d9ad3c")

-- shell parts hidden per building (they would stick out of the rock)
local SHELL = {
	DiceShop = { "Roof", "Ridge", "Gable", "Awning", "SignFrame", "Sign", "RoofDie", "Beam" },
	Museum = { "Roof", "Skylight", "Pediment", "Medallion", "Frieze", "FriezeTrim", "Terrace", "TierTrim", "TierPlaque" },
}

-- caves: Base = centre of the mouth at floor level on the face plane, Out = direction toward the plaza
local CAVES = {
	{
		Name = "DiceShopCave", Building = "DiceShop", Base = Vector3.new(-90, 60, 1700), Out = Vector3.new(1, 0, 0),
		A = 44, B = 50, Top = 76, Depth = 84, Seed = 11,
		Title = "DICE SHOP", Sub = "More Luck for every roll", Theme = "Dice",
	},
	{
		Name = "IndexCave", Building = "Museum", Base = Vector3.new(91, 60, 1700), Out = Vector3.new(-1, 0, 0),
		A = 48, B = 52, Top = 78, Depth = 84, Seed = 23,
		Title = "ITEM INDEX", Sub = "The rarest finds in the realm", Theme = "Museum",
	},
}

local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function rock(parent, rng, cf, size, colors, snowTop, facet)
	local p
	if facet and rng:NextNumber() < facet then
		-- faceted chunk (the cove's cliffs are built from corner wedges too)
		p = Instance.new(rng:NextNumber() < 0.6 and "CornerWedgePart" or "WedgePart")
		p.Anchored = true
		p.Name = "Rock"
		p.CFrame = cf * CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90), 0)
		p.Size = size
		p.Material = Enum.Material.Slate
		p.Color = pick(rng, colors or ROCK)
		p.Parent = parent
		return p -- no snow slab on a slope
	end
	p = part(parent, {
		Name = "Rock", CFrame = cf, Size = size, Material = Enum.Material.Slate, Color = pick(rng, colors or ROCK),
	})
	if snowTop then
		part(parent, {
			Name = "Snow", CFrame = cf * CFrame.new(0, size.Y / 2 + 0.5, 0), Size = Vector3.new(size.X * 0.92, 1.2, size.Z * 0.92),
			Material = Enum.Material.Snow, Color = SNOW, CastShadow = false,
		})
	end
	return p
end

local function tilt(rng, deg)
	return CFrame.Angles(math.rad(rng:NextNumber(-deg, deg)), math.rad(rng:NextNumber(-deg, deg)), math.rad(rng:NextNumber(-deg, deg)))
end

-- silhouette of the face top: highest in the middle, falling off to the sides, with bumps
-- The cave is a promontory: the front face is only as wide as the mouth (+ Shoulder), then the sides
-- recede steeply into the cliffs (Recede studs back per stud sideways) so the world portals and their
-- lamps either side stand in front of it.
local SHOULDER, RECEDE = 4, 6
local function sideU(c, w) -- half width of the massif at depth w behind the face
	return c.A + SHOULDER + w / RECEDE
end

local function topAt(c, u, rng)
	local k = math.abs(u) / (c.A + 34)
	return c.Top - 26 * k ^ 1.6 + rng:NextNumber(-3, 3)
end

local function insideMouth(c, u, v, pad)
	local a, b = c.A + pad, c.B + pad
	return v < 0 and math.abs(u) < a or (u / a) ^ 2 + (v / b) ^ 2 < 1
end

-- dice (Dice theme): rounded toy dice (core slabs + edge cylinders + corner balls) with pips on the named faces
-- (Front = toward the plaza (-Z), Top = +Y, Left = -X, Right = +X)
local IVORY, DIE_RED = hex("f3eee2"), hex("c8303b")
local PIP_DARK, PIP_LIGHT = hex("2b1838"), hex("fff8ec")
local PIPS = {
	{ { 0, 0 } }, { { -1, -1 }, { 1, 1 } }, { { -1, -1 }, { 0, 0 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } },
}
local function bigDie(parent, cf, d, color, pipColor, faces)
	local m = Instance.new("Model")
	m.Name = "Die"
	m.Parent = parent
	local r = d * 0.13
	local core, h = d - 2 * r, d / 2 - r
	for _, size in ipairs({ Vector3.new(d, core, core), Vector3.new(core, d, core), Vector3.new(core, core, d) }) do
		part(m, { Name = "Body", CFrame = cf, Size = size, Material = Enum.Material.SmoothPlastic, Color = color })
	end
	for _, a in ipairs({ -1, 1 }) do
		for _, b in ipairs({ -1, 1 }) do
			for _, e in ipairs({
				cf * CFrame.new(0, a * h, b * h),
				cf * CFrame.new(a * h, 0, b * h) * CFrame.Angles(0, 0, math.rad(90)),
				cf * CFrame.new(a * h, b * h, 0) * CFrame.Angles(0, math.rad(90), 0),
			}) do
				part(m, { Name = "Edge", CFrame = e, Size = Vector3.new(core, 2 * r, 2 * r), Shape = Enum.PartType.Cylinder, Material = Enum.Material.SmoothPlastic, Color = color })
			end
			for _, k in ipairs({ -1, 1 }) do
				part(m, { Name = "Corner", CFrame = cf * CFrame.new(a * h, b * h, k * h), Size = Vector3.one * 2 * r, Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = color })
			end
		end
	end
	local sp = d * 0.26
	local FACE = {
		Front = function(x, y) return cf * CFrame.new(x, y, -(d / 2 - 0.1)) * CFrame.Angles(0, math.rad(90), 0) end,
		Top = function(x, y) return cf * CFrame.new(x, d / 2 - 0.1, y) * CFrame.Angles(0, 0, math.rad(90)) end,
		Left = function(x, y) return cf * CFrame.new(-(d / 2 - 0.1), y, x) end,
		Right = function(x, y) return cf * CFrame.new(d / 2 - 0.1, y, x) end,
	}
	for faceName, count in pairs(faces) do
		local dia = count == 1 and d * 0.27 or d * 0.17
		for _, pp in ipairs(PIPS[count]) do
			part(m, {
				Name = "Pip", CFrame = FACE[faceName](pp[1] * sp, pp[2] * sp), Size = Vector3.new(0.3, dia, dia), Shape = Enum.PartType.Cylinder,
				Material = Enum.Material.SmoothPlastic, Color = pipColor, CanCollide = false, CastShadow = false,
			})
		end
	end
	return m
end

-- height of the meadow (terrain) in front of a cave mouth, relative to the cave's Base
local function groundV(c)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local p = c.Base + c.Out * 8
	local hit = workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position.Y - c.Base.Y or 0
end

-- the lobby floor is terrain (lobby-luxury): carve it out of a building's floor (Floor and Step footprint) so the
-- meadow and its grass don't fill the shop; the carved columns end just under the floor part, in path material
local function carveFloor(building)
	local b = workspace.Lobby:FindFirstChild(building)
	if not b then return 0 end
	local parts = {}
	for _, n in ipairs({ "Floor", "Step" }) do
		local p = b:FindFirstChild(n)
		if p and p:IsA("BasePart") then table.insert(parts, p) end
	end
	if #parts == 0 then return 0 end
	local lo, hi = Vector3.new(math.huge, 0, math.huge), Vector3.new(-math.huge, 0, -math.huge)
	for _, p in ipairs(parts) do
		lo = Vector3.new(math.min(lo.X, p.Position.X - p.Size.Magnitude / 2), 0, math.min(lo.Z, p.Position.Z - p.Size.Magnitude / 2))
		hi = Vector3.new(math.max(hi.X, p.Position.X + p.Size.Magnitude / 2), 0, math.max(hi.Z, p.Position.Z + p.Size.Magnitude / 2))
	end
	-- smooth terrain draws its surface about 2 studs above the filled voxel height (measured: filled to 60 -> 62.0),
	-- so fill to 2.5 under the floor bottom: the surface ends up just under the floor part
	local top = parts[1].Position.Y - parts[1].Size.Y / 2 - 2.5
	local y0 = math.floor((top - 8) / 4) * 4
	local region = Region3.new(Vector3.new(math.floor(lo.X / 4) * 4, y0, math.floor(lo.Z / 4) * 4), Vector3.new(math.ceil(hi.X / 4) * 4, y0 + 24, math.ceil(hi.Z / 4) * 4))
	local terrain = workspace.Terrain
	local mats, occs = terrain:ReadVoxels(region, 4)
	local n = 0
	for x = 1, mats.Size.X do
		for z = 1, mats.Size.Z do
			local px, pz = region.CFrame.X - region.Size.X / 2 + (x - 0.5) * 4, region.CFrame.Z - region.Size.Z / 2 + (z - 0.5) * 4
			local inside = false
			for _, p in ipairs(parts) do
				local l = p.CFrame:PointToObjectSpace(Vector3.new(px, p.Position.Y, pz))
				if math.abs(l.X) <= p.Size.X / 2 and math.abs(l.Z) <= p.Size.Z / 2 then inside = true end
			end
			if inside then
				for y = 1, mats.Size.Y do
					local vy0 = y0 + (y - 1) * 4
					local fill = math.clamp((top - vy0) / 4, 0, 1)
					occs[x][y][z] = fill
					mats[x][y][z] = fill > 0 and Enum.Material.Salt or Enum.Material.Air
				end
				n += 1
			end
		end
	end
	terrain:WriteVoxels(region, 4, mats, occs)
	return n
end

-- the building inside a cave takes the cave theme's colours (old colour kept in CaveOrigColor)
local function paintInterior(building, colors)
	local b = workspace.Lobby:FindFirstChild(building)
	if not (b and colors) then return end
	for _, ch in ipairs(b:GetChildren()) do
		local col = ch:IsA("BasePart") and colors[ch.Name]
		if col then
			if ch:GetAttribute("CaveOrigColor") == nil then ch:SetAttribute("CaveOrigColor", ch.Color) end
			ch.Color = col
		end
	end
end

local function buildCave(root, c)
	local rng = Random.new(c.Seed)
	local th = THEMES[c.Theme or "Ice"]
	local model = Instance.new("Model")
	model.Name = c.Name
	model.Parent = root
	local frame = CFrame.lookAt(c.Base, c.Base + c.Out) -- LookVector = out; local -Z = toward the plaza, +Z = into the rock
	local function at(u, v, w)
		return frame * CFrame.new(u, v, -w) -- w > 0: out of the face
	end
	local face = Instance.new("Folder", model)
	face.Name = "Face"
	local body = Instance.new("Folder", model)
	body.Name = "Body"
	local rim = Instance.new("Folder", model)
	rim.Name = "Rim"
	local lining = Instance.new("Folder", model)
	lining.Name = "Lining"
	local icicles = Instance.new("Folder", model)
	icicles.Name = "Icicles"

	-- 1) face: overlapping faceted chunks around the mouth
	-- big slabs first (the mass), then smaller faceted chunks on top of them so the face reads as
	-- broken cliff, not masonry
	for pass = 1, 2 do
		local step = pass == 1 and 15 or 10
		local half = c.A + SHOULDER + 3
		local u = -half
		while u <= half do
			local top = topAt(c, u, rng)
			local v = -3 + (pass == 2 and rng:NextNumber(0, 6) or 0)
			while v <= top do
				local uu, vv = u + rng:NextNumber(-4, 4), v + rng:NextNumber(-3, 3)
				local templeHole = th.Decor == "Temple" and math.abs(uu) < c.A + 26 and vv < c.B + 26
				if not templeHole and not insideMouth(c, uu, vv, pass == 1 and 10 or 6) and (pass == 1 or rng:NextNumber() < 0.55) then
					local s = pass == 1 and Vector3.new(rng:NextNumber(15, 22), rng:NextNumber(13, 20), rng:NextNumber(10, 14))
						or Vector3.new(rng:NextNumber(6, 11), rng:NextNumber(5, 10), rng:NextNumber(5, 8))
					local isTop = v + step > top
					local w = pass == 1 and rng:NextNumber(-2, 1) or rng:NextNumber(1, 4)
					rock(face, rng, at(uu, vv, w) * tilt(rng, pass == 1 and 10 or 22), s, nil, isTop, pass == 2 and 0.6 or 0.25)
				end
				v += step * rng:NextNumber(0.75, 1.05)
			end
			u += step * rng:NextNumber(0.8, 1.1)
		end
	end
	-- jagged peaks along the top, snow-capped (the reference's ice spires)
	local u = -(c.A + SHOULDER)
	while u < c.A + SHOULDER do
		local top = topAt(c, u, rng)
		local h = rng:NextNumber(14, 30) * (1 - 0.4 * math.abs(u) / (c.A + SHOULDER))
		local wdt = rng:NextNumber(9, 15)
		local cf = at(u, top + h / 2 - 4, rng:NextNumber(-6, 6)) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-10, 10)))
		local base = rock(face, rng, cf, Vector3.new(wdt, h, wdt * rng:NextNumber(0.7, 1)))
		-- faceted tip: a rotated cube corner on top, snow on it
		local tip = wdt * 0.72
		local t = part(face, {
			Name = "PeakTip", CFrame = cf * CFrame.new(0, h / 2 + tip * 0.25, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)),
			Size = Vector3.new(tip, tip, tip), Material = Enum.Material.Snow, Color = SNOW,
		})
		u += rng:NextNumber(12, 20)
	end

	-- 2) body: the massif behind the face, up to the cliffs (top surface + side walls)
	for w = 6, c.Depth, 10 do
		local rise = math.min(w / c.Depth, 1) * 14
		local half = sideU(c, w)
		-- top cover
		local u = -half
		while u <= half do
			local top = topAt(c, u, rng) + rise
			local s = Vector3.new(rng:NextNumber(12, 17), rng:NextNumber(10, 14), rng:NextNumber(12, 16))
			rock(body, rng, at(u + rng:NextNumber(-2, 2), top - 5, -w) * tilt(rng, 16), s, nil, rng:NextNumber() < 0.5, 0.45)
			u += rng:NextNumber(10, 14)
		end
		-- receding side walls down to the ground (faceted, like the cove's cliffs)
		for _, sgn in ipairs({ -1, 1 }) do
			local top = topAt(c, half, rng) + rise
			local v = -3
			while v < top - 6 do
				local s = Vector3.new(rng:NextNumber(9, 12), rng:NextNumber(10, 15), rng:NextNumber(11, 14))
				rock(body, rng, at(sgn * (half - 3 + rng:NextNumber(-1.5, 1)), v, -w) * tilt(rng, 12), s, nil, false, 0.4)
				v += rng:NextNumber(9, 12)
			end
		end
		-- a mountain peak now and then so the top is not a flat plateau
		if rng:NextNumber() < 0.55 then
			local pu = rng:NextNumber(-half * 0.8, half * 0.8)
			local top = topAt(c, pu, rng) + rise
			local h = rng:NextNumber(18, 36)
			local wdt = rng:NextNumber(14, 22)
			local cf = at(pu, top + h / 2 - 6, -w) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-6, 6)))
			rock(body, rng, cf, Vector3.new(wdt, h, wdt))
			part(body, {
				Name = "PeakTip", CFrame = cf * CFrame.new(0, h / 2 + wdt * 0.2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)),
				Size = Vector3.new(wdt * 0.72, wdt * 0.72, wdt * 0.72), Material = Enum.Material.Snow, Color = SNOW,
			})
		end
	end

	-- 3) arch rim: chunky voussoir stones along the mouth (radial), lighter rock
	local n = 30
	for i = 0, n do
		local t = i / n * math.pi
		local ex, ey = math.cos(t), math.sin(t)
		local pos = Vector3.new(ex * (c.A + 3), ey * (c.B + 3), 0)
		local radial = Vector3.new(ex / c.A, ey / c.B, 0).Unit
		local tangent = Vector3.new(-radial.Y, radial.X, 0)
		local arc = math.pi * (c.A + c.B) / 2 / n
		local localCf = CFrame.fromMatrix(pos, tangent, radial)
		do
			local s = th.Uniform and Vector3.new(arc * 1.04, 7, 10) or Vector3.new(arc * rng:NextNumber(1.15, 1.5), rng:NextNumber(6, 9), rng:NextNumber(9, 12))
			local isKey = th.Keystone and i == n / 2
			if isKey then s = Vector3.new(arc * 1.5, 10, 11) end
			local p = rock(rim, rng, frame * CFrame.new(0, 0, th.Uniform and -1.5 or -rng:NextNumber(1, 2.5)) * localCf * tilt(rng, th.RimTilt),
				s, th.Rim, th.RimSnow and ey > 0.8, th.RimFacet)
			p.Name = "RimStone"
			p.Material = th.RimMat
			if isKey and not th.Crest then
				part(rim, {
					Name = "KeyMedallion", CFrame = frame * CFrame.new(0, 0, -7.2) * localCf * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(90), 0),
					Size = Vector3.new(0.6, 5, 5), Shape = Enum.PartType.Cylinder, Material = Enum.Material.Foil, Color = GOLD, CastShadow = false,
				})
			end
			if th.Marquee then
				-- gold piping along the inner and outer edge of the band's front face
				for _, off in ipairs({ -0.35, 6.35 }) do
					part(rim, {
						Name = "Piping", CFrame = frame * CFrame.new(0, 0, -6.75) * CFrame.fromMatrix(Vector3.new(ex * (c.A + off), ey * (c.B + off), 0), tangent, radial),
						Size = Vector3.new(arc * (1 + off / c.A) * 1.06, 0.7, 0.5), Material = Enum.Material.Foil, Color = GOLD, CastShadow = false,
					})
				end
			end
			if th.GoldTrim then
				part(rim, {
					Name = "GoldTrim", CFrame = frame * CFrame.new(0, 0, -1) * CFrame.fromMatrix(Vector3.new(ex * (c.A - 0.3), ey * (c.B - 0.3), 0), tangent, radial),
					Size = Vector3.new(arc * 1.08, 0.7, 1.4), Material = Enum.Material.Foil, Color = GOLD, CastShadow = false,
				})
			end
		end
		-- 4) glowing ice lining just inside the rim, going into the cave
		for d, w in ipairs({ 5, 13, 21, 29, 37, 45, 53 }) do
			local shrink = 1 - 0.035 * (d - 1)
			local lpos = Vector3.new(ex * (c.A - 1) * shrink, ey * (c.B - 1) * shrink, w)
			local lcf = CFrame.fromMatrix(lpos, tangent, radial)
			local l = part(lining, {
				Name = "Lining", CFrame = frame * lcf * tilt(rng, (th.Uniform or th.SmoothLining) and 0 or 5),
				Size = Vector3.new(arc * rng:NextNumber(1.1, 1.3), (th.Uniform or th.SmoothLining) and 5 or rng:NextNumber(4, 7), 9),
				Material = th.LiningMat, Color = pick(rng, th.Lining), CastShadow = false,
			})
			l.Reflectance = 0.05
		end
	end

	-- back of the cave: a glowing ice wall closing the vault above the building
	for i = 1, 26 do
		local uu = rng:NextNumber(-c.A * 0.8, c.A * 0.8)
		local vv = rng:NextNumber(c.B * 0.45, c.B * 0.85)
		part(lining, {
			Name = "LiningBack", CFrame = frame * CFrame.new(uu, vv, 56 + rng:NextNumber(0, 4)) * tilt(rng, (th.Uniform or th.SmoothLining) and 0 or 20),
			Size = Vector3.new(rng:NextNumber(10, 16), rng:NextNumber(8, 14), 6), Material = th.LiningMat,
			Color = pick(rng, th.Lining), CastShadow = false,
		})
	end

	-- 5) icicle fringe hanging under the arch (chunky tapered stacks, rotated 45 degrees)
	local m = th.Fringe == "Icicles" and 22 or 0
	for i = 1, m - 1 do
		local t = i / m * math.pi
		local ex, ey = math.cos(t), math.sin(t)
		if ey > 0.35 and rng:NextNumber() < 0.85 then
			local len = rng:NextNumber(4, 7) + 14 * ey ^ 4 * rng:NextNumber(0.35, 1)
			local topPos = Vector3.new(ex * (c.A - 0.5), ey * (c.B - 0.5), rng:NextNumber(-1, 2))
			local w0 = rng:NextNumber(2.6, 4.2) * (0.8 + 0.4 * ey)
			local y = 0
			for k = 1, 3 do
				local h = len * ({ 0.45, 0.33, 0.22 })[k]
				local wk = w0 * ({ 1, 0.62, 0.32 })[k]
				part(icicles, {
					Name = "Icicle", CFrame = frame * CFrame.new(topPos + Vector3.new(0, -y - h / 2, 0)) * CFrame.Angles(0, math.rad(45), 0),
					Size = Vector3.new(wk, h, wk), Material = Enum.Material.Glass, Color = pick(rng, ICICLE),
					Transparency = 0.15, CanCollide = false, CastShadow = false,
				})
				y += h
			end
		end
	end

	-- gold marquee bulbs along the inside of the arch (Dice)
	if th.Fringe == "Bulbs" then
		local nb = 34
		for i = 0, nb do
			local t = i / nb * math.pi
			local ex, ey = math.cos(t), math.sin(t)
			local b = part(icicles, {
				Name = "Bulb", CFrame = frame * CFrame.new(ex * (c.A + 3), ey * (c.B + 3), -6.95), Size = Vector3.new(1.15, 1.15, 1.15),
				Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = hex("ffc45a"), CanCollide = false, CastShadow = false,
			})
			if i % 6 == 0 then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = hex("ffbf5e"), 12, 0.8, false
				l.Parent = b
			end
		end
	end

	-- crest over the keystone: one pair of big rounded dice, a lucky seven (6 + 1) toward the plaza
	if th.Crest == "Dice" then
		local top = c.B + 6.5
		bigDie(rim, at(-4.4, top + 3.9, 4.2) * CFrame.Angles(0, math.rad(16), math.rad(14)), 8.6, IVORY, PIP_DARK, { Front = 6, Top = 5, Left = 3 })
		bigDie(rim, at(4.9, top + 3.1, 3.4) * CFrame.Angles(0, math.rad(-20), math.rad(-11)), 7.6, DIE_RED, PIP_LIGHT, { Front = 1, Top = 4, Right = 2 })
	end

	-- classical temple front around the arch (Museum)
	if th.Decor == "Temple" then
		local deco = Instance.new("Folder", model)
		deco.Name = "Temple"
		local H = c.B + 10
		local colU = c.A + 6 -- kept narrow: the side world portals must stay visible from the plaza
		local marble = { hex("f1ece2"), hex("e7e0d2") }
		for _, sgn in ipairs({ -1, 1 }) do
			local u = sgn * colU
			part(deco, { Name = "Plinth", CFrame = at(u, 1.2, 4), Size = Vector3.new(8, 2.4, 8), Material = Enum.Material.Marble, Color = marble[1] })
			part(deco, {
				Name = "Column", CFrame = at(u, 2.4 + (H - 5) / 2, 4) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(H - 5, 5.4, 5.4),
				Shape = Enum.PartType.Cylinder, Material = Enum.Material.Marble, Color = marble[2],
			})
			part(deco, { Name = "GoldBand", CFrame = at(u, 4, 4) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(0.8, 5.8, 5.8),
				Shape = Enum.PartType.Cylinder, Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
			part(deco, { Name = "Capital", CFrame = at(u, H - 1.3, 4), Size = Vector3.new(8, 2.6, 8), Material = Enum.Material.Marble, Color = marble[1] })
			-- red banner with a gold edge, hanging beside the arch
			local bu = sgn * colU -- banners hang on the column fronts
			part(deco, { Name = "Banner", CFrame = at(bu, H - 13, 7.0), Size = Vector3.new(6, 22, 0.3), Material = Enum.Material.Fabric, Color = hex("8c1c24") })
			part(deco, { Name = "BannerTrim", CFrame = at(bu, H - 24.3, 7.1), Size = Vector3.new(6.2, 0.7, 0.35), Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
			part(deco, { Name = "BannerRod", CFrame = at(bu, H - 1.6, 7.2) * CFrame.Angles(0, 0, 0), Size = Vector3.new(7.4, 0.5, 0.5), Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
			part(deco, { Name = "BannerEmblem", CFrame = at(bu, H - 11, 7.25) * CFrame.Angles(0, 0, math.rad(45)), Size = Vector3.new(2.6, 2.6, 0.2),
				Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
		end
		local W = 2 * (colU + 5)
		part(deco, { Name = "Entablature", CFrame = at(0, H + 4, 4), Size = Vector3.new(W, 8, 9), Material = Enum.Material.Marble, Color = marble[1] })
		part(deco, { Name = "Architrave", CFrame = at(0, H + 0.4, 8.6), Size = Vector3.new(W - 2, 0.8, 0.4), Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
		part(deco, { Name = "Cornice", CFrame = at(0, H + 8.6, 4.5), Size = Vector3.new(W + 3, 1.2, 10), Material = Enum.Material.Marble, Color = marble[2] })
		-- pediment (two wedges meeting at the top)
		local ph = 15
		for _, sgn in ipairs({ -1, 1 }) do
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.Name = "Pediment"
			w.Size = Vector3.new(6, ph, W / 2 + 1.5)
			w.CFrame = at(sgn * (W / 4 + 0.75), H + 9.2 + ph / 2, 4) * CFrame.Angles(0, math.rad(sgn < 0 and 90 or -90), 0)
			w.Material = Enum.Material.Marble
			w.Color = marble[1]
			w.Parent = deco
		end
		-- marble wall between the columns around the arch (spandrels), row by row
		local v = 0
		while v < H do
			local rowH = 3
			local vc = v + rowH / 2
			local edge = vc < c.B + 7 and (c.A + 7) * math.sqrt(math.max(0, 1 - (vc / (c.B + 7)) ^ 2)) or 0
			local from, to = edge, colU - 2.5
			if to > from + 0.5 then
				for _, sgn in ipairs({ -1, 1 }) do
					part(deco, {
						Name = "Spandrel", CFrame = at(sgn * (from + to) / 2, vc, 0.5), Size = Vector3.new(to - from, rowH + 0.02, 3),
						Material = Enum.Material.Marble, Color = (math.floor(v / rowH) % 2 == 0) and marble[1] or marble[2],
					})
				end
			end
			v += rowH
		end
		part(deco, { Name = "PedimentMedallion", CFrame = at(0, H + 14, 7.2) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.6, 6.5, 6.5),
			Shape = Enum.PartType.Cylinder, Material = Enum.Material.Foil, Color = GOLD, CastShadow = false })
		for _, sgn in ipairs({ -1, 1 }) do
			local l = Instance.new("SpotLight")
			local a = part(deco, { Name = "FacadeLight", CFrame = at(sgn * colU, 0.5, 9) * CFrame.Angles(math.rad(80), 0, 0), Size = Vector3.new(1, 1, 1),
				Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
			l.Color, l.Range, l.Brightness, l.Angle, l.Shadows = hex("ffd9a0"), 45, 0.9, 40, false
			l.Face = Enum.NormalId.Front
			l.Parent = a
		end
	end

	-- 6) glow inside the mouth
	local glowAnchor = part(model, {
		Name = "Glow", CFrame = frame * CFrame.new(0, c.B * 0.55, 10), Size = Vector3.new(1, 1, 1),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness, pl.Shadows = th.Glow, 46, 2.2 * (th.GlowScale or 1), false
	pl.Parent = glowAnchor
	for _, s in ipairs({ -1, 1 }) do
		local a = part(model, {
			Name = "GlowSide", CFrame = frame * CFrame.new(s * c.A * 0.7, 10, 8), Size = Vector3.new(1, 1, 1),
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
		})
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = th.Glow, 28, 1.4 * (th.GlowScale or 1), false
		l.Parent = a
	end

	-- 7) floating glowing label in the mouth (fixed in the world, like the reference)
	local inscribed = th.Decor == "Temple" -- museum: gold letters on the entablature, no subtitle
	local board = part(model, {
		Name = "Label",
		CFrame = inscribed and at(0, c.B + 14.2, 8.75) or frame * CFrame.new(0, c.B * 0.7, -6),
		Size = inscribed and Vector3.new(2 * (c.A + 25) - 8, 6.6, 0.2) or Vector3.new(c.A * 1.25, 11, 0.2),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Name = "LabelGui"
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 9 -- TextScaled caps at 100 px: few pixels per stud keeps the letters big
	sg.MaxDistance = 400
	sg.Parent = board
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = inscribed and UDim2.fromScale(1, 1) or UDim2.fromScale(1, 0.66)
	title.FontFace = Font.fromEnum(th.Font)
	title.Text = c.Title
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(235, 247, 255)
	title.Parent = sg
	local tg = Instance.new("UIGradient")
	tg.Rotation = 90
	tg.Color = ColorSequence.new(th.TitleTop, th.TitleBottom)
	tg.Parent = title
	local ts = Instance.new("UIStroke")
	ts.Color, ts.Thickness, ts.Transparency = th.TitleStroke, inscribed and 2 or 6, inscribed and 0.4 or 0.15
	ts.Parent = title
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromScale(0.1, 0.68)
	sub.Size = UDim2.fromScale(0.8, 0.3)
	sub.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	sub.Text = c.Sub
	sub.Visible = not inscribed
	sub.TextScaled = true
	sub.TextColor3 = th.SubColor
	sub.Parent = sg
	local ss = Instance.new("UIStroke")
	ss.Color, ss.Thickness, ss.Transparency = th.SubStroke, 3, 0.3
	ss.Parent = sub

	-- small rubble and crystals at the foot of the face
	for i = 1, 14 do
		local u = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(c.A + 4, c.A + 10)
		do
			rock(face, rng, at(u, 0.5, rng:NextNumber(4, 9)) * tilt(rng, 25), Vector3.new(rng:NextNumber(2, 4), rng:NextNumber(1.5, 3), rng:NextNumber(2, 4)))
		end
	end
	for i = 1, (th.Foot == "Crystals" and 8 or 0) do
		local s = i % 2 == 0 and 1 or -1
		local u = s * rng:NextNumber(c.A + 3, c.A + 9)
		local h = rng:NextNumber(4, 9)
		part(face, {
			Name = "Crystal", CFrame = at(u, h / 2, rng:NextNumber(2, 6)) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), math.rad(45), math.rad(rng:NextNumber(-20, 20))),
			Size = Vector3.new(h * 0.22, h, h * 0.22), Material = Enum.Material.Glass, Color = Color3.fromHex("8fc8ff"), Transparency = 0.2,
			CanCollide = false, CastShadow = false,
		})
	end
	-- a small cluster of rounded dice at one foot of the arch, sitting on the meadow (Dice)
	if th.Foot == "DiceCluster" then
		local g = groundV(c)
		-- big enough to stand clear of the meadow grass (about 1.5 studs of each die is hidden in it)
		bigDie(face, at(-(c.A + 3.5), g + 3.6, 5.5) * CFrame.Angles(0, math.rad(28), 0), 7, IVORY, PIP_DARK, { Front = 4, Top = 2, Left = 5 })
		bigDie(face, at(-(c.A - 3.4), g + 2.4, 9.5) * CFrame.Angles(math.rad(-6), math.rad(-34), math.rad(10)), 4.6, DIE_RED, PIP_LIGHT, { Front = 5, Top = 3, Right = 6 })
		bigDie(face, at(c.A + 4, g + 2.3, 6) * CFrame.Angles(0, math.rad(-22), 0), 4.4, IVORY, PIP_DARK, { Front = 3, Top = 1, Right = 2 })
	end
	return model
end

local function hideShell()
	local backup = ServerStorage:FindFirstChild("LobbyShellBackup") or Instance.new("Folder")
	backup.Name = "LobbyShellBackup"
	backup.Parent = ServerStorage
	for bname, names in pairs(SHELL) do
		local b = workspace.Lobby:FindFirstChild(bname)
		if b then
			local keep = {}
			for _, n in ipairs(names) do keep[n] = true end
			local folder = backup:FindFirstChild(bname) or Instance.new("Folder")
			folder.Name = bname
			folder.Parent = backup
			for _, ch in ipairs(b:GetChildren()) do
				if keep[ch.Name] then ch.Parent = folder end
			end
		end
	end
end

function LobbyCaves.Restore()
	local backup = ServerStorage:FindFirstChild("LobbyShellBackup")
	if backup then
		for _, folder in ipairs(backup:GetChildren()) do
			local b = workspace.Lobby:FindFirstChild(folder.Name)
			if b then
				for _, ch in ipairs(folder:GetChildren()) do ch.Parent = b end
			end
		end
		backup:Destroy()
	end
	local old = workspace.Lobby:FindFirstChild("Caves")
	if old then old:Destroy() end
	for _, c in ipairs(CAVES) do
		local b = workspace.Lobby:FindFirstChild(c.Building)
		for _, ch in ipairs(b and b:GetChildren() or {}) do
			local col = ch:GetAttribute("CaveOrigColor")
			if col then
				ch.Color = col
				ch:SetAttribute("CaveOrigColor", nil)
			end
		end
	end
end

function LobbyCaves.Build()
	local old = workspace.Lobby:FindFirstChild("Caves")
	if old then old:Destroy() end
	hideShell()
	local root = Instance.new("Model")
	root.Name = "Caves"
	root.Parent = workspace.Lobby
	local n = 0
	for _, c in ipairs(CAVES) do
		local m = buildCave(root, c)
		n += #m:GetDescendants()
		carveFloor(c.Building)
		paintInterior(c.Building, THEMES[c.Theme].Interior)
	end
	return n
end

return LobbyCaves
