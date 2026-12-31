-- MonsterFx Kit: the shared plumbing of MonsterFxController and its parts (Shots, Bursts). Client-only, made once
-- and reused (tuning in Data.MonsterFx):
--  * rings and discs on the ground: CylinderHandleAdornments on one invisible anchor part (no physics, no lighting
--    cost), pooled; Shockwave runs layered rings out from a point, Disc leaves a splat or scorch that fades;
--  * chunks: anchored parts thrown on a ballistic arc (dirt, rock, goo drops, shield shards), moved together with
--    workspace:BulkMoveTo, landing, bouncing once and fading;
--  * pops: a chunky outlined "+" (frames, not text) and a 4-point glint, as BillboardGuis;
--  * particle bursts: one emitter per look, colour and size class, kept least-recently-used, moved to the burst and
--    emitted once (particles stay where they were born);
--  * budgets: new bursts a frame (Data.MonsterFx.Budget; LowFx = Settings > Performance lowers them), what counts
--    as seen (near the camera and inside its view), the current world's colours.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Cfg = require(RS.Shared.Data.MonsterFx)
local Powers = require(RS.Shared.Data.MonsterPowers)
local Worlds = require(RS.Shared.Data.Worlds)
local Controllers = script.Parent.Parent
local UIKit = require(Controllers.UIKit)
local CameraShake = require(Controllers.CameraShakeController)
local AudioController = require(Controllers.AudioController)
local HitStop = require(Controllers.HitStopController)

local Kit = { Cfg = Cfg, Powers = Powers, UIKit = UIKit }

local player = Players.LocalPlayer
local FAR = CFrame.new(0, -10000, 0)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(12, 12, 14)
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"
Kit.FAR, Kit.WHITE, Kit.INK = FAR, WHITE, INK
Kit.SMOKE_TEX, Kit.SPARK_TEX, Kit.FIRE_TEX = SMOKE_TEX, SPARK_TEX, FIRE_TEX

