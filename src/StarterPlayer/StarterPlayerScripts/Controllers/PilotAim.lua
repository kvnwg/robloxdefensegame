-- PilotAim: what the ways that point at a place on the ground share (Controllers.TurretPilots; Act.Pilot.Pointer = "Point"): the camera over the
-- shoulder and the spot in the middle of the picture. Act.Pilot.Camera: Back, Up, Side = studs from the turret's foot at scale 1.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)

local PilotAim = {}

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

-- the eye behind and over the turret (more = studs further back and up) looking along k.Yaw and k.Pitch; sets k.Spot and the pointer.
function PilotAim.Look(k, more: number?): CFrame
	local CAM = k.P.Camera
	local dir = PilotMath.Dir(k.Yaw)
	more = more or 0
	local eye = k.Foot - dir * (CAM.Back * k.Scale + more) + Vector3.new(-dir.Z, 0, dir.X) * ((CAM.Side or 0) * k.Scale)
		+ Vector3.new(0, CAM.Up * k.Scale + more * 0.6, 0)
	local cf = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(k.Pitch, 0, 0)).Rotation + eye
	k.Spot = PilotAim.Ground(k, eye, cf.LookVector)
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	return cf
end

-- so far off, a ring is drawn so much thicker
function PilotAim.Thick(k, cf: CFrame, at: Vector3): number
	return 1 + (at - cf.Position).Magnitude / 40
end

return PilotAim
