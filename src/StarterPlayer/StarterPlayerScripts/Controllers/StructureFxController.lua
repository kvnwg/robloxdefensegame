-- StructureFxController: what structures with an effect look like doing it. The server (StructureEffectService) sets
-- the model attribute StructureFx = "<n>;<text>" (n counts up); Handlers[<the model's Kind attribute>] draws the text.
-- New kinds plug in with a handler of their own: Handlers.<Kind> = function(model, text, item) ... end.
--
-- Spikes (spiked rings; user request 2026-12-16 "u can add some structures that might damage them though, like a
-- large spiked ring"): text = the ring-local angles (degrees) of the monsters it just stabbed. Each gets a burst on the
-- spike nearest it, thrown out towards the monster: splinters for wood, shards for ice, embers for magma, sparks for
-- the rest; and a short stab sound (Audio.Sfx.SpikeHit, rate-limited). With Settings > Performance (player attribute
-- LowFx) the bursts are smaller. Nothing is drawn for rings farther than MAX_DIST from the camera.
--
-- War bells and launch pads (Data.Gadgets, user request 2026-12-16 "i just need u to come up with more creative ideas
-- thatn just blocks of buildings u know?"): the bell swings, tolls and sends a shockwave; the pad springs. See their
-- section below.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local AudioController = require(script.Parent.AudioController)

local StructureFx = {}
local Handlers = {}
StructureFx.Handlers = Handlers

local MAX_DIST = 160
local MAX_POINTS = 4 -- bursts drawn per tick at most (the server sends GameConfig.Spikes.FxPoints, 3)
local player = Players.LocalPlayer
local watched = setmetatable({}, { __mode = "k" }) -- [model] = true
local cache = setmetatable({}, { __mode = "k" })   -- [model] = per-kind state

local function near(pos)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= MAX_DIST
end

---------------------------------------------------------------- Spikes

-- burst look by the ring's style: two colours, glow, speed, gravity, size
local BURST = {
	Wood = { Color3.fromRGB(226, 190, 134), Color3.fromRGB(150, 106, 62), Light = 0, Speed = 10, Gravity = -45, Size = 0.34 },
	Ice = { Color3.fromRGB(235, 248, 255), Color3.fromRGB(150, 210, 255), Light = 0.6, Speed = 11, Gravity = -40, Size = 0.3 },
	Magma = { Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 96, 30), Light = 1, Speed = 12, Gravity = -20, Size = 0.3 },
	Bone = { Color3.fromRGB(245, 238, 220), Color3.fromRGB(190, 176, 150), Light = 0, Speed = 10, Gravity = -45, Size = 0.3 },
	Plant = { Color3.fromRGB(190, 230, 120), Color3.fromRGB(96, 140, 52), Light = 0, Speed = 9, Gravity = -40, Size = 0.32 },
	Default = { Color3.fromRGB(255, 244, 200), Color3.fromRGB(255, 176, 70), Light = 1, Speed = 14, Gravity = -35, Size = 0.26 },
}

-- one attachment + emitter per burst of a tick (the server sends at most GameConfig.Spikes.FxPoints), so bursts in the
-- same frame each come out of their own spike
local function burstPoint(st, i)
	local pt = st.Points[i]
	if pt and pt.Emitter.Parent and pt.Attachment.Parent then return pt end
	local look = st.Look
	local a = Instance.new("Attachment")
	a.Name = "StructureFx"
	a.Parent = st.Hitbox
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(look[1], look[2])
	e.LightEmission = look.Light
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, look.Size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.25, 0.55)
	e.Speed = NumberRange.new(look.Speed * 0.45, look.Speed)
	e.SpreadAngle = Vector2.new(55, 55)
	e.EmissionDirection = Enum.NormalId.Front
	e.Acceleration = Vector3.new(0, look.Gravity, 0)
	e.Drag = 2.5
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-300, 300)
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	pt = { Attachment = a, Emitter = e }
	st.Points[i] = pt
	return pt
end

