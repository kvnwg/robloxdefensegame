-- DieRoll: a die as big as a hut that its pilot tips over from side to side (Services.Acts.DiceThrower .Pilot, Controllers.TurretPilots.DiceThrower and
-- TurretShows.DiceThrower: the same on both sides, so your push shows at once). Pure maths; P = Act.Pilot.
-- It lies on a grid of its own, turned by Yaw. Its sides: 1 = the far one, 2 = the right one, 3 = the near one, 4 = the left one. The side you push
-- comes up, and the die goes over the opposite edge, one die further.
-- L = { T0 = when it was thrown, Air = seconds till it is down, X, Z = where, Yaw, Size (studs), Top, North = the numbers on top and on the far side when it
--   comes down, Tips = { { Side, At, End, X, Z -> X1, Z1, Top, North (after it) }, ... } }; the first P.Rolls of them it does by itself.
local PilotMath = require(script.Parent.PilotMath)
local V3, CF = Vector3.new, CFrame.new

local DieRoll = {}
-- which way each number looks on the die as it is built (TurretShows.DiceThrower Props.Die); two opposite sides make seven
DieRoll.Out = { V3(0, 1, 0), V3(0, 0, -1), V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, -1, 0) }
local OUT = DieRoll.Out

-- how it is turned to have these numbers on top and on the far side (-Z)
function DieRoll.Turned(top: number, north: number): CFrame
	local up, back = OUT[top], -OUT[north]
	return CFrame.fromMatrix(Vector3.zero, up:Cross(back), up, back):Inverse()
end

-- the numbers on its four sides
function DieRoll.Sides(top: number, north: number)
	local right, east = OUT[top]:Cross(-OUT[north]), 1
	for n, o in ipairs(OUT) do if o:Dot(right) > 0.5 then east = n end end
	return { north, east, 7 - north, 7 - east }
end

-- top and far side after that side came up
function DieRoll.After(top: number, north: number, side: number): (number, number)
	local s = DieRoll.Sides(top, north)
	if side == 1 then return north, 7 - top elseif side == 3 then return 7 - north, top end
	return s[side], north
end

