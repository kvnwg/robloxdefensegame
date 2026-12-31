-- TurretAimController: makes placed turrets look alive on this client. The server never moves turret
-- heads; when a turret targets/fires it sets model attributes AimAt (Vector3) and AimTime (server
-- time). This controller smoothly turns each turret's Head (yaw, around Head.YawPivot) and Barrel
-- (pitch, around Barrel.PitchPivot) toward the aim point every frame, kicks the barrel back on each
-- shot (Remotes.TurretFx): barrel kickback + upward kick, head pushed back with a quick yaw shake.
-- With no recent target the head scans: it turns to a random point within ScanArc of the last aim
-- direction, pauses there, then picks the next one (Data.Fx.TurretLife).
-- Turrets with model attribute Powered = true (server: the owner has a turret-boosting augment;
-- PoweredBy = the augment effect) get a soft pulsing neon ring at the base + a PointLight in the
-- augment colour (Data.Fx.Powered). Rings/lights are client-only parts in workspace.ClientFx.
-- Only turrets within RADIUS of the camera are animated; those past NEAR update at FAR_HZ.
-- Head attributes from ItemModels: NoPitch (bool), PitchBias (degrees).
-- Moving parts of the signature designs (Util.TurretDesigns): any Model in a turret with attribute Spin (deg/s),
-- Swing (deg amplitude, SwingSpeed rad/s) or Bob (studs, BobSpeed rad/s) turns / swings about SpinAxis (its
-- PrimaryPart's space, default Y) or floats up and down, carried by the base, head or barrel it sits in.
-- New turrets (model attribute Act): only YawPivot and PitchPivot are turned here; TurretShowController poses the rest.
-- Manning (Controllers.ManningController): the turret you man points straight at your aim every frame (SetManned,
-- PoseNow right after the camera); other players' manned turrets follow AimAt as usual. YawOf gives a head's yaw.

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(RS.Shared.Data.Fx)
local LIFE = Fx.TurretLife
local POWER = Fx.Powered

local RADIUS = 200
local NEAR = 80
local FAR_HZ = 12
local IDLE_AFTER = 2.5 -- seconds without a shot before idle scanning
local YAW_RATE = 9 -- smoothing rates (1/s) while engaged
local PITCH_RATE = 7
local MIN_PITCH, MAX_PITCH = math.rad(-25), math.rad(40)
local TAU = math.pi * 2
local rng = Random.new()

local TurretAimController = {}

local states = {} -- [model] = state
local captureGroups -- defined below capture's helpers
local placedFolder

-- Animated groups (Spin / Swing / Bob). Their parts are taken out of the head/barrel lists and moved by
-- their group instead, relative to the frame (base, head, barrel or an outer group) they sit in.
local function isAnimated(g)
	return g:IsA("Model") and g.PrimaryPart ~= nil
		and (g:GetAttribute("Spin") ~= nil or g:GetAttribute("Swing") ~= nil or g:GetAttribute("Bob") ~= nil)
end

captureGroups = function(model, head, barrel, yawCF, pitchCF, inBarrel, st)
	local list, byModel = {}, {}
	for _, g in ipairs(model:GetDescendants()) do
		if isAnimated(g) then
			local depth, outer, a = 0, nil, g.Parent
			while a and a ~= model do
				if not outer and isAnimated(a) then outer = a end
				depth += 1
				a = a.Parent
			end
			local axis = g:GetAttribute("SpinAxis")
			local e = {
				Model = g, Depth = depth, OuterModel = outer, Parts = {}, Off = {},
				Spin = g:GetAttribute("Spin"), Swing = g:GetAttribute("Swing"),
				SwingSpeed = g:GetAttribute("SwingSpeed") or 2, Bob = g:GetAttribute("Bob"),
				BobSpeed = g:GetAttribute("BobSpeed") or 1.6, Phase = math.random() * 10,
				Axis = typeof(axis) == "Vector3" and axis.Magnitude > 0 and axis.Unit or Vector3.yAxis,
			}
			byModel[g] = e
			table.insert(list, e)
		end
	end
	if #list == 0 then return nil end
	table.sort(list, function(a, b) return a.Depth < b.Depth end)
	-- each part belongs to its innermost animated ancestor
	local owner = {}
	for _, e in ipairs(list) do
		for _, d in ipairs(e.Model:GetDescendants()) do
			if d:IsA("BasePart") then owner[d] = e end
		end
	end
	local yawInv = yawCF:Inverse()
	local hbInv = st.Hitbox.CFrame:Inverse()
	for _, e in ipairs(list) do
		local pv = e.Model.PrimaryPart.CFrame
		e.Outer = e.OuterModel and byModel[e.OuterModel]
		if e.Outer then
			e.Frame = "group"
			e.PivotRel = e.Outer.Model.PrimaryPart.CFrame:Inverse() * pv
		elseif barrel and pitchCF and e.Model:IsDescendantOf(barrel) then
			e.Frame = "pitch"
			e.PivotRel = pitchCF:Inverse() * pv
		elseif e.Model:IsDescendantOf(head) then
			e.Frame = "yaw"
			e.PivotRel = yawInv * pv
		else
			e.Frame = "base"
			e.PivotRel = hbInv * pv
		end
		local inv = pv:Inverse()
		for d, o in pairs(owner) do
			if o == e then
				table.insert(e.Parts, d)
				table.insert(e.Off, inv * d.CFrame)
			end
		end
	end
	-- drop grouped parts from the plain head/barrel lists
	for _, key in ipairs({ { "YawParts", "YawOff" }, { "PitchParts", "PitchOff" } }) do
		local ps, os_ = st[key[1]], st[key[2]]
		for i = #ps, 1, -1 do
			if owner[ps[i]] then
				table.remove(ps, i)
				table.remove(os_, i)
			end
		end
	end
	return list
end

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
	local muzzle = yawP:FindFirstChild("Muzzle")
	st.MuzzleLocal = muzzle and muzzle.Position or Vector3.zero
	if model:GetAttribute("Act") then
		-- a new turret: only the two pivots turn here, TurretShowController hangs its parts on them
		st.YawParts, st.YawOff = { yawP }, { CFrame.identity }
		if pitchP then
			st.PitchRel = yawInv * pitchP.CFrame
			st.PitchParts, st.PitchOff = { pitchP }, { CFrame.identity }
		end
		return st
	end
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
	st.Groups = captureGroups(model, head, barrel, yawCF, pitchP and pitchP.CFrame, inBarrel, st)
	return st
end

local function track(model)
	if states[model] or not model:IsA("Model") or model:GetAttribute("Category") ~= "Turret" then return end
	local st = capture(model)
	if st then states[model] = st end
end

------------------------------------------------------------------ augment-powered glow
local fxFolder
local function getFolder()
	if not fxFolder or not fxFolder.Parent then
		fxFolder = workspace:FindFirstChild("ClientFx")
		if not fxFolder then
			fxFolder = Instance.new("Folder")
			fxFolder.Name = "ClientFx"
			fxFolder.Parent = workspace
		end
	end
	return fxFolder
end

local function powerColor(model)
	return POWER.Colors[model:GetAttribute("PoweredBy") or ""] or POWER.Default
end

local function dropRing(st)
	if st.Ring then
		st.Ring:Destroy()
		st.Ring, st.Light, st.RingBy = nil, nil, nil
	end
end

local function makeRing(st)
	local hb = st.Hitbox
	local d = math.max(hb.Size.X, hb.Size.Z) + POWER.RingPad
	local ring = Instance.new("Part")
	ring.Name = "PoweredRing"
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Size = Vector3.new(POWER.RingThickness, d, d)
	ring.CFrame = hb.CFrame * CFrame.new(0, -hb.Size.Y / 2 + POWER.RingThickness / 2 + 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local light = Instance.new("PointLight")
	light.Range = POWER.LightRange
	light.Shadows = false
	light.Enabled = false
	light.Parent = ring
	ring.Parent = getFolder()
	st.Ring, st.Light = ring, light
	st.RingBy = nil
end

-- Runs ~15 times a second over every tracked turret.
local function updatePowered(now, camPos)
	local lights = 0
	for m, st in pairs(states) do
		local on = m.Parent ~= nil and m:GetAttribute("Powered") == true
		if on and not st.Ring then
			makeRing(st)
		elseif not on and st.Ring then
			dropRing(st)
		end
		local ring = st.Ring
		if ring then
			local by = m:GetAttribute("PoweredBy") or ""
			if st.RingBy ~= by then
				st.RingBy = by
				local c = powerColor(m)
				ring.Color = c
				st.Light.Color = c
			end
			local dist = (st.Hitbox.Position - camPos).Magnitude
			if dist <= RADIUS then
				local a = (math.sin(now * POWER.PulseSpeed + st.Phase) + 1) / 2
				local tr = POWER.RingTransparency
				ring.Transparency = tr[2] + (tr[1] - tr[2]) * a
				local useLight = dist <= POWER.LightDistance and lights < POWER.MaxLights
				if useLight then
					lights += 1
					local b = POWER.LightBrightness
					st.Light.Brightness = b[1] + (b[2] - b[1]) * a
				end
				st.Light.Enabled = useLight
			else
				st.Light.Enabled = false
			end
		end
	end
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

-- Idle scan: hold at a point, then turn to a new random point within ScanArc of the last aim yaw.
local function scan(st, now)
	if st.ScanMode == nil then
		st.ScanMode = "hold"
		st.ScanUntil = now + rng:NextNumber(LIFE.ScanPauseMin, LIFE.ScanPauseMax)
		st.ScanYaw = st.Yaw
		st.ScanPitch = 0
	end
	if st.ScanMode == "hold" and now >= st.ScanUntil then
		st.ScanMode = "move"
		local nextYaw
		for _ = 1, 4 do
			nextYaw = st.LastYaw + rng:NextNumber(-LIFE.ScanArc, LIFE.ScanArc)
			if math.abs(wrap(nextYaw - st.Yaw)) > LIFE.ScanArc * 0.35 then
				break
			end
		end
		st.ScanYaw = nextYaw
		st.ScanPitch = rng:NextNumber(-LIFE.ScanPitch, LIFE.ScanPitch)
	elseif st.ScanMode == "move" and math.abs(wrap(st.ScanYaw - st.Yaw)) < 0.05 then
		st.ScanMode = "hold"
		st.ScanUntil = now + rng:NextNumber(LIFE.ScanPauseMin, LIFE.ScanPauseMax)
	end
	return st.ScanYaw, st.NoPitch and 0 or (st.PitchBias * 0.5 + st.ScanPitch)
end

local function step(st, dt, now, serverNow)
	local m = st.Model
	local rest = st.Hitbox.CFrame * st.YawRel

	-- pick the aim point: your own aim while you man it, a shot seen on this client, else the replicated attribute
	local target
	if st.ManAim then
		target = st.ManAim
	elseif st.LocalAim and now - st.LocalAimAt < IDLE_AFTER then
		target = st.LocalAim
	else
		local a, t = m:GetAttribute("AimAt"), m:GetAttribute("AimTime")
		if typeof(a) == "Vector3" and type(t) == "number" and serverNow - t < IDLE_AFTER then target = a end
	end

	local tYaw, tPitch, rate
	if target then
		tYaw = yawTo(rest, target)
		st.LastYaw = tYaw
		st.ScanMode = nil
		rate = YAW_RATE
		tPitch = 0
		if st.PitchRel and not st.NoPitch then
			local pp = rest * CFrame.Angles(0, tYaw, 0) * st.PitchRel
			local d = pp:PointToObjectSpace(target)
			tPitch = math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)) + st.PitchBias, MIN_PITCH, MAX_PITCH)
		end
	else
		-- idle scan: turn to a point, pause, turn to the next
		tYaw, tPitch = scan(st, now)
		rate = LIFE.ScanRate
	end

	if st.ManAim then
		st.Yaw, st.Pitch = wrap(tYaw), tPitch -- manned: the gun is where you look, no smoothing
	else
		st.Yaw = wrap(st.Yaw + wrap(tYaw - st.Yaw) * (1 - math.exp(-rate * dt)))
		st.Pitch += (tPitch - st.Pitch) * (1 - math.exp(-PITCH_RATE * dt))
	end
	if st.FreshRecoil then
		st.FreshRecoil = false -- show the full kick on the shot frame
	else
		st.Recoil *= math.exp(-LIFE.RecoilDecay * dt)
	end
	if st.Recoil < 0.01 then
		st.Recoil = 0
	end

	local r = st.Recoil
	local shake = r > 0 and math.sin(now * LIFE.HeadShakeFreq + st.Phase) * LIFE.HeadShake * r or 0
	local yawCF = rest * CFrame.Angles(0, st.Yaw + shake, 0) * CFrame.new(0, 0, r * LIFE.HeadKick)
	for i, p in ipairs(st.YawParts) do
		table.insert(parts, p)
		table.insert(cframes, yawCF * st.YawOff[i])
	end
	local pitchCF
	if st.PitchRel then
		pitchCF = yawCF * st.PitchRel * CFrame.Angles(st.Pitch + r * LIFE.RecoilPitch, 0, 0) * CFrame.new(0, 0, r * LIFE.RecoilDist)
		for i, p in ipairs(st.PitchParts) do
			table.insert(parts, p)
			table.insert(cframes, pitchCF * st.PitchOff[i])
		end
	end
	if st.Groups then
		for _, g in ipairs(st.Groups) do
			local frame = g.Frame == "pitch" and pitchCF or g.Frame == "yaw" and yawCF
				or g.Frame == "group" and g.Outer.CF or st.Hitbox.CFrame
			local cf = frame * g.PivotRel
			local tt = now + g.Phase
			if g.Spin then cf *= CFrame.fromAxisAngle(g.Axis, math.rad(g.Spin) * tt) end
			if g.Swing then cf *= CFrame.fromAxisAngle(g.Axis, math.rad(g.Swing) * math.sin(tt * g.SwingSpeed)) end
			if g.Bob then cf *= CFrame.new(0, math.sin(tt * g.BobSpeed) * g.Bob, 0) end
			g.CF = cf
			for i, p in ipairs(g.Parts) do
				table.insert(parts, p)
				table.insert(cframes, cf * g.Off[i])
			end
		end
	end
