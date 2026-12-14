-- LobbyPremium.Museum: the Item Index hall as a real museum gallery (user request 2026-12-14: "so bright in there and
-- nothing that makes it look like a museum"). Photo study and plan: docs/design-review/lobby-museum/NOTE.md.
-- Dark room, lit objects: oxblood walls on a walnut wainscot, a navy coffered vault, a dark polished floor with a red
-- runner, one centrepiece under glass behind velvet ropes, six lid-lit glass vitrines (Legendary -> Infinite), eight
-- gold-framed world paintings with picture lights, benches, a rarity-scale panel, and a marble front wall with a grand
-- doorway that fills the cave mouth behind the portico columns.
-- Geometry only: the client (LobbyMuseum) puts the items in the cases, paints the pictures and writes the labels.
-- Edit-time: require(clone)() builds workspace.Lobby.Museum.Hall (rebuilds it if it exists);
-- require(clone)({ Restore = true }) removes it and brings back the old ceiling lights and the cave glow.
-- Coordinates are in the museum's Origin space (attribute Origin): +Z runs into the hall, Y = 0 is the floor top.
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local rgb, SM = Kit.rgb, Kit.SM
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball

local WALL = rgb(66, 19, 27)
local WALNUT, WALNUT_DARK = rgb(46, 29, 22), rgb(26, 17, 14)
local GOLD, GOLD_DARK = rgb(205, 162, 74), rgb(118, 88, 40)
local FRONT_STONE = rgb(172, 160, 146) -- the wall behind the portico sits in shadow, so the lit doorway stands out
local VAULT = rgb(22, 27, 46)
local FLOOR_A, FLOOR_B = rgb(26, 24, 30), rgb(42, 37, 46)
local MARBLE, MARBLE_SHADE = rgb(236, 230, 218), rgb(212, 204, 190)
local BLACK_MARBLE = rgb(18, 16, 22)
local VELVET, VELVET_DARK = rgb(130, 18, 36), rgb(82, 10, 22)
local LEATHER = rgb(96, 24, 34)
local GLASS_TINT = rgb(214, 232, 240)
local BRASS = rgb(186, 146, 70)
local PLAQUE_BLACK = rgb(16, 14, 18)
local WARM = rgb(255, 224, 182)

-- room
local RX = 29 -- side wall centre (inner face 28.5)
local Z0, Z1 = 3, 46 -- inner faces of the front and back walls
local WH = 15 -- wall height up to the vault springing
local VTOP = 25 -- vault crown
local R = (RX * RX + (VTOP - WH) ^ 2) / (2 * (VTOP - WH))
local VC = VTOP - R
local AMAX = math.asin(RX / R)
local function vaultY(x) return VC + math.sqrt(math.max(0, R * R - x * x)) end
local function vaultX(y) return math.sqrt(math.max(0, R * R - (y - VC) ^ 2)) end
local DOOR_W, DOOR_H = 8.5, 13 -- door half-width and height (the door head stays under the cornice)
local CENTER_Z = 29.5

-- cave mouth cross-section near Z = 2 (raycast), half-width at height y
local MOUTH = { { 0, 44 }, { 2, 43.5 }, { 13, 41.5 }, { 23, 37.5 }, { 32, 30.5 }, { 39, 22.5 }, { 44, 11.5 }, { 46.5, 0 } }
local function mouthX(y)
	for i = 1, #MOUTH - 1 do
		local a, b = MOUTH[i], MOUTH[i + 1]
		if y <= b[1] then return a[2] + (b[2] - a[2]) * math.clamp((y - a[1]) / (b[1] - a[1]), 0, 1) end
	end
	return 0
end

local O -- origin CFrame
local function P(parent, name, cf, size, color, mat, shape)
	local p = Kit.part(parent, name, O * cf, size, color, mat or SM, shape)
	p.CastShadow = size.X > 2 and size.Y > 2 or size.Z > 2 and size.Y > 2
	return p
end
local function C(x, y, z) return CFrame.new(x, y, z) end
-- a part whose Front face looks along dir (origin space)
local function facing(x, y, z, dir) return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x, y, z) + dir) end
local function vcyl(parent, name, x, y0, z, h, d, color, mat)
	return P(parent, name, C(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h, d, d), color, mat, CYL)
end
local function spot(parent, face, angle, range, brightness, color, shadows)
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = face, angle, range, brightness, color or WARM, shadows == true
	l.Parent = parent
	return l
end
local function invisible(p)
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = 1, false, false, false, false
	return p
end
local function nocollide(p)
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	return p
end

