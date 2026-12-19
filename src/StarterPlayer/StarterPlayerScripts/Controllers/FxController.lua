-- FxController: draws turret shots sent by the server on the TurretFx unreliable remote:
--   (fromPos, toPositions, projectile, color, splash)
-- Everything is client-only, pooled and capped (tunables in Shared.Data.Fx):
--  * travelling projectiles (bullets with short trails, wooden arrows with trails, arcing
--    cannonballs with smoke, rockets with fire + smoke, frost shards with sparkle trails),
--    moved together with workspace:BulkMoveTo; flight time 0.08-0.25 s so they land about
--    when the server's instant damage shows,
--  * lasers / beams as fading Beam objects, lightning as jagged Beam chains that re-jag once,
--  * hit sparks in the shot color, splash / mine explosions (flash, ground ring, debris, smoke),
--  * muzzle flash (pop ball + brief PointLight + sparks) (recoil lives in TurretAimController),
--  * melee slash arcs.
-- Effects whose start and end are farther than Fx.CullDistance from the camera are skipped.
-- Camera shakes for explosions near the camera go through CameraShakeController.

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(RS.Shared.Data.Fx)
local CameraShake = require(script.Parent.CameraShakeController)
-- Hit-stop: shot/impact animations run on HitStopController's visual clock (slows during a hit-stop).
local HitStop = require(script.Parent.HitStopController)
local clock = HitStop.Clock

local FxController = {}

local FAR = CFrame.new(0, -10000, 0)
local WHITE = Color3.new(1, 1, 1)
local FIRE = Color3.fromRGB(255, 140, 40)
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"

local folder

------------------------------------------------------------------ helpers
local function basePart(size: Vector3, color: Color3?, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color or WHITE
	p.Material = material or Enum.Material.Neon
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = FAR
	p.Parent = folder
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function emitAt(e, pos: Vector3, n: number)
	if e and n > 0 then
		e.Parent.CFrame = CFrame.new(pos)
		e:Emit(n)
	end
end

local function randVec()
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
end

local function visible(a: Vector3, b: Vector3?)
	local cam = workspace.CurrentCamera
	if not cam then
		return false
	end
	local c = cam.CFrame.Position
	local r = Fx.CullDistance
	return (c - a).Magnitude <= r or (b ~= nil and (c - b).Magnitude <= r)
end

------------------------------------------------------------------ animations
-- { T0, Dur, Step(alpha, elapsed), Done() }
local anims = {}
local function animate(dur: number, step, done)
	table.insert(anims, { T0 = clock(), Dur = dur, Step = step, Done = done })
end

------------------------------------------------------------------ shared emitters
local smokeEmitter, debrisEmitter, frostEmitter
local function buildSharedEmitters()
	local function holder()
		local p = basePart(Vector3.new(0.2, 0.2, 0.2))
		p.Transparency = 1
		return p
	end
	smokeEmitter = emitter(holder(), {
		Texture = SMOKE_TEX, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180), Drag = 5, Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.35, 1),
		Color = ColorSequence.new(Color3.fromRGB(170, 165, 160)), LightInfluence = 0.6,
	})
	debrisEmitter = emitter(holder(), {
		Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 26),
		SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -70, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300),
		Size = NumberSequence.new(0.45, 0.3), Transparency = NumberSequence.new(0, 0.6),
		Color = ColorSequence.new(Fx.Splash.DebrisColor), LightInfluence = 1,
		Texture = "rbxasset://textures/particles/explosion01_core_main.dds",
	})
	frostEmitter = emitter(holder(), {
		Texture = SPARK_TEX, Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(180, 180), Drag = 4, Acceleration = Vector3.new(0, -20, 0),
		Size = NumberSequence.new(0.6, 0), Color = ColorSequence.new(Color3.fromRGB(200, 240, 255)),
		LightEmission = 1, LightInfluence = 0,
	})
end

