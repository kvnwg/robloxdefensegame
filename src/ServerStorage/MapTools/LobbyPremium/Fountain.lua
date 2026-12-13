-- LobbyPremium.Fountain: three-tier stone fountain with glowing water, spray jets, falling curtains and mist,
-- a floating crystal die on top. Replaces workspace.Lobby.Fountain.
local Kit = require(script.Parent.Kit)
local rgb, part, cyl, ball = Kit.rgb, Kit.part, Kit.cyl, Kit.ball
local STONE = rgb(150, 146, 178)
local STONE_D = rgb(104, 100, 136)
local TRIM = rgb(196, 190, 226)
local WATER = rgb(70, 170, 255)

local function water(parent, name, pos, d, h)
	local w = cyl(parent, name, pos, h or 0.4, d, WATER, Enum.Material.Glass)
	w.Transparency = 0.35
	w.CastShadow = false
	local glow = cyl(parent, name .. "Glow", pos - Vector3.new(0, 0.25, 0), 0.1, d * 0.96, rgb(40, 140, 255), Enum.Material.Neon)
	glow.Transparency = 0.45
	glow.CastShadow = false
	return w
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

local function ringOfBlocks(parent, name, centre, radius, n, size, color, y)
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local pos = centre + Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius)
		local cf = CFrame.lookAt(pos, Vector3.new(centre.X, pos.Y, centre.Z))
		part(parent, name, cf, Vector3.new(2 * radius * math.sin(math.pi / n) + 0.05, size.Y, size.Z), color, Enum.Material.Slate)
	end
end

