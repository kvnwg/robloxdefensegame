-- LobbyBuilder: edit-time builder for workspace.Lobby (Luxury pass 2, premium lobby).
-- Run from the command bar / MCP with a fresh clone (cached requires are stale):
--   require(game.ServerStorage.MapTools.LobbyBuilder:Clone()).Build()
-- Builds a floating island hub around Data.Lobby.Layout.Center: plaza + fountain, party pads Pad1-Pad6
-- (names, 14x1x14 size, Label attachment kept for PartyService), LobbySpawn, lamps, trees, flowers, a
-- cloud ring, the walk-in Dice Shop (one glowing pedestal + die per Data.Dice entry), the Item Index
-- museum hall (stands are built per player on the client by LobbyMuseum), three leaderboard boards
-- (screens filled by LeaderboardController) and one giant portal per world (art + lock by LobbyPortals).
-- Replaces the old workspace.Lobby. The Lobby model is Persistent (streaming).

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")

local LobbyBuilder = {}

local Lobby, Worlds, Dice, Rarities, NumberFormat
local C
local count = 0

local SMOOTH = Enum.SurfaceType.Smooth
local MAT = Enum.Material
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function load()
	Lobby = require(Data.Lobby:Clone())
	Worlds = require(Data.Worlds:Clone())
	Dice = require(Data.Dice:Clone())
	Rarities = require(Data.Rarities:Clone())
	NumberFormat = require(RS.Shared.Util.NumberFormat:Clone())
	C = Lobby.Layout.Center
	count = 0
end

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function part(parent, props)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface = SMOOTH
	p.BottomSurface = SMOOTH
	p.Material = MAT.SmoothPlastic
	if props.Shape then p.Shape = props.Shape end
	for k, v in pairs(props) do
		if k ~= "ClassName" and k ~= "Shape" then p[k] = v end
	end
	p.Parent = parent
	count += 1
	return p
end

local function block(parent, name, cf, size, color, mat, extra)
	local props = { Name = name, CFrame = cf, Size = size, Color = color, Material = mat or MAT.SmoothPlastic }
	if extra then for k, v in pairs(extra) do props[k] = v end end
	return part(parent, props)
end

-- vertical cylinder centred at cf
local function cyl(parent, name, cf, radius, height, color, mat, extra)
	local props = {
		Name = name, Shape = Enum.PartType.Cylinder, CFrame = cf * UPRIGHT,
		Size = Vector3.new(height, radius * 2, radius * 2), Color = color, Material = mat or MAT.SmoothPlastic,
	}
	if extra then for k, v in pairs(extra) do props[k] = v end end
	return part(parent, props)
end

local function ball(parent, name, pos, d, color, mat, extra)
	local props = { Name = name, Shape = Enum.PartType.Ball, CFrame = CFrame.new(pos), Size = Vector3.new(d, d, d), Color = color, Material = mat or MAT.SmoothPlastic }
	if extra then for k, v in pairs(extra) do props[k] = v end end
	return part(parent, props)
end

local DECOR = { CanCollide = false, CanQuery = false, CanTouch = false }
local GLOW = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local function with(a, b)
	local t = {}
	for k, v in pairs(a) do t[k] = v end
	for k, v in pairs(b or {}) do t[k] = v end
	return t
end

local function polar(deg, r, y)
	local a = math.rad(deg)
	return Vector3.new(C.X + math.sin(a) * r, C.Y + (y or 0), C.Z + math.cos(a) * r)
end

-- CFrame at angle/radius looking at the plaza centre (front = towards the centre, local +Z = outwards)
local function facing(deg, r, y)
	local p = polar(deg, r, y)
	return CFrame.lookAt(p, Vector3.new(C.X, p.Y, C.Z))
end

