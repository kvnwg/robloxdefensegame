-- The Frog King (Shared.Turrets.FrogKing): the tongue shoots at a monster, fliers first; it and what stands next to it stick to it and
-- are gone for a moment (t:Take): chewed (t:Hurt) and spat back out where they stood, if they live. Every one makes him fatter
-- (t:Grow); with Act.Belly of them he is full and jumps into the crowd: one big t:Blast with what the purse has saved up. Then he
-- hops home, thin again.
-- Shows: Tongue(where, seconds till it is there); Bite(monsters, where each comes out, seconds till then); Lick(where) when nothing
--   stuck; Burp(how many died in there); Leap(where to, seconds: gathering, in the air, lying there, back); Flop(where, how wide, hits).
-- Piloted (Act.Pilot): a press is a tongue at the ring; full, a press is the jump, and a press as he lands bounces him on to where the ring is
-- then. Shows also: Lick(where, true) when it only got mud; Boing(where to, seconds: in the air, lying there, back).
-- State: Fat = 0 to 1.
local FrogKing = {}

local function fat(t, n)
	t.Eaten = math.clamp(n, 0, t.A.Belly)
	t:Set("Fat", t.Eaten / t.A.Belly)
	t:Grow(t.Eaten / t.A.Belly)
end

function FrogKing.Start(t)
	t.Had = {}
	fat(t, 0)
end

local function fits(t, m, now)
	return not m.Data.IsBoss and m.Radius <= t.A.Gulp and (t.Had[m] or 0) <= now and not m.Gone
end

-- a flier if there is one, else the nearest that fits, else the nearest
local function choose(t, now)
	local best, bestD
	for _, m in ipairs(t:Seen()) do
		local d = (m.Position - t.Pos).Magnitude + (m.Data.Flying and -200 or 0) + (fits(t, m, now) and 0 or 100)
		if d < (bestD or math.huge) then best, bestD = m, d end
	end
	return best
end

