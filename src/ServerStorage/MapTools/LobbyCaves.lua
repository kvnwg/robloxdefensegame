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

-- shell parts hidden per building (they would stick out of the rock)
local SHELL = {
	DiceShop = { "Roof", "Ridge", "Gable", "Awning", "SignFrame", "Sign", "RoofDie", "Beam" },
	Museum = { "Roof", "Skylight", "Pediment", "Medallion", "Frieze", "FriezeTrim" },
}

-- caves: Base = centre of the mouth at floor level on the face plane, Out = direction toward the plaza
local CAVES = {
	{
		Name = "DiceShopCave", Building = "DiceShop", Base = Vector3.new(-90, 60, 1700), Out = Vector3.new(1, 0, 0),
		A = 44, B = 50, Top = 76, Depth = 84, Seed = 11,
		Title = "DICE SHOP", Sub = "More Luck for every roll",
	},
	{
		Name = "IndexCave", Building = "Museum", Base = Vector3.new(91, 60, 1700), Out = Vector3.new(-1, 0, 0),
		A = 48, B = 52, Top = 78, Depth = 84, Seed = 23,
		Title = "ITEM INDEX", Sub = "Every item you have rolled",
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

local function buildCave(root, c)
	local rng = Random.new(c.Seed)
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
				if not insideMouth(c, uu, vv, pass == 1 and 10 or 6) and (pass == 1 or rng:NextNumber() < 0.55) then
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
		local s = Vector3.new(arc * rng:NextNumber(1.15, 1.5), rng:NextNumber(6, 9), rng:NextNumber(9, 12))
		local p = rock(rim, rng, frame * CFrame.new(0, 0, -rng:NextNumber(1, 2.5)) * localCf * tilt(rng, 7), s, RIM, ey > 0.8, 0.2)
		p.Name = "RimStone"
		-- 4) glowing ice lining just inside the rim, going into the cave
		for d, w in ipairs({ 5, 13, 21, 29, 37, 45, 53 }) do
			local shrink = 1 - 0.035 * (d - 1)
			local lpos = Vector3.new(ex * (c.A - 1) * shrink, ey * (c.B - 1) * shrink, w)
			local lcf = CFrame.fromMatrix(lpos, tangent, radial)
			local l = part(lining, {
				Name = "Ice", CFrame = frame * lcf * tilt(rng, 5),
				Size = Vector3.new(arc * rng:NextNumber(1.1, 1.3), rng:NextNumber(4, 7), 9),
				Material = Enum.Material.Glacier, Color = pick(rng, ICE), CastShadow = false,
			})
			l.Reflectance = 0.05
		end
	end

	-- back of the cave: a glowing ice wall closing the vault above the building
	for i = 1, 26 do
		local uu = rng:NextNumber(-c.A * 0.8, c.A * 0.8)
		local vv = rng:NextNumber(c.B * 0.45, c.B * 0.85)
		part(lining, {
			Name = "IceBack", CFrame = frame * CFrame.new(uu, vv, 56 + rng:NextNumber(0, 4)) * tilt(rng, 20),
			Size = Vector3.new(rng:NextNumber(10, 16), rng:NextNumber(8, 14), 6), Material = Enum.Material.Glacier,
			Color = pick(rng, ICE), CastShadow = false,
		})
	end

	-- 5) icicle fringe hanging under the arch (chunky tapered stacks, rotated 45 degrees)
	local m = 22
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

	-- 6) glow inside the mouth
	local glowAnchor = part(model, {
		Name = "Glow", CFrame = frame * CFrame.new(0, c.B * 0.55, 10), Size = Vector3.new(1, 1, 1),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness, pl.Shadows = GLOW, 46, 2.2, false
	pl.Parent = glowAnchor
	for _, s in ipairs({ -1, 1 }) do
		local a = part(model, {
			Name = "GlowSide", CFrame = frame * CFrame.new(s * c.A * 0.7, 10, 8), Size = Vector3.new(1, 1, 1),
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
		})
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = GLOW, 28, 1.4, false
		l.Parent = a
	end

	-- 7) floating glowing label in the mouth (fixed in the world, like the reference)
	local board = part(model, {
		Name = "Label", CFrame = frame * CFrame.new(0, c.B * 0.7, -6), Size = Vector3.new(c.A * 1.25, 11, 0.2),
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
	title.Size = UDim2.fromScale(1, 0.66)
	title.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	title.Text = c.Title
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(235, 247, 255)
	title.Parent = sg
	local tg = Instance.new("UIGradient")
	tg.Rotation = 90
	tg.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 210, 255))
	tg.Parent = title
	local ts = Instance.new("UIStroke")
	ts.Color, ts.Thickness, ts.Transparency = Color3.fromRGB(40, 120, 230), 6, 0.15
	ts.Parent = title
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromScale(0.1, 0.68)
	sub.Size = UDim2.fromScale(0.8, 0.3)
	sub.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	sub.Text = c.Sub
	sub.TextScaled = true
	sub.TextColor3 = Color3.fromRGB(215, 236, 255)
	sub.Parent = sg
	local ss = Instance.new("UIStroke")
	ss.Color, ss.Thickness, ss.Transparency = Color3.fromRGB(30, 80, 160), 3, 0.3
	ss.Parent = sub

	-- small rubble and crystals at the foot of the face
	for i = 1, 14 do
		local u = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(c.A + 4, c.A + 10)
		do
			rock(face, rng, at(u, 0.5, rng:NextNumber(4, 9)) * tilt(rng, 25), Vector3.new(rng:NextNumber(2, 4), rng:NextNumber(1.5, 3), rng:NextNumber(2, 4)))
		end
	end
	for i = 1, 8 do
		local s = i % 2 == 0 and 1 or -1
		local u = s * rng:NextNumber(c.A + 3, c.A + 9)
		local h = rng:NextNumber(4, 9)
		part(face, {
			Name = "Crystal", CFrame = at(u, h / 2, rng:NextNumber(2, 6)) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), math.rad(45), math.rad(rng:NextNumber(-20, 20))),
			Size = Vector3.new(h * 0.22, h, h * 0.22), Material = Enum.Material.Glass, Color = Color3.fromHex("8fc8ff"), Transparency = 0.2,
			CanCollide = false, CastShadow = false,
		})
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
	end
	return n
end

return LobbyCaves