return function()
	local lobby = workspace.Lobby
	local oldDie
	local old = lobby:FindFirstChild("Fountain")
	if old then
		oldDie = old:FindFirstChild("FountainDie")
		if oldDie then oldDie.Parent = nil end
		old:Destroy()
	end
	local m = Kit.model(lobby, "Fountain")
	local c = Vector3.new(Kit.CENTER.X, Kit.TOP, Kit.CENTER.Z)

	-- step ring + basin (octagonal walls) + rim caps
	cyl(m, "Step", c + Vector3.new(0, 0.3, 0), 0.6, 33, STONE_D, Enum.Material.Slate)
	ringOfBlocks(m, "BasinWall", c, 14, 16, Vector3.new(0, 2.6, 2), STONE, 1.9)
	ringOfBlocks(m, "BasinRim", c, 14.2, 16, Vector3.new(0, 0.6, 2.8), TRIM, 3.4)
	cyl(m, "BasinFloor", c + Vector3.new(0, 0.8, 0), 1, 27, STONE_D, Enum.Material.Slate)
	local pool = water(m, "Pool", c + Vector3.new(0, 2.7, 0), 26)
	-- lower pedestal + bowl
	cyl(m, "Ped1", c + Vector3.new(0, 4.5, 0), 4, 5, STONE, Enum.Material.Slate)
	for i = 1, 8 do -- fluted ribs
		local a = i / 8 * math.pi * 2
		part(m, "Rib", CFrame.new(c + Vector3.new(math.cos(a) * 2.5, 4.5, math.sin(a) * 2.5)), Vector3.new(0.6, 4, 0.6), TRIM, Enum.Material.Slate)
	end
	cyl(m, "Bowl1", c + Vector3.new(0, 7, 0), 1.2, 15, STONE, Enum.Material.Slate)
	cyl(m, "Bowl1Under", c + Vector3.new(0, 6.3, 0), 0.6, 11, STONE_D, Enum.Material.Slate)
	ringOfBlocks(m, "Bowl1Rim", c, 7.3, 12, Vector3.new(0, 0.5, 1), TRIM, 7.75)
	local w1 = water(m, "Bowl1Water", c + Vector3.new(0, 7.65, 0), 13.6, 0.3)
	-- upper pedestal + bowl
	cyl(m, "Ped2", c + Vector3.new(0, 9.6, 0), 3.6, 3, STONE, Enum.Material.Slate)
	cyl(m, "Bowl2", c + Vector3.new(0, 11.7, 0), 0.9, 8, STONE, Enum.Material.Slate)
	ringOfBlocks(m, "Bowl2Rim", c, 3.9, 10, Vector3.new(0, 0.4, 0.7), TRIM, 12.3)
	local w2 = water(m, "Bowl2Water", c + Vector3.new(0, 12.2, 0), 7, 0.25)
	cyl(m, "Ped3", c + Vector3.new(0, 13.2, 0), 2, 1.6, TRIM, Enum.Material.Slate)
	ball(m, "Orb", c + Vector3.new(0, 14.4, 0), 1.8, TRIM, Enum.Material.Slate)

	-- floating crystal die
	local die = part(m, "CrystalDie", CFrame.new(c + Vector3.new(0, 18, 0)) * CFrame.Angles(math.rad(35), math.rad(45), math.rad(35)),
		Vector3.new(3, 3, 3), rgb(140, 200, 255), Enum.Material.Glass)
	die.Transparency = 0.25
	die.CastShadow = false
	local core = part(m, "DieCore", die.CFrame, Vector3.new(1.8, 1.8, 1.8), rgb(120, 220, 255), Enum.Material.Neon)
	core.CastShadow = false
	Kit.light(core, rgb(120, 200, 255), 26, 1.6, false)
	die:SetAttribute("Spin", true)
	core:SetAttribute("Spin", true)
	emitter(core, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 6, Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(rgb(160, 220, 255)),
	})

	-- water: jet from the top orb, curtains falling off each bowl, mist on the pool
	local jet = Instance.new("Attachment") jet.Parent = ball(m, "JetSrc", c + Vector3.new(0, 15.2, 0), 0.2, TRIM)
	jet.Parent.Transparency = 1
	emitter(jet, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 40, Lifetime = NumberRange.new(0.9, 1.1),
		Speed = NumberRange.new(7, 9), SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, -18, 0),
		EmissionDirection = Enum.NormalId.Top, LightEmission = 0.6, Transparency = NumberSequence.new(0.35, 1),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.1) }),
		Color = ColorSequence.new(rgb(170, 225, 255)),
	})
	for _, spec in ipairs({ { 7.3, 7.7, 26, 7 }, { 3.9, 12.2, 14, 4 } }) do
		local r, y, n, fall = spec[1], spec[2], spec[3], spec[4]
		for i = 1, n do
			local a = (i - 0.5) / n * math.pi * 2
			local src = part(m, "Drip", CFrame.new(c + Vector3.new(math.cos(a) * (r + 0.4), y, math.sin(a) * (r + 0.4))), Vector3.new(0.2, 0.2, 0.2), WATER)
			src.Transparency = 1
			src.CanCollide = false
			emitter(src, {
				Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 10, Lifetime = NumberRange.new(fall / 10, fall / 9),
				Speed = NumberRange.new(1, 1.5), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -16, 0),
				SpreadAngle = Vector2.new(4, 4), LightEmission = 0.5, Transparency = NumberSequence.new(0.45, 0.9),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.9) }),
				Color = ColorSequence.new(rgb(150, 215, 255)),
			})
		end
	end
	emitter(pool, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 8, Lifetime = NumberRange.new(2, 3),
		Speed = NumberRange.new(0.3, 0.8), EmissionDirection = Enum.NormalId.Top, LightEmission = 0.3,
		Transparency = NumberSequence.new(0.75, 1), Size = NumberSequence.new(3, 6), Color = ColorSequence.new(rgb(170, 210, 255)),
	})
	Kit.light(pool, rgb(70, 160, 255), 22, 1.2, false)
	-- lily pads + lit coins in the pool
	local rng = Random.new(5)
	for i = 1, 10 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(9, 12)
		local coin = cyl(m, "Coin", c + Vector3.new(math.cos(a) * r, 2.0, math.sin(a) * r), 0.12, 1.1, rgb(255, 205, 70), Enum.Material.Neon)
		coin.CanCollide = false
	end
	for i = 1, 6 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(9.5, 12)
		local pad = cyl(m, "LilyPad", c + Vector3.new(math.cos(a) * r, 2.95, math.sin(a) * r), 0.12, rng:NextNumber(1.6, 2.4), rgb(70, 150, 100))
		pad.CanCollide = false
		if i % 2 == 0 then ball(m, "Lily", pad.Position + Vector3.new(0, 0.3, 0), 0.6, rgb(255, 170, 220), Enum.Material.Neon).CanCollide = false end
	end
	return #m:GetDescendants()
end
