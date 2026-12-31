-- ManningService: a player mans one of their own placed turrets (user request 2026-12-16: "u should be able to press e
-- on a turret to man that turret. and press e to dismount. when manning -ur automatically and only in first person, u
-- shoot 1.5x faster and do 1.5x more damage"). Tuning: Data.Manning. Client: Controllers.ManningController.
--
-- Getting on (remote ManRequest "Mount", placed id): your own turret, right beside it (Manning.Reach; a roof turret
-- from right under it, Manning.Roof), nobody else on it, you alive, a run on. You are anchored behind its gun (the seat) facing where
-- it faces. While you are on it, TurretService fires it only while you hold the trigger, at what you aim at,
-- Manning.FireRateMult as often and Manning.DamageMult as hard (TurretService:SetManned).
-- Aim (remote ManAim, unreliable, about 15 a second): the eye, the look direction and whether the trigger is held.
-- After each manned shot the gunner gets ManShot (unreliable): hits, kills (the hitmarker).
-- Getting off (ManRequest "Dismount", or by itself): you die or leave, the turret goes (destroyed, sold, picked up,
-- moved, fell), the run ends, or you are no longer at the gun. You are put down beside the turret on its floor.
--
-- The human cannonball (its Act has Rider): you sit in its barrel, and the shot is you (Services.HumanShot flies you and
-- puts you down; m.Ride, called by its act). With a way of its own (Act.Pilot) you stay on it: m.Trip, out and back on a rope.
--
-- A turret with a way of its own (its Act has Pilot): the same getting on and off, but what the player does there is
-- Services.PilotService's; they stand where Act.Pilot.Seat says, and ManAim doesn't count.
--
-- Attributes: player Manning = placed id, ManningRange = the turret's range (studs); turret model MannedBy = user id,
-- ManPivot = its yaw axis point (hitbox space), ManSeat = the gunner's root part offset from it (yaw-axis space, the
-- gun at rest), ManTilt = degrees they lean forward (in a barrel; none: upright). Every client turns the gunner around the yaw axis with the gun (ManningController), so the gunner
-- always stands behind the barrel; the server keeps them anchored at the rest seat.
-- DEBUG (RunManager): ManNearest mounts you on your nearest turret; ManLog prints every turret's shots per second and
-- damage per shot on its own and manned.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local M = require(Shared:WaitForChild("Data"):WaitForChild("Manning"))
local ManningAim = require(Shared:WaitForChild("Util"):WaitForChild("ManningAim"))
local PlacementRules = require(Shared.Util:WaitForChild("PlacementRules"))

local PlacementService = require(script.Parent.PlacementService)
local TurretService = require(script.Parent.TurretService)
local HumanShot = require(script.Parent.HumanShot)
local PilotService = require(script.Parent.PilotService)
local RateLimit = require(script.Parent.RateLimit)

local Remotes = RS:WaitForChild("Remotes")
local RunState = RS:WaitForChild("RunState")

local ManningService = {}

local byPlayer = {} -- [player] = m (see Mount)
local byObj = {} -- [placed obj] = m
local shotRemote

local function notify(player, text, kind)
	local n = Remotes:FindFirstChild("Notify")
	if n and player.Parent then n:FireClient(player, text, kind or "info") end
end

local function runActive()
	local st = RunState:GetAttribute("State")
	return st == "Wave" or st == "Intermission"
end

local function remote(name, class)
	local r = Remotes:FindFirstChild(name)
	if not r then
		r = Instance.new(class)
		r.Name = name
		r.Parent = Remotes
	end
	return r
end

