-- LobbyPremium.Lamps: ornate iron lantern posts with warm light, and string lights between the plaza ring lamps.
local Kit = require(script.Parent.Kit)
local rgb, part, cyl, ball = Kit.rgb, Kit.part, Kit.cyl, Kit.ball
local IRON = rgb(38, 36, 52)
local IRON2 = rgb(62, 58, 82)
local GLOW = rgb(255, 176, 92)
local BULBS = { rgb(255, 90, 90), rgb(255, 210, 80), rgb(110, 255, 140), rgb(90, 170, 255), rgb(255, 120, 230) }

local Lamps = {}

-- returns the model and the world position of its hanging hook (for string lights)
function Lamps.lamp(parent, pos, height)
	height = height or 13
	local m = Kit.model(parent, "Lantern")
	local y = pos.Y
	cyl(m, "Foot", Vector3.new(pos.X, y + 0.35, pos.Z), 0.7, 3.2, IRON, Enum.Material.Metal)
	cyl(m, "Foot2", Vector3.new(pos.X, y + 0.95, pos.Z), 0.5, 2.4, IRON2, Enum.Material.Metal)
	cyl(m, "Base", Vector3.new(pos.X, y + 2.2, pos.Z), 2, 1.5, IRON, Enum.Material.Metal)
	cyl(m, "Pole", Vector3.new(pos.X, y + height / 2 + 1.5, pos.Z), height - 3, 0.62, IRON, Enum.Material.Metal)
	for _, k in ipairs({ 0.38, 0.62 }) do
		cyl(m, "Ring", Vector3.new(pos.X, y + 1.5 + (height - 3) * k + 1.5, pos.Z), 0.3, 0.95, IRON2, Enum.Material.Metal)
	end
	local top = y + height
	cyl(m, "Collar", Vector3.new(pos.X, top - 0.2, pos.Z), 0.5, 1.3, IRON2, Enum.Material.Metal)
	-- lantern box: floor plate, 4 corner posts, glowing glass, roof pyramid, finial
	part(m, "Plate", CFrame.new(pos.X, top + 0.15, pos.Z), Vector3.new(2.3, 0.3, 2.3), IRON, Enum.Material.Metal)
	for _, c in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		part(m, "Post", CFrame.new(pos.X + c[1] * 0.98, top + 1.6, pos.Z + c[2] * 0.98), Vector3.new(0.22, 2.6, 0.22), IRON, Enum.Material.Metal)
	end
	local glass = part(m, "Glass", CFrame.new(pos.X, top + 1.6, pos.Z), Vector3.new(1.8, 2.5, 1.8), GLOW, Enum.Material.Neon)
	glass.Transparency = 0.3
	glass.CastShadow = false
	Kit.light(glass, rgb(255, 190, 120), 24, 1.4, false)
	part(m, "Cap", CFrame.new(pos.X, top + 3.0, pos.Z), Vector3.new(2.6, 0.3, 2.6), IRON, Enum.Material.Metal)
	Kit.pyramid(m, "Roof", CFrame.new(pos.X, top + 3.15, pos.Z), 2.6, 1.2, IRON, Enum.Material.Metal)
	ball(m, "Finial", Vector3.new(pos.X, top + 4.55, pos.Z), 0.55, IRON2, Enum.Material.Metal)
	-- small arms with hooks under the lantern (string lights hang from here)
	return m, Vector3.new(pos.X, top - 0.6, pos.Z)
end

-- sagging wire with coloured bulbs between two points
function Lamps.string(parent, a, b, sag, seed)
	local m = Kit.model(parent, "StringLights")
	local n = math.max(6, math.floor((b - a).Magnitude / 2.6))
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		local len = (p - prev).Magnitude
		local wire = part(m, "Wire", CFrame.lookAt((p + prev) / 2, p), Vector3.new(0.08, 0.08, len), rgb(25, 22, 35))
		wire.CastShadow = false
		wire.CanCollide = false
		if i < n then
			local col = BULBS[(i + seed) % #BULBS + 1]
			local bulb = ball(m, "Bulb", p - Vector3.new(0, 0.35, 0), 0.5, col, Enum.Material.Neon)
			bulb.CastShadow = false
			bulb.CanCollide = false
			if i % 4 == 0 then Kit.light(bulb, col, 7, 0.6, false) end
		end
		prev = p
	end
	return m
end

return function(parent)
	local lobby = workspace.Lobby
	local root = lobby:FindFirstChild("Lamps")
	if root then root:Destroy() end
	root = Kit.model(lobby, "Lamps")
	-- plaza ring: between the 12 paths, strung together
	local hooks = {}
	for k = 0, 11 do
		local _, hook = Lamps.lamp(root, Kit.polar(15 + 30 * k, 82.5, Kit.TOP), 13)
		hooks[k + 1] = hook
	end
	for i = 1, 12 do
		Lamps.string(root, hooks[i], hooks[i % 12 + 1], 3.2, i)
	end
	-- each portal / building path gets a pair of lamps near its far end
	for k = 0, 11 do
		local deg = 30 * k
		local r = (deg % 90 == 0) and 95 or 134
		if deg ~= 90 then
			local a = math.rad(deg)
			local side = Vector3.new(-math.sin(a), 0, math.cos(a))
			local w = (deg % 90 == 0) and 10.5 or 8.5
			local p1 = Kit.polar(deg, r, Kit.TOP) + side * w
			local p2 = Kit.polar(deg, r, Kit.TOP) - side * w
			local _, h1 = Lamps.lamp(root, p1, 11)
			local _, h2 = Lamps.lamp(root, p2, 11)
		end
	end
	-- spawn walk: two pairs
	for _, z in ipairs({ 1772, 1800 }) do
		for _, x in ipairs({ -10.5, 10.5 }) do Lamps.lamp(root, Vector3.new(x, Kit.TOP, z), 11) end
	end
	return #root:GetDescendants()
end