---------------------------------------------------------------- shell
local function buildShell(hall)
	local m = Kit.model(hall, "Shell")
	-- floor: dark polished checker
	local floor = Kit.model(m, "Floor")
	for i = 0, 13 do
		for j = 0, 10 do
			local t = P(floor, "Tile", C(-26 + i * 4, 0, Z0 + 2 + j * 4), Vector3.new(4, 0.3, 4), (i + j) % 2 == 0 and FLOOR_A or FLOOR_B)
			t.Reflectance = 0.06
		end
	end
	local th = P(floor, "Threshold", C(0, 0.05, 2.2), Vector3.new(DOOR_W * 2, 0.4, 1.8), BLACK_MARBLE)
	th.Reflectance = 0.08
	-- side and back walls
	for _, s in ipairs({ -1, 1 }) do
		P(m, "SideWall", C(s * RX, WH / 2, (Z0 + Z1) / 2), Vector3.new(1, WH, Z1 - Z0 + 1), WALL)
	end
	P(m, "BackWall", C(0, WH / 2, Z1 + 0.5), Vector3.new(RX * 2 + 1, WH, 1), WALL)
	-- lunettes above the cornice, back and front, following the vault
	for y = WH, VTOP - 1 do
		local w = vaultX(y) + 0.6
		P(m, "Lunette", C(0, y + 0.5, Z1 + 0.5), Vector3.new(w * 2, 1, 1), WALL)
		P(m, "LunetteFront", C(0, y + 0.5, Z0 - 0.2), Vector3.new(w * 2, 1, 0.4), WALL)
	end
	-- front wall inside face, either side of the door, up to the cornice
	for _, s in ipairs({ -1, 1 }) do
		local w = RX - DOOR_W
		P(m, "FrontInner", C(s * (DOOR_W + w / 2), WH / 2, Z0 - 0.2), Vector3.new(w, WH, 0.4), WALL)
	end
	P(m, "FrontInnerOverDoor", C(0, (DOOR_H + WH) / 2, Z0 - 0.2), Vector3.new(DOOR_W * 2, WH - DOOR_H, 0.4), WALL)

	-- wainscot, rail, baseboard and cornice on all four walls
	local function band(name, y, h, depth, color, mat)
		for _, s in ipairs({ -1, 1 }) do
			P(m, name, C(s * (RX - 0.5 - depth / 2), y, (Z0 + Z1) / 2), Vector3.new(depth, h, Z1 - Z0), color, mat)
			if y - h / 2 < DOOR_H + 0.7 then -- beside the door only
				local w = RX - 0.5 - DOOR_W
				P(m, name, C(s * (DOOR_W + w / 2), y, Z0 + depth / 2), Vector3.new(w, h, depth), color, mat)
			end
		end
		if y - h / 2 >= DOOR_H + 0.7 then -- above the door head: right across the front wall
			P(m, name, C(0, y, Z0 + depth / 2), Vector3.new((RX - 0.5) * 2, h, depth), color, mat)
		end
		P(m, name, C(0, y, Z1 - depth / 2), Vector3.new((RX - 0.5) * 2, h, depth), color, mat)
	end
	band("Wainscot", 1.75, 3.5, 0.35, WALNUT)
	band("Baseboard", 0.35, 0.7, 0.55, WALNUT_DARK)
	band("Rail", 3.55, 0.28, 0.6, GOLD)
	band("Cornice", WH - 0.5, 1.1, 1.0, WALNUT)
	band("CorniceGold", WH - 1.15, 0.22, 1.12, GOLD)
	band("CorniceTop", WH + 0.1, 0.3, 1.3, WALNUT_DARK)
	-- wainscot stiles (panelled look)
	for z = Z0 + 2, Z1 - 1, 3.5 do
		for _, s in ipairs({ -1, 1 }) do P(m, "Stile", C(s * (RX - 0.9), 1.9, z), Vector3.new(0.2, 2.6, 0.3), WALNUT_DARK) end
	end
	for x = -26, 26, 3.5 do P(m, "Stile", C(x, 1.9, Z1 - 0.4), Vector3.new(0.3, 2.6, 0.2), WALNUT_DARK) end

	-- coffered barrel vault
	local vault = Kit.model(m, "Vault")
	local n = 16
	local da = 2 * AMAX / n
	local chord = 2 * R * math.sin(da / 2) + 0.08
	for i = 0, n - 1 do
		local a = -AMAX + da * (i + 0.5)
		local cf = C(R * math.sin(a), VC + R * math.cos(a), 0) * CFrame.Angles(0, 0, -a) * C(0, 0.3, 0)
		P(vault, "Panel", C(0, 0, (Z0 + Z1) / 2) * cf, Vector3.new(chord, 0.6, Z1 - Z0 + 1.4), VAULT)
	end
	local ribA = { 0 } -- transverse arches plus one crown spine (a full grid read as a greenhouse cage)
	local ribZ = {}
	for z = Z0 + 4.3, Z1 - 3, 6.1 do table.insert(ribZ, z) end
	for _, z in ipairs(ribZ) do -- transverse ribs
		for i = 0, n - 1 do
			local a = -AMAX + da * (i + 0.5)
			local cf = C(R * math.sin(a), VC + R * math.cos(a), z) * CFrame.Angles(0, 0, -a) * C(0, -0.15, 0)
			nocollide(P(vault, "Rib", cf, Vector3.new(chord, 0.32, 0.45), GOLD_DARK))
		end
	end
	for _, a in ipairs(ribA) do -- longitudinal ribs and rosettes
		if math.abs(a) < AMAX - 0.01 then
			local cf = C(R * math.sin(a), VC + R * math.cos(a), (Z0 + Z1) / 2) * CFrame.Angles(0, 0, -a) * C(0, -0.15, 0)
			nocollide(P(vault, "Rib", cf, Vector3.new(0.45, 0.32, Z1 - Z0), GOLD_DARK))
			for _, z in ipairs(ribZ) do
				local r = nocollide(P(vault, "Rosette", C(R * math.sin(a), VC + R * math.cos(a), z) * CFrame.Angles(0, 0, -a) * C(0, -0.35, 0), Vector3.new(0.25, 0.95, 0.95), GOLD, SM, CYL))
				r.CFrame = r.CFrame * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end
	return m
