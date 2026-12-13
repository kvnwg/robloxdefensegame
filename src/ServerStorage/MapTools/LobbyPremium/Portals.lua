-- LobbyPremium.Portals: themed arch frames around each world portal. Keeps the parts LobbyPortals uses
-- (Screen with its art + Sparkles, Seal); replaces pillars/lintel with an arch of themed chunks, a glowing rim,
-- a themed base, a world sign, swirl particles and a light. Local space: -Z faces the plaza, opening x -10..10,
-- y -20.8..9.2 (the Screen), ground at y = -20.8.
local Kit = require(script.Parent.Kit)
local rgb, SM = Kit.rgb, Kit.SM
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Data.Worlds)

local GROUND = -20.8
local KEEP = { Screen = true, Seal = true }

local THEMES = {
	Grasslands = { Glow = rgb(130, 255, 150), Stone = rgb(120, 125, 140), Accent = rgb(70, 150, 90), Base = rgb(95, 100, 115) },
	Desert = { Glow = rgb(255, 205, 100), Stone = rgb(222, 180, 120), Accent = rgb(255, 210, 80), Base = rgb(200, 160, 105) },
	Snow = { Glow = rgb(130, 215, 255), Stone = rgb(175, 225, 255), Accent = rgb(245, 250, 255), Base = rgb(235, 242, 255) },
	Swamp = { Glow = rgb(160, 255, 100), Stone = rgb(90, 70, 60), Accent = rgb(80, 120, 60), Base = rgb(70, 80, 60) },
	Volcano = { Glow = rgb(255, 120, 40), Stone = rgb(48, 40, 46), Accent = rgb(255, 90, 30), Base = rgb(40, 34, 40) },
	OceanIslands = { Glow = rgb(70, 225, 255), Stone = rgb(240, 225, 190), Accent = rgb(255, 120, 140), Base = rgb(235, 215, 170) },
	HauntedForest = { Glow = rgb(190, 110, 255), Stone = rgb(70, 66, 88), Accent = rgb(150, 80, 255), Base = rgb(55, 52, 70) },
	SkyRealm = { Glow = rgb(255, 238, 160), Stone = rgb(245, 245, 255), Accent = rgb(255, 205, 80), Base = rgb(235, 235, 250) },
}

-- arch path around the opening: list of { pos (local), normal (outward), t (0..1 along) }
local function archPath(spacing, inset)
	local pts = {}
	local R = 11.6 + (inset or 0)
	local cy = 3.6
	local function add(p, n) table.insert(pts, { p, n }) end
	local y = GROUND
	while y < cy do add(Vector3.new(-R, y, 0), Vector3.new(-1, 0, 0)) y += spacing end
	local steps = math.floor(math.pi * R / spacing)
	for i = 0, steps do
		local a = math.pi - i / steps * math.pi
		local n = Vector3.new(math.cos(a), math.sin(a), 0)
		add(Vector3.new(0, cy, 0) + n * R, n)
	end
	y = cy - spacing
	while y > GROUND do add(Vector3.new(R, y, 0), Vector3.new(1, 0, 0)) y -= spacing end
	for i, p in ipairs(pts) do p[3] = (i - 1) / math.max(1, #pts - 1) end
	return pts
end

-- orientation whose -Z... we build "spikes" along +Y of the returned CFrame
local function along(pos, dir, roll)
	local up = dir.Unit
	local right = up:Cross(Vector3.new(0, 0, 1))
	if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local back = right:Cross(up)
	return CFrame.fromMatrix(pos, right, up, back) * CFrame.Angles(0, roll or 0, 0)
end

local function spike(parent, cf, w, len, color, mat, transp)
	-- prism body + pyramid tip, pointing along cf.UpVector
	local body = Kit.part(parent, "Crystal", cf * CFrame.new(0, len * 0.35, 0), Vector3.new(w, len * 0.7, w), color, mat)
	body.Transparency = transp or 0
	local tip = Kit.pyramid(parent, "Tip", cf * CFrame.new(0, len * 0.7, 0), w, len * 0.45, color, mat)
	for _, f in ipairs(tip:GetChildren()) do f.Transparency = transp or 0 end
	return body
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

local CHUNK = {}

CHUNK.Snow = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local big = 1 + 0.6 * math.sin(t * math.pi) -- bigger over the top
	-- thick ice slab of the shell
	local slab = Kit.part(f, "IceSlab", along(p, n, rng:NextNumber(-0.4, 0.4)) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.3, 0.3)),
		Vector3.new(rng:NextNumber(4, 6), rng:NextNumber(4, 6.5), rng:NextNumber(5, 7.5)), T.Stone:Lerp(rgb(255, 255, 255), rng:NextNumber(0, 0.35)), Enum.Material.Glass)
	slab.Transparency = 0.12
	-- 1-2 crystal spikes pointing outward
	for i = 1, rng:NextInteger(1, 2) do
		local dir = (n + Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.3, 0.6), rng:NextNumber(-0.4, 0.4))).Unit
		local len = rng:NextNumber(4, 8) * big
		spike(f, along(p + n * 1.5, dir, rng:NextNumber(0, 6.28)), rng:NextNumber(1.4, 2.4), len,
			rgb(120, 200, 255):Lerp(rgb(220, 245, 255), rng:NextNumber()), Enum.Material.Glass, 0.18)
	end
	-- glowing inner shard now and then
	if rng:NextNumber() < 0.35 then
		local core = Kit.part(f, "IceCore", along(p + n * 0.5, n, 0), Vector3.new(0.6, 3, 0.6), T.Glow, Enum.Material.Neon)
		core.Transparency = 0.2
		core.CastShadow = false
	end
	-- snow cap on upward-facing chunks, icicles under the inside of the top
	if n.Y > 0.25 then
		Kit.blob(f, "SnowCap", CFrame.new(p + n * 2.6 + Vector3.new(0, 1.2, 0)), Vector3.new(rng:NextNumber(4, 6), 1.6, rng:NextNumber(5, 7)), T.Accent, Enum.Material.Snow)
		local inner = Vector3.new(0, 3.6, 0) + (p - Vector3.new(0, 3.6, 0)).Unit * 9.6
		for k = 1, rng:NextInteger(1, 2) do
			local len = rng:NextNumber(1.5, 3.5)
			local cf = CFrame.new(inner + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-2, 2))) * CFrame.Angles(math.pi, 0, 0)
			spike(f, cf, 0.6, len, rgb(200, 235, 255), Enum.Material.Glass, 0.15)
		end
	end