local function light(parent, color, range, brightness, class)
	local l = Instance.new(class or "PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

-- SurfaceGui with one big label
local function sign(p, face, text, color, opts)
	opts = opts or {}
	local g = Instance.new("SurfaceGui")
	g.Name = opts.Name or "SignGui"
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = opts.PPS or 25
	g.LightInfluence = 0
	g.Brightness = opts.Brightness or 1.2
	g.MaxDistance = opts.MaxDistance or 300
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.RichText = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeColor3 = rgb(12, 8, 30)
	l.TextStrokeTransparency = opts.Stroke or 0.1
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = l
	l.Parent = g
	g.Parent = p
	return g, l
end

------------------------------------------------------------------------------ dice
local PIPS = {
	{ { 0.5, 0.5 } },
	{ { 0.25, 0.25 }, { 0.75, 0.75 } },
	{ { 0.25, 0.25 }, { 0.5, 0.5 }, { 0.75, 0.75 } },
	{ { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.25, 0.75 }, { 0.75, 0.75 } },
	{ { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.5, 0.5 }, { 0.25, 0.75 }, { 0.75, 0.75 } },
	{ { 0.25, 0.22 }, { 0.75, 0.22 }, { 0.25, 0.5 }, { 0.75, 0.5 }, { 0.25, 0.78 }, { 0.75, 0.78 } },
}
local FACES = {
	{ Enum.NormalId.Front, 1 }, { Enum.NormalId.Back, 6 }, { Enum.NormalId.Top, 2 },
	{ Enum.NormalId.Bottom, 5 }, { Enum.NormalId.Right, 3 }, { Enum.NormalId.Left, 4 },
}

-- per-die look (colour, material, pip colour); anything missing falls back to the tier colour
local DIE_LOOKS = {
	Wooden = { Color = rgb(176, 122, 70), Material = MAT.Wood, Pip = rgb(60, 36, 20) },
	Stone = { Color = rgb(150, 150, 156), Material = MAT.Slate, Pip = rgb(40, 40, 46) },
	Iron = { Color = rgb(170, 176, 188), Material = MAT.Metal, Pip = rgb(40, 44, 54) },
	Gold = { Color = rgb(255, 200, 60), Material = MAT.Metal, Pip = rgb(110, 70, 10), Reflectance = 0.15 },
	Emerald = { Color = rgb(50, 200, 110), Pip = rgb(235, 255, 240), Reflectance = 0.15 },
	Sapphire = { Color = rgb(60, 110, 240), Pip = rgb(235, 240, 255), Reflectance = 0.15 },
	Ruby = { Color = rgb(220, 40, 64), Pip = rgb(255, 235, 235), Reflectance = 0.15 },
	Amethyst = { Color = rgb(160, 90, 230), Pip = rgb(250, 235, 255), Reflectance = 0.15 },
	Obsidian = { Color = rgb(36, 28, 52), Pip = rgb(190, 120, 255), PipGlow = true },
	Crystal = { Color = rgb(190, 240, 255), Material = MAT.Glass, Transparency = 0.15, Pip = rgb(40, 120, 200) },
	Platinum = { Color = rgb(226, 230, 238), Material = MAT.Metal, Pip = rgb(60, 70, 90), Reflectance = 0.2 },
	Diamond = { Color = rgb(200, 246, 255), Material = MAT.Glass, Transparency = 0.1, Pip = rgb(30, 110, 200) },
	Starsteel = { Color = rgb(80, 92, 140), Material = MAT.Metal, Pip = rgb(150, 220, 255), PipGlow = true },
	Moonstone = { Color = rgb(212, 222, 255), Pip = rgb(90, 110, 200) },
	Sunfire = { Color = rgb(255, 140, 40), Pip = rgb(255, 245, 180), PipGlow = true },
	Aurora = { Color = rgb(110, 240, 200), Pip = rgb(240, 120, 255), PipGlow = true },
	Eclipse = { Color = rgb(22, 20, 28), Pip = rgb(255, 200, 80), PipGlow = true },
	Nebula = { Color = rgb(120, 60, 200), Pip = rgb(255, 160, 240), PipGlow = true },
	Quasar = { Color = rgb(50, 190, 255), Pip = rgb(255, 255, 255), PipGlow = true },
	Pulsar = { Color = rgb(255, 90, 200), Pip = rgb(255, 255, 255), PipGlow = true },
	Singularity = { Color = rgb(10, 10, 16), Pip = rgb(170, 90, 255), PipGlow = true },
	Chrono = { Color = rgb(255, 222, 120), Material = MAT.Metal, Pip = rgb(90, 50, 10), Reflectance = 0.2 },
	Astral = { Color = rgb(150, 180, 255), Pip = rgb(255, 255, 255), PipGlow = true },
	Omniverse = { Color = rgb(64, 36, 150), Pip = rgb(120, 255, 255), PipGlow = true },
	Infinity = { Color = rgb(250, 250, 255), Pip = rgb(255, 120, 220), PipGlow = true, Rainbow = true },
}

local function makeDie(parent, name, cf, s, look, edgeColor)
	local m = Instance.new("Model")
	m.Name = name
	local core = part(m, with(DECOR, {
		Name = "Core", CFrame = cf, Size = Vector3.new(s, s, s), Color = look.Color, Material = look.Material or MAT.SmoothPlastic,
		Reflectance = look.Reflectance or 0, Transparency = look.Transparency or 0,
	}))
	for _, f in ipairs(FACES) do
		local g = Instance.new("SurfaceGui")
		g.Face = f[1]
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(100, 100)
		g.LightInfluence = look.PipGlow and 0 or 1
		g.MaxDistance = 160
		for _, pp in ipairs(PIPS[f[2]]) do
			local d = Instance.new("Frame")
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.fromScale(pp[1], pp[2])
			d.Size = UDim2.fromScale(0.19, 0.19)
			d.BackgroundColor3 = look.Pip or Color3.new(1, 1, 1)
			d.BorderSizePixel = 0
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = d
			d.Parent = g
		end
		g.Parent = core
	end
	local t, h = s * 0.09, s / 2
	for _, a in ipairs({ -1, 1 }) do
		for _, b in ipairs({ -1, 1 }) do
			for _, e in ipairs({
				{ Vector3.new(0, a * h, b * h), Vector3.new(s + t, t, t) },
				{ Vector3.new(a * h, 0, b * h), Vector3.new(t, s + t, t) },
				{ Vector3.new(a * h, b * h, 0), Vector3.new(t, t, s + t) },
			}) do
				part(m, with(GLOW, { Name = "Edge", CFrame = cf * CFrame.new(e[1]), Size = e[2], Color = edgeColor, Material = MAT.Neon }))
			end
		end
	end
	m.PrimaryPart = core
	m:SetAttribute("Spin", true)
	if look.Rainbow then m:SetAttribute("Rainbow", true) end
	m.Parent = parent
	return m
end

------------------------------------------------------------------------------ island
local function buildIsland(m)
	local at = function(y) return CFrame.new(C.X, C.Y + y, C.Z) end
	local R = Lobby.Layout.IslandRadius
	cyl(m, "Grass", at(-2), R, 4, rgb(106, 190, 80), MAT.Grass)
	cyl(m, "Rim", at(-7), R + 1.5, 7, rgb(122, 86, 56), MAT.Ground)
	local layers = { { 172, -9, 13 }, { 150, -21, 17 }, { 118, -37, 17 }, { 80, -53, 19 }, { 42, -71, 19 }, { 14, -89, 16 } }
	for i, l in ipairs(layers) do
		cyl(m, "Rock" .. i, at(l[2] - 0), l[1], l[3], i % 2 == 0 and rgb(108, 98, 92) or rgb(128, 114, 104), MAT.Slate)
	end
	local rng = Random.new(7)
	for i = 1, 30 do
		local li = rng:NextInteger(1, 5)
		local l = layers[li]
		local ang = rng:NextNumber(0, 360)
		local pos = polar(ang, l[1] - 3, l[2] - rng:NextNumber(2, 6))
		local size = Vector3.new(rng:NextNumber(10, 22), rng:NextNumber(8, 16), rng:NextNumber(10, 22))
		local cf = CFrame.new(pos) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5))
		block(m, "Chunk", cf, size, rng:NextNumber() < 0.5 and rgb(118, 106, 98) or rgb(96, 88, 84), MAT.Slate)
	end
	-- grassy overhang lumps on the rim
	for i = 1, 16 do
		local ang = i * 22.5 + rng:NextNumber(-6, 6)
		local cf = CFrame.new(polar(ang, R - 1, -4)) * CFrame.Angles(0, math.rad(ang), 0)
		block(m, "Lip", cf, Vector3.new(rng:NextNumber(18, 30), 5, 6), rgb(96, 176, 72), MAT.Grass)
	end