local function aliveParts(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return ch, hum, root end
	return nil
end

local function finite(v)
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

---------------------------------------------------------------- raycasts
-- what aim rays and the gunner's step stop on: the ground and the map, solid parts only
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.RespectCanCollide = true
local function refreshGroundParams()
	local list = { workspace.Terrain }
	local map = workspace:FindFirstChild("Map")
	if map then table.insert(list, map) end
	groundParams.FilterDescendantsInstances = list
end

-- what blocks the seat or a spot to get off at: everything solid but people, monsters and the turret itself
local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.RespectCanCollide = true
local function refreshSolidParams(model)
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ex, pl.Character) end
	end
	for _, n in ipairs({ "Enemies", "DyingEnemies", "ClientFx" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	if model and model.Parent then table.insert(ex, model) end
	solidParams.FilterDescendantsInstances = ex
end

---------------------------------------------------------------- the seat
-- Where the gunner stands at a turret: behind its gun, the eye a little above the barrel (never below a standing
-- eye), then lifted by Seat.Lift x the turret's height (user request 2026-12-17: "the turret goes double in height so
-- ur able to see past the structure ur on"), so the gunner stands on a step the clients draw and looks down past the
-- edge of the roof under them. Something solid over the seat keeps the head Seat.Headroom under it. A wall right
-- behind the turret brings the seat in.
local function seatFor(obj, hum, root)
	local model = obj.Model
	local hb = model.PrimaryPart
	local hbCF, size = hb.CFrame, hb.Size
	local scale = obj.Item.ModelScale or (size.X / 4)
	local head = model:FindFirstChild("Head")
	local yawP = head and head:IsA("Model") and head.PrimaryPart
	local pivot = yawP and hbCF:PointToObjectSpace(yawP.Position) or Vector3.new(0, 0, 0)
	pivot = Vector3.new(0, pivot.Y, 0) -- the yaw axis is the turret's middle
	local barrel = head and head:FindFirstChild("Barrel")
	local pitchP = barrel and barrel:IsA("Model") and barrel.PrimaryPart
	local barrelUp = pitchP and (hbCF:PointToObjectSpace(pitchP.Position).Y - pivot.Y) or 0.4 * scale
	local headUp = ManningAim.HeadOffset(hum, root)
	local rootUp = ManningAim.RootAbove(hum, root)
	local pivotAbove = pivot.Y + size.Y / 2 -- the yaw axis point above the turret's floor
	local eyeUp = math.max(barrelUp + M.Seat.EyeAbove * scale, rootUp + headUp - pivotAbove)
	local back = size.Z / 2 + M.Seat.Back
	local restPivot = hbCF * CFrame.new(pivot)
	refreshSolidParams(model)
	local lift = math.clamp((M.Seat.Lift or 0) * size.Y, 0, M.Seat.MaxLift or math.huge)
	if lift > 0 then
		local headroom = M.Seat.Headroom or 1.5
		local at = (restPivot * CFrame.new(0, eyeUp, back)).Position
		local up = workspace:Raycast(at, Vector3.new(0, lift + headroom, 0), solidParams)
		if up then lift = math.max(0, up.Distance - headroom) end
		eyeUp += lift
	end
	local from = (restPivot * CFrame.new(0, eyeUp, 0)).Position
	local hit = workspace:Raycast(from, restPivot.ZVector * (back + 0.8), solidParams)
	if hit then
		back = math.max(size.Z / 2 * M.Seat.MinBack, hit.Distance - 0.8)
	end
	local seat = Vector3.new(0, eyeUp - headUp, back)
	return {
		Pivot = pivot, Seat = seat, Eye = Vector3.new(0, eyeUp, back), RestPivot = restPivot,
		RootCF = restPivot * CFrame.new(seat), HbCF = hbCF, Size = size, Floor = hbCF.Position.Y - size.Y / 2,
		RootUp = rootUp,
	}
end

-- In the barrel of a human cannonball (Act.Rider: where the body's middle is, studs from the turret's foot at scale 1, and how
-- many degrees it leans forward with the barrel): no step, no lift, the eye where the head sticks out. A pilot's place (Act.Pilot
-- Seat) is given the same way, but by the feet.
local function riderSeat(obj, hum, root, rider, feet: boolean?)
	local hb = obj.Model.PrimaryPart
	local hbCF, size = hb.CFrame, hb.Size
	local scale = obj.Item.ModelScale or (size.X / 4)
	local head = obj.Model:FindFirstChild("Head")
	local yawP = head and head:IsA("Model") and head.PrimaryPart
	local pivot = Vector3.new(0, yawP and hbCF:PointToObjectSpace(yawP.Position).Y or 0, 0)
	local seat = Vector3.new((rider.X or 0) * scale, rider.Y * scale - size.Y / 2 - pivot.Y + (feet and ManningAim.RootAbove(hum, root) or 0), rider.Z * scale)
	local lean = CFrame.new(seat) * CFrame.Angles(-math.rad(rider.Tilt or 0), 0, 0)
	local restPivot = hbCF * CFrame.new(pivot)
	return {
		Pivot = pivot, Seat = seat, Tilt = rider.Tilt, Eye = lean * Vector3.new(0, ManningAim.HeadOffset(hum, root), 0),
		RestPivot = restPivot, RootCF = restPivot * lean, HbCF = hbCF, Size = size, Floor = hbCF.Position.Y - size.Y / 2,
		RootUp = ManningAim.RootAbove(hum, root),
	}
end

-- the gunner's eye in the world when looking along dir (the seat turns around the yaw axis with the gun)
local function eyeFor(m, dir)
	local rp = m.Seat.RestPivot
	local lv = rp:VectorToObjectSpace(dir)
	local yaw = math.atan2(-lv.X, -lv.Z)
	return (rp * CFrame.Angles(0, yaw, 0) * CFrame.new(m.Seat.Eye)).Position
end

-- Close enough to get on: right beside the turret, or (a turret on a structure) right under it beside that structure
-- (Data.Manning Reach / Roof, rule in Util.ManningAim.CanReach). 2 studs more than the prompt allows, for lag.
local function inReach(obj, hum, root)
	local hb = obj.Model.PrimaryPart
	local host = obj.Host
	local hhb = host and host.Model and host.Model.Parent and host.Model.PrimaryPart
	local feet = root.Position.Y - ManningAim.RootAbove(hum, root)
	return ManningAim.CanReach(root.Position, feet, hb.CFrame, hb.Size, hhb and hhb.CFrame, hhb and hhb.Size, M, 2)
end

-- Where you are put down: beside the turret on the floor it stands on (behind where you aimed first, then the
-- sides, then in front), clear of other placed things. A turret high on a wall's side or top has no floor beside it
-- (free mounts, 2026-12-31): then on what is under it, out from the wall first. Else right behind it.
local function dismountSpot(m)
	local s = m.Seat
	local hbCF, size, floor = s.HbCF, s.Size, s.Floor
	local fwd = m.Dir and Vector3.new(m.Dir.X, 0, m.Dir.Z) or Vector3.zero
	if fwd.Magnitude < 0.2 then fwd = Vector3.new(hbCF.LookVector.X, 0, hbCF.LookVector.Z) end
	fwd = fwd.Magnitude > 1e-3 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = fwd:Cross(Vector3.yAxis)
	local centre = Vector3.new(hbCF.Position.X, floor, hbCF.Position.Z)
	local out = math.max(size.X, size.Z) / 2 + M.Dismount.Gap
	local dirs = { -fwd, right, -right, (right - fwd).Unit, (-right - fwd).Unit, fwd }
	refreshSolidParams(m.Obj.Model)
	for i, d in ipairs(dirs) do
		local p = centre + d * (i >= 4 and i <= 5 and out * 1.2 or out)
		local hit = workspace:Raycast(Vector3.new(p.X, floor + 6, p.Z), Vector3.new(0, -14, 0), solidParams)
		if hit and hit.Position.Y >= floor - 6 and hit.Position.Y <= floor + 2.5 then
			local fy = hit.Position.Y
			if not PlacementRules.Overlaps(CFrame.new(p.X, fy + 2.7, p.Z), Vector3.new(2.6, 5, 2.6), m.Obj.Model) then
				local at = Vector3.new(p.X, fy + s.RootUp + 0.1, p.Z)
				return CFrame.lookAt(at, at + fwd)
			end
		end
	end
	if m.Obj.Host then
		local look = Vector3.new(hbCF.LookVector.X, 0, hbCF.LookVector.Z).Unit -- away from the wall
		for _, d in ipairs({ look, -look, look:Cross(Vector3.yAxis), Vector3.yAxis:Cross(look) }) do
			local p = centre + d * out
			local hit = workspace:Raycast(Vector3.new(p.X, floor + 1, p.Z), Vector3.new(0, -200, 0), solidParams)
			if hit and not PlacementRules.Overlaps(CFrame.new(p.X, hit.Position.Y + 2.7, p.Z), Vector3.new(2.6, 5, 2.6), m.Obj.Model) then
				local at = Vector3.new(p.X, hit.Position.Y + s.RootUp + 0.1, p.Z)
				return CFrame.lookAt(at, at + fwd)
			end
		end
	end
	local at = centre - fwd * out + Vector3.new(0, s.RootUp + 0.2, 0)
	return CFrame.lookAt(at, at + fwd)
end

---------------------------------------------------------------- aim
local function radiusOf(s)
	return math.max(s.Radius or 2, (s.Height or 2) * 0.8) * (M.Aim.HitboxScale or 1)
end

-- What a manned turret at pos (range studs) shoots: the monster on the gunner's aim (aim assist), else the point the
-- aim meets. Past the range, a blast lands on the ground at the end of the range; other shots fly along the aim.
local function pickFor(m, pos, range, list)
	local origin, dir = m.Origin, m.Dir
	if not origin or not dir then return nil, nil end
	local A = M.Aim
	local target = ManningAim.Pick(list, origin, dir, m.GroundT, A.AssistDegrees, A.AssistMinStuds, radiusOf)
	if target then return target, target.Position end
	local point = ManningAim.Ahead(ManningAim.Point(origin, dir, m.GroundT, A.MaxStuds), pos, dir, 2)
	if ManningAim.FlatDistance(point, pos) <= range then return nil, point end
	local obj = m.Obj
	if (obj.Stats.Splash or 0) > 0 or obj.Item.Hit == "Aura" or obj.Item.Act then -- (a new turret's act goes to a spot on the ground)
		local c = ManningAim.ClampFlat(point, pos, range)
		local hit = workspace:Raycast(Vector3.new(c.X, pos.Y + 60, c.Z), Vector3.new(0, -260, 0), groundParams)
		return nil, hit and hit.Position or Vector3.new(c.X, pos.Y - 1, c.Z)
	end
	local flat = math.max(Vector3.new(dir.X, 0, dir.Z).Magnitude, 0.05)
	return nil, (ManningAim.ClampFlat(origin + dir * (range / flat), pos, range))
end

local function onAim(player, origin, dir, firing)
	local m = byPlayer[player]
	if not m or m.Pilot or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
	if not finite(origin) or not finite(dir) then return end
	local len = dir.Magnitude
	if len < 0.5 or len > 1.5 then return end
	firing = firing == true
	-- flood guard: at most 3x the send rate each second (a change of the trigger always counts)
	local now = os.clock()
	if now - m.Window >= 1 then
		m.Window, m.Packets = now, 0
	end
	m.Packets += 1
	if m.Packets > M.Aim.SendHz * 3 and firing == m.Firing then return end
	dir = dir / len
	-- the aim starts at the gunner's eye (a little slack for the camera shake and the seat coming in at walls)
	local eye = eyeFor(m, dir)
	if (origin - eye).Magnitude > M.Aim.OriginSlack then origin = eye end
	m.Origin, m.Dir, m.LastAim = origin, dir, now
	m.Firing = firing and runActive()
	-- the ground the aim meets: monsters behind it are hidden, blasts land on it
	local hit = workspace:Raycast(origin, dir * M.Aim.MaxStuds, groundParams)
	m.GroundT = hit and hit.Distance or nil
	-- every client turns the gun to the aim (TurretAimController; smoothly for others)
	local axis = m.Seat.RestPivot.Position
	TurretService:Aim(m.Obj, ManningAim.Ahead(ManningAim.Point(origin, dir, m.GroundT, 250), axis, dir, 3))
end

---------------------------------------------------------------- on / off
-- Returns ok, message (message nil: nothing to tell the player).
function ManningService:Mount(player, id, force)
	if not runActive() then return false, "Turrets can only be manned during a run" end
	local obj = type(id) == "string" and PlacementService:Get(id) or nil
	if not obj or obj.Dead or obj.Category ~= "Turret" or not (obj.Model and obj.Model.Parent and obj.Model.PrimaryPart) then
		return false, "That turret is gone"
	end
	if obj.Owner ~= player then return false, "You can only man your own turrets" end
	local ch, hum, root = aliveParts(player)
	if not ch or HumanShot.IsFlying(player) then return false, nil end
	local cur = byPlayer[player]
	if cur and cur.Obj == obj then return true end
	local other = byObj[obj]
	if other and other.Player ~= player then return false, "Someone is manning that turret" end
	if not force and not inReach(obj, hum, root) then return false, "Get closer to man it" end
	if cur then self:Dismount(player, "switch") end

	local rider = obj.Item.Act and obj.Item.Act.Rider
	local place = obj.Item.Act and obj.Item.Act.Pilot and obj.Item.Act.Pilot.Seat
	local seat = rider and riderSeat(obj, hum, root, rider) or place and riderSeat(obj, hum, root, place, true) or seatFor(obj, hum, root)
	hum:UnequipTools()
	local m = {
		Player = player, Obj = obj, Seat = seat, Character = ch, Hum = hum, Root = root,
		AutoRotate = hum.AutoRotate, Firing = false, LastAim = os.clock(), Window = os.clock(), Packets = 0,
		FireRateMult = M.FireRateMult, DamageMult = M.DamageMult,
	}
	m.Pick = function(_, pos, range, list)
		local ok, target, aimAt = pcall(pickFor, m, pos, range, list)
		if not ok then
			warn("[ManningService] aim: " .. tostring(target))
			return nil, nil
		end
		return target, aimAt
	end
	m.OnShot = function(_, shot)
		if shotRemote and player.Parent and shot then shotRemote:FireClient(player, shot.Hits, shot.Kills) end
	end
	if rider and obj.Item.Act.Pilot then
		-- its way fires them, and they come back (nil: nowhere safe near there); while they are away the turret stays theirs
		m.Trip = function(at, arc, seconds, o)
			if byPlayer[player] ~= m then return nil end
			o.Leave = function(why) self:Dismount(player, why) end
			return HumanShot.Trip(m, at, arc, seconds, o)
		end
	elseif rider then
		-- its act fires them at a point on the ground: returns where they come down, or nil (nowhere safe near it)
		m.Ride = function(at, arc, seconds)
			local spot = byPlayer[player] == m and HumanShot.Spot(at)
			if not spot then return nil end
			self:Dismount(player, "shot")
			HumanShot.Fly(m, spot, arc, seconds)
			return spot
		end
	end
	PilotService:Begin(m)
	hum.AutoRotate = false
	root.Anchored = true -- first, so the client's own physics can't move it back
	ch:PivotTo(seat.RootCF)
	local model = obj.Model
	model:SetAttribute("ManPivot", seat.Pivot)
	model:SetAttribute("ManSeat", seat.Seat)
	model:SetAttribute("ManTilt", seat.Tilt)
	model:SetAttribute("MannedBy", player.UserId)
	player:SetAttribute("ManningRange", TurretService:RangeOf(obj))
	player:SetAttribute("Manning", obj.Id)
	byPlayer[player], byObj[obj] = m, m
	m.DiedConn = hum.Died:Connect(function()
		if byPlayer[player] == m then self:Dismount(player, "died") end
	end)
	TurretService:SetManned(obj, m)
	return true
end

-- reason: "asked", "switch", "died", "left", "gone" (the turret), "run" (it ended), "moved" (something moved you), "shot" (out of
-- the barrel: HumanShot has the body now)
function ManningService:Dismount(player, reason)
	local m = byPlayer[player]
	if not m then return end
	byPlayer[player] = nil
	if byObj[m.Obj] == m then byObj[m.Obj] = nil end
	TurretService:SetManned(m.Obj, nil)
	PilotService:End(m)
	m.Firing = false
	if m.DiedConn then m.DiedConn:Disconnect() end
	local model = m.Obj.Model
	if model and model.Parent then
		model:SetAttribute("MannedBy", nil)
		model:SetAttribute("ManSeat", nil)
		model:SetAttribute("ManTilt", nil)
		model:SetAttribute("ManPivot", nil)
	end
	if player.Parent then
		player:SetAttribute("Manning", nil)
		player:SetAttribute("ManningRange", nil)
	end
	local ch, hum, root = m.Character, m.Hum, m.Root
	if reason == "shot" or HumanShot.LetGo(player, reason) then return end
	if reason == "left" or not (root and root.Parent and ch and ch.Parent) then return end
	if reason ~= "died" and reason ~= "moved" and hum and hum.Health > 0 then
		local ok, spot = pcall(dismountSpot, m)
		if ok and spot then
			ch:PivotTo(spot)
		elseif not ok then
			warn("[ManningService] get off: " .. tostring(spot))
		end
	end
	root.Anchored = false
	if player.Parent then pcall(function() root:SetNetworkOwner(player) end) end -- their own client moves them again
	if hum and hum.Parent then hum.AutoRotate = m.AutoRotate ~= false end
end

function ManningService:IsManning(player)
	return byPlayer[player] ~= nil
end

-- every Check.Seconds: still alive, at the gun, the turret still there, the run still on
local function checkOne(player, m)
	local obj = m.Obj
	if obj.Dead or PlacementService:Get(obj.Id) ~= obj or not (obj.Model and obj.Model.Parent) then
		return ManningService:Dismount(player, "gone")
	end
	if not runActive() then return ManningService:Dismount(player, "run") end
	local ch, _, root = aliveParts(player)
	if not ch or ch ~= m.Character or root ~= m.Root then return ManningService:Dismount(player, "died") end
	if not root.Anchored then return ManningService:Dismount(player, "moved") end
	if HumanShot.IsFlying(player) then return end -- (a pilot out of the barrel: HumanShot knows where they should be)
	-- clients turn the gunner around the yaw axis; the server keeps them at the rest seat, so anything else moved them
	local l = m.Seat.RestPivot:PointToObjectSpace(root.Position)
	local out = m.Seat.Seat
	if math.sqrt(l.X * l.X + l.Z * l.Z) > math.sqrt(out.X * out.X + out.Z * out.Z) + M.Check.Drift or math.abs(l.Y - m.Seat.Seat.Y) > M.Check.Drift then
		return ManningService:Dismount(player, "moved")
	end
	if os.clock() - m.LastAim > M.Aim.StaleSeconds then m.Firing = false end
	local r = TurretService:RangeOf(obj)
	if math.abs((tonumber(player:GetAttribute("ManningRange")) or 0) - r) > 0.25 then
		player:SetAttribute("ManningRange", r)
	end
end

---------------------------------------------------------------- DEBUG
-- Mounts the player on their nearest turret, wherever they stand.
function ManningService:DebugMountNearest(player)
	local _, _, root = aliveParts(player)
	if not root then return end
	local best, bestD
	for _, o in pairs(PlacementService:GetAll()) do
		if o.Owner == player and o.Category == "Turret" and not o.Dead then
			local d = (o.CFrame.Position - root.Position).Magnitude
			if not bestD or d < bestD then best, bestD = o, d end
		end
	end
	if not best then
		notify(player, "Place a turret first", "error")
		return
	end
	local ok, msg = self:Mount(player, best.Id, true)
	print(("[Manning] DEBUG %s mans %s (%s %s): %s"):format(player.Name, best.Item.Name, best.Item.Rarity, best.Item.Role or "?",
		ok and "on" or tostring(msg)))
	if not ok and msg then notify(player, msg, "error") end
end

-- Shot log: every turret's shots per second and damage per shot, on its own and manned, side by side. The first press
-- records for `seconds` (a second press reports at once).
local logState = nil
local function shotRate(times)
	local sum, n = 0, 0
	for i = 2, #times do
		local dt = times[i] - times[i - 1]
		if dt > 0 and dt < 1 then -- steady firing only (not the gaps between bursts)
			sum += dt
			n += 1
		end
	end
	return n > 0 and n / sum or nil
end
local function mean(list)
	if #list == 0 then return nil end
	local s = 0
	for _, v in ipairs(list) do s += v end
	return s / #list
end
local function fmt(v) return v and string.format("%.2f", v) or "-" end
local function reportLog()
	local st = logState
	if not st then return end
	logState = nil
	TurretService:WatchShots(nil)
	print("[Manning] ---- shot log: on its own vs manned (expected x" .. ManningAim.Mult(M.FireRateMult) .. " fire rate, x"
		.. ManningAim.Mult(M.DamageMult) .. " damage) ----")
	local summary
	for _, e in pairs(st.Turrets) do
		local fr, mr = shotRate(e.Free.T), shotRate(e.Manned.T)
		local fd, md = mean(e.Free.D), mean(e.Manned.D)
		local line = ("[Manning] %s's %s (%s %s): on its own %s shots/s, %s dmg/shot (%d shots) | manned %s shots/s, %s dmg/shot (%d shots)")
			:format(e.Owner, e.Name, e.Rarity, e.Role, fmt(fr), fmt(fd), #e.Free.T, fmt(mr), fmt(md), #e.Manned.T)
		if fr and mr and fd and md and fr > 0 and fd > 0 then
			local ratio = (" | x%.2f fire rate, x%.2f damage"):format(mr / fr, md / fd)
			line ..= ratio
			summary = summary or (e.Name .. ratio)
		end
		print(line)
	end
	if st.Player and st.Player.Parent then
		notify(st.Player, summary and ("Man log: " .. summary) or "Man log: no turret fired both on its own and manned")
	end
end
function ManningService:DebugLog(player, seconds)
	if logState then
		reportLog()
		return
	end
	seconds = math.clamp(tonumber(seconds) or 30, 5, 300)
	local st = { Turrets = {}, Player = player }
	logState = st
	TurretService:WatchShots(function(obj, dmg, isManned, now)
		local e = st.Turrets[obj]
		if not e then
			e = {
				Name = obj.Item.Name, Rarity = obj.Item.Rarity, Role = obj.Item.Role or "?",
				Owner = obj.Owner and obj.Owner.Name or "?", Free = { T = {}, D = {} }, Manned = { T = {}, D = {} },
			}
			st.Turrets[obj] = e
		end
		local b = isManned and e.Manned or e.Free
		if #b.T < 4000 then
			table.insert(b.T, now)
			table.insert(b.D, dmg or 0)
		end
	end)
	print(("[Manning] shot log recording for %d s"):format(seconds))
	notify(player, ("Man log: recording %d s. Let a turret fire on its own, then man it and hold fire."):format(seconds))
	task.delay(seconds, function()
		if logState == st then reportLog() end
	end)
end

---------------------------------------------------------------- init
function ManningService:Init()
	HumanShot.Init()
	PilotService:Init()
	refreshGroundParams()
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "Map" then refreshGroundParams() end
	end)
	shotRemote = remote("ManShot", "UnreliableRemoteEvent")
	remote("ManAim", "UnreliableRemoteEvent").OnServerEvent:Connect(onAim)
	remote("ManRequest", "RemoteEvent").OnServerEvent:Connect(function(player, action, id)
		if action == "Dismount" then
			self:Dismount(player, "asked")
			return
		end
		if action ~= "Mount" or not RateLimit(player, "ManMount", 0.3) then return end
		local ok, msg = self:Mount(player, id, false)
		if not ok and msg then notify(player, msg, "error") end
	end)

	-- clients find the structure a turret is mounted on by this (its prompt's reach, ManningController)
	PlacementService:OnAdded(function(obj)
		if obj.Category == "Turret" and obj.Host and obj.Model.Parent then
			obj.Model:SetAttribute("ManHost", obj.Host.Id)
		end
	end)
	PlacementService:OnRemoved(function(obj)
		local m = byObj[obj]
		if m then self:Dismount(m.Player, "gone") end
	end)
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		if runActive() then return end
		for player in pairs(byPlayer) do self:Dismount(player, "run") end
	end)
	Players.PlayerRemoving:Connect(function(player)
		self:Dismount(player, "left")
	end)
	local function watchCharacter(player)
		player.CharacterRemoving:Connect(function()
			self:Dismount(player, "died")
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do watchCharacter(p) end
	Players.PlayerAdded:Connect(watchCharacter)

	task.spawn(function()
		while true do
			task.wait(M.Check.Seconds)
			for player, m in pairs(byPlayer) do
				local ok, err = pcall(checkOne, player, m)
				if not ok then warn("[ManningService] check: " .. tostring(err)) end
			end
		end
	end)
end

return ManningService