end

CHUNK.Volcano = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local big = 1 + 0.5 * math.sin(t * math.pi)
	local cf = along(p, n, rng:NextNumber(0, 6.28)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))
	local s = Vector3.new(rng:NextNumber(4, 6), rng:NextNumber(4, 6.5), rng:NextNumber(5, 7)) * big
	Kit.part(f, "Basalt", cf, s, T.Stone:Lerp(rgb(70, 55, 60), rng:NextNumber()), Enum.Material.Basalt)
	local crack = Kit.part(f, "LavaCrack", cf * CFrame.new(0, 0, -s.Z / 2 - 0.02), Vector3.new(s.X * 0.15, s.Y * 0.9, 0.1), T.Accent, Enum.Material.Neon)
	crack.CastShadow = false
	if rng:NextNumber() < 0.5 then
		spike(f, along(p + n * 2, (n + Vector3.new(rng:NextNumber(-0.4, 0.4), 0.3, 0)).Unit, 0), rng:NextNumber(1.6, 2.6), rng:NextNumber(3, 6) * big, rgb(30, 24, 30), Enum.Material.Basalt, 0)
	end
end

CHUNK.Grasslands = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, n, rng:NextNumber(-0.2, 0.2)) * CFrame.Angles(rng:NextNumber(-0.12, 0.12), 0, rng:NextNumber(-0.12, 0.12))
	Kit.part(f, "Stone", cf, Vector3.new(4.8, rng:NextNumber(3.6, 4.4), 6), T.Stone:Lerp(rgb(150, 155, 170), rng:NextNumber()), Enum.Material.Slate)
	if rng:NextNumber() < 0.7 then
		Kit.blob(f, "Moss", cf * CFrame.new(rng:NextNumber(-1, 1), 0, -2.6), Vector3.new(rng:NextNumber(2.5, 4.5), rng:NextNumber(2, 3.5), 2), T.Accent:Lerp(rgb(100, 180, 110), rng:NextNumber()), SM)
	end
	if n.Y > 0.3 or rng:NextNumber() < 0.25 then
		Kit.blob(f, "Leaves", CFrame.new(p + n * 3), Vector3.new(5, 3.5, 6), rgb(60, 140, 95):Lerp(rgb(95, 175, 110), rng:NextNumber()), SM)
		local fl = Kit.ball(f, "Flower", p + n * 4.5 + Vector3.new(rng:NextNumber(-2, 2), 0, -2), 0.9, ({ rgb(255, 160, 210), rgb(255, 235, 120), rgb(255, 255, 255) })[rng:NextInteger(1, 3)], Enum.Material.Neon)
		fl.CastShadow = false
	end