end

---------------------------------------------------------------- front wall (outside face) and doorway
local function buildFront(hall)
	local m = Kit.model(hall, "Front")
	local zf, depth = 2.1, 1.0 -- outer marble layer Z 1.6..2.6
	-- below the door head: left and right of the door
	for _, s in ipairs({ -1, 1 }) do
		local x0, x1 = DOOR_W, mouthX(0) + 1.5
		P(m, "Stone", C(s * (x0 + x1) / 2, DOOR_H / 2, zf), Vector3.new(x1 - x0, DOOR_H, depth), FRONT_STONE)
	end
	local y = DOOR_H
	while y < 47.5 do
		local h = math.min(2, 47.5 - y)
		local w = mouthX(y) + 1.5
		if w > 0.5 then P(m, "Stone", C(0, y + h / 2, zf), Vector3.new(w * 2, h, depth), FRONT_STONE) end
		y += h
	end
	-- ashlar joints on the outside face
	for jy = 4, 44, 4 do
		local w = mouthX(jy)
		if jy <= DOOR_H + 8 then -- beside the door and its pediment
			for _, s in ipairs({ -1, 1 }) do
				local x0, x1 = jy < DOOR_H and DOOR_W + 2.2 or DOOR_W + 4.2, w
				if x1 > x0 then nocollide(P(m, "Joint", C(s * (x0 + x1) / 2, jy, 1.57), Vector3.new(x1 - x0, 0.16, 0.1), rgb(150, 139, 126))) end
			end
		elseif w > 1 then
			nocollide(P(m, "Joint", C(0, jy, 1.57), Vector3.new(w * 2, 0.16, 0.1), rgb(150, 139, 126)))
		end
	end
	-- doorway: pilasters, lintel with frieze, cornice and pediment
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Pilaster", C(s * (DOOR_W + 1), DOOR_H / 2, 1.25), Vector3.new(2, DOOR_H, 0.7), MARBLE)
		P(m, "PilasterBase", C(s * (DOOR_W + 1), 0.5, 1.15), Vector3.new(2.6, 1, 0.9), MARBLE_SHADE)
		P(m, "PilasterCap", C(s * (DOOR_W + 1), DOOR_H - 0.4, 1.15), Vector3.new(2.6, 0.8, 0.9), MARBLE_SHADE)
		nocollide(P(m, "RevealGold", C(s * (DOOR_W - 0.06), DOOR_H / 2, 2.1), Vector3.new(0.12, DOOR_H, 1.0), GOLD))
	end
	P(m, "Lintel", C(0, DOOR_H + 1.2, 1.25), Vector3.new(DOOR_W * 2 + 4, 2.4, 0.7), MARBLE)
	invisible(P(m, "Frieze", facing(0, DOOR_H + 1.2, 0.88, Vector3.new(0, 0, -1)), Vector3.new(DOOR_W * 2 + 2, 1.8, 0.05), MARBLE))
	P(m, "DoorCornice", C(0, DOOR_H + 2.75, 1.05), Vector3.new(DOOR_W * 2 + 6, 0.7, 1.1), MARBLE_SHADE)
	nocollide(P(m, "DoorCorniceGold", C(0, DOOR_H + 2.42, 0.5), Vector3.new(DOOR_W * 2 + 6.1, 0.14, 0.12), GOLD))
	-- a glowing half-moon fanlight over the door (drawn on a SurfaceGui: amber glass, gold glazing bars, marble arch)
	local fan = invisible(P(m, "Fanlight", facing(0, DOOR_H + 3.1 + 3.6, 1.5, Vector3.new(0, 0, -1)), Vector3.new(15, 7.2, 0.05), WARM))
	do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0, 1.4
		g.Parent = fan
		local clip = Instance.new("Frame")
		clip.Size, clip.BackgroundTransparency, clip.ClipsDescendants = UDim2.fromScale(1, 1), 1, true
		clip.Parent = g
		local disc = Instance.new("Frame")
		disc.AnchorPoint, disc.Position, disc.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 1), UDim2.new(1, -24, 2, -24)
		disc.BackgroundColor3, disc.BorderSizePixel = rgb(255, 190, 96), 0
		disc.Parent = clip
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = disc
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(rgb(255, 236, 190), rgb(232, 132, 52))
		grad.Parent = disc
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness = MARBLE, 12
		st.Parent = disc
		for k = 1, 5 do -- glazing bars through the hub (GUI objects turn about their own centre; the lower half is clipped)
			local bar = Instance.new("Frame")
			bar.AnchorPoint, bar.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			bar.Size, bar.Rotation = UDim2.new(1, 0, 0, 7), 180 * k / 6
			bar.BackgroundColor3, bar.BorderSizePixel = GOLD_DARK, 0
			bar.Parent = disc
		end
		local hub = Instance.new("Frame")
		hub.AnchorPoint, hub.Position, hub.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(90, 90)
		hub.BackgroundColor3, hub.BorderSizePixel = GOLD, 0
		hub.Parent = disc
		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0.5, 0)
		hc.Parent = hub
	end
	local fanGlow = invisible(P(m, "FanlightGlow", C(0, DOOR_H + 5, 0.2), Vector3.new(0.2, 0.2, 0.2), WARM))
	Kit.light(fanGlow, rgb(255, 190, 110), 14, 0.8, false)
	-- exhibition banners between the door and the columns
	for _, s in ipairs({ -1, 1 }) do
		local bx, top, bh, bw = s * 18.5, 31, 13, 5.6
		nocollide(P(m, "BannerRod", C(bx, top + 0.3, 1.1) * CFrame.Angles(0, 0, 0), Vector3.new(bw + 1.4, 0.3, 0.3), GOLD, SM, CYL))
		for _, e in ipairs({ -1, 1 }) do nocollide(P(m, "RodEnd", C(bx + e * (bw / 2 + 0.75), top + 0.3, 1.1), Vector3.new(0.55, 0.55, 0.55), GOLD, SM, BALL)) end
		local cloth = nocollide(P(m, "Banner", facing(bx, top - bh / 2, 1.15, Vector3.new(0, 0, -1)), Vector3.new(bw, bh, 0.12), VELVET))
		for _, e in ipairs({ -1, 1 }) do nocollide(P(m, "BannerEdge", C(bx + e * (bw / 2 - 0.2), top - bh / 2, 1.06), Vector3.new(0.3, bh, 0.06), GOLD)) end
		nocollide(P(m, "BannerHem", C(bx, top - 0.35, 1.06), Vector3.new(bw, 0.3, 0.06), GOLD))
		for _, e in ipairs({ -1, 1 }) do -- swallowtail
			local w = Instance.new("WedgePart")
			w.Name, w.Anchored, w.Color, w.Material, w.CanCollide = "BannerTail", true, VELVET, SM, false
			w.Size = Vector3.new(0.12, 1.8, bw / 2)
			w.CFrame = O * C(bx + e * bw / 4, top - bh - 0.9, 1.15) * CFrame.Angles(0, math.rad(e * 90), 0) * CFrame.Angles(math.pi, 0, 0)
			w.Parent = m
		end
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0.6
		g.Parent = cloth
		for i, d in ipairs({ { 0.5, 0.3, 64, GOLD }, { 0.5, 0.3, 34, rgb(120, 235, 255) }, { 0.5, 0.56, 26, GOLD }, { 0.5, 0.72, 18, GOLD } }) do
			local gem = Instance.new("Frame")
			gem.AnchorPoint, gem.Position, gem.Size, gem.Rotation = Vector2.new(0.5, 0.5), UDim2.fromScale(d[1], d[2]), UDim2.fromOffset(d[3], d[3]), 45
			gem.BackgroundColor3, gem.BorderSizePixel, gem.ZIndex = d[4], 0, i
			gem.Parent = g
		end
	end
	-- warm sconces beside the door
	for _, s in ipairs({ -1, 1 }) do
		local x = s * 12.6
		nocollide(P(m, "SconcePlate", C(x, 9.6, 1.5), Vector3.new(0.9, 1.6, 0.15), BRASS))
		nocollide(P(m, "SconceArm", C(x, 9.6, 1.05), Vector3.new(0.2, 0.2, 0.8), BRASS))
		nocollide(P(m, "SconceCap", C(x, 10.75, 0.6), Vector3.new(0.9, 0.2, 0.9), BRASS))
		local glass = nocollide(P(m, "SconceGlass", C(x, 10.1, 0.6), Vector3.new(0.7, 1.0, 0.7), rgb(255, 196, 120), NEON))
		nocollide(P(m, "SconceCup", C(x, 9.5, 0.6), Vector3.new(0.9, 0.25, 0.9), BRASS))
		Kit.light(glass, rgb(255, 196, 130), 16, 1.1, false)
	end
	-- inside: a gold architrave around the door
	for _, s in ipairs({ -1, 1 }) do
		nocollide(P(m, "InnerFrame", C(s * (DOOR_W + 0.35), DOOR_H / 2, Z0 + 0.1), Vector3.new(0.7, DOOR_H, 0.2), GOLD))
	end
	nocollide(P(m, "InnerFrame", C(0, DOOR_H + 0.35, Z0 + 0.1), Vector3.new(DOOR_W * 2 + 1.4, 0.7, 0.2), GOLD))
	return m
