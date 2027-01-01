-- PinTable: the pinball table that the Pinball Cannon lays out in the lane while it is piloted (Services.Acts.PinballCannon, Controllers.TurretFx.PinLane,
-- TurretPilots.PinballCannon): two flippers at the foot of the wall, a rubber band down each side. How the ball rolls down it, where it lies on a flipper
-- and where a flip sends it. Pure maths; the server and every client work it out for themselves from the same few numbers, so they see the same ball.
-- On the table: x = studs to the right of its middle, v = studs out from the foot of the wall. A table T = PinTable.New(at, yaw, wide):
-- at = where 0, 0 is on the ground, wide = 1, or less where the castle leaves less room. Sides: 1 = left, 2 = right.
local PinTable = {}
local rad, sin, cos, sqrt = math.rad, math.sin, math.cos, math.sqrt
local V3 = Vector3.new

PinTable.R = 2                 -- the ball
PinTable.High = 4.4            -- studs over the ground that all of it happens: on the monsters' heads
PinTable.Hinge = { 11.4, 6.6 } -- where a flipper turns: x, v
PinTable.Long = 8.4            -- a flipper, hinge to tip
PinTable.Rest, PinTable.Up = rad(-27), rad(30) -- how it lies, and how it stands when it has slapped up
PinTable.Rails = { { 19.5, 15 }, { 23.5, 36 } }  -- a rubber band runs from the hinge past these posts
PinTable.Top = 38              -- as far out as a ball goes
local PULL = 62                -- studs a second, every second: how steep it is
local FAT = 0.9                -- half as thick as a flipper is
local SLOW, FAST, ROLL = 4, 7, 13 -- on a flipper: it comes on at SLOW to FAST studs a second and gets ROLL faster every second
local OWN, ACROSS = rad(22), rad(44) -- flipped at the hinge it goes so far to its own side, at the tip so far across
local GRACE = 0.09 -- seconds after it rolled off the tip that a flip still gets it
local STEP = 1 / 120

function PinTable.New(at: Vector3, yaw: number, wide: number)
	return { At = at, Yaw = yaw, Wide = wide, DX = -sin(yaw), DZ = -cos(yaw) }
end

function PinTable.World(T, x: number, v: number): Vector3
	return V3(T.At.X + T.DX * v - T.DZ * x, T.At.Y + PinTable.High, T.At.Z + T.DZ * v + T.DX * x)
end

function PinTable.Local(T, p: Vector3): (number, number)
	local dx, dz = p.X - T.At.X, p.Z - T.At.Z
	return dz * T.DX - dx * T.DZ, dx * T.DX + dz * T.DZ
end

-- how far to the side the rubber band is, v studs out
function PinTable.Edge(T, v: number): number
	local h, a, b = PinTable.Hinge, PinTable.Rails[1], PinTable.Rails[2]
	local x
	if v < a[2] then x = h[1] + (a[1] - h[1]) * math.clamp((v - h[2]) / (a[2] - h[2]), 0, 1) else x = a[1] + (b[1] - a[1]) * (v - a[2]) / (b[2] - a[2]) end
	return x * T.Wide
end

-- a flipper: its hinge, and the way to its tip (a unit vector) as it lies
local function flipper(T, side: number): (number, number, number, number)
	local s = side == 1 and -1 or 1
	return s * PinTable.Hinge[1] * T.Wide, PinTable.Hinge[2], -s * cos(PinTable.Rest), sin(PinTable.Rest)
end

-- where the middle of a ball is that lies on it, u of the way to the tip
local LIFT = PinTable.R + FAT
function PinTable.On(T, side: number, u: number): (number, number)
	local hx, hv, dx, dv = flipper(T, side)
	local s = side == 1 and -1 or 1
	local d = u * PinTable.Long * T.Wide
	return hx + dx * d + s * dv * LIFT, hv + dv * d + s * -dx * LIFT
end

-- off a piece of rubber from ax, av to bx, bv (r = the ball and half the rubber)
local function off(b, ax, av, bx, bv, r, spring)
	local ex, ev = bx - ax, bv - av
	local k = math.clamp(((b.X - ax) * ex + (b.V - av) * ev) / (ex * ex + ev * ev), 0, 1)
	local nx, nv = b.X - ax - ex * k, b.V - av - ev * k
	local d = sqrt(nx * nx + nv * nv)
	if d >= r or d < 1e-6 then return end
	nx, nv = nx / d, nv / d
	b.X += nx * (r - d)
	b.V += nv * (r - d)
	local into = b.VX * nx + b.VV * nv
	if into < 0 then
		b.VX -= (1 + spring) * into * nx
		b.VV -= (1 + spring) * into * nv
	end
end