end

CHUNK.Desert = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, n, 0)
	Kit.part(f, "Sandstone", cf, Vector3.new(4.9, 4.2, 6.4), T.Stone:Lerp(rgb(240, 200, 140), rng:NextNumber()), Enum.Material.Sandstone)
	local band = Kit.part(f, "GoldBand", cf * CFrame.new(0, -0.2, -3.25), Vector3.new(4.9, 0.6, 0.15), T.Accent, Enum.Material.Neon)
	band.CastShadow = false
	if n.Y > 0.6 and rng:NextNumber() < 0.6 then
		Kit.pyramid(f, "Cap", CFrame.new(p + n * 2.1), 3, 2.4, T.Accent, Enum.Material.Metal)
	end
end

CHUNK.Swamp = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, (n + Vector3.new(rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.3, 0.3), 0)).Unit, rng:NextNumber(0, 6.28))
	local root = Kit.part(f, "Root", cf * CFrame.Angles(0, 0, math.rad(90)) , Vector3.new(rng:NextNumber(5, 7), rng:NextNumber(2.4, 3.4), rng:NextNumber(2.4, 3.4)), T.Stone:Lerp(rgb(70, 55, 45), rng:NextNumber()), Enum.Material.Wood, Enum.PartType.Cylinder)
	Kit.blob(f, "Moss", CFrame.new(p + n * 1.2), Vector3.new(3.5, 2.2, 4.5), T.Accent:Lerp(rgb(60, 100, 50), rng:NextNumber()), SM)
	if n.Y > 0.2 and rng:NextNumber() < 0.7 then -- hanging moss strand
		local len = rng:NextNumber(3, 7)
		local inner = Vector3.new(0, 3.6, 0) + (p - Vector3.new(0, 3.6, 0)).Unit * 10
		local strand = Kit.part(f, "HangingMoss", CFrame.new(inner - Vector3.new(0, len / 2, rng:NextNumber(-1.5, 1.5))), Vector3.new(0.5, len, 0.5), rgb(90, 130, 70), SM)
		strand.CanCollide = false
	end
	if rng:NextNumber() < 0.3 then
		local cap = Kit.blob(f, "GlowCap", CFrame.new(p + n * 3), Vector3.new(2.2, 1, 2.2), T.Glow, Enum.Material.Neon)
		cap.CastShadow = false
	end
end

CHUNK.OceanIslands = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, n, rng:NextNumber(0, 6.28))
	Kit.blob(f, "Rock", cf, Vector3.new(5.5, 5, 6.5), T.Stone:Lerp(rgb(200, 190, 170), rng:NextNumber()), Enum.Material.Sand)
	if rng:NextNumber() < 0.7 then -- coral branches
		local col = ({ rgb(255, 120, 150), rgb(255, 170, 90), rgb(190, 120, 255), rgb(90, 220, 220) })[rng:NextInteger(1, 4)]
		for k = 1, 3 do
			local dir = (n + Vector3.new(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.2, 0.7), rng:NextNumber(-0.5, 0.5))).Unit
			local len = rng:NextNumber(2.5, 5)
			Kit.part(f, "Coral", along(p + n * 2 + dir * len / 2, dir, 0), Vector3.new(0.8, len, 0.8), col, SM)
			Kit.ball(f, "CoralTip", p + n * 2 + dir * len, 1.2, col, SM)
		end
	end
	if rng:NextNumber() < 0.25 then
		Kit.blob(f, "Shell", CFrame.new(p + n * 3 + Vector3.new(0, 0, -2)) * CFrame.Angles(0.4, 0, 0), Vector3.new(2, 0.8, 2), rgb(255, 230, 240), Enum.Material.Marble)
	end
end