end

---------------------------------------------------------------- exhibits
local function plaque(parent, name, x, y, z, dir, w, h, color, frame)
	if frame then
		local f = P(parent, name .. "Frame", facing(x, y, z, dir) * C(0, 0, 0.04), Vector3.new(w + 0.2, h + 0.2, 0.08), frame)
		nocollide(f)
	end
	local p = P(parent, name, facing(x, y, z, dir), Vector3.new(w, h, 0.1), color)
	nocollide(p)
	return p
end

local function slot(parent, cf, fitW, fitH)
	local s = invisible(P(parent, "Slot", cf, Vector3.new(0.2, 0.2, 0.2), WARM))
	s:SetAttribute("FitW", fitW)
	s:SetAttribute("FitH", fitH)
	return s
end

local function vitrine(parent, tier, x, z, dir)
	local m = Kit.model(parent, "Vitrine_" .. tier.Id)
	m:SetAttribute("Kind", "Tier")
	m:SetAttribute("Tier", tier.Id)
	P(m, "Foot", C(x, 0.2, z), Vector3.new(5, 0.4, 5), BLACK_MARBLE)
	P(m, "Plinth", C(x, 1.9, z), Vector3.new(4.6, 3, 4.6), WALNUT)
	nocollide(P(m, "PlinthGold", C(x, 3.36, z), Vector3.new(4.72, 0.14, 4.72), GOLD))
	local top = P(m, "PlinthTop", C(x, 3.55, z), Vector3.new(4.9, 0.3, 4.9), BLACK_MARBLE)
	top.Reflectance = 0.1
	local pad = nocollide(vcyl(m, "TierPad", x, 3.7, z, 0.08, 2.9, tier.Color, NEON))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = tier.Color, 6, 0.9, false
	glow.Parent = pad
	local glass = P(m, "Glass", C(x, 6.4, z), Vector3.new(4.4, 5.4, 4.4), GLASS_TINT, GLASS)
	glass.Transparency, glass.CastShadow = 0.9, false
	for _, cx in ipairs({ -2.2, 2.2 }) do
		for _, cz in ipairs({ -2.2, 2.2 }) do nocollide(P(m, "Post", C(x + cx, 6.4, z + cz), Vector3.new(0.2, 5.4, 0.2), GOLD)) end
	end
	local lid = P(m, "Lid", C(x, 9.35, z), Vector3.new(4.8, 0.5, 4.8), WALNUT)
	nocollide(P(m, "LidGold", C(x, 9.12, z), Vector3.new(4.86, 0.12, 4.86), GOLD))
	spot(lid, Enum.NormalId.Bottom, 70, 9, 4)
	slot(m, C(x, 3.78, z), 4.2, 4.8)
	-- label on the plinth face toward the room
	plaque(m, "Plaque", x + dir.X * 2.36, 2.05, z, dir, 3.6, 1.5, PLAQUE_BLACK, GOLD)
	return m
