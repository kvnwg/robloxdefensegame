-- SoldierController: the Barracks' little soldiers on each client (user request 2026-12-16, "Add the Barracks"). The
-- server (Services.BarracksService) only moves each soldier's anchored Root; everything else is drawn here:
--   * walking (legs, arms, a bob and a lean, from how fast the Root moves), a slow breath standing still, a ready
--     stance while fighting, the swing of its look (model attribute Attack: Thrust, Chop, Smash, Sweep) each time the
--     server stamps HitAt, and a flinch when it is hit (HurtAt). Poses come from Util.SoldierPoses and are written
--     to the joints' Motor6D.Transform (never C0: CLAUDE.md Notes), 30 times a second, only within
--     Barracks.Client.AnimRadius of the camera.
--   * at the blow: a small spark where the weapon lands and a light hit sound (Audio.Sfx.SoldierHit)
--   * a slim health bar over a hurt soldier within Barracks.Client.BarDistance (allies' blue, red when low; monsters'
--     bars are green, so the two sides read apart in a melee)
--   * a fallen soldier (Dead) tips over backwards, puffs into dust in its colour (Audio.Sfx.SoldierFall) and fades;
--     the server removes it after Barracks.DeathLinger
--   * a barracks whose squad grows (model attribute SoldiersAlive) rings a clang at its gate (Audio.Sfx.SoldierReady)
-- Settings > Performance (player attribute LowFx) makes the sparks and puffs smaller. Soldiers' training and squad
-- size show on the barracks' tag (TurretTagController).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Barracks = require(RS.Shared.Data.Barracks)
local Poses = require(RS.Shared.Util.SoldierPoses)
local AudioController = require(script.Parent.AudioController)

local SoldierController = {}

local C = Barracks.Client or {}
local ANIM_RADIUS = C.AnimRadius or 140
local BAR_DISTANCE = C.BarDistance or 90
local STRIDE = C.WalkStride or 4
local TICK = 1 / 30
local TAU = math.pi * 2
local JOINTS = { "HipL", "HipR", "Waist", "ShoulderL", "ShoulderR", "Wrist" }
local FALL_POSE = { LX = 0.9, RX = 0.7, LZ = 0.5, RZ = 0.4, WX = 0.25, HL = 0.35, HR = 0.15, WR = 0.6 }
local TIP_SECONDS, FADE_FROM, FADE_TO = 0.34, 0.42, 0.86

local ALLY = Color3.fromRGB(86, 196, 255)
local LOW = Color3.fromRGB(240, 70, 60)

local player = Players.LocalPlayer
local rigs = {}    -- [model] = rig
local dying = {}   -- [rig] = true (stepped every frame)
local holder       -- PlayerGui ScreenGui for the health bars

local function lowFx() return player:GetAttribute("LowFx") == true end
local function serverNow() return workspace:GetServerTimeNow() end

------------------------------------------------------------------ pooled bursts (sparks, dust)
local pool = {}
local function burstAt(kind, pos, dir, color, count)
	local b = pool[kind]
	if not (b and b.A.Parent and b.E.Parent) then
		local a = Instance.new("Attachment")
		a.Name = "SoldierFx_" .. kind
		a.Parent = workspace.Terrain
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		e.Enabled = false
		if kind == "Spark" then
			e.Color = ColorSequence.new(Color3.fromRGB(255, 250, 225), Color3.fromRGB(255, 196, 90))
			e.LightEmission = 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
			e.Lifetime = NumberRange.new(0.12, 0.28)
			e.Speed = NumberRange.new(8, 16)
			e.SpreadAngle = Vector2.new(70, 70)
			e.Drag = 6
			e.Acceleration = Vector3.new(0, -30, 0)
		else -- Dust: a soft puff in the soldier's colour
			e.LightEmission = 0
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.35, 0.7)
			e.Speed = NumberRange.new(2, 5)
			e.SpreadAngle = Vector2.new(180, 60)
			e.Drag = 4
			e.Acceleration = Vector3.new(0, 3, 0)
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-90, 90)
		end
		e.EmissionDirection = Enum.NormalId.Front
		e.Parent = a
		b = { A = a, E = e }
		pool[kind] = b
	end
	if color then b.E.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.35)) end
	b.A.WorldCFrame = CFrame.lookAt(pos, pos + (dir.Magnitude > 1e-3 and dir or Vector3.yAxis))
	b.E:Emit(count)
end

------------------------------------------------------------------ health bar
local function barColor(f)
	if f >= 0.4 then return ALLY end
	return LOW:Lerp(ALLY, f / 0.4)
end

local function makeBar(r)
	local bb = Instance.new("BillboardGui")
	bb.Name = "SoldierHealth"
	bb.Adornee = r.Root
	bb.Size = UDim2.fromScale(2.1 * r.Scale, 0.3 * r.Scale)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.25 * r.Scale, 0)
	bb.MaxDistance = BAR_DISTANCE
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
	back.BorderSizePixel = 0
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 10, 18)
	stroke.Thickness = 1.5
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = ALLY
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	grad.Parent = fill
	bb.Parent = holder
	r.Bar, r.Fill = bb, fill