-- One spark emitter per shot color (LRU, capped): particles read the emitter's current Color,
-- so different colors need different emitters.
local sparkCache, sparkOrder = {}, {}
local function sparkEmitter(color: Color3)
	local key = color:ToHex()
	local e = sparkCache[key]
	if e then
		return e
	end
	if #sparkOrder >= Fx.MaxEmitterColors then
		local oldKey = table.remove(sparkOrder, 1)
		e = sparkCache[oldKey]
		sparkCache[oldKey] = nil
	else
		local p = basePart(Vector3.new(0.2, 0.2, 0.2))
		p.Transparency = 1
		local h = Fx.Hit
		e = emitter(p, {
			Texture = SPARK_TEX, Lifetime = h.SparkLifetime, Speed = h.SparkSpeed,
			SpreadAngle = Vector2.new(180, 180), Drag = 6, Acceleration = Vector3.new(0, -25, 0),
			Size = NumberSequence.new(h.SparkSize, 0), LightEmission = 1, LightInfluence = 0,
		})
	end
	e.Color = ColorSequence.new(WHITE:Lerp(color, 0.35), color)
	sparkCache[key] = e
	table.insert(sparkOrder, key)
	return e
end

------------------------------------------------------------------ beams
local beamPool, beamLive = {}, 0
local function acquireBeam()
	if beamLive >= Fx.MaxBeams then
		return nil
	end
	beamLive += 1
	local b = table.remove(beamPool)
	if not b then
		local a0 = Instance.new("Attachment")
		a0.Name = "FxBeam0"
		a0.Parent = workspace.Terrain
		local a1 = Instance.new("Attachment")
		a1.Name = "FxBeam1"
		a1.Parent = workspace.Terrain
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Segments = 1
		beam.Enabled = false
		beam.Parent = folder
		b = { Beam = beam, A0 = a0, A1 = a1 }
	end
	return b
end

local function releaseBeam(b)
	b.Beam.Enabled = false
	beamLive -= 1
	table.insert(beamPool, b)
end

local function setBeam(b, p0: Vector3, p1: Vector3, width: number, color: Color3, transp: number)
	b.A0.WorldPosition = p0
	b.A1.WorldPosition = p1
	b.Beam.Width0 = width
	b.Beam.Width1 = width
	b.Beam.Color = ColorSequence.new(color)
	b.Beam.Transparency = NumberSequence.new(transp)
	b.Beam.Enabled = true
end

-- Fades a set of beams out over dur, then frees them.
local function fadeBeams(list, dur: number, width: number, t0: number)
	animate(dur, function(a)
		local tr = NumberSequence.new(t0 + (1 - t0) * a)
		local w = width * (1 - 0.7 * a)
		for _, b in ipairs(list) do
			b.Beam.Transparency = tr
			b.Beam.Width0 = w
			b.Beam.Width1 = w
		end
	end, function()
		for _, b in ipairs(list) do
			releaseBeam(b)
		end
	end)
end

------------------------------------------------------------------ splash / impacts
local splashLive = 0
local ringPool, ballPool = {}, {}
local function splash(pos: Vector3, radius: number, color: Color3)
	local c = Fx.Splash
	radius = math.max(radius, 1)
	emitAt(sparkEmitter(color), pos, 12)
	if splashLive >= Fx.MaxSplashes then
		return
	end
	splashLive += 1
	local ball = table.remove(ballPool) or basePart(Vector3.one, WHITE, nil, Enum.PartType.Ball)
	local ring = table.remove(ringPool) or basePart(Vector3.one, WHITE, nil, Enum.PartType.Cylinder)
	ball.Color = color:Lerp(WHITE, 0.35)
	ring.Color = color
	local d = radius * 2
	ball.Size = Vector3.one
	ball.CFrame = CFrame.new(pos)
	ring.Size = Vector3.new(c.RingThickness, 2, 2)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	emitAt(debrisEmitter, pos, c.Debris)
	emitAt(smokeEmitter, pos, c.Smoke)
	animate(math.max(c.FlashTime, c.RingTime), function(_, el)
		local fa = math.min(el / c.FlashTime, 1)
		local s = 1 + (d - 1) * (1 - (1 - fa) ^ 3)
		ball.Size = Vector3.new(s, s, s)
		ball.Transparency = 0.3 + 0.7 * fa
		local ra = math.min(el / c.RingTime, 1)
		local rs = 2 + (d * 1.15 - 2) * (1 - (1 - ra) ^ 2)
		ring.Size = Vector3.new(c.RingThickness, rs, rs)
		ring.Transparency = 0.15 + 0.85 * ra
	end, function()
		ball.CFrame = FAR
		ring.CFrame = FAR
		table.insert(ballPool, ball)
		table.insert(ringPool, ring)
		splashLive -= 1
	end)
	CameraShake.ShakeAt(pos, c.ShakeIntensity * math.clamp(radius / 10, 0.5, 2), c.ShakeDuration, c.ShakeRadius)
