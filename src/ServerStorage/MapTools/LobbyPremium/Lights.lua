-- LobbyPremium.Lights: warm accents for the lobby-luxury pass (replaces the old forest of tall lamp posts, kept in
-- ServerStorage.LobbyLampsBackup). Every path leaving the fountain plaza gets a light gate at its mouth: two slim
-- wooden posts with small warm lanterns and a sagging string of coloured bulbs across the path, so the plaza is
-- ringed by festive entrances and the cool moonlit meadow has warm pools of light.
-- Edit-time: require(clone)() -> workspace.Lobby.Lights (rebuilt each run).
local Kit = require(script.Parent.Kit)
local rgb, part = Kit.rgb, Kit.part
local SM, NEON = Kit.SM, Enum.Material.Neon

local CENTER = Vector3.new(0, 0, 1700)
local GROUND = 60.9      -- terrain top on the flat plaza ring (LobbyPremium.Ground)
local GATE_R = 35        -- distance of each gate from the fountain
local POST_H = 8
local WOOD = rgb(78, 58, 52)
local WOOD_D = rgb(58, 42, 40)
local WARM = rgb(255, 140, 50) -- deep amber: neon reads lighter than its colour, a paler warm washes out to white
local BULBS = { rgb(255, 50, 50), rgb(255, 160, 20), rgb(40, 210, 80), rgb(30, 120, 255), rgb(255, 60, 180) } -- saturated, or bloom turns them pastel

local function lantern(parent, top, withLight)
	part(parent, "LanternCap", CFrame.new(top + Vector3.new(0, 1.25, 0)), Vector3.new(1.6, 0.3, 1.6), WOOD_D, SM)
	local glass = part(parent, "LanternGlass", CFrame.new(top + Vector3.new(0, 0.5, 0)), Vector3.new(1.05, 1.25, 1.05), WARM, NEON)
	glass.CastShadow = false
	for _, o in ipairs({ { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } }) do
		part(parent, "LanternFrame", CFrame.new(top + Vector3.new(o[1] * 1.22, 0.5, o[2] * 1.22)), Vector3.new(0.18, 1.35, 0.18), WOOD_D, SM)
	end
	part(parent, "LanternBase", CFrame.new(top + Vector3.new(0, -0.18, 0)), Vector3.new(1.2, 0.2, 1.2), WOOD_D, SM)
	if withLight then
		local l = Instance.new("PointLight")
		l.Color = WARM
		l.Range = 24
		l.Brightness = 1.7
		l.Shadows = false
		l.Parent = glass
	end
end

local function post(parent, base, withLight)
	part(parent, "PostFoot", CFrame.new(base + Vector3.new(0, 0.35, 0)), Vector3.new(1.1, 0.7, 1.1), WOOD_D, SM)
	part(parent, "Post", CFrame.new(base + Vector3.new(0, POST_H / 2, 0)), Vector3.new(0.55, POST_H, 0.55), WOOD, SM)
	lantern(parent, base + Vector3.new(0, POST_H + 0.25, 0), withLight)
	return base + Vector3.new(0, POST_H - 0.3, 0)
end

-- string of bulbs hanging between a and b (parabolic sag)
local function bulbString(parent, a, b, sag, count, colorOffset)
	local pts = {}
	for i = 0, count + 1 do
		local t = i / (count + 1)
		table.insert(pts, a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0))
	end
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local len = (p1 - p0).Magnitude
		local wire = part(parent, "Wire", CFrame.lookAt((p0 + p1) / 2, p1), Vector3.new(0.07, 0.07, len), rgb(36, 30, 40), SM)
		wire.CastShadow = false
	end
	for i = 2, #pts - 1 do
		local bulb = part(parent, "Bulb", CFrame.new(pts[i] - Vector3.new(0, 0.32, 0)), Vector3.new(0.48, 0.62, 0.48), BULBS[(i + colorOffset) % #BULBS + 1], NEON)
		bulb.Shape = Enum.PartType.Ball
		bulb.Size = Vector3.new(0.6, 0.6, 0.6)
		bulb.CastShadow = false
	end
end

local function v2dir(deg) return Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg))) end -- atan2(z, x) degrees

return function()
	local lobby = workspace.Lobby
	local old = lobby:FindFirstChild("Lights")
	if old then old:Destroy() end
	local folder = Instance.new("Model")
	folder.Name = "Lights"

	-- path mouths: Dice Shop (-X), Index (+X), boards (-Z), and the four portal-pair trunks. The spawn walk (+Z)
	-- has no gate (user request 2026-12-15: nothing in the way from the spawn to the fountain), so Gate1 is unused
	-- and the names of the others stay the same.
	local dirs = { false, v2dir(180), v2dir(0), v2dir(-90) }
	local fronts = {}
	for _, p in ipairs(lobby.Portals:GetChildren()) do
		local pos = p:GetBoundingBox().Position
		fronts[p.Name:gsub("^Portal_", "")] = Vector3.new(pos.X, 0, pos.Z)
	end
	for _, pair in ipairs({ { "Grasslands", "Desert" }, { "Snow", "Swamp" }, { "Volcano", "OceanIslands" }, { "HauntedForest", "SkyRealm" } }) do
		local a, b = fronts[pair[1]], fronts[pair[2]]
		if a and b then table.insert(dirs, ((a + b) / 2 - CENTER).Unit) end
	end

	for i, d in ipairs(dirs) do
		if not d then continue end
		local gate = Instance.new("Model")
		gate.Name = "Gate" .. i
		local mouth = CENTER + d * GATE_R
		local side = Vector3.new(-d.Z, 0, d.X)
		local halfW = (i <= 4) and 8 or 7
		local a = post(gate, Vector3.new(mouth.X, GROUND, mouth.Z) + side * halfW, true)
		local b = post(gate, Vector3.new(mouth.X, GROUND, mouth.Z) - side * halfW, true)
		bulbString(gate, a, b, 2.2, 8, i)
		gate.Parent = folder
	end
	folder.Parent = lobby
	return #folder:GetChildren() .. " light gates"
end
