-- LobbyPremium.Grove: tall framing trees for the lobby (lobby-luxury r2, user request "add trees").
-- The reference lobby frames every view with tall, dark-teal trees in the midground: slender trunks, high soft
-- canopies, spiky leaf clumps at their feet and string lights hung between them over the attraction. Ours had only
-- small 13-23 stud trees (now ServerStorage.LobbyNatureTreesBackup) that read as toys next to 30-stud doors.
-- Hand-placed groves, not a scatter:
--   Backdrop  behind the leaderboards: the centre of the arrival view, bulb strings between the trunks
--   Frame     either side of the spawn walk: bare trunks low, canopies high, so the attractions stay visible
--   Spawn     behind the spawn point: closes the view back from the fountain
--   Gaps      in the gaps between the landmarks on the back ring
-- Edit-time: require(clone)() builds workspace.Lobby.Grove; require(clone)({ DryRun = true }) only reports problems
-- (trunk on a path, canopy across a portal sightline, trunk inside another object); require(clone)({ Restore = true })
-- puts the old small trees back and removes the grove.
local ServerStorage = game:GetService("ServerStorage")
local Kit = require(script.Parent.Kit)
local rgb, part, blob = Kit.rgb, Kit.part, Kit.blob
local SM, NEON = Kit.SM, Enum.Material.Neon
local CENTER = Kit.CENTER

local BARK = rgb(52, 38, 50)
local LEAF_DARK, LEAF_MID, LEAF_LIT = rgb(22, 62, 66), rgb(30, 82, 80), rgb(58, 124, 110)
local PINE_LOW, PINE_TOP = rgb(18, 52, 58), rgb(40, 96, 88)
local BLADE = { rgb(30, 86, 72), rgb(40, 106, 86), rgb(24, 70, 64) }
local BULBS = { rgb(255, 50, 50), rgb(255, 160, 20), rgb(40, 210, 80), rgb(30, 120, 255), rgb(255, 60, 180) }
local WARM = rgb(255, 140, 50)

-- { kind, x, z, height, group, lean (deg, atan2(z, x); optional), bare (no low branches: crown only, so signs stay clear) }
local TREES = {
	{ "Grand", -14, 1541, 46, "Backdrop" }, { "Pine", 6, 1532, 56, "Backdrop" }, { "Grand", 25, 1545, 42, "Backdrop" },
	{ "Pine", 38, 1538, 48, "Backdrop" }, { "Grand", -1, 1551, 30, "Backdrop" },
	{ "Grand", -16, 1778, 38, "Frame", 270, true }, { "Grand", 24, 1786, 38, "Frame", 270, true },
	{ "Pine", -34, 1832, 50, "Spawn" }, { "Grand", -16, 1860, 44, "Spawn" }, { "Grand", 2, 1856, 48, "Spawn" },
	{ "Grand", -6, 1838, 36, "Spawn" },
	-- (no trees by the Dice Shop / Item Index: their facades reach the portal sightlines, and the back ring there is
	-- all cliff and cave; the railway fills the lawn right of the spawn)
}
-- bulb strings between trees (indices into TREES) at a height fraction of the lower tree
local STRINGS = { { 1, 5, 0.62 }, { 5, 3, 0.62 }, { 3, 4, 0.5 } }
-- spiky leaf clumps at the feet of these trees
local BLADES = { 1, 3, 5, 6, 7, 9, 11 }

local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 220, z), Vector3.new(0, -240, 0), params)
	return hit and hit.Position.Y or Kit.TOP
end

-- cylinder from p to q (Roblox cylinders run along X)
local function limb(parent, name, p, q, d, color)
	local len = (q - p).Magnitude
	return part(parent, name, CFrame.lookAt((p + q) / 2, q) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(len + d * 0.3, d, d), color, SM, Enum.PartType.Cylinder)
end