end

local function impact(kind: string, pos: Vector3, color: Color3, splashR: number)
	if splashR > 0 then
		splash(pos, splashR, kind == "Rocket" and FIRE:Lerp(color, 0.4) or color)
		return
	end
	local st = Fx.Projectiles[kind]
	emitAt(sparkEmitter(kind == "Arrow" and WHITE or color), pos, st and st.Spark or 6)
	if kind == "Frost" then
		emitAt(frostEmitter, pos, 10)
	elseif kind == "Cannonball" or kind == "Rocket" then
		emitAt(smokeEmitter, pos, 4)
		CameraShake.ShakeAt(pos, 0.25, 0.2, 40)
	end
end

------------------------------------------------------------------ projectiles
local projPool = {} -- kind -> { rec }
local projectiles = {}

local function buildProjectile(kind: string)
	local st = Fx.Projectiles[kind]
	local p = basePart(st.Size, st.Color or WHITE, Enum.Material[st.Material], Enum.PartType[st.Shape])
	local rec = { Part = p, Kind = kind }
	if st.Trail then
		local w = st.Trail.Width
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, w / 2, 0)
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -w / 2, 0)
		a1.Parent = p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = st.Trail.Lifetime
		t.LightEmission = 1
		t.LightInfluence = 0
		t.FaceCamera = true
		t.Transparency = NumberSequence.new(0.15, 1)
		t.WidthScale = NumberSequence.new(1, 0.2)
		t.Enabled = false
		t.Parent = p
		rec.Trail = t
	end
	if st.Smoke then
		rec.Smoke = emitter(p, {
			Texture = SMOKE_TEX, Rate = st.Smoke, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(20, 20), Size = NumberSequence.new(0.6, 1.8), Transparency = NumberSequence.new(0.4, 1),
			Color = ColorSequence.new(Color3.fromRGB(200, 200, 200)), EmissionDirection = Enum.NormalId.Back, LightInfluence = 0.5,
		})
	end
	if st.Fire then
		rec.Fire = emitter(p, {
			Texture = FIRE_TEX, Rate = st.Fire, Lifetime = NumberRange.new(0.08, 0.16), Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(10, 10), Size = NumberSequence.new(0.8, 0.1), Transparency = NumberSequence.new(0.1, 1),
			Color = ColorSequence.new(Color3.fromRGB(255, 230, 130), Color3.fromRGB(255, 90, 30)),
			EmissionDirection = Enum.NormalId.Back, LightEmission = 1, LightInfluence = 0,
		})
	end
	if st.Frosty then
		rec.Frost = emitter(p, {
			Texture = SPARK_TEX, Rate = 40, Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.4, 0),
			Color = ColorSequence.new(Color3.fromRGB(215, 245, 255)), LightEmission = 1, LightInfluence = 0,
		})
	end
	return rec
end

local function setEmitting(rec, on: boolean)
	if rec.Smoke then rec.Smoke.Enabled = on end
	if rec.Fire then rec.Fire.Enabled = on end
	if rec.Frost then rec.Frost.Enabled = on end
end

local function releaseProjectile(rec)
	if rec.Trail then
		rec.Trail.Enabled = false
	end
	setEmitting(rec, false)
	rec.Part.CFrame = FAR
	local pool = projPool[rec.Kind]
	if not pool then
		pool = {}
		projPool[rec.Kind] = pool
	end
	table.insert(pool, rec)
end