local function spikeState(model, item)
	local hb = model.PrimaryPart
	if not hb then return nil end
	local st = cache[model]
	if not (st and st.Hitbox == hb) then
		st = { Hitbox = hb, Spikes = {}, Points = {}, Look = BURST[item and item.Style or ""] or BURST.Default }
		cache[model] = st
	end
	if #st.Spikes == 0 then -- (placed models stream in whole, Atomic; this only fills the list once)
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Spike" then
				local lp = hb.CFrame:PointToObjectSpace(p.Position)
				table.insert(st.Spikes, { Part = p, Angle = math.atan2(lp.Z, lp.X) })
			end
		end
	end
	return st
end

Handlers.Spikes = function(model, text, item)
	local hb = model.PrimaryPart
	if not hb or not near(hb.Position) then return end
	local st = spikeState(model, item)
	if not st or #st.Spikes == 0 then return end
	local count = player:GetAttribute("LowFx") == true and 3 or 7
	local first
	local i = 0
	for a in string.gmatch(text, "-?%d+") do
		i += 1
		if i > MAX_POINTS then break end
		local ang = math.rad(tonumber(a) or 0)
		-- the spike nearest that way round the ring
		local best, bd = nil, math.huge
		for _, sp in ipairs(st.Spikes) do
			local d = math.abs((sp.Angle - ang + math.pi) % (2 * math.pi) - math.pi)
			if d < bd then best, bd = sp, d end
		end
		if best and best.Part.Parent then
			local out = hb.CFrame:VectorToWorldSpace(Vector3.new(math.cos(ang), 0, math.sin(ang)))
			local p = best.Part
			local pos = p.Position - p.CFrame.UpVector * (p.Size.Y * 0.1) + out * (p.Size.X * 0.75)
			local pt = burstPoint(st, i)
			pt.Attachment.WorldCFrame = CFrame.lookAt(pos, pos + out + Vector3.new(0, 0.6, 0))
			pt.Emitter:Emit(count)
			first = first or pos
		end
	end
	if first then AudioController.PlayAt("SpikeHit", first) end
end