CHUNK.HauntedForest = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, n, 0) * CFrame.Angles(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))
	Kit.part(f, "Crypt", cf, Vector3.new(4.9, rng:NextNumber(3.8, 4.6), 6.2), T.Stone:Lerp(rgb(95, 90, 115), rng:NextNumber()), Enum.Material.Cobblestone)
	if n.Y > 0.7 then
		spike(f, along(p + n * 2, Vector3.new(0, 1, 0), 0.78), 1.6, rng:NextNumber(3, 5), T.Stone, Enum.Material.Slate, 0)
	elseif rng:NextNumber() < 0.3 then
		local flame = Kit.part(f, "SpiritFlame", CFrame.new(p + n * 3), Vector3.new(0.8, 0.8, 0.8), T.Glow, Enum.Material.Neon)
		flame.Shape = Enum.PartType.Ball
		flame.CastShadow = false
		emitter(flame, { Texture = "rbxasset://textures/particles/fire_main.dds", Rate = 14, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 3),
			LightEmission = 1, Size = NumberSequence.new(1.4, 0), Color = ColorSequence.new(T.Glow), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10) })
	end
end

CHUNK.SkyRealm = function(f, pt, rng, T)
	local p, n, t = pt[1], pt[2], pt[3]
	local cf = along(p, n, 0)
	Kit.part(f, "Marble", cf, Vector3.new(4.9, 4.2, 5.6), T.Stone, Enum.Material.Marble)
	local trim = Kit.part(f, "GoldTrim", cf * CFrame.new(0, 2.15, 0), Vector3.new(4.9, 0.3, 5.8), T.Accent, Enum.Material.Metal)
	if rng:NextNumber() < 0.45 then
		Kit.blob(f, "Cloud", CFrame.new(p + n * 3.5 + Vector3.new(0, 0, rng:NextNumber(-2, 2))), Vector3.new(rng:NextNumber(5, 8), rng:NextNumber(3, 4.5), rng:NextNumber(4, 6)), rgb(255, 255, 255), SM)
	end
end

local function buildBase(f, theme, T, rng)
	local function disc(y, d, col, mat)
		return Kit.part(f, "Dais", CFrame.new(0, y, -2) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.2, d, d), col, mat, Enum.PartType.Cylinder)
	end
	local mat = ({ Snow = Enum.Material.Glacier, Desert = Enum.Material.Sandstone, Volcano = Enum.Material.Basalt, OceanIslands = Enum.Material.Sand,
		SkyRealm = Enum.Material.Marble, HauntedForest = Enum.Material.Cobblestone, Swamp = Enum.Material.Mud })[theme] or Enum.Material.Slate
	disc(GROUND - 0.6, 34, T.Base, mat)
	disc(GROUND - 0.1, 28, T.Base:Lerp(rgb(255, 255, 255), 0.12), mat)
	local glowRing = Kit.part(f, "DaisGlow", CFrame.new(0, GROUND + 0.42, -2) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.1, 29, 29), T.Glow, Enum.Material.Neon, Enum.PartType.Cylinder)
	glowRing.Transparency = 0.5
	glowRing.CastShadow = false
	if theme == "Snow" then
		for i = 1, 9 do
			local a = rng:NextNumber(0, math.pi * 2)
			Kit.blob(f, "Drift", CFrame.new(math.cos(a) * rng:NextNumber(12, 17), GROUND + 0.6, -2 + math.sin(a) * rng:NextNumber(8, 15)),
				Vector3.new(rng:NextNumber(5, 9), rng:NextNumber(2, 3.4), rng:NextNumber(4, 7)), rgb(240, 246, 255), Enum.Material.Snow)
		end
	elseif theme == "Volcano" then
		local pool = Kit.part(f, "LavaPool", CFrame.new(0, GROUND + 0.45, -2) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.1, 31, 31), rgb(255, 90, 20), Enum.Material.Neon, Enum.PartType.Cylinder)
		pool.Transparency = 0.2
	elseif theme == "OceanIslands" then
		for i = 1, 6 do
			local a = rng:NextNumber(0, math.pi * 2)
			local star = Kit.blob(f, "Starfish", CFrame.new(math.cos(a) * 13, GROUND + 0.55, -2 + math.sin(a) * 11), Vector3.new(1.8, 0.4, 1.8), rgb(255, 140, 90), SM)
		end
	end
end