local function grandTree(parent, base, h, rng, leanDeg, bare)
	local m = Kit.model(parent, "GrandTree")
	local yaw = leanDeg and math.rad(leanDeg) or rng:NextNumber(0, math.pi * 2)
	local lean = Vector3.new(math.cos(yaw), 0, math.sin(yaw)) * rng:NextNumber(0.05, 0.1)
	local trunkLen = h * 0.64
	-- eight short segments with small steps in diameter read as one smooth tapering trunk (four showed steps)
	local SEG = 8
	local pts = { base - Vector3.new(0, 1, 0) }
	for i = 1, SEG do
		local t = i / SEG
		local sway = Vector3.new(math.cos(yaw + 2.2), 0, math.sin(yaw + 2.2)) * h * 0.035 * math.sin(t * math.pi)
		pts[i + 1] = base + Vector3.new(0, trunkLen * t, 0) + lean * trunkLen * t + sway
	end
	local function dAt(i) return h * (0.085 - 0.047 * (i - 1) / (SEG - 1)) end
	for i = 1, SEG do
		limb(m, "Trunk", pts[i], pts[i + 1], dAt(i), BARK)
		if i > 1 then Kit.ball(m, "Knot", pts[i], dAt(i - 1) * 0.98, BARK, SM) end
	end
	-- root flare: wedge fins, tall edge against the trunk, sloping down into the ground
	for k = 0, 4 do
		local a = yaw + k * math.pi * 2 / 5 + rng:NextNumber(-0.25, 0.25)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local fh, fl = h * rng:NextNumber(0.07, 0.1), h * rng:NextNumber(0.07, 0.1)
		local c = base + dir * (dAt(1) * 0.3 + fl / 2) + Vector3.new(0, fh / 2 - 0.7, 0)
		local w = Instance.new("WedgePart")
		w.Name = "Root"
		w.Anchored = true
		w.Size = Vector3.new(h * 0.03, fh, fl)
		w.CFrame = CFrame.lookAt(c, c + dir)
		w.Color = BARK
		w.Material = SM
		w.Parent = m
	end
	local function cluster(center, size, n, spread)
		blob(m, "Leaves", CFrame.new(center), Vector3.new(size, size * 0.72, size), LEAF_MID, SM)
		for k = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = size * spread * rng:NextNumber(0.75, 1)
			local dy = size * rng:NextNumber(-0.2, 0.12)
			local s = size * rng:NextNumber(0.5, 0.68)
			blob(m, "Leaves", CFrame.new(center + Vector3.new(math.cos(a) * r, dy, math.sin(a) * r)), Vector3.new(s, s * 0.75, s), dy < 0 and LEAF_DARK or LEAF_MID, SM)
		end
		local s = size * 0.5
		blob(m, "LeavesLit", CFrame.new(center + Vector3.new(rng:NextNumber(-0.1, 0.1) * size, size * 0.3, rng:NextNumber(-0.1, 0.1) * size)), Vector3.new(s, s * 0.72, s), LEAF_LIT, SM)
	end
	-- two branches with their own clusters, then the crown
	for k, at in ipairs(bare and {} or { 5, 7 }) do
		local a = yaw + (k == 1 and 0.9 or -1.2) + rng:NextNumber(-0.15, 0.15) -- both branches on the leaning side
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local from = pts[at]
		local to = from + dir * h * 0.19 + Vector3.new(0, h * 0.13, 0)
		limb(m, "Branch", from, to, h * 0.032, BARK)
		cluster(to + Vector3.new(0, h * 0.03, 0), h * 0.2, 2, 0.42)
	end
	cluster(pts[SEG + 1] + Vector3.new(0, h * 0.12, 0), h * (bare and 0.42 or 0.38), bare and 7 or 6, 0.4)
	return m
end

