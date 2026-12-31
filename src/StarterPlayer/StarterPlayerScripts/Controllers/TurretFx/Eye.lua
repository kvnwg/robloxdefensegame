-- TurretFx Eye: what of the turret shows this player could see. Every group, helper, rope and loose cube asks it before it is moved,
-- so that only what changes on the screen costs anything: what is out of the picture, or moved less than about a pixel since it was
-- last put somewhere, stays where it is. Numbers: Data.TurretShow Eye.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Cfg = require(RS.Shared.Data.TurretShow).Eye

local Eye = {}
local at, look, side, up = Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis
local tanX, tanY, slantX, slantY, pixel = 1, 1, 1.5, 1.5, 0.001
local sun = nil -- (to the sun or the moon, 1 stud up; nil: no shadows worth it)

-- once a frame, before anything is posed
function Eye.Frame()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cf, view = cam.CFrame, cam.ViewportSize
	at, look, side, up = cf.Position, cf.LookVector, cf.RightVector, cf.UpVector
	local half = math.tan(math.rad(cam.FieldOfView / 2))
	pixel = 2 * half / math.max(view.Y, 1) * Cfg.Pixels
	tanY = half * Cfg.Wider
	tanX = tanY * view.X / math.max(view.Y, 1)
	slantX, slantY = math.sqrt(1 + tanX * tanX), math.sqrt(1 + tanY * tanY)
	local d = Lighting:GetSunDirection()
	if d.Y < 0.15 then d = Lighting:GetMoonDirection() end
	sun = d.Y >= 0.15 and d / d.Y or nil
end

-- Is any of a ball of r studs round p in the picture (a little wider than it is: the camera may turn before this frame is drawn)?
-- What is behind something else counts as seen.
function Eye.Sees(p: Vector3, r: number): boolean
	local d = p - at
	local z = d:Dot(look)
	return z > -r and math.abs(d:Dot(side)) < z * tanX + r * slantX and math.abs(d:Dot(up)) < z * tanY + r * slantY
end

-- Is all of it in the picture?
function Eye.Holds(p: Vector3, r: number): boolean
	local d = p - at
	local z = d:Dot(look)
	return math.abs(d:Dot(side)) < z * tanX - r * slantX and math.abs(d:Dot(up)) < z * tanY - r * slantY
end

-- Is its shadow on the ground in the picture? (A moon that leaves it at the top keeps its shadow on the lane.)
function Eye.Shades(p: Vector3, r: number): boolean
	return sun ~= nil and p.Y > r and Eye.Sees(p - sun * p.Y, r)
end

-- how many studs something at p may move before anybody sees it
function Eye.Small(p: Vector3): number
	return math.max((p - at).Magnitude, Cfg.Nearest) * pixel
end

-- Has `it` (a table that keeps where it was put last) moved more than `small` studs, or turned so far that its rim, `reach` studs
-- from its middle, did? Then it is put there. Eye.Forget(it): the next answer is yes.
function Eye.Moved(it, cf: CFrame, reach: number, small: number): boolean
	local p, was = cf.Position, it.EyeP
	if was then
		local far = (p - was).Magnitude
		if far < small then -- (most things that go anywhere are done here)
			local o = it.EyeCF
			if far + reach * ((cf.RightVector - o.RightVector).Magnitude + (cf.UpVector - o.UpVector).Magnitude) < small then return false end
		end
	end
	it.EyeP, it.EyeCF = p, cf
	return true
end

function Eye.Forget(it)
	it.EyeP = nil
end

return Eye