-- local effects run on the hit-stop clock (they slow down with a hit-stop, like FxController's); anything timed by
-- the server (telegraphs, fuses, jumps) uses workspace:GetServerTimeNow()
Kit.Clock = HitStop.Clock

---------------------------------------------------------------- settings
local low = player:GetAttribute("LowFx") == true
player:GetAttributeChangedSignal("LowFx"):Connect(function()
	low = player:GetAttribute("LowFx") == true
end)
function Kit.Low(): boolean
	return low
end

---------------------------------------------------------------- folder and anchor
local folder, anchor
function Kit.Folder()
	if folder and folder.Parent then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "MonsterFx"
	folder.Parent = workspace
	return folder
end

function Kit.Part(size: Vector3, color: Color3?, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color or WHITE
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = FAR
	p.Parent = Kit.Folder()
	return p
end

-- one invisible part at the world origin: the Adornee of every world-space ring and pop
function Kit.Anchor()
	if anchor and anchor.Parent then
		return anchor
	end
	anchor = Kit.Part(Vector3.new(0.2, 0.2, 0.2))
	anchor.Name = "Anchor"
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new()
	return anchor
end

---------------------------------------------------------------- camera and budgets
function Kit.CamPos(): Vector3
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end

function Kit.Near(pos: Vector3, radius: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= radius
end

-- Inside the camera's view (widened by ViewMargin degrees and by `size` studs of reach).
function Kit.Seen(pos: Vector3, size: number?): boolean
	local cam = workspace.CurrentCamera
	if not cam then
		return false
	end
	local d = pos - cam.CFrame.Position
	local dist = d.Magnitude
	local reach = size or 0
	if dist <= reach + 6 then
		return true
	end
	local vp = cam.ViewportSize
	local halfV = math.rad(cam.FieldOfView / 2)
	local halfH = math.atan(math.tan(halfV) * vp.X / math.max(vp.Y, 1))
	local half = math.max(halfV, halfH) + math.rad(Cfg.ViewMargin or 25) + math.atan(reach / dist)
	return d:Dot(cam.CFrame.LookVector) / dist >= math.cos(math.min(half, math.pi))
end

-- A one-off burst at pos worth drawing: near enough and in view.
function Kit.Visible(pos: Vector3, size: number?): boolean
	return Kit.Near(pos, (Cfg.EventRadius or 200) + (size or 0)) and Kit.Seen(pos, size)
end

local burstsLeft = 0
function Kit.Frame()
	local b = Cfg.Budget
	burstsLeft = low and b.LowBursts or b.Bursts
end

-- Takes one of this frame's small bursts (dust puffs, splats, kicks); false when the frame's budget is spent.
function Kit.Burst(): boolean
	if burstsLeft <= 0 then
		return false
	end
	burstsLeft -= 1
	return true
end

---------------------------------------------------------------- world
local cachedOrder, cachedId, cachedWorld = -1, nil, Cfg.World.Default
-- The current world's colours (Data.MonsterFx.World) and its id, from RunState WorldOrder.
function Kit.World()
	local rs = RS:FindFirstChild("RunState")
	local order = rs and tonumber(rs:GetAttribute("WorldOrder")) or 0
	if order ~= cachedOrder then
		cachedOrder = order
		cachedId = nil
		for _, w in ipairs(Worlds.List) do
			if w.Order == order then
				cachedId = w.Id
				break
			end
		end
		cachedWorld = (cachedId and Cfg.World[cachedId]) or Cfg.World.Default
	end
	return cachedWorld, cachedId
end

function Kit.Material(name: string?)
	local ok, mat = pcall(function()
		return Enum.Material[name or "Ground"]
	end)
	return ok and mat or Enum.Material.Ground
end

---------------------------------------------------------------- ground
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
local rayListAt = -math.huge
-- The height of the ground (terrain or the plaza) under x, z, looking down from fromY + 60; nil when there is none.
function Kit.GroundY(x: number, z: number, fromY: number): number?
	local now = os.clock()
	if now - rayListAt > 4 then
		rayListAt = now
		local list = { workspace.Terrain }
		local map = workspace:FindFirstChild("Map")
		local plaza = map and map:FindFirstChild("Plaza")
		if plaza then
			table.insert(list, plaza)
		end
		rayParams.FilterDescendantsInstances = list
	end
	local hit = workspace:Raycast(Vector3.new(x, fromY + 60, z), Vector3.new(0, -260, 0), rayParams)
	return hit and hit.Position.Y or nil
end

-- The floor under pos within drop studs: anything solid (terrain, the plaza, structures and their roofs), but not
-- monsters, players or effects; nil when there is none that close (a shot hitting a wall high up).
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.RespectCanCollide = true
local floorListAt = -math.huge
function Kit.FloorY(pos: Vector3, drop: number): number?
	local now = os.clock()
	if now - floorListAt > 1 then
		floorListAt = now
		local list = { Kit.Folder() }
		for _, name in ipairs({ "Enemies", "DyingEnemies" }) do
			local f = workspace:FindFirstChild(name)
			if f then
				table.insert(list, f)
			end
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Character then
				table.insert(list, pl.Character)
			end
		end
		floorParams.FilterDescendantsInstances = list
	end
	local hit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, -(drop + 0.5), 0), floorParams)
	return hit and hit.Position.Y or nil
end

---------------------------------------------------------------- per-frame animations
local anims = {} -- [i] = step(now, dt) -> true when done
function Kit.Anim(step)
	table.insert(anims, step)
end

local chunkStep -- (below)
function Kit.Step(now: number, dt: number)
	local i = 1
	while i <= #anims do
		local ok, done = pcall(anims[i], now, dt)
		if not ok then
			warn("[MonsterFx] " .. tostring(done))
		end
		if not ok or done then
			anims[i] = anims[#anims]
			anims[#anims] = nil
		else
			i += 1
		end
	end
	chunkStep(now, dt)
end

local function backOut(k: number): number
	local c1 = 1.70158
	return 1 + (c1 + 1) * (k - 1) ^ 3 + c1 * (k - 1) ^ 2
end
Kit.BackOut = backOut

---------------------------------------------------------------- sounds and shakes
function Kit.Sound(name: string?, pos: Vector3, opts)
	if name then
		AudioController.PlayAt(name, pos, opts)
	end
end

-- spec = { Intensity, Seconds, Range } (Data.MonsterFx); range = Range, or the given one
function Kit.Shake(pos: Vector3, spec, range: number?)
	if spec then
		CameraShake.ShakeAt(pos, spec.Intensity or 0.3, spec.Seconds or 0.3, range or spec.Range or 60)
	end
end

---------------------------------------------------------------- particle bursts
-- One emitter per look (below), colour and size class; least recently used goes first when the budget is full.
local function kp(t, v)
	return NumberSequenceKeypoint.new(t, v)
end
local LOOKS = {
	-- soft dust kicked up off the ground (lit like the world)
	Dust = {
		Texture = SMOKE_TEX, Lifetime = NumberRange.new(0.55, 1.05), Speed = NumberRange.new(3, 9), Spread = 55,
		Drag = 3.5, Accel = Vector3.new(0, 1.5, 0), Size = { 1.2, 3.2 },
		Transparency = NumberSequence.new({ kp(0, 0.55), kp(0.12, 0.22), kp(1, 1) }), Light = 0, Influence = 0.8, Spin = true,
	},
	-- bright sparks that fall (hits, fuses, shards of light)
	Spark = {
		Texture = SPARK_TEX, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(6, 15), Spread = 180,
		Drag = 4, Accel = Vector3.new(0, -25, 0), Size = { 0.55, 0 }, Transparency = NumberSequence.new(0, 0.25),
		Light = 1, Influence = 0,
	},
	-- soft motes that rise (heals, summons, wards)
	Glow = {
		Texture = SPARK_TEX, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 5), Spread = 35,
		Drag = 1.5, Accel = Vector3.new(0, 7, 0), Size = { 0.8, 0 }, Transparency = NumberSequence.new(0, 0.3),
		Light = 1, Influence = 0,
	},
	-- dark smoke (blasts, fizzles)
	Smoke = {
		Texture = SMOKE_TEX, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 6), Spread = 180,
		Drag = 2.5, Accel = Vector3.new(0, 3, 0), Size = { 1.4, 3.6 },
		Transparency = NumberSequence.new({ kp(0, 0.5), kp(0.1, 0.3), kp(1, 1) }), Light = 0, Influence = 0.6, Spin = true,
	},
	-- fire licks (blasts, fireballs)
	Fire = {
		Texture = FIRE_TEX, Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(5, 12), Spread = 180,
		Drag = 3, Accel = Vector3.new(0, 6, 0), Size = { 1.3, 0.2 }, Transparency = NumberSequence.new(0.05, 1),
		Light = 1, Influence = 0, Spin = true, Hot = true,
	},
	-- steam rising off an enraged boss
	Steam = {
		Texture = SMOKE_TEX, Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(3, 6), Spread = 25,
		Drag = 1.5, Accel = Vector3.new(0, 5, 0), Size = { 0.8, 2.8 },
		Transparency = NumberSequence.new({ kp(0, 0.7), kp(0.2, 0.45), kp(1, 1) }), Light = 0.3, Influence = 0.3, Spin = true,
	},
	-- spore clouds and goo mist (slow, hangs in the air)
	Cloud = {
		Texture = SMOKE_TEX, Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(1.5, 4), Spread = 180,
		Drag = 2, Accel = Vector3.new(0, 0.8, 0), Size = { 1.6, 3.4 },
		Transparency = NumberSequence.new({ kp(0, 0.6), kp(0.2, 0.35), kp(1, 1) }), Light = 0.15, Influence = 0.6, Spin = true,
	},
}
local CLASSES = { 0.6, 1, 1.6, 2.6 } -- size classes (x the look's Size)
local emitters, emitOrder = {}, {}

local function classOf(scale: number): number
	local best, bd = 1, math.huge
	for i, c in ipairs(CLASSES) do
		local d = math.abs(math.log(math.max(scale, 0.05) / c))
		if d < bd then
			best, bd = i, d
		end
	end
	return best
end

local function setupEmitter(e, look, color: Color3, size: number)
	e.Texture = look.Texture
	e.Lifetime = look.Lifetime
	e.Speed = look.Speed
	e.SpreadAngle = Vector2.new(look.Spread, look.Spread)
	e.Drag = look.Drag
	e.Acceleration = look.Accel
	e.Size = NumberSequence.new(look.Size[1] * size, look.Size[2] * size)
	e.Transparency = look.Transparency
	e.LightEmission = look.Light
	e.LightInfluence = look.Influence
	e.EmissionDirection = Enum.NormalId.Top
	if look.Spin then
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-50, 50)
	end
	e.Color = look.Hot and ColorSequence.new(color:Lerp(WHITE, 0.55), color) or ColorSequence.new(color)
end

local function emitterFor(kind: string, color: Color3, scale: number)
	local look = LOOKS[kind] or LOOKS.Dust
	local class = classOf(scale)
	local key = kind .. class .. color:ToHex()
	local rec = emitters[key]
	if rec then
		local i = table.find(emitOrder, key)
		if i and i < #emitOrder then
			table.remove(emitOrder, i)
			table.insert(emitOrder, key)
		end
		return rec.E
	end
	if #emitOrder >= (Cfg.Budget.EmitterColors or 28) then
		local old = table.remove(emitOrder, 1)
		rec = emitters[old]
		emitters[old] = nil
	else
		local holder = Kit.Part(Vector3.new(0.2, 0.2, 0.2))
		holder.Name = "Emit"
		holder.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Parent = holder
		rec = { E = e }
	end
	setupEmitter(rec.E, look, color, CLASSES[class])
	emitters[key] = rec
	table.insert(emitOrder, key)
	return rec.E
end

-- Emits n particles of a look ("Dust", "Spark", "Glow", "Smoke", "Fire", "Steam", "Cloud") at pos, thrown along dir
-- (default up) within the look's spread; scale = size (1 = the look's own).
function Kit.Emit(kind: string, pos: Vector3, n: number, color: Color3, scale: number?, dir: Vector3?)
	if n < 1 then
		return
	end
	if low then
		n = math.max(1, math.floor(n * 0.5))
	end
	local e = emitterFor(kind, color, scale or 1)
	local holder = e.Parent
	if dir and dir.Magnitude > 1e-3 then
		holder.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	else
		holder.CFrame = CFrame.new(pos)
	end
	e:Emit(math.floor(n))