local function spirePine(parent, base, h, rng)
	local m = Kit.model(parent, "SpirePine")
	local yaw = rng:NextNumber(0, math.pi * 2)
	limb(m, "Trunk", base - Vector3.new(0, 1, 0), base + Vector3.new(0, h * 0.16, 0), h * 0.05, BARK)
	local tiers, y = {}, 0.1
	for i = 1, 7 do
		local th = 0.2 * (1 - 0.06 * (i - 1))
		table.insert(tiers, { y = y, th = th, w = 0.44 * (1 - (i - 1) / 8.2) })
		y += th * 0.5
	end
	local top = tiers[#tiers].y + tiers[#tiers].th
	local k = 1 / top
	for i, t in ipairs(tiers) do
		local col = PINE_LOW:Lerp(PINE_TOP, (i - 1) / (#tiers - 1)):Lerp(rgb(0, 0, 0), rng:NextNumber(0, 0.06))
		Kit.pyramid(m, "Tier", CFrame.new(base + Vector3.new(0, t.y * k * h, 0)) * CFrame.Angles(0, yaw + i * math.pi / 4, 0), t.w * k * h, t.th * k * h, col, SM)
	end
	return m
end

local function bladeBush(parent, base, s, rng)
	local m = Kit.model(parent, "Blades")
	for i = 1, rng:NextInteger(5, 7) do
		local a = rng:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0.4, 1.6) * s
		local cf = CFrame.new(base + off - Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, a + math.pi / 2, 0) * CFrame.Angles(math.rad(rng:NextNumber(6, 26)), 0, 0)
		Kit.pyramid(m, "Blade", cf, rng:NextNumber(1.2, 1.8) * s, rng:NextNumber(5, 9) * s, BLADE[rng:NextInteger(1, #BLADE)], SM)
	end
	return m
end

local function bulbString(parent, a, b, sag, colorOffset)
	local count = math.max(4, math.floor((b - a).Magnitude / 3))
	local pts = {}
	for i = 0, count + 1 do
		local t = i / (count + 1)
		table.insert(pts, a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0))
	end
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local wire = part(parent, "Wire", CFrame.lookAt((p0 + p1) / 2, p1), Vector3.new(0.08, 0.08, (p1 - p0).Magnitude), rgb(36, 30, 40), SM)
		wire.CastShadow = false
		wire.CanCollide = false
	end
	for i = 2, #pts - 1 do
		local bulb = part(parent, "Bulb", CFrame.new(pts[i] - Vector3.new(0, 0.34, 0)), Vector3.new(0.7, 0.7, 0.7), BULBS[(i + colorOffset) % #BULBS + 1], NEON, Enum.PartType.Ball)
		bulb.CastShadow = false
		bulb.CanCollide = false
	end
end

-- the walkways (same layout as LobbyPremium.Ground), for the trunk check
local function bezier(p0, c, p1, n)
	local pts = {}
	for i = 0, n do
		local t = i / n
		table.insert(pts, p0 * (1 - t) ^ 2 + c * 2 * (1 - t) * t + p1 * t * t)
	end
	return pts
end
local function polyDist(p, pts)
	local best = math.huge
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local ab = b - a
		local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
		best = math.min(best, (p - (a + ab * t)).Magnitude)
	end
	return best
end
local function walkways(lobby)
	local c2 = Vector2.new(CENTER.X, CENTER.Z)
	local function dir(deg) return Vector2.new(math.cos(math.rad(deg)), math.sin(math.rad(deg))) end
	local paths = {
		{ pts = bezier(c2 + dir(90) * 28, c2 + Vector2.new(5, 60), c2 + Vector2.new(0, 104), 16), w = 5.5 },
		{ pts = { c2 + dir(180) * 28, c2 + Vector2.new(-96, 0) }, w = 6 },
		{ pts = { c2 + dir(0) * 28, c2 + Vector2.new(96, 0) }, w = 6 },
		{ pts = bezier(c2 + dir(-90) * 28, c2 + Vector2.new(-4, -70), c2 + Vector2.new(0, -116), 16), w = 5.5 },
	}
	local fronts = {}
	for _, p in ipairs(lobby.Portals:GetChildren()) do
		local pos = p:GetBoundingBox().Position
		local v = Vector2.new(pos.X, pos.Z)
		fronts[p.Name:gsub("^Portal_", "")] = v + (c2 - v).Unit * 13
	end
	for _, pair in ipairs({ { "Grasslands", "Desert" }, { "Snow", "Swamp" }, { "Volcano", "OceanIslands" }, { "HauntedForest", "SkyRealm" } }) do
		local a, b = fronts[pair[1]], fronts[pair[2]]
		if a and b then
			local mid = ((a + b) / 2 - c2).Unit
			table.insert(paths, { pts = bezier(c2 + mid * 28, c2 + mid * 78, a, 16), w = 4.5 })
			table.insert(paths, { pts = bezier(c2 + mid * 28, c2 + mid * 78, b, 16), w = 4.5 })
		end
	end
	return paths, fronts
end

local function check(lobby)
	local problems = {}
	local paths, fronts = walkways(lobby)
	local c2 = Vector2.new(CENTER.X, CENTER.Z)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { workspace.Terrain }
	for _, n in ipairs({ "Nature", "Grove", "Meadow" }) do
		local f = lobby:FindFirstChild(n)
		if f then table.insert(skip, f) end
	end
	overlap.FilterDescendantsInstances = skip
	for i, t in ipairs(TREES) do
		local p = Vector2.new(t[2], t[3])
		local canopy = t[4] * (t[1] == "Grand" and 0.3 or 0.22)
		for _, w in ipairs(paths) do
			local d = polyDist(p, w.pts) - w.w
			if d < 3 then table.insert(problems, ("tree %d trunk %.1f from a path"):format(i, d)) end
		end
		local r = (p - c2).Magnitude
		for id, f in pairs(fronts) do
			local seg = f - c2
			local along = (p - c2):Dot(seg.Unit)
			if along > 0 and along < seg.Magnitude then
				local off = math.abs((p - c2).X * seg.Unit.Y - (p - c2).Y * seg.Unit.X)
				if off < canopy + 2 then table.insert(problems, ("tree %d canopy over the %s sightline (off %.1f)"):format(i, id, off)) end
			end
		end
		if r < 42 then table.insert(problems, ("tree %d inside the plaza"):format(i)) end
		local y = groundAt(t[2], t[3])
		local hits = workspace:GetPartBoundsInBox(CFrame.new(t[2], y + 4, t[3]), Vector3.new(4, 6, 4), overlap)
		local names = {}
		for _, h in ipairs(hits) do
			if h.Transparency < 1 then names[h:GetFullName():gsub("^Workspace%.Lobby%.", "")] = true end
		end
		for n in pairs(names) do table.insert(problems, ("tree %d trunk inside %s"):format(i, n)) end
	end
	return problems
end

return function(opts)
	opts = opts or {}
	local lobby = workspace.Lobby
	if opts.DryRun then return check(lobby) end
	local nature = lobby:FindFirstChild("Nature")
	local backup = ServerStorage:FindFirstChild("LobbyNatureTreesBackup")
	if opts.Restore then
		if backup and nature then
			for _, c in ipairs(backup:GetChildren()) do c.Parent = nature end
			backup:Destroy()
		end
		local g = lobby:FindFirstChild("Grove")
		if g then g:Destroy() end
		return "restored"
	end
	-- the old small trees out of the way (kept)
	if nature and nature:FindFirstChild("Trees") then
		if not backup then
			backup = Instance.new("Folder")
			backup.Name = "LobbyNatureTreesBackup"
			backup.Parent = ServerStorage
		end
		nature.Trees.Parent = backup
	end
	local old = lobby:FindFirstChild("Grove")
	if old then old:Destroy() end
	local root = Instance.new("Model")
	root.Name = "Grove"
	local rng = Random.new(5150)
	local bases = {}
	local groups = {}
	for i, t in ipairs(TREES) do
		local g = groups[t[5]]
		if not g then
			g = Kit.model(root, t[5])
			groups[t[5]] = g
		end
		local base = Vector3.new(t[2], groundAt(t[2], t[3]), t[3])
		bases[i] = base
		if t[1] == "Grand" then grandTree(g, base, t[4], rng, t[6], t[7]) else spirePine(g, base, t[4], rng) end
	end
	for _, i in ipairs(BLADES) do
		local t = TREES[i]
		local a = rng:NextNumber(0, math.pi * 2)
		bladeBush(groups[t[5]], bases[i] + Vector3.new(math.cos(a), 0, math.sin(a)) * t[4] * 0.12, t[4] / 40, rng)
	end
	-- string lights through the backdrop canopies (a warm glow on the trees above the leaderboards)
	local lights = Kit.model(root, "StringLights")
	for k, s in ipairs(STRINGS) do
		local ta, tb = TREES[s[1]], TREES[s[2]]
		local h = math.min(ta[4], tb[4]) * s[3]
		local a = bases[s[1]] + Vector3.new(0, h, 0)
		local b = bases[s[2]] + Vector3.new(0, h, 0)
		bulbString(lights, a, b, 3, k)
		local glow = part(lights, "Glow", CFrame.new(a:Lerp(b, 0.5) - Vector3.new(0, 3, 0)), Vector3.new(1, 1, 1), WARM, SM)
		glow.Transparency = 1
		glow.CanCollide = false
		glow.CanQuery = false
		Kit.light(glow, WARM, 22, 1.2)
	end
	-- fireflies drifting in the groves
	for _, c in ipairs({ { 8, 1546 }, { -2, 1790 }, { -10, 1850 } }) do
		local src = part(root, "Fireflies", CFrame.new(c[1], groundAt(c[1], c[2]) + 6, c[2]), Vector3.new(26, 8, 26), WARM, SM)
		src.Transparency = 1
		src.CanCollide = false
		src.CanQuery = false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 3
		e.Lifetime = NumberRange.new(3, 5)
		e.Speed = NumberRange.new(0.2, 0.8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0) })
		e.Color = ColorSequence.new(rgb(255, 235, 140))
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Parent = src
	end
	root.Parent = lobby
	return #root:GetDescendants() .. " grove parts"
end
