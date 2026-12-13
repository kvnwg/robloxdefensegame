-- TurretAimController: makes placed turrets look alive on this client. The server never moves turret
-- heads; when a turret targets/fires it sets model attributes AimAt (Vector3) and AimTime (server
-- time). This controller smoothly turns each turret's Head (yaw, around Head.YawPivot) and Barrel
-- (pitch, around Barrel.PitchPivot) toward the aim point every frame, kicks the barrel back on each
-- shot (Remotes.TurretFx) and, with no recent target, slowly sweeps the head (idle scan).
-- Only turrets within RADIUS of the camera are animated; those past NEAR update at FAR_HZ.
-- Head attributes from ItemModels: NoPitch (bool), PitchBias (degrees).

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RADIUS = 200
local NEAR = 80
local FAR_HZ = 12
local IDLE_AFTER = 2.5 -- seconds without a shot before idle scanning
local YAW_RATE = 9 -- smoothing rates (1/s) while engaged
local IDLE_RATE = 2
local PITCH_RATE = 7
local MIN_PITCH, MAX_PITCH = math.rad(-25), math.rad(40)
local RECOIL_DIST = 0.35
local TAU = math.pi * 2

local TurretAimController = {}

local states = {} -- [model] = state
local placedFolder

local function capture(model)
	local hb = model.PrimaryPart
	local head = model:FindFirstChild("Head")
	local yawP = head and head:IsA("Model") and head.PrimaryPart
	if not hb or not yawP then return nil end
	local barrel = head:FindFirstChild("Barrel")
	local pitchP = barrel and barrel:IsA("Model") and barrel.PrimaryPart
	local yawCF = yawP.CFrame
	local yawInv = yawCF:Inverse()
	local st = {
		Model = model, Hitbox = hb, YawRel = hb.CFrame:ToObjectSpace(yawCF),
		YawParts = {}, YawOff = {}, PitchParts = {}, PitchOff = {},
		Yaw = 0, Pitch = 0, Recoil = 0, Acc = 0, LastYaw = 0,
		Phase = math.random() * TAU,
		NoPitch = head:GetAttribute("NoPitch") == true,
		PitchBias = math.rad(tonumber(head:GetAttribute("PitchBias")) or 0),
	}
	local inBarrel = {}
	if pitchP then
		st.PitchRel = yawInv * pitchP.CFrame
		local pinv = pitchP.CFrame:Inverse()
		for _, d in ipairs(barrel:GetDescendants()) do
			if d:IsA("BasePart") then
				inBarrel[d] = true
				table.insert(st.PitchParts, d)
				table.insert(st.PitchOff, pinv * d.CFrame)
			end
		end
	end
	for _, d in ipairs(head:GetDescendants()) do
		if d:IsA("BasePart") and not inBarrel[d] then
			table.insert(st.YawParts, d)
			table.insert(st.YawOff, yawInv * d.CFrame)
		end
	end
	local muzzle = yawP:FindFirstChild("Muzzle")
	st.MuzzleLocal = muzzle and muzzle.Position or Vector3.zero
	return st
end

local function track(model)
	if states[model] or not model:IsA("Model") or model:GetAttribute("Category") ~= "Turret" then return end
	local st = capture(model)
	if st then states[model] = st end
end

-- The yaw (relative to the rest pose) that faces a world point.
local function yawTo(restCF, pos)
	local lp = restCF:PointToObjectSpace(pos)
	return math.atan2(-lp.X, -lp.Z)
end

local function wrap(a)
	return (a + math.pi) % TAU - math.pi
end

local parts, cframes = {}, {}