local function launch(from: Vector3, to: Vector3, kind: string, color: Color3, splashR: number, lob: boolean?)
	if not Fx.Projectiles[kind] then
		kind = "Bullet"
	end
	if #projectiles >= Fx.MaxProjectiles then
		impact(kind, to, color, splashR)
		return
	end
	local st = Fx.Projectiles[kind]
	local pool = projPool[kind]
	local rec = (pool and table.remove(pool)) or buildProjectile(kind)
	local p = rec.Part
	if not st.Color then
		p.Color = kind == "Frost" and color:Lerp(WHITE, 0.4) or color
	end
	local dist = (to - from).Magnitude
	local arc = lob and Fx.Lob or st -- a lobbing turret's shell flies high over walls (Fx.Lob, D38)
	local dur = math.clamp(dist / st.Speed, arc.MinTime or st.MinTime, arc.MaxTime or st.MaxTime)
	p.CFrame = dist > 0.05 and CFrame.lookAt(from, to) or CFrame.new(from)
	if rec.Trail then
		rec.Trail.Color = ColorSequence.new(st.Trail.White and WHITE or color)
		rec.Trail:Clear()
		rec.Trail.Enabled = true
	end
	setEmitting(rec, true)
	table.insert(projectiles, {
		Rec = rec, From = from, To = to, T0 = clock(), Dur = dur,
		ArcH = (arc.Arc or 0) * dist, Kind = kind, Color = color, Splash = splashR,
	})
end

local bulkParts, bulkCFs = {}, {}
local function arcPos(s, a: number)
	return s.From:Lerp(s.To, a) + Vector3.new(0, s.ArcH * 4 * a * (1 - a), 0)
end