end

local function centerpiece(hall, parent)
	local m = Kit.model(parent, "Centerpiece")
	m:SetAttribute("Kind", "Center")
	local x, z = 0, CENTER_Z
	vcyl(m, "Step", x, 0, z, 0.6, 9.4, BLACK_MARBLE).Reflectance = 0.1
	nocollide(vcyl(m, "StepGold", x, 0.55, z, 0.14, 9.5, GOLD))
	vcyl(m, "Drum", x, 0.6, z, 3.3, 7, BLACK_MARBLE).Reflectance = 0.08
	nocollide(vcyl(m, "DrumGold", x, 3.4, z, 0.26, 7.14, GOLD))
	vcyl(m, "Top", x, 3.9, z, 0.5, 7.8, BLACK_MARBLE).Reflectance = 0.12
	local ring = nocollide(vcyl(m, "TierRing", x, 4.4, z, 0.08, 6.2, rgb(255, 255, 255), NEON))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = rgb(255, 255, 255), 10, 1, false
	glow.Parent = ring
	local glass = vcyl(m, "Glass", x, 4.4, z, 7.2, 6, GLASS_TINT, GLASS)
	glass.Transparency, glass.CastShadow = 0.9, false
	vcyl(m, "Cap", x, 11.6, z, 0.4, 6.5, GOLD)
	vcyl(m, "CapTop", x, 12, z, 0.5, 4.4, GOLD_DARK)
	P(m, "Finial", C(x, 12.95, z), Vector3.new(1, 1, 1), GOLD, SM, BALL)
	slot(m, C(x, 4.5, z), 5.7, 6.6)
	-- ceiling spotlight right above
	local can = P(m, "SpotCan", C(x, vaultY(0) - 0.9, z), Vector3.new(1.3, 1.2, 1.3), WALNUT_DARK)
	nocollide(can)
	nocollide(vcyl(m, "SpotRing", x, vaultY(0) - 1.6, z, 0.2, 1.5, GOLD))
	spot(can, Enum.NormalId.Bottom, 30, 32, 9, WARM, true)
	-- six gold stanchions with sagging velvet rope
	local posts = {}
	for k = 0, 5 do
		local a = math.rad(60 * k)
		local px, pz = x + math.cos(a) * 8.4, z + math.sin(a) * 8.4
		nocollide(vcyl(m, "StanchionBase", px, 0, pz, 0.2, 1.3, GOLD))
		vcyl(m, "Stanchion", px, 0.2, pz, 3, 0.32, GOLD)
		P(m, "StanchionTop", C(px, 3.35, pz), Vector3.new(0.6, 0.6, 0.6), GOLD, SM, BALL)
		posts[k + 1] = Vector3.new(px, 2.95, pz)
	end
	for k = 1, 6 do
		local a, b = posts[k], posts[k % 6 + 1]
		local segs = 6
		local prev = a
		for i = 1, segs do
			local t = i / segs
			local q = a:Lerp(b, t) - Vector3.new(0, 0.75 * math.sin(math.pi * t), 0)
			local len = (q - prev).Magnitude
			local cf = CFrame.lookAt((prev + q) / 2, q) * CFrame.Angles(0, math.rad(90), 0)
			nocollide(P(m, "Rope", cf, Vector3.new(len + 0.12, 0.3, 0.3), VELVET, SM, CYL))
			prev = q
		end
	end
	-- lectern label facing the door
	local lz = z - 10.4
	P(m, "LecternFoot", C(x, 0.15, lz), Vector3.new(1.6, 0.3, 1.2), BLACK_MARBLE)
	P(m, "LecternPost", C(x, 1.55, lz), Vector3.new(0.4, 2.6, 0.4), BRASS)
	local tilt = Vector3.new(0, 0.62, -0.78).Unit
	P(m, "LecternPlate", facing(x, 3.05, lz, tilt) * C(0, 0, 0.06), Vector3.new(3.4, 2.1, 0.12), BRASS)
	plaque(m, "Plaque", x, 3.05, lz, tilt, 3.1, 1.8, PLAQUE_BLACK, nil)
	return m