local function buildSign(f, w, T)
	local plaque = Kit.part(f, "SignPlaque", CFrame.new(0, 20.6, -1.2), Vector3.new(22, 5.2, 1), T.Stone:Lerp(rgb(30, 28, 45), 0.55), Enum.Material.SmoothPlastic)
	local edge = Kit.part(f, "SignEdge", CFrame.new(0, 20.6, -1.0), Vector3.new(23, 6, 0.8), T.Glow, Enum.Material.Neon)
	edge.CastShadow = false
	local g = Instance.new("SurfaceGui")
	g.Name = "SignGui"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(880, 208)
	g.LightInfluence = 0
	g.Brightness = 1.6
	g.MaxDistance = 300
	local function label(text, y, h, size, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, h)
		l.Position = UDim2.fromOffset(0, y)
		l.Text = text
		l.TextColor3 = color
		l.TextSize = size
		l.Font = font
		local s = Instance.new("UIStroke")
		s.Thickness = 5
		s.Color = rgb(15, 12, 30)
		s.Parent = l
		l.Parent = g
	end
	label("WORLD " .. w.Order, 6, 54, 46, T.Glow, Enum.Font.FredokaOne)
	label(string.upper(w.Name), 58, 140, 108, rgb(255, 255, 255), Enum.Font.LuckiestGuy)
	g.Parent = plaque
end

return function()
	local folder = workspace.Lobby.Portals
	local count = 0
	for _, w in ipairs(Worlds.List) do
		local pm = folder:FindFirstChild("Portal_" .. w.Id)
		if pm then
			local T = THEMES[w.Id] or THEMES.Grasslands
			local rng = Random.new(w.Order * 97)
			local pivot = pm:GetPivot()
			for _, c in ipairs(pm:GetChildren()) do
				if not KEEP[c.Name] then c:Destroy() end
			end
			local f = Instance.new("Model")
			f.Name = "Frame"
			for _, pt in ipairs(archPath(w.Id == "Snow" and 3.2 or 4.1, 0)) do
				(CHUNK[w.Id] or CHUNK.Grasslands)(f, pt, rng, T)
			end
			-- glowing inner rim
			local rimPts = archPath(1.6, -1.4)
			for i = 1, #rimPts - 1 do
				local a, b = rimPts[i][1], rimPts[i + 1][1]
				local seg = Kit.part(f, "Rim", CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0, -0.4), (b + Vector3.new(0, 0, -0.4))), Vector3.new(0.7, 0.7, (b - a).Magnitude + 0.15), T.Glow, Enum.Material.Neon)
				seg.CastShadow = false
			end
			buildBase(f, w.Id, T, rng)
			buildSign(f, w, T)
			-- frame parts live in local space: move them into the portal's frame
			for _, d in ipairs(f:GetDescendants()) do
				if d:IsA("BasePart") then d.CFrame = pivot * d.CFrame end
			end
			f.Parent = pm
			-- swirl + light on the screen
			local screen = pm.Screen
			for _, c in ipairs(screen:GetChildren()) do if c.Name == "Swirl" or c:IsA("PointLight") then c:Destroy() end end
			local swirl = Instance.new("ParticleEmitter")
			swirl.Name = "Swirl"
			swirl.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			swirl.Rate = 14
			swirl.Lifetime = NumberRange.new(1.5, 2.5)
			swirl.Speed = NumberRange.new(0.5, 1.5)
			swirl.RotSpeed = NumberRange.new(-90, 90)
			swirl.LightEmission = 1
			swirl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 0) })
			swirl.Color = ColorSequence.new(T.Glow, rgb(255, 255, 255))
			swirl.EmissionDirection = Enum.NormalId.Front
			swirl.Parent = screen
			Kit.light(screen, T.Glow, 30, 2, false)
			if w.Id == "Snow" then
				local snow = Kit.part(pm, "Snowfall", pivot * CFrame.new(0, 24, -6), Vector3.new(34, 1, 18), rgb(255, 255, 255))
				snow.Transparency = 1
				snow.CanCollide = false
				snow.CanQuery = false
				emitter(snow, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 18, Lifetime = NumberRange.new(5, 7),
					Speed = NumberRange.new(2, 3), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(20, 20), LightEmission = 0.6,
					Size = NumberSequence.new(0.35), Color = ColorSequence.new(rgb(235, 245, 255)), Shape = Enum.ParticleEmitterShape.Box })
			elseif w.Id == "Volcano" then
				emitter(screen, { Name = "Embers", Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(2, 3),
					Speed = NumberRange.new(3, 6), Acceleration = Vector3.new(0, 4, 0), SpreadAngle = Vector2.new(40, 40), LightEmission = 1,
					Size = NumberSequence.new(0.4, 0), Color = ColorSequence.new(rgb(255, 160, 60), rgb(255, 60, 20)) })
			end
			count += #f:GetDescendants()
		end
		task.wait()
	end
	return count
end