-- The ball rolls down from x, v with vx, vv studs a second. F = { [i] = x, v (30ths of a second), On = seconds till it lies on a flipper, Side, U (how far along it it
-- comes on), Go (studs a second), Off = seconds till it rolls off the tip, End = till it is lost }. No On: it goes down the middle.
function PinTable.Fall(T, x: number, v: number, vx: number, vv: number)
	local b = { X = x, V = v, VX = vx, VV = vv }
	local F = { { x, v } }
	local rails, hinge, w = PinTable.Rails, PinTable.Hinge, T.Wide
	local r = PinTable.R + 0.5
	local n = 0
	while n < 600 do
		n += 1
		b.VV -= PULL * STEP
		b.X += b.VX * STEP
		b.V += b.VV * STEP
		for s = -1, 1, 2 do
			off(b, s * rails[2][1] * w, rails[2][2], s * rails[1][1] * w, rails[1][2], r, 0.5)
			off(b, s * rails[1][1] * w, rails[1][2], s * hinge[1] * w, hinge[2], r, 0.35)
		end
		for side = 1, 2 do
			local hx, hv, dx, dv = flipper(T, side)
			local along = (b.X - hx) * dx + (b.V - hv) * dv
			local s = side == 1 and -1 or 1
			local over = (b.X - hx) * s * dv + (b.V - hv) * s * -dx
			local long = PinTable.Long * w
			if along > -1.5 and along < long and over < LIFT and over > -1 then
				F.On, F.Side, F.U = n * STEP, side, math.clamp(along / long, 0, 1)
				F.Go = math.clamp(b.VX * dx + b.VV * dv, SLOW, FAST)
				local left = (1 - F.U) * long
				F.Off = F.On + (sqrt(F.Go * F.Go + 2 * ROLL * left) - F.Go) / ROLL
				F.End = F.Off + 0.3
				return F
			end
		end
		if n % 4 == 0 then table.insert(F, { b.X, b.V }) end
		if b.V < -1 then break end
	end
	F.End = n * STEP
	return F
end

-- where it is after so many seconds -> x, v, and on a flipper which and how far along (0 hinge, 1 tip)
function PinTable.At(T, F, s: number): (number, number, number?, number?)
	if F.On and s >= F.On then
		if s <= F.Off then
			local t = s - F.On
			local u = F.U + (F.Go * t + ROLL * t * t / 2) / (PinTable.Long * T.Wide)
			local x, v = PinTable.On(T, F.Side, u)
			return x, v, F.Side, math.min(u, 1)
		end
		-- over the tip and down the middle
		local x, v = PinTable.On(T, F.Side, 1)
		local t = s - F.Off
		return x + (F.Side == 1 and 1 or -1) * 7 * t, v - 6 * t - PULL * t * t / 2
	end
	local i = math.max(s, 0) * 30 + 1
	local k = math.min(math.floor(i), #F)
	local a, b = F[k], F[math.min(k + 1, #F)]
	local f = math.min(i - k, 1)
	if F.On and k == #F then -- (the last bit of the way onto it)
		local x, v = PinTable.On(T, F.Side, F.U)
		b = { x, v }
		f = math.clamp((s - (k - 1) / 30) / math.max(F.On - (k - 1) / 30, 1e-3), 0, 1)
	end
	return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
end

-- Can it be flipped then? -> which flipper, how far along
function PinTable.Lies(T, F, s: number): (number?, number?)
	if not F.On or s < F.On or s > F.Off + GRACE then return nil, nil end
	local _, _, side, u = PinTable.At(T, F, math.min(s, F.Off))
	return side, u
end

-- Flipped when it lies u of the way along: the angle it flies out at (0 = straight out, more = to the right)
function PinTable.Aim(side: number, u: number): number
	local a = -OWN + (OWN + ACROSS) * math.clamp(u, 0, 1)
	return side == 1 and a or -a
end

-- the way it flies from x, v at that angle: { { x, v }, ... }, off a rubber band at most once, to the top of the table
function PinTable.Way(T, x: number, v: number, a: number)
	local way = { { x, v } }
	local dx, dv = sin(a), cos(a)
	for _ = 1, 2 do
		local d = (PinTable.Top - v) / dv
		local hit = nil
		for i = 1, 24 do -- (the band runs at a slant: walked along)
			local at = d * i / 24
			if math.abs(x + dx * at) > PinTable.Edge(T, v + dv * at) - PinTable.R and dx * (x + dx * at) > 0 then
				hit = d * (i - 0.5) / 24
				break
			end
		end
		d = hit or d
		x += dx * d
		v += dv * d
		table.insert(way, { x, v })
		if not hit or #way > 2 then break end
		dx = -dx
	end
	return way
end

-- How many of a list ({ Position, R or Radius }) stand within wide studs of that way; and the first one the ball itself meets: it, its place on the way
-- (which piece, studs from the way's start). into: a table that gets those n.
function PinTable.Meets(T, way, list, wide: number, into)
	local n, first, piece, far = 0, nil, 0, math.huge
	for _, m in ipairs(list) do
		local x, v = PinTable.Local(T, m.Position)
		local r = m.R or m.Radius or 2
		local before, in_ = 0, false
		for i = 2, #way do
			local ax, av = way[i - 1][1], way[i - 1][2]
			local ex, ev = way[i][1] - ax, way[i][2] - av
			local long = sqrt(ex * ex + ev * ev)
			local on = long > 0 and math.clamp(((x - ax) * ex + (v - av) * ev) / long, 0, long) or 0
			local d = sqrt((ax + ex * on / math.max(long, 1e-6) - x) ^ 2 + (av + ev * on / math.max(long, 1e-6) - v) ^ 2)
			if d <= wide + r then in_ = true end
			if d <= PinTable.R + r and before + on < far then first, piece, far = m, i, before + on end
			before += long
		end
		if in_ then
			n += 1
			if into then into[n] = m end
		end
	end
	return n, first, piece, far
end

return PinTable
