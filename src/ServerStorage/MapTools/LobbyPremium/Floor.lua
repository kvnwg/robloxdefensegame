-- LobbyPremium.Floor: flagstone plaza (concentric ring stones with lighter bevel caps over dark grout) and
-- flagstone paths replacing the old flat Path parts. Edit-time builder: require(clone)().
local CENTER = Vector3.new(0, 0, 1700)
local TOP = 60.45

local function part(parent, name, cf, size, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

return function()
	local lobby = workspace.Lobby
	local rng = Random.new(1337)
	local old = lobby:FindFirstChild("Floor")
	if old then old:Destroy() end
	local floor = Instance.new("Model")
	floor.Name = "Floor"

	local function stoneColor(dark)
		local v = rng:NextNumber(0.44, 0.54) - (dark or 0)
		return Color3.fromHSV(rng:NextNumber(0.68, 0.73), rng:NextNumber(0.07, 0.14), v)
	end
	-- one flagstone: body + lighter inset cap (reads as a soft bevel)
	local function stone(parent, cf, w, d, colorShift)
		local h = rng:NextNumber(0.9, 1.1)
		local lift = rng:NextNumber(-0.06, 0.1)
		local tilt = CFrame.Angles(math.rad(rng:NextNumber(-1.2, 1.2)), math.rad(rng:NextNumber(-2.5, 2.5)), math.rad(rng:NextNumber(-1.2, 1.2)))
		local base = cf * CFrame.new(0, lift, 0) * tilt
		local col = stoneColor(colorShift)
		part(parent, "Stone", base * CFrame.new(0, -h / 2, 0), Vector3.new(w, h, d), col)
		local inset = math.min(0.45, math.min(w, d) * 0.12)
		local cap = col:Lerp(Color3.fromRGB(200, 205, 255), 0.12)
		part(parent, "Cap", base * CFrame.new(0, 0.06, 0), Vector3.new(w - inset * 2, 0.14, d - inset * 2), cap)
	end

	-- grout disc under the plaza
	local grout = part(floor, "Grout", CFrame.new(CENTER.X, TOP - 0.55, CENTER.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(0.6, 162, 162), Color3.fromRGB(36, 38, 66), Enum.Material.Slate)
	grout.Shape = Enum.PartType.Cylinder

	-- plaza rings
	local plaza = Instance.new("Model")
	plaza.Name = "PlazaStones"
	plaza.Parent = floor
	local r = 15.2
	while r < 76 do
		local w = math.min(rng:NextNumber(4.4, 6.2), 77 - r)
		local rm = r + w / 2
		local n = math.max(8, math.floor(2 * math.pi * rm / (w * rng:NextNumber(1.1, 1.5))))
		local weights, total = {}, 0
		for i = 1, n do weights[i] = rng:NextNumber(0.7, 1.3) total += weights[i] end
		local a = rng:NextNumber(0, math.pi * 2)
		for i = 1, n do
			local da = weights[i] / total * math.pi * 2
			local mid = a + da / 2
			local chord = 2 * rm * math.sin(da / 2) - 0.55
			local pos = CENTER + Vector3.new(math.cos(mid) * rm, TOP, math.sin(mid) * rm)
			local cf = CFrame.lookAt(pos, Vector3.new(CENTER.X, TOP, CENTER.Z))
			stone(plaza, cf, chord, w - 0.55)
			a += da
		end
		r += w
		if (#plaza:GetChildren()) % 200 == 0 then task.wait() end
	end
	-- curb ring
	local curb = Instance.new("Model")
	curb.Name = "Curb"
	curb.Parent = floor
	local n = 64
	for i = 1, n do
		local mid = (i - 0.5) / n * math.pi * 2
		local rm = 78.6
		local pos = CENTER + Vector3.new(math.cos(mid) * rm, TOP + 0.25, math.sin(mid) * rm)
		local cf = CFrame.lookAt(pos, Vector3.new(CENTER.X, TOP + 0.25, CENTER.Z))
		local col = stoneColor(0.12)
		part(curb, "Curb", cf * CFrame.new(0, -0.6, 0), Vector3.new(2 * rm * math.sin(math.pi / n) - 0.35, 1.2, 3.2), col)
		part(curb, "CurbCap", cf * CFrame.new(0, 0.02, 0), Vector3.new(2 * rm * math.sin(math.pi / n) - 0.9, 0.1, 2.6), col:Lerp(Color3.fromRGB(200, 205, 255), 0.1))
	end

	-- paths: replace each old flat Path with running-bond flagstones + edge curbs
	local paths = Instance.new("Model")
	paths.Name = "PathStones"
	paths.Parent = floor
	-- { x, z, width, length, yaw } (was the Phase-8 Path parts)
	local PATHS = {
		{ 0, 1788.5, 14, 23, 0 }, { -88, 1700, 16, 22, -90 }, { 88, 1700, 16, 22, 90 }, { 0, 1604.5, 14, 37, 180 },
		{ 54.5, 1794.4, 10, 64, 30 }, { 94.4, 1754.5, 10, 64, 60 }, { 94.4, 1645.5, 10, 64, 120 }, { 54.5, 1605.6, 10, 64, 150 },
		{ -54.5, 1605.6, 10, 64, -150 }, { -94.4, 1645.5, 10, 64, -120 }, { -94.4, 1754.5, 10, 64, -60 }, { -54.5, 1794.4, 10, 64, -30 },
	}
	for _, pd in ipairs(PATHS) do
		do
			local W, Lh = pd[3], pd[4]
			local cf0 = CFrame.new(pd[1], TOP, pd[2]) * CFrame.Angles(0, math.rad(pd[5]), 0)
			part(paths, "PathGrout", cf0 * CFrame.new(0, -0.55, 0), Vector3.new(W + 3, 0.6, Lh + 2), Color3.fromRGB(36, 38, 66))
			local z = -Lh / 2
			while z < Lh / 2 - 0.5 do
				local d = math.min(rng:NextNumber(3.2, 4.6), Lh / 2 - z)
				local x = -W / 2
				local pieces = rng:NextInteger(2, 3)
				for k = 1, pieces do
					local w = (k == pieces) and (W / 2 - x) or W / pieces * rng:NextNumber(0.75, 1.25)
					stone(paths, cf0 * CFrame.new(x + w / 2, 0, z + d / 2), w - 0.5, d - 0.5)
					x += w
				end
				z += d
			end
			for _, side in ipairs({ -1, 1 }) do
				local col = stoneColor(0.14)
				part(paths, "PathCurb", cf0 * CFrame.new(side * (W / 2 + 0.9), TOP - TOP + 0.05 - 0.4, 0), Vector3.new(1.5, 0.9, Lh), col)
			end
			task.wait()
		end
	end

	-- remove the old flat plaza surfaces
	for _, c in ipairs(lobby.Plaza:GetChildren()) do
		if c.Name == "PlazaBorder" or c.Name == "PlazaMain" or c.Name == "PlazaRing" or c.Name == "PlazaInner"
			or c.Name == "TileLine" or c.Name == "Path" or c.Name == "PathEdge" then
			c:Destroy()
		elseif c.Name == "PadPlinth" then
			c.Position = Vector3.new(c.Position.X, TOP + 0.35 - c.Size.Y / 2 + 0.05, c.Position.Z)
		elseif c.Name == "SpawnRing" then
			c.Position = Vector3.new(c.Position.X, TOP + 0.2, c.Position.Z)
		elseif c.Name == "SpawnGlow" then
			c.Position = Vector3.new(c.Position.X, TOP + 0.25, c.Position.Z)
		end
	end
	floor.Parent = lobby
	return #floor:GetDescendants()
end
