-- CastleCubes.Movers: cubes of castle parts in the air. They fall (thrown off, tumble, bounce, shrink away) or fly in
-- (out of the ground, in an arc, into their place), and what lands flashes. Its own simple sums, no physics engine.
-- Tuning: Data.CastleParts Fall, Rebuild, Flash.
--   Movers.Fall(o, x, y, z, rot, floorY, vx, vy, vz, delay)   o = a Pool part; it stands at x, y, z (its turn = rot)
--     until the delay is over
--   Movers.Fly(o, fromX, fromY, fromZ, to, delay, rec, cube)  calls Movers.Landed(rec, cube, o, to) when it is there
--   Movers.Recall(rec, n) -> how many of rec's flying cubes (the last to leave first) now fall instead; each calls
--     Movers.Lost(rec, cube)
--   Movers.Drop(rec)      rec is gone: its flying cubes go straight back to the pool
--   Movers.Flash(o, color)   a cube that has just landed
--   Movers.Step(dt), Movers.Count(), Movers.Busy()
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))

local Movers = { Landed = nil :: any, Lost = nil :: any }

local F, B, FL = Data.Fall, Data.Rebuild, Data.Flash
local list, count = {}, 0 -- packed: 1 .. count
local flashes = {}
local rand = Random.new()

local function spin(most)
	return (rand:NextNumber() * 2 - 1) * most
end

local function small(o)
	return math.min(o.X, o.Y, o.Z)
end

function Movers.Fall(o, x, y, z, rot, floorY, vx, vy, vz, delay)
	count += 1
	list[count] = {
		O = o, X = x, Y = y, Z = z, Rot = rot, Floor = floorY, VX = vx, VY = vy, VZ = vz, T = -(delay or 0),
		A = 0, B = 0, C = 0, SA = spin(F.Spin), SB = spin(F.Spin), SC = spin(F.Spin),
		SX = o.X, SY = o.Y, SZ = o.Z, Size = small(o) / 2, Half = small(o) / 2, Shrunk = 0, Fresh = true,
	}
end

function Movers.Fly(o, fromX, fromY, fromZ, to, delay, rec, cube)
	count += 1
	list[count] = {
		O = o, X = fromX, Y = fromY, Z = fromZ, To = to, TX = to.X, TY = to.Y, TZ = to.Z, Rot = to.Rotation, T = -(delay or 0),
		SA = spin(B.Spin), SB = spin(B.Spin), SC = spin(B.Spin), Rec = rec, Cube = cube,
	}
end

local function remove(k)
	list[k] = list[count]
	list[count] = nil
	count -= 1
end

local function flight(m, t: number) -- where a cube that flies in is after t seconds: fast off the ground, slows into its place
	local u = t / B.Fly
	local e = 1 - (1 - u) * (1 - u)
	return m.X + (m.TX - m.X) * e, m.Y + (m.TY - m.Y) * e + 4 * u * (1 - u) * B.Arc, m.Z + (m.TZ - m.Z) * e
end

function Movers.Recall(rec, n: number): number
	local done = 0
	for k = count, 1, -1 do
		if done >= n then break end
		local m = list[k]
		if m.Rec == rec then
			done += 1
			if m.T < 0 then -- it hasn't come out of the ground yet
				Pool.Give(m.O)
				remove(k)
			else -- it falls from where it is, turned as it is
				local x, y, z = flight(m, m.T)
				local left = B.Fly - m.T
				m.Floor, m.X, m.Y, m.Z, m.To, m.Rec = m.Y + Data.Cube / 2, x, y, z, nil, nil
				m.VX, m.VY, m.VZ, m.T, m.A, m.B, m.C = 0, 0, 0, 0, m.SA * left, m.SB * left, m.SC * left
				m.SX, m.SY, m.SZ, m.Size, m.Half, m.Shrunk = m.O.X, m.O.Y, m.O.Z, small(m.O) / 2, small(m.O) / 2, 0
			end
			Movers.Lost(rec, m.Cube)
		end
	end
	return done
end

function Movers.Drop(rec)
	for k = count, 1, -1 do
		if list[k].Rec == rec then
			Pool.Give(list[k].O)
			remove(k)
		end
	end
end

function Movers.Flash(o, color: Color3)
	o.Flash = { Step = 1, T = FL.Step, Color = color }
	Pool.Paint(o, color:Lerp(FL.Color, FL.Land[1]))
	flashes[#flashes + 1] = { o, o.Flash }
end

function Movers.Count(): number
	return count
end
function Movers.Busy(): boolean
	return count > 0 or #flashes > 0
end

function Movers.Step(dt: number)
	local k = 1
	while k <= count do
		local m = list[k]
		local t = m.T + dt
		m.T = t
		local gone = false
		if t < 0 then
			if m.Fresh then -- waits its turn, standing where it was
				m.Fresh = false
				Pool.Place(m.O, CFrame.new(m.X, m.Y, m.Z) * m.Rot)
			end
		elseif m.To then
			if t >= B.Fly then
				gone = true
				remove(k)
				Movers.Landed(m.Rec, m.Cube, m.O, m.To)
			else
				local left = B.Fly - t
				Pool.Place(m.O, CFrame.new(flight(m, t)) * CFrame.Angles(m.SA * left, m.SB * left, m.SC * left) * m.Rot)
			end
		elseif t >= F.Life then
			Pool.Give(m.O)
			gone = true
			remove(k)
		else
			local step = F.Shrink[m.Shrunk + 1]
			local moved = false
			if step and t >= step[1] then
				m.Shrunk += 1
				local s = step[2]
				Pool.Resize(m.O, m.SX * s, m.SY * s, m.SZ * s)
				m.Half = m.Size * s
				if m.Still then m.Y = m.Floor + m.Half end
				moved = true
			end
			if not m.Still then
				m.VY -= F.Gravity * dt
				m.X += m.VX * dt
				m.Y += m.VY * dt
				m.Z += m.VZ * dt
				m.A += m.SA * dt
				m.B += m.SB * dt
				m.C += m.SC * dt
				if m.VY < 0 and m.Y - m.Half <= m.Floor then
					m.Y = m.Floor + m.Half
					if -m.VY < F.Rest then
						m.Still = true
					else
						m.VY = -m.VY * F.Bounce
						m.VX *= F.Drag
						m.VZ *= F.Drag
						m.SA *= F.Drag
						m.SB *= F.Drag
						m.SC *= F.Drag
					end
				end
				moved = true
			end
			if moved then
				Pool.Place(m.O, CFrame.new(m.X, m.Y, m.Z) * CFrame.Angles(m.A, m.B, m.C) * m.Rot)
			end
		end
		if not gone then k += 1 end
	end
	for i = #flashes, 1, -1 do
		local o, f = flashes[i][1], flashes[i][2]
		local over = o.Flash ~= f -- given back, or lit again
		if not over then
			f.T -= dt
			if f.T <= 0 then
				f.Step += 1
				f.T = FL.Step
				local share = FL.Land[f.Step]
				Pool.Paint(o, share and f.Color:Lerp(FL.Color, share) or f.Color)
				if not share then
					o.Flash = nil
					over = true
				end
			end
		end
		if over then
			flashes[i] = flashes[#flashes]
			flashes[#flashes] = nil
		end
	end
end

return Movers
