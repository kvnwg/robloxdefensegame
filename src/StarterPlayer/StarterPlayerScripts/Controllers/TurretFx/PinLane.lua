-- PinLane: the lane as a pinball table while somebody pilots the Pinball Cannon (Controllers.TurretShows.PinballCannon and TurretPilots.PinballCannon;
-- how the ball rolls: Util.PinTable, the same as on the server): two flippers at the foot of the wall with the hole between them, a rubber band down each
-- side, five lights in the floor that go on with every flip in a row, and the balls.
--   Props(show)                  the things it needs, into show.Props (its Ball is the show's own)
--   Lay(s, at, yaw, wide)        it comes up there; at = nil: it goes back into the ground
--   Flap(s, side)                a flipper slaps up
--   Pin(s, tools, id, wait, from, points, when, kinds, mobs, row, drop)   a ball's way up and what comes after it
--   Send(s, side)                the balls that lie on that flipper fly now (the pilot's own screen, before the server knows) -> how many
--   Next(s, now)                 the ball that a flip is about: ball, side, how far along the flipper (0 to 1), seconds till it is there (0: it is)
--   Step(s, tools, now), Cleanup(s)
-- tools = { Bang(s, hop, now), Pop(s, at, when), Heat(k) } of the show.
-- s.Lane = { T = the table, T0, Down?, Row, Balls = { [id] = { A, Track, Fall, FallAt, Tail } }, Slap = { when each flipper slapped } }
local RS = game:GetService("ReplicatedStorage")
local PinTable = require(RS.Shared.Util.PinTable)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local RED, RED2, CREAM, GOLD, NIGHT, NIGHT2, STEEL = hex("e63a3a"), hex("bb2530"), hex("fff3df"), hex("ffc93a"), hex("2f3a8f"), hex("222b6e"), hex("dfe7f2")
local EARTH = { hex("8f6236"), hex("7fae4a"), hex("6e4b26") }
local DUST, BULB = hex("d8cfae"), hex("5b6b52")
local LIT = { hex("ffe066"), hex("ffc233"), hex("ff9a2b"), hex("ff6a2b"), hex("ff4a26") }
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
local RISE, SINK = 0.4, 0.35
local UP, STAY, BACK = 0.045, 0.09, 0.13 -- seconds a flipper takes up, stands there, and takes down again
local GONE = 0.35 -- seconds a lost ball takes to go down the hole
local HOLE = 1.2  -- where that is: studs from the wall's side of the table
local ARC = 11.5  -- the lights in the floor: studs from the wall's side
local TAIL = 5

local PinLane = {}

function PinLane.Props(P)
	-- 1 = from the hinge to the tip, along X; its middle is as high as the ball's
	function P.Flipper(k)
		local function piece(x0, x1, wide, y, h, colour, name)
			k:Box(nil, name, (x0 + x1) / 2, y, 0, x1 - x0, h, wide, colour)
		end
		k:Disc(nil, "Hinge", 0, 0, 0, 0.42, 0.24, RED)
		piece(0, 0.42, 0.31, 0, 0.19, RED, "Rubber")
		piece(0.36, 0.74, 0.255, 0, 0.19, RED, "Rubber")
		piece(0.68, 0.95, 0.2, 0, 0.19, RED, "Rubber")
		k:Disc(nil, "Rubber", 0.92, 0, 0, 0.2, 0.19, RED)
		piece(0.06, 0.42, 0.2, 0.03, 0.22, CREAM, "Bat")
		piece(0.36, 0.74, 0.155, 0.03, 0.22, CREAM, "Bat")
		piece(0.68, 0.92, 0.105, 0.03, 0.22, CREAM, "Bat")
		k:Disc(nil, "Plate", 0, 0.13, 0, 0.33, 0.05, CREAM)
		for i = 0, 1 do k:Box(nil, "Star", 0, 0.17, 0, 0.16, 0.05, 0.16, GOLD, { ry = i * 45 }) end
	end
	function P.Leg(k) -- what a flipper turns on, from the ground
		k:Disc(nil, "Foot", 0, 0.3, 0, 3, 0.6, CREAM)
		k:Disc(nil, "Leg", 0, 1.9, 0, 1.7, 3.2, RED2)
		k:Disc(nil, "Collar", 0, 3.35, 0, 2.3, 0.4, STEEL)
	end
	function P.Post(k)
		k:Disc(nil, "Foot", 0, 0.3, 0, 2.6, 0.6, CREAM)
		k:Disc(nil, "Stem", 0, 2.6, 0, 1.3, 5.2, CREAM)
		k:Disc(nil, "Band", 0, 1.7, 0, 1.5, 0.5, RED)
		k:Disc(nil, "Band", 0, 3.5, 0, 1.9, 0.3, STEEL)
		k:Disc(nil, "Band", 0, 5.3, 0, 1.9, 0.3, STEEL)
		k:Ball(nil, "Lamp", 0, 6.1, 0, 1.6, LIT[2], { mat = NEON })
	end
	function P.Lights(k) -- in the floor before the flippers, in an arc
		for i = 1, 5 do
			local x = i - 3
			k:Disc(nil, "Rim", x * 3.9, 0.06, -0.55 * x * x, 3.3, 0.12, CREAM)
			k:Disc(nil, "Light" .. i, x * 3.9, 0.1, -0.55 * x * x, 2.7, 0.14, BULB)
		end
	end
	function P.Apron(k) -- the end of the table, at the wall's foot: the hole that no ball should go down
		k:Mirror(function(s)
			k:Box(nil, "Board", s * 7.1, 2.9, 0, 9.2, 0.9, 3.3, NIGHT)
			k:Box(nil, "Edge", s * 7.1, 3, -1.75, 9.2, 1.1, 0.4, RED)
			k:Box(nil, "Edge", s * 7.1, 3, 1.75, 9.2, 1.1, 0.4, RED)
			k:Box(nil, "Edge", s * 11.8, 3, 0, 0.5, 1.1, 3.9, RED)
			k:Box(nil, "Card", s * 9.7, 3.4, 0, 2.6, 0.1, 2.1, CREAM, { ry = s * 7 })
			for i = 0, 1 do k:Box(nil, "Star", s * 9.7, 3.48, 0, 1, 0.1, 1, GOLD, { ry = i * 45 }) end
			k:Box(nil, "Leg", s * 9.5, 1.3, 0.4, 1, 2.6, 1, NIGHT2)
		end)
		k:Box(nil, "Edge", 0, 2.8, 1.75, 5.6, 1.1, 0.4, RED)
		k:Box(nil, "Hole", 0, 2.45, -0.2, 5.2, 0.1, 3, hex("0b0a14"))
	end
end

---------------------------------------------------------------- it comes and goes
local PARTS = { "Left", "Right", "LegL", "LegR", "Post1", "Post2", "Post3", "Post4", "Apron", "Lights" }

local function freeBall(s, id)
	local b = s.Lane.Balls[id]
	if not b then return end
	s.Lane.Balls[id] = nil
	if b.A then s:Free(b.A) end
	s:Rope("PinTail" .. id)
end

local function free(s)
	local L = s.Lane
	for id in pairs(table.clone(L.Balls)) do freeBall(s, id) end
	for _, name in ipairs(PARTS) do if L[name] then s:Free(L[name]) end end
	for side = 1, 2 do s:Rope("Rubber" .. side) end
	s.Lane = nil
end

function PinLane.Lay(s, at, yaw, wide)
	local L = s.Lane
	if not at then
		if L and not L.Down then
			L.Down = s.At
			for id in pairs(table.clone(L.Balls)) do freeBall(s, id) end
			for x = -1, 1 do s:Burst(PinTable.World(L.T, x * 10, 2) - V3(0, 3, 0), EARTH, 5, { Speed = 12, Size = 0.8, Ground = L.T.At.Y }) end
		end
		return
	end
	if not L then
		L = { Balls = {}, Slap = { -9, -9 } }
		for _, name in ipairs(PARTS) do
			local prop = (name == "Left" or name == "Right") and "Flipper" or name:sub(1, 3) == "Leg" and "Leg" or name:sub(1, 4) == "Post" and "Post" or name
			L[name] = s:Actor(prop, 1)
		end
		s.Lane = L
	else
		for id in pairs(table.clone(L.Balls)) do freeBall(s, id) end
	end
	L.T, L.T0, L.Down, L.Row, L.Lit = PinTable.New(at, yaw, wide), s.At, nil, 0, -1
	s:Sound("PinPull", at)
	for x = -1, 1 do
		s:Burst(PinTable.World(L.T, x * 10, 2) - V3(0, 3.6, 0), EARTH, 8, { Speed = 16, Size = 0.9, Ground = at.Y })
		s:Dust(PinTable.World(L.T, x * 10, 3) - V3(0, 4, 0), 2, DUST, 2.4)
	end
end

function PinLane.Flap(s, side)
	local L = s.Lane
	if not L then return end
	L.Slap[side] = s.At
	local at = PinTable.World(L.T, (side == 1 and -5 or 5) * L.T.Wide, 4.5)
	s:Sound("PinShot", at, { Speed = side == 1 and 1.25 or 1.4 })
	s:Dust(at - V3(0, 3, 0), 2, DUST, 1.6)
end

---------------------------------------------------------------- the balls
local function ballOf(s, id)
	local L = s.Lane
	local b = L.Balls[id]
	if not b then
		b = { Tail = {}, Id = id, N = 0 }
		L.Balls[id] = b
	end
	return b
end

function PinLane.Pin(s, tools, id, wait, from, points, when, kinds, mobs, row, drop)
	local L = s.Lane
	if not L or L.Down then return end
	local b = ballOf(s, id)
	local t0 = s.At + wait
	local seen = 0
	b.Track, b.Hurry = { { T = t0, P = from, Flip = row > L.Row } }, nil
	for i, p in ipairs(points) do
		local kind = string.sub(kinds, i, i)
		local hop = { T = t0 + when[i], P = p, Kind = kind, N = row * 2 + i }
		if kind == "M" then
			seen += 1
			hop.M = mobs[seen] or nil
		elseif kind == "B" then hop.Bump = tools.Pop(s, p, hop.T) end
		table.insert(b.Track, hop)
	end
	local last = b.Track[#b.Track]
	local x, v = PinTable.Local(L.T, last.P)
	b.Fall, b.FallAt = PinTable.Fall(L.T, x, v, drop.X, drop.Z), last.T
	if row > L.Row then L.RowAt = s.At end
	L.Row = row
end

function PinLane.Next(s, now)
	local L = s.Lane
	if not L then return nil end
	local best, side, u, wait = nil, nil, nil, math.huge
	for _, b in pairs(L.Balls) do
		local F = b.Fall
		if F and F.On then
			local t = now - b.FallAt
			if t >= F.On and t <= F.Off then
				local _, _, _, on = PinTable.At(L.T, F, t)
				local left = -on -- (of two on the flippers the one that is nearly off)
				if left < wait then best, side, u, wait = b, F.Side, on, left end
			elseif t < F.On and F.On - t < wait then best, side, u, wait = b, F.Side, F.U, F.On - t end
		end
	end
	return best, side, u, math.max(wait, 0)
end

function PinLane.Send(s, side): number
	local L, n = s.Lane, 0
	for _, b in pairs(L.Balls) do
		local F, t = b.Fall, b.Fall and s.At - b.FallAt
		local on, u
		if F then on, u = PinTable.Lies(L.T, F, t) end
		if on == side then
			local x, v = PinTable.On(L.T, side, u)
			b.Track = { { T = s.At, P = PinTable.World(L.T, x, v), Flip = true } }
			local at = s.At
			for i, p in ipairs(PinTable.Way(L.T, x, v, PinTable.Aim(side, u))) do
				if i > 1 then
					local to = PinTable.World(L.T, p[1], p[2])
					at += (to - b.Track[#b.Track].P).Magnitude / s.A.Shot
					table.insert(b.Track, { T = at, P = to })
				end
			end
			b.Fall, b.Hurry = nil, at + 0.6 -- (till the server says where to)
			n += 1
		end
	end
	return n
end

local function whereIs(hop)
	local m = hop.M
	local b = m and m.Parent and m.PrimaryPart
	if b then hop.P = V3(b.Position.X, hop.P.Y, b.Position.Z) end
	return hop.P
end

-- -> where it is, how big (it goes down the hole), nil: gone
local function where(s, tools, b, now)
	local L = s.Lane
	while #b.Track >= 2 and now >= b.Track[2].T do
		table.remove(b.Track, 1)
		local hop = b.Track[1]
		whereIs(hop)
		if hop.Kind and now - hop.T < 0.4 then
			b.N = hop.N
			tools.Bang(s, hop, now)
		end
	end
	local a, to = b.Track[1], b.Track[2]
	if now < a.T then return nil, 0 end
	if a.Flip and not a.Done then
		a.Done = true
		s:Spark(a.P, 6, GOLD, 1.5)
		s:Sound("PinHit", a.P, { Speed = 1.1 + 0.05 * (L.Row % 5) })
	end
	if to then
		local k = math.clamp((now - a.T) / math.max(to.T - a.T, 0.01), 0, 1)
		local high = a.Kind and math.min(0.8 + 0.13 * (to.P - a.P).Magnitude, 3.4) or 0 -- (off a flipper it goes straight, then from head to head in hops)
		return a.P:Lerp(whereIs(to), k) + V3(0, high * 4 * k * (1 - k), 0), 1
	end
	local F = b.Fall
	if not F then
		if now > b.Hurry then return nil, nil end
		return a.P, 1
	end
	local t = now - b.FallAt
	if t < F.End then
		local x, v, on = PinTable.At(L.T, F, t)
		if on and not b.Fall.Heard then
			b.Fall.Heard = true
			s:Sound("PinWall", PinTable.World(L.T, x, v), { Volume = 0.5, Speed = 1.5 })
		end
		return PinTable.World(L.T, x, v), 1
	end
	-- down the hole
	local f = (t - F.End) / GONE
	if not F.Lost then
		F.Lost = true
		local n = 0
		for _, other in pairs(L.Balls) do if other ~= b and not (other.Fall and other.Fall.Lost) then n += 1 end end
		s:Sound("PinWall", PinTable.World(L.T, 0, HOLE), { Speed = 0.7 })
		s:Dust(PinTable.World(L.T, 0, HOLE), 4, DUST, 2)
		if n == 0 then L.Row, L.LostAt = 0, now end
	end
	if f >= 1 then return nil, nil end
	local x, v = PinTable.At(L.T, F, F.End)
	local from, hole = PinTable.World(L.T, x, v), PinTable.World(L.T, 0, HOLE) - V3(0, 2.4, 0)
	return from:Lerp(hole, math.min(f * 1.6, 1)) - V3(0, 2 * f * f, 0), 1 - 0.75 * f
end

---------------------------------------------------------------- every frame
local function stand(s, now)
	local L = s.Lane
	local T = L.T
	local k = math.clamp((now - L.T0) / RISE, 0, 1)
	k = 1 - (1 - k) ^ 3
	if L.Down then
		k = 1 - ((now - L.Down) / SINK) ^ 2
		if k <= 0 then free(s) return false end
	end
	local sink = V3(0, -7 * (1 - k), 0)
	local turn = CFrame.lookAt(Vector3.zero, V3(T.DX, 0, T.DZ))
	local w = T.Wide
	for side = 1, 2 do
		local m = side == 1 and -1 or 1
		local a = L[side == 1 and "Left" or "Right"]
		local t = now - L.Slap[side]
		local up = t < UP and t / UP or t < UP + STAY and 1 or math.clamp(1 - (t - UP - STAY) / BACK, 0, 1)
		local angle = PinTable.Rest + (PinTable.Up - PinTable.Rest) * up
		local hinge = PinTable.World(T, m * PinTable.Hinge[1] * w, PinTable.Hinge[2])
		if a then
			a.CF = (turn + hinge + sink) * ANG(0, side == 1 and angle or math.pi - angle, 0)
			a.Size = PinTable.Long * w
		end
		local leg = L[side == 1 and "LegL" or "LegR"]
		if leg then leg.CF, leg.Size = turn + V3(hinge.X, T.At.Y, hinge.Z) + sink, w end
		local line = { hinge + sink }
		for i, rail in ipairs(PinTable.Rails) do
			local p = PinTable.World(T, m * rail[1] * w, rail[2])
			local post = L["Post" .. (side * 2 - 2 + i)]
			if post then post.CF, post.Size = turn + V3(p.X, T.At.Y, p.Z) + sink, 1 end
			table.insert(line, p + sink)
		end
		s:Rope("Rubber" .. side, line, 0.75, 0.75, RED)
	end
	if L.Apron then L.Apron.CF, L.Apron.Size = turn + PinTable.World(T, 0, HOLE - 0.2) - V3(0, PinTable.High, 0) + sink, w end
	if L.Lights then
		L.Lights.CF, L.Lights.Size = turn + PinTable.World(T, 0, ARC) - V3(0, PinTable.High, 0) + sink, w
		-- a light for each flip in a row; with the fifth they all flash; with the last ball gone they go out one after the other
		local lit = L.Row == 0 and 0 or (L.Row - 1) % 5 + 1
		if L.Row >= 5 and lit == 5 and now - (L.RowAt or 0) < 1.2 and (now * 7) % 2 < 1 then lit = 0 end
		if L.LostAt and L.Row == 0 then lit = math.max(math.floor((L.Was or 0) - (now - L.LostAt) / 0.08), 0) else L.Was = lit end
		if lit ~= L.Lit then
			for i = 1, 5 do
				local on = i <= lit
				if L.Lit < 0 or on ~= (i <= L.Lit) then s:Colour("Light" .. i, on and LIT[i] or BULB, L.Lights, on and NEON or SMOOTH) end
			end
			L.Lit = lit
		end
	end
	return true
end

function PinLane.Step(s, tools, now)
	if not s.Lane or not stand(s, now) then return end
	local L, out = s.Lane, false
	for id, b in pairs(table.clone(L.Balls)) do
		local pos, size = where(s, tools, b, now)
		if size == nil then
			freeBall(s, id)
			continue
		end
		out = true
		if pos and not b.A then b.A = s:Actor("Ball", PinTable.R) end
		if not b.A then continue end
		b.Pos = pos
		if not pos then b.A.Size = 0 continue end
		local eye = workspace.CurrentCamera.CFrame.Position
		b.A.CF = (eye - pos).Magnitude > 1 and CFrame.lookAt(pos, eye) or CF(pos)
		b.A.Size = PinTable.R * size
		if now >= (b.NextTail or 0) or #b.Tail == 0 then
			b.NextTail = now + 0.028
			table.insert(b.Tail, 1, pos)
			b.Tail[TAIL + 1] = nil
		end
		if #b.Tail >= 2 and size == 1 then
			local line = table.clone(b.Tail)
			line[1] = pos
			s:Rope("PinTail" .. id, line, 1.9, 0.2, tools.Heat(b.N / 15))
		else s:Rope("PinTail" .. id) end
	end
	L.Out = out
end

function PinLane.Cleanup(s)
	if s.Lane then free(s) end
end

return PinLane
