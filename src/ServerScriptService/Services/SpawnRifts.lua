-- SpawnRifts: the glowing ground rifts enemies climb out of (user request 2026-12-14: "have the monsters spawn closer
-- instead of all the way at the edges of the map"). Enemies now start GameConfig.Hunt.SpawnDistance studs from the map
-- centre along each gate's route (EnemyService trims the route); a rift marks each start so the spawn reads as
-- intentional. Colours come from the nearest gate's portal (each world styles its own gates), so the rift matches.
-- Only open sides have one (Services.SpawnSides, user request 2026-12-31); a pillar of light shows it over the hills.
--   SpawnRifts.Place(spawnPart, groundPos)  create or move the rift for that spawn
--   SpawnRifts.Remove(spawnPart)            take it away (a side an admin wave jump closes)
--   SpawnRifts.Burst(spawnPart)             a puff of sparks when an enemy comes out
--   SpawnRifts.Clear()                      remove them all (run over / map swap)
-- Look tunables: GameConfig.Hunt.Rift.
local RS = game:GetService("ReplicatedStorage")
local GameConfig = require(RS.Shared.Data.GameConfig)

local CFG = (GameConfig.Hunt and GameConfig.Hunt.Rift) or {}
local SpawnRifts = {}

local rifts = {} -- [spawn part] = { Model, Burst, Pos }
local folder

local function getFolder()
	if folder and folder.Parent then return folder end
	folder = Instance.new("Folder")
	folder.Name = "SpawnRifts"
	folder.Parent = workspace
	return folder
end

local function part(parent, name, size, cf, color, material, transp)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transp or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- portal colours of the gate nearest to this spawn (Gate models have Portal / PortalCore / PortalBack parts)
local function gateColors(spawnPart)
	local edge, core, back = Color3.fromRGB(170, 80, 255), Color3.fromRGB(230, 180, 255), Color3.fromRGB(40, 26, 64)
	local gates = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Gates")
	if not gates then return edge, core, back end
	local best, bestD = nil, math.huge
	for _, g in ipairs(gates:GetChildren()) do
		local d = (g:GetPivot().Position - spawnPart.Position).Magnitude
		if d < bestD then best, bestD = g, d end
	end
	if best then
		local p, c, b = best:FindFirstChild("Portal", true), best:FindFirstChild("PortalCore", true), best:FindFirstChild("PortalBack", true)
		if p and p:IsA("BasePart") then edge = p.Color end
		if c and c:IsA("BasePart") then core = c.Color end
		if b and b:IsA("BasePart") then back = b.Color end
	end
	return edge, core, back
end

local function build(spawnPart, pos)
	local edge, core, back = gateColors(spawnPart)
	local R = CFG.Radius or 6
	local m = Instance.new("Model")
	m.Name = "Rift_" .. spawnPart.Name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = CFrame.new(pos)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	-- the hole, a glowing inner disc and a soft outer halo
	local hole = part(m, "Hole", Vector3.new(0.2, R * 2, R * 2), base * CFrame.new(0, 0.12, 0) * flat, back)
	hole.Shape = Enum.PartType.Cylinder
	local glow = part(m, "Core", Vector3.new(0.22, R * 1.25, R * 1.25), base * CFrame.new(0, 0.16, 0) * flat, core, Enum.Material.Neon, 0.3)
	glow.Shape = Enum.PartType.Cylinder
	local halo = part(m, "Halo", Vector3.new(0.1, R * 2.6, R * 2.6), base * CFrame.new(0, 0.06, 0) * flat, edge, Enum.Material.Neon, 0.82)
	halo.Shape = Enum.PartType.Cylinder
	-- a crown of jagged crystal shards around the rim, leaning out
	local n = CFG.Shards or 11
	local rng = Random.new(#spawnPart.Name * 97 + math.floor(pos.X))
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local h = rng:NextNumber(1.2, 3.2)
		local w = rng:NextNumber(0.55, 0.95)
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(R + 0.2)) * CFrame.Angles(math.rad(-rng:NextNumber(18, 34)), 0, math.rad(rng:NextNumber(-8, 8)))
		local s = part(m, "Shard", Vector3.new(w, h, w * 0.8), cf * CFrame.new(0, h / 2 - 0.3, 0), i % 3 == 0 and core or edge, Enum.Material.Neon)
		s.Transparency = 0.05
	end
	-- dark rocks pushed up around the shards
	for i = 1, (CFG.Rocks or 7) do
		local a = rng:NextNumber() * math.pi * 2
		local r = R + rng:NextNumber(0.9, 2.2)
		local sz = rng:NextNumber(0.9, 1.8)
		part(m, "Rock", Vector3.new(sz * 1.3, sz * 0.7, sz),
			base * CFrame.Angles(0, a, 0) * CFrame.new(0, sz * 0.2, -r) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)),
			back:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Slate)
	end
	-- rising motes, a burst emitter for spawns, and light
	local att = Instance.new("Attachment")
	att.Name = "Fx"
	att.Parent = glow
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "Motes"
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Color = ColorSequence.new(core, edge)
	motes.LightEmission = 1
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	motes.Lifetime = NumberRange.new(1.2, 2)
	motes.Rate = CFG.MoteRate or 12
	motes.Speed = NumberRange.new(3, 6)
	motes.SpreadAngle = Vector2.new(25, 25)
	motes.EmissionDirection = Enum.NormalId.Right -- the cylinder's X axis points up
	motes.Shape = Enum.ParticleEmitterShape.Disc
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	motes.Parent = glow
	local burst = motes:Clone()
	burst.Name = "Burst"
	burst.Rate = 0
	burst.Speed = NumberRange.new(10, 18)
	burst.Lifetime = NumberRange.new(0.5, 0.9)
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	burst.SpreadAngle = Vector2.new(50, 50)
	burst.Parent = glow
	local light = Instance.new("PointLight")
	light.Color = edge
	light.Range = CFG.LightRange or 18
	light.Brightness = CFG.LightBrightness or 2
	light.Shadows = false
	light.Parent = glow
	-- the pillar of light: seen from the plaza, 240 studs away, where the rift itself is a flat spot on the ground
	local K = CFG.Column
	if K then
		local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
		foot.Name, top.Name = "ColumnFoot", "ColumnTop"
		foot.Parent, top.Parent = hole, hole
		foot.WorldPosition, top.WorldPosition = pos + Vector3.new(0, 0.3, 0), pos + Vector3.new(0, K.Height, 0)
		for name, look in pairs({ Column = { K.Width, K.Transparency, edge }, ColumnCore = { K.CoreWidth, K.CoreTransparency, core } }) do
			local b = Instance.new("Beam")
			b.Name = name
			b.Attachment0, b.Attachment1 = foot, top
			b.FaceCamera = true
			b.Width0, b.Width1 = look[1], look[1] * 0.6
			b.Color = ColorSequence.new(look[3], edge)
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, look[2]),
				NumberSequenceKeypoint.new(0.5, look[2] + (1 - look[2]) * 0.4), NumberSequenceKeypoint.new(1, 1) })
			b.LightEmission, b.LightInfluence = 1, 0
			b.Segments = 1
			b.Parent = hole
		end
	end
	m.PrimaryPart = hole
	m.Parent = getFolder()
	return { Model = m, Burst = burst }
end

function SpawnRifts.Place(spawnPart, pos)
	local r = rifts[spawnPart]
	if r and r.Model.Parent then
		if (r.Pos - pos).Magnitude > 0.5 then
			r.Model:PivotTo(r.Model:GetPivot() + (pos - r.Pos))
			r.Pos = pos
		end
		return
	end
	r = build(spawnPart, pos)
	r.Pos = pos
	rifts[spawnPart] = r
end

function SpawnRifts.Burst(spawnPart)
	local r = rifts[spawnPart]
	if r and r.Burst.Parent then r.Burst:Emit(CFG.BurstCount or 14) end
end

function SpawnRifts.Remove(spawnPart)
	local r = rifts[spawnPart]
	rifts[spawnPart] = nil
	if r and r.Model then r.Model:Destroy() end
end

function SpawnRifts.Clear()
	for k, r in pairs(rifts) do
		if r.Model then r.Model:Destroy() end
		rifts[k] = nil
	end
end

return SpawnRifts
