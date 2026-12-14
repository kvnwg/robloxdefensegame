-- LobbyPortalScapes (edit-time tool): grows each world portal of the lobby into a landmark that is part of the land
-- (user request 2026-12-14, reference: the user's second lobby video; see docs/design-review/lobby-portals/PLAN.md).
--   require(game.ServerStorage.MapTools.LobbyPortalScapes:Clone()).Build()      -- every world with a builder
--   require(...).Build({ "Grasslands" })                                        -- only these
--   require(...).Restore()                                                      -- old frames back, scapes removed
-- Each portal keeps its Screen (biome art) and Seal (lock) for LobbyPortals; its plain Frame moves to
-- ServerStorage.LobbyPortalBackup. Scapes go to workspace.Lobby.PortalScapes.<WorldId>.
-- Local space of a scape: origin on the ground under the portal screen, -Z toward the plaza, +Z toward the cliff.
local ServerStorage = game:GetService("ServerStorage")

local M = {}
local hex = Color3.fromHex
local MAT = Enum.Material

local function pick(rng, list) return list[rng:NextInteger(1, #list)] end

local function part(parent, props)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

local function tilt(rng, deg)
	return CFrame.Angles(math.rad(rng:NextNumber(-deg, deg)), math.rad(rng:NextNumber(-deg, deg)), math.rad(rng:NextNumber(-deg, deg)))
end

-- floating title in the world's colour + a small white line (no board), like the reference
local function title(parent, cf, text, sub, color, stroke, width)
	local board = part(parent, {
		Name = "Title", CFrame = cf, Size = Vector3.new(width or 34, 9, 0.2),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Name = "TitleGui"
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 11
	sg.MaxDistance = 320
	sg.Parent = board
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 0.68)
	t.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color
	t.Parent = sg
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency = stroke, 4, 0.1
	s.Parent = t
	local u = Instance.new("TextLabel")
	u.Name = "Sub"
	u.BackgroundTransparency = 1
	u.Position = UDim2.fromScale(0.15, 0.7)
	u.Size = UDim2.fromScale(0.7, 0.28)
	u.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	u.Text = sub
	u.TextScaled = true
	u.TextColor3 = Color3.new(1, 1, 1)
	u.Parent = sg
	local us = Instance.new("UIStroke")
	us.Color, us.Thickness, us.Transparency = stroke, 2.5, 0.25
	us.Parent = u
	return board
end

-- half-width of a tunnel opening (straight jambs up to `spring`, then a round arch of radius `r`) at height y
local function openingHalf(y, r, spring)
	if y < 0 then return 0 end
	if y <= spring then return r end
	local dy = y - spring
	if dy >= r then return 0 end
	return math.sqrt(r * r - dy * dy)
end

-- a stone tunnel portal: brick rows around the opening, voussoir ring, keystone, quoins
local function tunnelPortal(folder, at, rng, o)
	local r, spring, W, Hh, D = o.Radius, o.Spring, o.HalfWidth, o.Height, o.Depth
	local stones = o.Stones
	local rowH = o.RowHeight or 2.6
	local y = 0
	local row = 0
	while y < Hh do
		local h = math.min(rowH, Hh - y)
		local yc = y + h / 2
		local open = openingHalf(yc, r + 2.2, spring) -- leave room for the voussoir ring
		-- rounded top: the wall narrows over its last `Round` studs so it reads as dug into a hill
		local Wy = W
		local rt = o.Round or 0
		if rt > 0 and yc > Hh - rt then
			local k = (yc - (Hh - rt)) / rt
			Wy = W * math.sqrt(math.max(0, 1 - k * k))
		end
		for _, sgn in ipairs({ -1, 1 }) do
			local x = open
			local first = true
			while x < Wy - 0.6 do
				local len = math.min(Wy - x, (first and row % 2 == 1) and rng:NextNumber(1.6, 2.6) or rng:NextNumber(3, 5.2))
				first = false
				part(folder, {
					Name = "Brick", CFrame = at(sgn * (x + len / 2), yc, rng:NextNumber(-0.25, 0.15)),
					Size = Vector3.new(len - 0.18, h - 0.18, D + rng:NextNumber(0, 0.5)), Material = o.Material or MAT.Slate, Color = pick(rng, stones),
				})
				x += len
			end
		end
		y += h
		row += 1
	end
	-- mortar backing so gaps read as joints, not holes (set back behind the portal screen: at 0.6 its front face
	-- covered the doorway art)
	part(folder, { Name = "Mortar", CFrame = at(0, (Hh - (o.Round or 0) * 0.5) / 2, 1.6), Size = Vector3.new(2 * W - 1, Hh - (o.Round or 0) * 0.5, D - 0.6), Material = MAT.Concrete, Color = o.Mortar })
	-- voussoirs
	local n = o.Voussoirs or 15
	for i = 0, n do
		local t = i / n * math.pi
		local ex, ey = math.cos(t), math.sin(t)
		local pos = Vector3.new(ex * (r + 1.1), spring + ey * (r + 1.1), 0)
		local radial = Vector3.new(ex, ey, 0)
		local tangent = Vector3.new(-ey, ex, 0)
		local key = i == math.floor(n / 2) and n % 2 == 0 or (n % 2 == 1 and (i == (n - 1) / 2 or i == (n + 1) / 2))
		local len = key and 3.4 or 2.4
		part(folder, {
			Name = key and "Keystone" or "Voussoir", CFrame = at(0, 0, -0.35) * CFrame.fromMatrix(pos + radial * (len - 2.4) / 2, tangent, radial),
			Size = Vector3.new(math.pi * r / n * 1.02, len, D + 0.7), Material = o.Material or MAT.Slate,
			Color = key and o.Key or pick(rng, o.Trim),
		})
	end
	-- jamb quoins (alternating long/short)
	for _, sgn in ipairs({ -1, 1 }) do
		local yy = 0
		local k = 0
		while yy < spring - 0.1 do
			local h = math.min(2.6, spring - yy)
			local long = k % 2 == 0
			part(folder, {
				Name = "Quoin", CFrame = at(sgn * (r + (long and 1.6 or 1.1)), yy + h / 2, -0.35),
				Size = Vector3.new(long and 3.2 or 2.2, h - 0.15, D + 0.7), Material = o.Material or MAT.Slate, Color = pick(rng, o.Trim),
			})
			yy += h
			k += 1
		end
	end
	-- dark tunnel throat behind the opening (the biome screen sits in it)
	part(folder, { Name = "Throat", CFrame = at(0, (spring + r) / 2, D + 3), Size = Vector3.new(2 * r + 1, spring + r + 1, 6), Material = MAT.SmoothPlastic, Color = hex("101418") })
end

---------------------------------------------------------------- Grasslands: train hill
-- highest terrain surface on a ring of the given radius around pos (the loop sits level on its highest point)
local function groundY(pos, radius)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local best = -math.huge
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = pos + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		local hit = workspace:Raycast(p + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
		if hit then best = math.max(best, hit.Position.Y) end
	end
	return best > -math.huge and best or pos.Y
end

-- terrain under a track loop turned to path material (Salt, the walkways' gravel) so no grass blades poke through
-- the ballast: every solid voxel whose centre lies within the band keeps its occupancy and changes material
local function trackBed(centerCf, radius, width)
	local terrain = workspace.Terrain
	local c = centerCf.Position
	local function snap(v, up) return (up and math.ceil(v / 4) or math.floor(v / 4)) * 4 end
	local r = radius + width
	local lo = Vector3.new(snap(c.X - r), snap(c.Y - 14), snap(c.Z - r))
	local hi = Vector3.new(snap(c.X + r, true), snap(c.Y + 6, true), snap(c.Z + r, true))
	local region = Region3.new(lo, hi)
	local mats, occs = terrain:ReadVoxels(region, 4)
	local size = mats.Size
	for x = 1, size.X do
		for z = 1, size.Z do
			local px, pz = lo.X + (x - 0.5) * 4, lo.Z + (z - 0.5) * 4
			local d = math.abs(Vector2.new(px - c.X, pz - c.Z).Magnitude - radius)
			if d <= width / 2 then
				for y = 1, size.Y do
					if mats[x][y][z] ~= Enum.Material.Air and occs[x][y][z] > 0 then mats[x][y][z] = Enum.Material.Salt end
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, mats, occs)
end

local function railTrack(folder, centerCf, radius, a0, a1, colors)
	local steps = math.max(6, math.floor((a1 - a0) * radius / 2.2))
	for i = 0, steps do
		local a = a0 + (a1 - a0) * i / steps
		local cf = centerCf * CFrame.Angles(0, a, 0) * CFrame.new(radius, 0, 0)
		part(folder, { Name = "Tie", CFrame = cf * CFrame.new(0, 0.2, 0), Size = Vector3.new(4.4, 0.4, 0.9), Material = MAT.Wood, Color = colors.Tie, CanCollide = false })
	end
	local segs = math.max(8, math.floor((a1 - a0) * radius / 3))
	for _, off in ipairs({ -1.4, 1.4 }) do
		local rr = radius + off
		for i = 0, segs - 1 do
			local aa = a0 + (a1 - a0) * (i + 0.5) / segs
			local len = rr * (a1 - a0) / segs + 0.15
			local cf = centerCf * CFrame.Angles(0, aa, 0) * CFrame.new(rr, 0.55, 0)
			part(folder, { Name = "Rail", CFrame = cf, Size = Vector3.new(0.35, 0.3, len), Material = MAT.Metal, Color = colors.Rail, CanCollide = false })
		end
	end
	-- gravel bed
	local bsegs = math.max(8, math.floor((a1 - a0) * radius / 4))
	for i = 0, bsegs - 1 do
		local aa = a0 + (a1 - a0) * (i + 0.5) / bsegs
		local cf = centerCf * CFrame.Angles(0, aa, 0) * CFrame.new(radius, 0.02, 0)
		part(folder, { Name = "Ballast", CFrame = cf, Size = Vector3.new(5.4, 0.2, radius * (a1 - a0) / bsegs + 0.3), Material = MAT.Pebble, Color = colors.Ballast, CanCollide = false })
	end
end

local function trainCar(kind, colors)
	local m = Instance.new("Model")
	m.Name = kind
	local function p(name, size, cf, color, mat, shape)
		local q = part(m, { Name = name, Size = size, CFrame = cf, Color = color, Material = mat or MAT.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false })
		if shape then q.Shape = shape end
		return q
	end
	local base = p("Base", Vector3.new(3.6, 0.6, 6.4), CFrame.new(0, 1.3, 0), colors.Dark)
	m.PrimaryPart = base
	base.PivotOffset = CFrame.new(0, -1.3, 0) -- the model's pivot sits on the rails
	for _, z in ipairs({ -2, 2 }) do
		for _, x in ipairs({ -1.75, 1.75 }) do
			p("Wheel", Vector3.new(0.5, 1.6, 1.6), CFrame.new(x, 0.95, z), colors.Wheel, MAT.Metal, Enum.PartType.Cylinder)
		end
	end
	if kind == "Engine" then
		p("Boiler", Vector3.new(4, 2.8, 2.8), CFrame.new(0, 3, -0.9) * CFrame.Angles(0, math.rad(90), 0), colors.Body, nil, Enum.PartType.Cylinder)
		p("BoilerBand", Vector3.new(0.3, 3, 3), CFrame.new(0, 3, -2.4) * CFrame.Angles(0, math.rad(90), 0), colors.Gold, MAT.Metal, Enum.PartType.Cylinder)
		p("Cab", Vector3.new(3.6, 3.6, 2.4), CFrame.new(0, 3.4, 2), colors.Body)
		p("CabRoof", Vector3.new(4.2, 0.4, 3), CFrame.new(0, 5.4, 2), colors.Dark)
		p("Window", Vector3.new(3.7, 1.2, 1.2), CFrame.new(0, 4.2, 2), hex("ffe6a3"), MAT.Neon)
		p("Chimney", Vector3.new(1.6, 0.9, 0.9), CFrame.new(0, 5, -2) * CFrame.Angles(0, 0, math.rad(90)), colors.Dark, nil, Enum.PartType.Cylinder)
		local top = p("ChimneyTop", Vector3.new(0.5, 1.4, 1.4), CFrame.new(0, 5.9, -2) * CFrame.Angles(0, 0, math.rad(90)), colors.Dark, nil, Enum.PartType.Cylinder)
		p("Lamp", Vector3.new(0.7, 0.7, 0.4), CFrame.new(0, 3.2, -3.4), hex("fff2b0"), MAT.Neon)
		local w = Instance.new("WedgePart")
		w.Name = "Cowcatcher"
		w.Anchored = true
		w.CanCollide = false
		w.Size = Vector3.new(3.4, 1, 1.2)
		w.CFrame = CFrame.new(0, 1.1, -3.6) * CFrame.Angles(0, math.rad(180), 0)
		w.Color = colors.Gold
		w.Material = MAT.Metal
		w.Parent = m
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Smoke"
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(hex("f2f2f2"))
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.2) })
		smoke.Lifetime = NumberRange.new(1.4, 2)
		smoke.Rate = 9
		smoke.Speed = NumberRange.new(2, 3)
		smoke.EmissionDirection = Enum.NormalId.Right
		smoke.Parent = top
	else
		p("Body", Vector3.new(3.6, 2.6, 5.6), CFrame.new(0, 2.9, 0), kind == "Car1" and colors.Car1 or colors.Car2)
		p("Roof", Vector3.new(4, 0.4, 6), CFrame.new(0, 4.4, 0), colors.Dark)
		p("Windows", Vector3.new(3.7, 1, 4.4), CFrame.new(0, 3.3, 0), hex("ffe6a3"), MAT.Neon)
		p("Trim", Vector3.new(3.7, 0.25, 5.7), CFrame.new(0, 2.1, 0), colors.Gold, MAT.Metal)
	end
	return m
end

local function placeOnto(model, target, include, at, x, z, yaw, scale)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
	local from = at(x, 120, z).Position
	local hit = workspace:Raycast(from, Vector3.new(0, -200, 0), params)
	if not hit then return nil end
	local c = model:Clone()
	if scale and scale ~= 1 then c:ScaleTo(scale) end
	local pp = c.PrimaryPart
	local cf = CFrame.new(hit.Position) * CFrame.Angles(0, yaw, 0)
	-- kit models have their PrimaryPart at the ground centre: put that on the hit point
	if pp then
		local offset = c:GetPivot():ToObjectSpace(pp.CFrame)
		c:PivotTo(cf * CFrame.new(0, pp.Size.Y / 2, 0) * offset:Inverse())
	else
		c:PivotTo(cf)
	end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	c.Parent = target
	return c
end

-- moves lobby Nature props within `radius` of a local point to ServerStorage.LobbyPortalBackup.Cleared
local function clearArea(F, localPos, radius)
	local nature = workspace.Lobby:FindFirstChild("Nature")
	if not nature then return end
	local backup = ServerStorage:FindFirstChild("LobbyPortalBackup") or Instance.new("Folder")
	backup.Name = "LobbyPortalBackup"
	backup.Parent = ServerStorage
	local cleared = backup:FindFirstChild("Cleared") or Instance.new("Folder")
	cleared.Name = "Cleared"
	cleared.Parent = backup
	local c = F * CFrame.new(localPos)
	for _, d in ipairs(nature:GetDescendants()) do
		local small = d:IsA("Model") and d:GetExtentsSize().Magnitude < 40
		if small and d:IsDescendantOf(nature) then
			local pos = d:GetPivot().Position
			local flat = Vector3.new(pos.X - c.X, 0, pos.Z - c.Z)
			if flat.Magnitude < radius and pos.Y < c.Y + 30 then
				local ov = Instance.new("ObjectValue")
				ov.Name = d.Name
				ov.Value = d.Parent
				ov.Parent = cleared
				d.Parent = ov
			end
		end
	end
end

local BUILD = {}

BUILD.Grasslands = function(folder, at, F, rng)
	local GRASS = { hex("5f9f55"), hex("67a95c"), hex("579650"), hex("6eae60") }
	local STONE = { hex("9a958c"), hex("8d887f"), hex("a6a197"), hex("85817a") }
	local TRIM = { hex("b3ada2"), hex("bdb7ab") }
	local front = Instance.new("Folder", folder)
	front.Name = "TunnelPortal"
	tunnelPortal(front, function(x, y, z) return at(x, y, z) end, rng, {
		Radius = 12, Spring = 19.5, HalfWidth = 19, Height = 40, Round = 14, Depth = 3, Stones = STONE, Trim = TRIM,
		Key = hex("c9b27a"), Mortar = hex("5d5a55"), Voussoirs = 15,
	})

	-- the hill: overlapping grassy domes behind and beside the portal, flowing into the cliff
	local hill = Instance.new("Folder", folder)
	hill.Name = "Hill"
	local domes = {
		{ 0, 4, 44, 46 }, { -34, 0, 28, 32 }, { 34, 0, 28, 32 }, { -54, -8, 14, 22 }, { 54, -8, 14, 22 },
		{ 0, 34, 66, 32 }, { -24, 26, 58, 28 }, { 24, 26, 58, 28 }, { -48, 12, 52, 28 }, { 48, 12, 52, 28 },
		{ -25, -6, 6, 13 }, { 25, -6, 6, 13 }, { -21, 14, 9, 10 }, { 21, 14, 9, 10 },
	}
	for _, d in ipairs(domes) do
		part(hill, {
			Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.one * d[4] * 2, CFrame = at(d[1], d[2], d[3]),
			Material = MAT.Grass, Color = pick(rng, GRASS),
		})
	end
	-- grass lip over the portal top and the facade edges, so the stone sits in the hill
	-- grass overhang following the rounded top of the wall
	for i = 0, 16 do
		local t = i / 16 * math.pi
		local x = math.cos(t) * 19
		local y = 26 + math.sin(t) * 14
		local s = rng:NextNumber(7, 10.5)
		part(hill, {
			Name = "Lip", Shape = Enum.PartType.Ball, Size = Vector3.one * s, CFrame = at(x * 1.04, y + 1.2, rng:NextNumber(-0.8, 1.5)),
			Material = MAT.Grass, Color = pick(rng, GRASS),
		})
	end
	-- hanging vines over the portal
	for i = 1, 9 do
		local x = rng:NextNumber(-14, 14)
		local len = rng:NextNumber(3, 7)
		local top = 26 + 14 * math.sqrt(math.max(0, 1 - (x / 19) ^ 2)) - 1
		part(front, {
			Name = "Vine", CFrame = at(x, top - len / 2, -2.4), Size = Vector3.new(0.6, len, 0.6),
			Material = MAT.Grass, Color = pick(rng, { hex("4c8a45"), hex("5a9c4e") }), CanCollide = false,
		})
		if rng:NextNumber() < 0.6 then
			part(front, {
				Name = "VineFlower", Shape = Enum.PartType.Ball, CFrame = at(x, top - len * rng:NextNumber(0.3, 0.9), -2.7), Size = Vector3.one * 0.9,
				Material = MAT.SmoothPlastic, Color = pick(rng, { hex("ffd1e6"), hex("fff3a6"), hex("e6d4ff") }), CanCollide = false,
			})
		end
	end

	-- the little train: a loop out of the hill's left flank, under a grass archway and back in
	-- loop on the open lawn beside the path; it dips into the hill's flank between two tunnel mouths
	local center = at(-38, 0, -16)
	local radius = 16
	local hideFrom, hideTo = math.rad(218), math.rad(322) -- inside the hill
	clearArea(F, Vector3.new(-38, 0, -16), radius + 7)
	-- the lobby floor is terrain now (meadow surface ~2.4 above the old part floor): set the loop on the terrain,
	-- and give it a gravel bed of path material so the meadow grass doesn't grow through the track
	local lift = groundY(center.Position, radius) - center.Y
	if lift > 0 then center += Vector3.new(0, lift, 0) end
	trackBed(center, radius, 8)
	local rail = Instance.new("Folder", folder)
	rail.Name = "Railway"
	railTrack(rail, center, radius, hideTo - math.pi * 2 + math.rad(1), hideFrom + math.rad(1), { Tie = hex("6b4a2f"), Rail = hex("8a8f96"), Ballast = hex("8c8577") })
	for _, mouth in ipairs({ { hideFrom, -1 }, { hideTo, 1 } }) do
		local m = center * CFrame.Angles(0, mouth[1], 0) * CFrame.new(radius, 0, 0)
		local sgn = mouth[2] -- +Z / -Z of m points into the hill along the track
		for i = 0, 11 do
			local t = i / 11 * math.pi
			part(rail, {
				Name = "TunnelStone", CFrame = m * CFrame.new(math.cos(t) * 4.9, 5 + math.sin(t) * 4.9, 0) * CFrame.Angles(0, 0, t - math.pi / 2),
				Size = Vector3.new(2.4, 1.6, 3), Material = MAT.Slate, Color = pick(rng, STONE),
			})
		end
		for _, side in ipairs({ -1, 1 }) do
			part(rail, { Name = "TunnelJamb", CFrame = m * CFrame.new(side * 4.9, 2.5, 0), Size = Vector3.new(2.4, 5, 3), Material = MAT.Slate, Color = pick(rng, STONE) })
		end
		part(rail, { Name = "TunnelDark", CFrame = m * CFrame.new(0, 3.8, sgn * 1.4), Size = Vector3.new(7.4, 7.6, 0.6), Material = MAT.SmoothPlastic, Color = hex("101418"), CanCollide = false })
		part(rail, { Name = "TunnelHill", Shape = Enum.PartType.Ball, Size = Vector3.one * 19, CFrame = m * CFrame.new(0, 3, sgn * 10.6), Material = MAT.Grass, Color = pick(rng, GRASS) })
		part(rail, { Name = "TunnelCap", Shape = Enum.PartType.Ball, Size = Vector3.one * 8, CFrame = m * CFrame.new(0, 9.4, sgn * 1.6), Material = MAT.Grass, Color = pick(rng, GRASS) })
	end
	-- grass archway over the track
	local archA = math.rad(8)
	local acf = center * CFrame.Angles(0, archA, 0) * CFrame.new(radius, 0, 0)
	for _, sgn in ipairs({ -1, 1 }) do
		part(rail, {
			Name = "ArchLeg", Shape = Enum.PartType.Ball, Size = Vector3.one * 5, CFrame = acf * CFrame.new(sgn * 5, 2.4, 0),
			Material = MAT.Grass, Color = pick(rng, GRASS),
		})
		part(rail, {
			Name = "ArchLeg", CFrame = acf * CFrame.new(sgn * 5, 4.5, 0), Size = Vector3.new(3.4, 9, 3.6),
			Material = MAT.Grass, Color = pick(rng, GRASS),
		})
	end
	for i = 0, 8 do
		local t = i / 8 * math.pi
		part(rail, {
			Name = "ArchTop", Shape = Enum.PartType.Ball, Size = Vector3.one * 4.2,
			CFrame = acf * CFrame.new(math.cos(t) * 5, 9 + math.sin(t) * 4.5, 0), Material = MAT.Grass, Color = pick(rng, GRASS),
		})
		if i % 2 == 1 then
			part(rail, {
				Name = "ArchFlower", Shape = Enum.PartType.Ball, Size = Vector3.one * 1,
				CFrame = acf * CFrame.new(math.cos(t) * 5.2, 9 + math.sin(t) * 4.8, -2), Material = MAT.SmoothPlastic,
				Color = pick(rng, { hex("ffd1e6"), hex("fff3a6") }), CanCollide = false,
			})
		end
	end
	local train = Instance.new("Model")
	train.Name = "Train"
	train:SetAttribute("Center", center)
	train:SetAttribute("Radius", radius)
	train:SetAttribute("Speed", 0.32)          -- radians per second
	train:SetAttribute("Spacing", 0.36)        -- radians between cars
	local colors = { Body = hex("c8413a"), Dark = hex("2c2b33"), Wheel = hex("3b3a42"), Gold = hex("d9ad3c"), Car1 = hex("3f7fbf"), Car2 = hex("e0a530") }
	for i, kind in ipairs({ "Engine", "Car1", "Car2" }) do
		local car = trainCar(kind, colors)
		car:SetAttribute("Index", i - 1)
		car:PivotTo(center * CFrame.Angles(0, math.rad(90) - (i - 1) * 0.36, 0) * CFrame.new(radius, 0, 0))
		car.Parent = train
	end
	train.Parent = rail

	-- trees, bushes and flowers from the Grasslands kit, set onto the hill
	local kit = ServerStorage:FindFirstChild("ArtKit") and ServerStorage.ArtKit:FindFirstChild("Grasslands")
	if kit then
		local deco = Instance.new("Folder", folder)
		deco.Name = "Trees"
		local spots = {
			{ "Oak1", -18, 40, 1.2 }, { "Pine1", 10, 56, 1.3 }, { "Oak2", 30, 36, 1.15 }, { "Birch1", -36, 34, 1.3 },
			{ "Pine2", -6, 72, 1.4 }, { "Blossom1", 42, 52, 1.2 }, { "Oak3", -50, 50, 1.2 }, { "Birch2", 16, 30, 1.2 }, { "Pine1", 28, 70, 1.3 },
			{ "FlowerBushPink", 22, -6, 1.2 }, { "Bush2", 30, -2, 1.2 }, { "FlowerBushYellow", 18, -10, 1.1 },
			{ "RockMedium", 30, -10, 1 }, { "FlowersPink", -38, -16, 2.5 }, { "FlowersYellow", -34, -20, 2.5 }, { "Signpost", -16, -24, 1 },
		}
		local include = { hill }
		local floor = workspace.Lobby:FindFirstChild("Floor")
		if floor then table.insert(include, floor) end
		for _, s in ipairs(spots) do
			local m = kit:FindFirstChild(s[1])
			if m then placeOnto(m, deco, include, at, s[2], s[3], rng:NextNumber(0, math.pi * 2), s[4]) end
		end
	end

	title(folder, at(0, 50, -10), "GRASSLANDS", "World 1", hex("8ff07a"), hex("1f4a1c"))
end

---------------------------------------------------------------- shared pieces for the other worlds
-- rock mass with a carved mouth: faceted blocks over the face (skipping the opening), a body behind
local function massif(folder, at, rng, o)
	local W, Hh, D = o.HalfWidth, o.Height, o.Depth
	local r, spring = o.Radius or 12, o.Spring or 19.5
	local function topAt(x) return Hh * (1 - 0.45 * (x / W) ^ 2) end
	local face = Instance.new("Folder", folder)
	face.Name = "Face"
	local step = o.Block or 7
	for pass = 1, 2 do
		local y = 0
		while y < Hh do
			local x = -W
			while x < W do
				local bw = rng:NextNumber(step * 0.8, step * 1.4)
				local bh = rng:NextNumber(step * 0.7, step * 1.2)
				local cx, cy = x + bw / 2, y + bh / 2
				local inside = math.abs(cx) < openingHalf(cy, r + (pass == 1 and 3.5 or 1.6), spring) + bw * 0.25
				if not inside and cy < topAt(cx) + 1 and (pass == 1 or rng:NextNumber() < 0.5) then
					local p = part(face, {
						Name = "Rock", CFrame = at(cx, cy, (pass == 1 and 1.5 or -0.4) + rng:NextNumber(-0.6, 0.6)) * tilt(rng, o.Tilt or 10),
						Size = Vector3.new(bw, bh, pass == 1 and 6 or rng:NextNumber(2.5, 4)), Material = o.Material, Color = pick(rng, o.Colors),
					})
					if o.Strata then
						p.CFrame = at(cx, cy, (pass == 1 and 1.5 or -0.3) + rng:NextNumber(-0.4, 0.4)) * CFrame.Angles(0, math.rad(rng:NextNumber(-3, 3)), 0)
						p.Color = o.Strata[math.floor(cy / (o.StrataHeight or 5)) % #o.Strata + 1]
					end
				end
				x += bw * (pass == 1 and 0.92 or 1.3)
			end
			y += step * (pass == 1 and 0.85 or 1.1)
		end
	end
	local body = Instance.new("Folder", folder)
	body.Name = "Body"
	for z = 6, D, 10 do
		for x = -W, W, 10 do
			local h = topAt(x) * (1 - 0.15 * (z / D)) + rng:NextNumber(-2, 2)
			local p = part(body, {
				Name = "Mass", CFrame = at(x, h / 2, z) * tilt(rng, o.Strata and 1 or 6),
				Size = Vector3.new(12, h, 12), Material = o.Material, Color = pick(rng, o.Colors),
			})
			if o.Strata then p.Color = o.Strata[(math.floor(x / 10) + math.floor(z / 10)) % #o.Strata + 1] end
		end
	end
	part(folder, { Name = "Throat", CFrame = at(0, (spring + r) / 2, 4), Size = Vector3.new(2 * r + 2, spring + r + 2, 4), Material = MAT.SmoothPlastic, Color = o.Throat or hex("101418") })
	return topAt
end

local function archRing(folder, at, rng, o)
	local n = o.Count or 15
	local r, spring = o.Radius or 12, o.Spring or 19.5
	for i = 0, n do
		local t = i / n * math.pi
		local ex, ey = math.cos(t), math.sin(t)
		local pos = Vector3.new(ex * (r + o.Thick / 2), spring + ey * (r + o.Thick / 2), 0)
		local radial = Vector3.new(ex, ey, 0)
		part(folder, {
			Name = o.Name or "ArchStone", CFrame = at(0, 0, o.Z or -0.6) * CFrame.fromMatrix(pos, Vector3.new(-ey, ex, 0), radial),
			Size = Vector3.new(math.pi * r / n * 1.05, o.Thick, o.Depth or 3), Material = o.Material, Color = pick(rng, o.Colors),
		})
	end
	if o.Jambs ~= false then
		for _, sgn in ipairs({ -1, 1 }) do
			part(folder, {
				Name = (o.Name or "ArchStone") .. "Jamb", CFrame = at(sgn * (r + o.Thick / 2), spring / 2, o.Z or -0.6),
				Size = Vector3.new(o.Thick, spring, o.Depth or 3), Material = o.Material, Color = pick(rng, o.Colors),
			})
		end
	end
end

local function ball(folder, cf, d, color, mat, props)
	local p = part(folder, { Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.one * d, CFrame = cf, Color = color, Material = mat or MAT.SmoothPlastic })
	if props then for k, v in pairs(props) do p[k] = v end end
	return p
end

-- cylinder along the CFrame's Y axis
local function cyl(folder, cf, len, d, color, mat, name)
	return part(folder, { Name = name or "Cyl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, d, d), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or MAT.SmoothPlastic })
end

local function light(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = p
	return l
end

local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = p
	return e
end

local function bentTrunk(folder, base, segs, segLen, d0, d1, bend, color, mat)
	local cf = base
	for i = 1, segs do
		local d = d0 + (d1 - d0) * (i - 1) / math.max(1, segs - 1)
		cf = cf * CFrame.Angles(math.rad(bend), 0, 0)
		cyl(folder, cf * CFrame.new(0, segLen / 2, 0), segLen + 0.3, d, color, mat, "Trunk")
		cf = cf * CFrame.new(0, segLen, 0)
	end
	return cf
end

local function wedge(folder, cf, size, color, mat, name)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Name = name or "Wedge"
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat or MAT.SmoothPlastic
	w.Parent = folder
	return w
end

-- one flat triangle through world points a, b, c: two WedgeParts split at the foot of the altitude onto the
-- longest edge; th = thickness, centred on the plane (neighbouring facets overlap a little, so no cracks)
local function tri(folder, a, b, c, color, name, th)
	th = th or 1
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local n = ac:Cross(ab)
	if n.Magnitude < 1e-3 then return end
	local right = n.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local w1, w2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if height < 0.03 then return end
	for k = 1, 2 do
		local w = k == 1 and w1 or w2
		if w > 0.03 then
			local p = Instance.new("WedgePart")
			p.Name = name or "Facet"
			p.Anchored = true
			p.Size = Vector3.new(th, height, w)
			p.CFrame = k == 1 and CFrame.fromMatrix((a + b) / 2, right, up, back) or CFrame.fromMatrix((a + c) / 2, -right, up, -back)
			p.Color = color
			p.Material = MAT.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = folder
		end
	end
end

-- low-poly boulder: a jittered pentagonal bipyramid (8-10 big facets), base at cf
local function facetRock(folder, cf, size, color, rng)
	local sx, sy, sz = size.X / 2, size.Y / 2, size.Z / 2
	local function j(v) return v * rng:NextNumber(0.82, 1.15) end
	local mid = cf * CFrame.new(0, sy * 0.8, 0)
	local top = mid:PointToWorldSpace(Vector3.new(rng:NextNumber(-0.25, 0.25) * sx, j(sy), rng:NextNumber(-0.25, 0.25) * sz))
	local bot = mid:PointToWorldSpace(Vector3.new(0, -sy * 1.1, 0))
	local ring = {}
	local off = rng:NextNumber(0, 6.28)
	for i = 0, 4 do
		local t = off + i / 5 * math.pi * 2
		ring[i] = mid:PointToWorldSpace(Vector3.new(math.cos(t) * j(sx), rng:NextNumber(-0.25, 0.3) * sy, math.sin(t) * j(sz)))
	end
	for i = 0, 4 do
		local a, b = ring[i], ring[(i + 1) % 5]
		tri(folder, a, b, top, color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.07)), "Rock", 0.6)
		tri(folder, a, b, bot, color:Lerp(Color3.new(0, 0, 0), 0.2), "Rock", 0.6)
	end
end

-- flat strip from world point p to q, lying on a surface with normal n (glowing seams, entry rings)
local function strip(folder, p, q, n, width, thick, color, mat, transparency, name)
	local len = (q - p).Magnitude
	if len < 0.05 then return end
	local s = part(folder, {
		Name = name or "Strip", CFrame = CFrame.lookAt((p + q) / 2, q, n), Size = Vector3.new(width, thick, len + width * 0.5),
		Material = mat or MAT.Neon, Color = color, Transparency = transparency or 0, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
	})
	return s
end

---------------------------------------------------------------- Desert: gate carved into a sandstone mesa
BUILD.Desert = function(folder, at, F, rng)
	local SAND = { hex("e2b97a"), hex("d9ad6c"), hex("e8c48a") }
	local STRATA = { hex("e6bd80"), hex("d49f62"), hex("e9c992"), hex("c98f55"), hex("dcae72") }
	massif(folder, at, rng, {
		HalfWidth = 30, Height = 46, Depth = 44, Material = MAT.Sandstone, Colors = SAND, Strata = STRATA, StrataHeight = 6,
		Block = 7, Tilt = 2, Throat = hex("1c120c"),
	})
	local gate = Instance.new("Folder", folder)
	gate.Name = "Gate"
	for _, sgn in ipairs({ -1, 1 }) do
		part(gate, { Name = "Pillar", CFrame = at(sgn * 15.5, 15, -2.2), Size = Vector3.new(4.4, 30, 4.4), Material = MAT.Sandstone, Color = hex("f0d29e") })
		part(gate, { Name = "PillarBase", CFrame = at(sgn * 15.5, 1, -2.4), Size = Vector3.new(6, 2, 6), Material = MAT.Sandstone, Color = hex("e3bf86") })
		part(gate, { Name = "Capital", CFrame = at(sgn * 15.5, 30.6, -2.4), Size = Vector3.new(6.4, 2.4, 6.2), Material = MAT.Sandstone, Color = hex("e3bf86") })
		for k = 1, 3 do
			part(gate, { Name = "Band", CFrame = at(sgn * 15.5, 6 + k * 6, -2.2), Size = Vector3.new(4.7, 0.6, 4.7), Material = MAT.Sandstone, Color = hex("2f8c8c") })
		end
	end
	part(gate, { Name = "Lintel", CFrame = at(0, 33.6, -2.6), Size = Vector3.new(38, 4, 5.6), Material = MAT.Sandstone, Color = hex("f0d29e") })
	part(gate, { Name = "LintelTrim", CFrame = at(0, 31.5, -5.45), Size = Vector3.new(36, 0.6, 0.3), Material = MAT.Sandstone, Color = hex("2f8c8c") })
	local sun = part(gate, { Name = "SunDisc", Shape = Enum.PartType.Cylinder, CFrame = at(0, 38.8, -3) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(1, 8, 8), Material = MAT.Foil, Color = hex("e8b53a") })
	light(sun, hex("ffc766"), 18, 1.2)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		part(gate, { Name = "SunRay", CFrame = at(math.cos(a) * 5.6, 38.8 + math.sin(a) * 5.6, -3.2) * CFrame.Angles(0, 0, a), Size = Vector3.new(3, 0.8, 0.6), Material = MAT.Foil, Color = hex("e8b53a") })
	end
	for k = 1, 3 do
		part(gate, { Name = "Step", CFrame = at(0, 0.4 * k - 0.2, -2 - k * 2.2), Size = Vector3.new(30 - k * 3, 0.4 * k, 2.4), Material = MAT.Sandstone, Color = hex("dcb478") })
	end
	for _, sgn in ipairs({ -1, 1 }) do
		local x = sgn * 24
		for _, dz in ipairs({ -9, -2 }) do
			cyl(gate, at(x + sgn * 4, 5, dz), 10, 0.6, hex("6b4a2f"), MAT.Wood, "Pole")
		end
		part(gate, { Name = "Awning", CFrame = at(x + sgn * 2, 9.6, -5.5) * CFrame.Angles(0, 0, math.rad(sgn * 12)), Size = Vector3.new(7, 0.25, 9), Material = MAT.Fabric, Color = sgn < 0 and hex("c8413a") or hex("2f8c8c") })
		part(gate, { Name = "Jar", Shape = Enum.PartType.Ball, CFrame = at(x, 1.4, -4), Size = Vector3.one * 2.8, Material = MAT.Slate, Color = hex("b8653a") })
		part(gate, { Name = "Crate", CFrame = at(x + sgn * 3, 1.2, -6) * CFrame.Angles(0, 0.4, 0), Size = Vector3.one * 2.4, Material = MAT.Wood, Color = hex("a07444") })
	end
	for i = 1, 9 do
		local x = rng:NextNumber(-32, 32)
		if math.abs(x) > 12 then
			part(folder, { Name = "Dune", Shape = Enum.PartType.Ball, CFrame = at(x, -3.2, rng:NextNumber(-12, -2)), Size = Vector3.one * rng:NextNumber(8, 14), Material = MAT.Sand, Color = pick(rng, SAND) })
		end
	end
	local deco = Instance.new("Folder", folder)
	deco.Name = "Cacti"
	local GREEN = hex("4f8a4a")
	for _, c in ipairs({ { -36, -10, 11 }, { 33, -14, 9 }, { 40, -4, 13 }, { -28, -20, 7 } }) do
		local base = at(c[1], 0, c[2])
		local top = bentTrunk(deco, base, 3, c[3] / 3, 2.2, 2, 0, GREEN, MAT.Grass)
		ball(deco, top, 2.1, GREEN, MAT.Grass)
		ball(deco, top * CFrame.new(0, 0.6, 0), 1, hex("ff8fb0"))
		for _, sgn in ipairs({ -1, 1 }) do
			local arm = base * CFrame.new(sgn * 1.2, c[3] * 0.45, 0) * CFrame.Angles(0, 0, math.rad(-sgn * 90))
			local armEnd = bentTrunk(deco, arm, 2, 1.6, 1.5, 1.4, 0, GREEN, MAT.Grass)
			local up = armEnd * CFrame.Angles(0, 0, math.rad(sgn * 90))
			local upEnd = bentTrunk(deco, up, 2, c[3] * 0.12, 1.4, 1.3, 0, GREEN, MAT.Grass)
			ball(deco, upEnd, 1.4, GREEN, MAT.Grass)
		end
	end
	title(folder, at(0, 52, -10), "DESERT", "World 2", hex("ffd36b"), hex("5a3510"))
end

---------------------------------------------------------------- Snow: ice-crystal mouth in a frosty peak
BUILD.Snow = function(folder, at, F, rng)
	local ROCK = { hex("8592a6"), hex("7a879b"), hex("929fb3") }
	local ICE = { hex("bfe4ff"), hex("a6d6ff"), hex("d4eeff") }
	local topAt = massif(folder, at, rng, {
		HalfWidth = 30, Height = 50, Depth = 40, Material = MAT.Slate, Colors = ROCK, Block = 8, Tilt = 12, Throat = hex("0e1a2a"),
	})
	for x = -30, 30, 5 do
		ball(folder, at(x + rng:NextNumber(-1.5, 1.5), topAt(x) - 1.5, rng:NextNumber(0, 6)), rng:NextNumber(7, 11), hex("f4f8ff"), MAT.Snow)
	end
	local crystals = Instance.new("Folder", folder)
	crystals.Name = "Crystals"
	for i = 1, 11 do
		local x = (i - 6) * 5.2 + rng:NextNumber(-1.5, 1.5)
		local h = 18 + 22 * (1 - math.abs(x) / 32) + rng:NextNumber(-3, 3)
		local w = rng:NextNumber(4, 6.5)
		local p = part(crystals, {
			Name = "Shard", CFrame = at(x, topAt(x) - 6 + h / 2, 10 + rng:NextNumber(-3, 6)) * CFrame.Angles(0, math.rad(45), 0) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(-x * 0.6 + rng:NextNumber(-6, 6))),
			Size = Vector3.new(w, h, w), Material = MAT.Glacier, Color = pick(rng, ICE), Transparency = 0.15,
		})
		local tip = wedge(crystals, p.CFrame * CFrame.new(0, h / 2 + w * 0.6, 0), Vector3.new(w, w * 1.2, w), p.Color, MAT.Glacier, "ShardTip")
		tip.Transparency = 0.15
	end
	archRing(folder, at, rng, { Thick = 4, Depth = 4, Material = MAT.Glacier, Colors = ICE, Count = 17, Name = "IceRim" })
	for i = 1, 13 do
		local t = i / 14 * math.pi
		local ex, ey = math.cos(t), math.sin(t)
		if ey > 0.3 then
			local len = rng:NextNumber(3, 6) + 5 * ey ^ 3
			local w = rng:NextNumber(1.2, 2)
			part(folder, { Name = "Icicle", CFrame = at(ex * 11.2, 19.5 + ey * 11.2 - len / 2, -2.4) * CFrame.Angles(0, math.rad(45), 0), Size = Vector3.new(w, len, w), Material = MAT.Glass, Color = hex("e3f2ff"), Transparency = 0.2, CanCollide = false })
		end
	end
	local glow = part(folder, { Name = "Glow", CFrame = at(0, 18, -3), Size = Vector3.one, Transparency = 1, CanCollide = false, CanQuery = false })
	light(glow, hex("8fd0ff"), 30, 1.6)
	for i = 1, 10 do
		local x = rng:NextNumber(-34, 34)
		if math.abs(x) > 13 then ball(folder, at(x, -2.5, rng:NextNumber(-12, -1)), rng:NextNumber(6, 11), hex("eef4ff"), MAT.Snow) end
	end
	local kit = ServerStorage:FindFirstChild("ArtKit") and ServerStorage.ArtKit:FindFirstChild("Grasslands")
	if kit then
		for _, s in ipairs({ { -38, -6, 1.1 }, { 37, -9, 1 }, { -44, 4, 1.3 } }) do
			local pine = kit.Pine1:Clone()
			pine:ScaleTo(s[3])
			pine:PivotTo(at(s[1], 0, s[2]) * CFrame.Angles(0, rng:NextNumber(0, 6), 0))
			for _, d in ipairs(pine:GetDescendants()) do
				if d:IsA("BasePart") and d.Color.G > d.Color.R then d.Color = d.Color:Lerp(hex("eaf3ff"), 0.45) end
			end
			pine.Parent = folder
		end
	end
	title(folder, at(0, 54, -10), "SNOW", "World 3", hex("bfe8ff"), hex("173a66"))
end

---------------------------------------------------------------- Swamp: doorway in a giant hollow tree
BUILD.Swamp = function(folder, at, F, rng)
	local BARK = { hex("5a4232"), hex("4e3a2c"), hex("634a38") }
	local MOSS = { hex("4f7a3a"), hex("5d8a42"), hex("466e33") }
	local tree = Instance.new("Folder", folder)
	tree.Name = "Tree"
	local R = 22
	for i = 0, 35 do
		local a = i / 36 * math.pi * 2
		local x, z = math.sin(a) * R, -math.cos(a) * R + R - 2
		local front = math.abs(x) < 15 and z < 4
		local h = 62 + rng:NextNumber(-4, 4)
		if not front then
			part(tree, { Name = "Bark", CFrame = at(x, h / 2, z) * CFrame.Angles(0, -a, 0) * tilt(rng, 2), Size = Vector3.new(4.4, h, 3.4), Material = MAT.Wood, Color = pick(rng, BARK) })
		end
	end
	for x = -15, 15, 3.2 do
		local yb = 0
		if math.abs(x) < 13 then yb = 19.5 + math.sqrt(math.max(0, 144 - x * x)) + 1 end
		local h = 62 - yb
		part(tree, { Name = "DoorBark", CFrame = at(x, yb + h / 2, -1.5) * tilt(rng, 1.5), Size = Vector3.new(3.4, h, 3), Material = MAT.Wood, Color = pick(rng, BARK) })
	end
	archRing(tree, at, rng, { Thick = 2.6, Depth = 3.6, Material = MAT.Wood, Colors = { hex("3e2d22"), hex("46342a") }, Count = 15, Name = "DoorRim", Z = -2.6 })
	part(folder, { Name = "Throat", CFrame = at(0, 16, 4), Size = Vector3.new(26, 34, 4), Material = MAT.SmoothPlastic, Color = hex("101408") })
	for k = 1, 9 do
		local a = math.rad(-120 + k * 24)
		if math.abs(math.deg(a)) > 22 then
			local base = at(math.sin(a) * (R - 1), 9, -math.cos(a) * (R - 1) + R - 2) * CFrame.Angles(0, -a, 0)
			local cf = base * CFrame.Angles(math.rad(-35), 0, 0)
			for s2 = 1, 4 do
				cyl(tree, cf * CFrame.new(0, 2.6, 0), 5.6, 3.6 - s2 * 0.5, pick(rng, BARK), MAT.Wood, "Root")
				cf = cf * CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(-22), 0, 0)
			end
		end
	end
	for i = 1, 16 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(0, 26)
		ball(tree, at(math.sin(a) * rr, 62 + rng:NextNumber(-3, 8), R - 2 - math.cos(a) * rr), rng:NextNumber(16, 24), pick(rng, MOSS), MAT.Grass)
	end
	for i = 1, 14 do
		local x = rng:NextNumber(-24, 24)
		local len = rng:NextNumber(6, 16)
		part(tree, { Name = "MossStrand", CFrame = at(x, 56 - len / 2, rng:NextNumber(-6, 0)), Size = Vector3.new(0.7, len, 0.7), Material = MAT.Grass, Color = hex("6f9a4a"), CanCollide = false })
	end
	for i = 1, 10 do
		local x = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(14, 34)
		local z = rng:NextNumber(-16, 0)
		local s = rng:NextNumber(1.6, 3.4)
		cyl(tree, at(x, s * 0.5, z), s, s * 0.35, hex("efe6d2"), nil, "Stem")
		local cap = ball(tree, at(x, s, z), s * 1.5, pick(rng, { hex("7fe0c4"), hex("b98cff"), hex("8fe36a") }), MAT.Neon)
		if i % 3 == 0 then light(cap, cap.Color, 10, 0.8) end
	end
	part(folder, { Name = "Pond", Shape = Enum.PartType.Cylinder, CFrame = at(30, 0.1, -12) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(0.3, 18, 18), Material = MAT.Glass, Color = hex("3c6b55"), Transparency = 0.2 })
	for i = 1, 5 do
		part(folder, { Name = "Lily", Shape = Enum.PartType.Cylinder, CFrame = at(30 + rng:NextNumber(-6, 6), 0.35, -12 + rng:NextNumber(-6, 6)) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(0.15, 2.4, 2.4), Material = MAT.Grass, Color = hex("5fa04a") })
	end
	local fly = part(folder, { Name = "Fireflies", CFrame = at(0, 12, -10), Size = Vector3.new(50, 14, 20), Transparency = 1, CanCollide = false, CanQuery = false })
	emitter(fly, { Color = ColorSequence.new(hex("d7ff8a")), LightEmission = 1, Size = NumberSequence.new(0.25), Lifetime = NumberRange.new(3, 5), Rate = 6, Speed = NumberRange.new(0.4, 1), SpreadAngle = Vector2.new(180, 180) })
	title(folder, at(0, 50, -14), "SWAMP", "World 4", hex("b7f06a"), hex("223a12"))
end

---------------------------------------------------------------- Volcano: faceted cone with a glowing crater, door carved into its foot
-- (lobby-luxury r2: the old mouth was a pile of tilted cubes with a sunburst of lava sticks. Now one clear low-poly
-- silhouette in the cove mountains' facet style. The front is one mesh: rings of facets from the door rim out to the
-- volcano outline (concave sides, crater on top), so the niche, rim and slopes join without seams. Dark warm basalt
-- brightening toward the lit crater, lava seams down the flanks, stone-segment rim with a glowing entry ring.)
BUILD.Volcano = function(folder, at, F, rng)
	local V3 = Vector3.new
	local function W(v) return F:PointToWorldSpace(v) end
	local LAVA, LAVA_HOT, LAVA_GLOW = hex("ff6a10"), hex("ffc46a"), hex("ff8a3a")
	local R, SPRING = 12, 19.5 -- door opening (matches the portal screen)
	local CZ, TOP, CRATER_R = 30, 76, 14
	local SIL = { { -2, 60 }, { 18, 44 }, { 38, 31 }, { 58, 21 }, { 76, 14 } } -- { y, half width }, foot to crater
	-- elliptical cross-section: wide, shallow foothills (the door is not at the end of a deep notch), rounder up top
	local function depthScale(y) return 0.55 + 0.3 * math.clamp(y / TOP, 0, 1) end
	local function vary(c, k) return c:Lerp(k > 0 and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), math.abs(k)) end
	local function halfWidth(y)
		if y <= SIL[1][1] then return SIL[1][2] end
		for i = 1, #SIL - 1 do
			local a, b = SIL[i], SIL[i + 1]
			if y <= b[1] then return a[2] + (b[2] - a[2]) * (y - a[1]) / (b[1] - a[1]) end
		end
		return SIL[#SIL][2]
	end
	local function frontZ(x, y) -- the cone's front surface (axis at z = CZ)
		local r = halfWidth(y)
		local ax = math.min(math.abs(x), r)
		return CZ - depthScale(y) * math.sqrt(r * r - ax * ax)
	end
	local function onCircle(theta, r, y) return V3(math.sin(theta) * r, y, CZ - math.cos(theta) * r * depthScale(y)) end

	-- crater rim loop (shared by the slopes, the crater wall and the back): front -90..90, then the back
	local RIM_DEG = { -90, -30, 0, 30, 90, 130, 180, 230 }
	local rim = {}
	for i, d in ipairs(RIM_DEG) do rim[i] = onCircle(math.rad(d), CRATER_R * rng:NextNumber(0.94, 1.06), TOP + rng:NextNumber(-0.5, 0.6)) end
	rim[1] = V3(-CRATER_R, TOP, CZ)
	rim[5] = V3(CRATER_R, TOP, CZ)

	-- door outline samples (pos, outward normal) and the matching outline points of the volcano
	local door = {}
	for _, y in ipairs({ -2, 4, 10, 16 }) do table.insert(door, { Vector2.new(-R, y), Vector2.new(-1, 0) }) end
	for k = 0, 12 do
		local phi = math.pi - k / 12 * math.pi
		local n = Vector2.new(math.cos(phi), math.sin(phi))
		table.insert(door, { Vector2.new(0, SPRING) + n * R, n })
	end
	for _, y in ipairs({ 16, 10, 4, -2 }) do table.insert(door, { Vector2.new(R, y), Vector2.new(1, 0) }) end
	local outline = {} -- 21 points: left flank (vertices + midpoints), crater front rim, right flank
	for i = 1, #SIL do
		table.insert(outline, { -SIL[i][2], SIL[i][1] })
		if i < #SIL then table.insert(outline, { -(SIL[i][2] + SIL[i + 1][2]) / 2, (SIL[i][1] + SIL[i + 1][1]) / 2 }) end
	end
	local sideCount = #outline -- 9
	local O = {}
	for i = 1, sideCount do
		local x, y = outline[i][1], outline[i][2]
		O[i] = (i == sideCount) and rim[1] or V3(x, y, CZ)
	end
	O[10], O[11], O[12] = rim[2], rim[3], rim[4]
	for i = 1, sideCount do
		local src = O[sideCount + 1 - i]
		O[12 + i] = (i == 1) and rim[5] or V3(-src.X, src.Y, CZ)
	end
	local NS = #door -- 21
	assert(#O == NS, "outline/door sample mismatch")

	-- rings: reveal (behind the screen), reveal front, rim face, rim bevel, then out to the outline
	local P = {}
	local function addRing(fn) table.insert(P, {}) for s = 1, NS do P[#P][s] = fn(s) end end
	local function doorPt(s, d) local v = door[s][1] + door[s][2] * d return v end
	addRing(function(s) local v = doorPt(s, 0) return V3(v.X, v.Y, 1.4) end)
	addRing(function(s) local v = doorPt(s, 0) return V3(v.X, v.Y, -1.4) end)
	addRing(function(s) local v = doorPt(s, 3.6) return V3(v.X, v.Y, -1.8) end)
	addRing(function(s) local v = doorPt(s, 4.6) return V3(v.X, v.Y, -1.0) end)
	local RIM_RING = 4
	for _, t in ipairs({ 0.12, 0.27, 0.45, 0.65, 0.83, 1 }) do
		addRing(function(s)
			if t == 1 then return O[s] end
			local a = P[RIM_RING][s]
			local xy = Vector2.new(a.X, a.Y):Lerp(Vector2.new(O[s].X, O[s].Y), t)
			local j = 1.3 * (1 - math.abs(2 * t - 1) * 0.5)
			local x = xy.X + rng:NextNumber(-j, j)
			local y = (door[s][1].Y < 0) and -2 or (xy.Y + rng:NextNumber(-j, j))
			local k = math.min(1, t / 0.27)
			k = k * k * (3 - 2 * k)
			local z = a.Z + (frontZ(x, y) - a.Z) * k + rng:NextNumber(-0.6, 0.6)
			return V3(x, y, z)
		end)
	end

	local cone = Instance.new("Model", folder)
	cone.Name = "Cone"
	local RIM_A, RIM_B, RIM_KEY = hex("4d3846"), hex("41303c"), hex("6e4448")
	local REVEAL, BEVEL = hex("5c2e28"), hex("3a2b37")
	local FOOT, CREST = hex("261d29"), hex("5a3a42")
	local mid = (NS + 1) / 2
	local function quad(a, b, c, d, col, name, th, vary2)
		tri(cone, W(a), W(b), W(c), col, name, th)
		tri(cone, W(a), W(c), W(d), vary2 and vary(col, rng:NextNumber(-0.05, 0.05)) or col, name, th)
	end
	for k = 1, #P - 1 do
		for s = 1, NS - 1 do
			local a, b, c, d = P[k][s], P[k][s + 1], P[k + 1][s + 1], P[k + 1][s]
			local col, name, th = nil, "Slope", 1
			if k == 1 then
				col, name, th = REVEAL, "Reveal", 0.6
			elseif k == 2 then
				col, name, th = (math.abs(s + 0.5 - mid) < 1) and RIM_KEY or ((s % 2 == 0) and RIM_A or RIM_B), "Rim", 0.8
			elseif k == 3 then
				col, name, th = BEVEL, "Bevel", 0.8
			else
				local y = (a.Y + b.Y + c.Y + d.Y) / 4
				col = FOOT:Lerp(CREST, math.clamp(y / TOP, 0, 1) ^ 1.3)
				if k == 4 then col = col:Lerp(hex("6a3a34"), 0.35) end -- the niche walls catch the door glow
				col = vary(col, rng:NextNumber(-0.08, 0.06))
			end
			quad(a, b, c, d, col, name, th, k > 3)
		end
	end
	-- the flanks turn the corner toward the cliffs, so side views see a closed shape
	local function back(o, sign)
		if o.Y >= TOP - 0.01 then return sign < 0 and rim[8] or rim[6] end
		return onCircle(math.rad(sign < 0 and 230 or 130), halfWidth(o.Y), o.Y)
	end
	local SIDE = hex("221a26")
	for s = 1, sideCount - 1 do
		quad(O[s], O[s + 1], back(O[s + 1], -1), back(O[s], -1), vary(SIDE, rng:NextNumber(-0.05, 0.05)), "Flank", 1, true)
		local r1, r2 = NS + 1 - s, NS - s
		quad(O[r1], O[r2], back(O[r2], 1), back(O[r1], 1), vary(SIDE, rng:NextNumber(-0.05, 0.05)), "Flank", 1, true)
	end
	-- back of the crest: rim 130..230 down to the flanks' top-back ring
	local yb = SIL[#SIL - 1][1]
	local backLow = { back(V3(1, yb, 0), 1), onCircle(math.pi, halfWidth(yb), yb), back(V3(-1, yb, 0), -1) }
	quad(rim[6], rim[7], backLow[2], backLow[1], hex("3e2c36"), "BackRim", 1)
	quad(rim[7], rim[8], backLow[3], backLow[2], hex("3e2c36"), "BackRim", 1)
	-- crater: inner wall down to the lava
	local lip = {}
	for i, d in ipairs(RIM_DEG) do lip[i] = onCircle(math.rad(d), 9.5, TOP - 3) end
	for i = 1, #rim do
		local i1 = i % #rim + 1
		quad(rim[i], rim[i1], lip[i1], lip[i], vary(hex("8a3a26"), rng:NextNumber(-0.08, 0.08)), "CraterWall", 0.8)
	end
	local crater = part(folder, { Name = "CraterLava", Shape = Enum.PartType.Cylinder, CFrame = at(0, TOP - 2.8, CZ) * CFrame.Angles(0, 0, math.rad(90)), Size = V3(0.6, 21, 21), Material = MAT.Neon, Color = LAVA, CanCollide = false })
	part(folder, { Name = "CraterCore", Shape = Enum.PartType.Cylinder, CFrame = at(0, TOP - 2.55, CZ) * CFrame.Angles(0, 0, math.rad(90)), Size = V3(0.4, 10, 10), Material = MAT.Neon, Color = LAVA_HOT, CanCollide = false })
	light(crater, hex("ff7a2a"), 30, 1.6) -- brighter washed the whole cone flat red; the seams need dark rock around them
	local smoke = part(folder, { Name = "Smoke", CFrame = at(0, TOP + 1, CZ), Size = V3(9, 1, 9), Transparency = 1, CanCollide = false, CanQuery = false })
	emitter(smoke, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(hex("6a4a52"), hex("3a3040")), LightInfluence = 0.5, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.75), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 22) }), Lifetime = NumberRange.new(8, 12), Rate = 2.5, Speed = NumberRange.new(3, 5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10), EmissionDirection = Enum.NormalId.Top, Acceleration = V3(1.5, 0.4, 0) })
	emitter(smoke, { Color = ColorSequence.new(LAVA_HOT, LAVA), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(2, 3.5), Rate = 9, Speed = NumberRange.new(7, 12), SpreadAngle = Vector2.new(22, 22), EmissionDirection = Enum.NormalId.Top, Acceleration = V3(0, -4, 0) })

	-- lava seams down the flanks, along the facet edges of one ring (so they lie on the surface)
	local seams = Instance.new("Model", folder)
	seams.Name = "LavaSeams"
	local function normalAt(k, s)
		local along = P[k][math.min(NS, s + 1)] - P[k][math.max(1, s - 1)]
		local out = P[math.min(#P, k + 1)][s] - P[math.max(1, k - 1)][s]
		local n = along:Cross(out).Unit
		if n.Z > 0 then n = -n end -- face the plaza
		return n
	end
	-- a seam follows facet edges only: along a ring, along a sample line, or a quad's own diagonal
	local function seam(path, w0, w1)
		for i = 1, #path - 1 do
			local ka, sa, kb, sb = path[i][1], path[i][2], path[i + 1][1], path[i + 1][2]
			local a, b = P[ka][sa], P[kb][sb]
			local n = (normalAt(ka, sa) + normalAt(kb, sb)).Unit
			local wn = F:VectorToWorldSpace(n)
			local pa, pb = W(a) + wn * 0.55, W(b) + wn * 0.55
			local width = w0 + (w1 - w0) * (i - 1) / math.max(1, #path - 2)
			strip(seams, pa, pb, wn, width, 0.3, LAVA, MAT.Neon, 0, "Seam")
			strip(seams, pa - wn * 0.1, pb - wn * 0.1, wn, width * 2.4, 0.2, LAVA_GLOW, MAT.Neon, 0.6, "SeamGlow")
		end
	end
	-- lava pours over the front lip of the crater and splits into two meandering flows down the face
	local FLOW_OCEAN = { { 10, 12 }, { 9, 12 }, { 8, 12 }, { 8, 13 }, { 8, 14 }, { 7, 14 }, { 7, 15 }, { 7, 16 }, { 8, 17 }, { 8, 18 }, { 8, 19 } }
	local FLOW_BOARDS = { { 10, 10 }, { 9, 10 }, { 8, 10 }, { 8, 9 }, { 7, 8 }, { 7, 7 }, { 8, 7 }, { 8, 6 }, { 7, 5 }, { 7, 4 } }
	seam(FLOW_OCEAN, 2, 0.8)
	seam(FLOW_BOARDS, 1.7, 0.6)
	local K80, SEAM_END = 8, 19

	-- dark backing behind the screen (a shadow gap between the screen and the reveal)
	part(folder, { Name = "Throat", CFrame = at(0, (SPRING + R) / 2, 2.2), Size = V3(2 * R + 3, SPRING + R + 4, 1.2), Material = MAT.SmoothPlastic, Color = hex("140a08") })
	-- glowing entry ring on the rim face
	local ring = Instance.new("Model", folder)
	ring.Name = "EntryRing"
	local nF = F:VectorToWorldSpace(V3(0, 0, -1))
	for s = 1, NS - 1 do
		local a, b = doorPt(s, 0.45), doorPt(s + 1, 0.45)
		local pa, pb = W(V3(a.X, math.max(a.Y, 0), -1.85)), W(V3(b.X, math.max(b.Y, 0), -1.85))
		strip(ring, pa, pb, nF, 0.55, 0.3, LAVA, MAT.Neon, 0, "Ring")
		strip(ring, pa + nF * 0.05, pb + nF * 0.05, nF, 1.6, 0.15, LAVA_GLOW, MAT.Neon, 0.6, "RingGlow")
	end
	local glow = part(folder, { Name = "Glow", CFrame = at(0, 14, -7), Size = Vector3.one, Transparency = 1, CanCollide = false, CanQuery = false })
	light(glow, LAVA_GLOW, 18, 1.2)

	-- foot: low-poly boulders, a lava pool where the long seam ends
	local BASALT = hex("2e2430")
	local foot = Instance.new("Model", folder)
	foot.Name = "Foot"
	for _, b in ipairs({ { -24, -6, 5.5 }, { -32, -2, 4 }, { -19, -10, 3 }, { 22, -7, 4.2 }, { 30, -11, 2.6 }, { 54, 3, 4.5 } }) do
		facetRock(foot, at(b[1], 2.2, b[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), V3(b[3] * 1.4, b[3], b[3] * 1.2), vary(BASALT, rng:NextNumber(-0.05, 0.08)), rng)
	end
	local endPt = P[K80][SEAM_END]
	local px, pz = endPt.X + 3, frontZ(endPt.X + 3, 0) - 6
	local pool = part(folder, { Name = "LavaPool", Shape = Enum.PartType.Cylinder, CFrame = at(px, 2.55, pz) * CFrame.Angles(0, 0, math.rad(90)), Size = V3(0.4, 10, 10), Material = MAT.Neon, Color = LAVA, CanCollide = false })
	part(folder, { Name = "LavaPoolCore", Shape = Enum.PartType.Cylinder, CFrame = at(px, 2.7, pz) * CFrame.Angles(0, 0, math.rad(90)), Size = V3(0.3, 5, 5), Material = MAT.Neon, Color = LAVA_HOT, CanCollide = false })
	light(pool, LAVA_GLOW, 20, 1.6)
	emitter(pool, { Color = ColorSequence.new(LAVA_HOT, LAVA), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(1.5, 2.5), Rate = 5, Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(25, 25), Acceleration = V3(0, -3, 0), EmissionDirection = Enum.NormalId.Right })
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		facetRock(foot, at(px + math.cos(a) * 5.8, 2.2, pz + math.sin(a) * 5.8) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), V3(2.6, 1.6, 2.2), vary(BASALT, rng:NextNumber(-0.04, 0.06)), rng)
	end
	-- the lava runs from the seam's end down into the pool
	strip(seams, W(endPt) + F:VectorToWorldSpace(normalAt(K80, SEAM_END)) * 0.55, at(px - 2, 2.7, pz + 3).Position, F:VectorToWorldSpace(V3(0, 1, -0.3).Unit), 0.9, 0.3, LAVA, MAT.Neon, 0, "Seam")
	title(folder, at(0, 44, -3), "VOLCANO", "World 5", hex("ffa04a"), hex("4a1606"))
end

---------------------------------------------------------------- Ocean Islands: giant seashell over a lagoon, palms
BUILD.OceanIslands = function(folder, at, F, rng)
	local SHELL = { hex("f6d9c8"), hex("f2c9b5"), hex("f9e4d6") }
	local RIB = { hex("e8a98f"), hex("eab59c") }
	local shell = Instance.new("Folder", folder)
	shell.Name = "Shell"
	local hinge = Vector3.new(0, -6, 8)
	for i = 0, 18 do
		local t = math.rad(28 + i * (124 / 18))
		local dir = Vector3.new(math.cos(t), math.sin(t), 0)
		local len = 42
		local mid = hinge + dir * len / 2
		local even = i % 2 == 0
		local w = 8.5 -- wide enough to overlap the next rib: one continuous fan, no gaps
		local cf = CFrame.fromMatrix(mid, Vector3.new(-dir.Y, dir.X, 0), dir)
		local color = even and pick(rng, SHELL) or pick(rng, RIB)
		part(shell, { Name = "Rib", CFrame = at(0, 0, 0) * cf * CFrame.new(0, 0, even and -0.8 or 0.4), Size = Vector3.new(w, len, 3), Material = MAT.SmoothPlastic, Color = color })
		-- scalloped rim: a flat disc at the end of each rib, facing the plaza
		local tip = hinge + dir * (len - 1)
		part(shell, { Name = "Scallop", Shape = Enum.PartType.Cylinder, CFrame = at(tip.X, tip.Y, tip.Z + (even and -0.8 or 0.4)) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(3, w, w), Material = MAT.SmoothPlastic, Color = color })
	end
	archRing(shell, at, rng, { Thick = 3.4, Depth = 3, Material = MAT.SmoothPlastic, Colors = { hex("ff8f7a"), hex("ff9e8a") }, Count = 15, Name = "ShellRim", Z = -2.8 })
	local pearl = ball(shell, at(0, 44, 6), 6, hex("fff8f0"), MAT.SmoothPlastic, { Reflectance = 0.25 })
	light(pearl, hex("fff2e6"), 16, 0.8)
	for i = 1, 8 do
		local x = rng:NextNumber(-24, 24)
		if math.abs(x) > 12 then part(folder, { Name = "Sand", Shape = Enum.PartType.Ball, CFrame = at(x, -3.6, rng:NextNumber(-12, -2)), Size = Vector3.one * rng:NextNumber(9, 13), Material = MAT.Sand, Color = pick(rng, { hex("f3e0b0"), hex("ecd7a2") }) }) end
	end
	part(folder, { Name = "Lagoon", Shape = Enum.PartType.Cylinder, CFrame = at(-18, 0.12, -14) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(0.3, 12, 12), Material = MAT.Glass, Color = hex("3fd0d8"), Transparency = 0.25 })
	local CORAL = { hex("ff6f91"), hex("ff9f5a"), hex("b88cff"), hex("ffd36b") }
	for i = 1, 10 do
		local x = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(13, 20)
		local z = rng:NextNumber(-8, 0)
		local c = pick(rng, CORAL)
		for k = 1, 3 do
			cyl(folder, at(x, 1.6, z) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-25, 25))), rng:NextNumber(2.5, 4.5), 0.8, c, nil, "Coral")
		end
		ball(folder, at(x, 0.6, z), 2, c)
	end
	for i = 1, 4 do
		local x, z = rng:NextNumber(-28, 28), rng:NextNumber(-14, -6)
		if math.abs(x) > 12 then
			for k = 0, 4 do
				part(folder, { Name = "Starfish", CFrame = at(x, 0.15, z) * CFrame.Angles(0, k / 5 * math.pi * 2, 0) * CFrame.new(0, 0, -0.8), Size = Vector3.new(0.7, 0.25, 1.6), Color = hex("ff8a5c") })
			end
		end
	end
	for _, s in ipairs({ { 24, -6, 10 }, { -24, -2, -8 } }) do
		local top = bentTrunk(folder, at(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3] * 9), 0), 6, 3.4, 2, 1.4, s[3], hex("a8865c"), MAT.Wood)
		for k = 0, 6 do
			local leaf = top * CFrame.Angles(0, k / 7 * math.pi * 2, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -4.2)
			part(folder, { Name = "Frond", CFrame = leaf, Size = Vector3.new(2.4, 0.4, 9), Material = MAT.Grass, Color = pick(rng, { hex("4fa64a"), hex("5cb453") }) })
		end
		ball(folder, top * CFrame.new(0, -0.6, 0), 1.6, hex("6b4a2f"))
	end
	title(folder, at(0, 52, -10), "OCEAN ISLANDS", "World 6", hex("7ff0ec"), hex("0e3f52"), 44)