local function last(L) return L.Tips[#L.Tips] end

-- a push onto that side at that moment (or as soon as it lies still)
local function add(L, side: number, at: number, long: number)
	local b = last(L)
	local x, z, top, north = L.X, L.Z, L.Top, L.North
	if b then x, z, top, north, at = b.X1, b.Z1, b.Top, b.North, math.max(at, b.End) end
	local d = PilotMath.Dir(L.Yaw)
	local out = side == 1 and d or side == 2 and V3(-d.Z, 0, d.X) or side == 3 and -d or V3(d.Z, 0, -d.X) -- (where that side is; away from there it goes)
	local t, n = DieRoll.After(top, north, side)
	local tip = { Side = side, At = at, End = at + long, X = x, Z = z, X1 = x - out.X * L.Size, Z1 = z - out.Z * L.Size, Out = out, Top = t, North = n }
	table.insert(L.Tips, tip)
	return tip
end

-- thrown so that it lies at x, z in the end (studs from the turret's foot) if nobody pushes it
function DieRoll.New(P, x: number, z: number, top: number, north: number, now: number, size: number)
	local yaw = PilotMath.Yaw(V3(x, 0, z)) + math.rad(P.Skew)
	local d = PilotMath.Dir(yaw)
	local far = math.sqrt(x * x + z * z)
	local L = { T0 = now, Air = math.clamp(far / P.Speed, P.Air[1], P.Air[2]), X = x - d.X * size * P.Rolls, Z = z - d.Z * size * P.Rolls, Yaw = yaw, Size = size,
		Top = top, North = north, Tips = {} }
	for i = 1, P.Rolls do add(L, 3, now + L.Air + (i - 1) * P.Tip, P.Tip) end
	return L
end

-- its numbers were others (the server knows better)
function DieRoll.Fix(L, top: number, north: number)
	L.Top, L.North = top, north
	for _, tip in ipairs(L.Tips) do
		top, north = DieRoll.After(top, north, tip.Side)
		tip.Top, tip.North = top, north
	end
end

-- when its number counts: a six at once, else when you have pushed as often as you may, or waited too long
function DieRoll.Over(L, P): number
	local b, pushed = last(L), #L.Tips - P.Rolls
	if b.Top == 6 or pushed >= P.Tips then return b.End end
	return b.End + (pushed == 0 and P.Fuse or P.More)
end
function DieRoll.Rest(L): number return last(L).End end
function DieRoll.Top(L): number return last(L).Top end

-- its middle on the ground at that moment -> x, z, the tip it is doing, how far (0 to 1)
function DieRoll.At(L, now: number)
	local x, z = L.X, L.Z
	for _, tip in ipairs(L.Tips) do
		if now < tip.At then break end
		if now < tip.End then
			local k = ((now - tip.At) / (tip.End - tip.At)) ^ 1.5 -- (over the edge, and down it comes)
			local e = math.sin(k * math.pi / 2) ^ 2
			return x + (tip.X1 - x) * e, z + (tip.Z1 - z) * e, tip, k
		end
		x, z = tip.X1, tip.Z1
	end
	return x, z, nil, 0
end

-- which side a hand at x, z is on
function DieRoll.Side(L, now: number, x: number, z: number): number
	local cx, cz = DieRoll.At(L, now)
	local d = PilotMath.Dir(L.Yaw)
	local n, e = (x - cx) * d.X + (z - cz) * d.Z, (z - cz) * d.X - (x - cx) * d.Z
	if math.abs(e) > math.abs(n) then return e > 0 and 2 or 4 end
	return n > 0 and 1 or 3
end

-- does it go over that way? Not against the turret's own wall
function DieRoll.Can(L, P, side: number): boolean
	local b, d = last(L), PilotMath.Dir(L.Yaw)
	local n, e = side == 3 and L.Size or side == 1 and -L.Size or 0, side == 4 and L.Size or side == 2 and -L.Size or 0
	local x, z = b.X1 + d.X * n - d.Z * e, b.Z1 + d.Z * n + d.X * e
	local far = math.sqrt(x * x + z * z)
	return far >= P.Near or far >= math.sqrt(b.X1 * b.X1 + b.Z1 * b.Z1)
end

-- your push -> the tip, or nil: it won't (over already, a six stays a six, too soon, or the wall is in its way)
function DieRoll.Push(L, P, side: number, now: number)
	local b = last(L)
	if b.Top == 6 or now > DieRoll.Over(L, P) or #L.Tips - P.Rolls >= P.Tips or now < b.End - P.Early or not DieRoll.Can(L, P, side) then return nil end
	return add(L, side, now, P.Tip)
end
DieRoll.Add = add

-- how the die stands once it is down: its middle and turn, from the ground under the turret's foot
function DieRoll.Pose(L, now: number, foot: Vector3, half: number): CFrame
	local top, north = L.Top, L.North
	local x, z = L.X, L.Z
	local yaw = CFrame.lookAt(Vector3.zero, PilotMath.Dir(L.Yaw))
	for _, tip in ipairs(L.Tips) do
		if now < tip.At then break end
		if now < tip.End then
			local k = ((now - tip.At) / (tip.End - tip.At)) ^ 1.5
			local edge = foot + V3(x - tip.Out.X * half, 0, z - tip.Out.Z * half)
			local turn = CFrame.fromAxisAngle(Vector3.yAxis:Cross(-tip.Out), k * math.pi / 2)
			return CF(edge) * turn * CF(tip.Out * half + V3(0, half, 0)) * yaw * DieRoll.Turned(top, north)
		end
		x, z, top, north = tip.X1, tip.Z1, tip.Top, tip.North
	end
	return CF(foot + V3(x, half, z)) * yaw * DieRoll.Turned(top, north)
end

return DieRoll
