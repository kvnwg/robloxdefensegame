-- PilotAim: what the ways that point at a place on the ground share (Controllers.TurretPilots; Act.Pilot.Pointer = "Point"): the camera over the
-- shoulder and the spot in the middle of the picture (Look), or a picture that stands still and a cursor on the ground (Glide). Act.Pilot.Camera: Back, Up,
-- Side = studs from the turret's foot at scale 1; Rise = studs higher when it looks straight down (a tall turret stays in the picture).
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local Shared = require(RS.Shared.Data.Piloting).Camera

local PilotAim = {}

-- Act.Pilot.Camera, on a phone with its Small over it: there the menu tiles, the round button and GET OFF leave less of the picture free
function PilotAim.Cam(k)
	local CAM = k.P.Camera
	if not CAM.Small or workspace.CurrentCamera.ViewportSize.Y >= Shared.SmallScreen then return CAM end
	if not k.SmallCam then
		k.SmallCam = table.clone(CAM)
		for name, v in pairs(CAM.Small) do k.SmallCam[name] = v end
	end
	return k.SmallCam
end

-- where on the ground a look from `eye` lands, never past the turret's range
function PilotAim.Ground(k, eye: Vector3, look: Vector3): Vector3
	local floor = k.Spot and k.Spot.Y or k.S:Ground(k.Foot.X, k.Foot.Z).Y
	local x, z = look.X * 1e3, look.Z * 1e3
	if look.Y < -0.01 then
		local far = (eye.Y - floor) / -look.Y
		x, z = eye.X + look.X * far - k.Foot.X, eye.Z + look.Z * far - k.Foot.Z
	end
	local far = math.sqrt(x * x + z * z)
	if far > k.Range then x, z = x * k.Range / far, z * k.Range / far end
	return k.S:Ground(k.Foot.X + x, k.Foot.Z + z)
end

-- the eye behind and over the turret (more = studs further back and up; foot = somebody on it instead) looking along k.Yaw and k.Pitch; sets
-- k.Spot and the pointer.
function PilotAim.Look(k, more: number?, foot: Vector3?): CFrame
	local CAM = PilotAim.Cam(k)
	local dir = PilotMath.Dir(k.Yaw)
	more = more or 0
	local eye = (foot or k.Foot) - dir * (CAM.Back * k.Scale + more) + Vector3.new(-dir.Z, 0, dir.X) * ((CAM.Side or 0) * k.Scale)
		+ Vector3.new(0, (CAM.Up + (CAM.Rise or 0) * math.max(-math.sin(k.Pitch), 0)) * k.Scale + more * 0.6, 0)
	local cf = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(k.Pitch, 0, 0)).Rotation + eye
	k.Spot = PilotAim.Ground(k, eye, cf.LookVector)
	k.Far = k.Spot
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	return cf
end

-- The other way to point: a picture that (nearly) stands still, and your hand moves something over the ground in it, like a cursor. Act.Pilot.Glide =
-- studs for a radian of your hand, across and away from you. Camera: Back, Up, Side; Loose = degrees it lets the thing wander off the middle,
-- Turn = how quickly it comes along then (not at all while k.Still; a number: only so much of it); k.Also = a place that has to stay in it as well; See = it looks so much of the way out to it. k.Glide = { X, Z (studs from the foot), Look, Far }.
function PilotAim.Glide(k, dt: number): CFrame
	local CAM, G = PilotAim.Cam(k), k.Glide
	if not G then
		local dir = PilotMath.Dir(k.Yaw)
		G = { X = dir.X * k.Range * 0.45, Z = dir.Z * k.Range * 0.45, Look = k.Yaw, Far = k.Range * 0.45 }
		k.Glide = G
	end
	-- your hand
	local right, up = -PilotMath.Wrap(k.Yaw - G.Look), k.Pitch
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = right * k.P.Glide[1], up * k.P.Glide[2]
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local back = G.X * dir.X + G.Z * dir.Z + CAM.Back * 0.2 * k.Scale
	if back < 0 then G.X, G.Z = G.X - dir.X * back, G.Z - dir.Z * back end -- (no farther back than the lower edge of the picture; it turns to where you want to go)
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z, far = G.X * k.Range / far, G.Z * k.Range / far, k.Range end
	k.Spot = k.S:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	-- the picture comes along when it wanders off
	local turn = CAM.Turn * (k.Still and (tonumber(k.Still) or 0) or 1)
	local lx, lz = G.X, G.Z
	if k.Also then
		lx, lz = (lx + k.Also.X - k.Foot.X) / 2, (lz + k.Also.Z - k.Foot.Z) / 2
		far = math.sqrt(lx * lx + lz * lz)
	end
	if far > 4 and turn > 0 then
		local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(lx, 0, lz)) - G.Look)
		local loose = math.rad(CAM.Loose or 0)
		if math.abs(off) > loose then G.Look = PilotMath.Wrap(G.Look + (off - math.sign(off) * loose) * (1 - math.exp(-turn * dt))) end
	end
	G.Far += (math.max(far, 10) - G.Far) * (1 - math.exp(-turn * dt))
	k.Yaw, k.Pitch = G.Look, 0
	dir = PilotMath.Dir(G.Look)
	-- (the two far apart, one in front and one behind it: from higher up there is room for both)
	local apart = k.Also and math.clamp((k.Spot - k.Also).Magnitude - 16, 0, 24) or 0
	G.Lift = (G.Lift or 0) + (apart * 1.5 - (G.Lift or 0)) * (1 - math.exp(-4 * dt))
	local eye = k.Foot - dir * CAM.Back * k.Scale + Vector3.new(-dir.Z, 0, dir.X) * ((CAM.Side or 0) * k.Scale) + Vector3.new(0, CAM.Up * k.Scale + G.Lift, 0)
	local see = Vector3.new(k.Foot.X, k.Spot.Y, k.Foot.Z) + dir * G.Far
	k.Far = see
	return CFrame.lookAt(eye, see + dir * G.Far * ((CAM.See or 1) - 1))
end

-- For a way with a picture of its own: your hand moves a point over the ground in it, like a cursor, seen along `look` (yaw). k.Glide = { X, Z, Look } (studs
-- from the foot), never nearer to it than `near`. Sets k.Spot and the pointer. Studs for a radian of your hand: Act.Pilot.Glide, as above.
function PilotAim.Hand(k, look: number, near: number?): Vector3
	local G = k.Glide
	if not G then
		G = { X = k.X, Z = k.Y }
		k.Glide, k.Pitch = G, 0
	end
	local dir = PilotMath.Dir(look)
	local right, up = -PilotMath.Wrap(k.Yaw - (G.Look or k.Yaw)) * k.P.Glide[1], k.Pitch * k.P.Glide[2]
	k.Yaw, G.Look, k.Pitch, k.Far = look, look, 0, nil
	G.X += -dir.Z * right + dir.X * up
	G.Z += dir.X * right + dir.Z * up
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far elseif near and far < near then
		if far < 0.1 then G.X, G.Z, far = dir.X, dir.Z, 1 end
		G.X, G.Z = G.X * near / far, G.Z * near / far
	end
	k.Spot = k.S:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	return k.Spot
end

-- so far off, a ring is drawn so much thicker
function PilotAim.Thick(k, cf: CFrame, at: Vector3): number
	return 1 + (at - cf.Position).Magnitude / 40
end

return PilotAim