end

-- A ring of puffs on the ground round pos (radius r), thrown outward: points x per.
function Kit.EmitRing(kind: string, pos: Vector3, r: number, points: number, per: number, color: Color3, scale: number?)
	if low then
		points = math.max(3, math.floor(points / 2))
	end
	local a0 = math.random() * math.pi * 2
	for i = 1, points do
		local a = a0 + (i - 1) / points * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		Kit.Emit(kind, pos + d * r, per, color, scale, (d + Vector3.new(0, 0.55, 0)).Unit)
	end
end

---------------------------------------------------------------- rings and discs (world space)
local ringPool, ringCount = {}, 0
function Kit.Ring()
	local a = table.remove(ringPool)
	if not a then
		if ringCount >= (Cfg.Budget.Rings or 64) then
			return nil
		end
		ringCount += 1
		a = Instance.new("CylinderHandleAdornment")
		a.Name = "Ring"
		a.AlwaysOnTop = false
		a.ZIndex = 0
		a.Height = 0.3
		a.Visible = false
		a.Parent = Kit.Folder()
	end
	a.Adornee = Kit.Anchor()
	a.Height = 0.3
	a.InnerRadius = 0
	a.Transparency = 0
	a.Visible = false
	return a
end

function Kit.FreeRing(a)
	if a then
		a.Visible = false
		table.insert(ringPool, a)
	end