end

local function painting(parent, order, x, y, z, dir, w, h)
	local m = Kit.model(parent, "Painting_" .. order)
	m:SetAttribute("Order", order)
	local base = facing(x, y, z, dir)
	-- gold frame: four bars and a dark backing
	nocollide(P(m, "Backing", base * C(0, 0, 0.2), Vector3.new(w + 0.4, h + 0.4, 0.15), WALNUT_DARK))
	local fw = 0.55
	for _, b in ipairs({ { 0, h / 2 + fw / 2, w + fw * 2, fw }, { 0, -h / 2 - fw / 2, w + fw * 2, fw }, { -w / 2 - fw / 2, 0, fw, h }, { w / 2 + fw / 2, 0, fw, h } }) do
		nocollide(P(m, "Frame", base * C(b[1], b[2], 0), Vector3.new(b[3], b[4], 0.42), GOLD))
	end
	for _, b in ipairs({ { 0, h / 2 + 0.06, w, 0.12 }, { 0, -h / 2 - 0.06, w, 0.12 }, { -w / 2 - 0.06, 0, 0.12, h }, { w / 2 + 0.06, 0, 0.12, h } }) do
		nocollide(P(m, "FrameLip", base * C(b[1], b[2], -0.05), Vector3.new(b[3], b[4], 0.3), GOLD_DARK))
	end
	nocollide(P(m, "Canvas", base * C(0, 0, 0.08), Vector3.new(w, h, 0.05), rgb(40, 34, 30)))
	-- picture light: brass arm and hood above the frame, shining down onto the canvas
	local top = h / 2 + fw + 0.5
	nocollide(P(m, "LightArm", base * C(0, top, -0.45), Vector3.new(0.14, 0.14, 0.9), BRASS))
	local hood = nocollide(P(m, "LightHood", base * C(0, top, -0.95), Vector3.new(w * 0.55, 0.28, 0.34), BRASS))
	local holder = invisible(P(m, "LightHolder", C(0, 0, 0), Vector3.new(0.2, 0.2, 0.2), WARM))
	holder.CFrame = CFrame.new(hood.Position - Vector3.new(0, 0.2, 0)) -- axis-aligned: its Bottom face points down
	spot(holder, Enum.NormalId.Bottom, 80, h + 2, 2.3)
	-- brass label under the frame
	plaque(m, "Plaque", 0, 0, 0, dir, 2.6, 0.75, BRASS, nil).CFrame = O * base * C(0, -h / 2 - fw - 0.75, -0.06)
	return m
