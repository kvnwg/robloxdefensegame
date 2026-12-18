-- MonsterFx Shots: what a ranged monster's shot looks like (Remotes.MonsterFx "Shot": F from, T to, J kind, D travel
-- seconds, S splash). One look per kind (Data.MonsterFx.Shots): a pooled part with its ribbon trail and particles,
-- flown on an arc over exactly the server's travel time and moved together with BulkMoveTo, then the hit burst where
-- it lands (a splat, a scorch, shards, sparks). A shot with a splash (a boss volley) is lobbed higher and lands with
-- the "Mine" explosion (FxController.Splash) in its colour. Shots whose ends are both far from the camera are skipped;
-- past the budget a shot lands at once.
local Kit = require(script.Parent.Kit)
local FxController = require(script.Parent.Parent.FxController)

local Shots = {}

local CFG = Kit.Cfg.Shots
local WHITE = Kit.WHITE
local pools = {} -- kind -> { rec }
local live = {}
local bulkParts, bulkCFs = {}, {}

local function colorOf(st): Color3
	local _, worldId = Kit.World()
	return (st.WorldColor and worldId and st.WorldColor[worldId]) or st.Color or WHITE
end

local function particles(parent: BasePart, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function build(kind: string, st)
	local p = Kit.Part(st.Size, st.Color, Kit.Material(st.Material), st.Shape == "Ball" and Enum.PartType.Ball or nil)
	p.Name = "Shot_" .. kind
	local rec = { Part = p, Kind = kind, Emitters = {} }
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
		t.Lifetime = st.Trail.Life
		t.LightEmission = st.Material == "Neon" and 1 or 0.4
		t.LightInfluence = st.Material == "Neon" and 0 or 0.6
		t.FaceCamera = true
		t.Transparency = NumberSequence.new(0.2, 1)
		t.WidthScale = NumberSequence.new(1, 0.15)
		t.Enabled = false
		t.Parent = p
		rec.Trail = t
	end
	if st.Drip then -- goo drops falling off a glob
		table.insert(rec.Emitters, particles(p, {
			Texture = Kit.SMOKE_TEX, Rate = st.Drip, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -40, 0), Size = NumberSequence.new(0.38, 0.12),
			Transparency = NumberSequence.new(0.05, 0.5), LightInfluence = 1, Name = "Tint",
		}))
	end
	if st.Frost then
		table.insert(rec.Emitters, particles(p, {
			Texture = Kit.SPARK_TEX, Rate = st.Frost, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.45, 0), LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new(Color3.fromRGB(220, 246, 255)),
		}))
	end
	if st.Spores then
		table.insert(rec.Emitters, particles(p, {
			Texture = Kit.SPARK_TEX, Rate = st.Spores, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0), Size = NumberSequence.new(0.5, 0),
			LightEmission = 0.6, LightInfluence = 0.3, Color = ColorSequence.new(st.SporeColor or WHITE),
		}))
	end
	if st.Fire then
		table.insert(rec.Emitters, particles(p, {
			Texture = Kit.FIRE_TEX, Rate = st.Fire, Lifetime = NumberRange.new(0.12, 0.25), Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(25, 25), Size = NumberSequence.new(1.5, 0.2), Transparency = NumberSequence.new(0.05, 1),
			Color = ColorSequence.new(Color3.fromRGB(255, 236, 150), Color3.fromRGB(255, 90, 30)),
			EmissionDirection = Enum.NormalId.Back, LightEmission = 1, LightInfluence = 0, Rotation = NumberRange.new(0, 360),
		}))
	end
	if st.Smoke then
		table.insert(rec.Emitters, particles(p, {
			Texture = Kit.SMOKE_TEX, Rate = st.Smoke, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(20, 20), Size = NumberSequence.new(0.8, 2), Transparency = NumberSequence.new(0.45, 1),
			Color = ColorSequence.new(Color3.fromRGB(70, 60, 58)), EmissionDirection = Enum.NormalId.Back, LightInfluence = 0.5,
			Rotation = NumberRange.new(0, 360),
		}))
	end
	if st.Light then
		local l = Instance.new("PointLight")
		l.Range = 10
		l.Brightness = 2.2
		l.Color = st.Color
		l.Shadows = false
		l.Enabled = false
		l.Parent = p
		rec.Light = l
	end
	return rec
end

local function release(rec)
	if rec.Trail then
		rec.Trail.Enabled = false
	end
	for _, e in ipairs(rec.Emitters) do
		e.Enabled = false
	end
	if rec.Light then
		rec.Light.Enabled = false
	end
	rec.Part.CFrame = Kit.FAR
	local pool = pools[rec.Kind]
	if not pool then
		pool = {}
		pools[rec.Kind] = pool
	end
	table.insert(pool, rec)
end