end

-- Flat bars on the ground (slam cracks, charge lanes): BoxHandleAdornments on the anchor, pooled.
local boxPool, boxCount = {}, 0
function Kit.Box()
	local b = table.remove(boxPool)
	if not b then
		if boxCount >= 64 then
			return nil
		end
		boxCount += 1
		b = Instance.new("BoxHandleAdornment")
		b.Name = "Bar"
		b.AlwaysOnTop = false
		b.ZIndex = 0
		b.Visible = false
		b.Parent = Kit.Folder()
	end
	b.Adornee = Kit.Anchor()
	b.Transparency = 0
	b.Visible = false
	return b
end

function Kit.FreeBox(b)
	if b then
		b.Visible = false
		table.insert(boxPool, b)
	end
end

-- A flat circle's CFrame at pos, height y (the cylinder's axis is its local Z).
function Kit.Flat(pos: Vector3, y: number?): CFrame
	return CFrame.new(pos.X, y or pos.Y, pos.Z) * CFrame.Angles(math.pi / 2, 0, 0)
end

-- Written only where it changed enough to see (u keeps what a ring has now).
local function draw(u, a, r: number, inner: number, t: number)
	if not u.R or math.abs(r - u.R) > 0.03 then u.R, a.Radius = r, r end
	if not u.I or math.abs(inner - u.I) > 0.03 then u.I, a.InnerRadius = inner, inner end
	if not u.T or math.abs(t - u.T) > 0.012 then u.T, a.Transparency = t, t end
	if not u.On then u.On, a.Visible = true, true end