end

------------------------------------------------------------------------------ plaza
local function buildPlaza(m)
	local at = function(y) return CFrame.new(C.X, C.Y + y, C.Z) end
	local L = Lobby.Layout
	local function disk(name, r, top, color, mat)
		return cyl(m, name, at(top - 0.3), r, 0.6, color, mat)
	end
	disk("PlazaBorder", L.PlazaRadius, 0.30, rgb(150, 138, 126), MAT.Cobblestone)
	disk("PlazaMain", L.PlazaRadius - 3, 0.35, rgb(236, 220, 186), MAT.Pavement)
	disk("PlazaRing", 56, 0.40, rgb(196, 168, 128), MAT.Cobblestone)
	disk("PlazaInner", 53, 0.45, rgb(244, 230, 198), MAT.Pavement)
	for k = 0, 7 do
		local ang = 22.5 + k * 45
		local cf = facing(ang, 66, 0.38)
		block(m, "TileLine", cf, Vector3.new(1.2, 0.1, 20), rgb(196, 168, 128), MAT.Cobblestone)
	end
	-- paths: buildings and spawn (wide), portals (narrower)
	local function path(ang, r0, r1, w)
		local cf = facing(ang, (r0 + r1) / 2, 0.15)
		block(m, "Path", cf, Vector3.new(w, 0.3, r1 - r0), rgb(222, 204, 168), MAT.Pavement)
		block(m, "PathEdge", cf * CFrame.new(w / 2 + 0.4, 0, 0), Vector3.new(0.8, 0.4, r1 - r0), rgb(150, 138, 126), MAT.Cobblestone)
		block(m, "PathEdge", cf * CFrame.new(-w / 2 - 0.4, 0, 0), Vector3.new(0.8, 0.4, r1 - r0), rgb(150, 138, 126), MAT.Cobblestone)
	end
	path(0, L.PlazaRadius - 2, L.SpawnRadius + 8, 14)
	path(L.ShopAngle, L.PlazaRadius - 2, L.ShopRadius + 1, 16)
	path(L.MuseumAngle, L.PlazaRadius - 2, L.MuseumRadius + 1, 16)
	path(180, L.PlazaRadius - 2, L.BoardRadius - 4, 14)
	for _, ang in ipairs(L.PortalAngles) do
		path(ang, L.PlazaRadius - 2, L.PortalRadius - 9, 10)
	end
	-- spawn platform ring
	local sp = polar(0, L.SpawnRadius, 0)
	cyl(m, "SpawnRing", CFrame.new(sp.X, C.Y + 0.25, sp.Z), 9, 0.5, rgb(196, 168, 128), MAT.Cobblestone)
	cyl(m, "SpawnGlow", CFrame.new(sp.X, C.Y + 0.3, sp.Z), 8.2, 0.5, rgb(255, 214, 120), MAT.Neon, GLOW)
end

------------------------------------------------------------------------------ fountain
local function buildFountain(m)
	local function at(y) return CFrame.new(C.X, C.Y + y, C.Z) end
	local stone, stoneLight = rgb(225, 205, 165), rgb(244, 230, 200)
	local water, sheet = rgb(90, 180, 255), rgb(150, 212, 255)
	cyl(m, "Basin", at(1.6), 14, 3.2, stone, MAT.Sandstone)
	cyl(m, "BasinRim", at(3.45), 14.8, 0.7, stoneLight, MAT.Sandstone)
	local pool = cyl(m, "Water", at(3.15), 13.2, 0.4, water, MAT.Glass, with(DECOR, { Transparency = 0.15, Reflectance = 0.1 }))
	cyl(m, "Column", at(7), 3, 8, stone, MAT.Sandstone)
	cyl(m, "Bowl", at(11.4), 7.5, 1.4, stoneLight, MAT.Sandstone)
	cyl(m, "BowlWater", at(12.05), 7, 0.4, water, MAT.Glass, with(DECOR, { Transparency = 0.15 }))
	cyl(m, "Column2", at(14.5), 1.8, 5, stone, MAT.Sandstone)
	cyl(m, "TopBowl", at(17.3), 4, 1, stoneLight, MAT.Sandstone)
	local topWater = cyl(m, "TopWater", at(17.9), 3.6, 0.3, water, MAT.Glass, with(DECOR, { Transparency = 0.15 }))
	cyl(m, "Sheet", at(7.7), 7.2, 8.75, sheet, MAT.Glass, with(GLOW, { Transparency = 0.6 }))
	cyl(m, "Sheet2", at(15), 3.8, 5.8, sheet, MAT.Glass, with(GLOW, { Transparency = 0.6 }))
	-- spray from the top bowl
	local a = Instance.new("Attachment")
	a.Name = "Spray"
	a.WorldCFrame = at(18.4)
	a.Parent = topWater
	local e = Instance.new("ParticleEmitter")
	e.Name = "Spray"
	e.Color = ColorSequence.new(rgb(210, 240, 255), rgb(120, 200, 255))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.15) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.9, 1.3)
	e.Rate = 45
	e.Speed = NumberRange.new(9, 13)
	e.SpreadAngle = Vector2.new(22, 22)
	e.Acceleration = Vector3.new(0, -26, 0)
	e.LightEmission = 0.4
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = a
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "Mist"
	mist.Color = ColorSequence.new(rgb(230, 248, 255))
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime = NumberRange.new(0.8, 1.4)
	mist.Rate = 14
	mist.Speed = NumberRange.new(1, 2.5)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.LightEmission = 0.3
	mist.Parent = pool
	-- golden die on top (spun by the client)
	makeDie(m, "FountainDie", at(21.2) * CFrame.Angles(0.6, 0.4, 0.3), 3.2, DIE_LOOKS.Gold, rgb(255, 240, 160))
	-- coins in the pool
	local rng = Random.new(3)
	for i = 1, 9 do
		local ang, r = rng:NextNumber(0, 360), rng:NextNumber(5, 12)
		local p = polar(ang, r, 3.38)
		cyl(m, "Coin", CFrame.new(p), 0.55, 0.08, rgb(255, 205, 70), MAT.Metal, GLOW)
	end