end

-- A shot was fired from `from`: find the turret whose muzzle (turned toward the first target) is
-- there, aim it instantly and kick its barrel back.
local function onShot(from, targets, projectile)
	if typeof(from) ~= "Vector3" or type(targets) ~= "table" or projectile == "Mine" then return end
	local to = targets[1]
	if typeof(to) ~= "Vector3" then return end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - from).Magnitude > RADIUS then return end
	local best, bestD = nil, 1.5
	for _, st in pairs(states) do
		if st.Hitbox.Parent and (st.Hitbox.Position - from).Magnitude < 8 * math.max(1, st.Hitbox.Size.X / 4) then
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
		best.FreshRecoil = true
		best.ScanMode = nil
		-- catch most of the way up at once so the shot leaves from where the barrel points
		local rest = best.Hitbox.CFrame * best.YawRel
		best.Yaw = wrap(best.Yaw + wrap(yawTo(rest, to) - best.Yaw) * 0.7)
		best.Acc = math.huge -- update this frame even if far
	end
end

---------------------------------------------------------------- manning (Controllers.ManningController)
-- point: where the gunner aims (the gun turns to it at once, every frame); nil: back to normal.
function TurretAimController.SetManned(model, point)
	if not states[model] then track(model) end
	local st = states[model]
	if not st then return end
	st.ManAim = point
	if point == nil then
		st.PosedAt = nil
		st.ScanMode = nil
	end