end

-- Rings running out from pos (from r0 to r1 studs) on the ground: layers = { { Delay, Width (nil = a filled disc that
-- only shows while it leaves the centre), Color, T (transparency) } }. Fast out, easing at the edge, then a fade.
-- With LowFx only the first layer.
function Kit.Shockwave(pos: Vector3, r0: number, r1: number, layers, seconds: number, fade: number)
	local used = {}
	for i, L in ipairs(layers) do
		if i == 1 or not low then
			local a = Kit.Ring()
			if a then
				a.CFrame = Kit.Flat(pos, pos.Y + 0.28 + i * 0.03)
				a.Color3 = L.Color
				table.insert(used, { A = a, L = L })
			end
		end
	end
	if #used == 0 then
		return
	end
	local t0 = Kit.Clock()
	local total = seconds + fade
	Kit.Anim(function(now)
		local t = now - t0
		local over = true
		for _, u in ipairs(used) do
			local L, h = u.L, u.A
			local lt = t - (L.Delay or 0)
			if lt < total then
				over = false
			end
			if lt < 0 or lt >= total then
				if u.On then u.On, h.Visible = false, false end
			else
				local k = math.min(lt / seconds, 1)
				local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 2.2)
				local f = math.clamp((lt - seconds) / math.max(fade, 1e-3), 0, 1)
				draw(u, h, math.max(r, 0.05), L.Width and math.max(0, r - L.Width * (1 - 0.45 * k)) or 0,
					L.Width and (L.T + (1 - L.T) * f) or math.min(1, L.T + (1 - L.T) * k * 1.6))
			end
		end
		if over then
			for _, u in ipairs(used) do
				Kit.FreeRing(u.A)
			end
		end
		return over
	end)
end