local function step(st, dt, now, serverNow)
	local m = st.Model
	local rest = st.Hitbox.CFrame * st.YawRel

	-- pick the aim point: a shot seen on this client, else the replicated attribute
	local target
	if st.LocalAim and now - st.LocalAimAt < IDLE_AFTER then
		target = st.LocalAim
	else
		local a, t = m:GetAttribute("AimAt"), m:GetAttribute("AimTime")
		if typeof(a) == "Vector3" and type(t) == "number" and serverNow - t < IDLE_AFTER then target = a end
	end

	local tYaw, tPitch, rate
	if target then
		tYaw = yawTo(rest, target)
		st.LastYaw = tYaw
		rate = YAW_RATE
		tPitch = 0
		if st.PitchRel and not st.NoPitch then
			local pp = rest * CFrame.Angles(0, tYaw, 0) * st.PitchRel
			local d = pp:PointToObjectSpace(target)
			tPitch = math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)) + st.PitchBias, MIN_PITCH, MAX_PITCH)
		end
	else
		-- idle scan: a slow sweep around the last aim direction
		tYaw = st.LastYaw + math.sin(now * 0.35 + st.Phase) * 0.9
		tPitch = st.NoPitch and 0 or (st.PitchBias * 0.5 + math.sin(now * 0.5 + st.Phase) * 0.06)
		rate = IDLE_RATE
	end

	st.Yaw = wrap(st.Yaw + wrap(tYaw - st.Yaw) * (1 - math.exp(-rate * dt)))
	st.Pitch += (tPitch - st.Pitch) * (1 - math.exp(-PITCH_RATE * dt))
	st.Recoil = math.max(0, st.Recoil - dt * 7)

	local yawCF = rest * CFrame.Angles(0, st.Yaw, 0)
	for i, p in ipairs(st.YawParts) do
		table.insert(parts, p)
		table.insert(cframes, yawCF * st.YawOff[i])
	end
	if st.PitchRel then
		local pitchCF = yawCF * st.PitchRel * CFrame.Angles(st.Pitch, 0, 0) * CFrame.new(0, 0, st.Recoil * RECOIL_DIST)
		for i, p in ipairs(st.PitchParts) do
			table.insert(parts, p)
			table.insert(cframes, pitchCF * st.PitchOff[i])
		end
	end
end

-- A shot was fired from `from`: find the turret whose muzzle (turned toward the first target) is
-- there, aim it instantly and kick its barrel back.
local function onShot(from, targets, projectile)
	if typeof(from) ~= "Vector3" or type(targets) ~= "table" or projectile == "Mine" or projectile == "Slash" then return end
	local to = targets[1]
	if typeof(to) ~= "Vector3" then return end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - from).Magnitude > RADIUS then return end
	local best, bestD = nil, 1.5
	for _, st in pairs(states) do
		if st.Hitbox.Parent and (st.Hitbox.Position - from).Magnitude < 8 then
			local rest = st.Hitbox.CFrame * st.YawRel
			local muzzle = (rest * CFrame.Angles(0, yawTo(rest, to), 0) * CFrame.new(st.MuzzleLocal)).Position
			local d = (muzzle - from).Magnitude
			if d < bestD then best, bestD = st, d end
		end
	end
	if best then
		best.LocalAim = to
		best.LocalAimAt = os.clock()
		best.Recoil = 1
		-- catch most of the way up at once so the shot leaves from where the barrel points
		local rest = best.Hitbox.CFrame * best.YawRel
		best.Yaw = wrap(best.Yaw + wrap(yawTo(rest, to) - best.Yaw) * 0.7)
		best.Acc = math.huge -- update this frame even if far
	end
end

function TurretAimController:Start()
	task.spawn(function()
		placedFolder = workspace:WaitForChild("Placed", math.huge)
		placedFolder.ChildAdded:Connect(function(m)
			task.defer(track, m)
		end)
		placedFolder.ChildRemoved:Connect(function(m)
			states[m] = nil
		end)
		for _, m in ipairs(placedFolder:GetChildren()) do track(m) end
		-- safety rescan (streaming / late attributes)
		while true do
			task.wait(2)
			for m in pairs(states) do
				if m.Parent ~= placedFolder then states[m] = nil end
			end
			for _, m in ipairs(placedFolder:GetChildren()) do track(m) end
		end
	end)

	local remotes = RS:WaitForChild("Remotes")
	local fx = remotes:WaitForChild("TurretFx", 30)
	if fx then fx.OnClientEvent:Connect(onShot) end

	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or next(states) == nil then return end
		local camPos = cam.CFrame.Position
		local now = os.clock()
		local serverNow = workspace:GetServerTimeNow()
		table.clear(parts)
		table.clear(cframes)
		for _, st in pairs(states) do
			local hb = st.Hitbox
			if hb.Parent then
				local dist = (hb.Position - camPos).Magnitude
				if dist <= RADIUS then
					st.Acc += dt
					if dist <= NEAR or st.Acc >= 1 / FAR_HZ then
						local stepDt = math.min(st.Acc, 0.25)
						st.Acc = 0
						step(st, stepDt, now, serverNow)
					end
				else
					st.Acc = 0
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return TurretAimController