end

-- Poses one turret now (called right after the camera moves, so the gun never trails the crosshair).
function TurretAimController.PoseNow(model, dt)
	local st = states[model]
	if not st or not st.Hitbox.Parent then return end
	table.clear(parts)
	table.clear(cframes)
	st.Acc = 0
	step(st, math.clamp(dt or 0, 0, 0.25), os.clock(), workspace:GetServerTimeNow())
	st.PosedAt = os.clock()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	table.clear(parts)
	table.clear(cframes)
end

-- A turret model that isn't a placed turret itself but turns like one (TurretFx.Copies: what a Copycat has become).
function TurretAimController.Track(model)
	track(model)
	if states[model] then states[model].Loose = true end
end
function TurretAimController.Untrack(model)
	local st = states[model]
	if st then dropRing(st) end
	states[model] = nil
end

-- The head's yaw (radians, 0 = the turret's front, turning left is positive), nil if the turret isn't animated here.
function TurretAimController.YawOf(model)
	local st = states[model]
	return st and st.Yaw or nil
end

function TurretAimController:Start()
	task.spawn(function()
		placedFolder = workspace:WaitForChild("Placed", math.huge)
		placedFolder.ChildAdded:Connect(function(m)
			task.defer(track, m)
		end)
		placedFolder.ChildRemoved:Connect(function(m)
			local st = states[m]
			if st then dropRing(st) end
			states[m] = nil
		end)
		for _, m in ipairs(placedFolder:GetChildren()) do track(m) end
		-- safety rescan (streaming / late attributes)
		while true do
			task.wait(2)
			for m, st in pairs(states) do
				if m.Parent ~= placedFolder and not st.Loose then
					dropRing(st)
					states[m] = nil
				end
			end
			for _, m in ipairs(placedFolder:GetChildren()) do track(m) end
		end
	end)

	local remotes = RS:WaitForChild("Remotes")
	local fx = remotes:WaitForChild("TurretFx", 30)
	if fx then fx.OnClientEvent:Connect(onShot) end

	local powerAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or next(states) == nil then return end
		local camPos = cam.CFrame.Position
		local now = os.clock()
		local serverNow = workspace:GetServerTimeNow()
		powerAcc += dt
		if powerAcc >= 1 / 15 then
			powerAcc = 0
			updatePowered(now, camPos)
		end
		table.clear(parts)
		table.clear(cframes)
		for _, st in pairs(states) do
			local hb = st.Hitbox
			if st.ManAim and st.PosedAt and now - st.PosedAt < 0.1 then
				-- posed by ManningController after the camera (PoseNow)
			elseif hb.Parent then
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