end

------------------------------------------------------------------------------ party pads
local PAD_COLORS = { rgb(255, 86, 86), rgb(255, 162, 60), rgb(255, 216, 70), rgb(90, 212, 110), rgb(80, 160, 255), rgb(182, 112, 250) }

local function buildPads(folder, plaza)
	local L = Lobby.Layout
	for i, ang in ipairs(L.PadAngles) do
		local cf = facing(ang, L.PadRadius, 0.5)
		local col = PAD_COLORS[(i - 1) % #PAD_COLORS + 1]
		block(plaza, "PadPlinth", cf * CFrame.new(0, -0.3, 0), Vector3.new(17.5, 0.8, 17.5), rgb(70, 60, 96), MAT.Slate)
		local pad = block(folder, "Pad" .. i, cf, Vector3.new(14, 1, 14), col:Lerp(Color3.new(1, 1, 1), 0.25), MAT.SmoothPlastic)
		local label = Instance.new("Attachment")
		label.Name = "Label"
		label.Position = Vector3.new(0, 7.5, 0)
		label.Parent = pad
		local glow = with(GLOW, {})
		for _, e in ipairs({
			{ Vector3.new(0, 0.6, 7.2), Vector3.new(15.2, 0.3, 0.8) }, { Vector3.new(0, 0.6, -7.2), Vector3.new(15.2, 0.3, 0.8) },
			{ Vector3.new(7.2, 0.6, 0), Vector3.new(0.8, 0.3, 15.2) }, { Vector3.new(-7.2, 0.6, 0), Vector3.new(0.8, 0.3, 15.2) },
		}) do
			block(pad, "Frame", cf * CFrame.new(e[1]), e[2], col, MAT.Neon, glow)
		end
		cyl(pad, "Rune", cf * CFrame.new(0, 0.52, 0), 4.2, 0.08, col, MAT.Neon, with(GLOW, { Transparency = 0.35 }))
		light(pad, col, 12, 0.9)
		sign(pad, Enum.NormalId.Top, "PARTY " .. i, Color3.new(1, 1, 1), { PPS = 12, Name = "PadNumber", MaxDistance = 90 })
	end
end

------------------------------------------------------------------------------ decor
local function lamp(m, pos)
	local base = CFrame.new(pos)
	local iron = rgb(46, 42, 58)
	block(m, "LampBase", base * CFrame.new(0, 0.5, 0), Vector3.new(2.2, 1, 2.2), iron, MAT.Metal)
	cyl(m, "LampPole", base * CFrame.new(0, 6, 0), 0.35, 10, iron, MAT.Metal)
	block(m, "LampHead", base * CFrame.new(0, 11.2, 0), Vector3.new(1.8, 0.4, 1.8), iron, MAT.Metal)
	local glass = block(m, "LampGlass", base * CFrame.new(0, 12.3, 0), Vector3.new(1.4, 1.8, 1.4), rgb(255, 222, 150), MAT.Neon, GLOW)
	block(m, "LampCap", base * CFrame.new(0, 13.45, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(2, 0.5, 2), iron, MAT.Metal)
	light(glass, rgb(255, 214, 150), 14, 1.1)
end

local function tree(m, pos, rng, scale)
	scale = scale or 1
	local yaw = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local base = CFrame.new(pos) * yaw
	block(m, "Trunk", base * CFrame.new(0, 4.5 * scale, 0), Vector3.new(2.2, 9, 2.2) * scale, rgb(115, 80, 50), MAT.Wood)
	local greens = { rgb(84, 168, 66), rgb(104, 190, 78), rgb(128, 208, 92) }
	block(m, "Leaves", base * CFrame.new(0, 11 * scale, 0), Vector3.new(10, 7, 10) * scale, greens[1], MAT.SmoothPlastic, DECOR)
	block(m, "Leaves", base * CFrame.new(0.6, 15 * scale, -0.4) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(7.5, 5, 7.5) * scale, greens[2], MAT.SmoothPlastic, DECOR)
	block(m, "Leaves", base * CFrame.new(-0.3, 18.2 * scale, 0.3) * CFrame.Angles(0, math.rad(20), 0), Vector3.new(4.5, 3, 4.5) * scale, greens[3], MAT.SmoothPlastic, DECOR)
end

local FLOWER_COLORS = { rgb(255, 120, 170), rgb(255, 220, 80), rgb(255, 255, 255), rgb(240, 80, 90), rgb(170, 120, 255) }
local function flowerBed(m, pos, rng)
	cyl(m, "Bed", CFrame.new(pos + Vector3.new(0, 0.35, 0)), 3.6, 0.7, rgb(150, 138, 126), MAT.Cobblestone)
	cyl(m, "Soil", CFrame.new(pos + Vector3.new(0, 0.45, 0)), 3.1, 0.7, rgb(96, 66, 44), MAT.Ground)
	block(m, "Bush", CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(3.4, 1.4, 3.4), rgb(88, 170, 70), MAT.SmoothPlastic, DECOR)
	for i = 1, 5 do
		local a = i * 72 + rng:NextNumber(-15, 15)
		local off = Vector3.new(math.sin(math.rad(a)) * 1.9, 2.1 + rng:NextNumber(0, 0.4), math.cos(math.rad(a)) * 1.9)
		ball(m, "Flower", pos + off, 1.05, FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)], MAT.SmoothPlastic, DECOR)
	end
end

local function buildDecor(m)
	local rng = Random.new(11)
	for k = 0, 11 do
		lamp(m, polar(15 + k * 30, 66, 0.35))
	end
	for k = 0, 11 do
		flowerBed(m, polar(15 + k * 30, 86, 0), rng)
	end
	local trees = {
		{ 12, 150 }, { 348, 150 }, { 0, 168 }, { 45, 170 }, { 135, 170 }, { 225, 170 }, { 315, 170 },
		{ 168, 160 }, { 192, 160 }, { 50, 108 }, { 130, 108 }, { 230, 108 }, { 310, 108 }, { 24, 168 }, { 336, 168 },
	}
	for _, t in ipairs(trees) do
		tree(m, polar(t[1], t[2], 0), rng, rng:NextNumber(0.85, 1.2))
	end
