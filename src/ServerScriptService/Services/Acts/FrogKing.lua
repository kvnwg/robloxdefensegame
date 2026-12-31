-- The Frog King (Shared.Turrets.FrogKing): the tongue shoots at a monster, fliers first; it and what stands next to it stick to it and
-- are gone for a moment (t:Take): chewed (t:Hurt) and spat back out where they stood, if they live. Every one makes him fatter
-- (t:Grow); with Act.Belly of them he is full and jumps into the crowd: one big t:Blast with what the purse has saved up. Then he
-- hops home, thin again.
-- Shows: Tongue(where, seconds till it is there); Bite(monsters, where each comes out, seconds till then); Lick(where) when nothing
--   stuck; Burp(how many died in there); Leap(where to, seconds: gathering, in the air, lying there, back); Flop(where, how wide, hits).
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

local function snap(t, at, m)
	local A, now = t.A, os.clock()
	if m and m.Health > 0 and not m.Gone then at = m.Position end
	local near = {}
	for _, x in ipairs(t:Near(at, A.Sticky)) do
		if x == m then table.insert(near, 1, x) else table.insert(near, x) end
	end
	local list, lands, secs = {}, {}, A.Chew
	for _, x in ipairs(near) do
		if #list < A.Mouthful and fits(t, x, now) then
			local s, land = t:Take(x, "Eaten", A.Chew)
			t.Had[x] = now + A.Again
			if s > 0 then
				table.insert(list, x)
				table.insert(lands, land)
				secs = math.min(secs, s)
			end
		end
	end
	local shot = t:Shot(A.Bite)
	if #list == 0 then -- too big, or it held on: a lick
		if #near == 0 then t:Done(shot) else
			t:Hurt(near[1], shot.Total, { Shot = shot, Kind = "Bite" })
			t:Done(shot)
			fat(t, t.Eaten + 1)
		end
		t:Show("Lick", at)
		return
	end
	fat(t, t.Eaten + #list)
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
	t:Show("Leap", to, A.Crouch, A.Air, A.Lie, A.Home)
	t:Later(A.Crouch + A.Air, function()
		local n = t:Blast(to, A.Flop, math.max(t:Budget(A.Bank * 0.5), 1), { Kind = "Flop" })
		t:Show("Flop", to, A.Flop, n)
		fat(t, 0)
	end)
	return A.Crouch + A.Air + A.Lie + A.Home + 0.1
end

function FrogKing.Act(t, now)
	local A = t.A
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

return FrogKing
