-- EnemyAnimController: cheap client-side walk animation for enemies.
-- EnemyModels builds every enemy as an anchored, invisible Root (moved by the server) with Motor6D joints
-- tagged with attributes (Anim, Amp, Ph, Dir, Freq). Here those joints are animated by changing their C0
-- locally (the server never touches C0 after creation, so nothing fights replication):
--   Body    per-rig pose: Walk (bob + waddle, heavier for bosses), Hop (arcs + squash & stretch),
--           Fly / Float (hover + sway), Slither (small wave)
--   Swing   legs / arms about X        Skitter  bug legs about Y      Nod   heads
--   Flap    wings about Z (Dir = side)  Sway     tails / ears          Orbit swarm members / shards
--   Wiggle  serpent segments            Snap     crab claws
-- Walk speed comes from comparing Root positions between updates. Only enemies within RADIUS of the
-- camera are animated (30 Hz within NEAR, 15 Hz beyond); joints snap back to rest when out of range.
local RunService = game:GetService("RunService")

-- Hit-stop: animation time comes from HitStopController's visual clock (runs slow during a hit-stop).
local HitStop = require(script.Parent.HitStopController)
local timeScale = 1

local RADIUS = 150
local NEAR = 70
local TICK = 1 / 30
local TAU = math.pi * 2

local EnemyAnimController = {}

local rigs = {} -- model -> rig
local slots = 0

local function setup(model)
	if not model:IsA("Model") or rigs[model] then
		return
	end
	local root = model:WaitForChild("Root", 5)
	local body = model:WaitForChild("Body", 5)
	if not root or not body or not model.Parent then
		return
	end
	slots += 1
	local r = {
		Model = model,
		Root = root,
		Body = body,
		Kind = model:GetAttribute("Rig") or "Walk",
		Heavy = model:GetAttribute("Heavy") == true,
		Squash = model:GetAttribute("Squash") == true,
		S = model:GetAttribute("Scale") or root.Size.X / 2,
		Stride = model:GetAttribute("Stride") or 5,
		Phase = math.random(),
		T0 = math.random() * 10,
		Slot = slots % 2,
		Last = root.Position,
		Speed = 0,
		Pending = 0,
		Active = false,
		Joints = {},
	}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d:GetAttribute("Anim") then
			local j = {
				M = d,
				C0 = d.C0,
				C1 = d.C1,
				Anim = d:GetAttribute("Anim"),
				Amp = d:GetAttribute("Amp") or 0.5,
				Ph = d:GetAttribute("Ph") or 0,
				Dir = d:GetAttribute("Dir") or 1,
				Freq = d:GetAttribute("Freq") or 6,
			}
			table.insert(r.Joints, j)
			if j.Anim == "Body" then
				r.BodyJoint = j
			end
		end
	end
	if r.Squash then
		r.BodySize = body.Size
	end
	rigs[model] = r
end

local function reset(r)
	for _, j in ipairs(r.Joints) do
		j.M.C0 = j.C0
	end
	if r.Squash and r.BodyJoint then
		r.Body.Size = r.BodySize
		r.BodyJoint.M.C1 = r.BodyJoint.C1
	end
	r.Active = false
end

-- Hop squash & stretch: resize the Body (pivot stays on its bottom).
local function squash(r, sy)
	local sx = 1 / math.sqrt(sy)
	local base = r.BodySize
	r.Body.Size = Vector3.new(base.X * sx, base.Y * sy, base.Z * sx)
	local j = r.BodyJoint
	j.M.C1 = j.C1 + Vector3.new(0, base.Y * (1 - sy) / 2, 0)
end