-- A flat disc left on the ground (a splat, a scorch): spreads out over 0.12 s, stays, fades over the last 40%.
function Kit.Disc(pos: Vector3, radius: number, color: Color3, transparency: number, seconds: number)
	local a = Kit.Ring()
	if not a then
		return
	end
	a.Color3 = color
	a.Height = 0.12
	a.CFrame = Kit.Flat(pos, pos.Y + 0.1 + math.random() * 0.04)
	local t0, u = Kit.Clock(), {}
	Kit.Anim(function(now)
		local t = now - t0
		if t >= seconds then
			Kit.FreeRing(a)
			return true
		end
		local k = math.min(t / 0.12, 1)
		draw(u, a, radius * (0.35 + 0.65 * (1 - (1 - k) ^ 3)), 0,
			transparency + (1 - transparency) * math.clamp((t - seconds * 0.6) / (seconds * 0.4), 0, 1))
		return false
	end)
end

---------------------------------------------------------------- chunks (thrown parts)
local chunkPool = { Block = {}, Ball = {} }
local chunks = {}
local bulkParts, bulkCFs = {}, {}
local GRAVITY = 72

-- Throws n chunks from pos. o = { Speed, Color, Material, Size (studs), Shape "Block" / "Ball", Ground (y; default
-- pos.Y), Up (vertical share, default 0.9), Life (s), Spread (studs from pos), OnLand = fn(position) once a chunk lands
-- (goo splats), Transparency (start) }.
function Kit.Chunks(pos: Vector3, n: number, o)
	o = o or {}
	local max = low and Cfg.Budget.LowChunks or Cfg.Budget.Chunks
	if low then
		n = math.floor(n * 0.5)
	end
	local shape = o.Shape == "Ball" and "Ball" or "Block"
	local speed = o.Speed or 20
	local size = o.Size or 0.8
	local ground = o.Ground or pos.Y
	local t0 = Kit.Clock()
	for _ = 1, n do
		if #chunks >= max then
			return
		end
		local pool = chunkPool[shape]
		local p = table.remove(pool)
		if not p then
			p = Kit.Part(Vector3.one, WHITE, Enum.Material.SmoothPlastic, shape == "Ball" and Enum.PartType.Ball or nil)
			p.Name = "Chunk"
		end
		local s = size * (0.6 + math.random() * 0.7)
		p.Size = shape == "Ball" and Vector3.new(s, s, s) or Vector3.new(s, s * (0.6 + math.random() * 0.5), s * (0.7 + math.random() * 0.6))
		p.Color = o.Color or Color3.fromRGB(120, 100, 80)
		p.Material = o.Material or Enum.Material.SmoothPlastic
		p.Transparency = o.Transparency or 0
		local a = math.random() * math.pi * 2
		local flat = Vector3.new(math.cos(a), 0, math.sin(a))
		local start = pos + flat * (o.Spread or 0) * math.random()
		local up = (o.Up or 0.9) * (0.7 + math.random() * 0.5)
		local v = flat * speed * (0.45 + math.random() * 0.55) + Vector3.new(0, speed * up, 0)
		table.insert(chunks, {
			P = p, Pos = start, V = v, Ground = ground, Half = s * 0.4, T0 = t0, Life = (o.Life or 1.1) * (0.8 + math.random() * 0.4),
			Rot = CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
			Bounce = 1, OnLand = o.OnLand, T = p.Transparency, Shape = shape,
		})
	end
end

