-- StarOrbit: a star shot round a black hole (Acts.PocketBlackHole Pilot, TurretPilots.PocketBlackHole, TurretShows.PocketBlackHole). Everything pulls it: the
-- hole, so that it goes round and round and falls in at last, and a small moon that bends each round its own way. The server and every screen work
-- the same flight out from the same few numbers. Pure maths, flat (x and z); W = Act.Pilot.
local StarOrbit = {}

local STEP = 1 / 90   -- seconds of one step of the sum
local KEEP = 3        -- every so manieth of them is a point of its way
StarOrbit.Every = STEP * KEEP -- seconds from one point to the next

-- how far back it is pulled: px, pz, at most W.Pull studs -> the same, and how hard (0 to 1)
function StarOrbit.Pull(px: number, pz: number, W): (number, number, number)
	local d = math.sqrt(px * px + pz * pz)
	if d > W.Pull then return px * W.Pull / d, pz * W.Pull / d, 1 end
	return px, pz, d / W.Pull
end

-- S = { Hole, From (where it lies), Moon } (anything with X and Z), pulled back by px, pz -> its way, a list of { X, Z }; how it ends: "In" (round the hole
-- and in), "Eaten" (straight in) or "Off" (gone for good); and how far round it went (laps)
function StarOrbit.Way(S, px: number, pz: number, W)
	local hx, hz, mx, mz = S.Hole.X, S.Hole.Z, S.Moon.X, S.Moon.Z
	local x, z, k = S.From.X, S.From.Z, 0
	px, pz, k = StarOrbit.Pull(px, pz, W)
	local d = math.max(math.sqrt(px * px + pz * pz), 1e-4)
	local v = W.Shot[1] + (W.Shot[2] - W.Shot[1]) * k
	local vx, vz = -px / d * v, -pz / d * v
	local out, turned = { { X = x, Z = z } }, 0
	local pull, moon = W.Round * W.Round, W.Moon * W.Moon
	for i = 1, math.floor(W.Most / STEP) do
		local t = i * STEP
		local dx, dz = hx - x, hz - z
		local r2 = dx * dx + dz * dz
		local r = math.sqrt(r2)
		if r < W.Mouth then return out, turned < 0.3 and "Eaten" or "In", turned end
		if r > W.Off then return out, "Off", turned end
		local ex, ez = mx - x, mz - z
		local a, b = pull / r2, moon / (ex * ex + ez * ez + 40)
		vx += (dx * a + ex * b) * STEP
		vz += (dz * a + ez * b) * STEP
		local slow = 1 - (W.Drag[1] + W.Drag[2] * t * t) * STEP -- (it gets tired, and falls in)
		vx, vz = vx * slow, vz * slow
		x, z = x + vx * STEP, z + vz * STEP
		turned += math.abs(dx * vz - dz * vx) * STEP / math.max(r2, 1) / (math.pi * 2)
		if i % KEEP == 0 then table.insert(out, { X = x, Z = z }) end
	end
	return out, turned < 0.3 and "Eaten" or "In", turned
end

-- who of a list (monsters: Position) it goes through: from the from-th point to the to-th; done = those it had already
function StarOrbit.Hits(list, way, W, from: number?, to: number?, done)
	local hit = {}
	for _, m in ipairs(list) do
		if done and done[m] then continue end
		local p = m.Position
		local r = W.Wide + (m.Radius or m.R or 1)
		for i = from or 1, math.min(to or #way, #way) do
			local q = way[i]
			if (q.X - p.X) ^ 2 + (q.Z - p.Z) ^ 2 <= r * r then
				table.insert(hit, m)
				break
			end
		end
	end
	return hit
end

-- the most a shot from here gets, tried out: W.Tries ways to pull, some harder than others
function StarOrbit.Best(list, S, W): (number, number, number)
	local best, bx, bz = 0, 0, 0
	local dx, dz = S.From.X - S.Hole.X, S.From.Z - S.Hole.Z
	local a0 = math.atan2(dz, dx)
	for i = 1, W.Tries do
		local a = a0 + (i / W.Tries - 0.5) * 2 * 1.9
		local k = W.Pull * (0.45 + 0.55 * ((i * 0.618) % 1))
		local px, pz = math.cos(a) * k, math.sin(a) * k
		local way, how = StarOrbit.Way(S, px, pz, W)
		if how == "In" then
			local n = #StarOrbit.Hits(list, way, W)
			if n > best then best, bx, bz = n, px, pz end
		end
	end
	return best, bx, bz
end

return StarOrbit