end

local function buildEdge(m)
	local n = 48
	for k = 0, n - 1 do
		local ang = k * 360 / n
		block(m, "Wall", facing(ang, 176, 1.3), Vector3.new(23.6, 2.6, 2), rgb(170, 160, 150), MAT.Slate)
		block(m, "Barrier", facing(ang, 177, 8), Vector3.new(23.8, 16, 1), rgb(255, 255, 255), MAT.SmoothPlastic, { Transparency = 1, CanQuery = false, CastShadow = false })
	end
end

local function buildClouds(m)
	local rng = Random.new(42)
	local function cloud(pos, d)
		ball(m, "Cloud", pos, d, rgb(255, 255, 255), MAT.SmoothPlastic, with(GLOW, { Transparency = 0.12 }))
	end
	for i = 0, 35 do
		local ang = i * 10 + rng:NextNumber(-4, 4)
		local r = 178 + rng:NextNumber(-8, 48)
		cloud(polar(ang, r, rng:NextNumber(-38, -16)), rng:NextNumber(20, 42))
	end
	for i = 0, 9 do
		cloud(polar(i * 36 + rng:NextNumber(0, 20), rng:NextNumber(40, 120), rng:NextNumber(-80, -55)), rng:NextNumber(26, 44))
	end
end

------------------------------------------------------------------------------ dice shop
local function buildShop(m)
	local L = Lobby.Layout
	local cf = facing(L.ShopAngle, L.ShopRadius, 0)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	local cream, woodDark, wood = rgb(248, 232, 205), rgb(110, 70, 45), rgb(170, 120, 75)
	local roof = rgb(124, 76, 210)
	block(m, "Floor", at(0, 0.5, 22), Vector3.new(76, 1, 46), wood, MAT.WoodPlanks)
	block(m, "Step", at(0, 0.25, -1.5), Vector3.new(76, 0.5, 3), woodDark, MAT.WoodPlanks)
	block(m, "Mat", at(0, 1.05, 3), Vector3.new(14, 0.1, 5), rgb(220, 60, 80), MAT.Fabric, DECOR)
	local back = block(m, "BackWall", at(0, 13, 44), Vector3.new(76, 24, 2), cream)
	block(m, "Wainscot", at(0, 3.5, 44), Vector3.new(76, 5, 2.4), woodDark, MAT.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		block(m, "SideWall", at(sx * 38, 13, 22), Vector3.new(2, 24, 46), cream)
		block(m, "Wainscot", at(sx * 38, 3.5, 22), Vector3.new(2.4, 5, 46), woodDark, MAT.WoodPlanks)
	end
	for _, x in ipairs({ -38, -14, 14, 38 }) do
		block(m, "Pillar", at(x, 13, 0), Vector3.new(3, 24, 3), woodDark, MAT.Wood)
	end
	block(m, "Beam", at(0, 25.5, 0), Vector3.new(80, 3, 3.4), woodDark, MAT.Wood)
	block(m, "Ceiling", at(0, 25.5, 22), Vector3.new(78, 1, 46), cream)
	-- gable roof
	local a = math.atan2(10, 25)
	block(m, "Roof", at(0, 31, 9.5) * CFrame.Angles(-a, 0, 0), Vector3.new(84, 1.6, 27.6), roof)
	block(m, "Roof", at(0, 31, 34.5) * CFrame.Angles(a, 0, 0), Vector3.new(84, 1.6, 27.6), roof)
	block(m, "Ridge", at(0, 36.6, 22), Vector3.new(84, 1.4, 2), rgb(255, 200, 70), MAT.Metal)
	for _, sx in ipairs({ -1, 1 }) do
		part(m, { ClassName = "WedgePart", Name = "Gable", CFrame = at(sx * 38, 31, 9.5), Size = Vector3.new(2, 10, 25), Color = cream })
		part(m, { ClassName = "WedgePart", Name = "Gable", CFrame = at(sx * 38, 31, 34.5) * CFrame.Angles(0, math.pi, 0), Size = Vector3.new(2, 10, 25), Color = cream })
	end
	-- striped awning
	local tilt = -math.atan2(3, 6.3)
	for i = 1, 8 do
		block(m, "Awning", at(-35 + 10 * (i - 1), 22.5, -4.85) * CFrame.Angles(tilt, 0, 0), Vector3.new(10, 0.4, 7.2),
			i % 2 == 0 and rgb(255, 245, 225) or rgb(238, 78, 92), MAT.Fabric)
	end
	-- sign
	block(m, "SignFrame", at(0, 30.5, -2.1), Vector3.new(39.4, 8.4, 0.6), rgb(255, 200, 70), MAT.Metal)
	local board = block(m, "Sign", at(0, 30.5, -2.6), Vector3.new(38, 7, 0.8), rgb(52, 34, 96))
	sign(board, Enum.NormalId.Front, "DICE SHOP", rgb(255, 214, 80), { PPS = 20 })
	makeDie(m, "RoofDie", at(0, 44, 22) * CFrame.Angles(0.35, 0.6, 0.25), 7, DIE_LOOKS.Ruby, rgb(255, 214, 80))
	-- poster on the back wall
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 10
	g.LightInfluence = 0.4
	g.MaxDistance = 200
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.1, 0.05)
	t.Size = UDim2.fromScale(0.8, 0.14)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "BETTER DICE = MORE LUCK!"
	t.TextColor3 = rgb(124, 76, 210)
	t.Parent = g
	g.Parent = back
	-- tiers of the display: rows rise towards the back
	block(m, "Step2", at(0, 1.6, 21), Vector3.new(72, 1.2, 11), wood, MAT.WoodPlanks)
	block(m, "Step3", at(0, 2.2, 35), Vector3.new(72, 2.4, 17), wood, MAT.WoodPlanks)
	block(m, "StepTrim", at(0, 2.2, 15.45), Vector3.new(72, 0.2, 0.2), rgb(255, 200, 70), MAT.Neon, GLOW)
	block(m, "StepTrim", at(0, 3.4, 26.45), Vector3.new(72, 0.2, 0.2), rgb(255, 200, 70), MAT.Neon, GLOW)
	-- chandeliers
	for _, x in ipairs({ -22, 0, 22 }) do
		cyl(m, "Chain", at(x, 23.5, 22), 0.15, 3, rgb(46, 42, 58), MAT.Metal, DECOR)
		local bulb = ball(m, "Chandelier", (at(x, 21.6, 22)).Position, 2, rgb(255, 228, 170), MAT.Neon, GLOW)
		light(bulb, rgb(255, 222, 170), 30, 1.3)
	end
	-- pedestals
	local rows = { { 1, 8, 9.5, 1 }, { 9, 16, 21, 2.2 }, { 17, #Dice.List, 32, 3.4 } }
	local pedFolder = Instance.new("Folder")
	pedFolder.Name = "Pedestals"
	pedFolder.Parent = m
	for _, row in ipairs(rows) do
		local n = row[2] - row[1] + 1
		local spacing = 66 / n
		for i = row[1], row[2] do
			local d = Dice.List[i]
			if d then
				local x = -33 + spacing * (i - row[1] + 0.5)
				local y, z = row[4], row[3]
				local tier = Rarities.ById[d.Rarity]
				local col = tier and tier.Color or Color3.new(1, 1, 1)
				local pm = Instance.new("Model")
				pm.Name = "Pedestal_" .. d.Id
				pm:SetAttribute("DieId", d.Id)
				pm:SetAttribute("Order", d.Order)
				block(pm, "Base", at(x, y + 0.4, z), Vector3.new(4, 0.8, 4), rgb(45, 40, 62), MAT.Marble)
				cyl(pm, "Column", at(x, y + 2.2, z), 1.3, 2.8, rgb(236, 232, 240), MAT.Marble)
				local ring = cyl(pm, "Glow", at(x, y + 3.725, z), 1.75, 0.25, col, MAT.Neon, GLOW)
				cyl(pm, "Cap", at(x, y + 4.05, z), 1.6, 0.4, rgb(236, 232, 240), MAT.Marble)
				if tier and tier.Order >= 4 then light(ring, col, 9, 1.2) end
				local plaque = block(pm, "Plaque", at(x, y + 1.0, z - 2.5) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(3.8, 1.5, 0.25), rgb(35, 28, 60), MAT.SmoothPlastic, DECOR)
				sign(plaque, Enum.NormalId.Front, ('%s\n<font color="#7CFF8A">x%s Luck</font>'):format(d.Name, NumberFormat.Short(d.Luck)), col:Lerp(Color3.new(1, 1, 1), 0.2), { PPS = 40, MaxDistance = 60 })
				local look = DIE_LOOKS[d.Id] or { Color = col, Pip = Color3.new(1, 1, 1) }
				local die = makeDie(pm, "Die", at(x, y + 6.4, z) * CFrame.Angles(0.5, 0.3 * i, 0.4), 2.6, look, col)
				if tier and tier.Order >= 5 then
					local e = Instance.new("ParticleEmitter")
					e.Name = "Sparkle"
					e.Color = ColorSequence.new(col)
					e.LightEmission = 1
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
					e.Lifetime = NumberRange.new(1, 1.8)
					e.Rate = 3 + tier.Order
					e.Speed = NumberRange.new(0.5, 1.5)
					e.SpreadAngle = Vector2.new(180, 180)
					e.Parent = die.PrimaryPart
				end
				pm.Parent = pedFolder
			end
		end
	end
end

------------------------------------------------------------------------------ museum
local function buildMuseum(m)
	local L, M = Lobby.Layout, Lobby.Museum
	local cf = facing(L.MuseumAngle, L.MuseumRadius, 0)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	local marble, wall, gold = rgb(236, 232, 225), rgb(242, 236, 222), rgb(255, 200, 70)
	m:SetAttribute("Origin", at(0, 1, 0))
	block(m, "Step", at(0, 0.25, -1.5), Vector3.new(100, 0.5, 3), marble, MAT.Marble)
	block(m, "Floor", at(0, 0.5, 34), Vector3.new(96, 1, 70), marble, MAT.Marble)
	local back = block(m, "BackWall", at(0, 14, 68), Vector3.new(96, 26, 2), wall)
	for _, sx in ipairs({ -1, 1 }) do
		block(m, "SideWall", at(sx * 48, 14, 34), Vector3.new(2, 26, 70), wall)
		block(m, "Corner", at(sx * 48, 14, 0), Vector3.new(4, 26, 4), marble, MAT.Marble)
	end
	for _, x in ipairs({ -40, -28, 28, 40 }) do
		block(m, "ColBase", at(x, 1.5, 0), Vector3.new(4.4, 1, 4.4), marble, MAT.Marble)
		cyl(m, "Column", at(x, 12.5, 0), 1.8, 23, marble, MAT.Marble)
		block(m, "ColCap", at(x, 24.5, 0), Vector3.new(4.4, 1, 4.4), marble, MAT.Marble)
	end
	local frieze = block(m, "Frieze", at(0, 27, 0.5), Vector3.new(100, 4, 6), marble, MAT.Marble)
	sign(frieze, Enum.NormalId.Front, "ITEM MUSEUM", rgb(124, 76, 210), { PPS = 12, Stroke = 1 })
	block(m, "FriezeTrim", at(0, 24.9, -2.6), Vector3.new(100, 0.3, 0.3), gold, MAT.Neon, GLOW)
	-- roof with a skylight
	block(m, "Roof", at(-37, 27.75, 34), Vector3.new(26, 1.5, 72), marble, MAT.Marble)
	block(m, "Roof", at(37, 27.75, 34), Vector3.new(26, 1.5, 72), marble, MAT.Marble)
	block(m, "Roof", at(0, 27.75, 7), Vector3.new(48, 1.5, 18), marble, MAT.Marble)
	block(m, "Roof", at(0, 27.75, 61), Vector3.new(48, 1.5, 18), marble, MAT.Marble)
	block(m, "Skylight", at(0, 27.8, 34), Vector3.new(48, 0.4, 36), rgb(200, 230, 255), MAT.Glass, { Transparency = 0.6, CastShadow = false })
	-- pediment (two wedges meeting at the centre)
	local up = Vector3.new(0, 1, 0)
	for _, sx in ipairs({ 1, -1 }) do
		local z = Vector3.new(-sx, 0, 0)
		local rel = CFrame.fromMatrix(Vector3.new(sx * 25, 35, 0.5), up:Cross(z), up, z)
		part(m, { ClassName = "WedgePart", Name = "Pediment", CFrame = cf * rel, Size = Vector3.new(4, 12, 50), Color = marble, Material = MAT.Marble })
	end
	part(m, with(GLOW, {
		Name = "Medallion", Shape = Enum.PartType.Cylinder, CFrame = at(0, 33, -1.9) * CFrame.Angles(0, math.rad(90), 0),
		Size = Vector3.new(0.4, 5.2, 5.2), Color = gold, Material = MAT.Neon,
	}))
	-- terraces: one step per tier row, rarest at the back
	local rows = #Rarities.List
	for k = 1, rows do
		local tier = Rarities.List[k]
		local zk = M.FirstRowZ + (k - 1) * M.RowSpacing
		local front = zk - M.RowSpacing / 2
		local top = 1 + (k - 1) * M.StepHeight
		if k > 1 then
			local h = (k - 1) * M.StepHeight
			block(m, "Terrace", at(0, 1 + h / 2, (front + 67) / 2), Vector3.new(94, h, 67 - front), k % 2 == 0 and rgb(226, 220, 210) or rgb(212, 206, 196), MAT.Marble)
		end
		block(m, "TierTrim", at(0, top + 0.03, front - 0.02), Vector3.new(94, 0.14, 0.14), tier.Color, MAT.Neon, GLOW)
		for _, sx in ipairs({ 1, -1 }) do
			local pl = block(m, "TierPlaque", at(sx * 46.75, top + 4.2, zk) * CFrame.Angles(0, math.rad(90 * sx), 0), Vector3.new(4.6, 2.2, 0.3), rgb(35, 28, 60), MAT.SmoothPlastic, DECOR)
			sign(pl, Enum.NormalId.Front, string.upper(tier.Name or tier.Id), tier.Color, { PPS = 30, MaxDistance = 120 })
		end
	end
	local boardFrame = block(m, "BoardFrame", at(0, 16, 66.9), Vector3.new(36, 8, 0.3), gold, MAT.Metal)
	local board = block(m, "CollectionBoard", at(0, 16, 66.6), Vector3.new(34, 6.6, 0.4), rgb(35, 28, 60))
	sign(board, Enum.NormalId.Front, "ITEM INDEX\nyour collection", rgb(255, 214, 80), { PPS = 20, Name = "BoardGui" })
	for _, p in ipairs({ { -34, 18 }, { 34, 18 }, { -34, 50 }, { 34, 50 } }) do
		local fx = block(m, "CeilingLight", at(p[1], 26.8, p[2]), Vector3.new(3, 0.4, 3), rgb(255, 236, 200), MAT.Neon, GLOW)
		light(fx, rgb(255, 236, 205), 36, 1.2)
	end
	_ = boardFrame
end

------------------------------------------------------------------------------ leaderboards
local function buildBoards(m)
	local L = Lobby.Layout
	for _, b in ipairs(Lobby.Leaderboards.Boards) do
		local bm = Instance.new("Model")
		bm.Name = b.Id
		local cf = facing(b.Angle, L.BoardRadius, 0)
		local function at(x, y, z) return cf * CFrame.new(x, y, z) end
		local dark = rgb(30, 23, 66)
		block(bm, "Plinth", at(0, 1, 0.8), Vector3.new(36, 2, 7), rgb(70, 60, 96), MAT.Slate)
		for _, sx in ipairs({ -1, 1 }) do
			block(bm, "Post", at(sx * 17, 15, 0.8), Vector3.new(2.4, 26, 2.4), rgb(52, 40, 104), MAT.Metal)
		end
		block(bm, "Frame", at(0, 17.5, 0.8), Vector3.new(34, 19, 1.6), dark)
		local screen = block(bm, "Screen", at(0, 17.5, -0.15), Vector3.new(31, 16.5, 0.3), rgb(20, 16, 45))
		local sl = light(screen, b.Color, 16, 0.8, "SurfaceLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 70
		block(bm, "Trim", at(0, 27.3, 0.8), Vector3.new(34.4, 0.6, 1.9), b.Color, MAT.Neon, GLOW)
		block(bm, "Trim", at(0, 7.7, 0.8), Vector3.new(34.4, 0.6, 1.9), b.Color, MAT.Neon, GLOW)
		local crest = block(bm, "Crest", at(0, 30.6, 0.8) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(4, 4, 1), b.Color, MAT.Neon, GLOW)
		light(crest, b.Color, 12, 1)
		bm:SetAttribute("Board", b.Id)
		bm.Parent = m
	end
end

------------------------------------------------------------------------------ portals
local function buildPortals(m)
	local L = Lobby.Layout
	for _, w in ipairs(Worlds.List) do
		local ang = L.PortalAngles[w.Order]
		if ang then
			local pm = Instance.new("Model")
			pm.Name = "Portal_" .. w.Id
			pm:SetAttribute("WorldId", w.Id)
			pm:SetAttribute("Order", w.Order)
			local cf = facing(ang, L.PortalRadius, 0)
			local function at(x, y, z) return cf * CFrame.new(x, y, z) end
			local pal = w.Palette or {}
			local sky = pal.Sky or rgb(140, 200, 255)
			local accent = (pal.Ground or rgb(120, 200, 90)):Lerp(Color3.new(1, 1, 1), 0.15)
			local stone, stoneDark = rgb(205, 195, 180), rgb(150, 140, 128)
			block(pm, "Platform", at(0, 1, 0), Vector3.new(34, 2, 14), stoneDark, MAT.Slate)
			block(pm, "Steps", at(0, 0.5, -8.5), Vector3.new(28, 1, 3), stoneDark, MAT.Slate)
			for _, sx in ipairs({ -1, 1 }) do
				block(pm, "PillarBase", at(sx * 13, 3, 0), Vector3.new(7.6, 2, 7.6), stoneDark, MAT.Slate)
				block(pm, "Pillar", at(sx * 13, 17, 0), Vector3.new(6, 30, 6), stone, MAT.Slate)
				block(pm, "PillarCap", at(sx * 13, 33, 0), Vector3.new(7.6, 2, 7.6), stoneDark, MAT.Slate)
				block(pm, "InnerGlow", at(sx * 10.3, 17, -0.2), Vector3.new(0.6, 30, 1), accent, MAT.Neon, GLOW)
			end
			local lintel = block(pm, "Lintel", at(0, 36.5, 0), Vector3.new(36, 5, 8), stone, MAT.Slate)
			sign(lintel, Enum.NormalId.Front, ("%d  %s"):format(w.Order, string.upper(w.Name)), Color3.new(1, 1, 1), { PPS = 16 })
			block(pm, "Band", at(0, 34.4, 0), Vector3.new(36.2, 0.8, 8.2), accent, MAT.Neon, GLOW)
			block(pm, "InnerGlow", at(0, 32.3, -0.2), Vector3.new(21.2, 0.6, 1), accent, MAT.Neon, GLOW)
			local crown = block(pm, "Crown", at(0, 42, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(5, 5, 2), accent, MAT.Neon, GLOW)
			light(crown, accent, 16, 1)
			local screen = block(pm, "Screen", at(0, 17, 0), Vector3.new(20, 30, 0.6), sky)
			local e = Instance.new("ParticleEmitter")
			e.Name = "Sparkles"
			e.Color = ColorSequence.new(accent, Color3.new(1, 1, 1))
			e.LightEmission = 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(2, 3)
			e.Rate = 10
			e.Speed = NumberRange.new(1.5, 3)
			e.Drag = 0.6
			e.EmissionDirection = Enum.NormalId.Front
			e.Parent = screen
			-- seal (chains, lock and a dark veil): shown for locked worlds by the client
			local seal = Instance.new("Model")
			seal.Name = "Seal"
			local iron = rgb(70, 68, 80)
			for ci, ends in ipairs({ { Vector3.new(-9.2, 30.2, -1.1), Vector3.new(9.2, 3.8, -1.1) }, { Vector3.new(9.2, 30.2, -1.5), Vector3.new(-9.2, 3.8, -1.5) } }) do
				local a0, a1 = ends[1], ends[2]
				local dir = (a1 - a0).Unit
				local len = (a1 - a0).Magnitude
				local n = 9
				for li = 0, n - 1 do
					local p = a0 + dir * (len * (li + 0.5) / n)
					local rel = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, li % 2 == 0 and 0 or math.rad(90))
					block(seal, "Link", cf * rel, Vector3.new(0.45, 1.2, len / n + 0.6), iron, MAT.Metal, DECOR)
				end
				_ = ci
			end
			block(seal, "Lock", at(0, 16.5, -2.3), Vector3.new(4.6, 4.2, 1.6), rgb(60, 55, 72), MAT.Metal, DECOR)
			for _, sx in ipairs({ -1, 1 }) do
				block(seal, "Shackle", at(sx * 1.5, 19.7, -2.3), Vector3.new(0.7, 2.4, 0.7), iron, MAT.Metal, DECOR)
			end
			block(seal, "Shackle", at(0, 21.05, -2.3), Vector3.new(3.7, 0.7, 0.7), iron, MAT.Metal, DECOR)
			block(seal, "Keyhole", at(0, 16, -3.15), Vector3.new(0.8, 1.6, 0.1), rgb(255, 200, 70), MAT.Neon, GLOW)
			block(seal, "Veil", at(0, 17, -0.4), Vector3.new(20, 30, 0.1), rgb(10, 8, 20), MAT.SmoothPlastic, with(GLOW, { Transparency = 0.35 }))
			for _, d in ipairs(seal:GetDescendants()) do
				if d:IsA("BasePart") then d:SetAttribute("BaseTransparency", d.Transparency) end
			end
			seal.Parent = pm
			pm.Parent = m
		end
	end
end

------------------------------------------------------------------------------ build
function LobbyBuilder.Build()
	load()
	local old = workspace:FindFirstChild("Lobby")
	local spawnTemplate = old and old:FindFirstChild("LobbySpawn", true)
	local prev = workspace:FindFirstChild("LobbyBuild")
	if prev then prev:Destroy() end

	local root = Instance.new("Model")
	root.Name = "LobbyBuild"
	root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	root.Parent = workspace

	local sections = {
		{ "Island", buildIsland }, { "Plaza", buildPlaza }, { "Fountain", buildFountain }, { "Decor", buildDecor },
		{ "Edge", buildEdge }, { "Clouds", buildClouds }, { "DiceShop", buildShop }, { "Museum", buildMuseum },
		{ "Leaderboards", buildBoards }, { "Portals", buildPortals },
	}
	local plaza
	for _, s in ipairs(sections) do
		local m = Instance.new("Model")
		m.Name = s[1]
		s[2](m)
		m.Parent = root
		if s[1] == "Plaza" then plaza = m end
		task.wait()
	end

	local pads = Instance.new("Folder")
	pads.Name = "Pads"
	buildPads(pads, plaza)
	pads.Parent = root

	local L = Lobby.Layout
	local sp = spawnTemplate and spawnTemplate:Clone() or Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Anchored = true
	sp.Neutral = true
	sp.Duration = 0
	sp.Size = Vector3.new(12, 1, 12)
	sp.Color = rgb(255, 226, 150)
	sp.Material = MAT.SmoothPlastic
	sp.TopSurface = SMOOTH
	sp.CFrame = facing(0, L.SpawnRadius, 0.5)
	sp.Parent = root
	count += 1

	if old then old:Destroy() end
	root.Name = "Lobby"
	return count
end

return LobbyBuilder