end

---------------------------------------------------------------- Haunted Forest: crypt gate in a mound of dead trees
BUILD.HauntedForest = function(folder, at, F, rng)
	local STONE = { hex("4a4656"), hex("534e60"), hex("433f4e") }
	local EARTH = { hex("2e2a36"), hex("35303e"), hex("29252f") }
	for _, d in ipairs({ { 0, 2, 30, 34 }, { -28, -2, 20, 22 }, { 28, -2, 20, 22 }, { -20, 18, 34, 20 }, { 20, 18, 34, 20 }, { 0, 26, 40, 22 } }) do
		ball(folder, at(d[1], d[2], d[3]), d[4] * 2, pick(rng, EARTH), MAT.Ground)
	end
	tunnelPortal(folder, at, rng, {
		Radius = 12, Spring = 19.5, HalfWidth = 18, Height = 38, Round = 0, Depth = 3, Stones = STONE, Trim = { hex("5d5869"), hex("625c70") },
		Key = hex("7b5ca8"), Mortar = hex("1c1a22"), Voussoirs = 15,
	})
	for _, sgn in ipairs({ -1, 1 }) do
		wedge(folder, at(sgn * 9.5, 44, 0) * CFrame.Angles(0, math.rad(sgn < 0 and 90 or -90), 0), Vector3.new(3.4, 12, 19), hex("3d394a"), MAT.Slate, "Gable")
	end
	local orb = ball(folder, at(0, 51.5, -1), 3.4, hex("b48cff"), MAT.Neon)
	light(orb, hex("b48cff"), 20, 1.4)
	for i = 1, 9 do
		local x = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(14, 34)
		local z = rng:NextNumber(-16, -2)
		local g = part(folder, { Name = "Grave", CFrame = at(x, 1.8, z) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), math.rad(rng:NextNumber(-20, 20)), math.rad(rng:NextNumber(-10, 10))), Size = Vector3.new(2.6, 3.6, 0.7), Material = MAT.Slate, Color = pick(rng, STONE) })
		part(folder, { Name = "GraveTop", Shape = Enum.PartType.Cylinder, CFrame = g.CFrame * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.7, 2.6, 2.6), Material = MAT.Slate, Color = g.Color })
	end
	for _, sgn in ipairs({ -1, 1 }) do
		local post = at(sgn * 16, 0, -6) * CFrame.Angles(0, 0, math.rad(sgn * 6))
		cyl(folder, post * CFrame.new(0, 4, 0), 8, 0.6, hex("1e1b24"), MAT.Metal, "LanternPost")
		local lamp = part(folder, { Name = "Lantern", CFrame = post * CFrame.new(0, 8.6, 0), Size = Vector3.new(1.6, 2, 1.6), Material = MAT.Neon, Color = hex("7dff9a") })
		light(lamp, hex("7dff9a"), 16, 1.2)
	end
	local function deadTree(base, h)
		local cf = base
		for s2 = 1, 4 do
			cyl(folder, cf * CFrame.new(0, h / 8, 0), h / 4 + 0.4, 2.4 - s2 * 0.4, hex("2a2430"), MAT.Wood, "DeadTrunk")
			cf = cf * CFrame.new(0, h / 4, 0) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), 0, math.rad(rng:NextNumber(-14, 14)))
			if s2 >= 2 then
				local limb = cf * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(40, 70)))
				cyl(folder, limb * CFrame.new(0, h / 10, 0), h / 5, 0.9, hex("2a2430"), MAT.Wood, "Limb")
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	for _, s in ipairs({ { -24, 30, 22 }, { 22, 28, 26 }, { -6, 40, 20 }, { 36, 14, 18 }, { -38, 12, 20 } }) do
		local hit = workspace:Raycast(at(s[1], 120, s[2]).Position, Vector3.new(0, -200, 0), params)
		local p = hit and hit.Position or at(s[1], 0, s[2]).Position
		deadTree(CFrame.new(p) * F.Rotation, s[3])
	end
	local wisp = part(folder, { Name = "Wisps", CFrame = at(0, 14, -8), Size = Vector3.new(50, 20, 18), Transparency = 1, CanCollide = false, CanQuery = false })
	emitter(wisp, { Color = ColorSequence.new(hex("c7a6ff"), hex("7dffda")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(3, 5), Rate = 5, Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180) })
	local fog = part(folder, { Name = "GroundFog", CFrame = at(0, 1, -8), Size = Vector3.new(60, 1, 20), Transparency = 1, CanCollide = false, CanQuery = false })
	emitter(fog, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(hex("8a7aa8")), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 9) }), Lifetime = NumberRange.new(6, 9), Rate = 3, Speed = NumberRange.new(0.3, 0.8) })
	title(folder, at(0, 60, -10), "HAUNTED FOREST", "World 7", hex("c9a6ff"), hex("2a1450"), 46)