local function snap(t, at, m, p)
	local A, now = t.A, os.clock()
	local N = p and A.Pilot or A -- (his numbers with a pilot)
	if m and m.Health > 0 and not m.Gone then at = m.Position end
	local near = {}
	for _, x in ipairs(t:Near(at, N.Sticky)) do
		if x == m then table.insert(near, 1, x) else table.insert(near, x) end
	end
	local list, lands, secs = {}, {}, A.Chew
	for _, x in ipairs(near) do
		if #list < A.Mouthful and fits(t, x, now) then
			local s, land = t:Take(x, "Eaten", A.Chew)
			t.Had[x] = now + N.Again
			if s > 0 then
				table.insert(list, x)
				table.insert(lands, land)
				secs = math.min(secs, s)
			end
		end
	end
	local shot
	if p then
		local s = p:Due(t)
		shot = t:Shot(s * N.Bite)
		t.Saved = math.min(t.Saved + s * (1 - N.Bite), N.Saved)
	else
		shot = t:Shot(A.Bite)
	end
	local each = p and A.Belly / N.Belly or 1 -- (what one of them does for his belly)
	if #list == 0 then -- too big, or it held on: a lick
		if #near > 0 then
			t:Hurt(near[1], shot.Total, { Shot = shot, Kind = "Bite" })
			fat(t, t.Eaten + each)
		end
		t:Done(shot)
		if p and p.Playing then
			if #near > 0 then p:Score(near[1].Data.IsBoss and 1 or 0.4, N.Score.Snap) else p:Score(0, N.Score.Miss) end
		end
		t:Show("Lick", at, #near == 0)
		return
	end
	if p and p.Playing then
		local there = 0
		for _, x in ipairs(t:Seen()) do if fits(t, x, now) then there += 1 end end
		p:Score((1 - N.Less * (math.min(A.Mouthful, #list + there) - #list)) * (1 - 0.5 * t.Late), N.Score.Snap)
	end
	fat(t, t.Eaten + #list * each)
	t:Show("Bite", list, lands, secs)
	local dead = 0
	for i, x in ipairs(list) do
		t:Later(secs * (0.3 + 0.12 * i), function()
			local _, killed = t:Hurt(x, shot.Total / #list, { Shot = shot, Kind = "Bite" })
			if killed then dead += 1 end
			if i == #list then
				t:Done(shot)
				if dead > 0 then t:Show("Burp", dead) end
			end
		end)
	end
end

local function leap(t)
	local A = t.A
	local _, to = t:Pick("Pack", A.Flop)
	local function flat(p) return Vector3.new(p.X - t.Foot.X, 0, p.Z - t.Foot.Z) end
	if not t:Manned() and to and flat(to).Magnitude > A.Leap then _, to = t:Pick("Closest") end
	if not to then return nil end
	local way = flat(to)
	if way.Magnitude > A.Leap then way = way.Unit * A.Leap end
	to = t:Ground(t.Foot.X + way.X, t.Foot.Z + way.Z)
	t:Aim(to)
	t.Busy = os.clock() + A.Crouch + A.Air + A.Lie + A.Home
	t:Show("Leap", to, A.Crouch, A.Air, A.Lie, A.Home)
	t:Later(A.Crouch + A.Air, function()
		local n = t:Blast(to, A.Flop, math.max(t:Budget(A.Bank * 0.5 * math.max(t._rate, 1)), 1), { Kind = "Flop" })
		t:Show("Flop", to, A.Flop, n)
		fat(t, 0)
	end)
	return A.Crouch + A.Air + A.Lie + A.Home + 0.1
end

function FrogKing.Act(t, now)
	local A = t.A
	if now < (t.Busy or 0) then return t.Busy - now end -- (still on his way home from his pilot's jump)
	for m, at in pairs(t.Had) do if at <= now then t.Had[m] = nil end end
	if t.Eaten >= A.Belly then return leap(t) end
	local m, at
	if t:Manned() then m, at = t:Pick() else
		m = choose(t, now)
		at = m and m.Position
	end
	if not at then return nil end
	t:Aim(at)
	t:Show("Tongue", at, A.Tongue)
	t:Later(A.Tongue, function() snap(t, at, m) end)
	return A.Every
end

function FrogKing.Save(t) return { E = t.Eaten } end
function FrogKing.Load(t, saved) fat(t, tonumber(saved.E) or 0) end

---------------------------------------------------------------- piloted
local Pilot = {}
FrogKing.Pilot = Pilot

-- t.Want = a press that waits for its turn { X, Z, At }; t.Next = when the next tongue may go; t.Saved = seconds saved up for the jump;
-- t.Jump = { X, Z = where he lands (from his foot), Lands, N = bounces so far, Down = has landed, Want = the press that bounces him on }
function Pilot.Start(t)
	t.Next, t.Want, t.Saved, t.Late = 0, nil, t.Saved or 0, 0
end

-- from (ax, az) towards (x, z), at most `far` studs
local function reach(ax, az, x, z, far)
	local dx, dz = x - ax, z - az
	local d = math.sqrt(dx * dx + dz * dz)
	if d > far then dx, dz = dx * far / d, dz * far / d end
	return ax + dx, az + dz
end

-- the nearest at the ring, seen from above: flyers first
local function at(t, x, z)
	local best, bestD
	for _, m in ipairs(t:Seen()) do
		local dx, dz = m.Position.X - t.Foot.X - x, m.Position.Z - t.Foot.Z - z
		local d = math.sqrt(dx * dx + dz * dz) - (m.Radius or 1)
		if d <= t.A.Pilot.Reach and not m.Gone then
			if m.Data.Flying then d -= 100 end
			if d < (bestD or math.huge) then best, bestD = m, d end
		end
	end
	return best
end

local land

local function off(t, p, J, now, x, z, crouch, air)
	local P = t.A.Pilot
	J.X, J.Z, J.Lands, J.Down, J.Want = x, z, now + crouch + air, false, nil
	t.Busy = J.Lands + P.Lie + P.Home
	local to = t:Ground(t.Foot.X + x, t.Foot.Z + z)
	t:Aim(to)
	-- (also when his pilot gets off in the middle of it: he comes down)
	t:Later(crouch + air, function() land(t, p, J, to) end)
	return to
end

local function bounce(t, p, J, now)
	local P, w = t.A.Pilot, J.Want
	local x, z = reach(J.X, J.Z, w.X, w.Z, P.Far)
	J.N += 1
	-- the better the moment, the more it counts
	local late = math.max(math.abs(w.At - J.Lands) - P.Sharp, 0)
	if p.Playing then p:Score(1 - 0.8 * math.min(late / P.Late, 1), P.Score.Bounce) end
	local to = off(t, p, J, now, x, z, 0, P.Air)
	t:Show("Boing", to, P.Air, P.Lie, P.Home)
end

land = function(t, p, J, to)
	local A, P = t.A, t.A.Pilot
	t.Saved = math.min(t.Saved + p:Due(t), P.Saved)
	local pay = t.Saved * (P.Pays[J.N + 1] or 1)
	t.Saved -= pay
	local n = t:Blast(to, A.Flop, pay, { Kind = "Flop" })
	t:Show("Flop", to, A.Flop, n)
	J.Down = true
	-- (a fat frog bounces: he is only thin again when he can't any more)
	if not p.Playing or J.N >= P.Bounces then fat(t, 0) end
	if p.Playing then
		p:Score(math.min(n / math.clamp(#t:Seen(), 1, P.Good), 1) * (P.First + (1 - P.First) * J.N / P.Bounces), P.Score.Flop)
		if J.Want then bounce(t, p, J, os.clock()) end
	end
end

function Pilot.Press(t, p, now)
	local P, J = t.A.Pilot, t.Jump
	local w = { X = p.X, Z = p.Y, At = now }
	if J and now < t.Busy - P.Home then
		if J.N < P.Bounces and not J.Want and now >= J.Lands - P.Early then
			J.Want = w
			if J.Down then bounce(t, p, J, now) end
		end
		return
	end
	t.Want = w
end

function Pilot.Step(t, p, now)
	local A, P = t.A, t.A.Pilot
	local J = t.Jump
	if J and J.Down and t.Eaten > 0 and now >= J.Lands + P.Lie then fat(t, 0) end
	if now < (t.Busy or 0) then return end
	t.Jump = nil
	t:Aim(t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y))
	local w = t.Want
	if not w or now < t.Next then return end
	t.Want = nil
	if now - w.At > P.Home + P.Every then return end -- (long ago)
	for m, till in pairs(t.Had) do if till <= now then t.Had[m] = nil end end
	if t.Eaten >= A.Belly - 0.01 then
		local x, z = reach(0, 0, w.X, w.Z, A.Leap)
		t.Jump = { N = 0 }
		t:Show("Leap", off(t, p, t.Jump, now, x, z, P.Crouch, P.Air), P.Crouch, P.Air, P.Lie, P.Home)
		return
	end
	t.Late = math.clamp((now - math.max(t.Next, t.Busy or 0) - P.Brisk) / P.Slow, 0, 1)
	t.Next = now + P.Every
	local m = at(t, w.X, w.Z)
	local to = m and m.Position or t:Ground(t.Foot.X + w.X, t.Foot.Z + w.Z)
	t:Aim(to)
	t:Show("Tongue", to, P.Tongue)
	t:Later(P.Tongue, function() snap(t, to, m, p) end)
end

function Pilot.Rest(t)
	t.Want = nil
	if t.Jump then
		t.Jump.Want = nil
		if t.Jump.Down then fat(t, 0) end
	end
end

return FrogKing
