-- PilotMath: the sums of piloting (Data.Piloting) that the server and the pilot's own client both do, so what the pilot sees at once is what
-- the server finds a moment later. Pure maths. Yaw: radians in the world, 0 looks along -Z, growing to the left (CFrame.Angles).
local P = require(script.Parent.Parent.Data.Piloting)
local PilotMath = {}
local TAU = math.pi * 2

-- an angle brought to -pi .. pi
function PilotMath.Wrap(a: number): number
	return (a + math.pi) % TAU - math.pi
end

function PilotMath.Dir(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

function PilotMath.Yaw(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end

-- yaw turned towards want, by at most `most`
function PilotMath.Turn(yaw: number, want: number, most: number): number
	return PilotMath.Wrap(yaw + math.clamp(PilotMath.Wrap(want - yaw), -most, most))
end

-- Something that is steered over the ground: s = { X, Z, Yaw }. It turns towards `want` by at most turn radians a second and goes on at `speed`;
-- hit(x, z, dx, dz, max) -> studs to the first wall, its normal (nx, nz), or nil: along a wall it slides. Returns true when a wall was in its way.
function PilotMath.Roll(s, want: number, dt: number, speed: number, turn: number, hit): boolean
	s.Yaw = PilotMath.Turn(s.Yaw, want, turn * dt)
	local dx, dz = -math.sin(s.Yaw), -math.cos(s.Yaw)
	local left, met = speed * dt, false
	for _ = 1, 2 do
		local d, nx, nz
		if hit then d, nx, nz = hit(s.X, s.Z, dx, dz, left) end
		if not d then
			s.X += dx * left
			s.Z += dz * left
			return met
		end
		met = true
		d = math.max(d - 0.02, 0)
		s.X += dx * d
		s.Z += dz * d
		-- what is left of the way, along the wall
		local into = dx * nx + dz * nz
		local tx, tz = dx - nx * into, dz - nz * into
		local k = math.sqrt(tx * tx + tz * tz)
		if k < 0.05 then return true end
		left = (left - d) * k
		dx, dz = tx / k, tz / k
	end
	return true
end

-- The first of a list ({ Position, R or Radius }) on a line over the ground from x, z along dir, at most reach studs out, slack studs wide -> it,
-- how far beside its middle the line passes (-1 to 1, 1 = its middle is on the line's right), studs along the line.
function PilotMath.First(list, x: number, z: number, dir: Vector3, reach: number, slack: number)
	local best, side, far = nil, 0, math.huge
	for _, m in ipairs(list) do
		local dx, dz = m.Position.X - x, m.Position.Z - z
		local on, off = dx * dir.X + dz * dir.Z, dz * dir.X - dx * dir.Z
		local wide = (m.R or m.Radius or 2) + slack
		if on > 0 and on < far and math.abs(off) <= wide and dx * dx + dz * dz <= reach * reach then best, side, far = m, off / wide, on end
	end
	return best, side, far
end

-- and where that one goes, hit from there, as a ball on a pool table: straight on through the middle, up to `most` degrees to its side
function PilotMath.Carom(dir: Vector3, side: number, most: number): Vector3
	local a = math.rad(side * most)
	return dir * math.cos(a) + Vector3.new(-dir.Z, 0, dir.X) * math.sin(a)
end

-- Letting go at the right moment: W = { From, To (golden between these seconds), Early, Late (quite off before / after these) }, quick = everything is
-- this much quicker. -> "Golden", "Early" or "Late"; how good, 0 to 1 (1 in the golden time, falling off to 0 at Early and Late).
function PilotMath.Timing(held: number, W, quick: number?): (string, number)
	local t = held * (quick or 1)
	if t < W.From then return "Early", math.clamp((t - W.Early) / (W.From - W.Early), 0, 1) end
	if t > W.To then return "Late", math.clamp((W.Late - t) / (W.Late - W.To), 0, 1) end
	return "Golden", 1
end

-- Something that hangs and swings from side to side, `seconds` there and back: -1 to 1, 0 = the middle. It starts at one side.
function PilotMath.Swing(since: number, seconds: number): number
	return math.cos(since / seconds * TAU)
end

-- A pot on a fire: the flame follows the button, the heat follows the flame, both 0 to 1. H = { Flame = , Heat = } a second. What the server and the client
-- work out for themselves comes together again within a second or two, whatever a message was late.
function PilotMath.Heat(flame: number, heat: number, on: boolean, dt: number, H): (number, number)
	for _ = 1, math.max(math.ceil(dt / 0.02), 1) do
		local step = math.min(dt, 0.02)
		dt -= step
		flame += ((on and 1 or 0) - flame) * math.min(H.Flame * step, 1)
		heat += (flame - heat) * math.min(H.Heat * step, 1)
		if dt <= 0 then break end
	end
	return flame, heat
end

-- Something on a string: s = { X, Z, VX, VZ } hangs on the point x, z. W = { Pull, Drag (how hard and how loosely), Max (studs a second) }. Moved round and
-- round, the point swings it wider and wider. hit as in Roll: off a wall it bounces. Returns true when it did.
function PilotMath.Whirl(s, x: number, z: number, dt: number, W, hit): boolean
	local met = false
	for _ = 1, math.max(math.ceil(dt * 60 - 0.01), 1) do
		local h = math.min(dt, 1 / 60)
		dt -= h
		s.VX += ((x - s.X) * W.Pull - s.VX * W.Drag) * h
		s.VZ += ((z - s.Z) * W.Pull - s.VZ * W.Drag) * h
		local v = math.sqrt(s.VX * s.VX + s.VZ * s.VZ)
		if v > W.Max then s.VX, s.VZ, v = s.VX * W.Max / v, s.VZ * W.Max / v, W.Max end
		if v > 0.01 then
			local d, nx, nz
			if hit then d, nx, nz = hit(s.X, s.Z, s.VX / v, s.VZ / v, v * h) end
			local on = d and math.max(d - 0.02, 0) or v * h
			s.X += s.VX / v * on
			s.Z += s.VZ / v * on
			if d then
				local into = s.VX * nx + s.VZ * nz
				if into < 0 then
					s.VX -= 1.5 * into * nx
					s.VZ -= 1.5 * into * nz
					met = met or into < -8
				end
			end
		end
		if dt <= 1e-6 then break end
	end
	return met
end

-- A line drawn over the ground: list = { { X, Z }, ... } gets a point every P.Gap studs on the way to x, z, at most P.Most of them.
-- hit as in Roll: it doesn't go through a wall. Returns how many new ones.
function PilotMath.Draw(list, x: number, z: number, P, hit): number
	local n = 0
	while #list < P.Most do
		local last = list[#list]
		local dx, dz = x - last.X, z - last.Z
		local far = math.sqrt(dx * dx + dz * dz)
		if far < P.Gap then break end
		dx, dz = dx / far, dz / far
		if hit and hit(last.X, last.Z, dx, dz, P.Gap) then break end
		table.insert(list, { X = last.X + dx * P.Gap, Z = last.Z + dz * P.Gap })
		n += 1
	end
	return n
end

-- Skill after something that went `well` (0 to 1) and counts `weight` (0 to 1).
function PilotMath.Score(skill: number, well: number, weight: number): number
	return math.clamp(skill + (math.clamp(well, 0, 1) - skill) * math.clamp(weight, 0, 1), 0, 1)
end

-- how much harder the turret hits, and its DPS in all, for a pilot this good
function PilotMath.Damage(skill: number): number
	local B = P.Buff
	return B.Damage + (B.DamageBest - B.Damage) * math.clamp(skill, 0, 1)
end
function PilotMath.Buff(skill: number): number
	return P.Buff.Rate * PilotMath.Damage(skill)
end

-- 1.5 -> "1.5x", 1.87 -> "1.87x"
function PilotMath.Text(mult: number): string
	return (("%.2f"):format(mult):gsub("0$", ""):gsub("%.0$", "")) .. "x"
end

return PilotMath