end

---------------------------------------------------------------- Sky Realm: marble arch floating on clouds
BUILD.SkyRealm = function(folder, at, F, rng)
	local MARBLE = { hex("f3f1ec"), hex("ebe8e2"), hex("faf8f4") }
	local GOLD = hex("e0b64a")
	local arch = Instance.new("Folder", folder)
	arch.Name = "Arch"
	archRing(arch, at, rng, { Thick = 4.6, Depth = 4.6, Material = MAT.Marble, Colors = MARBLE, Count = 17, Name = "Marble" })
	archRing(arch, at, rng, { Thick = 0.7, Depth = 4.9, Material = MAT.Foil, Colors = { GOLD }, Count = 17, Name = "Gold", Radius = 16.6, Jambs = false })
	for _, sgn in ipairs({ -1, 1 }) do
		part(arch, { Name = "Column", Shape = Enum.PartType.Cylinder, CFrame = at(sgn * 21, 17, -1) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(34, 4.6, 4.6), Material = MAT.Marble, Color = MARBLE[1] })
		part(arch, { Name = "ColumnCap", CFrame = at(sgn * 21, 35, -1), Size = Vector3.new(6.4, 2, 6.4), Material = MAT.Marble, Color = MARBLE[2] })
		local o = ball(arch, at(sgn * 21, 38.6, -1), 4, hex("ffe9a8"), MAT.Neon)
		light(o, hex("fff0c0"), 18, 1)
		for k = 0, 4 do
			part(arch, { Name = "Feather", CFrame = at(sgn * (24 + k * 1.6), 36 + k * 1.8, -1) * CFrame.Angles(0, 0, math.rad(sgn * (-30 - k * 10))), Size = Vector3.new(1.4, 7 - k * 0.6, 1), Material = MAT.SmoothPlastic, Color = MARBLE[3] })
		end
	end
	part(folder, { Name = "Throat", CFrame = at(0, 16, 3), Size = Vector3.new(26, 34, 2), Material = MAT.SmoothPlastic, Color = hex("cfe6ff") })
	for i = 1, 26 do
		local x = rng:NextNumber(-40, 40)
		local z = rng:NextNumber(-12, 24)
		if not (math.abs(x) < 12 and z < 2) then
			ball(folder, at(x, rng:NextNumber(-3, 4), z), rng:NextNumber(8, 15), hex("ffffff"), MAT.SmoothPlastic)
		end
	end
	for _, s in ipairs({ { -34, 30, 10, 9 }, { 32, 40, 16, 7 }, { 44, 22, 0, 6 }, { -46, 46, 20, 6 } }) do
		local cf = at(s[1], s[2], s[3])
		part(folder, { Name = "IsletRock", Shape = Enum.PartType.Ball, CFrame = cf * CFrame.new(0, -s[4] * 0.45, 0), Size = Vector3.one * s[4] * 1.4, Material = MAT.Slate, Color = hex("b9b1a6") })
		part(folder, { Name = "IsletTop", Shape = Enum.PartType.Cylinder, CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(1.6, s[4] * 1.7, s[4] * 1.7), Material = MAT.Grass, Color = hex("8fd47a") })
		ball(folder, cf * CFrame.new(rng:NextNumber(-2, 2), 2.6, 0), s[4] * 0.7, hex("6fbf62"), MAT.Grass)
	end
	local wind = part(folder, { Name = "Wind", CFrame = at(0, 30, -4), Size = Vector3.new(60, 30, 4), Transparency = 1, CanCollide = false, CanQuery = false })
	emitter(wind, { Color = ColorSequence.new(hex("ffffff")), LightEmission = 0.4, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new(0.3), Lifetime = NumberRange.new(2, 3), Rate = 6, Speed = NumberRange.new(6, 9), EmissionDirection = Enum.NormalId.Left })
	title(folder, at(0, 56, -10), "SKY REALM", "World 8", hex("fff0b0"), hex("5a4410"), 40)