---------------------------------------------------------------- War bells and launch pads (Data.Gadgets)
-- Bell, "R<n>" (it rang and n monsters turned on it): the bell swings on its axle (the Model "Bell" about the
-- Hitbox's Attachment BellPivot; a ring while it still swings keeps the swing going), a gold shockwave runs over the
-- ground out to its lure radius and fades, it tolls (BellToll + BellBoom, a light shake when the camera is in reach),
-- its light flares, and a "!" pops over the nearest ground monsters in reach (Fx.Pops of them; not flyers or ghosts).
-- LaunchPad, "P<UserId>" (it threw that player) or "M<n>" (it threw n monsters): the plate springs up and settles
-- with a bounce while the coil stretches under it, a puff bursts off it, and it sounds (PadSpring, PadLaunch).
-- StructureFx.PadPop(model) plays it at once for this player's own launch (LaunchPadController); the server's echo of
-- it ("P" + this player's UserId) is then skipped.
-- One RenderStepped loop runs while something moves; shockwaves (CylinderHandleAdornments) and "!" pops
-- (BillboardGuis) come from pools; no Highlights. With LowFx: one shockwave ring, half the pops, smaller puffs.

local RunService = game:GetService("RunService")
local Gadgets = require(RS.Shared.Data.Gadgets)
local EnemyData = require(RS.Shared.Data.Enemies)
local UIKit = require(script.Parent.UIKit)
local CameraShake = require(script.Parent.CameraShakeController)

local BELL_FX = Gadgets.Bell.Fx
local WAVE = { Gold = Color3.fromRGB(255, 206, 92), Light = Color3.fromRGB(255, 244, 205), Max = 24 }
local POP = { Max = 24, Size = 1.7, BossSize = 2.8 }
local PAD_POP = { Up = 0.06, Decay = 0.12, Hz = 4.2, Seconds = 0.65 }

local anims = {} -- [key] = step(now) -> true when done
local animConn = nil
local function animate(key, step)
	anims[key] = step
	if animConn then return end
	animConn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for k, f in pairs(anims) do
			local ok, done = pcall(f, now)
			if not ok then warn("[StructureFxController] " .. tostring(done)) end
			if not ok or done then anims[k] = nil end
		end
		if next(anims) == nil and animConn then
			animConn:Disconnect()
			animConn = nil
		end
	end)
end

local fxFolder
local function fxRoot()
	if fxFolder and fxFolder.Parent then return fxFolder end
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "StructureFx"
	fxFolder.Parent = workspace
	return fxFolder
end

local function within(pos, extra)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= MAX_DIST + (extra or 0)
end

local function lowFx() return player:GetAttribute("LowFx") == true end

---- the bell's swing

local function bellState(model)
	local hb = model.PrimaryPart
	local pivot = hb and hb:FindFirstChild("BellPivot")
	local bell = model:FindFirstChild("Bell")
	if not (pivot and bell) then return nil end
	local st = cache[model]
	if st and st.Hitbox == hb and st.Bell == bell then return st end
	-- (read at rest: the first ring of this bell on this client)
	st = { Hitbox = hb, Bell = bell, Pivot = pivot, Parts = {}, Rest = {}, Moved = {}, Amp = 0, Phase = 0, RingAt = 0 }
	local pcf = hb.CFrame * pivot.CFrame
	for _, p in ipairs(bell:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(st.Parts, p)
			table.insert(st.Rest, pcf:ToObjectSpace(p.CFrame))
		end
	end
	st.Light = hb:FindFirstChildWhichIsA("Light")
	st.LightBase = st.Light and st.Light.Brightness or 0
	cache[model] = st
	return st
end

local function swingStep(st)
	local last = os.clock()
	return function(now)
		local dt = math.min(now - last, 0.1)
		last = now
		local hb = st.Hitbox
		if not hb.Parent or not st.Bell.Parent then return true end
		st.Phase += 2 * math.pi * BELL_FX.SwingHz * dt
		st.Amp *= math.exp(-dt * 3 / BELL_FX.SwingSeconds)
		local done = st.Amp < 0.004
		local pcf = hb.CFrame * st.Pivot.CFrame
		local rot = done and pcf or pcf * CFrame.Angles(st.Amp * math.sin(st.Phase), 0, 0)
		for i, r in ipairs(st.Rest) do st.Moved[i] = rot * r end
		workspace:BulkMoveTo(st.Parts, st.Moved, Enum.BulkMoveMode.FireCFrameChanged)
		if st.Light and st.Light.Parent then
			st.Light.Brightness = done and st.LightBase or st.LightBase * (1 + 2.5 * math.exp(-(now - st.RingAt) / 0.22))
		end
		if done then st.Amp, st.Phase = 0, 0 end
		return done
	end
end

---- the shockwave

local wavePool = {}
local function waveAdorn()
	for _, a in ipairs(wavePool) do
		if not a.Busy and a.Adorn.Parent then
			a.Busy = true
			return a
		end
	end
	if #wavePool >= WAVE.Max then return nil end
	local h = Instance.new("CylinderHandleAdornment")
	h.Name = "BellWave"
	h.AlwaysOnTop = false
	h.ZIndex = 0
	h.Height = 0.3
	h.Visible = false
	h.Parent = fxRoot()
	local a = { Adorn = h, Busy = true }
	table.insert(wavePool, a)
	return a
end

-- layers: a bright gold ring, a pale one just behind it and a faint disc (the push of air), each { Delay, Width
-- (nil: a filled disc), Color, Transparency }
local LAYERS = {
	{ Delay = 0, Width = 2.4, Color = WAVE.Gold, T = 0.08 },
	{ Delay = 0.09, Width = 0.9, Color = WAVE.Light, T = 0.3 },
	{ Delay = 0, Width = nil, Color = WAVE.Gold, T = 0.82 },
}

local function shockwave(hb, radius, low)
	local r0 = math.max(hb.Size.X, hb.Size.Z) / 2
	local base = CFrame.new(0, -hb.Size.Y / 2 + 0.22, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	local used = {}
	for i, L in ipairs(LAYERS) do
		if i == 1 or not low then
			local a = waveAdorn()
			if a then
				a.Adorn.Adornee = hb
				a.Adorn.CFrame = base
				a.Adorn.Color3 = L.Color
				a.Adorn.Visible = false
				table.insert(used, { A = a, L = L })
			end
		end
	end
	if #used == 0 then return end
	local t0 = os.clock()
	local total = BELL_FX.WaveSeconds + BELL_FX.WaveFade
	animate(used, function(now)
		local t = now - t0
		local alive = hb.Parent ~= nil
		local over = true
		for _, u in ipairs(used) do
			local L, h = u.L, u.A.Adorn
			local lt = t - L.Delay
			if lt < total and alive then over = false end
			if lt < 0 or lt >= total or not alive then
				h.Visible = false
			else
				local k = math.min(lt / BELL_FX.WaveSeconds, 1)
				local r = r0 + (radius - r0) * (1 - (1 - k) ^ 2.2) -- fast out, easing at the edge
				local fade = math.clamp((lt - BELL_FX.WaveSeconds) / BELL_FX.WaveFade, 0, 1)
				h.Radius = r
				h.InnerRadius = L.Width and math.max(0, r - L.Width * (1 - 0.45 * k)) or 0
				-- the disc only shows while it leaves the bell
				h.Transparency = L.Width and (L.T + (1 - L.T) * fade) or math.min(1, L.T + (1 - L.T) * k * 1.6)
				h.Visible = true
			end
		end
		if over then
			for _, u in ipairs(used) do
				u.A.Adorn.Visible = false
				u.A.Adorn.Adornee = nil
				u.A.Busy = false
			end
		end
		return over
	end)
end

---- "!" over the monsters that turned on it

local popPool, popActive = {}, {}
local function popGui()
	for _, p in ipairs(popPool) do
		if not p.Busy and p.Gui.Parent then
			p.Busy = true
			return p
		end
	end
	if #popPool >= POP.Max then return nil end
	local g = Instance.new("BillboardGui")
	g.Name = "BellPop"
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = MAX_DIST + 40
	g.Size = UDim2.fromScale(POP.Size, POP.Size)
	g.Enabled = false
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(1, 1)
	l.Text = "!"
	l.TextScaled = true
	l.FontFace = UIKit.Fonts.Display
	l.TextColor3 = UIKit.T.Color.Gold
	local stroke = Instance.new("UIStroke")
	stroke.Color = UIKit.T.Color.Ink
	stroke.Thickness = 2.5
	stroke.Parent = l
	local scale = Instance.new("UIScale")
	scale.Parent = l
	l.Parent = g
	g.Parent = fxRoot()
	local p = { Gui = g, Label = l, Stroke = stroke, Scale = scale, Busy = true }
	table.insert(popPool, p)
	return p
end

local function backOut(k)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (k - 1) ^ 3 + c1 * (k - 1) ^ 2
end

local function popsStep(now)
	local life = BELL_FX.PopSeconds
	for i = #popActive, 1, -1 do
		local p = popActive[i]
		local t = math.max(now - p.T0, 0) -- (T0 may be a moment ahead: the pops ripple outwards)
		if t >= life or not p.Root.Parent then
			p.Gui.Enabled = false
			p.Gui.Adornee = nil
			p.Busy = false
			table.remove(popActive, i)
		else
			p.Scale.Scale = backOut(math.min(t / 0.16, 1))
			p.Gui.StudsOffsetWorldSpace = p.Offset + Vector3.new(0, 0.7 * t / life, 0)
			local f = math.clamp((t - (life - 0.22)) / 0.22, 0, 1)
			p.Label.TextTransparency = f
			p.Stroke.Transparency = f
		end
	end
	return #popActive == 0
end

local function isPhase(def)
	return def.Abilities ~= nil and table.find(def.Abilities, "Phase") ~= nil
end

local function lurePops(center, radius, n)
	local folder = workspace:FindFirstChild("Enemies")
	if not folder or n <= 0 then return end
	local list = {}
	for _, m in ipairs(folder:GetChildren()) do
		local root = m.PrimaryPart
		local def = root and EnemyData.ById[m:GetAttribute("EnemyId") or ""]
		if def and not def.Flying and not isPhase(def) then
			local pos = root.Position
			local d = Vector3.new(pos.X - center.X, 0, pos.Z - center.Z).Magnitude - (tonumber(m:GetAttribute("Radius")) or 2)
			if d <= radius then table.insert(list, { Model = m, Root = root, D = d }) end
		end
	end
	table.sort(list, function(a, b) return a.D < b.D end)
	local now = os.clock()
	for i = 1, math.min(n, #list) do
		local e = list[i]
		local p = popGui()
		if not p then break end
		local bar = e.Root:FindFirstChild("HealthBar")
		local up = bar and bar:IsA("BillboardGui") and bar.StudsOffsetWorldSpace.Y + 1.1
			or 2 * (tonumber(e.Model:GetAttribute("RootHeight")) or 2) + 1
		local size = e.Model:GetAttribute("IsBoss") and POP.BossSize or POP.Size
		p.Gui.Size = UDim2.fromScale(size, size)
		p.Gui.Adornee = e.Root
		p.Offset = Vector3.new(0, up, 0)
		p.Gui.StudsOffsetWorldSpace = p.Offset
		p.Scale.Scale = 0
		p.Label.TextTransparency, p.Stroke.Transparency = 0, 0
		p.Gui.Enabled = true
		p.Root, p.T0 = e.Root, now + (i - 1) * 0.02 -- a quick ripple outwards
		table.insert(popActive, p)
	end
	if #popActive > 0 then animate(popActive, popsStep) end
end

Handlers.Bell = function(model, text, item)
	local hb = model.PrimaryPart
	if not hb or not item then return end
	local radius = (item.Stats and item.Stats.LureRadius) or 30
	if not within(hb.Position, radius) then return end
	local low = lowFx()
	local st = bellState(model)
	if st then
		st.Amp = math.max(st.Amp, BELL_FX.Swing)
		st.RingAt = os.clock()
		if not anims[st] then animate(st, swingStep(st)) end
	end
	shockwave(hb, radius, low)
	AudioController.PlayAt("BellToll", hb.Position)
	AudioController.PlayAt("BellBoom", hb.Position)
	CameraShake.ShakeAt(hb.Position, 0.16, 0.3, radius)
	local n = tonumber(string.match(text, "^R(%d+)")) or 0
	lurePops(hb.Position, radius, math.min(n, low and math.ceil(BELL_FX.Pops / 2) or BELL_FX.Pops))
end

---- the pad's spring

local PAD_BURST = {
	Wood = { Color3.fromRGB(244, 232, 208), Color3.fromRGB(200, 176, 136), Light = 0, Speed = 12, Size = 0.9 },
	Metal = { Color3.fromRGB(238, 242, 250), Color3.fromRGB(176, 186, 202), Light = 0, Speed = 13, Size = 0.9 },
	Sky = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(214, 234, 255), Light = 0.2, Speed = 14, Size = 1.1 },
	Magma = { Color3.fromRGB(255, 220, 130), Color3.fromRGB(255, 92, 30), Light = 1, Speed = 18, Size = 0.45 },
	Crystal = { Color3.fromRGB(255, 248, 210), Color3.fromRGB(255, 206, 90), Light = 0.8, Speed = 15, Size = 0.6 },
}

local function padState(model)
	local hb = model.PrimaryPart
	local plate = model:FindFirstChild("Plate")
	if not (hb and plate) then return nil end
	local st = cache[model]
	if st and st.Hitbox == hb and st.Plate == plate then return st end
	st = { Hitbox = hb, Plate = plate, Parts = {}, Rest = {}, Moved = {}, Stripes = {}, StripeRest = {}, StripeF = {}, T0 = 0 }
	for _, p in ipairs(plate:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(st.Parts, p)
			table.insert(st.Rest, p.CFrame)
		end
	end
	local coil = model:FindFirstChild("Coil")
	if coil and coil:IsA("BasePart") then
		st.Coil, st.CoilCF, st.CoilSize = coil, coil.CFrame, coil.Size
		local bottom = coil.Position.Y - coil.Size.Y / 2
		for _, p in ipairs(model:GetChildren()) do
			if p.Name == "CoilStripe" and p:IsA("BasePart") then
				table.insert(st.Stripes, p)
				table.insert(st.StripeRest, p.CFrame)
				table.insert(st.StripeF, math.clamp((p.Position.Y - bottom) / math.max(coil.Size.Y, 0.05), 0, 1))
			end
		end
	end
	cache[model] = st
	return st
end

-- the plate's height over its rest at t seconds after the kick: up fast, then a damped bounce
local function padLift(t, lift)
	if t < PAD_POP.Up then return lift * math.sin(t / PAD_POP.Up * math.pi / 2) end
	local u = t - PAD_POP.Up
	return lift * math.exp(-u / PAD_POP.Decay) * math.cos(2 * math.pi * PAD_POP.Hz * u)
end

local function padStep(st)
	return function(now)
		local t = now - st.T0
		local done = t >= PAD_POP.Seconds or not st.Hitbox.Parent
		local y = done and 0 or padLift(t, st.Lift)
		if st.Coil then y = math.max(y, -0.55 * st.CoilSize.Y) end
		local up = Vector3.new(0, y, 0)
		for i, cf in ipairs(st.Rest) do st.Moved[i] = cf + up end
		workspace:BulkMoveTo(st.Parts, st.Moved, Enum.BulkMoveMode.FireCFrameChanged)
		if st.Coil and st.Coil.Parent then
			st.Coil.Size = st.CoilSize + Vector3.new(0, y, 0)
			st.Coil.CFrame = st.CoilCF + Vector3.new(0, y / 2, 0)
			for i, p in ipairs(st.Stripes) do p.CFrame = st.StripeRest[i] + Vector3.new(0, y * st.StripeF[i], 0) end
		end
		return done
	end
end

local function padBurst(model, item, hb, low)
	local st = cache[model]
	if not st then return end
	local look = PAD_BURST[item and item.Style or ""] or PAD_BURST.Metal
	if not (st.Emitter and st.Emitter.Parent) then
		local a = Instance.new("Attachment")
		a.Name = "StructureFx"
		a.CFrame = CFrame.new(0, hb.Size.Y / 2 + 0.15, 0)
		a.Parent = hb
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(look[1], look[2])
		e.LightEmission = look.Light
		local s = look.Size * math.clamp(hb.Size.X / 10, 0.7, 1.5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.6), NumberSequenceKeypoint.new(1, s * 1.6) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.35, 0.65)
		e.Speed = NumberRange.new(look.Speed * 0.5, look.Speed)
		e.SpreadAngle = Vector2.new(80, 80) -- out and up all round the plate
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = Vector3.new(0, -12, 0)
		e.Drag = 4
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rate = 0
		e.Enabled = false
		e.Parent = a
		st.Emitter = e
	end
	st.Emitter:Emit(low and 7 or 14)
end

local function padPop(model, item, sound)
	local hb = model.PrimaryPart
	if not hb or not within(hb.Position) then return end
	local st = padState(model)
	if st then
		st.T0 = os.clock()
		st.Lift = math.clamp(hb.Size.X * 0.09, 0.6, 1.4)
		if not anims[st] then animate(st, padStep(st)) end
	end
	padBurst(model, item, hb, lowFx())
	if sound then
		AudioController.PlayAt("PadSpring", hb.Position)
		if sound == "Launch" then AudioController.PlayAt("PadLaunch", hb.Position) end
	end
end

-- this player's own launch, at once (LaunchPadController plays its own sounds)
function StructureFx.PadPop(model)
	local ok, err = pcall(padPop, model, ItemCatalog.Get(model:GetAttribute("ItemId")), nil)
	if not ok then warn("[StructureFxController] " .. tostring(err)) end
end

Handlers.LaunchPad = function(model, text, item)
	local what = string.sub(text, 1, 1)
	if what == "P" then
		if tonumber(string.sub(text, 2)) == player.UserId then return end -- (our own: already played)
		padPop(model, item, "Launch")
	elseif what == "M" then
		padPop(model, item, "Spring")
	end
end

---------------------------------------------------------------- watch placed structures

local function onFx(model)
	local h = Handlers[model:GetAttribute("Kind")]
	local v = model:GetAttribute("StructureFx")
	if not h or type(v) ~= "string" then return end
	local text = string.match(v, "^%d+;(.*)$")
	if not text or text == "" then return end
	local ok, err = pcall(h, model, text, ItemCatalog.Get(model:GetAttribute("ItemId")))
	if not ok then warn("[StructureFxController] " .. tostring(err)) end
end

local function watch(model)
	if not model:IsA("Model") or watched[model] or not Handlers[model:GetAttribute("Kind")] then return end
	watched[model] = true
	model:GetAttributeChangedSignal("StructureFx"):Connect(function() onFx(model) end)
end

function StructureFx:Start()
	local placed = workspace:WaitForChild("Placed")
	for _, m in ipairs(placed:GetChildren()) do watch(m) end
	placed.ChildAdded:Connect(watch)
end

return StructureFx