-- where a shot lands (pos: the player it was aimed at, or the spot it hit on a structure): its burst and sound; splats
-- and scorches on the floor under it (the ground or a roof) when there is one close below; a lobbed boss shot lands
-- with the "Mine" explosion in its colour
local function impact(st, pos: Vector3, color: Color3, splash: number?)
	Kit.Sound(st.HitSound, pos)
	local fy = Kit.FloorY(pos, 7)
	local floor = fy and Vector3.new(pos.X, fy, pos.Z)
	if splash and splash > 0 then
		FxController.Splash((floor or pos) + Vector3.new(0, 0.8, 0), splash, color)
	end
	if not Kit.Visible(pos, 4) or not Kit.Burst() then
		return
	end
	local h = st.Hit or {}
	local ground = fy or (pos.Y - 6)
	if h.Goo then
		Kit.Chunks(pos + Vector3.new(0, 0.3, 0), math.ceil(h.Goo / 3), {
			Shape = "Ball", Speed = 14, Size = 0.42, Color = color, Ground = ground, Up = 0.8, Life = 0.7,
			OnLand = fy and function(p)
				Kit.Disc(p, 0.55 + math.random() * 0.35, color:Lerp(Color3.new(0, 0, 0), 0.12), 0.1, 1.2)
			end or nil,
		})
		Kit.Emit("Cloud", pos, 3, color:Lerp(WHITE, 0.3), 0.6)
	end
	if h.Splat and floor then
		Kit.Disc(floor, h.Splat, color:Lerp(Color3.new(0, 0, 0), 0.15), 0.08, h.SplatSeconds or 1.5)
	end
	if h.Dust then
		local w = Kit.World()
		Kit.Emit("Dust", pos, h.Dust, w.Dust, 0.5)
	end
	if h.Chunks then
		Kit.Chunks(pos, h.Chunks, { Speed = 12, Size = 0.5, Color = st.Color, Material = Kit.Material(st.Material), Ground = ground })
	end
	if h.Shards then
		Kit.Chunks(pos + Vector3.new(0, 0.4, 0), h.Shards, {
			Speed = 16, Size = 0.32, Color = h.Color or color, Material = Enum.Material.Ice, Ground = ground, Up = 0.9, Life = 0.8,
		})
		Kit.Emit("Spark", pos, 6, h.Color or color, 0.8)
	end
	if h.Cloud then
		Kit.Emit("Cloud", pos + Vector3.new(0, 0.6, 0), h.Cloud, h.CloudColor or color, 0.9)
	end
	if h.Fire then
		Kit.Emit("Fire", pos + Vector3.new(0, 0.4, 0), h.Fire, color, 0.9)
		Kit.Emit("Smoke", pos + Vector3.new(0, 0.8, 0), math.ceil(h.Fire / 3), Color3.fromRGB(60, 52, 50), 0.6)
	end
	if h.Scorch and floor then
		Kit.Disc(floor, h.Scorch, Color3.fromRGB(32, 24, 20), 0.3, h.ScorchSeconds or 2)
	end
	if h.Sparks then
		Kit.Emit("Spark", pos, h.Sparks, color, 1)
	end
end

-- ev = { F, T, J, D, S }
function Shots.Fire(ev)
	local from, to = ev.F, ev.T
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	local kind = (type(ev.J) == "string" and CFG[ev.J] and type(CFG[ev.J]) == "table" and CFG[ev.J].Size) and ev.J or "Glob"
	local st = CFG[kind]
	local splash = tonumber(ev.S)
	local dur = math.clamp(tonumber(ev.D) or 0.5, 0.05, 4)
	local radius = Kit.Cfg.EventRadius or 200
	if not Kit.Near(from, radius) and not Kit.Near(to, radius) then
		return
	end
	local color = colorOf(st)
	Kit.Sound(st.Launch, from)
	if #live >= (Kit.Low() and CFG.LowMax or CFG.Max) then
		task.delay(dur, impact, st, to, color, splash)
		return
	end
	local pool = pools[kind]
	local rec = (pool and table.remove(pool)) or build(kind, st)
	local p = rec.Part
	p.Color = color
	local dist = (to - from).Magnitude
	p.CFrame = dist > 0.05 and CFrame.lookAt(from, to) or CFrame.new(from)
	if rec.Trail then
		rec.Trail.Color = ColorSequence.new(st.Trail.White and WHITE or color:Lerp(WHITE, 0.25))
		rec.Trail:Clear()
		rec.Trail.Enabled = true
	end
	for _, e in ipairs(rec.Emitters) do
		if e.Name == "Tint" then
			e.Color = ColorSequence.new(color)
		end
		e.Enabled = true
	end
	if rec.Light then
		rec.Light.Color = color
		rec.Light.Enabled = not Kit.Low()
	end
	local arc = (splash and splash > 0) and CFG.BossArc or (st.Arc or 0)
	table.insert(live, {
		Rec = rec, St = st, Kind = kind, From = from, To = to, T0 = Kit.Clock(), Dur = dur,
		ArcH = arc * dist, Color = color, Splash = splash,
		Spin = st.Shape == "Ball" and 0 or nil,
	})
end

local function arcPos(s, a: number): Vector3
	return s.From:Lerp(s.To, a) + Vector3.new(0, s.ArcH * 4 * a * (1 - a), 0)
end

function Shots.Step(now: number)
	if #live == 0 then
		return
	end
	table.clear(bulkParts)
	table.clear(bulkCFs)
	local i = 1
	while i <= #live do
		local s = live[i]
		local a = (now - s.T0) / s.Dur
		if a >= 1 then
			live[i] = live[#live]
			live[#live] = nil
			release(s.Rec)
			impact(s.St, s.To, s.Color, s.Splash)
		else
			local pos = arcPos(s, a)
			local ahead = arcPos(s, math.min(a + 0.04, 1))
			local cf = (ahead - pos).Magnitude > 1e-3 and CFrame.lookAt(pos, ahead) or CFrame.new(pos)
			if s.Spin then -- balls tumble as they fly
				cf = cf * CFrame.Angles(now * 9, 0, 0)
			end
			table.insert(bulkParts, s.Rec.Part)
			table.insert(bulkCFs, cf)
			i += 1
		end
	end
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Shots