end

---------------------------------------------------------------- driver
local function portalFrame(pm)
	local screen = pm:FindFirstChild("Screen")
	if not screen then return nil end
	local s = screen.CFrame
	local look = Vector3.new(s.LookVector.X, 0, s.LookVector.Z).Unit
	-- base = the old floor line under the screen (lobby-luxury: the floor is terrain with mounds now, so a raycast
	-- would lift a rebuilt landmark off its door; every landmark was built on this line)
	local y = s.Position.Y - screen.Size.Y / 2 - 1.5
	local base = Vector3.new(s.Position.X, y, s.Position.Z)
	return CFrame.lookAt(base, base + look)
end

local function backupFrame(pm)
	local backup = ServerStorage:FindFirstChild("LobbyPortalBackup") or Instance.new("Folder")
	backup.Name = "LobbyPortalBackup"
	backup.Parent = ServerStorage
	local f = pm:FindFirstChild("Frame")
	if f then
		local holder = backup:FindFirstChild(pm.Name) or Instance.new("Folder")
		holder.Name = pm.Name
		holder.Parent = backup
		f.Parent = holder
	end
end

function M.Build(only)
	local lobby = workspace:FindFirstChild("Lobby")
	assert(lobby, "no workspace.Lobby")
	local root = lobby:FindFirstChild("PortalScapes") or Instance.new("Model")
	root.Name = "PortalScapes"
	root.Parent = lobby
	local want = nil
	if only then
		want = {}
		for _, id in ipairs(only) do want[id] = true end
	end
	local built = 0
	for id, fn in pairs(BUILD) do
		if not want or want[id] then
			local pm = lobby.Portals:FindFirstChild("Portal_" .. id)
			if pm then
				local old = root:FindFirstChild(id)
				if old then old:Destroy() end
				local F = portalFrame(pm)
				local folder = Instance.new("Model")
				folder.Name = id
				folder.Parent = root
				local rng = Random.new(#id * 97 + 13)
				clearArea(F, Vector3.new(0, 0, -4), 34) -- lobby props where the landmark goes
				fn(folder, function(x, y, z) return F * CFrame.new(x, y, z) end, F, rng)
				backupFrame(pm)
				built += #folder:GetDescendants()
			end
		end
	end
	return built
end

function M.Restore()
	local lobby = workspace.Lobby
	local backup = ServerStorage:FindFirstChild("LobbyPortalBackup")
	if backup then
		for _, holder in ipairs(backup:GetChildren()) do
			local pm = lobby.Portals:FindFirstChild(holder.Name)
			local f = holder:FindFirstChild("Frame")
			if pm and f then f.Parent = pm end
		end
	end
	local cleared = backup and backup:FindFirstChild("Cleared")
	if cleared then
		for _, ov in ipairs(cleared:GetChildren()) do
			local item = ov:FindFirstChildWhichIsA("Instance")
			if item and ov.Value then item.Parent = ov.Value end
		end
		cleared:Destroy()
	end
	local root = lobby:FindFirstChild("PortalScapes")
	if root then root:Destroy() end
end

return M