chunkStep = function(now: number, dt: number)
	if #chunks == 0 then
		return
	end
	dt = math.min(dt, 1 / 20)
	table.clear(bulkParts)
	table.clear(bulkCFs)
	local i = 1
	while i <= #chunks do
		local c = chunks[i]
		local age = now - c.T0
		if age >= c.Life or not c.P.Parent then
			c.P.CFrame = FAR
			c.P.Transparency = 0
			table.insert(chunkPool[c.Shape], c.P)
			chunks[i] = chunks[#chunks]
			chunks[#chunks] = nil
		else
			if not c.Rest then
				c.V -= Vector3.new(0, GRAVITY * dt, 0)
				c.Pos += c.V * dt
				c.Rot = c.Rot * CFrame.Angles(c.Spin.X * dt, c.Spin.Y * dt, c.Spin.Z * dt)
				local floor = c.Ground + c.Half
				if c.Pos.Y <= floor and c.V.Y < 0 then
					c.Pos = Vector3.new(c.Pos.X, floor, c.Pos.Z)
					if c.OnLand then
						local f = c.OnLand
						c.OnLand = nil
						pcall(f, c.Pos)
					end
					if c.Bounce > 0 then
						c.Bounce -= 1
						c.V = Vector3.new(c.V.X * 0.45, -c.V.Y * 0.3, c.V.Z * 0.45)
						c.Spin *= 0.5
					else
						c.Rest = true
					end
				end
			end
			local fadeFrom = c.Life * 0.7
			if age > fadeFrom then
				local step = math.floor(8 * (age - fadeFrom) / (c.Life - fadeFrom)) / 8 -- (written eight times, not in every frame)
				if step ~= c.Faded then
					c.Faded = step
					c.P.Transparency = c.T + (1 - c.T) * step
				end
			end
			if not c.Put then -- (what lies still isn't moved again)
				c.Put = c.Rest
				table.insert(bulkParts, c.P)
				table.insert(bulkCFs, CFrame.new(c.Pos) * c.Rot)
			end
			i += 1
		end
	end
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Dirt / rock chunks in the current world's ground (Data.MonsterFx.World Dirt, DirtMaterial).
function Kit.Dirt(pos: Vector3, n: number, speed: number, size: number?)
	local w = Kit.World()
	Kit.Chunks(pos, n, { Speed = speed, Color = w.Dirt, Material = Kit.Material(w.DirtMaterial), Size = size or 0.9, Ground = pos.Y })
end

---------------------------------------------------------------- "+" pops
local plusPool, plusCount = {}, 0
local plusLive = {}

local function bar(parent, w, h, color: Color3, z: number)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.35, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function plusGui()
	local p = table.remove(plusPool)
	if p then
		return p
	end
	if plusCount >= (Cfg.Budget.Pops or 32) then
		return nil
	end
	plusCount += 1
	local g = Instance.new("BillboardGui")
	g.Name = "Plus"
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Size = UDim2.fromScale(1.4, 1.4)
	g.Enabled = false
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = g
	local scale = Instance.new("UIScale")
	scale.Parent = root
	-- an ink plus behind a coloured one: a chunky outline with no lines where the bars cross
	local o1 = bar(root, 1, 0.44, INK, 1)
	local o2 = bar(root, 0.44, 1, INK, 1)
	local c1 = bar(root, 0.84, 0.28, WHITE, 2)
	local c2 = bar(root, 0.28, 0.84, WHITE, 2)
	for _, f in ipairs({ c1, c2 }) do
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
		gr.Parent = f
	end
	g.Parent = Kit.Folder()
	return { Gui = g, Root = root, Scale = scale, Ink = { o1, o2 }, Fill = { c1, c2 } }
end

local function plusStep(now)
	for i = #plusLive, 1, -1 do
		local p = plusLive[i]
		local t = math.max(now - p.T0, 0)
		if t >= p.Seconds then
			p.Gui.Enabled = false
			table.insert(plusPool, p)
			table.remove(plusLive, i)
		else
			local k = t / p.Seconds
			p.Scale.Scale = backOut(math.min(t / 0.18, 1)) * (1 - 0.25 * k)
			p.Gui.StudsOffsetWorldSpace = p.Pos + Vector3.new(0, p.Rise * (1 - (1 - k) ^ 2), 0)
			local f = math.clamp((k - 0.62) / 0.38, 0, 1)
			for _, b in ipairs(p.Ink) do
				b.BackgroundTransparency = f
			end
			for _, b in ipairs(p.Fill) do
				b.BackgroundTransparency = f
			end
		end
	end
	return #plusLive == 0
end
local plusRunning = false

-- A green (or any colour) "+" that pops in over pos and rises (heals). delay: seconds before it shows.
function Kit.Plus(pos: Vector3, color: Color3, ink: Color3?, size: number, rise: number, seconds: number, delay: number?)
	local p = plusGui()
	if not p then
		return
	end
	p.Gui.Adornee = Kit.Anchor()
	p.Gui.Size = UDim2.fromScale(size, size)
	for _, b in ipairs(p.Fill) do
		b.BackgroundColor3 = color
		b.BackgroundTransparency = 0
	end
	for _, b in ipairs(p.Ink) do
		b.BackgroundColor3 = ink or INK
		b.BackgroundTransparency = 0
	end
	p.Pos, p.Rise, p.Seconds, p.T0 = pos, rise, seconds, Kit.Clock() + (delay or 0)
	p.Scale.Scale = 0
	p.Gui.StudsOffsetWorldSpace = pos
	p.Gui.Enabled = true
	table.insert(plusLive, p)
	if not plusRunning then
		plusRunning = true
		Kit.Anim(function(now)
			local done = plusStep(now)
			if done then
				plusRunning = false
			end
			return done
		end)
	end
end

---------------------------------------------------------------- glints (a 4-point star flash, e.g. a charging monster's eye)
local glintPool, glintCount = {}, 0
local function glintGui()
	local p = table.remove(glintPool)
	if p then
		return p
	end
	if glintCount >= 12 then
		return nil
	end
	glintCount += 1
	local g = Instance.new("BillboardGui")
	g.Name = "Glint"
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Size = UDim2.fromScale(2.4, 2.4)
	g.Enabled = false
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = g
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function beam(w, h)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(w, h)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = WHITE
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		local gr = Instance.new("UIGradient")
		gr.Rotation = w >= h and 0 or 90
		gr.Transparency = NumberSequence.new({ kp(0, 1), kp(0.5, 0), kp(1, 1) })
		gr.Parent = f
		f.Parent = root
		return f
	end
	local long = beam(1, 0.12)
	local tall = beam(0.12, 0.72)
	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	core.Size = UDim2.fromScale(0.26, 0.26)
	core.BorderSizePixel = 0
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0.5, 0)
	cc.Parent = core
	core.Parent = root
	g.Parent = Kit.Folder()
	return { Gui = g, Root = root, Scale = scale, Beams = { long, tall }, Core = core }
end

-- A glint on `adornee` (offset in world space), in color with a white-hot core, popping in and out over seconds.
function Kit.Glint(adornee: BasePart, offset: Vector3, color: Color3, core: Color3, size: number, seconds: number)
	local p = glintGui()
	if not p then
		return
	end
	p.Gui.Adornee = adornee
	p.Gui.StudsOffsetWorldSpace = offset
	p.Gui.Size = UDim2.fromScale(size, size)
	for _, b in ipairs(p.Beams) do
		b.BackgroundColor3 = color
		b.BackgroundTransparency = 0
	end
	p.Core.BackgroundColor3 = core
	p.Core.BackgroundTransparency = 0
	p.Scale.Scale = 0
	p.Root.Rotation = 0
	p.Gui.Enabled = true
	local t0 = Kit.Clock()
	Kit.Anim(function(now)
		local t = now - t0
		if t >= seconds or not adornee.Parent then
			p.Gui.Enabled = false
			p.Gui.Adornee = nil
			table.insert(glintPool, p)
			return true
		end
		local k = t / seconds
		-- snaps open past full size, holds, closes to a point while it turns a little
		local s = k < 0.25 and backOut(k / 0.25) * 1.15 or (k < 0.6 and 1.15 - 0.15 * (k - 0.25) / 0.35 or (1 - (k - 0.6) / 0.4))
		p.Scale.Scale = math.max(s, 0)
		p.Root.Rotation = 25 * k
		return false
	end)
end

return Kit