local function bodyPose(r, j, w, tt, move)
	local s = r.S
	local kind = r.Kind
	if kind == "Walk" then
		local step = math.abs(math.sin(w))
		local breathe = math.sin(tt * 2) * 0.03 * s
		if r.Heavy then
			-- heavy stomp: drops hard on each footfall, leans into the walk
			local bob = (1 - (1 - step) ^ 2) * j.Amp * 1.6 * s * move
			return CFrame.new(0, bob + breathe, 0) * CFrame.Angles(-0.06 * move, 0, math.sin(w) * 0.05 * move)
		end
		return CFrame.new(0, step * j.Amp * s * move + breathe, 0) * CFrame.Angles(-0.04 * move, 0, math.sin(w) * 0.09 * move)
	elseif kind == "Hop" then
		local f = r.Phase -- 0..1 per hop
		local air = math.sin(f * math.pi)
		if r.Squash then
			local sy = 1 + (air - 0.3) * 0.3 * move + math.sin(tt * 3) * 0.04 * (1 - move)
			squash(r, sy)
		end
		local pitch = (f - 0.5) * 0.3 * move
		return CFrame.new(0, air * j.Amp * s * move, 0) * CFrame.Angles(pitch, 0, 0)
	elseif kind == "Fly" then
		return CFrame.new(0, math.sin(tt * 2.2) * 0.35 * s, 0)
			* CFrame.Angles(math.sin(tt * 1.7) * 0.06 - 0.12 * move, 0, math.sin(tt * 1.3) * 0.08)
	elseif kind == "Float" then
		return CFrame.new(0, math.sin(tt * 1.6) * 0.45 * s, 0)
			* CFrame.Angles(-0.12 * move, 0, math.sin(tt * 1.1) * 0.1)
	elseif kind == "Slither" then
		return CFrame.new(0, math.abs(math.sin(tt * 5)) * j.Amp * s, 0)
			* CFrame.Angles(0, math.sin(tt * 5 + 1.2) * 0.15 * (0.35 + 0.65 * move), 0)
	end
	return nil
end

local function animate(r, dt, t, pos)
	local delta = pos - r.Last
	r.Last = pos
	local hs = Vector3.new(delta.X, 0, delta.Z).Magnitude / math.max(dt, 1e-3)
	if hs > 80 then
		hs = 0 -- teleported (spawn / pivot), not walking
	end
	r.Speed += (hs - r.Speed) * math.min(1, dt * 8)
	local s = r.S
	local move = math.clamp(r.Speed / (2.5 * math.max(s, 0.6)), 0, 1)
	local stride = r.Stride * math.max(s, 0.5) ^ 0.75
	r.Phase = (r.Phase + r.Speed * dt * timeScale / stride) % 1
	local w = r.Phase * TAU
	local tt = t + r.T0
	r.Active = true
	for _, j in ipairs(r.Joints) do
		local a = j.Anim
		local x
		if a == "Swing" then
			x = CFrame.Angles(math.sin(w + j.Ph) * j.Amp * move, 0, 0)
		elseif a == "Skitter" then
			x = CFrame.Angles(0, math.sin(w * 2 + j.Ph) * j.Amp * move, 0)
		elseif a == "Nod" then
			x = CFrame.Angles(math.sin(w * 2 + j.Ph) * j.Amp * move + math.sin(tt * 2) * 0.04, 0, 0)
		elseif a == "Flap" then
			x = CFrame.Angles(0, 0, math.sin(tt * j.Freq + j.Ph) * j.Amp * j.Dir)
		elseif a == "Sway" then
			x = CFrame.Angles(0, math.sin(tt * 3 + j.Ph) * j.Amp * (0.4 + 0.6 * move), 0)
		elseif a == "Orbit" then
			x = CFrame.new(0, math.sin(tt * 3 + j.Ph) * 0.3 * s, 0) * CFrame.Angles(0, (tt * j.Amp + j.Ph) % TAU, 0)
		elseif a == "Wiggle" then
			x = CFrame.Angles(0, math.sin(tt * 5 - j.Ph) * j.Amp * (0.35 + 0.65 * move), 0)
		elseif a == "Snap" then
			x = CFrame.Angles(-math.abs(math.sin(tt * 4 + j.Ph)) * j.Amp, 0, 0)
		elseif a == "Body" then
			x = bodyPose(r, j, w, tt, move)
		end
		if x then
			j.M.C0 = j.C0 * x
		end
	end
end

function EnemyAnimController:Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", 60)
		if not folder then
			return
		end
		for _, m in ipairs(folder:GetChildren()) do
			task.spawn(setup, m)
		end
		folder.ChildAdded:Connect(function(m)
			task.spawn(setup, m)
		end)
		folder.ChildRemoved:Connect(function(m)
			rigs[m] = nil
		end)
	end)

	local acc, tick = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		local step = math.min(acc, 0.25)
		acc = 0
		tick += 1
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local camPos = cam.CFrame.Position
		local t = HitStop.Clock()
		timeScale = HitStop.TimeScale()
		for model, r in pairs(rigs) do
			if not model.Parent or not r.Root.Parent then
				rigs[model] = nil
			else
				local pos = r.Root.Position
				local dist = (pos - camPos).Magnitude
				if dist > RADIUS then
					if r.Active then
						reset(r)
					end
					r.Last = pos
					r.Pending = 0
				elseif dist > NEAR and (tick + r.Slot) % 2 == 1 then
					r.Pending += step -- half rate when farther away
				else
					animate(r, step + r.Pending, t, pos)
					r.Pending = 0
				end
			end
		end
	end)
end

return EnemyAnimController
