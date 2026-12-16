-- StructureFxController: what structures with an effect look like doing it. The server (StructureEffectService) sets
-- the model attribute StructureFx = "<n>;<text>" (n counts up); Handlers[<the model's Kind attribute>] draws the text.
-- New kinds plug in with a handler of their own: Handlers.<Kind> = function(model, text, item) ... end.
--
-- Spikes (spiked rings; user request 2026-12-16 "u can add some structures that might damage them though, like a
-- large spiked ring"): text = the ring-local angles (degrees) of the monsters it just stabbed. Each gets a burst on the
-- spike nearest it, thrown out towards the monster: splinters for wood, shards for ice, embers for magma, sparks for
-- the rest; and a short stab sound (Audio.Sfx.SpikeHit, rate-limited). With Settings > Performance (player attribute
-- LowFx) the bursts are smaller. Nothing is drawn for rings farther than MAX_DIST from the camera.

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

---------------------------------------------------------------- Traps (axe arches, lightning fences, flame braziers)
-- User request 2026-12-16, "i just need u to come up with more creative ideas thatn just blocks of buildings". Shapes and
-- clocks: Util.TrapRules; parts and colours: Util.TrapModels; damage: StructureEffectService (server).
--   AxeArch: each blade ("BladeRoot<n>", the rest of the blade welded to it) is moved to its angle on the server-time
--     clock, the same clock the server chops on: every arch within AXE_DIST in one BulkMoveTo a frame (beyond AXE_NEAR at
--     AXE_FAR_HZ), with a whoosh at the bottom of a swing near the camera during a wave. A chop (text "b:x:wx,wy,wz|...")
--     throws sparks and plays a chop when the blade gets to the monster.
--   ShockFence: two Beams per wire (a white-hot core and a glow) between "ArcA_<i>" / "ArcB_<i>", bent up and down at
--     random a few times a second; off beyond FENCE_DIST and while the fence is being put together. A zap (text
--     "x,y,z>x,y,z>...|...") is FxController lightning from the wire through the chain, and a zap sound.
--   Brazier: a burst (text = its server time) emits BurstFx, flares the FireLight, roars and thumps, and runs a ring
--     (two from Mythic) of flame tongues out along the ground to the brazier's reach on the server's ring clock
--     (TrapRules.RingRadius), which then sinks. Tongues are pooled WedgeParts in workspace.TrapFx, moved with BulkMoveTo.
-- Settings > Performance (player attribute LowFx): slower crackle, fewer tongues and rings, fewer sparks.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TrapRules = require(RS.Shared.Util.TrapRules)
local TrapModels = require(RS.Shared.Util.TrapModels)
local FxController = require(script.Parent.FxController)
local PlaceAssembly = require(script.Parent.PlaceAssemblyController)

local AXE_DIST, AXE_NEAR, AXE_FAR_HZ = 220, 90, 12 -- studs from the camera; swing rate beyond AXE_NEAR
local WHOOSH_DIST = 70
local FENCE_DIST = 200
local MAX_RINGS, MAX_RINGS_LOW = 6, 3
local axes = setmetatable({}, { __mode = "k" })   -- [model] = { A, Phase, Roots, Next, Sign }
local fences = setmetatable({}, { __mode = "k" }) -- [model] = { Beams, Amp, JagAt, CheckAt, On }
local rings = {}                                  -- live rings of fire: { T0, B, Base, Center, Parts, H }
local tongues = {}                                -- free tongue parts
local trapFolder
local Added = {}
local looping = false

local function lowFx() return player:GetAttribute("LowFx") == true end
local function camPos()
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end
local function waveLive()
	local rs = RS:FindFirstChild("RunState")
	return rs ~= nil and rs:GetAttribute("WaveLive") == true
end

local function axeRoots(model, rec)
	for b in ipairs(rec.A.Blades) do
		local r = rec.Roots[b]
		if not (r and r.Parent == model) then rec.Roots[b] = model:FindFirstChild("BladeRoot" .. b) end
	end
end

local function fenceBeams(model, rec)
	local hb = model.PrimaryPart
	if not hb or #rec.Beams > 0 then return end
	local item = ItemCatalog.Get(model:GetAttribute("ItemId"))
	local arc = TrapModels.ArcColor(item)
	local rainbow = item and item.Rarity == "Infinite"
	for i = 1, #rec.Wires do
		local a0, a1 = hb:FindFirstChild("ArcA_" .. i), hb:FindFirstChild("ArcB_" .. i)
		if a0 and a1 then
			local c = rainbow and TrapModels.RAINBOW[(i - 1) % #TrapModels.RAINBOW + 1] or arc
			for k, spec in ipairs({ { 0.16, Color3.new(1, 1, 1):Lerp(c, 0.25), 0.05 }, { 0.75, c, 0.55 } }) do
				local bm = Instance.new("Beam")
				bm.Name = k == 1 and "ArcCore" or "ArcGlow"
				bm.Attachment0, bm.Attachment1 = a0, a1
				bm.Width0, bm.Width1 = spec[1], spec[1]
				bm.Color = ColorSequence.new(spec[2])
				bm.Transparency = NumberSequence.new(spec[3])
				bm.LightEmission = 1
				bm.LightInfluence = 0
				bm.FaceCamera = true
				bm.Segments = 12
				bm.Parent = hb
				table.insert(rec.Beams, bm)
			end
		end
	end
end

Added.AxeArch = function(model)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId"))
	if not (item and item.Axe) then return end
	axes[model] = { A = item.Axe, Phase = TrapRules.Phase(model:GetAttribute("PlacedId")), Roots = {}, Next = 0, Sign = {} }
end

Added.ShockFence = function(model)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId"))
	if not (item and item.Fence) then return end
	fences[model] = { Beams = {}, Wires = item.Fence.Wires, Amp = math.clamp(item.Fence.Span * 0.06, 0.4, 1.6), JagAt = 0, CheckAt = 0, On = false }
end

local function tongue()
	local p = table.remove(tongues)
	if p and p.Parent then return p end
	if not (trapFolder and trapFolder.Parent) then
		trapFolder = Instance.new("Folder")
		trapFolder.Name = "TrapFx"
		trapFolder.Parent = workspace
	end
	p = Instance.new("WedgePart")
	p.Name = "FireTongue"
	p.Material = Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = trapFolder
	return p
end

local FAR = CFrame.new(0, -10000, 0)
local function releaseRing(ring)
	for _, p in ipairs(ring.Parts) do
		p.CFrame = FAR
		table.insert(tongues, p)
	end
	table.clear(ring.Parts)
end

-- a ring of flame tongues for the burst at server time t0 (its fire's colours from TrapModels.FlameColors)
local function addRing(model, item, t0, frac)
	if #rings >= (lowFx() and MAX_RINGS_LOW or MAX_RINGS) then return end
	local hb = model.PrimaryPart
	local B = item.Brazier
	local core, outer = TrapModels.FlameColors(item)
	local n = math.clamp(math.floor(2 * math.pi * B.Radius / 2.6), 12, 30)
	if lowFx() then n = math.max(8, math.floor(n / 2)) end
	local h = (1.4 + 0.12 * B.Radius) * frac
	local rainbow = item.Rarity == "Infinite"
	local ring = { T0 = t0, B = B, Center = hb.Position, Base = hb.Position.Y - hb.Size.Y / 2, Parts = {}, H = h, N = n }
	for i = 1, n do
		local p = tongue()
		local w = 2 * math.pi * B.Radius / n -- the gap between tongues once the ring has run out
		p.Size = Vector3.new(math.max(0.6, w * 0.7), h, 0.9)
		p.Color = rainbow and TrapModels.RAINBOW[(i - 1) % #TrapModels.RAINBOW + 1] or (i % 3 == 0 and core or outer)
		p.Transparency = 0.1
		table.insert(ring.Parts, p)
	end
	table.insert(rings, ring)
end

local function step()
	local t = workspace:GetServerTimeNow()
	local now = os.clock()
	local cam = camPos()
	local parts, cfs = {}, {}
	-- axes
	local live = waveLive()
	for model, rec in pairs(axes) do
		local hb = model.Parent and model.PrimaryPart
		if not hb then
			axes[model] = nil
		else
			local d = (hb.Position - cam).Magnitude
			if d <= AXE_DIST and (d <= AXE_NEAR or now >= rec.Next) and not PlaceAssembly.Busy(model) then
				rec.Next = now + 1 / AXE_FAR_HZ
				axeRoots(model, rec)
				local A = rec.A
				local base = hb.CFrame * CFrame.new(0, -hb.Size.Y / 2 + A.Pivot, 0)
				for b, bz in ipairs(A.Blades) do
					local root = rec.Roots[b]
					if root then
						local a = TrapRules.AxeAngle(A, t, rec.Phase, b)
						table.insert(parts, root)
						table.insert(cfs, base * CFrame.new(0, 0, bz) * CFrame.Angles(0, 0, a))
						local sign = a >= 0 and 1 or -1
						if rec.Sign[b] and rec.Sign[b] ~= sign and live and d <= WHOOSH_DIST then
							AudioController.PlayAt("AxeSwing", (base * CFrame.new(0, -A.Arm, bz)).Position)
						end
						rec.Sign[b] = sign
					end
				end
			end
		end
	end
	-- fences: crackle (re-bend the arcs), on only near the camera and once built
	local jag = lowFx() and 0.14 or 0.07
	for model, rec in pairs(fences) do
		local hb = model.Parent and model.PrimaryPart
		if not hb then
			fences[model] = nil
		else
			if now >= rec.CheckAt then
				rec.CheckAt = now + 0.5
				local on = (hb.Position - cam).Magnitude <= FENCE_DIST and not PlaceAssembly.Busy(model)
				if on then fenceBeams(model, rec) end
				for _, bm in ipairs(rec.Beams) do bm.Enabled = on end
				rec.On = on
			end
			if rec.On and now >= rec.JagAt then
				rec.JagAt = now + jag * (0.7 + 0.6 * math.random())
				for i = 1, #rec.Beams, 2 do
					local c0, c1 = (math.random() * 2 - 1) * rec.Amp, (math.random() * 2 - 1) * rec.Amp
					for k = i, math.min(i + 1, #rec.Beams) do
						rec.Beams[k].CurveSize0, rec.Beams[k].CurveSize1 = c0, c1
					end
				end
			end
		end
	end
	-- rings of fire: out along the ground, then down into it
	for i = #rings, 1, -1 do
		local ring = rings[i]
		local B = ring.B
		local a = (t - ring.T0) / B.Travel
		if a > 1.6 then
			releaseRing(ring)
			table.remove(rings, i)
		elseif a >= 0 then
			local r = TrapRules.RingRadius(B, a)
			local sink = a > 1 and math.min((a - 1) / 0.6, 1) or 0
			local y = ring.Base + ring.H / 2 - ring.H * sink - 0.05
			for k, p in ipairs(ring.Parts) do
				local ang = (k - 0.5) / ring.N * 2 * math.pi
				local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
				table.insert(parts, p)
				table.insert(cfs, CFrame.fromMatrix(Vector3.new(ring.Center.X + u.X * r, y, ring.Center.Z + u.Z * r),
					Vector3.new(math.sin(ang), 0, -math.cos(ang)), Vector3.yAxis))
			end
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end

local function startLoop()
	if looping then return end
	looping = true
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[StructureFxController] traps: " .. tostring(err)) end
	end)
end

-- a chop: sparks and a chop sound when the blade gets to the monster (the server chops on the same clock)
Handlers.AxeArch = function(model, text, item)
	local hb = model.PrimaryPart
	if not (hb and item and item.Axe) or not near(hb.Position) then return end
	local A = item.Axe
	local phase = TrapRules.Phase(model:GetAttribute("PlacedId"))
	local color = TrapModels.SparkColor(item)
	local n = lowFx() and 5 or 10
	local played = false
	local i = 0
	for b, x, wx, wy, wz in string.gmatch(text, "(%d+):(-?[%d%.]+):(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)") do
		i += 1
		if i > MAX_POINTS then break end
		local pos = Vector3.new(tonumber(wx), tonumber(wy), tonumber(wz))
		local wait = TrapRules.AxeTimeTo(A, workspace:GetServerTimeNow(), phase, tonumber(b) or 1, tonumber(x) or 0)
		if wait > 0.3 then wait = 0 end -- it already went by: show it now
		local sound = not played
		played = true
		task.delay(wait, function()
			FxController.Sparks(pos, color, n)
			if sound then AudioController.PlayAt("AxeChop", pos) end
		end)
	end
end

-- a zap: lightning from the wire through each monster of the chain
Handlers.ShockFence = function(model, text, item)
	local hb = model.PrimaryPart
	if not hb or not near(hb.Position) then return end
	local color = TrapModels.ArcColor(item)
	local first
	local i = 0
	for group in string.gmatch(text, "[^|]+") do
		i += 1
		if i > MAX_POINTS then break end
		local pts = {}
		for x, y, z in string.gmatch(group, "(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)") do
			table.insert(pts, Vector3.new(tonumber(x), tonumber(y), tonumber(z)))
		end
		if #pts >= 2 then
			local from = table.remove(pts, 1)
			FxController.Play(from, pts, "Lightning", color)
			first = first or from
		end
	end
	if first then AudioController.PlayAt("FenceZap", first) end
end

-- a burst: the bowl erupts, the light flares, rings of fire run out
Handlers.Brazier = function(model, text, item)
	local hb = model.PrimaryPart
	local t0 = tonumber(text)
	if not (hb and t0 and item and item.Brazier) or not near(hb.Position) then return end
	local at = hb:FindFirstChild("FlameAt")
	local burst = at and at:FindFirstChild("BurstFx")
	if burst then burst:Emit(lowFx() and 10 or 22) end
	local light = at and at:FindFirstChild("FireLight")
	if light then
		light.Brightness = 5
		TweenService:Create(light, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 1.5 }):Play()
	end
	AudioController.PlayAt("BrazierBurst", hb.Position)
	AudioController.PlayAt("BrazierThump", hb.Position)
	local B = item.Brazier
	addRing(model, item, t0, 1)
	if B.Rings >= 2 then addRing(model, item, t0 + B.Delay, 0.7) end
	startLoop()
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
	local add = Added[model:GetAttribute("Kind")] -- traps that move or crackle all the time (axes, fences)
	if add then add(model) startLoop() end
	model:GetAttributeChangedSignal("StructureFx"):Connect(function() onFx(model) end)
end

function StructureFx:Start()
	local placed = workspace:WaitForChild("Placed")
	for _, m in ipairs(placed:GetChildren()) do watch(m) end
	placed.ChildAdded:Connect(watch)
end

return StructureFx