local function updateProjectiles(now: number)
	table.clear(bulkParts)
	table.clear(bulkCFs)
	local i = 1
	while i <= #projectiles do
		local s = projectiles[i]
		local a = (now - s.T0) / s.Dur
		if a >= 1 then
			projectiles[i] = projectiles[#projectiles]
			projectiles[#projectiles] = nil
			releaseProjectile(s.Rec)
			impact(s.Kind, s.To, s.Color, s.Splash)
		else
			local pos = arcPos(s, a)
			local ahead = arcPos(s, math.min(a + 0.05, 1))
			local cf = (ahead - pos).Magnitude > 1e-3 and CFrame.lookAt(pos, ahead) or CFrame.new(pos)
			table.insert(bulkParts, s.Rec.Part)
			table.insert(bulkCFs, cf)
			i += 1
		end
	end
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

------------------------------------------------------------------ lasers, lightning, slash
local function laser(from: Vector3, targets, kind: string, color: Color3, splashR: number)
	local cfg = Fx.Beams[kind] or Fx.Beams.Laser
	local list = {}
	for _, to in ipairs(targets) do
		if typeof(to) == "Vector3" then
			local outer = acquireBeam()
			if outer then
				setBeam(outer, from, to, cfg.Width, color, 0.25)
				table.insert(list, outer)
			end
			local core = acquireBeam()
			if core then
				setBeam(core, from, to, cfg.Width * 0.35, WHITE, 0.05)
				table.insert(list, core)
			end
			impact(kind, to, color, splashR)
		end
	end
	if #list > 0 then
		fadeBeams(list, cfg.Time, cfg.Width, 0.1)
	end
end

-- Pierce: targets = { target, end of the line, other enemies cut }. Lasers draw a thick line muzzle -> target -> end;
-- bolts (Arrow) fly the whole line. The target blasts when splashR > 0 (Sniper).
local function pierce(from: Vector3, targets, kind: string, color: Color3, splashR: number, width: number)
	local cfg = Fx.Beams.Pierce
	local tgt, stop = targets[1], targets[2]
	if typeof(tgt) ~= "Vector3" or typeof(stop) ~= "Vector3" then return end
	if kind == "Arrow" or Fx.Projectiles[kind] and kind ~= "Laser" and kind ~= "Beam" then
		launch(from, stop, kind, color, 0)
	else
		local w = math.max(cfg.MinWidth, (width or 2) * cfg.WidthMult)
		local list = {}
		for _, seg in ipairs({ { from, tgt }, { tgt, stop } }) do
			local outer = acquireBeam()
			if outer then
				setBeam(outer, seg[1], seg[2], w, color, 0.15)
				table.insert(list, outer)
			end
			local core = acquireBeam()
			if core then
				setBeam(core, seg[1], seg[2], w * 0.4, WHITE, 0)
				table.insert(list, core)
			end
		end
		if #list > 0 then fadeBeams(list, cfg.Time, w, 0.05) end
	end
	if splashR > 0 then
		splash(tgt, splashR, color)
	else
		emitAt(sparkEmitter(color), tgt, cfg.Sparks)
	end
	for i = 3, #targets do
		if typeof(targets[i]) == "Vector3" then emitAt(sparkEmitter(color), targets[i], cfg.Sparks) end
	end
end

-- Aura: short beams to the nearest few enemies every shot, and a ring sweeping out to the range now and then
local pulseAt = {} -- [turret position key] = last pulse time
local pulsePool = {}
local function aura(from: Vector3, targets, color: Color3, radius: number)
	local cfg = Fx.Beams.Aura
	local list = {}
	local low = from.Y
	for i, to in ipairs(targets) do
		if typeof(to) == "Vector3" then
			low = math.min(low, to.Y)
			if i <= cfg.Beams then
				local b = acquireBeam()
				if b then
					setBeam(b, from, to, cfg.Width, color, 0.1)
					table.insert(list, b)
				end
				emitAt(sparkEmitter(color), to, 3)
			end
		end
	end
	if #list > 0 then fadeBeams(list, cfg.Time, cfg.Width, 0.1) end
	local key = math.floor(from.X) .. "," .. math.floor(from.Z)
	local now = os.clock()
	if radius > 1 and now - (pulseAt[key] or 0) >= cfg.PulseEvery then
		pulseAt[key] = now
		local ring = table.remove(pulsePool) or basePart(Vector3.one, WHITE, nil, Enum.PartType.Cylinder)
		ring.Color = color
		local center = Vector3.new(from.X, low - 1.2, from.Z)
		ring.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
		local d = radius * 2
		animate(cfg.PulseTime, function(a)
			local rs = 2 + (d - 2) * (1 - (1 - a) ^ 2)
			ring.Size = Vector3.new(cfg.PulseThickness, rs, rs)
			ring.Transparency = 0.35 + 0.65 * a
		end, function()
			ring.CFrame = FAR
			table.insert(pulsePool, ring)
		end)
	end
end

local function lightning(from: Vector3, targets, color: Color3)
	local cfg = Fx.Beams.Lightning
	local chain = {}
	local prev = from
	for _, to in ipairs(targets) do
		if typeof(to) == "Vector3" then
			table.insert(chain, { prev, to })
			prev = to
		end
	end
	if #chain == 0 then
		return
	end
	local beams = {}
	local glow = color:Lerp(WHITE, 0.45)
	local function jag()
		local k = 0
		for _, seg in ipairs(chain) do
			local a, b = seg[1], seg[2]
			local last = a
			for i = 1, cfg.Segments do
				local pt = a:Lerp(b, i / cfg.Segments)
				if i < cfg.Segments then
					pt += randVec() * cfg.Jitter
				end
				k += 1
				if beams[k] == nil then
					beams[k] = acquireBeam() or false
				end
				local bm = beams[k]
				if bm then
					setBeam(bm, last, pt, cfg.Width, glow, 0)
				end
				last = pt
			end
		end
	end
	jag()
	for _, seg in ipairs(chain) do
		emitAt(sparkEmitter(color), seg[2], 6)
	end
	local live = {}
	for _, b in ipairs(beams) do
		if b then
			table.insert(live, b)
		end
	end
	local rejagged = false
	animate(cfg.Time, function(a, el)
		if not rejagged and el >= cfg.Rejag then
			rejagged = true
			jag()
		end
		local tr = NumberSequence.new(a * a)
		for _, b in ipairs(live) do
			b.Beam.Transparency = tr
		end
	end, function()
		for _, b in ipairs(live) do
			releaseBeam(b)
		end
	end)
end

------------------------------------------------------------------ muzzle flash + recoil
local flashPool = {}
local lightsLive = 0
local function muzzleFlash(pos: Vector3, color: Color3)
	local c = Fx.Muzzle
	local rec = table.remove(flashPool)
	if not rec then
		local p = basePart(Vector3.one * c.Size, WHITE, nil, Enum.PartType.Ball)
		local l = Instance.new("PointLight")
		l.Enabled = false
		l.Shadows = false
		l.Parent = p
		rec = { Part = p, Light = l }
	end
	local p = rec.Part
	p.Color = color:Lerp(WHITE, 0.5)
	p.Transparency = 0
	p.Size = Vector3.one * c.Size
	p.CFrame = CFrame.new(pos)
	local lit = false
	if lightsLive < Fx.MaxLights then
		lightsLive += 1
		lit = true
		rec.Light.Color = color
		rec.Light.Range = c.LightRange
		rec.Light.Brightness = c.LightBrightness
		rec.Light.Enabled = true
	end
	emitAt(sparkEmitter(color), pos, c.Sparks)
	animate(c.Time, function(a)
		local s = c.Size + (c.GrowTo - c.Size) * a
		p.Size = Vector3.new(s, s, s)
		p.Transparency = a
	end, function()
		p.CFrame = FAR
		if lit then
			rec.Light.Enabled = false
			lightsLive -= 1
		end
		table.insert(flashPool, rec)
	end)
end

------------------------------------------------------------------ remote handler
local function onFx(from, targets, projectile, color, splashR, mode, width)
	if typeof(from) ~= "Vector3" or type(targets) ~= "table" then
		return
	end
	color = typeof(color) == "Color3" and color or Color3.new(1, 1, 0.6)
	splashR = tonumber(splashR) or 0
	projectile = tostring(projectile)
	local first = typeof(targets[1]) == "Vector3" and targets[1] or nil
	if not visible(from, first) then
		return
	end

	if projectile == "Mine" then
		if first then
			splash(first, splashR > 0 and splashR or 6, color)
		end
		return
	elseif mode == "Pierce" then
		pierce(from, targets, projectile, color, splashR, tonumber(width))
	elseif mode == "Aura" then
		aura(from, targets, color, splashR)
	elseif mode == "Spill" then
		-- the shot ricochets: from the muzzle to the first, then from each enemy to the next
		local prev = from
		for _, to in ipairs(targets) do
			if typeof(to) == "Vector3" then
				if projectile == "Laser" or projectile == "Beam" or projectile == "Lightning" then
					laser(prev, { to }, projectile == "Lightning" and "Laser" or projectile, color, 0)
				else
					launch(prev, to, projectile, color, 0)
				end
				prev = to
			end
		end
	elseif projectile == "Lightning" then
		lightning(from, targets, color)
	elseif projectile == "Laser" or projectile == "Beam" then
		laser(from, targets, projectile, color, splashR)
	else
		local lob = mode == "Lob" and Fx.Lob ~= nil -- (a Mortar: the shell arcs over walls)
		for _, to in ipairs(targets) do
			if typeof(to) == "Vector3" then
				launch(from, to, projectile, color, splashR, lob)
			end
		end
	end
	if visible(from) then
		muzzleFlash(from, color)
		-- turret recoil (barrel kick + head shake) is drawn by TurretAimController
	end
end

------------------------------------------------------------------ public API (other controllers)
-- FxController.Play(from, targets, projectile, color, splash): same as a TurretFx packet.
FxController.Play = function(...)
	if folder then
		onFx(...)
	end
end
FxController.Splash = function(pos, radius, color)
	if folder and typeof(pos) == "Vector3" then
		splash(pos, radius or 6, color or FIRE)
	end
end
FxController.Sparks = function(pos, color, n)
	if folder and typeof(pos) == "Vector3" then
		emitAt(sparkEmitter(color or WHITE), pos, n or 8)
	end
end

function FxController:Start()
	folder = workspace:FindFirstChild("ClientFx")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "ClientFx"
		folder.Parent = workspace
	end
	buildSharedEmitters()
	RunService.RenderStepped:Connect(function()
		local now = clock()
		updateProjectiles(now)
		local i = 1
		while i <= #anims do
			local an = anims[i]
			local el = now - an.T0
			if el >= an.Dur then
				anims[i] = anims[#anims]
				anims[#anims] = nil
				pcall(an.Step, 1, an.Dur)
				if an.Done then
					local ok, err = pcall(an.Done)
					if not ok then
						warn("[FxController] " .. tostring(err))
					end
				end
			else
				local ok, err = pcall(an.Step, el / an.Dur, el)
				if not ok then
					warn("[FxController] " .. tostring(err))
					an.T0 = -math.huge -- finish it next frame
				end
				i += 1
			end
		end
	end)
	RS:WaitForChild("Remotes"):WaitForChild("TurretFx").OnClientEvent:Connect(onFx)
end

return FxController