end

local function refreshBar(r)
	local m = r.Model
	local hp = tonumber(m:GetAttribute("Health")) or 0
	local max = tonumber(m:GetAttribute("MaxHealth")) or 0
	local show = not r.Dead and max > 0 and hp > 0 and hp < max * 0.999
	if show and not r.Bar then makeBar(r) end
	if r.Bar then
		r.Bar.Enabled = show
		if show then
			local f = math.clamp(hp / max, 0, 1)
			r.Fill.Size = UDim2.fromScale(math.max(f, 0.06), 1)
			r.Fill.BackgroundColor3 = barColor(f)
		end
	end
end

------------------------------------------------------------------ rigs
local function resetJoints(r)
	for _, j in pairs(r.Joints) do j.Transform = CFrame.identity end
	r.Active = false
end

local function startDeath(r)
	if r.Dead then return end
	r.Dead = true
	r.DeadAt = os.clock()
	r.DeadCF = r.Root.CFrame
	r.Roll = (math.random() - 0.5) * 0.5
	r.Parts = {}
	for _, d in ipairs(r.Model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= r.Root then table.insert(r.Parts, d) end
	end
	refreshBar(r)
	local cam = workspace.CurrentCamera
	local pos = r.Root.Position
	if cam and (cam.CFrame.Position - pos).Magnitude <= ANIM_RADIUS then
		local body = r.Model:FindFirstChild("Body")
		burstAt("Dust", pos + Vector3.new(0, 0.2 * r.Scale, 0), Vector3.yAxis, body and body.Color or nil, lowFx() and 5 or 10)
		AudioController.PlayAt("SoldierFall", pos)
	end
	dying[r] = true
end

local function stepDeath(r, now)
	local t = now - r.DeadAt
	if not r.Root.Parent then
		dying[r] = nil
		return
	end
	local k = math.clamp(t / TIP_SECONDS, 0, 1)
	local h = r.RootH
	local foot = r.DeadCF * CFrame.new(0, -h, 0)
	r.Root.CFrame = foot * CFrame.Angles(1.45 * k * k, 0, r.Roll * k) * CFrame.new(0, h, 0)
	local out = r.Out
	table.clear(out)
	Poses.Add(out, FALL_POSE, k)
	local J = Poses.Joints(out, r.Scale, r.J)
	for name, j in pairs(r.Joints) do j.Transform = J[name] end
	local fade = math.clamp((t - FADE_FROM) / (FADE_TO - FADE_FROM), 0, 1)
	if fade > 0 then
		for _, p in ipairs(r.Parts) do p.LocalTransparencyModifier = fade end
	end
	if t >= FADE_TO then dying[r] = nil end
end

local function setup(model)
	if not model:IsA("Model") or rigs[model] then return end
	local root = model.PrimaryPart or model:WaitForChild("Root", 5)
	if not root or not model.Parent then return end
	local joints = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then joints[d.Name] = d end
	end
	local scale = model:GetAttribute("Scale") or 1
	local r = {
		Model = model, Root = root, Joints = joints, Scale = scale, Attack = model:GetAttribute("Attack") or "Chop",
		RootH = model:GetAttribute("RootHeight") or 1.15 * scale, Radius = model:GetAttribute("Radius") or 1.1,
		Last = root.Position, Speed = 0, Phase = math.random() * TAU, Seed = math.random() * 10, GuardW = 0,
		Out = {}, J = {}, Active = false,
	}
	rigs[model] = r
	model:GetAttributeChangedSignal("HitAt"):Connect(function()
		local v = model:GetAttribute("HitAt")
		if v and serverNow() - v < 0.6 then
			r.AtkAt = os.clock()
			r.AtkHit = false
			r.FightUntil = os.clock() + 2.5
		end
	end)
	model:GetAttributeChangedSignal("HurtAt"):Connect(function()
		local v = model:GetAttribute("HurtAt")
		if v and serverNow() - v < 0.6 then
			r.HurtAt = os.clock()
			r.FightUntil = os.clock() + 2.5
		end
	end)
	model:GetAttributeChangedSignal("Health"):Connect(function() refreshBar(r) end)
	model:GetAttributeChangedSignal("Dead"):Connect(function()
		if model:GetAttribute("Dead") then startDeath(r) end
	end)
	if model:GetAttribute("Dead") then
		startDeath(r)
	else
		refreshBar(r)
	end
end

local function cleanup(model)
	local r = rigs[model]
	if not r then return end
	rigs[model] = nil
	dying[r] = nil
	if r.Bar then r.Bar:Destroy() end
end

-- the spark where a blow lands: in front of the soldier at a monster's chest, thrown back towards the soldier
local function blowLanded(r)
	local cam = workspace.CurrentCamera
	local cf = r.Root.CFrame
	local pos = cf.Position + cf.LookVector * (r.Radius + 1.0 * r.Scale) + Vector3.new(0, 0.3 * r.Scale, 0)
	if not cam or (cam.CFrame.Position - pos).Magnitude > ANIM_RADIUS then return end
	burstAt("Spark", pos, -cf.LookVector + Vector3.new(0, 0.5, 0), nil, lowFx() and 3 or 6)
	AudioController.PlayAt("SoldierHit", pos)
end

local function animate(r, step, now)
	local pos = r.Root.Position
	local dx, dz = pos.X - r.Last.X, pos.Z - r.Last.Z
	r.Last = pos
	local v = math.sqrt(dx * dx + dz * dz) / math.max(step, 1e-3)
	if v > 60 then v = 0 end -- a jump (moved barracks, streaming): not a walk
	r.Speed += (v - r.Speed) * math.min(1, step * 12)
	local s = r.Scale
	local walk = math.clamp(r.Speed / (7 * s), 0, 1)
	r.Phase = (r.Phase + r.Speed * step / (STRIDE * s) * TAU) % TAU
	local fight = now < (r.FightUntil or 0)
	r.GuardW += ((fight and 1 or 0) - r.GuardW) * math.min(1, step * 6)
	local out = r.Out
	table.clear(out)
	Poses.Add(out, Poses.Guard, r.GuardW * (1 - walk))
	Poses.WalkPose(out, r.Phase, walk)
	if walk < 0.3 then Poses.Idle(out, now, r.Seed) end
	if r.AtkAt then
		local going, landed = Poses.Attack(out, r.Attack, now - r.AtkAt, 1)
		if landed and not r.AtkHit then
			r.AtkHit = true
			blowLanded(r)
		end
		if not going then r.AtkAt = nil end
	end
	if r.HurtAt then
		local k = 1 - (now - r.HurtAt) / Poses.Flinch.Seconds
		if k > 0 then
			Poses.Add(out, Poses.Flinch.Pose, k * k)
		else
			r.HurtAt = nil
		end
	end
	local J = Poses.Joints(out, s, r.J)
	for name, j in pairs(r.Joints) do j.Transform = J[name] end
	r.Active = true
end

------------------------------------------------------------------ barracks: a clang at the gate when a soldier is ready
local watchedBarracks = setmetatable({}, { __mode = "k" })
local function watchBarracks(model)
	if not model:IsA("Model") or watchedBarracks[model] or model:GetAttribute("Kind") ~= "Barracks" then return end
	watchedBarracks[model] = true
	local last = model:GetAttribute("SoldiersAlive") or 0
	model:GetAttributeChangedSignal("SoldiersAlive"):Connect(function()
		local n = model:GetAttribute("SoldiersAlive") or 0
		if n > last then
			local hb = model.PrimaryPart
			local door = hb and hb:FindFirstChild("Door")
			local pos = door and door.WorldPosition or (hb and hb.Position)
			local cam = workspace.CurrentCamera
			if pos and cam and (cam.CFrame.Position - pos).Magnitude <= ANIM_RADIUS then
				AudioController.PlayAt("SoldierReady", pos)
			end
		end
		last = n
	end)
end

function SoldierController:Start()
	-- A ScreenGui, not a Folder: a respawn clears every PlayerGui child but a ResetOnSpawn = false gui, and a Folder
	-- took its billboards with it (no tags or numbers after the first death).
	holder = Instance.new("ScreenGui")
	holder.ResetOnSpawn = false
	holder.Name = "SoldierBars"
	holder.Parent = player:WaitForChild("PlayerGui")

	task.spawn(function()
		local folder = workspace:WaitForChild("Soldiers", 120)
		if not folder then return end
		for _, m in ipairs(folder:GetChildren()) do task.spawn(setup, m) end
		folder.ChildAdded:Connect(function(m) task.spawn(setup, m) end)
		folder.ChildRemoved:Connect(cleanup)
	end)
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed", 120)
		if not placed then return end
		for _, m in ipairs(placed:GetChildren()) do watchBarracks(m) end
		placed.ChildAdded:Connect(watchBarracks)
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for r in pairs(dying) do stepDeath(r, now) end
		acc += dt
		if acc < TICK then return end
		local step = math.min(acc, 0.25)
		acc = 0
		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position
		for model, r in pairs(rigs) do
			if not model.Parent or not r.Root.Parent then
				cleanup(model)
			elseif not r.Dead then
				if (r.Root.Position - camPos).Magnitude > ANIM_RADIUS then
					if r.Active then resetJoints(r) end
					r.Last = r.Root.Position
					r.AtkAt, r.HurtAt = nil, nil
				else
					local ok, err = pcall(animate, r, step, now)
					if not ok then
						warn("[SoldierController] " .. tostring(err))
						cleanup(model)
					end
				end
			end
		end
	end)
end

return SoldierController
