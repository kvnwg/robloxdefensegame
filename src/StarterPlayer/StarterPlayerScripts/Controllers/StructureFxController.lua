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