end

---------------------------------------------------------------- furnishings
local function bench(parent, x, z)
	local m = Kit.model(parent, "Bench")
	for _, lx in ipairs({ -0.9, 0.9 }) do
		for _, lz in ipairs({ -2.9, 2.9 }) do P(m, "Leg", C(x + lx, 0.55, z + lz), Vector3.new(0.35, 1.1, 0.35), WALNUT_DARK) end
	end
	P(m, "Frame", C(x, 1.3, z), Vector3.new(2.5, 0.4, 6.6), WALNUT)
	P(m, "Seat", C(x, 1.85, z), Vector3.new(2.3, 0.7, 6.4), LEATHER)
	for _, s in ipairs({ -1, 1 }) do nocollide(P(m, "Piping", C(x + s * 1.16, 1.55, z), Vector3.new(0.08, 0.1, 6.4), GOLD)) end
	for bz = -2.2, 2.2, 1.1 do nocollide(P(m, "Button", C(x, 2.22, z + bz), Vector3.new(0.2, 0.06, 0.2), GOLD_DARK)) end
	return m
end

local function drape(parent)
	local m = Kit.model(parent, "Drape")
	local zb = Z1 - 0.9
	for i = 0, 11 do
		local x = -6.6 + i * 1.2
		nocollide(vcyl(m, "Fold", x, 3.75, zb - (i % 2) * 0.25, 10.2, 1.3, i % 2 == 0 and VELVET or VELVET_DARK))
	end
	P(m, "Valance", C(0, 13.6, zb - 0.5), Vector3.new(15.6, 1.2, 0.6), VELVET_DARK)
	nocollide(P(m, "Fringe", C(0, 12.95, zb - 0.82), Vector3.new(15.6, 0.22, 0.1), GOLD))
	nocollide(P(m, "Rod", C(0, 14.35, zb - 0.6) * CFrame.Angles(0, 0, 0), Vector3.new(16.6, 0.25, 0.25), GOLD, SM, CYL))
	for _, s in ipairs({ -1, 1 }) do
		nocollide(P(m, "Tieback", C(s * 7.4, 7.5, zb - 0.55), Vector3.new(0.5, 0.5, 0.5), GOLD, SM, BALL))
	end
	return m
end

local function runner(parent)
	local m = Kit.model(parent, "Runner")
	local z0, z1 = 0.4, CENTER_Z - 11.6
	nocollide(P(m, "Carpet", C(0, 0.23, (z0 + z1) / 2), Vector3.new(7, 0.16, z1 - z0), VELVET)).CanCollide = true
	for _, s in ipairs({ -1, 1 }) do
		nocollide(P(m, "Border", C(s * 3.05, 0.32, (z0 + z1) / 2), Vector3.new(0.35, 0.04, z1 - z0), GOLD))
	end
	return m
end

local function feature(parent, tiers)
	local m = Kit.model(parent, "Feature")
	local y0, y1, hw = WH + 0.9, VTOP - 1.6, 9.8
	local panel = P(m, "RarityPanel", facing(0, (y0 + y1) / 2, Z1 - 0.15, Vector3.new(0, 0, -1)), Vector3.new(hw * 2, y1 - y0, 0.2), rgb(14, 16, 28))
	nocollide(panel)
	for _, b in ipairs({ { 0, y1 + 0.25, hw * 2 + 1, 0.5 }, { 0, y0 - 0.25, hw * 2 + 1, 0.5 }, { -hw - 0.25, (y0 + y1) / 2, 0.5, y1 - y0 }, { hw + 0.25, (y0 + y1) / 2, 0.5, y1 - y0 } }) do
		nocollide(P(m, "PanelFrame", C(b[1], b[2], Z1 - 0.25), Vector3.new(b[3], b[4], 0.4), GOLD))
	end
	-- two small uplights on the cornice wash the panel
	for _, s in ipairs({ -1, 1 }) do
		local u = invisible(P(m, "Uplight", C(s * 6, WH + 0.5, Z1 - 1.6), Vector3.new(0.2, 0.2, 0.2), WARM))
		spot(u, Enum.NormalId.Top, 70, 10, 1.6)
	end
	return m
