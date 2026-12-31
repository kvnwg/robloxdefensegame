-- CastleView: the maths of the building camera (castle step 2, docs/design-review/castle/BUILD.md part G). It flies round a point over
-- the castle: X, Y, Z (studs), Yaw (radians, 0 looks to -Z), Pitch (radians, down is negative), Zoom (studs away). Plain numbers,
-- so tools/castle/view_tests.luau can run it. Numbers: Data.CastleBuild.View. Used by Controllers.CastleCamera.
--
--   Open(parts, sides, o) -> view     how it opens: the castle in the middle (nothing built: the plaza), the side the monsters come
--                                     from ahead. parts = CastleGraph plan's Parts, sides = { Vector3 where a rift is },
--                                     o = { Fov (degrees), Aspect (wide / high), Yaw, Pitch (nil: from where it is best),
--                                     Down (0..1: how much of the lower half is free; the castle lies in the middle of what is) }
--                                     (view.Near: a point on the ground before the castle, on the side one looks from)
--   Move(view, input, dt)             input = { X, Z (-1..1, as the camera looks), Fast?, Yaw, Pitch (radians to turn), Zoom (times),
--                                     Y (the height it goes to) }
--   At(view, clear?) -> CFrame        where the camera is; clear = studs that are free behind the point (nil: all)
--   Heading(x, z) -> yaw              the yaw that looks that way
--   Quarter(yaw) -> 0..3              the turn of a part whose front faces where that yaw looks
local Shared = script.Parent.Parent
local V = require(Shared:WaitForChild("Data"):WaitForChild("CastleBuild")).View
local Grid = require(script.Parent:WaitForChild("CastleGrid"))

local CastleView = {}
local rad, max, min, clamp = math.rad, math.max, math.min, math.clamp

function CastleView.Heading(x: number, z: number): number return math.atan2(-x, -z) end

function CastleView.Quarter(yaw: number): number
	return math.floor(yaw / (math.pi / 2) + 0.5) % 4
end

function CastleView.At(v, clear: number?): CFrame
	return CFrame.new(v.X, v.Y, v.Z) * CFrame.Angles(0, v.Yaw, 0) * CFrame.Angles(v.Pitch, 0, 0) * CFrame.new(0, 0, clear and min(v.Zoom, clear) or v.Zoom)
end

-- where the box lies on the screen (-1..1): how far out to a side, its lowest and its highest point; nil: it is partly behind one
local function span(v, lo, hi, tall, aspect)
	local cf = CastleView.At(v)
	local wide, low, high = 0, math.huge, -math.huge
	for i = 0, 7 do
		local p = cf:PointToObjectSpace(Vector3.new(i % 2 == 0 and lo.X or hi.X, math.floor(i / 2) % 2 == 0 and lo.Y or hi.Y, i < 4 and lo.Z or hi.Z))
		if p.Z > -1 then return nil end
		local x, y = p.X / (-p.Z * tall * aspect), p.Y / (-p.Z * tall)
		wide, low, high = max(wide, math.abs(x)), min(low, y), max(high, y)
	end
	return wide, low, high
end
-- is all of it on the part that is free? (with down given the view first slides so that it lies in the middle of that part)
local function fits(v, lo, hi, tall, aspect, down)
	local up = down and V.Fit.Saved or V.Fit.Up
	local wide, low, high = span(v, lo, hi, tall, aspect)
	for _ = 1, down and wide and 3 or 0 do
		local off = ((low + high) - (up - down)) / 2 * v.Zoom * tall / max(-math.sin(v.Pitch), 0.2)
		v.X -= math.sin(v.Yaw) * off
		v.Z -= math.cos(v.Yaw) * off
		wide, low, high = span(v, lo, hi, tall, aspect)
		if not wide then return false end
	end
	return wide and wide <= V.Fit.Wide and high <= up + 0.02 and low >= -(down or V.Fit.Down) - 0.02
end

function CastleView.Open(parts, sides, o)
	local lo, hi
	for _, p in pairs(parts) do
		local x0, y0, z0, x1, y1, z1 = Grid.Box(p)
		lo = lo and lo:Min(Vector3.new(x0, y0, z0)) or Vector3.new(x0, y0, z0)
		hi = hi and hi:Max(Vector3.new(x1, y1, z1)) or Vector3.new(x1, y1, z1)
	end
	-- the open sides lie next to each other: it looks between them
	local x, z = 0, 0
	for _, s in ipairs(sides) do
		local far = max(math.sqrt(s.X * s.X + s.Z * s.Z), 1e-3)
		x += s.X / far
		z += s.Z / far
	end
	if #sides > 0 and x * x + z * z < 0.05 then x, z = sides[1].X, sides[1].Z end
	local v = { X = 0, Y = V.Over, Z = 0, Yaw = o.Yaw or #sides > 0 and CastleView.Heading(x, z) or 0, Pitch = o.Pitch or rad(V.Pitch.First), Zoom = V.Zoom.First, VX = 0, VZ = 0 }
	if lo then
		v.X, v.Y, v.Z = (lo.X + hi.X) / 2, max((lo.Y + hi.Y) / 2 * 0.7, V.Over), (lo.Z + hi.Z) / 2
		local tall = math.tan(rad(o.Fov) / 2)
		while v.Zoom < V.Zoom.Max and not fits(v, lo, hi, tall, o.Aspect, o.Down) do v.Zoom = min(v.Zoom + 3, V.Zoom.Max) end
	end
	v.Want = v.Zoom
	-- a point just before it, on the side one looks from
	local s, c = math.sin(v.Yaw), math.cos(v.Yaw)
	local deep = lo and (math.abs(s) * (hi.X - lo.X) + math.abs(c) * (hi.Z - lo.Z)) / 2 + V.Before or 0
	v.Near = Vector3.new(v.X + s * deep, 0, v.Z + c * deep)
	return v
end

function CastleView.Move(v, input, dt: number)
	v.Yaw = (v.Yaw - input.Yaw) % (math.pi * 2)
	v.Pitch = clamp(v.Pitch - input.Pitch, rad(V.Pitch.High), rad(V.Pitch.Low))
	v.Want = clamp(v.Want * input.Zoom, V.Zoom.Min, V.Zoom.Max)
	v.Zoom += (v.Want - v.Zoom) * (1 - math.exp(-V.Follow * dt))
	-- over the ground, faster from farther away; it starts and stops softly
	local x, z = input.X, input.Z
	local n = math.sqrt(x * x + z * z)
	if n > 1 then x, z = x / n, z / n end
	local speed = max(v.Zoom * V.Speed, V.Slowest) * (input.Fast and V.Fast or 1)
	local s, c = math.sin(v.Yaw), math.cos(v.Yaw)
	local k = 1 - math.exp(-V.Soft * dt)
	v.VX += ((x * c + z * s) * speed - v.VX) * k
	v.VZ += ((z * c - x * s) * speed - v.VZ) * k
	v.X += v.VX * dt
	v.Z += v.VZ * dt
	local far = math.sqrt(v.X * v.X + v.Z * v.Z)
	if far > V.Reach then v.X, v.Z = v.X * V.Reach / far, v.Z * V.Reach / far end
	if input.Y then v.Y += (max(input.Y, V.Over) - v.Y) * (1 - math.exp(-V.Rise * dt)) end
end

return CastleView