end

---------------------------------------------------------------- build / restore
local function backupFolder()
	local f = ServerStorage:FindFirstChild("LobbyMuseumBackup")
	if not f then
		f = Instance.new("Folder")
		f.Name = "LobbyMuseumBackup"
		f.Parent = ServerStorage
	end
	return f
end

return function(opts)
	opts = opts or {}
	local museum = workspace.Lobby.Museum
	O = museum:GetAttribute("Origin")
	local caveGlow = workspace.Lobby:FindFirstChild("Caves") and workspace.Lobby.Caves:FindFirstChild("IndexCave")
	caveGlow = caveGlow and caveGlow:FindFirstChild("Glow")
	local old = museum:FindFirstChild("Hall")
	if old then old:Destroy() end
	if opts.Restore then
		local f = ServerStorage:FindFirstChild("LobbyMuseumBackup")
		if f then
			for _, c in ipairs(f:GetChildren()) do c.Parent = museum end
			f:Destroy()
		end
		if caveGlow then
			for _, l in ipairs(caveGlow:GetChildren()) do if l:IsA("Light") then l.Enabled = true end end
		end
		return "restored"
	end
	-- the old flat ceiling lamps light the new vault from above: park them
	for _, c in ipairs(museum:GetChildren()) do
		if c.Name == "CeilingLight" then c.Parent = backupFolder() end
	end
	-- the cave's mouth glow sits in the new front wall
	if caveGlow then
		for _, l in ipairs(caveGlow:GetChildren()) do if l:IsA("Light") then l.Enabled = false end end
	end

	local Rarities = require(ReplicatedStorage.Shared.Data.Rarities:Clone())
	local hall = Instance.new("Model")
	hall.Name = "Hall"
	buildShell(hall)
	buildFront(hall)
	local exhibits = Instance.new("Folder")
	exhibits.Name = "Exhibits"
	exhibits.Parent = hall
	centerpiece(hall, exhibits)
	-- vitrines: rarer the deeper you walk, alternating sides
	local show = {}
	for i = #Rarities.List - 5, #Rarities.List do table.insert(show, Rarities.List[i]) end
	local zs = { 11, 11, 24.5, 24.5, 38, 38 }
	for i, tier in ipairs(show) do
		local s = (i % 2 == 1) and -1 or 1
		vitrine(exhibits, tier, s * 24.6, zs[i], Vector3.new(-s, 0, 0))
	end
	local paintings = Instance.new("Folder")
	paintings.Name = "Paintings"
	paintings.Parent = hall
	local face = RX - 0.5 - 0.25
	-- canvases are 2:3 like the world doors' art; labels sit just above the gold rail, lights under the cornice
	painting(paintings, 1, -face, 8.9, 17.75, Vector3.new(1, 0, 0), 4.4, 6.6)
	painting(paintings, 2, face, 8.9, 17.75, Vector3.new(-1, 0, 0), 4.4, 6.6)
	painting(paintings, 3, -face, 8.9, 31.25, Vector3.new(1, 0, 0), 4.4, 6.6)
	painting(paintings, 4, face, 8.9, 31.25, Vector3.new(-1, 0, 0), 4.4, 6.6)
	painting(paintings, 5, -17, 9, Z1 - 0.25, Vector3.new(0, 0, -1), 4.8, 7.2)
	painting(paintings, 6, 17, 9, Z1 - 0.25, Vector3.new(0, 0, -1), 4.8, 7.2)
	painting(paintings, 7, 18.5, 8.9, Z0 + 0.25, Vector3.new(0, 0, 1), 4.4, 6.6)
	painting(paintings, 8, -18.5, 8.9, Z0 + 0.25, Vector3.new(0, 0, 1), 4.4, 6.6)
	local furn = Kit.model(hall, "Furnishings")
	bench(furn, -12.8, 17.75)
	bench(furn, 12.8, 17.75)
	drape(furn)
	runner(furn)
	feature(hall, show)
	-- two weak warm fills so the walls read without washing out the pools of light
	for _, z in ipairs({ 12, 38 }) do
		local f = invisible(P(hall, "Fill", C(0, 19, z), Vector3.new(0.2, 0.2, 0.2), WARM))
		Kit.light(f, WARM, 26, 0.3, false)
	end
	hall.Parent = museum
	return "built " .. #hall:GetDescendants() .. " instances"
end
